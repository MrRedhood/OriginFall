#!/usr/bin/env python3
import unittest
from pathlib import Path
from check_v1_fixture_checkout import WORKFLOW, verify, contracts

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

if __name__ == "__main__":
    unittest.main()
