# Early forest workplaces (independent manual workshop)

Two distinct original completed exteriors are now usable independent settlement buildings, without generating art or changing the native OriginAI world:

| Asset | Function | Existing art, exact verified levels |
|---|---|---|
| BLD-000121 Primitive Wood Gathering Camp | Dedicated manual branch/twig bundling into green firewood | Forest_Gathering_013.glb R0/R1/R2 396/206/134 triangles; frame/damaged 120/206 |
| BLD-000130 Forest Fruit and Nut Gathering Hut | Dedicated manual packing of already-owned dried forage and nuts into existing camp ration stock | Same original pack, distinct R0/R1/R2 1297/656/240 triangles; frame/damaged 252/640 |

The original forestry plan is `docs/buildings/originfall_buildings_batch_004.md`. These are adapted operational game-stock routes, not engineering bills of materials, food safety advice or automatic resource collection. Building stage quantities use existing finite riverbank, wood and reed stocks; woven bindings/cover use existing reed fiber/thatch. Players must collect/produce those materials first, place on a surveyed clear, sufficiently level drained forest or modeled nearby woodland margin, and actually complete the ordinary labor/material stages. Stone Age and existing stone-tools knowledge remain the construction gate. Each recipe additionally uses existing wood.basic or food.hearth knowledge. Actual output occurs after ordinary recipe work; no local tree, fruit, food, population, interior, storage capacity, forestry workforce or direct citizen control is granted simply by building either exterior.

Three wood branch/twig batch recipes and two larger dried-fruit/nut packing recipes are additive station alternatives that free the hearth. They use existing `oak_branch`, `willow_branch`, `willow_twig`, `green_firewood`, `camp_dried_wild_forage`, `hazelnut`, `walnut` and `camp_fruit_nut_ration` IDs. Output and inputs remain transactional. Existing 500 recipes and all 2,370 resource definitions are unchanged. The new catalog contains 505 recipes; the original raw 95-definition terrestrial station audit retains 496 routes, five additional routes bind the two runtime extension buildings, and four off-world routes remain unavailable.

## Location and existing save identity

The woodland site rule checks actual modeled biome/forest identity, or a bounded 32 m neighboring sample, plus existing slope, footprint, dry footing and vegetation/site clearance. It does not imply botanical supply or geological survey. Restore verifies the woodland, slope, moisture, water and placement-height conditions at the original construction day for the new building type.

The additional definitions intentionally live in `game/data/early_workplaces.json` and append **after** the existing 95 original rows, 15 separate campus rows, and 2 route rows. The old exact 112-entry runtime ordering and fingerprint remain a validated prior prefix. The independent runtime now has 114 placeable definitions; the standalone raw 95-row authored catalog and its previous fixture prefixes are unchanged. This avoids silently breaking expanded historical saves by inserting the new buildings before previously appended campus and route identities. The exact historical 500 recipe fixture is already admitted by the pinned cohort manifest, which remains unchanged.

## Existing art and mobile budget

Only one original repository GLB is newly staged in the independent playable project, not newly created or duplicated as another source asset. `Forest_Gathering_013.glb` is 2,350,912 bytes, SHA-256 `56b2f410394f79eeb1b815dfdbfeac31aa2cac7a062098d92d718a8850c95129`, Git blob `aa228fb95204853a1894e303fb2126566ce5d9d2`. The allowlist admits only ten exact mesh roles, not every model in the pack. Existing bounded lazy loading, three-pack cache, detailed/medium/far levels and placement-only rendering remain unchanged. The Android staging manifest now contains 186 checked runtime art packs (one more); no physical Android frame-rate claim is made.

Other audited unbound buildings remain appropriately unimplemented: rock-overhang/pit/earth-sheltered/snow buildings require rockfall, groundwater, suitable snow or occupancy capabilities; hand-dug wells require actual aquifer/water extraction; independent local storage/housing does not yet simulate their capacities; coastal cobble and alpine scree shelters require authoritative geological site and hazard surveys absent from current terrain. No fake services or arbitrary technology unlocks were used to inflate the placeable count.
