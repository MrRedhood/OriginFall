#!/usr/bin/env python3
"""Unit tests for AG-A11 build-card & category coverage manifest."""

from __future__ import annotations

import json
import sys
import tempfile
import unittest
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(REPO_ROOT / "antigravity/tools"))
import ag_a11_build_card_coverage as bcc  # noqa: E402


def write_json(path: Path, data) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(data), encoding="utf-8")


class TestBuildCardCoverage(unittest.TestCase):
    def test_classifies_all_four_card_states(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            write_json(
                root / "world_generation/tests/fixtures/city_playability_manifest.json",
                {"domains": {"buildings": {"playable_ids": ["BLD-1", "BLD-2", "BLD-3", "BLD-4"]}}},
            )
            write_json(
                root / "world_generation/game/data/v1_build_card_index.json",
                {"runtime_atlas_bytes": 1000, "cards": {"BLD-1": {"kind": "authored_render", "page": 0, "cell": 0}}},
            )
            dev_p = root / "world_generation/game/ui/developer_card_BLD-2.webp"
            dev_p.parent.mkdir(parents=True, exist_ok=True)
            dev_p.write_bytes(b"RIFF")
            write_json(
                root / "world_generation/game/data/exterior_previews.json",
                [["BLD-3", "Gallery Shed", "Storage", "Neolithic"]],
            )
            write_json(
                root / "world_generation/game/data/asset_profiles/BLD_0.json",
                {"records": {"BLD-4": {"name": "No Card Yet", "category": "Craft", "era": "Bronze"}}},
            )

            rep = bcc.build_coverage_report(root)
            self.assertEqual(rep["playable_plan_count"], 4)
            self.assertEqual(
                rep["coverage_counts"],
                {
                    "developer_exact_webp": 1,
                    "exterior_preview_only": 1,
                    "missing_card": 1,
                    "v1_atlas_card": 1,
                },
            )
            self.assertEqual(rep["missing_authored_card_count"], 2)
            md = bcc.render_markdown(rep)
            self.assertIn("BLD-4", md)


if __name__ == "__main__":
    unittest.main()
