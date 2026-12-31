#!/usr/bin/env python3
"""Unit tests for AG-A05 material evidence handoff."""

from __future__ import annotations

import json
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))
import ag_a05_material_evidence as me  # noqa: E402


def write_json(path: Path, data: dict) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(data), encoding="utf-8")


class TestMaterialEvidence(unittest.TestCase):
    def test_synthetic_closure_analysis(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            glb = root / "assets" / "runtime" / "lighting" / "Lamp.glb"
            glb.parent.mkdir(parents=True, exist_ok=True)
            glb.write_bytes(b"glTFdummy")

            write_json(
                root / "world_generation" / "data" / "production_catalog.json",
                {
                    "resources": {
                        "cast_bronze": {"era": "Bronze Age", "category": "Refined metals", "source": "Alloy furnaces"},
                        "aluminum_ingot": {"era": "Industrial", "category": "Refined metals", "source": "Smelters"},
                    },
                    "workstations": {"BLD-000223": {}},
                    "recipes": [
                        {
                            "id": "cast_bronze_stock",
                            "workstation": "BLD-000223",
                            "era": "Bronze Age",
                            "inputs": {"bronze_ingot": 10},
                            "outputs": {"cast_bronze": 9},
                        }
                    ],
                },
            )
            write_json(
                root / "world_generation" / "game" / "data" / "asset_profiles" / "LGT.json",
                {
                    "records": {
                        "LGT-000011": {"name": "Beacon", "verified_visual_path": "assets/runtime/lighting/Lamp.glb"},
                        "LGT-000019": {"name": "Lantern", "verified_visual_path": "assets/runtime/lighting/Missing.glb"},
                        "LGT-000022": {"name": "Tripod", "verified_visual_path": "assets/runtime/lighting/Lamp.glb"},
                    }
                },
            )
            write_json(
                root / "world_generation" / "game" / "data" / "asset_profiles" / "BLD_7.json",
                {
                    "records": {
                        "BLD-000928": {"name": "Elec Lab"},
                        "BLD-000929": {"name": "Comp Lab"},
                    }
                },
            )
            write_json(
                root / "assets" / "manifests" / "refined_metal_material_visual_resolver.json",
                {"resource_mappings": {"cast_bronze": {"mesh": "dummy"}}},
            )

            rep = me.analyze_material_closure(root)
            self.assertEqual(rep["missing_target_profiles"], [])
            self.assertEqual(len(rep["resource_audit"]["cast_bronze"]["producer_recipes"]), 1)
            self.assertEqual(len(rep["resource_audit"]["aluminum_ingot"]["producer_recipes"]), 0)
            self.assertFalse(rep["target_plans"]["LGT-000019"]["files"][0]["exists"])
            self.assertTrue(rep["target_plans"]["LGT-000011"]["files"][0]["exists"])
            md = me.render_markdown(rep)
            self.assertIn("AG-A05", md)
            self.assertIn("cast_bronze", md)

    def test_missing_target_profile_detected(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            write_json(
                root / "world_generation" / "data" / "production_catalog.json",
                {"resources": {}, "workstations": {}, "recipes": []},
            )
            rep = me.analyze_material_closure(root)
            self.assertEqual(len(rep["missing_target_profiles"]), 5)


if __name__ == "__main__":
    unittest.main()
