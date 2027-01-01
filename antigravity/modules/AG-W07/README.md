# AG-W07 — Standalone Perennial Orchard Lifecycle Module

- **Status:** `standalone implemented and tested — ready for Dot review/integration` (**NOT in-game**)
- **Files:**
  - `antigravity/tools/ag_w07_perennial_orchard.py`
  - `antigravity/tests/test_ag_w07_perennial_orchard.py`

## Contract
- Non-instant stage progression: `sapling -> young -> mature -> senescent -> dead -> removed`.
- Finite sapling debit on planting, disease severity scaling, seasonal fruit harvest (once per year), and one-time timber recovery on removal.
- Authoritative `known_workers`, one shift per `(worker_id, day)`, finite numeric checks, and full semantic + stage/age invariant + SHA-256 `digest` validation on JSON save/restore.
- Godot/CI checks: **unrun — Dot cloud required**.
