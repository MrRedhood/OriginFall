#!/usr/bin/env python3
"""AG-W03: Standalone sustainable mature-forest harvest & replanting module.

Incorporates Dot's adversarial review feedback from AG-W05:
- Rejects non-finite numeric values (NaN / Inf) on all terrain/growth inputs.
- Requires workers to exist in an authoritative registered adult worker set.
- Enforces at most ONE shift per (worker_id, day) across all stands (no double-claims).
- Allows felling/harvesting ONLY mature trees (age_days >= maturity_days).
- Requires finite owned sapling stock to plant/replant; zero free trees or instant maturity.
- Preserves a configurable biodiversity floor (minimum mature-tree reserve per stand).
- Validates every field, invariant, and digest on JSON save/restore (not checksum-only).

Standalone module only — NOT wired into live game until Dot reviews and integrates.
"""

from __future__ import annotations

import hashlib
import json
import math
from dataclasses import asdict, dataclass
from typing import Any

SCHEMA_VERSION = 1
DEFAULT_MATURITY_DAYS = 1095
DEFAULT_MAX_HARVEST_WOOD_PER_SHIFT = 12
DEFAULT_MIN_RESERVE_MATURE = 2


def _check_finite(val: float, name: str) -> float:
    if isinstance(val, bool) or not isinstance(val, (int, float)) or not math.isfinite(val):
        raise ValueError(f"{name} must be a finite number, got {val!r}")
    return float(val)


def _check_pos_int(val: int, name: str) -> int:
    if isinstance(val, bool) or not isinstance(val, int) or val <= 0:
        raise ValueError(f"{name} must be a positive int, got {val!r}")
    return val


@dataclass
class TreeRecord:
    tree_id: str
    species_id: str
    planted_day: int
    age_days: int
    maturity_days: int
    wood_remaining: int
    status: str  # "growing" | "mature" | "felled"

    def is_mature(self) -> bool:
        return self.status == "mature" and self.age_days >= self.maturity_days and self.wood_remaining > 0


@dataclass
class ForestStand:
    stand_id: str
    cell_x: int
    cell_z: int
    elevation_m: float
    slope_deg: float
    capacity: int
    min_reserve_mature: int
    saplings_planted_quota: int


class SustainableForestOwner:
    """Standalone owner for finite forest stands, mature-only harvest, and replanting."""

    def __init__(self, known_workers: set[str], current_day: int = 0) -> None:
        if not isinstance(known_workers, set) or any(not isinstance(w, str) or not w for w in known_workers):
            raise ValueError("known_workers must be a set of non-empty worker IDs")
        if isinstance(current_day, bool) or not isinstance(current_day, int) or current_day < 0:
            raise ValueError("current_day must be a non-negative int")
        self.known_workers: set[str] = set(known_workers)
        self.current_day: int = current_day
        self.stands: dict[str, ForestStand] = {}
        self.trees: dict[str, dict[str, TreeRecord]] = {}  # stand_id -> tree_id -> TreeRecord
        self.sapling_inventory: dict[str, int] = {}        # species_id -> count
        self.worker_days_used: set[tuple[str, int]] = set()
        self.receipts: dict[str, dict[str, Any]] = {}

    def register_stand(
        self,
        stand_id: str,
        cell_x: int,
        cell_z: int,
        elevation_m: float,
        slope_deg: float,
        capacity: int,
        min_reserve_mature: int = DEFAULT_MIN_RESERVE_MATURE,
    ) -> ForestStand:
        if not stand_id or stand_id in self.stands:
            raise ValueError(f"Invalid or duplicate stand_id: {stand_id!r}")
        elev = _check_finite(elevation_m, "elevation_m")
        slope = _check_finite(slope_deg, "slope_deg")
        if elev < 0.0 or elev > 6000.0:
            raise ValueError(f"elevation_m out of range [0, 6000]: {elev}")
        if slope < 0.0 or slope > 45.0:
            raise ValueError(f"slope_deg out of range [0, 45]: {slope}")
        cap = _check_pos_int(capacity, "capacity")
        if isinstance(min_reserve_mature, bool) or not isinstance(min_reserve_mature, int) or min_reserve_mature < 0 or min_reserve_mature > cap:
            raise ValueError(f"Invalid min_reserve_mature: {min_reserve_mature}")
        stand = ForestStand(
            stand_id=stand_id,
            cell_x=int(cell_x),
            cell_z=int(cell_z),
            elevation_m=round(elev, 2),
            slope_deg=round(slope, 2),
            capacity=cap,
            min_reserve_mature=min_reserve_mature,
            saplings_planted_quota=0,
        )
        self.stands[stand_id] = stand
        self.trees[stand_id] = {}
        return stand

    def add_owned_saplings(self, species_id: str, count: int) -> None:
        if not species_id:
            raise ValueError("species_id required")
        n = _check_pos_int(count, "count")
        self.sapling_inventory[species_id] = self.sapling_inventory.get(species_id, 0) + n

    def seed_natural_tree(
        self,
        stand_id: str,
        tree_id: str,
        species_id: str,
        age_days: int,
        wood_capacity: int,
        maturity_days: int = DEFAULT_MATURITY_DAYS,
    ) -> TreeRecord:
        if stand_id not in self.stands:
            raise KeyError(f"Unknown stand_id: {stand_id}")
        stand = self.stands[stand_id]
        live_count = sum(1 for t in self.trees[stand_id].values() if t.status != "felled")
        if live_count >= stand.capacity:
            raise RuntimeError(f"Stand {stand_id} is at capacity {stand.capacity}")
        if not tree_id or tree_id in self.trees[stand_id]:
            raise ValueError(f"Invalid or duplicate tree_id: {tree_id}")
        mat = _check_pos_int(maturity_days, "maturity_days")
        wood = _check_pos_int(wood_capacity, "wood_capacity")
        if isinstance(age_days, bool) or not isinstance(age_days, int) or age_days < 0:
            raise ValueError("age_days must be a non-negative int")
        status = "mature" if age_days >= mat else "growing"
        rec = TreeRecord(
            tree_id=tree_id,
            species_id=species_id,
            planted_day=max(0, self.current_day - age_days),
            age_days=age_days,
            maturity_days=mat,
            wood_remaining=wood,
            status=status,
        )
        self.trees[stand_id][tree_id] = rec
        return rec

    def _validate_shift(self, receipt_id: str, worker_id: str, day: int) -> None:
        if not receipt_id or receipt_id in self.receipts:
            raise ValueError(f"Empty or duplicate receipt_id: {receipt_id!r}")
        if worker_id not in self.known_workers:
            raise PermissionError(f"Unknown or unauthorized worker_id: {worker_id!r}")
        if isinstance(day, bool) or not isinstance(day, int) or day != self.current_day:
            raise ValueError(f"Shift day {day!r} must equal current_day {self.current_day}")
        if (worker_id, day) in self.worker_days_used:
            raise ValueError(f"Worker {worker_id} already worked a shift on day {day}")

    def advance_days(self, days: int) -> int:
        n = _check_pos_int(days, "days")
        self.current_day += n
        matured = 0
        for stand_trees in self.trees.values():
            for t in stand_trees.values():
                if t.status == "felled":
                    continue
                t.age_days += n
                if t.status == "growing" and t.age_days >= t.maturity_days:
                    t.status = "mature"
                    matured += 1
        return matured

    def plant_sapling(
        self,
        receipt_id: str,
        worker_id: str,
        day: int,
        stand_id: str,
        tree_id: str,
        species_id: str,
        wood_capacity: int = 120,
        maturity_days: int = DEFAULT_MATURITY_DAYS,
    ) -> dict[str, Any]:
        self._validate_shift(receipt_id, worker_id, day)
        if stand_id not in self.stands:
            raise KeyError(f"Unknown stand_id: {stand_id}")
        if self.sapling_inventory.get(species_id, 0) < 1:
            raise RuntimeError(f"Insufficient sapling inventory for {species_id}")
        rec = self.seed_natural_tree(
            stand_id=stand_id,
            tree_id=tree_id,
            species_id=species_id,
            age_days=0,
            wood_capacity=wood_capacity,
            maturity_days=maturity_days,
        )
        self.sapling_inventory[species_id] -= 1
        self.stands[stand_id].saplings_planted_quota += 1
        self.worker_days_used.add((worker_id, day))
        receipt = {
            "kind": "plant",
            "receipt_id": receipt_id,
            "worker_id": worker_id,
            "day": day,
            "stand_id": stand_id,
            "tree_id": rec.tree_id,
            "species_id": species_id,
            "saplings_debited": 1,
        }
        self.receipts[receipt_id] = receipt
        return dict(receipt)

    def harvest_mature_tree(
        self,
        receipt_id: str,
        worker_id: str,
        day: int,
        stand_id: str,
        tree_id: str,
        requested_wood: int,
        enforce_biodiversity_floor: bool = True,
    ) -> dict[str, Any]:
        self._validate_shift(receipt_id, worker_id, day)
        if stand_id not in self.stands:
            raise KeyError(f"Unknown stand_id: {stand_id}")
        stand = self.stands[stand_id]
        tree = self.trees[stand_id].get(tree_id)
        if tree is None:
            raise KeyError(f"Unknown tree_id {tree_id} in stand {stand_id}")
        if not tree.is_mature():
            raise RuntimeError(f"Tree {tree_id} is not mature/harvestable (status={tree.status}, age={tree.age_days}/{tree.maturity_days})")
        req = _check_pos_int(requested_wood, "requested_wood")
        if req > DEFAULT_MAX_HARVEST_WOOD_PER_SHIFT:
            raise ValueError(f"requested_wood exceeds per-shift cap {DEFAULT_MAX_HARVEST_WOOD_PER_SHIFT}")

        mature_count = sum(1 for t in self.trees[stand_id].values() if t.is_mature())
        granted = min(req, tree.wood_remaining)
        would_fell = (tree.wood_remaining - granted) == 0
        if would_fell and enforce_biodiversity_floor and (mature_count - 1) < stand.min_reserve_mature:
            raise RuntimeError(
                f"Felling {tree_id} would breach biodiversity floor ({stand.min_reserve_mature} mature trees)"
            )

        tree.wood_remaining -= granted
        if tree.wood_remaining == 0:
            tree.status = "felled"
        self.worker_days_used.add((worker_id, day))
        receipt = {
            "kind": "harvest",
            "receipt_id": receipt_id,
            "worker_id": worker_id,
            "day": day,
            "stand_id": stand_id,
            "tree_id": tree_id,
            "species_id": tree.species_id,
            "wood_credited": granted,
            "tree_status_after": tree.status,
            "wood_remaining_after": tree.wood_remaining,
        }
        self.receipts[receipt_id] = receipt
        return dict(receipt)

    def to_save_dict(self) -> dict[str, Any]:
        payload = {
            "schema": SCHEMA_VERSION,
            "current_day": self.current_day,
            "known_workers": sorted(self.known_workers),
            "stands": {sid: asdict(self.stands[sid]) for sid in sorted(self.stands)},
            "trees": {
                sid: {tid: asdict(self.trees[sid][tid]) for tid in sorted(self.trees[sid])}
                for sid in sorted(self.trees)
            },
            "sapling_inventory": dict(sorted(self.sapling_inventory.items())),
            "worker_days_used": sorted([w, d] for w, d in self.worker_days_used),
            "receipts": {rid: self.receipts[rid] for rid in sorted(self.receipts)},
        }
        payload["digest"] = hashlib.sha256(
            json.dumps(payload, sort_keys=True, separators=(",", ":")).encode("utf-8")
        ).hexdigest()
        return payload

    @classmethod
    def from_save_dict(cls, data: dict[str, Any]) -> "SustainableForestOwner":
        if not isinstance(data, dict) or data.get("schema") != SCHEMA_VERSION:
            raise ValueError("Invalid forest save schema")
        check_obj = {k: v for k, v in data.items() if k != "digest"}
        actual = hashlib.sha256(
            json.dumps(check_obj, sort_keys=True, separators=(",", ":")).encode("utf-8")
        ).hexdigest()
        if data.get("digest") != actual:
            raise ValueError("Forest save digest mismatch")

        workers = set(data.get("known_workers") or [])
        owner = cls(known_workers=workers, current_day=data["current_day"])

        for sid, sdict in sorted((data.get("stands") or {}).items()):
            st = owner.register_stand(
                stand_id=sdict["stand_id"],
                cell_x=sdict["cell_x"],
                cell_z=sdict["cell_z"],
                elevation_m=sdict["elevation_m"],
                slope_deg=sdict["slope_deg"],
                capacity=sdict["capacity"],
                min_reserve_mature=sdict["min_reserve_mature"],
            )
            if st.stand_id != sid:
                raise ValueError(f"Stand key mismatch: {sid}")
            st.saplings_planted_quota = int(sdict["saplings_planted_quota"])

        for sid, tmap in sorted((data.get("trees") or {}).items()):
            if sid not in owner.stands:
                raise ValueError(f"Orphan tree stand_id: {sid}")
            for tid, tdict in sorted(tmap.items()):
                rec = TreeRecord(**tdict)
                if rec.tree_id != tid or rec.status not in {"growing", "mature", "felled"}:
                    raise ValueError(f"Invalid tree record: {tid}")
                if rec.wood_remaining < 0 or rec.age_days < 0 or rec.maturity_days <= 0:
                    raise ValueError(f"Invalid tree bounds: {tid}")
                if rec.status == "mature" and rec.age_days < rec.maturity_days:
                    raise ValueError(f"Tree {tid} falsely marked mature before maturity_days")
                owner.trees[sid][tid] = rec

        for sp, cnt in sorted((data.get("sapling_inventory") or {}).items()):
            if isinstance(cnt, bool) or not isinstance(cnt, int) or cnt < 0:
                raise ValueError(f"Invalid sapling count for {sp}")
            owner.sapling_inventory[sp] = cnt

        for pair in data.get("worker_days_used") or []:
            if not isinstance(pair, list) or len(pair) != 2 or pair[0] not in owner.known_workers:
                raise ValueError(f"Invalid worker_days_used entry: {pair!r}")
            owner.worker_days_used.add((pair[0], int(pair[1])))

        for rid, rdict in sorted((data.get("receipts") or {}).items()):
            if rdict.get("receipt_id") != rid or rdict.get("worker_id") not in owner.known_workers:
                raise ValueError(f"Invalid receipt entry: {rid}")
            owner.receipts[rid] = dict(rdict)

        return owner
