import unittest
import json
import os
from research_dag_validator import ResearchDAGValidator
from recipe_graph_validator import RecipeGraphValidator

class TestAntigravityValidators(unittest.TestCase):
    def test_valid_research(self):
        fixture_path = os.path.join(os.path.dirname(__file__), "fixtures", "valid_research.json")
        with open(fixture_path, "r") as f:
            data = json.load(f)
        validator = ResearchDAGValidator(data)
        self.assertTrue(validator.validate())
        self.assertEqual(len(validator.errors), 0)

    def test_invalid_research_cycle(self):
        fixture_path = os.path.join(os.path.dirname(__file__), "fixtures", "invalid_research_cycle.json")
        with open(fixture_path, "r") as f:
            data = json.load(f)
        validator = ResearchDAGValidator(data)
        self.assertFalse(validator.validate())
        self.assertTrue(any("cycle" in err.lower() for err in validator.errors))

    def test_valid_recipes(self):
        fixture_path = os.path.join(os.path.dirname(__file__), "fixtures", "valid_recipes.json")
        with open(fixture_path, "r") as f:
            data = json.load(f)
        validator = RecipeGraphValidator(data)
        self.assertTrue(validator.validate())
        self.assertEqual(len(validator.errors), 0)

    def test_invalid_recipes_missing_input(self):
        fixture_path = os.path.join(os.path.dirname(__file__), "fixtures", "invalid_recipes_missing_input.json")
        with open(fixture_path, "r") as f:
            data = json.load(f)
        validator = RecipeGraphValidator(data)
        self.assertFalse(validator.validate())
        self.assertTrue(any("unresolved" in err.lower() for err in validator.errors))

if __name__ == "__main__":
    unittest.main()
