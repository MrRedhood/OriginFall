# AG-M01 — Data-Only Mod / Biome / Era Pack Validator

- **Status:** `standalone implemented and tested — ready for Dot review/integration` (**NOT in-game**)
- **Files:**
  - `antigravity/tools/ag_m01_data_pack_validator.py`
  - `antigravity/tests/test_ag_m01_data_pack_validator.py`

## Contract
- Strictly **data-only**: rejects executable extensions (`.gd`, `.py`, `.sh`, `.so`, `.dll`, `.exe`, `.wasm`, `.js`, etc.) and executable keys (`script`, `executable`, `gdscript`, `autoload`, `command`, `shell`, `eval`).
- Requires `<pack_id>:` namespace prefix on all entry IDs; detects intra-pack, cross-pack, and base-catalog collisions.
- Resolves deterministic topological load order with missing-dependency and cycle rejection.
- Transactional `SafePackLoader.apply_packs()` and `rollback()` ensure failed packs never corrupt active state.
- Godot/CI checks: **unrun — Dot cloud required**.
