# Independent V2 catalog capability closure (2026-12-30)

The immutable 2,360 construction definitions remain in the same order, with all
historical prefix fingerprints intact. A registered model, quoted construction
cost or descriptive role is **not** proof of a working service. The V2
construction browser now defaults to unlocked operational plans; **All
plans** retains locked operational plans and clearly marked, non-placeable
reference designs. The workshop's alternate blueprint picker and World Guide
use the same evidence. Earlier preview modes keep their historical galleries;
already saved buildings, construction projects and stock remain valid. This
change does not add a new simulation owner or silently discard any placed
building.

## Owner-backed classification

`game/scripts/city_playability.gd` uses exact existing owner admission tables
for housing capacity, owned storage, paths, finite water and surface
collection, staffed safety, supportive care, education, institute boosts,
retail, lighting, crops, animal assignment and the other actual V2 effects.
Executable recipes are those admitted by the existing industry/station
authority with no unsupported operating services (including the existing
special-case delivered-water felt process). It does not infer a working
hospital, factory, transit depot, research laboratory, etc. from its name.
For example, the reference ambulance depot has no dispatch effect; the
operational computing research laboratory offers only its existing education
boost, not computer production. Exact school/institute admission tables now
have one definition shared by education/research and the classifier.

The research HUD distinguishes operational unlocks, reference designs and
reference recipes. Pure reference-only families cannot consume new points;
a family used as a prerequisite to an actual effect remains a genuine
research gate. Old purchased families, IDs, costs, prerequisites and saved
ledger schema are unchanged and remain readable. Resource routes distinguish
implemented conditional acquisition (including verified recipe station
bindings) from descriptions with no implemented acquisition. Existing owned
stock can still be consumed even when there is no new acquisition route.

These statuses describe implemented mechanisms, **not guaranteed fresh-world
availability**. Legal sites, material acquisition, skills, eras, staff,
weather, animal/seed availability and finite stock still matter. The
compiler separately calculates an abstract input-chain witness from the
direct source table and admitted recipes. This witness does not guarantee
quantities, site feasibility, or that every station can be bootstrapped.

## Reproducible pre-livestock-integration receipt

Exact V2 revision 15 with fauna revision 7, Godot 4.8 Linux headless and the
existing staged 205-pack runtime. No source or archive assets deleted.

| Domain | Playable / owner-backed | Reference-only | Total |
|---|---:|---:|---:|
| Building definitions | 815 | 1,545 | 2,360 |
| Resource acquisition routes | 814 | 1,767 | 2,581 |
| Recipe station bindings | 742 | 100 | 842 |
| Research families | 87 | 6 | 93 |
| Production technology tokens | 27 | 11 | 38 |

Of the 1,545 reference building definitions, 1,507 are exterior-only
expansion plans; 38 have no proven operational effect for their role.
The 815 owner-backed plans include 519 housing and existing genuine
specialized services, 2 procedural route IDs, and 6 adjustable livestock
assignment plots. The independent compiler receipt here predates the managed
livestock economy additions and therefore does not claim those outputs.
The guide's 4,275 registered visual identities classify as 813 build,
333 living, 377 stock, 2 working carriers and 2,750 reference. Two procedural
route definitions are not registered art IDs.

The abstract acquisition input-chain witness reaches 572 resources; 165
operational building definitions require at least one material without that
witness. Such a mechanism is not a promise of full economy closure. Its site
quote remains conditional, and the full report exposes the exact unwitnessed
material IDs. Do not inflate these counts into complete industrial or
civilization simulation.

Test receipts:
- `CITY_PLAYABILITY_QA checks=13468 failures=0`: every definition, source,
  recipe input/output and research family classified; every executable
  producer surfaced on its exact resource; reference-only research purchase
  rejected; prior purchased reference-family save retained; deterministic
  fixture match.
- `ASSET_CONNECTIONS_QA checks=5275 failures=0`: exact guide coverage and
  no reference art turned into a spawn or build action.
- `EXTERIOR_COSTS checks=5607 failures=0`: original 1,610 expansion cost
  and visual checks retained, exact historical exterior cost estimate still
  shown but placement disabled from either V2 UI, real hearth quote and
  prior lower-level construction stock/payment/save checks preserved.
- `CITY_RESOURCE_SUPPLY_QA checks=280 failures=0` and
  `CITY_CALENDAR_RESEARCH_QA checks=376 failures=0`.

The compact fixture `world_generation/tests/fixtures/city_playability_manifest.json`
records every exact ID in a status list, per-domain evidence digests and the
full report digest; it is test data, not shipped runtime. The new
`verify_city_playability.gd` suite is classified in
`run_independent_regression.py`; CI fails if a changed catalog diverges
without explicitly regenerating and reviewing the ledger. Full machine
evidence includes operation types, exact station IDs, routes,
source-chain witness and unwitnessed material IDs. Generate/read it using
an imported staged project and pinned Godot:

```sh
godot --headless --path <staged-project> --script game/tests/verify_city_playability.gd
# Developer mode only, when intentional catalog changes need reviewed fixture renewal:
godot --headless --path <staged-project> --script game/tests/verify_city_playability.gd -- --write-manifest --write-report /tmp/city-playability.json
# Copy the staged tests/fixtures/city_playability_manifest.json back to the source
# after comparing the report. Re-run without --write-manifest in CI.
```

Manifest SHA256 for this pre-managed-livestock receipt:
`530e7494f5fee82807d2c17a8c0ffc5f3045776eb9f6824832d58073b3c97424`.

No claim of physical Android frame rate, full catalog supply closure or final
combined-phase CI is made by this focused host receipt.

## Managed livestock catalog integration

The actual `managed_livestock.gd` and adjustable plot owner now supply the
catalog's source of truth. All six plot types advertise exact assignment,
upkeep and births; each lists only its compatible species' implemented
products, derived from the same egg, milk, wool and manure policy tables
as the simulation. The World Guide links a managed product to its exact
compatible plot IDs. It does not offer an arbitrary Nearby collection,
fabricate an animal, or grant stock when viewing an entry.

The 33 exact managed product identities add 33 conditional acquisition
routes to the previous compiler receipt. All 33 are present in the canonical
production catalog. Product eligibility is limited to a completed compatible
plot, actual admitted healthy adult, allocated keeper and finite feed/water.
Milk requires a birth in the previous 180 game days; eggs require an adult
non-incubating female on the alternate-day cycle; sheep wool is on a 90-day
adult age cycle. Captured dogs, cats, mules and peafowl can use supported
upkeep/placement policies, but have **no managed commodity output policy**.
No unsupported slaughter products, veterinary services or trading are
claimed by these routes.

Integrated compiler receipt: `CITY_PLAYABILITY_QA checks=13577 failures=0`
on the combined updated livestock session, ecology and construction sources.
The additional assertions check all 33 product sources and exact compatible
plots, all six plot mechanisms, their absence from legacy preview route
claims, and real in-game cow-milk guide facility links and absence of
arbitrary Nearby collection or stock mutations.

| Domain | Playable / owner-backed | Reference-only | Total |
|---|---:|---:|---:|
| Building definitions | 815 | 1,545 | 2,360 |
| Resource acquisition routes | 847 | 1,734 | 2,581 |
| Recipe station bindings | 742 | 100 | 842 |
| Research families | 87 | 6 | 93 |
| Production technology tokens | 27 | 11 | 38 |

Abstract input-chain witness: 610 resources (38 more than the prior 572).
165 operational building definitions still require at least one material
without a witnessed acquisition chain. A graph witness is not an economic
guarantee: the actual game must supply healthy compatible breeding stock,
staff, terrain, water, feed and building inputs. Distinct source/output
IDs and exact compatible plot mappings are in the full report.

The updated checked-in manifest SHA256 is
`8fe8b1cd5c1200c29bc22ffb887b7e7f5740ef772da1a3f5e29dd6d49d5932f1`.
The separate complete asset guide verification passed
`COMPLETE_ASSET_GUIDE_QA checks=13858 failures=0`, preserving the former
11,498 profile/cost/labor assertions plus one explicit non-operational or
operational estimate-label check for every construction definition.
