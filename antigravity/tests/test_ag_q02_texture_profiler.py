import unittest
from antigravity.tools.ag_q02_texture_profiler import profile_texture_assets

class TestAGQ02Unit(unittest.TestCase):
    def test_profiler_run(self):
        res = profile_texture_assets()
        self.assertEqual(res["status"], "pass")
        self.assertGreaterEqual(res["total_files"], 0)

if __name__ == "__main__":
    unittest.main()
