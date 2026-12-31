# AG dairy activation audit: keep reference-only (2027-01-01)

Actual current source at 5a8733a, Godot 4.8. The audited production catalog,
construction owner, research owner, playability classifier and resource
guide files were byte-identical to the recovered runtime test stage.
The asset PBL-000025 is an authored 8.8 × 6.7 m nominal dairy exterior;
its profile explicitly requires milk supply and refrigeration. The AG
keyword-based "housing_household_shelter" proposal is incorrect.

Existing canonical routes (three milks each, unchanged):

| Recipe | Station | Era/tech | Input/output/loss | Time/labor |
|---|---|---|---|---|
| cheese_cow_milk, cheese_goat_milk, cheese_sheep_milk | BLD-000104 Cheesemaking Hut | Neolithic / food.dairy | 10 exact species milk → 4 cheese; 6 loss | 8 game hours; 4 person-hours; max 2 |
| yogurt_cow_milk, yogurt_goat_milk, yogurt_sheep_milk | BLD-000106 Dairy Processing House | recipe Neolithic / food.dairy; structure Industrial with original gates | 10 exact species milk → 8 yogurt; 2 loss | 8 game hours; 4 person-hours; max 2 |

The original station definitions block actual process operation for good
reason: BLD-000104 "Dairy water hygiene and cool curing are not yet
simulated"; BLD-000106 "Clean-water service and cooling storage are not
yet simulated". Both ordinary recipe quote and persisted job replay reject
blocked operations except explicitly proven paid kiln, felt utility and
commissioned power exceptions. Do not add dairy to those exceptions without
equivalent service authorization and historical proof.

Read-only actual-session DAIRY_BLOCKER_AUDIT 20/20:
* Cow/goat/sheep milk all have actual livestock route and abstract
  source-chain witness. All six exact recipe input witnesses true,
  unresolved IDs empty, executable=false.
* BLD-000104/106, BLD-000661/662 and PBL-000025 remain reference-only.
  The river/lake water treatment recipes have possible raw inputs but
  are themselves blocked by actual intake, watershed, treatment quality,
  filtration and process power. No potable_water acquisition witness.
* Existing rainwater basin is raw/nonpotable, wash owner is not a dairy
  sanitation process, and thermal service provides limited citizen
  warmth/shade rather than cooling or curing of stock. Storage custody
  does not establish refrigeration.
* Production/construction snapshots unchanged. No source, recipe,
  building, unlock, material or save changes made.

Before genuine integration: implement and verify an appropriate exact
hygienic water/process authority (not raw-water relabeling), paid and
finite cool-curing/storage capacity and time constraints, named production
work and stock conservation, service interruption and receipt-backed
historical restore. Then admit only the exact researched canonical
station/recipe whose full prerequisite proof exists; PBL-000025 may be
considered an authored variant only with actual cost/geometry and owner
compatibility. Do not grant early Industrial structure or new milk,
potable water, refrigerated goods or research.

Related shoreline store audit: neighboring historical intertidal
shed plans BLD-001821/1822/1823/1825/1827/1828/1830 have paid generic
5×4m Neolithic plans, but exact driftwood, nori/dulse/kelp, mussel and
clam stock lack source-chain witnesses. Do not activate as if those
resources are obtainable. Existing reed shed remains exact and separate.
