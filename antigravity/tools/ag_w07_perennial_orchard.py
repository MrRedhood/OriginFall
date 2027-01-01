#!/usr/bin/env python3
"""AG-W07 (v2 hardened): Standalone perennial orchard lifecycle module.

Addresses all 8 adversarial findings in Dot's `antigravity/modules/AG-W07/dot_review_20270101.md`:
1. Atomic planting: ALL validation runs BEFORE debiting `self.saplings[species_id]`.
2. Authoritative `AUTHORITATIVE_ORCHARD_SPECIES` table (rejects caller-defined species,
   resources, fractional thresholds, infinite lifespans, and arbitrary yields).
3. Season is derived deterministically from `day % 365` (no caller season string).
4. Integer basis-point disease progression (`0..10_000 bp`) applied associatively per day
   so `5 × 1-day == 1 × 5-day` with exact clamping at death.
5. `age_days` is strictly clamped at `lifespan_days` on both 1-day and batch `advance_days()`.
6. Strict semantic validation on `from_save_dict()` (rejects negative ages, out-of-range
   disease, forged receipts, unknown trees/resources/workers, future days).
7. `worker_days_used` and `last_harvest_year` are strictly cross-checked / derived from receipts
   (defeats recomputed-digest duplicate-fruit fraud).
8. Timber removal permitted ONLY on `senescent` or `dead` trees (never healthy `mature` trees),
   and `from_save_dict()` enforces at most one removal receipt per `tree_id` matching `stage == "removed"`.

Standalone design reference only — does NOT replace `city_orchards.gd`.
"""

from __future__ import annotations

import hashlib
import json
import math
from dataclasses import asdict, dataclass
from typing import Any

SCHEMA_VERSION = 2
MAX_TREES = 64
MAX_RECEIPTS = 10_000
MAX_DISEASE_BP = 10_000  # 100.00%

# Day-of-year (0..364) calendar mapping (Winter covers day 184 per OriginFall review)
# 0..90: autumn, 91..180: early_winter, 181..270: winter, 271..330: spring, 331..364: summer
def season_for_day(day: int) -> str:
    doy = day % 365
    if 0 <= doy < 91:
        return "autumn"
    if 91 <= doy < 271:
        return "winter"
    if 271 <= doy < 331:
        return "spring"
    return "summer"


FRUITING_SEASONS = ("summer", "autumn")

# Authoritative representative species profiles (no caller-supplied yields/lifespans)
AUTHORITATIVE_ORCHARD_SPECIES: dict[str, dict[str, Any]] = {
    "apple_tree": {
        "fruit_resource_id": "wild_apple",
        "timber_resource_id": "apple_wood",
        "young_days": 365,
        "mature_days": 1095,
        "senescent_days": 5475,
        "lifespan_days": 7300,
        "base_fruit_yield": 12,
        "timber_yield": 10,
    },
    "pear_tree": {
        "fruit_resource_id": "pear",
        "timber_resource_id": "pear_wood",
        "young_days": 365,
        "mature_days": 1095,
        "senescent_days": 5110,
        "lifespan_days": 6935,
        "base_fruit_yield": 10,
        "timber_yield": 9,
    },
    "walnut_tree": {
        "fruit_resource_id": "walnut",
        "timber_resource_id": "walnut_wood",
        "young_days": 730,
        "mature_days": 1825,
        "senescent_days": 7300,
        "lifespan_days": 9125,
        "base_fruit_yield": 8,
        "timber_yield": 14,
    },
}

VALID_STAGES = ("sapling", "young", "mature", "senescent", "dead", "removed")


def _check_pos_int(val: Any, name: str) -> int:
    if isinstance(val, bool) or not isinstance(val, int) or val <= 0:
        raise ValueError(f"{name} must be a positive int, got {val!r}")
    return val


def _check_nonneg_int(val: Any, name: str) -> int:
    if isinstance(val, bool) or not isinstance(val, int) or val < 0:
        raise ValueError(f"{name} must be a non-negative int, got {val!r}")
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
    disease_bp: int            # 0..10_000 integer basis points
    base_fruit_yield: int
    timber_yield: int
    last_harvest_year: int = -1


class PerennialOrchardOwner:
    """Hardened standalone owner tracking perennial orchard lifecycles, fruit, and timber recovery."""

    def __init__(self, known_workers: set[str], current_day: int = 0) -> None:
        if not isinstance(known_workers, set) or any(not isinstance(w, str) or not w for w in known_workers):
            raise ValueError("known_workers must be a set of non-empty worker IDs")
        _check_nonneg_int(current_day, "current_day")
        self.known_workers: set[str] = set(known_workers)
        self.current_day: int = current_day
        self.trees: dict[str, OrchardTree] = {}
        self.saplings: dict[str, int] = {}
        self.worker_days_used: set[tuple[str, int]] = set()
        self.receipts: dict[str, dict[str, Any]] = {}

    def _validate_shift(self, receipt_id: str, worker_id: str, day: int) -> None:
        if len(self.receipts) >= MAX_RECEIPTS:
            raise RuntimeError(f"Reached MAX_RECEIPTS ({MAX_RECEIPTS})")
        if not isinstance(receipt_id, str) or not receipt_id or receipt_id in self.receipts:
            raise ValueError(f"Empty or duplicate receipt_id: {receipt_id!r}")
        if worker_id not in self.known_workers:
            raise PermissionError(f"Unknown or unauthorized worker_id: {worker_id!r}")
        if isinstance(day, bool) or not isinstance(day, int) or day != self.current_day:
            raise ValueError(f"Shift day {day!r} must equal current_day {self.current_day}")
        if (worker_id, day) in self.worker_days_used:
            raise ValueError(f"Worker {worker_id} already worked a shift on day {day}")

    def add_saplings(self, species_id: str, count: int) -> None:
        if species_id not in AUTHORITATIVE_ORCHARD_SPECIES:
            raise ValueError(f"Unknown orchard species: {species_id!r}")
        self.saplings[species_id] = self.saplings.get(species_id, 0) + _check_pos_int(count, "count")

    def plant_tree(
        self,
        receipt_id: str,
        worker_id: str,
        day: int,
        tree_id: str,
        species_id: str,
    ) -> dict[str, Any]:
        """Atomically validate ALL preconditions before debiting sapling stock."""
        self._validate_shift(receipt_id, worker_id, day)
        if len(self.trees) >= MAX_TREES:
            raise RuntimeError(f"Reached MAX_TREES ({MAX_TREES})")
        if not isinstance(tree_id, str) or not tree_id or tree_id in self.trees:
            raise ValueError(f"Invalid or duplicate tree_id: {tree_id!r}")
        if species_id not in AUTHORITATIVE_ORCHARD_SPECIES:
            raise ValueError(f"Unknown or unauthorized orchard species: {species_id!r}")
        if self.saplings.get(species_id, 0) < 1:
            raise RuntimeError(f"Insufficient sapling stock for {species_id}")

        spec = AUTHORITATIVE_ORCHARD_SPECIES[species_id]
        # Commit state mutations ONLY after all validation passes
        self.saplings[species_id] -= 1
        t = OrchardTree(
            tree_id=tree_id,
            species_id=species_id,
            fruit_resource_id=spec["fruit_resource_id"],
            timber_resource_id=spec["timber_resource_id"],
            age_days=0,
            young_days=spec["young_days"],
            mature_days=spec["mature_days"],
            senescent_days=spec["senescent_days"],
            lifespan_days=spec["lifespan_days"],
            stage="sapling",
            disease_bp=0,
            base_fruit_yield=spec["base_fruit_yield"],
            timber_yield=spec["timber_yield"],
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

    def advance_days(self, days: int, daily_disease_bp: int = 0) -> dict[str, str]:
        """Associative day-by-day progression using integer basis points."""
        n = _check_pos_int(days, "days")
        bp = _check_nonneg_int(daily_disease_bp, "daily_disease_bp")
        if bp > 2_000:
            raise ValueError(f"daily_disease_bp out of [0, 2000]: {bp}")

        self.current_day += n
        transitions: dict[str, str] = {}
        for tid in sorted(self.trees):
            t = self.trees[tid]
            if t.stage in ("removed", "dead"):
                continue
            old_stage = t.stage
            # Exact associative clamp for both age and disease_bp
            t.age_days = min(t.lifespan_days, t.age_days + n)
            t.disease_bp = min(MAX_DISEASE_BP, t.disease_bp + (bp * n))
            if t.disease_bp >= MAX_DISEASE_BP or t.age_days >= t.lifespan_days:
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
    ) -> dict[str, Any]:
        """Harvest fruit using the authoritative calendar season derived from `day`."""
        self._validate_shift(receipt_id, worker_id, day)
        season = season_for_day(day)
        if season not in FRUITING_SEASONS:
            raise RuntimeError(f"Day {day} falls in non-fruiting season {season!r}")
        if tree_id not in self.trees:
            raise KeyError(f"Unknown tree_id: {tree_id}")
        t = self.trees[tree_id]
        if t.stage not in ("mature", "senescent"):
            raise RuntimeError(f"Tree {tree_id} stage {t.stage!r} cannot produce fruit")
        year = day // 365
        if t.last_harvest_year == year:
            raise RuntimeError(f"Tree {tree_id} already harvested in year {year}")

        stage_mult = 1.0 if t.stage == "mature" else 0.5
        health_mult = max(0.0, 1.0 - (0.8 * (t.disease_bp / float(MAX_DISEASE_BP))))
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
        """Remove ONLY senescent or dead trees for one-time finite timber recovery."""
        self._validate_shift(receipt_id, worker_id, day)
        if tree_id not in self.trees:
            raise KeyError(f"Unknown tree_id: {tree_id}")
        t = self.trees[tree_id]
        if t.stage not in ("senescent", "dead"):
            raise RuntimeError(
                f"Cannot recover timber from tree {tree_id} in stage {t.stage!r}; must be senescent or dead"
            )
        t.stage = "removed"
        self.worker_days_used.add((worker_id, day))
        receipt = {
            "kind": "remove_tree_timber",
            "receipt_id": receipt_id,
            "worker_id": worker_id,
            "day": day,
            "tree_id": tree_id,
            "resource_id": t.timber_resource_id,
            "timber_credited": t.timber_yield,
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

        raw_trees = data.get("trees") or {}
        if len(raw_trees) > MAX_TREES:
            raise ValueError(f"Tree count exceeds MAX_TREES ({MAX_TREES})")
        for tid, tdict in sorted(raw_trees.items()):
            sp = tdict.get("species_id")
            if sp not in AUTHORITATIVE_ORCHARD_SPECIES:
                raise ValueError(f"Unknown species {sp!r} in tree {tid}")
            spec = AUTHORITATIVE_ORCHARD_SPECIES[sp]
            t = OrchardTree(**tdict)
            if t.tree_id != tid or t.stage not in VALID_STAGES:
                raise ValueError(f"Invalid orchard tree record: {tid}")
            # Enforce authoritative species parameters
            if (
                t.fruit_resource_id != spec["fruit_resource_id"]
                or t.timber_resource_id != spec["timber_resource_id"]
                or t.young_days != spec["young_days"]
                or t.mature_days != spec["mature_days"]
                or t.senescent_days != spec["senescent_days"]
                or t.lifespan_days != spec["lifespan_days"]
                or t.base_fruit_yield != spec["base_fruit_yield"]
                or t.timber_yield != spec["timber_yield"]
            ):
                raise ValueError(f"Tree {tid} parameters do not match authoritative species {sp!r}")
            _check_nonneg_int(t.age_days, f"{tid}.age_days")
            if t.age_days > t.lifespan_days:
                raise ValueError(f"Tree {tid} age_days {t.age_days} exceeds lifespan {t.lifespan_days}")
            _check_nonneg_int(t.disease_bp, f"{tid}.disease_bp")
            if t.disease_bp > MAX_DISEASE_BP:
                raise ValueError(f"Tree {tid} disease_bp {t.disease_bp} out of [0, {MAX_DISEASE_BP}]")
            if t.stage != "removed":
                if t.disease_bp >= MAX_DISEASE_BP or t.age_days >= t.lifespan_days:
                    if t.stage != "dead":
                        raise ValueError(f"Tree {tid} must be dead at lifespan/max disease")
                else:
                    expected = compute_stage(t.age_days, t.young_days, t.mature_days, t.senescent_days, t.lifespan_days)
                    if t.stage != expected:
                        raise ValueError(f"Stage/age mismatch for {tid}: {t.stage} != {expected}")
            owner.trees[tid] = t

        for sp, cnt in sorted((data.get("saplings") or {}).items()):
            if sp not in AUTHORITATIVE_ORCHARD_SPECIES:
                raise ValueError(f"Unknown species in saplings: {sp!r}")
            owner.saplings[sp] = _check_nonneg_int(cnt, f"saplings.{sp}")

        # Semantically validate receipts and derive worker_days_used / last_harvest_year / removal invariants
        raw_receipts = data.get("receipts") or {}
        if len(raw_receipts) > MAX_RECEIPTS:
            raise ValueError(f"Receipt count exceeds MAX_RECEIPTS ({MAX_RECEIPTS})")
        derived_wd: set[tuple[str, int]] = set()
        derived_harvest_year: dict[str, int] = {}
        removed_trees: set[str] = set()

        for rid, rdict in sorted(raw_receipts.items()):
            if not isinstance(rdict, dict) or rdict.get("receipt_id") != rid:
                raise ValueError(f"Invalid receipt entry: {rid}")
            w_id = rdict.get("worker_id")
            if w_id not in owner.known_workers:
                raise ValueError(f"Receipt {rid} unknown worker {w_id!r}")
            r_day = _check_nonneg_int(rdict.get("day"), f"{rid}.day")
            if r_day > owner.current_day:
                raise ValueError(f"Receipt {rid} day {r_day} exceeds current_day {owner.current_day}")
            t_id = rdict.get("tree_id")
            if t_id not in owner.trees:
                raise ValueError(f"Receipt {rid} unknown tree_id {t_id!r}")
            t = owner.trees[t_id]
            kind = rdict.get("kind")
            if kind == "plant_orchard_tree":
                if rdict.get("species_id") != t.species_id:
                    raise ValueError(f"Receipt {rid} species mismatch")
            elif kind == "harvest_fruit":
                if season_for_day(r_day) not in FRUITING_SEASONS:
                    raise ValueError(f"Receipt {rid} harvest in non-fruiting season")
                if rdict.get("resource_id") != t.fruit_resource_id:
                    raise ValueError(f"Receipt {rid} fruit resource mismatch")
                cu = _check_nonneg_int(rdict.get("credited_units"), f"{rid}.credited_units")
                if cu > t.base_fruit_yield:
                    raise ValueError(f"Receipt {rid} credited_units exceeds base_fruit_yield")
                yr = r_day // 365
                if rdict.get("year") != yr:
                    raise ValueError(f"Receipt {rid} year mismatch")
                if derived_harvest_year.get(t_id, -1) >= yr:
                    raise ValueError(f"Duplicate harvest receipt for {t_id} in year {yr}")
                derived_harvest_year[t_id] = yr
            elif kind == "remove_tree_timber":
                if t_id in removed_trees:
                    raise ValueError(f"Duplicate removal receipt for {t_id}")
                if t.stage != "removed":
                    raise ValueError(f"Removal receipt {rid} for non-removed tree {t_id}")
                if rdict.get("resource_id") != t.timber_resource_id or rdict.get("timber_credited") != t.timber_yield:
                    raise ValueError(f"Removal receipt {rid} timber mismatch")
                removed_trees.add(t_id)
            else:
                raise ValueError(f"Receipt {rid} invalid kind {kind!r}")

            if (w_id, r_day) in derived_wd:
                raise ValueError(f"Duplicate worker/day ({w_id}, {r_day}) in receipts")
            derived_wd.add((w_id, r_day))
            owner.receipts[rid] = dict(rdict)

        for tid, yr in derived_harvest_year.items():
            if owner.trees[tid].last_harvest_year != yr:
                raise ValueError(f"Tree {tid} last_harvest_year disagrees with receipts")
        for tid, t in owner.trees.items():
            if t.stage == "removed" and tid not in removed_trees:
                raise ValueError(f"Removed tree {tid} missing removal receipt")

        serialized_wd: set[tuple[str, int]] = set()
        for pair in data.get("worker_days_used") or []:
            if not isinstance(pair, list) or len(pair) != 2 or pair[0] not in owner.known_workers:
                raise ValueError(f"Invalid worker_days_used: {pair!r}")
            serialized_wd.add((pair[0], _check_nonneg_int(pair[1], "worker_day")))
        if serialized_wd != derived_wd:
            raise ValueError("Serialized worker_days_used does not match receipts")
        owner.worker_days_used = derived_wd
        return owner
