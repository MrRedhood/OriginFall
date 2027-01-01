# AG-W01 — Deterministic Climate & Terrain-Bias Scenario Math

- **Status:** `standalone implemented and tested — ready for Dot review/integration` (**NOT in-game**)
- **Files:**
  - `antigravity/tools/ag_w01_climate_scenarios.py`
  - `antigravity/tests/test_ag_w01_climate_scenarios.py`

## Contract
- Pure stateless math helpers designed to layer on OriginFall's existing seeded world (`1_500_000 m` V2 or `1_000_000 m` V1) without creating a second world owner.
- Authoritative immutable climate profiles (`mild`, `temperate`, `harsh`) and terrain-bias profiles (`balanced`, `valley`, `mountain`).
- Rejects booleans, `NaN`/`Inf`, unknown profiles, negative days/precip, unsupported world sizes, and out-of-bounds coordinates.
- Bounded outputs: temperature `[-55, 55] °C`, precip multiplier `[0.2, 2.5]`, elevation `[0, 6000] m`.
- Godot/CI checks: **unrun — Dot cloud required**.
