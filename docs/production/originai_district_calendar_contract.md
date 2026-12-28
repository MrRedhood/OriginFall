# District day and checkpoint chronology hardening

OriginAI ad740b2 exact source, rebuilt Linux x86_64 release (Rust 1.101.0,
CMake 3.31.10), actual OriginFall workforce GDExtension (Godot 4.8).
This is the **existing optional synthetic district**, not the entire
canonical OriginAI world or a merged inventory.

Implemented in `originai_workforce.gd`, `building_construction.gd`, and
`independent_session.gd`:
* Binding revision locks an attached district to the actual construction
  owner. New explicit local/native calendar anchor supports districts
  started after game day 0. Direct attached ticks and duplicate/native
  mismatched receipts fail; only the actual owner dispatch can advance.
* Attached checkpoint schema 3 persists anchor and exact completed
  local/native day, validates JSON day/version bounds, native returned
  view day, route and workplace references before swapping the candidate
  world/session. Bad/stale receipts cannot silently advance again. Existing
  standalone v1/v2 remain readable; attached zero-offset legacy chronology
  can be proven, but unrecorded late-start offsets are rejected safely.
* The test suite treats the two inventories as separate and does not mix
  conservation units. Same-day checkpoint identity authentication, whole
  canonical-world time/save authority and transactional inventory mapping
  remain separate work.

Actual evidence:
- 97 controlled native-protocol chronology assertions; actual PlanetWorld.
- 18 full independent-session checkpoint/restore checks with controlled
  protocol, then 18 with the real native Linux bridge (twice, all exit 0).
- Existing actual native workforce and magic suite twice, all exit 0,
  717 profession IDs, 216 spell definitions, actual staffed magic/research.
- Original save recovery 55/55, live independent scene 32/32, and 365-day
  deterministic calendar regression including three mid-year save reloads
  and different work budgets (no regressions).
- Native library hashes: liboriginai.so
  `0e8a1d97213702bdf65d6435ebe38bde3430a123481e56f20461dc28d51bf7e7`,
  libworkforce.so
  `839b45507af130aaf05dfa0ed28a1e136d516d2f65b358ba9a7a616d7e156a97`.
  These are verification-only build products, not committed native binaries.

Raw receipts in `verification/integration/`. Existing independent runner's
native tests are explicitly classified; `--suite native` requires actual
compiled native bridge and `--suite complete` includes them with all
independent tests. Independent `all` does not report native tests passed.
No physical Android claim. The existing older late-start save with missing
anchor is an explicit unsupported migration, never a reset or silent date
substitution.

Strict regression runner itself: 8 Python tests passed. Its isolated native
selected run also passed all four chosen tests (controlled chronology plus
all three real native tests), native_status=pass, overall selected_pass.
This staged source subset intentionally did not contain 117 unrelated
full-suite scripts, so this is not a complete independent suite run.
See `native_runner_selected_receipt.json` and matching raw log hashes.
