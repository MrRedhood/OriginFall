#!/usr/bin/env python3
"""Unit tests for AG-A09 vehicle R2 cohort 1 manifest & Blender script syntax."""

from __future__ import annotations

import json
import py_compile
import sys
import unittest
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(REPO_ROOT / "antigravity/tools"))
import ag_a09_build_vehicle_manifest as vm  # noqa: E402


class TestVehicleManifestPipeline(unittest.TestCase):
    def test_cohort1_manifest_pins_exact_30_targets_and_hashes(self) -> None:
        m = vm.build_manifest(REPO_ROOT)
        self.assertEqual(m["total_packs"], 3)
        self.assertEqual(m["total_targets"], 30)
        self.assertEqual(m["execution_status"], "unrun_Dot_cloud_required")
        for p in m["packs"]:
            self.assertEqual(len(p["source_sha256"]), 64)
            self.assertEqual(p["target_count"], 10)
            for t in p["targets"]:
                self.assertEqual(t["action"], "create_r2_from_r1")
                self.assertEqual(t["max_r2_triangles"], 200)
                self.assertTrue(t["r1_triangles"] is not None)
        md = vm.render_markdown(m)
        self.assertIn("unrun_Dot_cloud_required", md)
        self.assertIn("blender --background", md)

    def test_blender_script_compiles_cleanly(self) -> None:
        script = REPO_ROOT / "antigravity/tools/ag_a09_blender_generate_vehicle_r2.py"
        py_compile.compile(str(script), doraise=True)


if __name__ == "__main__":
    unittest.main()
