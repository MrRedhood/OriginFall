#!/usr/bin/env python3
"""Unit tests for AG-A08 canopy flora Cohort 2 manifest builder."""

from __future__ import annotations

import json
import sys
import unittest
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(REPO_ROOT / "antigravity/tools"))
import ag_a08_flora_cohort2_manifest as fm  # noqa: E402


class TestFloraCohort2Manifest(unittest.TestCase):
    def test_reconciles_all_271_flora_with_zero_overlap(self) -> None:
        m = fm.build_cohort2_manifest(REPO_ROOT, verify_disk_sha=True)
        self.assertEqual(m["execution_status"], "unrun_Dot_cloud_required")
        self.assertEqual(m["total_targets"], 39)
        self.assertEqual(m["counts_by_kind"], {"palm": 2, "tree": 37})
        sk = m["skipped"]
        self.assertEqual(
            sk["already_approved_far"] + sk["cohort1_already_selected"] + sk["remaining_non_canopy_deferred"] + m["total_targets"],
            271,
        )
        # Ensure zero overlap with Cohort 1 IDs and every target budget is valid
        rec = json.loads((REPO_ROOT / "antigravity/modules/AG-A09/flora_primary_lod_reconciliation.json").read_text())
        cohort1_ids = {r["id"] for r in rec["rows"] if r.get("future_selected")}
        approved_ids = {r["id"] for r in rec["rows"] if r.get("approved_far")}
        seen = set()
        for p in m["packs"]:
            self.assertTrue(p["source_pins"]["disk_verified"])
            for role in p["roles"]:
                rid = role["id"]
                self.assertNotIn(rid, seen)
                self.assertNotIn(rid, cohort1_ids)
                self.assertNotIn(rid, approved_ids)
                self.assertGreaterEqual(role["max_r2_triangles"], 7)
                self.assertLessEqual(role["max_r2_triangles"], 200)
                seen.add(rid)
        self.assertIn("AG-A08", fm.render_markdown(m))


if __name__ == "__main__":
    unittest.main()
