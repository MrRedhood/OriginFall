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
            rep = pm.build_matrix(root)
            rows = rep["rows"]
            self.assertEqual(rows["BLD-000001"]["classification"], "executable_witnessed")
            self.assertEqual(rows["BLD-000928"]["classification"], "material_blocked")
            self.assertEqual(rows["BLD-999999"]["classification"], "visual_only_reference")
            self.assertEqual(rows["FAU-000001"]["classification"], "living_ecology")
            self.assertEqual(rows["PFD-000001"]["classification"], "stock_with_recipe")
            self.assertEqual(rows["PRS-000001"]["classification"], "stock_external_or_reference")
            md = pm.render_markdown(rep)
            self.assertIn("AG-A02", md)
            self.assertIn("BLD-000928", md)


if __name__ == "__main__":
    unittest.main()
