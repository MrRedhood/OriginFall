# Antigravity AG-F27 & AG-F28 Validators

Static validation tools for OriginFall research dependency DAGs (AG-F27) and recipe production graph networks (AG-F28).

## Tools Included
1. `research_dag_validator.py` - Checks research nodes for cycles, missing prerequisites, era consistency, cost point validity, and duplicate asset unlocks.
2. `recipe_graph_validator.py` - Checks recipes for valid workstations, positive input/output amounts, and unresolved leaf inputs.

## Running Tests
```bash
python3 future_work/antigravity/ag_f27_f28/test_validators.py -v
```
