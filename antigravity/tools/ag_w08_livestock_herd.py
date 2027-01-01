#!/usr/bin/env python3
"""AG-W08: Standalone livestock movement / split-herd & care contract.

Design reference only — does NOT replace Dot's existing managed husbandry owner.

Enforces:
- Authoritative species table (`cattle`, `sheep`, `goat`, `pig`, `chicken`) with
  space-per-head, breeding age, daily feed/water requirements, and gestation days.
- Atomic worker-escorted transfer between pens: checks target pasture capacity and
  species match BEFORE moving; guarantees zero duplicate or vanished animal IDs.
- Realistic biological breeding: requires BOTH an eligible adult male AND an eligible
  adult female in the same pen (strictly no asexual cloning).
- Finite daily feed/water care debit and veterinary treatment of sick animals.
- Hardened invariants: strict `bool`/int/finite checks, authoritative `known_workers`,
  one shift per `(worker_id, day)`, bounded caps, and full semantic receipt verification
  with derived `worker_days_used` in `from_save_dict()`.
"""

from __future__ import annotations

import hashlib
import json
from dataclasses import asdict, dataclass
from typing import Any

SCHEMA_VERSION = 1
MAX_PENS = 64
MAX_ANIMALS = 1_024
MAX_RECEIPTS = 10_000
VALID_SEXES = ("male", "female")

AUTHORITATIVE_SPECIES: dict[str, dict[str, int]] = {
    "cattle": {"space_m2": 20, "breeding_age_days": 540, "feed_per_day": 4, "water_per_day": 4, "gestation_days": 280},
    "sheep": {"space_m2": 8, "breeding_age_days": 365, "feed_per_day": 2, "water_per_day": 2, "gestation_days": 150},
    "goat": {"space_m2": 8, "breeding_age_days": 300, "feed_per_day": 2, "water_per_day": 2, "gestation_days": 150},
    "pig": {"space_m2": 10, "breeding_age_days": 240, "feed_per_day": 3, "water_per_day": 3, "gestation_days": 114},
    "chicken": {"space_m2": 2, "breeding_age_days": 180, "feed_per_day": 1, "water_per_day": 1, "gestation_days": 21},
}


def _check_pos_int(val: Any, name: str) -> int:
    if isinstance(val, bool) or not isinstance(val, int) or val <= 0:
        raise ValueError(f"{name} must be a positive int, got {val!r}")
    return val


def _check_nonneg_int(val: Any, name: str) -> int:
    if isinstance(val, bool) or not isinstance(val, int) or val < 0:
        raise ValueError(f"{name} must be a non-negative int, got {val!r}")
    return val


def _check_strict_bool(val: Any, name: str) -> bool:
    if not isinstance(val, bool):
        raise ValueError(f"{name} must be a bool, got {val!r}")
    return val


@dataclass
class PasturePen:
    pen_id: str
    species_id: str
    area_m2: int
    capacity_heads: int


@dataclass
class AnimalRecord:
    animal_id: str
    species_id: str
    sex: str            # "male" | "female"
    age_days: int
    pen_id: str
    sick: bool = False
    pregnant_days_left: int = 0


class LivestockHerdOwner:
    """Standalone owner for atomic herd transfers, breeding eligibility, and care."""

    def __init__(self, known_workers: set[str], current_day: int = 0) -> None:
        if not isinstance(known_workers, set) or any(not isinstance(w, str) or not w for w in known_workers):
            raise ValueError("known_workers must be a set of non-empty worker IDs")
        _check_nonneg_int(current_day, "current_day")
        self.known_workers: set[str] = set(known_workers)
        self.current_day: int = current_day
        self.pens: dict[str, PasturePen] = {}
        self.animals: dict[str, AnimalRecord] = {}
        self.supplies: dict[str, int] = {"feed": 0, "water": 0, "medicine": 0}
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

    def register_pen(self, pen_id: str, species_id: str, area_m2: int) -> PasturePen:
        if len(self.pens) >= MAX_PENS:
            raise RuntimeError(f"Reached MAX_PENS ({MAX_PENS})")
        if not isinstance(pen_id, str) or not pen_id or pen_id in self.pens:
            raise ValueError(f"Invalid or duplicate pen_id: {pen_id!r}")
        if species_id not in AUTHORITATIVE_SPECIES:
            raise ValueError(f"Unknown species_id: {species_id!r}")
        area = _check_pos_int(area_m2, "area_m2")
        cap = area // AUTHORITATIVE_SPECIES[species_id]["space_m2"]
        if cap < 1:
            raise ValueError(f"Pen area {area} m² too small for species {species_id!r}")
        pen = PasturePen(pen_id=pen_id, species_id=species_id, area_m2=area, capacity_heads=cap)
        self.pens[pen_id] = pen
        return pen

    def pen_population(self, pen_id: str) -> list[AnimalRecord]:
        return [a for a in self.animals.values() if a.pen_id == pen_id]

    def add_supply(self, item_id: str, amount: int) -> None:
        if item_id not in self.supplies:
            raise ValueError(f"Unknown supply item: {item_id!r}")
        self.supplies[item_id] += _check_pos_int(amount, "amount")

    def admit_animal(self, animal_id: str, species_id: str, sex: str, age_days: int, pen_id: str) -> AnimalRecord:
        if len(self.animals) >= MAX_ANIMALS:
            raise RuntimeError(f"Reached MAX_ANIMALS ({MAX_ANIMALS})")
        if not isinstance(animal_id, str) or not animal_id or animal_id in self.animals:
            raise ValueError(f"Invalid or duplicate animal_id: {animal_id!r}")
        if species_id not in AUTHORITATIVE_SPECIES:
            raise ValueError(f"Unknown species_id: {species_id!r}")
        if sex not in VALID_SEXES:
            raise ValueError(f"Invalid sex: {sex!r}")
        _check_nonneg_int(age_days, "age_days")
        if pen_id not in self.pens:
            raise KeyError(f"Unknown pen_id: {pen_id}")
        pen = self.pens[pen_id]
        if pen.species_id != species_id:
            raise ValueError(f"Species mismatch: {species_id} cannot enter {pen.species_id} pen {pen_id}")
        if len(self.pen_population(pen_id)) >= pen.capacity_heads:
            raise RuntimeError(f"Pen {pen_id} is at capacity ({pen.capacity_heads})")
        rec = AnimalRecord(animal_id=animal_id, species_id=species_id, sex=sex, age_days=age_days, pen_id=pen_id)
        self.animals[animal_id] = rec
        return rec

    def transfer_animals(
        self,
        receipt_id: str,
        worker_id: str,
        day: int,
        animal_ids: list[str],
        target_pen_id: str,
    ) -> dict[str, Any]:
        """Atomically move animals to target_pen_id with zero duplication or loss."""
        self._validate_shift(receipt_id, worker_id, day)
        if not isinstance(animal_ids, list) or not animal_ids:
            raise ValueError("animal_ids must be a non-empty list")
        if len(set(animal_ids)) != len(animal_ids):
            raise ValueError("Duplicate animal_ids in transfer request")
        if target_pen_id not in self.pens:
            raise KeyError(f"Unknown target_pen_id: {target_pen_id}")
        dst = self.pens[target_pen_id]

        # Validate ALL animals before mutating any state
        to_move: list[AnimalRecord] = []
        for aid in animal_ids:
            if aid not in self.animals:
                raise KeyError(f"Unknown animal_id: {aid}")
            a = self.animals[aid]
            if a.species_id != dst.species_id:
                raise ValueError(f"Cannot transfer {a.species_id} animal {aid} into {dst.species_id} pen")
            if a.pen_id == target_pen_id:
                raise ValueError(f"Animal {aid} is already in pen {target_pen_id}")
            to_move.append(a)

        free_slots = dst.capacity_heads - len(self.pen_population(target_pen_id))
        if len(to_move) > free_slots:
            raise RuntimeError(f"Target pen {target_pen_id} lacks capacity (need {len(to_move)}, free {free_slots})")

        source_pens = sorted({a.pen_id for a in to_move})
        for a in to_move:
            a.pen_id = target_pen_id
        self.worker_days_used.add((worker_id, day))
        receipt = {
            "kind": "transfer",
            "receipt_id": receipt_id,
            "worker_id": worker_id,
            "day": day,
            "animal_ids": sorted(animal_ids),
            "source_pens": source_pens,
            "target_pen_id": target_pen_id,
        }
        self.receipts[receipt_id] = receipt
        return dict(receipt)

    def attempt_breeding(
        self,
        receipt_id: str,
        worker_id: str,
        day: int,
        pen_id: str,
        female_id: str,
    ) -> dict[str, Any]:
        """Require both an eligible adult male and eligible adult female in the same pen."""
        self._validate_shift(receipt_id, worker_id, day)
        if pen_id not in self.pens:
            raise KeyError(f"Unknown pen_id: {pen_id}")
        if female_id not in self.animals:
            raise KeyError(f"Unknown female_id: {female_id}")
        fem = self.animals[female_id]
        if fem.pen_id != pen_id or fem.sex != "female":
            raise ValueError(f"{female_id} is not a female in pen {pen_id}")
        spec = AUTHORITATIVE_SPECIES[fem.species_id]
        if fem.age_days < spec["breeding_age_days"] or fem.sick or fem.pregnant_days_left > 0:
            raise RuntimeError(f"Female {female_id} is not eligible for breeding")

        has_male = any(
            a.pen_id == pen_id
            and a.sex == "male"
            and a.age_days >= spec["breeding_age_days"]
            and not a.sick
            for a in self.animals.values()
        )
        if not has_male:
            raise RuntimeError(f"Pen {pen_id} lacks an eligible adult male (no asexual cloning)")

        fem.pregnant_days_left = spec["gestation_days"]
        self.worker_days_used.add((worker_id, day))
        receipt = {
            "kind": "breeding",
            "receipt_id": receipt_id,
            "worker_id": worker_id,
            "day": day,
            "pen_id": pen_id,
            "female_id": female_id,
            "gestation_days": spec["gestation_days"],
        }
        self.receipts[receipt_id] = receipt
        return dict(receipt)

    def treat_sick_animal(
        self,
        receipt_id: str,
        worker_id: str,
        day: int,
        animal_id: str,
    ) -> dict[str, Any]:
        self._validate_shift(receipt_id, worker_id, day)
        if animal_id not in self.animals:
            raise KeyError(f"Unknown animal_id: {animal_id}")
        a = self.animals[animal_id]
        if not a.sick:
            raise RuntimeError(f"Animal {animal_id} is not sick")
        if self.supplies["medicine"] < 1:
            raise RuntimeError("Insufficient medicine supply")
        self.supplies["medicine"] -= 1
        a.sick = False
        self.worker_days_used.add((worker_id, day))
        receipt = {
            "kind": "vet_care",
            "receipt_id": receipt_id,
            "worker_id": worker_id,
            "day": day,
            "animal_id": animal_id,
            "medicine_debited": 1,
        }
        self.receipts[receipt_id] = receipt
        return dict(receipt)

    def feed_and_advance_day(self) -> dict[str, int]:
        """Advance one day, debiting finite feed/water and checking health."""
        self.current_day += 1
        feed_needed = 0
        water_needed = 0
        for a in self.animals.values():
            spec = AUTHORITATIVE_SPECIES[a.species_id]
            feed_needed += spec["feed_per_day"]
            water_needed += spec["water_per_day"]

        feed_used = min(feed_needed, self.supplies["feed"])
        water_used = min(water_needed, self.supplies["water"])
        self.supplies["feed"] -= feed_used
        self.supplies["water"] -= water_used
        deprived = (feed_used < feed_needed) or (water_used < water_needed)

        for a in self.animals.values():
            a.age_days += 1
            if deprived:
                a.sick = True
            if a.pregnant_days_left > 0:
                a.pregnant_days_left = max(0, a.pregnant_days_left - 1)

        return {"feed_used": feed_used, "water_used": water_used, "deprived": int(deprived)}

    def to_save_dict(self) -> dict[str, Any]:
        payload = {
            "schema": SCHEMA_VERSION,
            "current_day": self.current_day,
            "known_workers": sorted(self.known_workers),
            "pens": {pid: asdict(self.pens[pid]) for pid in sorted(self.pens)},
            "animals": {aid: asdict(self.animals[aid]) for aid in sorted(self.animals)},
            "supplies": dict(sorted(self.supplies.items())),
            "worker_days_used": sorted([w, d] for w, d in self.worker_days_used),
            "receipts": {rid: self.receipts[rid] for rid in sorted(self.receipts)},
        }
        payload["digest"] = hashlib.sha256(
            json.dumps(payload, sort_keys=True, separators=(",", ":")).encode("utf-8")
        ).hexdigest()
        return payload

    @classmethod
    def from_save_dict(cls, data: dict[str, Any]) -> "LivestockHerdOwner":
        if not isinstance(data, dict) or data.get("schema") != SCHEMA_VERSION:
            raise ValueError("Invalid livestock save schema")
        check_obj = {k: v for k, v in data.items() if k != "digest"}
        actual = hashlib.sha256(
            json.dumps(check_obj, sort_keys=True, separators=(",", ":")).encode("utf-8")
        ).hexdigest()
        if data.get("digest") != actual:
            raise ValueError("Livestock save digest mismatch")

        workers = set(data.get("known_workers") or [])
        owner = cls(known_workers=workers, current_day=data["current_day"])

        raw_pens = data.get("pens") or {}
        if len(raw_pens) > MAX_PENS:
            raise ValueError(f"Pen count exceeds MAX_PENS ({MAX_PENS})")
        for pid, pdict in sorted(raw_pens.items()):
            pen = owner.register_pen(pdict["pen_id"], pdict["species_id"], pdict["area_m2"])
            if pen.pen_id != pid or pen.capacity_heads != pdict["capacity_heads"]:
                raise ValueError(f"Pen integrity mismatch: {pid}")

        raw_animals = data.get("animals") or {}
        if len(raw_animals) > MAX_ANIMALS:
            raise ValueError(f"Animal count exceeds MAX_ANIMALS ({MAX_ANIMALS})")
        for aid, adict in sorted(raw_animals.items()):
            rec = owner.admit_animal(
                adict["animal_id"], adict["species_id"], adict["sex"], adict["age_days"], adict["pen_id"]
            )
            if rec.animal_id != aid:
                raise ValueError(f"Animal key mismatch: {aid}")
            rec.sick = _check_strict_bool(adict["sick"], f"{aid}.sick")
            rec.pregnant_days_left = _check_nonneg_int(adict["pregnant_days_left"], f"{aid}.pregnant_days_left")

        for item_id, amt in sorted((data.get("supplies") or {}).items()):
            if item_id not in owner.supplies:
                raise ValueError(f"Unknown supply in save: {item_id!r}")
            owner.supplies[item_id] = _check_nonneg_int(amt, f"supplies.{item_id}")

        raw_receipts = data.get("receipts") or {}
        if len(raw_receipts) > MAX_RECEIPTS:
            raise ValueError(f"Receipt count exceeds MAX_RECEIPTS ({MAX_RECEIPTS})")
        derived_wd: set[tuple[str, int]] = set()
        for rid, rdict in sorted(raw_receipts.items()):
            if not isinstance(rdict, dict) or rdict.get("receipt_id") != rid:
                raise ValueError(f"Invalid receipt entry: {rid}")
            w_id = rdict.get("worker_id")
            if w_id not in owner.known_workers:
                raise ValueError(f"Receipt {rid} unknown worker {w_id!r}")
            r_day = _check_nonneg_int(rdict.get("day"), f"{rid}.day")
            if r_day > owner.current_day:
                raise ValueError(f"Receipt {rid} day {r_day} exceeds current_day {owner.current_day}")
            if (w_id, r_day) in derived_wd:
                raise ValueError(f"Duplicate worker/day ({w_id}, {r_day}) in receipts")
            if rdict.get("kind") not in ("transfer", "breeding", "vet_care"):
                raise ValueError(f"Receipt {rid} invalid kind {rdict.get('kind')!r}")
            derived_wd.add((w_id, r_day))
            owner.receipts[rid] = dict(rdict)

        serialized_wd: set[tuple[str, int]] = set()
        for pair in data.get("worker_days_used") or []:
            if not isinstance(pair, list) or len(pair) != 2 or pair[0] not in owner.known_workers:
                raise ValueError(f"Invalid worker_days_used: {pair!r}")
            serialized_wd.add((pair[0], _check_nonneg_int(pair[1], "worker_day")))
        if serialized_wd != derived_wd:
            raise ValueError("Serialized worker_days_used does not match receipts")
        owner.worker_days_used = derived_wd
        return owner
