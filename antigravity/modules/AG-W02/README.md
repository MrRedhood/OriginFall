# AG-W02 — Data-Only Seeded Natural Scenario Descriptors

- **Status:** `standalone implemented and tested — ready for Dot review/integration` (**NOT in-game**)
- **Files:**
  - `antigravity/modules/AG-W02/natural_scenarios.json` (`5` deterministic natural scenarios)
  - `antigravity/tools/ag_w02_scenario_validator.py`
  - `antigravity/tests/test_ag_w02_scenario_validator.py`

## Contract
- Pure natural descriptors (`world_seed`, `world_size_m`, `climate_id`, `terrain_bias_id`, `preferred_biome`, slope/moisture/elevation constraints) linked strictly to `AG-W01` immutable profiles.
- Strict allowlist validator rejects unknown or runtime-gameplay keys (no incident choices, citizen immigration, currency, disaster toggles, or objectives).
- Godot/CI checks: **unrun — Dot cloud required**.
