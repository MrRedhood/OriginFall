# AG-W09 — Bounded Local Terrain Alteration Delta Contract

- **Status:** `standalone implemented and tested — ready for Dot review/integration` (**NOT in-game**)
- **Files:**
  - `antigravity/tools/ag_w09_terrain_delta.py`
  - `antigravity/tests/test_ag_w09_terrain_delta.py`

## Contract
- Pure deterministic integer-millimeter delta store preserving the canonical `1,500 × 1,500 km` world bounds (`0 <= x, z < 1_500_000`).
- Bit-exact `undo_last()` reversibility with zero floating-point drift.
- Caps: `MAX_OP_CELLS = 256` per op, `MAX_CELL_DELTA_MM = ±30_000 mm` cumulative per cell.
- Exact earthworks ledger (`total_cut_mm`, `total_fill_mm`, `net_soil_balance_mm()`).
- `from_save_dict()` strictly replays the ops log and rejects any forged `cell_deltas_mm` or cut/fill totals (not checksum-only).
- Does **not** handle road dispatch, traffic, or pathfinding. Godot/CI checks: **unrun — Dot cloud required**.
