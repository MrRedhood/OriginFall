# AG-W08 — Standalone Livestock Movement / Split-Herd & Care Contract

- **Status:** `standalone implemented and tested — ready for Dot review/integration` (**NOT in-game**, design reference only alongside Dot's existing managed husbandry owner)
- **Files:**
  - `antigravity/tools/ag_w08_livestock_herd.py`
  - `antigravity/tests/test_ag_w08_livestock_herd.py`

## Contract
- Authoritative species table (`cattle`, `sheep`, `goat`, `pig`, `chicken`) with space-per-head, breeding age, daily feed/water, and gestation days.
- Atomic worker-escorted transfer across pens (species match + capacity checked before mutation; zero duplication/loss).
- Biological breeding requires both an eligible adult male and eligible adult female in the same pen (no asexual cloning).
- Finite feed/water care debit and veterinary medicine treatment.
- Authoritative `known_workers`, one shift per `(worker_id, day)`, bounded caps, and semantic receipt validation + derived `worker_days_used` on save/restore.
- Godot/CI checks: **unrun — Dot cloud required**.
