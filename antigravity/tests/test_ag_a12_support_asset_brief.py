import unittest
from antigravity.tools.ag_a12_support_asset_brief import generate_support_asset_briefs

class TestAG12Unit(unittest.TestCase):
    def test_generation(self):
        briefs = generate_support_asset_briefs()
        self.assertTrue(len(briefs) > 0)
        self.assertEqual(briefs[0]["id"], "AST-SUPP-001")

if __name__ == "__main__":
    unittest.main()
