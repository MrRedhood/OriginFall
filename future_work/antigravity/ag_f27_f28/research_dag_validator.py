"""
Antigravity AG-F27: Static Research DAG Validator
Validates research trees/graphs for:
- Cycles
- Unknown ID prerequisites
- Unreachable prerequisites
- Duplicate unlocks
- Era consistency / invalid era transitions
- Cost reasonability / positive cost points
"""

import json
import sys
from typing import Dict, List, Set, Any

class ResearchDAGValidator:
    def __init__(self, research_data: Dict[str, Any]):
        self.nodes = research_data.get("nodes", {})
        self.errors: List[str] = []
        self.warnings: List[str] = []

    def validate(self) -> bool:
        self.errors.clear()
        self.warnings.clear()

        node_ids = set(self.nodes.keys())
        unlocked_assets: Dict[str, str] = {} # asset_id -> node_id

        for node_id, node in self.nodes.items():
            # Check required fields
            for field in ["id", "name", "era", "cost", "prerequisites", "unlocks"]:
                if field not in node:
                    self.errors.append(f"Node '{node_id}' missing required field '{field}'")

            # Check ID match
            if node.get("id") != node_id:
                self.errors.append(f"Node key '{node_id}' does not match node id field '{node.get('id')}'")

            # Check cost points (1-5 point reasoning or valid positive range)
            cost = node.get("cost", 0)
            if not isinstance(cost, int) or cost <= 0 or cost > 50:
                self.errors.append(f"Node '{node_id}' has invalid cost points: {cost} (must be between 1 and 50)")

            # Check prerequisites exist
            prereqs = node.get("prerequisites", [])
            for prereq in prereqs:
                if prereq not in node_ids:
                    self.errors.append(f"Node '{node_id}' references unknown prerequisite ID '{prereq}'")

            # Check duplicate unlocks
            unlocks = node.get("unlocks", [])
            for asset in unlocks:
                if asset in unlocked_assets:
                    self.errors.append(f"Asset '{asset}' unlocked by both '{unlocked_assets[asset]}' and '{node_id}'")
                else:
                    unlocked_assets[asset] = node_id

        # Check for cycles using DFS
        if not self._check_no_cycles():
            self.errors.append("Research DAG contains circular dependency cycles.")

        # Check for unreachable prerequisites (prerequisites in later eras than node)
        era_rank = {"neolithic": 1, "bronze": 2, "iron": 3, "medieval": 4, "industrial": 5, "modern": 6}
        for node_id, node in self.nodes.items():
            node_era = node.get("era", "neolithic").lower()
            node_rank = era_rank.get(node_era, 1)
            for prereq in node.get("prerequisites", []):
                if prereq in self.nodes:
                    prereq_era = self.nodes[prereq].get("era", "neolithic").lower()
                    prereq_rank = era_rank.get(prereq_era, 1)
                    if prereq_rank > node_rank:
                        self.errors.append(f"Node '{node_id}' (era {node_era}) has prerequisite '{prereq}' from later era ({prereq_era})")

        return len(self.errors) == 0

    def _check_no_cycles(self) -> bool:
        visited: Dict[str, int] = {} # 0: unvisited, 1: visiting, 2: visited

        def dfs(node_id: str) -> bool:
            state = visited.get(node_id, 0)
            if state == 1:
                return False # Cycle detected
            if state == 2:
                return True
            
            visited[node_id] = 1
            for prereq in self.nodes.get(node_id, {}).get("prerequisites", []):
                if prereq in self.nodes:
                    if not dfs(prereq):
                        return False
            visited[node_id] = 2
            return True

        for node_id in self.nodes:
            if visited.get(node_id, 0) == 0:
                if not dfs(node_id):
                    return False
        return True

if __name__ == "__main__":
    if len(sys.argv) < 2:
        print("Usage: python3 research_dag_validator.py <research_json_file>")
        sys.exit(1)
    
    with open(sys.argv[1], "r") as f:
        data = json.load(f)
    
    validator = ResearchDAGValidator(data)
    success = validator.validate()
    if success:
        print("Research DAG validation: PASS")
        sys.exit(0)
    else:
        print("Research DAG validation: FAIL")
        for err in validator.errors:
            print(f" - {err}")
        sys.exit(1)
