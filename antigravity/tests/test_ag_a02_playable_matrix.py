#!/usr/bin/env python3
"""Unit tests for AG-A02 playable/reference-only matrix."""

from __future__ import annotations

import json
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))
import ag_a02_playable_matrix as pm  # noqa: E402
from runtime_evidence_fixture import make_runtime


def write_json(path: Path, data: dict) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(data), encoding="utf-8")


class TestPlayableMatrix(unittest.TestCase):
    def test_classifies_all_buckets(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            write_json(
                root / "world_generation" / "game" / "data" / "asset_connections.json",
                {
                    "schema": 1,
                    "rows": {
                        "BLD-000001": [[], 0, ""],
                        "BLD-000928": [[], -1, ""],
                        "BLD-999999": [[], -1, ""],
                        "FAU-000001": [[], -1, ""],
                        "PFD-000001": [["bread"], -1, ""],
                        "PRS-000001": [["bauxite"], -1, ""],
                    },
                },
            )
            write_json(
                root / "world_generation" / "game" / "data" / "building_definitions.json",
                {"records": [{"id": "BLD-000001"}]},
            )
            write_json(
                root / "world_generation" / "game" / "data" / "animal_species.json",
                {"records": [{"id": "FAU-000001"}]},
            )
            write_json(
                root / "world_generation" / "data" / "production_catalog.json",
                {
                    "resources": {"bread": {}, "bauxite": {}, "wheat_flour": {}},
                    "workstations": {"BLD-000001": {}},
                    "technologies": {"t1": {}},
                    "recipes": [
                        {
                            "id": "bake_bread",
                            "workstation": "BLD-000001",
                            "inputs": {"wheat_flour": 1},
                            "outputs": {"bread": 1},
                        }
                    ],
                },
            )
            rep = pm.build_static_witness_matrix(root)
            rows = rep["rows"]
            self.assertEqual(rows["BLD-000001"]["classification"], "executable_witnessed")
            self.assertEqual(rows["BLD-000928"]["classification"], "material_blocked")
            self.assertEqual(rows["BLD-999999"]["classification"], "visual_only_reference")
            self.assertEqual(rows["FAU-000001"]["classification"], "living_ecology")
            self.assertEqual(rows["PFD-000001"]["classification"], "stock_with_recipe")
            self.assertEqual(rows["PRS-000001"]["classification"], "stock_external_or_reference")

    def test_runtime_ledger_overrides_static_registration_and_historical_blocker(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            _, full = make_runtime(root)
            rep = pm.build_matrix(root, full, require_full=True)
            self.assertEqual(rep["rows"]["BLD-000001"]["classification"], "runtime_building_reference_only")
            self.assertEqual(rep["rows"]["BLD-000001"]["historical_static_classification"], "executable_witnessed")
            self.assertEqual(rep["rows"]["BLD-000928"]["classification"], "runtime_building_playable")
            self.assertEqual(rep["rows"]["BLD-000928"]["historical_static_classification"], "material_blocked")
            self.assertEqual(rep["rows"]["PFD-000001"]["classification"], "linked_stock_reference_or_unclassified")
            self.assertEqual(rep["rows"]["APE-000001"]["classification"], "linked_stock_resource_playable")
            self.assertEqual(rep["rows"]["FAU-000001"]["classification"], "living_registration_only")
            self.assertEqual(rep["runtime_gameplay_only_building_ids"], ["BLD-930001"])
            self.assertEqual(rep, pm.build_matrix(root, full, require_full=True))
            md = pm.render_markdown(rep)
            self.assertIn("AG-A02", md)
            self.assertIn("finite_import_only_no_domestic_producer", md)
            compact = pm.build_matrix(root)
            self.assertIsNone(compact["runtime_material_summary"])
            self.assertIn("Material availability remains unverified", pm.render_markdown(compact))

    def test_reconciled_outputs_are_deterministic_and_do_not_overwrite_history(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            _, full = make_runtime(root)
            out = root / "audit"
            out.mkdir()
            history = out / "playable_matrix.json"
            history.write_text("historical bytes\n", encoding="utf-8")
            args = ["--repo-root", str(root), "--out-dir", str(out), "--full-report", str(full), "--require-full-report"]
            self.assertEqual(pm.main(args), 0)
            self.assertEqual(pm.main(args + ["--check-output"]), 0)
            self.assertEqual(history.read_text(), "historical bytes\n")
            generated = out / "runtime_reconciled_matrix.json"
            old_text = generated.read_text()
            # Same verified IDs and report but changed runtime source fingerprint.
            path = root / "world_generation/game/scripts/city_playability.gd"
            path.parent.mkdir(parents=True)
            path.write_text("# changed source\n", encoding="utf-8")
            self.assertEqual(pm.main(args + ["--check-output"]), 2)
            self.assertEqual(generated.read_text(), old_text)


if __name__ == "__main__":
    unittest.main()
