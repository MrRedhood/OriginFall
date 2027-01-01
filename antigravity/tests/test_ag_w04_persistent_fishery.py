#!/usr/bin/env python3
"""Unit tests for AG-W04 persistent shoreline/river/lake fishery owner."""

from __future__ import annotations

import json
import math
import sys
import unittest
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(REPO_ROOT / "antigravity/tools"))
import ag_w04_persistent_fishery as pf  # noqa: E402


class TestPersistentFishery(unittest.TestCase):
    def _make_owner(self) -> pf.PersistentFisheryOwner:
        o = pf.PersistentFisheryOwner(known_workers={"F-1", "F-2"}, current_day=1)
        o.register_water_body(
            "RIVER-1", kind="river", species_id="rainbow_trout_meat",
            area_m2=12000.0, carrying_capacity=20, min_broodstock=4, base_daily_regen=2, initial_stock=12,
        )
        o.register_water_body(
            "LAKE-1", kind="closed_lake", species_id="common_carp_meat",
            area_m2=8000.0, carrying_capacity=15, min_broodstock=3, base_daily_regen=2, initial_stock=10,
        )
        o.register_catch_zone("Z-R1", "RIVER-1", 10.0, 10.0, 30.0, is_in_active_window=True)
        o.register_catch_zone("Z-R2", "RIVER-1", 25.0, 10.0, 30.0, is_in_active_window=True)
        o.register_catch_zone("Z-OFF", "LAKE-1", 5000.0, 5000.0, 40.0, is_in_active_window=False)
        o.add_owned_gear("fishing_net", 4)
        return o

    def test_overlapping_zones_share_finite_stock_and_trade_flag(self) -> None:
        o = self._make_owner()
        self.assertTrue(o.zones_overlap("Z-R1", "Z-R2"))
        self.assertTrue(o.water_bodies["RIVER-1"].connected_to_external_trade)
        self.assertFalse(o.water_bodies["LAKE-1"].connected_to_external_trade)

        r1 = o.fish_shift("C-1", "F-1", 1, "Z-R1", "fishing_net", 6)
        r2 = o.fish_shift("C-2", "F-2", 1, "Z-R2", "fishing_net", 6)
        self.assertEqual(r1["catch_credited"], 6)
        # Only 2 units left above min_broodstock=4 in shared pool
        self.assertEqual(r2["catch_credited"], 2)
        self.assertEqual(o.water_bodies["RIVER-1"].stock_current, 4)
        self.assertEqual(o.gear_inventory["fishing_net"], 2)

    def test_rejects_off_window_nonfinite_unauthorized_and_duplicate_worker(self) -> None:
        o = self._make_owner()
        with self.assertRaises(ValueError):
            o.register_water_body("BAD", "river", "cod", math.nan, 10, 2, 1)
        with self.assertRaises(RuntimeError):
            o.fish_shift("OFF-1", "F-1", 1, "Z-OFF", "fishing_net", 2)
        with self.assertRaises(PermissionError):
            o.fish_shift("BAD-W", "GHOST", 1, "Z-R1", "fishing_net", 2)
        o.fish_shift("OK-1", "F-1", 1, "Z-R1", "fishing_net", 2)
        with self.assertRaises(ValueError):
            o.fish_shift("DUP-W", "F-1", 1, "Z-R2", "fishing_net", 2)

    def test_seasonal_regeneration_and_save_tamper_rejection(self) -> None:
        o = self._make_owner()
        o.fish_shift("C-1", "F-1", 1, "Z-R1", "fishing_net", 4)
        regained = o.advance_day(1, "spring")
        self.assertEqual(regained["RIVER-1"], 2)
        saved = json.loads(json.dumps(o.to_save_dict()))
        restored = pf.PersistentFisheryOwner.from_save_dict(saved)
        self.assertEqual(restored.water_bodies["RIVER-1"].stock_current, o.water_bodies["RIVER-1"].stock_current)
        tampered = dict(saved)
        tampered["current_day"] = 42
        with self.assertRaises(ValueError):
            pf.PersistentFisheryOwner.from_save_dict(tampered)


if __name__ == "__main__":
    unittest.main()
