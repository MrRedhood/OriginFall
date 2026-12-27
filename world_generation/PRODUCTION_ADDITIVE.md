# Additive production catalog expansion and historical-save compatibility

All quantities and game-hour durations are balancing units, not real food-safety,
industrial process, or manufacturing instructions. The resource registry remains
the exact 2,368 existing canonical IDs. The published 364 recipes are unchanged:
their entire original JSON entries, existing station/technology metadata and
resource metadata match the archived published catalog. 93 recipes have been
appended (457 total, 332 distinct outputs, 273 externally sourced leaves, no cycles).
The additions include ordinary grain, food, plant fibers, named silk, woodworking,
thatch, preservation and civil materials. Five ordinary abstract stock routes use
the checked cement clinker works, flat glass sheet factory, river and lake
treatment works. A checked exterior or defined recipe is not proof that a
building can be constructed, powered, supplied, or operated hygienically;
those conditions belong to the construction/service adapter. There is no actual
water-treatment or cement-making instruction, no real hazardous chemistry,
and no guarantee of complete economic bootstrap. External leaves must still
come from validated gathering, inventory transfer, or future upstream systems.

## Save compatibility

Schema/API are unchanged. Current catalog SHA-256 is
`389a5a40d7d250843e6fe6a47c209342ffcc2e9e1e731e5b4bb63aa296cddafb`.
The sole admitted historical digest is the published exact 364-file
`032a1f127a2531c7b76b74d6687bc2ccf9519533e9c7d968f69ffd6eb7f3b20e`
(Git blob dc8939416af6f49d6a925148bb95f5367ddd4517).
The pinned manifest (40 KiB; maximum accepted length 256 KiB, four ancestors)
contains normalized semantic fingerprints for all 364 old recipes, old canonical
resource and source digest, schema/unit/era values, old workstation names and
sources and technology labels. The whole manifest SHA-256 is
`263b43c98341cb5e4462f6984209dd8fbdf68761d92483fecb7a94efd58fbd8e`.
Any changed field rejects the ancestor while preserving current exact-digest
operation. Unknown digest, historical job referencing a new recipe, malformed
ledger and forged stock are rejected. The production restore validates all
previous transactional reservations and pending cursor state and promotes the
digest only after an atomic accepted restore. Runtime uses only the current
catalog and 40 KiB manifest; the 364-file is a development regression fixture,
not an Android runtime dependency.

## Reproduction and evidence

Godot 4.8 stable local Linux headless test:
`godot --headless --path . --script tests/verify_additive_compatibility.gd`.
The fixture initially generated from actual original catalog has completed work,
two pending jobs, partial hour cursor, source transfers, consumed and released
construction escrows. Its deterministic continuation under budget 1 versus 100
preserves exact complete state apart from promoted digest and conserved stock.
State SHA-256 after continuation:
`671ff56abbaa77be743bd4c3e601006f0fca0bb7a670ff014b9e7df83e38b76b`.
The test also deliberately modifies a valid prior recipe duration and rejects
the historical save. All checks exited 0.
`godot --headless --path . --script tests/verify_production.gd` executed all 457
actual recipe jobs across 11 eras from explicit finite synthetic upstream stocks.
Every output and conservation assertion passed, plus partial save/replay,
construction escrow, station locks, pause/cancel, capacity and corruption
checks. Linux headless tests are not physical Android device performance proof.

To reproduce the catalog build from the archived exact previous file, run
`python expand_catalog.py` and
`godot --headless --path . --script tests/build_compatibility_manifest.gd`.
Do not regenerate the pinned compatibility manifest from a changed ancestor.
Additional future ancestors require reviewed exact source and fingerprints.

## Subsequent early civilian routes

See [EARLY_RECIPE_ROUTES.md](EARLY_RECIPE_ROUTES.md): 4 additive verified routes, 461 current authored recipes, unchanged 332 product IDs and pinned exact 364 + 457 predecessors. Historical numbers above describe the original expansion.

## Regional timber fuel follow-up

See REGIONAL_FUEL_ROUTES.md: three additional genuinely accessible
Stone Age wood-to-green-firewood routes, 464 current authored recipes
and preserved 332 outputs. The exact 461 catalog is now an additional
verified save ancestor alongside 364 and 457; prior historical sections
describe their original milestones.
