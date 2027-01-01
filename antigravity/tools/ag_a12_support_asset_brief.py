import json
import os
import unittest

def generate_support_asset_briefs():
    briefs = [
        {
            "id": "AST-SUPP-001",
            "name": "Operational Utility Transformer & Substation",
            "category": "infrastructure_utility",
            "footprint": {"width": 4, "depth": 4},
            "era": "industrial_modern",
            "purpose": "Local power distribution node and voltage regulation for industrial/civic grids without overloading residential transformers.",
            "target_budget": {"r0_tris": 1800, "r1_tris": 450, "r2_tris": 120},
            "inputs": ["electrical_cable", "steel_structural_beam", "concrete_slab"],
            "outputs": ["regulated_power_node"],
            "provenance": "Original authored design following OriginFall industrial architecture conventions; MIT/redistributable asset license."
        },
        {
            "id": "AST-SUPP-002",
            "name": "Compost & Organic Waste Bins",
            "category": "municipal_sanitation",
            "footprint": {"width": 2, "depth": 2},
            "era": "medieval_industrial",
            "purpose": "Localized organic waste collection point to produce fertilizer/potash feedstock and reduce urban hygiene degradation.",
            "target_budget": {"r0_tris": 800, "r1_tris": 200, "r2_tris": 60},
            "inputs": ["raw_organic_refuse", "wooden_plank"],
            "outputs": ["compost_feedstock"],
            "provenance": "Original authored design following OriginFall sanitary asset specifications."
        }
    ]
    return briefs

class TestAG12SupportAssetBrief(unittest.TestCase):
    def test_brief_structure(self):
        briefs = generate_support_asset_briefs()
        self.assertEqual(len(briefs), 2)
        for b in briefs:
            self.assertIn("id", b)
            self.assertIn("target_budget", b)
            self.assertLessEqual(b["target_budget"]["r2_tris"], 150)

if __name__ == "__main__":
    unittest.main()
