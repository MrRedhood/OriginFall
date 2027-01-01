#!/usr/bin/env python3
"""Unit tests for AG-W01 deterministic climate & terrain-bias scenario math."""

from __future__ import annotations

import math
import sys
import unittest
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(REPO_ROOT / "antigravity/tools"))
import ag_w01_climate_scenarios as cs  # noqa: E402


class TestClimateScenarios(unittest.TestCase):
    def test_determinism_and_scenario_ordering(self) -> None:
        r_mild = cs.evaluate_climate_modifier(2027, 250_000.0, 750_000.0, 10, 12.0, 4.0, "mild")
        r_mild_2 = cs.evaluate_climate_modifier(2027, 250_000.0, 750_000.0, 10, 12.0, 4.0, "mild")
        r_temp = cs.evaluate_climate_modifier(2027, 250_000.0, 750_000.0, 10, 12.0, 4.0, "temperate")
        r_harsh = cs.evaluate_climate_modifier(2027, 250_000.0, 750_000.0, 10, 12.0, 4.0, "harsh")
        self.assertEqual(r_mild, r_mild_2)
        self.assertGreater(r_mild["adjusted_temp_c"], r_temp["adjusted_temp_c"])
        self.assertGreater(r_temp["adjusted_temp_c"], r_harsh["adjusted_temp_c"])
        self.assertGreater(r_mild["adjusted_precip_mm"], r_harsh["adjusted_precip_mm"])

    def test_terrain_bias_ordering_and_v1_bounds(self) -> None:
        e_val = cs.evaluate_terrain_bias(99, 50_000.0, 50_000.0, 300.0, "valley", world_size_m=1_000_000)
        e_bal = cs.evaluate_terrain_bias(99, 50_000.0, 50_000.0, 300.0, "balanced", world_size_m=1_000_000)
        e_mtn = cs.evaluate_terrain_bias(99, 50_000.0, 50_000.0, 300.0, "mountain", world_size_m=1_000_000)
        self.assertLess(e_val["adjusted_elevation_m"], e_bal["adjusted_elevation_m"])
        self.assertLess(e_bal["adjusted_elevation_m"], e_mtn["adjusted_elevation_m"])

    def test_rejects_invalid_inputs_and_bounds(self) -> None:
        with self.assertRaises(ValueError):
            cs.evaluate_climate_modifier(True, 10.0, 10.0, 0, 10.0, 1.0)  # type: ignore[arg-type]
        with self.assertRaises(ValueError):
            cs.evaluate_climate_modifier(1, math.nan, 10.0, 0, 10.0, 1.0)
        with self.assertRaises(ValueError):
            cs.evaluate_climate_modifier(1, 2_000_000.0, 10.0, 0, 10.0, 1.0)
        with self.assertRaises(ValueError):
            cs.evaluate_climate_modifier(1, 10.0, 10.0, -1, 10.0, 1.0)
        with self.assertRaises(ValueError):
            cs.evaluate_climate_modifier(1, 10.0, 10.0, 0, 10.0, 1.0, climate_id="apocalypse")
        with self.assertRaises(ValueError):
            cs.evaluate_terrain_bias(1, 10.0, 10.0, 100.0, bias_id="floating_island")
        with self.assertRaises(ValueError):
            cs.evaluate_terrain_bias(1, 10.0, 10.0, 100.0, world_size_m=500_000)


if __name__ == "__main__":
    unittest.main()
