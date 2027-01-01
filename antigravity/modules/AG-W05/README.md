# AG-W05 — Standalone Finite `spring_water` Natural Extraction Module

- **Status:** `ready for Dot execution/integration` (standalone tested Python module; **NOT in-game**)
- **Target missing root:** `spring_water` (`47` direct dependent recipes, `35` hypothetical single-root closures in `docs/production/executable_recipe_gap_roots_20270101.md`).
- **Files:**
  - `antigravity/tools/ag_w05_spring_water_source.py`
  - `antigravity/tests/test_ag_w05_spring_water_source.py`

## Contract

- Produces **only** exact resource ID `spring_water` (never aliases `river_freshwater`, `lake_water`, or `rainwater`).
- Deterministic cell seeding from `(world_seed, cell_x, cell_z, elevation_m >= 40.0, moisture >= 0.25, on_dry_land=True)` with `12%` candidate chance.
- Finite aquifer pool (`18..42` units) with bounded daily seasonal recharge (`spring: 1.25×`, `summer: 0.75×`, `autumn: 1.00×`, `winter: 0.50×`).
- Per-shift extraction cap `1..6` units, requires named `worker_id` and unique `receipt_id`, rejects depletion/over-extraction/duplicates/unknown sites/backward clocks.
- Lossless JSON save/restore with SHA-256 `digest` integrity check.

## Dot Integration Notes

- Port `evaluate_spring_site` + `SpringWaterOwner` into Dot's live loose-source / water-source owner (additive save key so legacy saves remain inert).
- Godot/CI execution: **unrun — Dot cloud required**.
