import unittest
from antigravity.tools.ag_q03_streaming_benchmark import simulate_streaming_benchmark

class TestAGQ03Unit(unittest.TestCase):
    def test_benchmark_run(self):
        res = simulate_streaming_benchmark()
        self.assertEqual(res["status"], "pass")
        self.assertTrue(res["memory_bound_verified"])

if __name__ == "__main__":
    unittest.main()
