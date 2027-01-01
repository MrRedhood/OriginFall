import unittest
from antigravity.tools.ag_q09_world_reference_audit import audit_world_references

class TestAGQ09Unit(unittest.TestCase):
    def test_audit_run(self):
        res = audit_world_references()
        self.assertEqual(res["status"], "pass")
        self.assertGreaterEqual(len(res["reference_comparisons"]), 1)

if __name__ == "__main__":
    unittest.main()
