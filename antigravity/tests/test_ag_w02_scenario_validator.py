#!/usr/bin/env python3
"""Unit tests for AG-W02 data-only seeded natural scenarios & validator."""

from __future__ import annotations

import copy
import json
import sys
import unittest
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(REPO_ROOT / "antigravity/tools"))
import ag_w02_scenario_validator as sv  # noqa: E402


class TestNaturalScenarios(unittest.TestCase):
    def test_committed_fixture_validates_cleanly(self) -> None:
        path = REPO_ROOT / "antigravity/modules/AG-W02/natural_scenarios.json"
        doc = json.loads(path.read_text(encoding="utf-8"))
        ids = sv.validate_scenarios_doc(doc)
        self.assertEqual(len(ids), 5)
        self.assertIn("mild_river_valley", ids)
        self.assertIn("legacy_v1_temperate", ids)

    def test_rejects_forbidden_runtime_keys_and_invalid_profiles(self) -> None:
        path = REPO_ROOT / "antigravity/modules/AG-W02/natural_scenarios.json"
        base = json.loads(path.read_text(encoding="utf-8"))

        bad_key = copy.deepcopy(base)
        bad_key["scenarios"][0]["disasters"] = True
        with self.assertRaises(ValueError):
            sv.validate_scenarios_doc(bad_key)

        bad_climate = copy.deepcopy(base)
        bad_climate["scenarios"][0]["climate_id"] = "lava_world"
        with self.assertRaises(ValueError):
            sv.validate_scenarios_doc(bad_climate)

        bad_elev = copy.deepcopy(base)
        bad_elev["scenarios"][0]["constraints"]["min_elevation_m"] = 5000.0
        with self.assertRaises(ValueError):
            sv.validate_scenarios_doc(bad_elev)

        bad_bool = copy.deepcopy(base)
        bad_bool["scenarios"][0]["world_seed"] = True
        with self.assertRaises(ValueError):
            sv.validate_scenarios_doc(bad_bool)


if __name__ == "__main__":
    unittest.main()
