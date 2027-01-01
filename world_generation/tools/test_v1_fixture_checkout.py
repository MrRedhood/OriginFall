#!/usr/bin/env python3
import unittest
from pathlib import Path
from check_v1_fixture_checkout import WORKFLOW, verify, contracts, verify_direct_copies, covered_by_sparse

ROOT = Path(__file__).resolve().parents[2]
WORKFLOW_TEXT = (ROOT / WORKFLOW).read_text()
FIXTURE = "world_generation/tests/fixtures/v1_pre_joint_paid_alias_save.json"
PIN = "724c4036ea4daee1ed3e07e68c095e7063798746"

class V1FixtureCheckout(unittest.TestCase):
    def test_current_workflow_exact_tree_and_compact_fixture(self):
        sources, patterns, pins = contracts(WORKFLOW_TEXT)
        self.assertIn(FIXTURE, sources)
        self.assertIn(FIXTURE, patterns)
        self.assertEqual(pins[FIXTURE], PIN)
        count, pinned = verify(WORKFLOW_TEXT, ROOT, False)
        self.assertGreaterEqual(count, 1)
        self.assertGreaterEqual(pinned, 1)

    def test_actual_omitted_checkout_regression_fails(self):
        bad = WORKFLOW_TEXT.replace("            /" + FIXTURE + "\n", "")
        self.assertNotEqual(bad, WORKFLOW_TEXT)
        with self.assertRaisesRegex(ValueError, "sparse checkout lacks fixture.*v1_pre_joint"):
            verify(bad, ROOT, False)

    def test_wrong_immutable_pin_fails(self):
        with self.assertRaisesRegex(ValueError, "historical fixture pin differs.*v1_pre_joint"):
            verify(WORKFLOW_TEXT.replace(PIN, "0" * 40), ROOT, False)

    def test_unsupported_copy_expression_fails_closed(self):
        bad = WORKFLOW_TEXT + "\n          cp " + FIXTURE + "* /tmp/\n"
        with self.assertRaisesRegex(ValueError, "Unsupported V1 fixture copy"):
            contracts(bad)

    def test_all_literal_copy_sources_exact_and_sparse(self):
        self.assertGreater(verify_direct_copies(WORKFLOW_TEXT, ROOT, True), 300)

    def test_actual_canopy_test_omitted_checkout_regression_fails(self):
        path = "world_generation/tests/verify_measured_canopy_roles.gd"
        bad = WORKFLOW_TEXT.replace("            /" + path + "\n", "")
        self.assertNotEqual(bad, WORKFLOW_TEXT)
        with self.assertRaisesRegex(ValueError, "sparse checkout lacks direct copy.*verify_measured_canopy_roles"):
            verify_direct_copies(bad, ROOT, False)

    def test_anchored_wildcard_does_not_hide_missing_nested_test(self):
        self.assertTrue(covered_by_sparse("world_generation/planet_preview.gd", "world_generation/*.gd"))
        self.assertFalse(covered_by_sparse("world_generation/tests/new.gd", "world_generation/*.gd"))

if __name__ == "__main__":
    unittest.main()
