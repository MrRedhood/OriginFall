# AG-M01 data-only pack proposal — acceptance review

**Reviewed revision:** `6dc641c841295213a5693c7f1bba48e1d98f8a2e`, 2027-01-01.
**Disposition:** received, reviewed, standalone-only; no duplicate loader added.
**Actual results:** exact AG Python 2/2 and existing OriginFall optional-content
compiler Python 14/14 passed. Seven read-only adversarial observations below.
No runtime, catalog, stock, mod activation, asset or save changes.

## Existing authoritative optional-content boundary

The inspected live files match the exact reviewed revision:
- `world_generation/tools/optional_content_packs.py`: Git blob
  bc270a8fd55a14c598ba1142c31f052fc27e6bde.
- `world_generation/tools/test_optional_content_packs.py`: blob
  2b54db17b143fdca557e41d45574df4819c80060.
- `world_generation/game/scripts/optional_content_profiles.gd`: blob
  ea34ad88ae8f1592cfb9b049aaa0dc572818f6be.
- `world_generation/game/data/optional_content_index.json`: blob
  6d6e84d9a7b5aee52b1a239575735e826d67ba4a.

The existing **build-stage** compiler accepts an explicitly selected, ordinary
local pack directory and exact lock file, not discovered/downloaded modules.
Its lock pins source commit, content policy (legacy/V1), base catalog SHA, each
manifest's SHA and exact version. It requires typed, exact schema/key sets,
rejects symlinks, special files, oversized input, duplicate JSON fields,
nonfinite constants and invalid display text. It recognizes biome, era, mod
and OriginAI *reference-only* collections, validates all members are existing
known canonical asset IDs (not new gameplay resources), and enforces
16 packs, 256 members per pack, 1024 total, 128KiB output. Dependency IDs and
versions must be explicitly pinned; missing, duplicate, self/incompatible
dependencies and cycles fail closed. OriginAI reference kinds must match the
actual declared ABI, never load a module.

`stage_android_preview.py` integrates the compiled output and stages its exact
SHA into project settings. Runtime `optional_content_profiles.gd` can only read
the expected hash-bound `res://game/data/optional_content_index.json`,
validates catalog SHA/tier, exact fields, bounded groups/members and prior
dependency order, and adds reference browsing groups only. A missing, invalid
or disabled index adds no groups; original catalog and simulation ownership
remain unchanged. It never accepts user:// files, arbitrary paths, native
modules, scripts or an untrusted runtime pack mount.
The default committed index is empty/disabled. This is a genuine existing
safe reference grouping hook, not a hot-loadable gameplay mod engine.
The 14 existing Python compiler tests cover determinism, dependency versions,
lock provenance, tamper, schema/scope, unknown/duplicate IDs, traversal,
duplicate JSON/nonfinite, symlink/special/budget, exact ABI and scope.
Existing staged Android/profile regression entry points were inspected,
not newly executed in this review.

AG-M01's positive tests cover an in-memory summary swap, ordinary dependency
order and rejection examples. Its validator returns only metadata/digest and
entry IDs, discarding actual item content; the class swaps dictionaries and
rolls back history. That is not loading a real manifest into a game catalog.

## Seven independent adversarial observations

The attached probe runs against exact unchanged AG-M01 Python code, using
inert strings and synthetic dicts only; it never opens a candidate path,
loads a module or executes a manifest payload.

| Probe | Observed behavior |
|---|---|
| Arbitrary path strings | Unknown fields accepted containing ../outside/scene.tscn, .gdc, .pck, and an external .gd-like URL with a query suffix. An extension blacklist is not a schema or safe asset resolver. |
| Invalid schema/identity/nonfinite | Boolean True schema accepted as 1, pack ID and version with terminal newline passed regex, empty namespace suffix accepted, unknown extra NaN hashed. |
| Invalid entry identity | Empty suffix, bidi control in ID and Inf numeric payload accepted in unknown category. |
| Unpinned dependency | Duplicate dependency silently deduplicated; extremely large arbitrary version accepted with no compatible version pin. |
| Missing bounds | 17 enabled packs, one with 257 members accepted, exceeding established actual mobile reference-pack limits. |
| Mutable rollback | Retain reference to prior active entry array, apply new package, mutate old array; rollback accepts inserted base-colliding ID. Snapshot is shallow, not immutable or revalidated. |
| Forged validation summary | Direct resolver accepted caller-supplied “validated” pack ID ../bad and wrong_namespace member without validating schema/digest/namespace. |

There is no demonstrated execution vulnerability in the standalone code
because it does not execute or open the payload strings; the problem is
assuming the summary validator is a safe admission boundary for future
runtime assets. It lacks exact payload schema, immutable authorization and
file/path/version/size provenance.

## Concrete remaining scope

The user-requested reference-only optional content hook already exists and
should be retained. If later adding real **gameplay** data packs, separately
version the authoritative schema and lock, define typed catalogs and
append-only namespaced IDs with exact cross-reference and dependency-version
validation; enforce exact asset provenance, permitted resource kinds and
budgets by explicit allowlists, not suffix blocklists. Parse raw bounded
ordinary UTF-8 files with duplicate/nonfinite rejection and immutable
snapshots. Build and validate on the authoritative compiler before
activation; prove save compatibility across removed/upgraded packs, stock and
research ownership, no unauthorized executable/native content, transactional
catalog state, migration/rollback integrity and Android RAM/export caps.
No new arbitrary runtime mount, network fetching or automatic code execution.

**Result:** keep current proven reference-only compiler/profile gate.
AG-M01 is reviewed standalone with unmet acceptance, not a new integrated
mod engine or production feature. Zero new active packs.
