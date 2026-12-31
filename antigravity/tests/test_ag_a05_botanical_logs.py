#!/usr/bin/env python3
"""Unit tests for AG-A05 botanical log witness audit."""

from __future__ import annotations

import json
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))
import ag_a05_botanical_logs as bl  # noqa: E402


def write_json(path: Path, data: dict) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(data), encoding="utf-8")


class TestBotanicalLogs(unittest.TestCase):
    def test_distinguishes_exact_species_from_generic(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            write_json(
                root / "world_generation/data/production_catalog.json",
                {
                    "resources": {"scots_pine_log": {}, "english_oak_log": {}},
                    "recipes": [{"id": "plank_scots", "workstation": "BLD-000139", "inputs": {"scots_pine_log": 10}, "outputs": {"pine_plank": 7}}],
                },
            )
            write_json(
                root / "world_generation/game/data/asset_profiles/PLT.json",
                {
                    "records": {
                        "PLT-000155": {"name": "Pine", "description": "scots pine model form"},
                        "PLT-000166": {"name": "Cork oak", "description": "cork oak model form"},
                    }
                },
            )
            write_json(
                root / "world_generation/data/plant_ecology_profiles.json",
                {"PLT-000155": {"form": "scots_pine", "wood_capacity": 240, "growth_ticks": 10950}},
            )
            write_json(
                root / "world_generation/data/gather_bindings.json",
                {"profiles": {"PLT-000155": {"lanes": {"wood": "pine_log"}}}},
            )
            rep = bl.build_report(root)
            self.assertEqual(rep["exact_species_matches_found"], 1)
            self.assertEqual(rep["missing_authored_species_count"], 6)
            self.assertTrue(rep["logs"]["scots_pine_log"]["has_exact_authored_species_witness"])
            self.assertFalse(rep["logs"]["english_oak_log"]["has_exact_authored_species_witness"])


if __name__ == "__main__":
    unittest.main()
