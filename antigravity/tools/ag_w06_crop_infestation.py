#!/usr/bin/env python3
"""AG-W06: Standalone crop infestation & rotation interaction module.

Does NOT replace Dot's existing farm or early-harvest owner.
Models:
- Monoculture pressure from consecutive same-crop seasons on the same plot.
- Adjacent same-crop locality contagion (neighbor plot radius).
- Crop rotation mitigation (switching crop family halves carryover pressure).
- Weather & season severity modifiers (warm/humid accelerates; winter/cold suppresses).
- Actionable salvage/early-harvest interaction (cuts yield loss before spread)
  vs clearing/replanting (resets plot infestation at the cost of a worker shift & lost standing crop).
- Full adversarial hardening: finite checks, authoritative workers, per-(worker_id, day) lock,
  unique receipt IDs, and semantic + invariant + SHA-256 save/restore validation.
"""

from __future__ import annotations

import hashlib
import json
import math
from dataclasses import asdict, dataclass
from typing import Any

SCHEMA_VERSION = 1
SEASON_RISK_MULT = {
    "spring": 1.0,
    "summer": 1.35,
    "autumn": 0.9,
    "winter": 0.15,
}
MIN_SALVAGE_GROWTH_PCT = 60.0
INFESTATION_SEVERE_THRESHOLD = 0.70


def _check_finite(val: float, name: str) -> float:
    if isinstance(val, bool) or not isinstance(val, (int, float)) or not math.isfinite(val):
        raise ValueError(f"{name} must be a finite number, got {val!r}")
    return float(val)


@dataclass
class PlotState:
    plot_id: str
    grid_x: int
    grid_z: int
    crop_id: str
    crop_family: str
    last_crop_family: str
    consecutive_same_family: int
    growth_pct: float        # 0..100
    base_expected_yield: int
    infestation: float       # 0.0..1.0
    cleared: bool = False


class CropInfestationOwner:
    """Standalone owner tracking deterministic crop infestation & rotation state."""

    def __init__(self, known_workers: set[str], current_day: int = 0) -> None:
        if not isinstance(known_workers, set) or any(not isinstance(w, str) or not w for w in known_workers):
            raise ValueError("known_workers must be a set of non-empty worker IDs")
        if isinstance(current_day, bool) or not isinstance(current_day, int) or current_day < 0:
            raise ValueError("current_day must be a non-negative int")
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
        crop_family: str,
        last_crop_family: str = "",
        consecutive_same_family: int = 0,
        growth_pct: float = 0.0,
        base_expected_yield: int = 10,
        infestation: float = 0.0,
    ) -> PlotState:
        if not plot_id or plot_id in self.plots:
            raise ValueError(f"Invalid or duplicate plot_id: {plot_id!r}")
        if not crop_id or not crop_family:
            raise ValueError("crop_id and crop_family are required")
        g_pct = _check_finite(growth_pct, "growth_pct")
        inf = _check_finite(infestation, "infestation")
        if g_pct < 0.0 or g_pct > 100.0:
            raise ValueError(f"growth_pct out of range [0, 100]: {g_pct}")
        if inf < 0.0 or inf > 1.0:
            raise ValueError(f"infestation out of range [0, 1]: {inf}")
        if isinstance(base_expected_yield, bool) or not isinstance(base_expected_yield, int) or base_expected_yield <= 0:
            raise ValueError("base_expected_yield must be positive int")
        if isinstance(consecutive_same_family, bool) or not isinstance(consecutive_same_family, int) or consecutive_same_family < 0:
            raise ValueError("consecutive_same_family must be non-negative int")

        st = PlotState(
            plot_id=plot_id,
            grid_x=int(grid_x),
            grid_z=int(grid_z),
            crop_id=crop_id,
            crop_family=crop_family,
            last_crop_family=last_crop_family,
            consecutive_same_family=consecutive_same_family,
            growth_pct=round(g_pct, 2),
            base_expected_yield=base_expected_yield,
            infestation=round(inf, 4),
            cleared=False,
        )
        self.plots[plot_id] = st
        return st

    def _validate_shift(self, receipt_id: str, worker_id: str, day: int) -> None:
        if not receipt_id or receipt_id in self.receipts:
            raise ValueError(f"Empty or duplicate receipt_id: {receipt_id!r}")
        if worker_id not in self.known_workers:
            raise PermissionError(f"Unknown or unauthorized worker_id: {worker_id!r}")
        if isinstance(day, bool) or not isinstance(day, int) or day != self.current_day:
            raise ValueError(f"Shift day {day!r} must equal current_day {self.current_day}")
        if (worker_id, day) in self.worker_days_used:
            raise ValueError(f"Worker {worker_id} already worked a shift on day {day}")

    def rotate_plot(self, plot_id: str, new_crop_id: str, new_crop_family: str) -> dict[str, Any]:
        if plot_id not in self.plots:
            raise KeyError(f"Unknown plot_id: {plot_id}")
        if not new_crop_id or not new_crop_family:
            raise ValueError("new_crop_id and new_crop_family are required")
        p = self.plots[plot_id]
        old_family = p.crop_family
        if new_crop_family == old_family:
            p.consecutive_same_family += 1
            # No rotation bonus — carryover stays
        else:
            p.consecutive_same_family = 0
            p.infestation = round(p.infestation * 0.4, 4)
        p.last_crop_family = old_family
        p.crop_id = new_crop_id
        p.crop_family = new_crop_family
        p.growth_pct = 0.0
        p.cleared = False
        return {
            "plot_id": plot_id,
            "rotated_away": new_crop_family != old_family,
            "consecutive_same_family": p.consecutive_same_family,
            "infestation_after": p.infestation,
        }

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

        # Snapshot pre-step infestation so spread is order-independent
        prev = {pid: asdict(self.plots[pid]) for pid in self.plots}
        deltas: dict[str, float] = {}

        for pid in sorted(self.plots):
            p = self.plots[pid]
            if p.cleared:
                deltas[pid] = 0.0
                continue
            mono_pressure = 0.02 * p.consecutive_same_family
            neighbor_pressure = 0.0
            for nid, np_dict in prev.items():
                if nid == pid or np_dict["cleared"]:
                    continue
                if np_dict["crop_family"] != p.crop_family:
                    continue
                if abs(np_dict["grid_x"] - p.grid_x) <= 1 and abs(np_dict["grid_z"] - p.grid_z) <= 1:
                    if np_dict["infestation"] >= 0.2:
                        neighbor_pressure += 0.05 * np_dict["infestation"]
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
        before = p.infestation
        p.infestation = 0.0
        p.growth_pct = 0.0
        p.cleared = True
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
        for pid, pdict in sorted((data.get("plots") or {}).items()):
            st = owner.register_plot(
                plot_id=pdict["plot_id"],
                grid_x=pdict["grid_x"],
                grid_z=pdict["grid_z"],
                crop_id=pdict["crop_id"],
                crop_family=pdict["crop_family"],
                last_crop_family=pdict["last_crop_family"],
                consecutive_same_family=pdict["consecutive_same_family"],
                growth_pct=pdict["growth_pct"],
                base_expected_yield=pdict["base_expected_yield"],
                infestation=pdict["infestation"],
            )
            if st.plot_id != pid:
                raise ValueError(f"Plot key mismatch: {pid}")
            st.cleared = bool(pdict["cleared"])
        for pair in data.get("worker_days_used") or []:
            if not isinstance(pair, list) or len(pair) != 2 or pair[0] not in owner.known_workers:
                raise ValueError(f"Invalid worker_days_used entry: {pair!r}")
            owner.worker_days_used.add((pair[0], int(pair[1])))
        for rid, rdict in sorted((data.get("receipts") or {}).items()):
            if rdict.get("receipt_id") != rid or rdict.get("worker_id") not in owner.known_workers:
                raise ValueError(f"Invalid receipt entry: {rid}")
            owner.receipts[rid] = dict(rdict)
        return owner
