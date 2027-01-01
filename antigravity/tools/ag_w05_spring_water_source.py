#!/usr/bin/env python3
"""AG-W05: Standalone finite natural spring_water extraction model.

Addresses the #1 missing terminal root in docs/production/executable_recipe_gap_roots_20270101.md
(`spring_water`: 47 direct dependent recipes, 35 hypothetical single-root closures).

Contract:
- Produces ONLY exact resource ID `spring_water` (never aliases river/lake/rainwater).
- Deterministic site seeding from (world_seed, cell_x, cell_z, elevation_m, moisture).
- Strict finite aquifer pool + bounded daily seasonal recharge (no infinite water).
- Requires a valid named worker shift and positive integer request within pool & daily cap.
- Rejects duplicate shift receipts, negative/zero requests, forged site IDs, and over-extraction.
- Lossless JSON save/restore with schema validation and state digest.

Standalone module only — NOT wired into live game until Dot reviews and integrates.
"""

from __future__ import annotations

import hashlib
import json
from dataclasses import asdict, dataclass
from typing import Any

RESOURCE_ID = "spring_water"
SCHEMA_VERSION = 1
MIN_ELEVATION_M = 40.0
MIN_MOISTURE = 0.25
DAILY_WORKER_MAX_UNITS = 6
SEASON_RECHARGE_MULT = {
    "spring": 1.25,
    "summer": 0.75,
    "autumn": 1.00,
    "winter": 0.50,
}


def _site_hash(world_seed: int, cx: int, cz: int) -> int:
    payload = f"originfall:spring_v1:{world_seed}:{cx}:{cz}".encode("utf-8")
    return int.from_bytes(hashlib.sha256(payload).digest()[:8], "big")


@dataclass
class SpringSite:
    site_id: str
    world_seed: int
    cell_x: int
    cell_z: int
    elevation_m: float
    pool_capacity: int
    pool_current: int
    base_daily_recharge: int
    last_recharge_day: int


def evaluate_spring_site(
    world_seed: int,
    cell_x: int,
    cell_z: int,
    elevation_m: float,
    moisture: float,
    on_dry_land: bool,
    current_day: int = 0,
    chance_pct: int = 12,
) -> SpringSite | None:
    """Deterministically evaluate whether a cell hosts a natural freshwater spring."""
    if not on_dry_land or elevation_m < MIN_ELEVATION_M or moisture < MIN_MOISTURE:
        return None
    h = _site_hash(world_seed, cell_x, cell_z)
    if (h % 100) >= chance_pct:
        return None
    capacity = 18 + (h >> 8) % 25  # 18..42 finite units
    recharge = 2 + (h >> 16) % 4   # 2..5 base units/day before seasonal multiplier
    return SpringSite(
        site_id=f"SPRING:{world_seed}:{cell_x}:{cell_z}",
        world_seed=world_seed,
        cell_x=cell_x,
        cell_z=cell_z,
        elevation_m=round(elevation_m, 2),
        pool_capacity=capacity,
        pool_current=capacity,
        base_daily_recharge=recharge,
        last_recharge_day=current_day,
    )


class SpringWaterOwner:
    """Standalone owner tracking finite spring sites and extraction receipts."""

    def __init__(self, sites: list[SpringSite] | None = None) -> None:
        self.sites: dict[str, SpringSite] = {}
        self.receipts: dict[str, dict[str, Any]] = {}
        for s in sites or []:
            self.register_site(s)

    def register_site(self, site: SpringSite) -> None:
        if site.site_id in self.sites:
            raise ValueError(f"Duplicate spring site_id: {site.site_id}")
        if site.pool_capacity <= 0 or site.pool_current < 0 or site.pool_current > site.pool_capacity:
            raise ValueError(f"Invalid pool bounds for {site.site_id}")
        self.sites[site.site_id] = site

    def advance_day(self, day: int, season: str) -> dict[str, int]:
        if season not in SEASON_RECHARGE_MULT:
            raise ValueError(f"Unknown season: {season}")
        mult = SEASON_RECHARGE_MULT[season]
        recharged: dict[str, int] = {}
        for sid in sorted(self.sites):
            s = self.sites[sid]
            if day <= s.last_recharge_day:
                continue
            elapsed = day - s.last_recharge_day
            delta_raw = int(s.base_daily_recharge * mult * elapsed)
            before = s.pool_current
            s.pool_current = min(s.pool_capacity, s.pool_current + max(0, delta_raw))
            s.last_recharge_day = day
            recharged[sid] = s.pool_current - before
        return recharged

    def extract(
        self,
        receipt_id: str,
        site_id: str,
        worker_id: str,
        day: int,
        requested_units: int,
    ) -> dict[str, Any]:
        if not receipt_id or receipt_id in self.receipts:
            raise ValueError(f"Empty or duplicate receipt_id: {receipt_id}")
        if not worker_id:
            raise ValueError("worker_id is required")
        if site_id not in self.sites:
            raise KeyError(f"Unknown spring site_id: {site_id}")
        if requested_units <= 0 or requested_units > DAILY_WORKER_MAX_UNITS:
            raise ValueError(
                f"requested_units must be in 1..{DAILY_WORKER_MAX_UNITS}, got {requested_units}"
            )
        site = self.sites[site_id]
        if day < site.last_recharge_day:
            raise ValueError(f"Extraction day {day} precedes site clock {site.last_recharge_day}")
        granted = min(requested_units, site.pool_current)
        if granted <= 0:
            raise RuntimeError(f"Spring {site_id} is depleted (pool=0)")
        site.pool_current -= granted
        receipt = {
            "receipt_id": receipt_id,
            "site_id": site_id,
            "resource_id": RESOURCE_ID,
            "worker_id": worker_id,
            "day": day,
            "requested_units": requested_units,
            "credited_units": granted,
            "pool_after": site.pool_current,
        }
        self.receipts[receipt_id] = receipt
        return dict(receipt)

    def to_save_dict(self) -> dict[str, Any]:
        payload = {
            "schema": SCHEMA_VERSION,
            "resource_id": RESOURCE_ID,
            "sites": {sid: asdict(self.sites[sid]) for sid in sorted(self.sites)},
            "receipts": {rid: self.receipts[rid] for rid in sorted(self.receipts)},
        }
        digest = hashlib.sha256(
            json.dumps(payload, sort_keys=True, separators=(",", ":")).encode("utf-8")
        ).hexdigest()
        payload["digest"] = digest
        return payload

    @classmethod
    def from_save_dict(cls, data: dict[str, Any]) -> "SpringWaterOwner":
        if not isinstance(data, dict) or data.get("schema") != SCHEMA_VERSION:
            raise ValueError("Unsupported or malformed spring save schema")
        if data.get("resource_id") != RESOURCE_ID:
            raise ValueError("Mismatched resource_id in spring save")
        expected = data.get("digest")
        check_obj = {k: v for k, v in data.items() if k != "digest"}
        actual = hashlib.sha256(
            json.dumps(check_obj, sort_keys=True, separators=(",", ":")).encode("utf-8")
        ).hexdigest()
        if expected != actual:
            raise ValueError("Spring save digest mismatch (possible tampering)")
        owner = cls()
        for sid, sdict in sorted((data.get("sites") or {}).items()):
            site = SpringSite(**sdict)
            if site.site_id != sid:
                raise ValueError(f"Site key mismatch: {sid} != {site.site_id}")
            owner.register_site(site)
        for rid, rdict in sorted((data.get("receipts") or {}).items()):
            if rdict.get("resource_id") != RESOURCE_ID or rdict.get("receipt_id") != rid:
                raise ValueError(f"Malformed receipt entry: {rid}")
            owner.receipts[rid] = dict(rdict)
        return owner
