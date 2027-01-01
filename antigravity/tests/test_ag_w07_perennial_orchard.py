#!/usr/bin/env python3
"""Unit tests for AG-W07 standalone perennial orchard lifecycle module."""

from __future__ import annotations

import json
import sys
import unittest
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(REPO_ROOT / "antigravity/tools"))
import ag_w07_perennial_orchard as po  # noqa: E402


class TestPerennialOrchard(unittest.TestCase):
    def _make_owner(self) -> po.PerennialOrchardOwner:
        o = po.PerennialOrchardOwner(known_workers={"O-1", "O-2"}, current_day=0)
        o.add_saplings("apple_tree", 2)
        o.plant_tree(
            "P-1", "O-1", 0, "OT-1", "apple_tree",
            fruit_resource_id="wild_apple", timber_resource_id="apple_wood",
            young_days=10, mature_days=30, senescent_days=60, lifespan_days=100,
            base_fruit_yield=10, timber_yield=8,
        )
        return o

    def test_full_lifecycle_harvest_and_timber_recovery(self) -> None:
        o = self._make_owner()
        # Cannot harvest sapling
        with self.assertRaises(RuntimeError):
            o.harvest_fruit("H-SAP", "O-2", 0, "OT-1", "autumn")
        self.assertEqual(o.advance_days(10)["OT-1"], "young")
        self.assertEqual(o.advance_days(20)["OT-1"], "mature")

        # Cannot harvest out of season
        with self.assertRaises(RuntimeError):
            o.harvest_fruit("H-WIN", "O-1", 30, "OT-1", "winter")

        r_fruit = o.harvest_fruit("H-MAT", "O-1", 30, "OT-1", "autumn")
        self.assertEqual(r_fruit["credited_units"], 10)
        # Cannot harvest twice in same year
        with self.assertRaises(RuntimeError):
            o.harvest_fruit("H-DUP", "O-2", 30, "OT-1", "autumn")

        self.assertEqual(o.advance_days(70)["OT-1"], "dead")
        r_timb = o.remove_and_recover_timber("REM-1", "O-1", 100, "OT-1")
        self.assertEqual(r_timb["timber_credited"], 8)
        # Cannot remove twice
        with self.assertRaises(RuntimeError):
            o.remove_and_recover_timber("REM-2", "O-2", 100, "OT-1")

    def test_save_restore_and_tamper_rejection(self) -> None:
        o = self._make_owner()
        o.advance_days(35, disease_pressure=0.1)
        saved = json.loads(json.dumps(o.to_save_dict()))
        restored = po.PerennialOrchardOwner.from_save_dict(saved)
        self.assertEqual(restored.trees["OT-1"].stage, "mature")
        self.assertAlmostEqual(restored.trees["OT-1"].disease_severity, 0.1)

        tampered = dict(saved)
        tampered["current_day"] = 999
        with self.assertRaises(ValueError):
            po.PerennialOrchardOwner.from_save_dict(tampered)


if __name__ == "__main__":
    unittest.main()
