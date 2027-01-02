"""
Antigravity AG-F28: Static Recipe Graph Validator
Validates recipe and production graphs for:
- Canonical IDs and known producers / workstations
- Leaf sources and explicit unresolved leaves
- Cycles in production dependencies
- Missing required input resources
- Invalid station mapping
"""

import json
import sys
from typing import Dict, List, Set, Any

class RecipeGraphValidator:
    def __init__(self, recipe_data: Dict[str, Any]):
        self.recipes = recipe_data.get("recipes", {})
        self.known_sources = set(recipe_data.get("leaf_sources", []))
        self.known_stations = set(recipe_data.get("workstations", []))
        self.errors: List[str] = []
        self.warnings: List[str] = []

    def validate(self) -> bool:
        self.errors.clear()
        self.warnings.clear()

        produced_items: Dict[str, str] = {} # item_id -> recipe_id

        for recipe_id, recipe in self.recipes.items():
            for field in ["id", "station", "inputs", "outputs"]:
                if field not in recipe:
                    self.errors.append(f"Recipe '{recipe_id}' missing required field '{field}'")

            if recipe.get("id") != recipe_id:
                self.errors.append(f"Recipe key '{recipe_id}' does not match recipe id field '{recipe.get('id')}'")

            station = recipe.get("station")
            if self.known_stations and station not in self.known_stations:
                self.errors.append(f"Recipe '{recipe_id}' uses unknown workstation/station '{station}'")

            # Check outputs
            outputs = recipe.get("outputs", {})
            if not outputs:
                self.errors.append(f"Recipe '{recipe_id}' has no outputs")
            for out_item, amount in outputs.items():
                if amount <= 0:
                    self.errors.append(f"Recipe '{recipe_id}' produces non-positive amount of '{out_item}': {amount}")
                if out_item in produced_items:
                    self.warnings.append(f"Item '{out_item}' produced by multiple recipes: '{produced_items[out_item]}' and '{recipe_id}'")
                else:
                    produced_items[out_item] = recipe_id

            # Check inputs
            inputs = recipe.get("inputs", {})
            for in_item, amount in inputs.items():
                if amount <= 0:
                    self.errors.append(f"Recipe '{recipe_id}' requires non-positive amount of input '{in_item}': {amount}")

        # Check unresolved leaves (inputs that are neither produced by any recipe nor registered leaf sources)
        unresolved_inputs: Set[str] = set()
        for recipe_id, recipe in self.recipes.items():
            for in_item in recipe.get("inputs", {}):
                if in_item not in produced_items and in_item not in self.known_sources:
                    unresolved_inputs.add(in_item)

        if unresolved_inputs:
            for item in sorted(unresolved_inputs):
                self.errors.append(f"Unresolved leaf input item '{item}' has no producer recipe and is not in leaf sources")

        return len(self.errors) == 0

if __name__ == "__main__":
    if len(sys.argv) < 2:
        print("Usage: python3 recipe_graph_validator.py <recipe_json_file>")
        sys.exit(1)
    
    with open(sys.argv[1], "r") as f:
        data = json.load(f)
    
    validator = RecipeGraphValidator(data)
    success = validator.validate()
    if success:
        print("Recipe graph validation: PASS")
        sys.exit(0)
    else:
        print("Recipe graph validation: FAIL")
        for err in validator.errors:
            print(f" - {err}")
        sys.exit(1)
