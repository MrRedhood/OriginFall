#!/usr/bin/env python3
"""AG-W06 (v2 hardened): Standalone crop infestation & rotation interaction module.

Addresses all 5 adversarial findings in Dot's `dot_review_20270101.md`:
1. Authoritative crop-to-family lookup (`AUTHORITATIVE_CROP_FAMILIES`) — rejects caller-invented families.
2. No free same-day rotation cycling: `rotate_plot()` requires a valid worker shift, rejects
   rotating an uncleared/unharvested plot, and only grants rotation mitigation once per completed
   prior cycle (cannot alternate clicks to zero infestation).
3. Rejects clearing an already-cleared plot (no double-clear).
4. Bounded `MAX_ACTIVE_PLOTS = 128` (matching `city_crop_farms.gd`) and O(N) spatial-bucket
   neighbor lookup (no quadratic scan).
5. Strict semantic receipt validation in `from_save_dict()` with `worker_days_used` derived
   directly from receipts (defeats recomputed-digest fraud).

Standalone design reference only — does NOT replace `city_crop_farms.gd`.
"""

from __future__ import annotations

import hashlib
import json
import math
from collections import defaultdict
from dataclasses import asdict, dataclass
from typing import Any

SCHEMA_VERSION = 2
MAX_ACTIVE_PLOTS = 128
MAX_RECEIPTS = 10_000
MAX_EXPECTED_YIELD = 10_000

# Explicit supported agronomic mapping (no guessed universal family)
AUTHORITATIVE_CROP_FAMILIES: dict[str, str] = {
    "wheat": "cereal",
    "barley": "cereal",
    "oat": "cereal",
    "rye": "cereal",
    "lentil": "legume",
    "pea": "legume",
    "chickpea": "legume",
    "bean": "legume",
    "potato": "tuber",
    "carrot": "root",
    "onion": "allium",
}

SEASON_RISK_MULT = {
    "spring": 1.0,
    "summer": 1.35,
    "autumn": 0.9,
    "winter": 0.15,
}
MIN_SALVAGE_GROWTH_PCT = 60.0


def _check_finite(val: float, name: str) -> float:
    if isinstance(val, bool) or not isinstance(val, (int, float)) or not math.isfinite(val):
        raise ValueError(f"{name} must be a finite number, got {val!r}")
    return float(val)


def _check_nonneg_int(val: Any, name: str) -> int:
    if isinstance(val, bool) or not isinstance(val, int) or val < 0:
        raise ValueError(f"{name} must be a non-negative int, got {val!r}")
    return val


def _check_pos_int(val: Any, name: str) -> int:
    if isinstance(val, bool) or not isinstance(val, int) or val <= 0:
        raise ValueError(f"{name} must be a positive int, got {val!r}")
    return val


def _check_strict_bool(val: Any, name: str) -> bool:
    if not isinstance(val, bool):
        raise ValueError(f"{name} must be a bool, got {val!r}")
    return val


@dataclass
class PlotState:
    plot_id: str
    grid_x: int
    grid_z: int
    crop_id: str
    crop_family: str
    last_crop_family: str
    consecutive_same_family: int
    growth_pct: float
    base_expected_yield: int
    infestation: float
    cleared: bool = False
    completed_cycle: bool = False


class CropInfestationOwner:
    """Hardened standalone owner tracking deterministic crop infestation & rotation state."""

    def __init__(self, known_workers: set[str], current_day: int = 0) -> None:
        if not isinstance(known_workers, set) or any(not isinstance(w, str) or not w for w in known_workers):
            raise ValueError("known_workers must be a set of non-empty worker IDs")
        _check_nonneg_int(current_day, "current_day")
        self.known_workers: set[str] = set(known_workers)
        self.current_day: int = current_day
        self.plots: dict[str, PlotState] = {}
        self.worker_days_used: set[tuple[str, int]] = set()
        self.receipts: dict[str, dict[str, Any]] = {}

    def register_plot(
        self,
        plot_id: str,
        grid_x: int,
        grid_z: int,
        crop_id: str,
        last_crop_family: str = "",
        consecutive_same_family: int = 0,
        growth_pct: float = 0.0,
        base_expected_yield: int = 10,
        infestation: float = 0.0,
    ) -> PlotState:
        if len(self.plots) >= MAX_ACTIVE_PLOTS:
            raise RuntimeError(f"Reached MAX_ACTIVE_PLOTS ({MAX_ACTIVE_PLOTS})")
        if not isinstance(plot_id, str) or not plot_id or plot_id in self.plots:
            raise ValueError(f"Invalid or duplicate plot_id: {plot_id!r}")
        if crop_id not in AUTHORITATIVE_CROP_FAMILIES:
            raise ValueError(f"Unsupported or unknown crop_id: {crop_id!r}")
        crop_family = AUTHORITATIVE_CROP_FAMILIES[crop_id]
        if last_crop_family and last_crop_family not in set(AUTHORITATIVE_CROP_FAMILIES.values()):
            raise ValueError(f"Unsupported last_crop_family: {last_crop_family!r}")
        if isinstance(grid_x, bool) or not isinstance(grid_x, int):
            raise ValueError("grid_x must be int")
        if isinstance(grid_z, bool) or not isinstance(grid_z, int):
            raise ValueError("grid_z must be int")
        g_pct = _check_finite(growth_pct, "growth_pct")
        inf = _check_finite(infestation, "infestation")
        if g_pct < 0.0 or g_pct > 100.0:
            raise ValueError(f"growth_pct out of range [0, 100]: {g_pct}")
        if inf < 0.0 or inf > 1.0:
            raise ValueError(f"infestation out of range [0, 1]: {inf}")
        _check_pos_int(base_expected_yield, "base_expected_yield")
        if base_expected_yield > MAX_EXPECTED_YIELD:
            raise ValueError(f"base_expected_yield exceeds cap {MAX_EXPECTED_YIELD}")
        _check_nonneg_int(consecutive_same_family, "consecutive_same_family")

        st = PlotState(
            plot_id=plot_id,
            grid_x=grid_x,
            grid_z=grid_z,
            crop_id=crop_id,
            crop_family=crop_family,
            last_crop_family=last_crop_family,
            consecutive_same_family=consecutive_same_family,
            growth_pct=round(g_pct, 2),
            base_expected_yield=base_expected_yield,
            infestation=round(inf, 4),
            cleared=False,
            completed_cycle=False,
        )
        self.plots[plot_id] = st
        return st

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

    def rotate_plot(
        self,
        receipt_id: str,
        worker_id: str,
        day: int,
        plot_id: str,
        new_crop_id: str,
    ) -> dict[str, Any]:
        """Rotate a cleared plot after a completed harvest; requires worker shift."""
        self._validate_shift(receipt_id, worker_id, day)
        if plot_id not in self.plots:
            raise KeyError(f"Unknown plot_id: {plot_id}")
        if new_crop_id not in AUTHORITATIVE_CROP_FAMILIES:
            raise ValueError(f"Unsupported or unknown new_crop_id: {new_crop_id!r}")
        p = self.plots[plot_id]
        if not p.cleared:
            raise RuntimeError(f"Plot {plot_id} must be cleared/harvested before rotating")

        old_family = p.crop_family
        new_family = AUTHORITATIVE_CROP_FAMILIES[new_crop_id]
        mitigated = False
        if new_family == old_family:
            p.consecutive_same_family += 1
        else:
            p.consecutive_same_family = 0
            # Grant rotation carryover reduction ONLY after a completed prior harvest cycle
            if p.completed_cycle:
                p.infestation = round(p.infestation * 0.4, 4)
                mitigated = True
        p.last_crop_family = old_family
        p.crop_id = new_crop_id
        p.crop_family = new_family
        p.growth_pct = 0.0
        p.cleared = False
        p.completed_cycle = False
        self.worker_days_used.add((worker_id, day))
        receipt = {
            "kind": "rotate_sow",
            "receipt_id": receipt_id,
            "worker_id": worker_id,
            "day": day,
            "plot_id": plot_id,
            "crop_id": new_crop_id,
            "mitigated": mitigated,
            "infestation_after": p.infestation,
        }
        self.receipts[receipt_id] = receipt
        return dict(receipt)

    def advance_day(self, season: str, humidity: float, temp_c: float) -> dict[str, float]:
        if season not in SEASON_RISK_MULT:
            raise ValueError(f"Unknown season: {season!r}")
        hum = _check_finite(humidity, "humidity")
        temp = _check_finite(temp_c, "temp_c")
        if hum < 0.0 or hum > 1.0:
            raise ValueError(f"humidity out of [0, 1]: {hum}")
        if temp < -60.0 or temp > 65.0:
            raise ValueError(f"temp_c out of [-60, 65]: {temp}")

        self.current_day += 1
        s_mult = SEASON_RISK_MULT[season]
        weather_mult = (0.5 + hum) * (1.2 if 15.0 <= temp <= 32.0 else 0.4)

        # Build O(N) spatial bucket snapshot from pre-step state (order-independent)
        buckets: dict[tuple[int, int, str], float] = defaultdict(float)
        for p in self.plots.values():
            if not p.cleared and p.infestation >= 0.2:
                buckets[(p.grid_x, p.grid_z, p.crop_family)] += p.infestation

        deltas: dict[str, float] = {}
        for pid in sorted(self.plots):
            p = self.plots[pid]
            if p.cleared:
                deltas[pid] = 0.0
                continue
            mono_pressure = 0.02 * p.consecutive_same_family
            neighbor_pressure = 0.0
            for dx in (-1, 0, 1):
                for dz in (-1, 0, 1):
                    if dx == 0 and dz == 0:
                        continue
                    inf_sum = buckets.get((p.grid_x + dx, p.grid_z + dz, p.crop_family), 0.0)
                    if inf_sum > 0.0:
                        neighbor_pressure += 0.05 * inf_sum
            delta = (mono_pressure + neighbor_pressure) * s_mult * weather_mult
            before = p.infestation
            p.infestation = round(min(1.0, max(0.0, before + delta)), 4)
            deltas[pid] = round(p.infestation - before, 4)
        return deltas

    def early_salvage_harvest(
        self,
        receipt_id: str,
        worker_id: str,
        day: int,
        plot_id: str,
    ) -> dict[str, Any]:
        self._validate_shift(receipt_id, worker_id, day)
        if plot_id not in self.plots:
            raise KeyError(f"Unknown plot_id: {plot_id}")
        p = self.plots[plot_id]
        if p.cleared:
            raise RuntimeError(f"Plot {plot_id} is already cleared")
        if p.growth_pct < MIN_SALVAGE_GROWTH_PCT:
            raise RuntimeError(
                f"Plot {plot_id} growth {p.growth_pct}% below minimum salvage threshold {MIN_SALVAGE_GROWTH_PCT}%"
            )
        ripeness = p.growth_pct / 100.0
        health = max(0.1, 1.0 - (0.75 * p.infestation))
        salvaged = int(math.floor(p.base_expected_yield * ripeness * health))
        p.cleared = True
        p.completed_cycle = True
        p.growth_pct = 0.0
        self.worker_days_used.add((worker_id, day))
        receipt = {
            "kind": "early_salvage",
            "receipt_id": receipt_id,
            "worker_id": worker_id,
            "day": day,
            "plot_id": plot_id,
            "crop_id": p.crop_id,
            "salvaged_yield": salvaged,
            "infestation_at_harvest": p.infestation,
        }
        self.receipts[receipt_id] = receipt
        return dict(receipt)

    def clear_and_replant_prep(
        self,
        receipt_id: str,
        worker_id: str,
        day: int,
        plot_id: str,
    ) -> dict[str, Any]:
        self._validate_shift(receipt_id, worker_id, day)
        if plot_id not in self.plots:
            raise KeyError(f"Unknown plot_id: {plot_id}")
        p = self.plots[plot_id]
        if p.cleared:
            raise RuntimeError(f"Plot {plot_id} is already cleared")
        before = p.infestation
        p.infestation = 0.0
        p.growth_pct = 0.0
        p.cleared = True
        p.completed_cycle = False
        self.worker_days_used.add((worker_id, day))
        receipt = {
            "kind": "clear_replant_prep",
            "receipt_id": receipt_id,
            "worker_id": worker_id,
            "day": day,
            "plot_id": plot_id,
            "infestation_before": before,
            "infestation_after": 0.0,
        }
        self.receipts[receipt_id] = receipt
        return dict(receipt)

    def to_save_dict(self) -> dict[str, Any]:
        payload = {
            "schema": SCHEMA_VERSION,
            "current_day": self.current_day,
            "known_workers": sorted(self.known_workers),
            "plots": {pid: asdict(self.plots[pid]) for pid in sorted(self.plots)},
            "worker_days_used": sorted([w, d] for w, d in self.worker_days_used),
            "receipts": {rid: self.receipts[rid] for rid in sorted(self.receipts)},
        }
        payload["digest"] = hashlib.sha256(
            json.dumps(payload, sort_keys=True, separators=(",", ":")).encode("utf-8")
        ).hexdigest()
        return payload

    @classmethod
    def from_save_dict(cls, data: dict[str, Any]) -> "CropInfestationOwner":
        if not isinstance(data, dict) or data.get("schema") != SCHEMA_VERSION:
            raise ValueError("Invalid infestation save schema")
        check_obj = {k: v for k, v in data.items() if k != "digest"}
        actual = hashlib.sha256(
            json.dumps(check_obj, sort_keys=True, separators=(",", ":")).encode("utf-8")
        ).hexdigest()
        if data.get("digest") != actual:
            raise ValueError("Infestation save digest mismatch")

        workers = set(data.get("known_workers") or [])
        owner = cls(known_workers=workers, current_day=data["current_day"])

        raw_plots = data.get("plots") or {}
        if len(raw_plots) > MAX_ACTIVE_PLOTS:
            raise ValueError(f"Plot count exceeds MAX_ACTIVE_PLOTS ({MAX_ACTIVE_PLOTS})")
        for pid, pdict in sorted(raw_plots.items()):
            st = owner.register_plot(
                plot_id=pdict["plot_id"],
                grid_x=pdict["grid_x"],
                grid_z=pdict["grid_z"],
                crop_id=pdict["crop_id"],
                last_crop_family=pdict["last_crop_family"],
                consecutive_same_family=pdict["consecutive_same_family"],
                growth_pct=pdict["growth_pct"],
                base_expected_yield=pdict["base_expected_yield"],
                infestation=pdict["infestation"],
            )
            if st.plot_id != pid or pdict.get("crop_family") != st.crop_family:
                raise ValueError(f"Plot key or crop_family mismatch: {pid}")
            st.cleared = _check_strict_bool(pdict["cleared"], "cleared")
            st.completed_cycle = _check_strict_bool(pdict.get("completed_cycle", False), "completed_cycle")

        # Semantically validate every receipt and derive worker_days_used strictly from receipts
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
            p_id = rdict.get("plot_id")
            if p_id not in owner.plots:
                raise ValueError(f"Receipt {rid} unknown plot_id {p_id!r}")
            kind = rdict.get("kind")
            if kind == "early_salvage":
                sy = _check_nonneg_int(rdict.get("salvaged_yield"), f"{rid}.salvaged_yield")
                if sy > owner.plots[p_id].base_expected_yield:
                    raise ValueError(f"Receipt {rid} salvaged_yield {sy} exceeds plot base_expected_yield")
            elif kind not in ("clear_replant_prep", "rotate_sow"):
                raise ValueError(f"Receipt {rid} invalid kind {kind!r}")
            if (w_id, r_day) in derived_wd:
                raise ValueError(f"Duplicate worker/day ({w_id}, {r_day}) in receipts")
            derived_wd.add((w_id, r_day))
            owner.receipts[rid] = dict(rdict)

        serialized_wd: set[tuple[str, int]] = set()
        for pair in data.get("worker_days_used") or []:
            if not isinstance(pair, list) or len(pair) != 2 or pair[0] not in owner.known_workers:
                raise ValueError(f"Invalid worker_days_used entry: {pair!r}")
            serialized_wd.add((pair[0], _check_nonneg_int(pair[1], "worker_day")))
        if serialized_wd != derived_wd:
            raise ValueError("Serialized worker_days_used does not match receipts")
        owner.worker_days_used = derived_wd
        return owner
