#!/usr/bin/env python3
"""Unit tests for AG-W03 sustainable mature-forest harvest & replanting owner."""

from __future__ import annotations

import json
import math
import sys
import unittest
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(REPO_ROOT / "antigravity/tools"))
import ag_w03_sustainable_forest as sf  # noqa: E402


class TestSustainableForest(unittest.TestCase):
    def _make_owner(self) -> sf.SustainableForestOwner:
        o = sf.SustainableForestOwner(known_workers={"W-1", "W-2"}, current_day=10)
        o.register_stand("STAND-1", 4, 8, elevation_m=150.0, slope_deg=8.5, capacity=4, min_reserve_mature=1)
        o.seed_natural_tree("STAND-1", "T-1", "pine_log", age_days=1200, wood_capacity=12, maturity_days=1095)
        o.seed_natural_tree("STAND-1", "T-2", "pine_log", age_days=1200, wood_capacity=12, maturity_days=1095)
        o.add_owned_saplings("pine_log", 2)
        return o

    def test_rejects_nonfinite_terrain_and_unauthorized_workers(self) -> None:
        o = self._make_owner()
        with self.assertRaises(ValueError):
            o.register_stand("BAD-NAN", 0, 0, elevation_m=math.nan, slope_deg=5.0, capacity=4)
        with self.assertRaises(ValueError):
            o.register_stand("BAD-INF", 0, 0, elevation_m=100.0, slope_deg=math.inf, capacity=4)
        with self.assertRaises(PermissionError):
            o.harvest_mature_tree("R-1", "FAKE-WORKER", 10, "STAND-1", "T-1", 4)

    def test_prevents_repeated_worker_day_and_enforces_biodiversity_floor(self) -> None:
        o = self._make_owner()
        r1 = o.harvest_mature_tree("R-1", "W-1", 10, "STAND-1", "T-1", 12)
        self.assertEqual(r1["wood_credited"], 12)
        self.assertEqual(r1["tree_status_after"], "felled")
        # Same worker cannot work twice on day 10
        with self.assertRaises(ValueError):
            o.harvest_mature_tree("R-2", "W-1", 10, "STAND-1", "T-2", 4)
        # W-2 cannot fell the last mature reserve tree (min_reserve_mature=1)
        with self.assertRaises(RuntimeError):
            o.harvest_mature_tree("R-3", "W-2", 10, "STAND-1", "T-2", 12)

    def test_planting_requires_sapling_and_maturity_before_harvest(self) -> None:
        o = self._make_owner()
        o.plant_sapling("P-1", "W-1", 10, "STAND-1", "T-3", "pine_log", wood_capacity=12, maturity_days=100)
        self.assertEqual(o.sapling_inventory["pine_log"], 1)
        with self.assertRaises(RuntimeError):
            o.harvest_mature_tree("H-EARLY", "W-2", 10, "STAND-1", "T-3", 4)
        matured = o.advance_days(100)
        self.assertEqual(matured, 1)
        r = o.harvest_mature_tree("H-MATURE", "W-2", 110, "STAND-1", "T-3", 6)
        self.assertEqual(r["wood_credited"], 6)

    def test_save_restore_and_semantic_validation(self) -> None:
        o = self._make_owner()
        o.plant_sapling("P-1", "W-1", 10, "STAND-1", "T-3", "pine_log", wood_capacity=12, maturity_days=100)
        saved = json.loads(json.dumps(o.to_save_dict()))
        restored = sf.SustainableForestOwner.from_save_dict(saved)
        self.assertEqual(restored.sapling_inventory["pine_log"], 1)
        self.assertIn(("W-1", 10), restored.worker_days_used)

        tampered = dict(saved)
        tampered["current_day"] = 999
        with self.assertRaises(ValueError):
            sf.SustainableForestOwner.from_save_dict(tampered)


if __name__ == "__main__":
    unittest.main()
