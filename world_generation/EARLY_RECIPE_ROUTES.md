# Early civilian recipe routes (461 authored recipes)

This additive data-only expansion reuses the exact canonical 2,368 resource IDs,
existing stations, manual player authority, game calendar, atomic stock
reservations, job validation and recipe book. No new assets, resources,
station definitions, technology grants, duplicate simulation or OriginAI changes.

| Route ID | Canonical finite input | Output | Recorded stock loss | Required station / knowledge / era | Minimum game hours / person-hours |
|---|---|---|---|---|---|
| reed_fiber_from_whole_reed | common_reed ×10 | common_reed_fiber ×5 | 5 | BLD-000031 communal hearth; fiber.prepare; Stone Age | 3 / 4 |
| split_willow_twig | willow_twig ×10 | green_firewood ×8 | 2 | BLD-000133 splitting yard; wood.basic; Stone Age | 2 / 3 |
| dry_crabapple | crabapple ×10 | dried_fruit ×5 | 5 | BLD-000116 herbal drying house; food.preserve; Neolithic | 12 / 3 |
| dry_rose_hip | rose_hip ×10 | dried_fruit ×5 | 5 | BLD-000116 herbal drying house; food.preserve; Neolithic | 12 / 3 |

All units are abstract balanced game stock, not kilograms, physical processing
yields or real food preparation/safety instructions. Each route retains the
existing two-worker maximum and ordinary station/time requirements. The
first two are genuinely available in the current Stone Age manual workshop
once the actual structures and knowledge exist. The last two deliberately
remain Neolithic and require food.preserve; no public player progression
system is claimed. Fruit availability is constrained by actual plant ecology.
Whole reed, reed culm and direct fiber manual choices use the same finite
standing reed pool; converting whole stock does not replenish that pool.
Willow twig gathering debits actual detached litter. Green firewood may be
dried at the existing drying shelter under its existing recipe, not instantly.

The original catalog already provided every canonically defined Stone Age and
Neolithic manufactured construction/textile/food output category. Requested
extra baskets, mats, wooden hand tools or adobe are not canonical resource IDs
in this dataset; no speculative stock or aliases have been added. Raw river,
lake and rainwater may not masquerade as spring or potable stock.

## Coverage and compatibility

461 authored recipes (81 Stone Age, 141 Neolithic), 332 distinct products,
275 leaf input IDs requiring an actual upstream receipt, 0 dependency cycles,
95 built definitions, 73 exact terrestrial station types / 457 applicable
recipes, 4 off-world routes excluded, unchanged 28 service-blocked terrestrial
station types / 97 routes. The unchanged 457 old recipes and all canonical
metadata, station names, technology names and mappings are preserved exactly
at the semantic record level. Exact historic catalog file SHA-256:
389a5a40d7d250843e6fe6a47c209342ffcc2e9e1e731e5b4bb63aa296cddafb
(457 definitions). Prior 364 catalog remains pinned unchanged. The
independently regenerated two-ancestor manifest fingerprints every historical
recipe and validates the common resource/station/technology contract;
unknown digests and new recipe jobs under historical digests are rejected.
No existing save schema was changed.

## Evidence

Exhaustive Godot 4.8 fixture verification executed all 461 authored routes
with finite explicit synthetic receipts, time/work and exact output, with
zero failures. Separate exact 364 and 457 progressed/mid-hour migration
tests preserve full semantic state across distinct work budgets and reject
forged stock, altered historical recipe semantics and new job under previous
digest. The real ordinary no-fixture owner test uses actual seeded river
deposits, authentic harvested oak and detached willow/litter, and actual
whole-reed gathering from the shared pool. Both structures are constructed
with real inputs and the two-person workforce; the new recipes reserve
10 reeds and 10 twigs, produce exactly 5 fiber and 8 green firewood after
elapsed work and save/restore, then consume 10 additional reeds and 2 fiber
to make 9 thatch. Exact stock loss is 10. Source receipts are all actual
gather/loose owner receipts, not development credits. Independent owner fixture
constructs the herbal dryer, checks era/technology gates and executes both
future-eligible fruit routes with finite explicit synthetic inputs. Current
operation remains standalone; no physical Android performance claim.

The static station report retains 97 service-dependent recipe flags; one of them (the explicitly Bronze-entitled felt operation) now has the bounded independent local water service described in LOCAL_WATER_SERVICE.md. It remains era/stock/utility-gated; the other 96 service-dependent recipes remain unavailable until their real prerequisites are implemented.
