#!/usr/bin/env python3
"""Unit tests for AG-A06 era & technology-token completeness audit."""

from __future__ import annotations

import json
import sys
import tempfile
import unittest
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(REPO_ROOT / "antigravity/tools"))
import ag_a06_era_completeness as ec  # noqa: E402


def write_json(path: Path, data: dict) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(data), encoding="utf-8")


class TestEraCompleteness(unittest.TestCase):
    def test_synthetic_era_and_token_counts(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            write_json(
                root / "world_generation/data/production_catalog.json",
                {
                    "eras": ["Stone Age", "Space Age"],
                    "technologies": {"wood.basic": "Wood / Basic", "space.orbit": "Space / Orbit"},
                    "resources": {
                        "log": {"era": "Stone Age"},
                        "titanium_panel": {"era": "Space Age"},
                    },
                    "recipes": [
                        {"id": "split_log", "era": "Stone Age", "technology": "wood.basic"},
                        {"id": "orbit_panel", "era": "Space Age", "technology": "space.orbit"},
                    ],
                },
            )
            write_json(
                root / "world_generation/tests/fixtures/city_playability_manifest.json",
                {
                    "domains": {
                        "recipes": {"playable_ids": ["split_log"]},
                        "resources": {"playable_ids": ["log"]},
                        "technology_tokens": {
                            "playable_ids": ["wood.basic"],
                            "reference_only_ids": ["space.orbit"],
                        },
                    }
                },
            )
            rep = ec.build_report(root)
            self.assertEqual(rep["era_count"], 2)
            self.assertEqual(rep["zero_playable_recipe_eras"], ["Space Age"])
            self.assertEqual(rep["reference_only_token_ids"], ["space.orbit"])
            self.assertEqual(rep["by_era"]["Stone Age"]["recipes_playable"], 1)
            self.assertEqual(rep["by_era"]["Space Age"]["resources_reference_only"], 1)
            self.assertIn("AG-A06", ec.render_markdown(rep))


if __name__ == "__main__":
    unittest.main()
