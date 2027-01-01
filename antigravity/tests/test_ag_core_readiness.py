import unittest
from antigravity.tools.ag_core_readiness import verify_antigravity_core_readiness

class TestAGReadinessUnit(unittest.TestCase):
    def test_readiness_run(self):
        res = verify_antigravity_core_readiness()
        self.assertEqual(res["status"], "pass")
        self.assertEqual(res["readiness_level"], "action-ready")

if __name__ == "__main__":
    unittest.main()
