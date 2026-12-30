# V2 botanical clipping flora revision 10

New worlds at explicit V2 flora revision 10 can generate ten more existing
authored terrestrial plant assets in a sparse deterministic 9% pass of
eligible 16m cells left empty by revisions 0–9. Existing saves use their exact
stored generation revision; no original plant, stock or receipt is remapped.
The previous revision9 geography hash stays
f3386848c30bdfaa1cd0102b2856c8d0e161f622a00c03640ba0f16402cb2b12.
No new model pack, full surface allocation, new edible/wood capacity or
health treatment is introduced.

| Asset | Exact existing raw stock | Habitat |
|---|---|---|
| PLT-000053 yarrow | yarrow | Temperate meadows/woodland edge |
| PLT-000056 peppermint | peppermint_leaf | Moist temperate woodland/bank |
| PLT-000057 sage | sage_leaf | Warm drained meadow/open woodland |
| PLT-000058 thyme | thyme | Dry warm meadow/woodland |
| PLT-000059 lavender | lavender | Warm drained Mediterranean-like land |
| PLT-000060 rosemary | rosemary | Mild warm dry woodland/meadow |
| PLT-000067 mugwort | mugwort | Temperate meadow / woodland edge |
| PLT-000168 rattan | rattan_cane | Humid tropical forest |
| PLT-000173 papyrus | papyrus_stalk | Warm dry freshwater bank ≤32m |
| PLT-000174 bulrush | bulrush_stem | Moist temperate dry freshwater bank ≤40m |

Habitat limits are conservative game parameters, not claims that all
real-world species follow these precise ranges. Clipping refers to partial
above-ground leafy/aerial sprigs or stalks in abstract game stock units.
No root harvesting, medicinal benefit, ingestion, nectar conversion or
whole-plant felling is simulated. Original plant and nectar lifecycle
profiles remain untouched. The separate finite material pool belongs to
the existing LooseSources authority; ordinary reachable selected-plant
collection and Nearby discovery validate the current real plant identity,
mature stage, healthy active growth, dry access, weather and construction
occupation. It contains 3–6 abstract units, with at most one unit recovered
at each scheduled 30-day check for herbs or 60-day check for cane/stalks,
only when the actual plant is healthy and active. A missed recovery is not
banked. No automatic communal inventory or duplicated stock is produced.

Loose component schema 6 is emitted only when at least one botanical clipping
pool actually exists; it can coexist with earlier seed-search/loose stock.
Old schema 1–5 readers and prior V2 biology/stock identities are preserved.
The canonical gather binding digest does not change because these are
separate loose stock lanes rather than general edible or wood gathering.

## Verification

- **5,675/5,675** actual V2 checks. Seed20261230 discovered all ten exact
  species; compared 2,382 original source rows bit-identically; 272 new
  rows were actual habitat-eligible formerly empty cells. All ten raw stock
  transfers used real selected-plant collection and finite receipts. Over
  60 in-game days 17 material units recovered in the source pools but no
  player stock appeared. Through day180, 26 actual scheduled checks were
  blocked by inactive/unhealthy plant biology; every checked recovery
  obeyed the exact healthy/available-capacity rule.
- Actual occupied and remote source collection refused; dormant plant
  collection refused despite remaining finite reserve; attempted edible
  and wood gathering refused and nectar unchanged by material clipping.
- Day180 progressed save/restore verified both clipping and existing wild
  seed source/receipt in the same schema6 component. Old-schema smuggling
  and forged stock refill rejected. Prior rev9 positive receipt survives
  exact restore and prior world rejects new rev10 state.
- Historical actual rev9 regression **3,151/3,151**; legacy wild seed
  search **2,876/2,876**; original bamboo clipping **86/86**.
- Flora profile truth **2,519/2,519**; 112 wild-growth identities, 79 with
  current finite collection and 90 current actions. The exact 516-profile
  natural runtime audit separates existing crop-field proxies, marine
  candidate-only, catalog-only and geological references.

No physical 3GB Android performance claim is made from these host tests.
