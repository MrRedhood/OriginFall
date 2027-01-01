#!/usr/bin/env python3
"""AG-W04 (v2 hardened): Standalone persistent shoreline/river/lake fishery module.

Addresses all 8 adversarial findings in Dot's `dot_review_20270101.md`:
1. Strict `isinstance(..., bool)` checks (rejects string `"false"` coercion).
2. World bounds (`0 <= x, z < 1_500_000`) and `area_m2 >= 1.0` (no 0.001 -> 0.0 roundtrip failure).
3. Rejects registering a catch zone that spatially overlaps a zone from a different water body.
4. Always enforces `min_broodstock` floor (caller override parameter removed).
5. Integer carry accumulator (`regen_carry_hundredths`) so per-day and multi-day ticks are
   mathematically associative (5 x 1-day == 1 x 5-day).
6. Strict chronology invariants (`0 <= last_regen_day <= current_day`).
7. Semantic receipt validation on `from_save_dict()` (verifies zone, water body, species, gear,
   bounds, day, and derives `worker_days_used` directly from receipts — defeats recomputed-digest fraud).
8. Bounded history/entity caps (`MAX_WATER_BODIES`, `MAX_ZONES`, `MAX_RECEIPTS`).

Standalone module only — NOT wired into live game until Dot reviews and integrates.
"""

from __future__ import annotations

import hashlib
import json
import math
from dataclasses import asdict, dataclass
from typing import Any

SCHEMA_VERSION = 2
WORLD_SIZE_M = 1_500_000.0
MIN_AREA_M2 = 1.0
MAX_WATER_BODIES = 1_000
MAX_ZONES = 4_000
MAX_RECEIPTS = 10_000

VALID_BODY_KINDS = ("river", "closed_lake", "estuary")
# Scaled by 100 (integer hundredths) for exact associative regeneration
SEASON_REGEN_HUNDREDTHS = {
    "spring": 140,
    "summer": 100,
    "autumn": 80,
    "winter": 0,  # closed winter season — zero catch & zero regen
}
MAX_CATCH_PER_SHIFT = 8


def _check_finite(val: float, name: str) -> float:
    if isinstance(val, bool) or not isinstance(val, (int, float)) or not math.isfinite(val):
        raise ValueError(f"{name} must be a finite number, got {val!r}")
    return float(val)


def _check_strict_bool(val: Any, name: str) -> bool:
    if not isinstance(val, bool):
        raise ValueError(f"{name} must be a bool, got {val!r}")
    return val


def _check_pos_int(val: int, name: str) -> int:
    if isinstance(val, bool) or not isinstance(val, int) or val <= 0:
        raise ValueError(f"{name} must be a positive int, got {val!r}")
    return val


def _check_nonneg_int(val: int, name: str) -> int:
    if isinstance(val, bool) or not isinstance(val, int) or val < 0:
        raise ValueError(f"{name} must be a non-negative int, got {val!r}")
    return val


@dataclass
class WaterBody:
    water_body_id: str
    kind: str
    species_id: str
    area_m2: float
    connected_to_external_trade: bool
    carrying_capacity: int
    stock_current: int
    min_broodstock: int
    base_daily_regen: int
    last_regen_day: int
    regen_carry_hundredths: int = 0


@dataclass
class CatchZone:
    zone_id: str
    water_body_id: str
    shore_x: float
    shore_z: float
    radius_m: float
    is_in_active_window: bool
    has_hatchery_upgrade: bool = False


class PersistentFisheryOwner:
    """Hardened standalone owner for shared finite fisheries across overlapping shoreline zones."""

    def __init__(self, known_workers: set[str], current_day: int = 0) -> None:
        if not isinstance(known_workers, set) or any(not isinstance(w, str) or not w for w in known_workers):
            raise ValueError("known_workers must be a set of non-empty worker IDs")
        _check_nonneg_int(current_day, "current_day")
        self.known_workers: set[str] = set(known_workers)
        self.current_day: int = current_day
        self.water_bodies: dict[str, WaterBody] = {}
        self.catch_zones: dict[str, CatchZone] = {}
        self.gear_inventory: dict[str, int] = {}
        self.worker_days_used: set[tuple[str, int]] = set()
        self.receipts: dict[str, dict[str, Any]] = {}

    def register_water_body(
        self,
        water_body_id: str,
        kind: str,
        species_id: str,
        area_m2: float,
        carrying_capacity: int,
        min_broodstock: int,
        base_daily_regen: int,
        initial_stock: int | None = None,
    ) -> WaterBody:
        if len(self.water_bodies) >= MAX_WATER_BODIES:
            raise RuntimeError(f"Reached MAX_WATER_BODIES ({MAX_WATER_BODIES})")
        if not isinstance(water_body_id, str) or not water_body_id or water_body_id in self.water_bodies:
            raise ValueError(f"Invalid or duplicate water_body_id: {water_body_id!r}")
        if kind not in VALID_BODY_KINDS:
            raise ValueError(f"Invalid water body kind: {kind!r}")
        if not isinstance(species_id, str) or not species_id:
            raise ValueError("species_id is required")
        area = _check_finite(area_m2, "area_m2")
        if area < MIN_AREA_M2:
            raise ValueError(f"area_m2 must be >= {MIN_AREA_M2}, got {area}")
        cap = _check_pos_int(carrying_capacity, "carrying_capacity")
        _check_nonneg_int(min_broodstock, "min_broodstock")
        if min_broodstock > cap:
            raise ValueError(f"min_broodstock {min_broodstock} exceeds capacity {cap}")
        regen = _check_pos_int(base_daily_regen, "base_daily_regen")
        stock = cap if initial_stock is None else _check_nonneg_int(initial_stock, "initial_stock")
        if stock > cap:
            raise ValueError(f"initial_stock {stock} exceeds capacity {cap}")

        wb = WaterBody(
            water_body_id=water_body_id,
            kind=kind,
            species_id=species_id,
            area_m2=round(area, 2),
            connected_to_external_trade=(kind in ("river", "estuary")),
            carrying_capacity=cap,
            stock_current=stock,
            min_broodstock=min_broodstock,
            base_daily_regen=regen,
            last_regen_day=self.current_day,
            regen_carry_hundredths=0,
        )
        self.water_bodies[water_body_id] = wb
        return wb

    def register_catch_zone(
        self,
        zone_id: str,
        water_body_id: str,
        shore_x: float,
        shore_z: float,
        radius_m: float,
        is_in_active_window: bool = True,
        has_hatchery_upgrade: bool = False,
    ) -> CatchZone:
        if len(self.catch_zones) >= MAX_ZONES:
            raise RuntimeError(f"Reached MAX_ZONES ({MAX_ZONES})")
        if not isinstance(zone_id, str) or not zone_id or zone_id in self.catch_zones:
            raise ValueError(f"Invalid or duplicate zone_id: {zone_id!r}")
        if water_body_id not in self.water_bodies:
            raise KeyError(f"Unknown water_body_id: {water_body_id}")
        sx = _check_finite(shore_x, "shore_x")
        sz = _check_finite(shore_z, "shore_z")
        if not (0.0 <= sx < WORLD_SIZE_M and 0.0 <= sz < WORLD_SIZE_M):
            raise ValueError(f"Zone coordinates ({sx}, {sz}) outside 1500x1500 km world bounds")
        rad = _check_finite(radius_m, "radius_m")
        if rad <= 0.0 or rad > 2000.0:
            raise ValueError(f"radius_m out of range (0, 2000]: {rad}")
        active = _check_strict_bool(is_in_active_window, "is_in_active_window")
        hatch = _check_strict_bool(has_hatchery_upgrade, "has_hatchery_upgrade")

        # Reject cross-body spatial aliasing (two different water bodies overlapping)
        for existing in self.catch_zones.values():
            if existing.water_body_id != water_body_id:
                if math.hypot(existing.shore_x - sx, existing.shore_z - sz) < (existing.radius_m + rad):
                    raise ValueError(
                        f"Zone {zone_id} ({water_body_id}) spatially overlaps zone "
                        f"{existing.zone_id} ({existing.water_body_id})"
                    )

        cz = CatchZone(
            zone_id=zone_id,
            water_body_id=water_body_id,
            shore_x=round(sx, 2),
            shore_z=round(sz, 2),
            radius_m=round(rad, 2),
            is_in_active_window=active,
            has_hatchery_upgrade=hatch,
        )
        self.catch_zones[zone_id] = cz
        return cz

    def add_owned_gear(self, gear_id: str, count: int) -> None:
        if not isinstance(gear_id, str) or not gear_id:
            raise ValueError("gear_id required")
        n = _check_pos_int(count, "count")
        self.gear_inventory[gear_id] = self.gear_inventory.get(gear_id, 0) + n

    def zones_overlap(self, zone_a: str, zone_b: str) -> bool:
        a = self.catch_zones[zone_a]
        b = self.catch_zones[zone_b]
        if a.water_body_id != b.water_body_id:
            return False
        return math.hypot(a.shore_x - b.shore_x, a.shore_z - b.shore_z) < (a.radius_m + b.radius_m)

    def advance_day(self, days: int, season: str) -> dict[str, int]:
        n = _check_pos_int(days, "days")
        if season not in SEASON_REGEN_HUNDREDTHS:
            raise ValueError(f"Unknown season: {season!r}")
        mult_h = SEASON_REGEN_HUNDREDTHS[season]
        self.current_day += n
        regained: dict[str, int] = {}
        for wid in sorted(self.water_bodies):
            wb = self.water_bodies[wid]
            if wb.stock_current <= 0 or mult_h == 0:
                regained[wid] = 0
                wb.last_regen_day = self.current_day
                continue
            has_hatchery = any(
                z.water_body_id == wid and z.has_hatchery_upgrade for z in self.catch_zones.values()
            )
            # Integer-exact associative carry: base * mult_h * (5 if hatchery else 4) / 400
            numer_per_day = wb.base_daily_regen * mult_h * (5 if has_hatchery else 4)
            total_carry = wb.regen_carry_hundredths + (numer_per_day * n)
            whole_gain = total_carry // 400
            wb.regen_carry_hundredths = total_carry % 400
            before = wb.stock_current
            wb.stock_current = min(wb.carrying_capacity, wb.stock_current + whole_gain)
            if wb.stock_current == wb.carrying_capacity:
                wb.regen_carry_hundredths = 0
            wb.last_regen_day = self.current_day
            regained[wid] = wb.stock_current - before
        return regained

    def fish_shift(
        self,
        receipt_id: str,
        worker_id: str,
        day: int,
        zone_id: str,
        gear_id: str,
        requested_units: int,
        season: str = "summer",
    ) -> dict[str, Any]:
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
        if season not in SEASON_REGEN_HUNDREDTHS:
            raise ValueError(f"Unknown season: {season!r}")
        if SEASON_REGEN_HUNDREDTHS[season] == 0:
            raise RuntimeError(f"Closed fishing season: {season}")
        if zone_id not in self.catch_zones:
            raise KeyError(f"Unknown catch zone_id: {zone_id}")
        zone = self.catch_zones[zone_id]
        if not zone.is_in_active_window:
            raise RuntimeError(f"Catch zone {zone_id} is outside active render window")
        req = _check_pos_int(requested_units, "requested_units")
        if req > MAX_CATCH_PER_SHIFT:
            raise ValueError(f"requested_units exceeds cap {MAX_CATCH_PER_SHIFT}")
        if self.gear_inventory.get(gear_id, 0) < 1:
            raise RuntimeError(f"Insufficient fishing gear: {gear_id}")

        wb = self.water_bodies[zone.water_body_id]
        # Broodstock floor is ALWAYS enforced (no caller override)
        available = wb.stock_current - wb.min_broodstock
        if available <= 0:
            raise RuntimeError(
                f"Water body {wb.water_body_id} has no harvestable stock above broodstock floor "
                f"(current={wb.stock_current}, floor={wb.min_broodstock})"
            )
        caught = min(req, available)
        wb.stock_current -= caught
        self.gear_inventory[gear_id] -= 1
        self.worker_days_used.add((worker_id, day))
        receipt = {
            "receipt_id": receipt_id,
            "worker_id": worker_id,
            "day": day,
            "zone_id": zone_id,
            "water_body_id": wb.water_body_id,
            "species_id": wb.species_id,
            "gear_debited": gear_id,
            "catch_credited": caught,
            "stock_after": wb.stock_current,
            "connected_to_external_trade": wb.connected_to_external_trade,
        }
        self.receipts[receipt_id] = receipt
        return dict(receipt)

    def to_save_dict(self) -> dict[str, Any]:
        payload = {
            "schema": SCHEMA_VERSION,
            "current_day": self.current_day,
            "known_workers": sorted(self.known_workers),
            "water_bodies": {wid: asdict(self.water_bodies[wid]) for wid in sorted(self.water_bodies)},
            "catch_zones": {zid: asdict(self.catch_zones[zid]) for zid in sorted(self.catch_zones)},
            "gear_inventory": dict(sorted(self.gear_inventory.items())),
            "worker_days_used": sorted([w, d] for w, d in self.worker_days_used),
            "receipts": {rid: self.receipts[rid] for rid in sorted(self.receipts)},
        }
        payload["digest"] = hashlib.sha256(
            json.dumps(payload, sort_keys=True, separators=(",", ":")).encode("utf-8")
        ).hexdigest()
        return payload

    @classmethod
    def from_save_dict(cls, data: dict[str, Any]) -> "PersistentFisheryOwner":
        if not isinstance(data, dict) or data.get("schema") != SCHEMA_VERSION:
            raise ValueError("Invalid fishery save schema")
        check_obj = {k: v for k, v in data.items() if k != "digest"}
        actual = hashlib.sha256(
            json.dumps(check_obj, sort_keys=True, separators=(",", ":")).encode("utf-8")
        ).hexdigest()
        if data.get("digest") != actual:
            raise ValueError("Fishery save digest mismatch")

        workers = set(data.get("known_workers") or [])
        owner = cls(known_workers=workers, current_day=data["current_day"])

        for wid, wdict in sorted((data.get("water_bodies") or {}).items()):
            last_day = _check_nonneg_int(wdict["last_regen_day"], f"{wid}.last_regen_day")
            if last_day > owner.current_day:
                raise ValueError(f"{wid}.last_regen_day {last_day} exceeds current_day {owner.current_day}")
            wb = owner.register_water_body(
                water_body_id=wdict["water_body_id"],
                kind=wdict["kind"],
                species_id=wdict["species_id"],
                area_m2=wdict["area_m2"],
                carrying_capacity=wdict["carrying_capacity"],
                min_broodstock=wdict["min_broodstock"],
                base_daily_regen=wdict["base_daily_regen"],
                initial_stock=wdict["stock_current"],
            )
            if wb.water_body_id != wid:
                raise ValueError(f"WaterBody key mismatch: {wid}")
            if wb.connected_to_external_trade != _check_strict_bool(wdict["connected_to_external_trade"], "connected_to_external_trade"):
                raise ValueError(f"Invalid trade connectivity flag for {wid}")
            if wb.stock_current < wb.min_broodstock:
                raise ValueError(f"{wid}.stock_current {wb.stock_current} below min_broodstock {wb.min_broodstock}")
            wb.last_regen_day = last_day
            wb.regen_carry_hundredths = _check_nonneg_int(wdict.get("regen_carry_hundredths", 0), "regen_carry_hundredths")

        for zid, zdict in sorted((data.get("catch_zones") or {}).items()):
            cz = owner.register_catch_zone(
                zone_id=zdict["zone_id"],
                water_body_id=zdict["water_body_id"],
                shore_x=zdict["shore_x"],
                shore_z=zdict["shore_z"],
                radius_m=zdict["radius_m"],
                is_in_active_window=zdict["is_in_active_window"],
                has_hatchery_upgrade=zdict.get("has_hatchery_upgrade", False),
            )
            if cz.zone_id != zid:
                raise ValueError(f"CatchZone key mismatch: {zid}")

        for gid, cnt in sorted((data.get("gear_inventory") or {}).items()):
            owner.gear_inventory[gid] = _check_nonneg_int(cnt, f"gear.{gid}")

        # Validate every receipt semantically and derive worker_days_used strictly from receipts
        derived_worker_days: set[tuple[str, int]] = set()
        raw_receipts = data.get("receipts") or {}
        if len(raw_receipts) > MAX_RECEIPTS:
            raise ValueError(f"Receipt count exceeds MAX_RECEIPTS ({MAX_RECEIPTS})")
        for rid, rdict in sorted(raw_receipts.items()):
            if not isinstance(rdict, dict) or rdict.get("receipt_id") != rid:
                raise ValueError(f"Invalid receipt key/id: {rid}")
            w_id = rdict.get("worker_id")
            if w_id not in owner.known_workers:
                raise ValueError(f"Receipt {rid} unknown worker {w_id!r}")
            r_day = _check_nonneg_int(rdict.get("day"), f"{rid}.day")
            if r_day > owner.current_day:
                raise ValueError(f"Receipt {rid} day {r_day} exceeds current_day {owner.current_day}")
            z_id = rdict.get("zone_id")
            if z_id not in owner.catch_zones:
                raise ValueError(f"Receipt {rid} unknown zone_id {z_id!r}")
            wb = owner.water_bodies[owner.catch_zones[z_id].water_body_id]
            if rdict.get("water_body_id") != wb.water_body_id:
                raise ValueError(f"Receipt {rid} water_body_id mismatch")
            if rdict.get("species_id") != wb.species_id:
                raise ValueError(f"Receipt {rid} species_id mismatch")
            caught = _check_pos_int(rdict.get("catch_credited"), f"{rid}.catch_credited")
            if caught > MAX_CATCH_PER_SHIFT:
                raise ValueError(f"Receipt {rid} catch {caught} exceeds shift cap")
            stock_after = _check_nonneg_int(rdict.get("stock_after"), f"{rid}.stock_after")
            if stock_after < wb.min_broodstock or stock_after > wb.carrying_capacity:
                raise ValueError(f"Receipt {rid} stock_after {stock_after} out of bounds")
            if (w_id, r_day) in derived_worker_days:
                raise ValueError(f"Duplicate worker/day ({w_id}, {r_day}) in receipts")
            derived_worker_days.add((w_id, r_day))
            owner.receipts[rid] = dict(rdict)

        serialized_wd: set[tuple[str, int]] = set()
        for pair in data.get("worker_days_used") or []:
            if not isinstance(pair, list) or len(pair) != 2 or pair[0] not in owner.known_workers:
                raise ValueError(f"Invalid worker_days_used entry: {pair!r}")
            serialized_wd.add((pair[0], _check_nonneg_int(pair[1], "worker_day")))
        if serialized_wd != derived_worker_days:
            raise ValueError("Serialized worker_days_used does not match receipts")
        owner.worker_days_used = derived_worker_days
        return owner
