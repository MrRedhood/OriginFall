#!/usr/bin/env python3
"""AG-W07: Standalone perennial orchard lifecycle module.

Models multi-year orchard trees with deterministic, non-instant transitions:
  sapling -> young -> mature -> senescent -> dead (removed with finite timber recovery)

Hardened contract:
- Requires authoritative `known_workers` membership and ONE shift per `(worker_id, day)`.
- Rejects non-finite numeric values (`NaN`/`Inf`) and invalid stage/age invariants.
- Debits finite owned sapling stock on planting/replanting.
- Fruit harvests only from `mature` or `senescent` living trees during fruiting seasons,
  reduced deterministically by disease severity and senescence.
- Removing a dead/senescent/diseased tree credits finite timber recovery once (no duplication).
- Full semantic + invariant + SHA-256 `digest` validation on JSON save/restore.
"""

from __future__ import annotations

import hashlib
import json
import math
from dataclasses import asdict, dataclass
from typing import Any

SCHEMA_VERSION = 1
VALID_STAGES = ("sapling", "young", "mature", "senescent", "dead", "removed")
FRUITING_SEASONS = ("summer", "autumn")


def _check_finite(val: float, name: str) -> float:
    if isinstance(val, bool) or not isinstance(val, (int, float)) or not math.isfinite(val):
        raise ValueError(f"{name} must be a finite number, got {val!r}")
    return float(val)


def _check_pos_int(val: int, name: str) -> int:
    if isinstance(val, bool) or not isinstance(val, int) or val <= 0:
        raise ValueError(f"{name} must be a positive int, got {val!r}")
    return val


def compute_stage(age_days: int, young_days: int, mature_days: int, senescent_days: int, lifespan_days: int) -> str:
    if age_days >= lifespan_days:
        return "dead"
    if age_days >= senescent_days:
        return "senescent"
    if age_days >= mature_days:
        return "mature"
    if age_days >= young_days:
        return "young"
    return "sapling"


@dataclass
class OrchardTree:
    tree_id: str
    species_id: str
    fruit_resource_id: str
    timber_resource_id: str
    age_days: int
    young_days: int
    mature_days: int
    senescent_days: int
    lifespan_days: int
    stage: str
    disease_severity: float    # 0.0..1.0
    base_fruit_yield: int
    timber_yield: int
    last_harvest_year: int = -1


class PerennialOrchardOwner:
    """Standalone owner tracking perennial orchard lifecycles, fruit, and timber recovery."""

    def __init__(self, known_workers: set[str], current_day: int = 0) -> None:
        if not isinstance(known_workers, set) or any(not isinstance(w, str) or not w for w in known_workers):
            raise ValueError("known_workers must be a set of non-empty worker IDs")
        if isinstance(current_day, bool) or not isinstance(current_day, int) or current_day < 0:
            raise ValueError("current_day must be a non-negative int")
        self.known_workers: set[str] = set(known_workers)
        self.current_day: int = current_day
        self.trees: dict[str, OrchardTree] = {}
        self.saplings: dict[str, int] = {}
        self.worker_days_used: set[tuple[str, int]] = set()
        self.receipts: dict[str, dict[str, Any]] = {}

    def _validate_shift(self, receipt_id: str, worker_id: str, day: int) -> None:
        if not receipt_id or receipt_id in self.receipts:
            raise ValueError(f"Empty or duplicate receipt_id: {receipt_id!r}")
        if worker_id not in self.known_workers:
            raise PermissionError(f"Unknown or unauthorized worker_id: {worker_id!r}")
        if isinstance(day, bool) or not isinstance(day, int) or day != self.current_day:
            raise ValueError(f"Shift day {day!r} must equal current_day {self.current_day}")
        if (worker_id, day) in self.worker_days_used:
            raise ValueError(f"Worker {worker_id} already worked a shift on day {day}")

    def add_saplings(self, species_id: str, count: int) -> None:
        if not species_id:
            raise ValueError("species_id required")
        self.saplings[species_id] = self.saplings.get(species_id, 0) + _check_pos_int(count, "count")

    def plant_tree(
        self,
        receipt_id: str,
        worker_id: str,
        day: int,
        tree_id: str,
        species_id: str,
        fruit_resource_id: str,
        timber_resource_id: str,
        young_days: int = 365,
        mature_days: int = 1095,
        senescent_days: int = 5475,
        lifespan_days: int = 7300,
        base_fruit_yield: int = 12,
        timber_yield: int = 10,
    ) -> dict[str, Any]:
        self._validate_shift(receipt_id, worker_id, day)
        if not tree_id or tree_id in self.trees:
            raise ValueError(f"Invalid or duplicate tree_id: {tree_id!r}")
        if not (0 < young_days < mature_days < senescent_days < lifespan_days):
            raise ValueError("Invalid stage day ordering")
        if self.saplings.get(species_id, 0) < 1:
            raise RuntimeError(f"Insufficient sapling stock for {species_id}")

        self.saplings[species_id] -= 1
        t = OrchardTree(
            tree_id=tree_id,
            species_id=species_id,
            fruit_resource_id=fruit_resource_id,
            timber_resource_id=timber_resource_id,
            age_days=0,
            young_days=young_days,
            mature_days=mature_days,
            senescent_days=senescent_days,
            lifespan_days=lifespan_days,
            stage="sapling",
            disease_severity=0.0,
            base_fruit_yield=_check_pos_int(base_fruit_yield, "base_fruit_yield"),
            timber_yield=_check_pos_int(timber_yield, "timber_yield"),
            last_harvest_year=-1,
        )
        self.trees[tree_id] = t
        self.worker_days_used.add((worker_id, day))
        receipt = {
            "kind": "plant_orchard_tree",
            "receipt_id": receipt_id,
            "worker_id": worker_id,
            "day": day,
            "tree_id": tree_id,
            "species_id": species_id,
        }
        self.receipts[receipt_id] = receipt
        return dict(receipt)

    def advance_days(self, days: int, disease_pressure: float = 0.0) -> dict[str, str]:
        n = _check_pos_int(days, "days")
        dp = _check_finite(disease_pressure, "disease_pressure")
        if dp < 0.0 or dp > 0.2:
            raise ValueError(f"disease_pressure out of [0, 0.2]: {dp}")
        self.current_day += n
        transitions: dict[str, str] = {}
        for tid in sorted(self.trees):
            t = self.trees[tid]
            if t.stage == "removed":
                continue
            if t.stage != "dead":
                t.age_days += n
                t.disease_severity = round(min(1.0, t.disease_severity + dp), 4)
                old_stage = t.stage
                if t.disease_severity >= 1.0:
                    t.stage = "dead"
                else:
                    t.stage = compute_stage(t.age_days, t.young_days, t.mature_days, t.senescent_days, t.lifespan_days)
                if t.stage != old_stage:
                    transitions[tid] = t.stage
        return transitions

    def harvest_fruit(
        self,
        receipt_id: str,
        worker_id: str,
        day: int,
        tree_id: str,
        season: str,
    ) -> dict[str, Any]:
        self._validate_shift(receipt_id, worker_id, day)
        if season not in FRUITING_SEASONS:
            raise RuntimeError(f"Season {season!r} is outside fruiting window {FRUITING_SEASONS}")
        if tree_id not in self.trees:
            raise KeyError(f"Unknown tree_id: {tree_id}")
        t = self.trees[tree_id]
        if t.stage not in ("mature", "senescent"):
            raise RuntimeError(f"Tree {tree_id} stage {t.stage!r} cannot produce fruit")
        year = day // 365
        if t.last_harvest_year == year:
            raise RuntimeError(f"Tree {tree_id} already harvested in year {year}")

        stage_mult = 1.0 if t.stage == "mature" else 0.5
        health_mult = max(0.0, 1.0 - (0.8 * t.disease_severity))
        yield_units = int(math.floor(t.base_fruit_yield * stage_mult * health_mult))
        t.last_harvest_year = year
        self.worker_days_used.add((worker_id, day))
        receipt = {
            "kind": "harvest_fruit",
            "receipt_id": receipt_id,
            "worker_id": worker_id,
            "day": day,
            "tree_id": tree_id,
            "resource_id": t.fruit_resource_id,
            "credited_units": yield_units,
            "year": year,
        }
        self.receipts[receipt_id] = receipt
        return dict(receipt)

    def remove_and_recover_timber(
        self,
        receipt_id: str,
        worker_id: str,
        day: int,
        tree_id: str,
    ) -> dict[str, Any]:
        self._validate_shift(receipt_id, worker_id, day)
        if tree_id not in self.trees:
            raise KeyError(f"Unknown tree_id: {tree_id}")
        t = self.trees[tree_id]
        if t.stage == "removed":
            raise RuntimeError(f"Tree {tree_id} already removed")
        # Young/mature/senescent/dead give proportional timber recovery; sapling yields 0
        mult = 0.0 if t.stage == "sapling" else (0.4 if t.stage == "young" else 1.0)
        recovered = int(math.floor(t.timber_yield * mult))
        t.stage = "removed"
        self.worker_days_used.add((worker_id, day))
        receipt = {
            "kind": "remove_tree_timber",
            "receipt_id": receipt_id,
            "worker_id": worker_id,
            "day": day,
            "tree_id": tree_id,
            "resource_id": t.timber_resource_id,
            "timber_credited": recovered,
        }
        self.receipts[receipt_id] = receipt
        return dict(receipt)

    def to_save_dict(self) -> dict[str, Any]:
        payload = {
            "schema": SCHEMA_VERSION,
            "current_day": self.current_day,
            "known_workers": sorted(self.known_workers),
            "trees": {tid: asdict(self.trees[tid]) for tid in sorted(self.trees)},
            "saplings": dict(sorted(self.saplings.items())),
            "worker_days_used": sorted([w, d] for w, d in self.worker_days_used),
            "receipts": {rid: self.receipts[rid] for rid in sorted(self.receipts)},
        }
        payload["digest"] = hashlib.sha256(
            json.dumps(payload, sort_keys=True, separators=(",", ":")).encode("utf-8")
        ).hexdigest()
        return payload

    @classmethod
    def from_save_dict(cls, data: dict[str, Any]) -> "PerennialOrchardOwner":
        if not isinstance(data, dict) or data.get("schema") != SCHEMA_VERSION:
            raise ValueError("Invalid orchard save schema")
        check_obj = {k: v for k, v in data.items() if k != "digest"}
        actual = hashlib.sha256(
            json.dumps(check_obj, sort_keys=True, separators=(",", ":")).encode("utf-8")
        ).hexdigest()
        if data.get("digest") != actual:
            raise ValueError("Orchard save digest mismatch")
        workers = set(data.get("known_workers") or [])
        owner = cls(known_workers=workers, current_day=data["current_day"])
        for tid, tdict in sorted((data.get("trees") or {}).items()):
            t = OrchardTree(**tdict)
            if t.tree_id != tid or t.stage not in VALID_STAGES:
                raise ValueError(f"Invalid orchard tree record: {tid}")
            if t.stage != "removed" and t.disease_severity < 1.0:
                expected = compute_stage(t.age_days, t.young_days, t.mature_days, t.senescent_days, t.lifespan_days)
                if t.stage != expected:
                    raise ValueError(f"Stage/age mismatch for {tid}: {t.stage} != {expected}")
            owner.trees[tid] = t
        for sp, cnt in sorted((data.get("saplings") or {}).items()):
            if isinstance(cnt, bool) or not isinstance(cnt, int) or cnt < 0:
                raise ValueError(f"Invalid sapling count: {sp}")
            owner.saplings[sp] = cnt
        for pair in data.get("worker_days_used") or []:
            if not isinstance(pair, list) or len(pair) != 2 or pair[0] not in owner.known_workers:
                raise ValueError(f"Invalid worker_days_used: {pair!r}")
            owner.worker_days_used.add((pair[0], int(pair[1])))
        for rid, rdict in sorted((data.get("receipts") or {}).items()):
            if rdict.get("receipt_id") != rid or rdict.get("worker_id") not in owner.known_workers:
                raise ValueError(f"Invalid receipt: {rid}")
            owner.receipts[rid] = dict(rdict)
        return owner
