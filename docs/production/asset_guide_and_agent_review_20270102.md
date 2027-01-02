# Asset guide and agent proposal review — 2027-01-02

Scope: main `1a2225d5d123ff2359c5ecb53e66fbd99f03dc08`, compare from `b4e8bb3c543e02c30d7f8289941df0188ee15442`. Seven newer commits are future-work/proposal/documentation changes, not a production gameplay admission.

## Exact intervening commit disposition

- `754dbd10ae3898657eefa03e8eaceea8a38a836f` (AG-F03/F22): design proposal only; unregistered utility keys and seed/output mappings.
- `e16945c49290181f6501a16fdd355c223c827522` (Astra F27/F31): isolated recovery accepted as fixture evidence only; F31 recovery and cross-fix tests reproduced, current F27 stress corpus not rerun.
- `a3fd2c246c20e25b5aaa7a900dd3a677405cdbc3` (Astra F21–F24): isolated interrupted route/production tests reproduced; live integration remains blocked, no gameplay promotion.
- `83dacf29d19194b7a9c6b2b81f0c76e192208845` (AG-F04/F23): design proposal only; no canonical transport/ecology bindings.
- `b5c71bf2ad1089a1052404afc4650ffe9f1c909b` (AG-F05/F24): design proposal only; unregistered zoning/recipe/station identities and material tokens.
- `6db2e70b9252f26809b12a7eeab7f78ee20abf8a` (AG-F25/F29): design proposal only; chemistry ids absent and physical cargo assumptions unsupported.
- `1a2225d5d123ff2359c5ecb53e66fbd99f03dc08` (AG-F30/F31/F32): design proposal only; fresh map contract conflict, noncanonical decision token and inaccurate traceability path.

## Asset coverage

The runtime guide index contains **4,275 visual identities** in 29 original categories (4,243 primary assets + 32 juvenile variants). In the tested real revision-15 session, the existing owner-aware guide classifier reports 1,370 build blueprints, 333 living/cultivation references, 377 inventory-linked assets, 2 working carrier designs, and 2,193 reference-only identities. Every identity remains navigable. These counts describe the guide's actual bound owners, not all available developer construction definitions.

The developer compiler's exact fixture manifest contains 2,375 construction plans, 1,387 playable and 988 reference-only; 1,072 recipes (996 playable and 76 reference-only); 2,729 resources (1,080 playable and 1,649 reference-only); 100 research families (95 playable and 5 reference-only) and 99 technology tokens (92 playable and 7 reference-only). 906 source-chain witnesses. Manifest SHA-256: `b16bd16989bc21772f6c78a3dc66a136e0318edeef597ed7c3383e098629cdf5`. Distinguish scoped guide counts from developer/compiler counts.

Guide changes: owner-linked assets sorted first, accurate per-item status badge and reusable category glyph, bounded 50-item pages; direct links select exact hidden metadata without copying the ID into the player's search box. Profile and recipe dependency screens retain IDs internally but show actual human-readable names. The detail cache remains bounded to three. Category glyphs are not unique asset images, and archival art is not a claim that the pictured system can operate.

Executed (Godot 4.8 headless, imported source project):
- ASSET_CONNECTIONS_QA 7,254/7,254 (includes new no-visible-ID, owner-first sort and category coverage assertions).
- COMPLETE_ASSET_GUIDE_QA 13,918/13,918.
- RECIPE_DEPENDENCY_GUIDE 138/138 (real independent world, 640×320 and 1600×720, exact link identity and read-only owner hash).
- CITY_PLAYABILITY_QA 19,689/19,689.
- Lazy World Guide 13/13.

These are host verification receipts, not physical Android FPS or new functionality claims.

## Astra6.3

The exact latest future scripts were independently reproduced in isolated execution. No production file was changed by the proposal scripts.

- F21: passed; 2 deliveries, 11 units delivered, 8 spoilage, 20 fuel, 5 queued.
- F22: passed; 18 goods, 66 coins, 3 shipments, 1 canceled.
- F23: passed; 6-day dispatch, 90/90/60/30/0 deliveries, 21 outage waste.
- F24: passed; 916 build-hours, 3 batches, 30 plywood, 6 offcuts, 42 power.
- F31: passed 256 event fixture, 3 rejected, 2 quarantine; recovery test 14/14 both normal and optimized Python.
- Cross-fix suite: 15/15 normal and 15/15 optimized Python. Current F27 full stress corpus not independently re-executed in this pass.

Production activation remains blocked on owning the exact transfers, inventory, weather, utility, receipt/save and named labor semantics through the real session. In particular, the live plywood recipe is **Prepare Plywood** with six oak planks and six pine planks, output ten plywood, two counted loss units, eight person-hours, five game-hour minimum and two workers; the F24 proposed offcuts/power accounting does not match existing canonical recipe semantics. A successful standalone fixture is not an authorization to overwrite the real ledger/recipe.

## Antigravity (repo-only agent; no Godot/cloud access)

Inspected 11 exact new JSON proposals and compared against the runtime visual index and canonical production catalog, preserving the existing proposals for later development. No proposal has a sufficient real owner-and-resource evidence chain for immediate runtime admission.

| Proposal | Independent finding / next requirement |
|---|---|
| AG-F03 utilities | Three proposed UTL keys absent from visual registry. Need exact visual, capacity, connection owner and saved state. |
| AG-F04 transport | Three proposed TRN keys absent; exact geometry/footprint/transport owner not proven. |
| AG-F05 zoning | Three invented ZONE keys; canonical housing capacities and autonomous owner semantics needed. |
| AG-F22 seed/harvest | Three SEED keys absent. Proposed outputs wheat_grain, barley_grain, flax_fiber_and_seed absent; map to real crop stocks and seed discovery rather than inventing aliases. |
| AG-F23 ecology | Two proposed ECO identities absent; natural_hide_drop unsupported. Need actual species identity, discovery/live lifecycle and output owner. |
| AG-F24 livestock/food production | Two invented recipe IDs, two nonexistent stations and all eight proposed input/output tokens missing from canonical table (raw_wool, wooden_spindle, woolen_cloth, organic_waste, fresh_fish, rock_salt, salted_fish, brine_residue). |
| AG-F25 manufacturing | Two invented recipe IDs, two nonexistent stations and all nine proposed input/output tokens absent. |
| AG-F29 cargo data | structural_steel_beam is canonical, fresh_milk is not. Physical mass/temperature assumptions are not validated for abstract stock token units. |
| AG-F30 scenarios | Two proposed scenarios use 1500×1500km instead of 500×500km current new-map contract. Old save compatibility is a separate scope. |
| AG-F31 events | Proposed flood decision refers to noncanonical timber token and treats labor concept as ingredient; needs actual event lifecycle, stock/labor owner and decision receipt validation. |
| AG-F32 traceability | Proposed spring water test filename is absent; actual test is verify_spring_seep_stock.gd. Require exact script paths and observed output before claims. |

Next: keep these proposals in future work, not active menu/recipes. Audit real canonical existing building definitions and material witnesses; promote only exact finite, staffed roles with acquisition receipts and save/replay QA. No generic production grants, spec-only aliasing, future-only claim inflation, or arbitrary recipe replacement.
