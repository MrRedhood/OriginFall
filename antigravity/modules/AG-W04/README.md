# AG-W04 — Standalone Persistent Fishery Module

- **Status:** `standalone implemented and tested — ready for Dot review/integration` (**NOT in-game**)
- **Files:**
  - `antigravity/tools/ag_w04_persistent_fishery.py`
  - `antigravity/tests/test_ag_w04_persistent_fishery.py`

## Contract
- Distinguishes `river` / `estuary` (`connected_to_external_trade=True`) from `closed_lake` (`False`).
- Overlapping catch zones on the same `water_body_id` share one finite fish stock pool with broodstock floor.
- Rejects off-window catches, non-finite inputs, unauthorized workers, repeated `(worker_id, day)` shifts, and missing gear.
- Seasonal regeneration respects carrying capacity (with `1.25×` hatchery upgrade bonus when present).
- Full semantic + invariant + SHA-256 `digest` validation on JSON save/restore.
- Godot/CI checks: **unrun — Dot cloud required**.
