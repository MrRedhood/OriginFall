# AG-W03 — Standalone Sustainable Mature-Forest Owner

- **Status:** `standalone implemented and tested — ready for Dot review/integration` (**NOT in-game**)
- **Files:**
  - `antigravity/tools/ag_w03_sustainable_forest.py`
  - `antigravity/tests/test_ag_w03_sustainable_forest.py`

## Hardening (applying Dot's AG-W05 adversarial review)
- Rejects `NaN`/`Inf` terrain inputs (`elevation_m` in `[0, 6000]`, `slope_deg` in `[0, 45]`).
- Requires authoritative `known_workers` membership and enforces **one shift per `(worker_id, day)`**.
- Requires `age_days >= maturity_days` for any harvest (no felling seedlings/saplings).
- Debits finite owned sapling stock on planting; zero free trees or instant maturity.
- Enforces configurable `min_reserve_mature` biodiversity floor.
- Full semantic + invariant + SHA-256 `digest` validation on JSON save/restore.
- Godot/CI checks: **unrun — Dot cloud required**.
