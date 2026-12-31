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
from runtime_evidence_fixture import make_runtime, encode, digest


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
            rep = bl.build_visual_candidate_report(root)
            self.assertEqual(rep["visual_form_candidate_count"], 1)
            self.assertEqual(rep["without_visual_form_candidate_count"], 6)
            self.assertTrue(rep["logs"]["scots_pine_log"]["has_visual_form_candidate"])
            self.assertFalse(rep["logs"]["scots_pine_log"]["has_specific_named_wood_lane_candidate"])
            self.assertEqual(rep["profile_declared_specific_name_count"], 0)
            self.assertFalse(rep["logs"]["english_oak_log"]["has_visual_form_candidate"])

    def test_runtime_reference_does_not_promote_form_candidate(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            ledger, full_path = make_runtime(root)
            catalog_path = root / "world_generation/data/production_catalog.json"
            catalog = json.loads(catalog_path.read_bytes())
            full = json.loads(full_path.read_bytes())
            manifest = json.loads(ledger.read_bytes())
            for id, _ in bl.TARGET_LOGS:
                catalog["resources"][id] = {}
                full["resources"][id] = {"status": "reference_only", "producers": [], "source_chain_witness": False, "source_kinds": []}
                manifest["domains"]["resources"]["reference_only_ids"].append(id)
                manifest["counts"]["resources"]["reference_only"] += 1
            manifest["domains"]["resources"]["reference_only_ids"].sort()
            recipe = {"id": "plank_scots", "workstation": "BLD-000139", "inputs": {"scots_pine_log": 10}, "outputs": {"bread": 7}}
            catalog["recipes"].append(recipe)
            full["recipes"][recipe["id"]] = {"status": "reference_only", "stations": [], "input_chain_witness": False}
            manifest["domains"]["recipes"]["reference_only_ids"].append(recipe["id"])
            manifest["domains"]["recipes"]["reference_only_ids"].sort()
            manifest["counts"]["recipes"]["reference_only"] += 1
            full["counts"] = manifest["counts"]
            for domain in ("resources", "recipes"):
                manifest["domains"][domain]["evidence_sha256"] = digest(encode(full[domain]))
            full_path.write_bytes(encode(full) + b"\n")
            manifest["full_report_sha256"] = digest(full_path.read_bytes())
            write_json(ledger, manifest)
            write_json(catalog_path, catalog)
            write_json(root / "world_generation/game/data/asset_profiles/PLT.json", {"records": {"PLT-000155": {"name": "Pine", "description": "scots pine model form", "plant_access": {"current_actions": [{"kind": "wood", "resource_id": "pine_log"}]}}}})
            write_json(root / "world_generation/data/plant_ecology_profiles.json", {"PLT-000155": {"form": "scots_pine", "wood_capacity": 240}})
            write_json(root / "world_generation/data/gather_bindings.json", {"profiles": {"PLT-000155": {"lanes": {"wood": "pine_log"}}}})
            report = bl.build_report(root, full_path, require_full=True)
            self.assertEqual(report["visual_form_candidate_count"], 1)
            self.assertEqual(report["validated_exact_living_harvest_lane_count"], 0)
            self.assertEqual(report["runtime_reference_log_count"], 7)
            self.assertEqual(report["powered_sawmill_consumer_runtime_statuses"], {"plank_scots": "reference_only"})
            self.assertFalse(report["logs"]["scots_pine_log"]["validated_exact_living_harvest_lane"])
            compact = bl.build_report(root)
            self.assertIsNone(compact["validated_exact_living_harvest_lane_count"])
            self.assertIn("pine_log", bl.render_markdown(report))


if __name__ == "__main__":
    unittest.main()
