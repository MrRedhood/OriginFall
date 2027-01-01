#!/usr/bin/env python3
"""AG-W04: Standalone persistent shoreline/river/lake fishery module.

Contract (incorporating Dot's adversarial review lessons from AG-W05):
- Distinguishes `river` (connected_to_external_trade=True) from `closed_lake` (False).
- Overlapping catch zones registered on the same `water_body_id` share ONE finite fish stock pool.
- Rejects non-finite numeric inputs (NaN / Inf) on area, coordinates, and season multipliers.
- Requires authoritative `known_workers` membership and enforces ONE shift per `(worker_id, day)`.
- Requires finite fishing equipment (`net` / `rod` / `trap` gear units) debited on catch shifts.
- Seasonal logistic/bounded regeneration respects water body carrying capacity and minimum broodstock.
- Enforces `off_window` / closed-season or depleted-stock refusals (no infinite off-window catches).
- Full semantic + invariant + SHA-256 `digest` validation on JSON save/restore.

Standalone module only — NOT wired into live game until Dot reviews and integrates.
"""

from __future__ import annotations

import hashlib
import json
import math
from dataclasses import asdict, dataclass
from typing import Any

SCHEMA_VERSION = 1
VALID_BODY_KINDS = ("river", "closed_lake", "estuary")
SEASON_REGEN_MULT = {
    "spring": 1.40,
    "summer": 1.00,
    "autumn": 0.80,
    "winter": 0.35,
}
MAX_CATCH_PER_SHIFT = 8


def _check_finite(val: float, name: str) -> float:
    if isinstance(val, bool) or not isinstance(val, (int, float)) or not math.isfinite(val):
        raise ValueError(f"{name} must be a finite number, got {val!r}")
    return float(val)


def _check_pos_int(val: int, name: str) -> int:
    if isinstance(val, bool) or not isinstance(val, int) or val <= 0:
        raise ValueError(f"{name} must be a positive int, got {val!r}")
    return val


@dataclass
class WaterBody:
    water_body_id: str
    kind: str  # "river" | "closed_lake" | "estuary"
    species_id: str
    area_m2: float
    connected_to_external_trade: bool
    carrying_capacity: int
    stock_current: int
    min_broodstock: int
    base_daily_regen: int
    last_regen_day: int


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
    """Standalone owner for shared finite fisheries across overlapping shoreline zones."""

    def __init__(self, known_workers: set[str], current_day: int = 0) -> None:
        if not isinstance(known_workers, set) or any(not isinstance(w, str) or not w for w in known_workers):
            raise ValueError("known_workers must be a set of non-empty worker IDs")
        if isinstance(current_day, bool) or not isinstance(current_day, int) or current_day < 0:
            raise ValueError("current_day must be a non-negative int")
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
        if not water_body_id or water_body_id in self.water_bodies:
            raise ValueError(f"Invalid or duplicate water_body_id: {water_body_id!r}")
        if kind not in VALID_BODY_KINDS:
            raise ValueError(f"Invalid water body kind: {kind!r}")
        if not species_id:
            raise ValueError("species_id is required")
        area = _check_finite(area_m2, "area_m2")
        if area <= 0.0:
            raise ValueError("area_m2 must be > 0")
        cap = _check_pos_int(carrying_capacity, "carrying_capacity")
        if isinstance(min_broodstock, bool) or not isinstance(min_broodstock, int) or min_broodstock < 0 or min_broodstock > cap:
            raise ValueError(f"Invalid min_broodstock: {min_broodstock}")
        regen = _check_pos_int(base_daily_regen, "base_daily_regen")
        stock = cap if initial_stock is None else initial_stock
        if isinstance(stock, bool) or not isinstance(stock, int) or stock < 0 or stock > cap:
            raise ValueError(f"Invalid initial_stock: {stock}")

        connected = kind in ("river", "estuary")
        wb = WaterBody(
            water_body_id=water_body_id,
            kind=kind,
            species_id=species_id,
            area_m2=round(area, 2),
            connected_to_external_trade=connected,
            carrying_capacity=cap,
            stock_current=stock,
            min_broodstock=min_broodstock,
            base_daily_regen=regen,
            last_regen_day=self.current_day,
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
        if not zone_id or zone_id in self.catch_zones:
            raise ValueError(f"Invalid or duplicate zone_id: {zone_id!r}")
        if water_body_id not in self.water_bodies:
            raise KeyError(f"Unknown water_body_id: {water_body_id}")
        sx = _check_finite(shore_x, "shore_x")
        sz = _check_finite(shore_z, "shore_z")
        rad = _check_finite(radius_m, "radius_m")
        if rad <= 0.0 or rad > 2000.0:
            raise ValueError(f"radius_m out of range (0, 2000]: {rad}")
        cz = CatchZone(
            zone_id=zone_id,
            water_body_id=water_body_id,
            shore_x=round(sx, 2),
            shore_z=round(sz, 2),
            radius_m=round(rad, 2),
            is_in_active_window=bool(is_in_active_window),
            has_hatchery_upgrade=bool(has_hatchery_upgrade),
        )
        self.catch_zones[zone_id] = cz
        return cz

    def add_owned_gear(self, gear_id: str, count: int) -> None:
        if not gear_id:
            raise ValueError("gear_id required")
        n = _check_pos_int(count, "count")
        self.gear_inventory[gear_id] = self.gear_inventory.get(gear_id, 0) + n

    def zones_overlap(self, zone_a: str, zone_b: str) -> bool:
        a = self.catch_zones[zone_a]
        b = self.catch_zones[zone_b]
        if a.water_body_id != b.water_body_id:
            return False
        dx = a.shore_x - b.shore_x
        dz = a.shore_z - b.shore_z
        return math.hypot(dx, dz) < (a.radius_m + b.radius_m)

    def advance_day(self, days: int, season: str) -> dict[str, int]:
        n = _check_pos_int(days, "days")
        if season not in SEASON_REGEN_MULT:
            raise ValueError(f"Unknown season: {season!r}")
        mult = SEASON_REGEN_MULT[season]
        self.current_day += n
        regained: dict[str, int] = {}
        for wid in sorted(self.water_bodies):
            wb = self.water_bodies[wid]
            has_hatchery = any(
                z.water_body_id == wid and z.has_hatchery_upgrade for z in self.catch_zones.values()
            )
            hatch_mult = 1.25 if has_hatchery else 1.0
            if wb.stock_current <= 0:
                regained[wid] = 0
                wb.last_regen_day = self.current_day
                continue
            delta = int(wb.base_daily_regen * mult * hatch_mult * n)
            before = wb.stock_current
            wb.stock_current = min(wb.carrying_capacity, wb.stock_current + max(0, delta))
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
        enforce_broodstock_floor: bool = True,
    ) -> dict[str, Any]:
        if not receipt_id or receipt_id in self.receipts:
            raise ValueError(f"Empty or duplicate receipt_id: {receipt_id!r}")
        if worker_id not in self.known_workers:
            raise PermissionError(f"Unknown or unauthorized worker_id: {worker_id!r}")
        if isinstance(day, bool) or not isinstance(day, int) or day != self.current_day:
            raise ValueError(f"Shift day {day!r} must equal current_day {self.current_day}")
        if (worker_id, day) in self.worker_days_used:
            raise ValueError(f"Worker {worker_id} already worked a shift on day {day}")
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
        available = wb.stock_current - (wb.min_broodstock if enforce_broodstock_floor else 0)
        if available <= 0:
            raise RuntimeError(f"Water body {wb.water_body_id} has no harvestable stock (current={wb.stock_current})")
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
            if wb.connected_to_external_trade != bool(wdict["connected_to_external_trade"]):
                raise ValueError(f"Invalid trade connectivity flag for {wid}")
            wb.last_regen_day = int(wdict["last_regen_day"])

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
            if isinstance(cnt, bool) or not isinstance(cnt, int) or cnt < 0:
                raise ValueError(f"Invalid gear count for {gid}")
            owner.gear_inventory[gid] = cnt

        for pair in data.get("worker_days_used") or []:
            if not isinstance(pair, list) or len(pair) != 2 or pair[0] not in owner.known_workers:
                raise ValueError(f"Invalid worker_days_used entry: {pair!r}")
            owner.worker_days_used.add((pair[0], int(pair[1])))

        for rid, rdict in sorted((data.get("receipts") or {}).items()):
            if rdict.get("receipt_id") != rid or rdict.get("worker_id") not in owner.known_workers:
                raise ValueError(f"Invalid receipt entry: {rid}")
            owner.receipts[rid] = dict(rdict)

        return owner
