#!/usr/bin/env python3
"""Unit tests for AG-A03/A04/A06 reference-plan triage & Batch 1 builder."""

from __future__ import annotations

import json
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))
import ag_a03_reference_triage as rt  # noqa: E402


def write_json(path: Path, data: dict) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(data), encoding="utf-8")


class TestReferenceTriage(unittest.TestCase):
    def test_triage_classification_and_batch_ordering(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            write_json(
                root / "world_generation/tests/fixtures/city_playability_manifest.json",
                {
                    "full_report_sha256": "abc",
                    "domains": {
                        "buildings": {
                            "reference_only_ids": [
                                "BLD-000046",
                                "BLD-000028",
                                "BLD-000061",
                                "LGT-000005",
                                "BLD-999999",
                            ]
                        }
                    },
                },
            )
            write_json(
                root / "world_generation/game/data/asset_profiles/BLD_0.json",
                {
                    "records": {
                        "BLD-000046": {
                            "name": "Small Farmhouse",
                            "era": "Neolithic",
                            "category": "Building exterior",
                            "description": "Houses 5 citizens; 6 × 4 m.",
                            "source": "docs/assets/asset_status.md",
                        },
                        "BLD-000028": {
                            "name": "Salted-Food Store",
                            "era": "Bronze Age",
                            "category": "Building exterior",
                            "description": "Preserved food capacity.",
                            "source": "docs/assets/asset_status.md",
                        },
                        "BLD-000061": {
                            "name": "Riverbank Fishing Shelter",
                            "era": "Neolithic",
                            "category": "Building exterior",
                            "description": "Shelters 3 fishers.",
                            "source": "docs/assets/asset_status.md",
                        },
                    }
                },
            )
            write_json(
                root / "world_generation/game/data/asset_profiles/LGT.json",
                {
                    "records": {
                        "LGT-000005": {
                            "name": "Torch stand",
                            "era": "Prehistoric",
                            "category": "Lighting asset",
                            "description": "Outdoor torch.",
                        }
                    }
                },
            )

            summary, batch1 = rt.build_triage_and_batch1(root, batch_size=10)
            self.assertEqual(summary["total_reference_only_plans"], 5)
            self.assertEqual(summary["counts_by_triage_class"]["ready_for_Dot_review"], 2)
            self.assertEqual(summary["counts_by_triage_class"]["blocked_missing_mechanism"], 1)
            self.assertEqual(summary["counts_by_triage_class"]["visual_only"], 2)
            # Neolithic farmhouse comes before Bronze Age store
            self.assertEqual([p["id"] for p in batch1["proposed_plans"]], ["BLD-000046", "BLD-000028"])
            self.assertEqual(batch1["proposed_plans"][0]["footprint_hint"], "6×4 m")
            self.assertIn("Batch 1", rt.render_batch1_md(batch1))


if __name__ == "__main__":
    unittest.main()
