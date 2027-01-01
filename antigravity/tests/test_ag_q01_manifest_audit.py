import unittest
from antigravity.tools.ag_q01_manifest_audit import audit_manifests

class TestAGQ01Unit(unittest.TestCase):
    def test_audit_run(self):
        res = audit_manifests()
        self.assertEqual(res["status"], "pass")
        self.assertIsInstance(res["manifests_checked"], list)

if __name__ == "__main__":
    unittest.main()
