# AG-W06 — Standalone Crop Infestation & Rotation Module

- **Status:** `standalone implemented and tested — ready for Dot review/integration` (**NOT in-game**)
- **Files:**
  - `antigravity/tools/ag_w06_crop_infestation.py`
  - `antigravity/tests/test_ag_w06_crop_infestation.py`

## Contract
- Deterministic order-independent spread across adjacent same-family crop plots + monoculture pressure.
- Crop rotation resets `consecutive_same_family` and cuts carryover infestation by 60%.
- Season/humidity/temperature severity scaling with finite numeric validation.
- Early-harvest salvage requires `growth_pct >= 60%` and yields reduced stock based on infestation; `clear_and_replant_prep` resets infestation at the cost of a named worker shift.
- Authoritative `known_workers`, one shift per `(worker_id, day)`, and full semantic + SHA-256 `digest` save/restore validation.
- Does **not** replace Dot's existing farm/early-harvest owner. Godot/CI checks: **unrun — Dot cloud required**.
