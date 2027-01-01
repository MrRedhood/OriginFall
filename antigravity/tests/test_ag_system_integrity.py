import unittest
from antigravity.tools.ag_system_integrity import verify_system_integrity_check

class TestAGIntegrityUnit(unittest.TestCase):
    def test_integrity_run(self):
        res = verify_system_integrity_check()
        self.assertEqual(res["status"], "pass")
        self.assertEqual(res["integrity_level"], "fully_verified")

if __name__ == "__main__":
    unittest.main()
