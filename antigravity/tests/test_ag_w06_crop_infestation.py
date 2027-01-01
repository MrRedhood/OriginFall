#!/usr/bin/env python3
"""Unit tests for AG-W06 standalone crop infestation & rotation module."""

from __future__ import annotations

import json
import math
import sys
import unittest
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(REPO_ROOT / "antigravity/tools"))
import ag_w06_crop_infestation as ci  # noqa: E402


class TestCropInfestation(unittest.TestCase):
    def _make_owner(self) -> ci.CropInfestationOwner:
        o = ci.CropInfestationOwner(known_workers={"W-1", "W-2"}, current_day=1)
        o.register_plot("P-1", 0, 0, "wheat", "cereal", consecutive_same_family=2, growth_pct=75.0, base_expected_yield=20, infestation=0.5)
        o.register_plot("P-2", 1, 0, "wheat", "cereal", consecutive_same_family=0, growth_pct=50.0, base_expected_yield=20, infestation=0.0)
        o.register_plot("P-3", 0, 1, "lentil", "legume", consecutive_same_family=0, growth_pct=50.0, base_expected_yield=20, infestation=0.0)
        return o

    def test_locality_spread_respects_crop_family_and_weather(self) -> None:
        o = self._make_owner()
        deltas = o.advance_day(season="summer", humidity=0.8, temp_c=24.0)
        self.assertGreater(deltas["P-2"], 0.0)  # adjacent same-family cereal caught infestation
        self.assertEqual(deltas["P-3"], 0.0)    # legume did not catch cereal infestation

    def test_rotation_mitigates_carryover_and_early_salvage(self) -> None:
        o = self._make_owner()
        res = o.rotate_plot("P-1", "lentil", "legume")
        self.assertTrue(res["rotated_away"])
        self.assertEqual(res["consecutive_same_family"], 0)
        self.assertAlmostEqual(res["infestation_after"], 0.2)

        # P-2 is only at 50% growth (< 60% salvage floor)
        with self.assertRaises(RuntimeError):
            o.early_salvage_harvest("S-EARLY", "W-1", 1, "P-2")

        o.plots["P-2"].growth_pct = 80.0
        o.plots["P-2"].infestation = 0.4
        r = o.early_salvage_harvest("S-OK", "W-1", 1, "P-2")
        self.assertGreater(r["salvaged_yield"], 0)
        self.assertTrue(o.plots["P-2"].cleared)

    def test_rejects_nonfinite_unauthorized_duplicate_and_tampered_save(self) -> None:
        o = self._make_owner()
        with self.assertRaises(ValueError):
            o.advance_day("summer", math.nan, 20.0)
        with self.assertRaises(PermissionError):
            o.clear_and_replant_prep("C-1", "GHOST", 1, "P-1")
        o.clear_and_replant_prep("C-2", "W-1", 1, "P-1")
        with self.assertRaises(ValueError):
            o.clear_and_replant_prep("C-3", "W-1", 1, "P-2")

        saved = json.loads(json.dumps(o.to_save_dict()))
        restored = ci.CropInfestationOwner.from_save_dict(saved)
        self.assertTrue(restored.plots["P-1"].cleared)
        tampered = dict(saved)
        tampered["current_day"] = 99
        with self.assertRaises(ValueError):
            ci.CropInfestationOwner.from_save_dict(tampered)


if __name__ == "__main__":
    unittest.main()
