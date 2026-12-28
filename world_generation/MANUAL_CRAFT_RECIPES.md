# Additive early manual craft and volcanic surface economy

This changes 464 to **476** exact catalog recipes, 332 to **339** distinct
products, 84 to **96** Stone Age recipe rows; no change to the 2,368
canonical resource IDs, existing recipe definitions, technology tags,
building definitions or old resource records. Of these, 472 recipes reference
existing terrestrial building station definitions (prior 460); that is not
a claim of current availability for every station/era. No OriginAI access,
modification or integration.

The new recipes use the already authored BLD-000031 Communal Fire Hearth
as a general manual work area (hand sorting, early fiber work, or drying),
or BLD-000133 Primitive Wood Splitting Yard for manual timber work. These
are alternative routes; specialist stations and their more efficient
historical recipes are unchanged. All quantities and durations are
**abstract balancing units and in-game time**, not physical yields, real
manufacturing directions or culinary instructions.

| New route | Abstract input → output | Loss | Hours / person-hours |
|---|---|---:|---:|
| sort_whole_reed_culms | 10 common_reed → 7 common_reed_culm + 2 common_reed_leaves | 1 | 4 / 5 |
| trim_willow_branch_bark | 10 willow_branch → 6 willow_twig + 2 willow_bark_strips | 2 | 4 / 4 |
| split_oak_log_recover_bark | 10 oak_log → 6 green_firewood + 2 oak_bark | 2 | 4 / 6 |
| split_birch_log_recover_bark | 10 birch_log → 6 green_firewood + 2 birch_bark | 2 | 4 / 6 |
| dry_firewood_hearth_small | 10 green_firewood → 5 dry_firewood | 5 | 36 / 4 |
| hand_sort_andesite_rough_block | 10 andesite → 6 andesite_rough_block | 4 | 6 / 10 |
| hand_sort_rhyolite_rough_block | 10 rhyolite → 6 rhyolite_rough_block | 4 | 6 / 10 |
| hand_sort_pumice_rough_block | 10 pumice → 6 pumice_rough_block | 4 | 6 / 10 |
| hand_sort_scoria_rough_block | 10 scoria → 6 scoria_rough_block | 4 | 6 / 10 |
| hand_sort_tuff_rough_block | 10 tuff → 6 tuff_rough_block | 4 | 6 / 10 |
| hand_sort_pumice_gravel | 10 pumice → 7 pumice_gravel | 3 | 5 / 8 |
| hand_sort_scoria_gravel | 10 scoria → 7 scoria_gravel | 3 | 5 / 8 |

All require matching actual physical constructed station, synchronized
calendar, existing Stone Age entitlement and relevant technology. Raw
reed sources remain one shared finite biological pool; the whole-reed
sorting route consumes gathered stock, not the wild plant a second time.
The new culms become genuinely usable thatch through the existing
reed_thatch_handbundle recipe. The slow manual drying route produces less
fuel and uses the hearth longer than the established Timber Drying Shelter.
Wood byproducts deliberately trade away some primary fuel yield; bark is
canonical stock, not a new freely granted building input. Volcanic rough
block and gravel stock use actual caldera materials through the new
deposit-free finite collection lane; existing more efficient specialty workshops
retain their recipes. Current construction does not silently substitute
these gravel/block IDs for other building materials. The guide shows
requirements, exact quantities and accounted loss. An encyclopedia entry
does not authorize crafting or create stock.

The canonical food products dried_fruit, flatbread, grain_porridge are
Neolithic, and the current coconut gathering lane is edible. No era was
relabeled or edible coconut silently transformed into presumed retained
husk stock. Future cultivation, food processing and more specific
harvest/byproduct definitions need their exact canonical resource and
authority support.

## Compatibility and verification

The exact previous 464 catalog fixture SHA256
75566e7d4061767d5a18ff68d987c4046d02088a81980f208b32ece54c9f8007 is
pinned as the fourth verified additive ancestor; the three earlier
364/457/461 fixtures remain accepted. The compatibility manifest was
independently regenerated using the existing Godot semantic fingerprint
tool. Old recipe fields and resource metadata are unchanged; unknown or
forged new recipe records behind a historical digest reject. No save schema
or mutable authority change for recipes.

Actual Godot 4.8 Linux host results, not physical Android performance:
- 476 finite-transaction recipe fixtures across 11 eras; 339 products,
  zero dependency cycles; pause/cancel, blocked output and partial
  deterministic persistence tests.
- Exact progressed 364, 457, 461, and 464 ancestor verification. 464 includes
  real elapsed split_fir_log completion and two pending 464-only jobs;
  cross-budget continuation matches every field except promoted digest.
  Forged 464 digest carrying a 476-only job is rejected.
- `game/tests/verify_manual_craft_routes.gd`: actual reference-world
  20261227 178/178 checks. Starts empty, gathers exact real oak, birch,
  willow, reed and geological inputs; builds real hearth and yard; guide
  selection and quantities for all 12 routes; 10 thatch, 5 dry fuel, exact
  bark/leaf byproducts; 20 abstract loss in the new/existing chained jobs.
  Wrong station, double-start, finite cancel/retry, partial slow drying and
  combined snapshot restoration verified. Exact production state hash
  224a77170a2dbc0c2fe48e1aad3512cf58ca145f7607275293b36dc201475e20.
- `game/tests/verify_caldera_craft_routes.gd`: integrated actual seed
  20261228 192/192 checks with the finite caldera owner, all five canonical
  raw sources from eligible terrain and 3-unit-per-site daily caps; actual
  hearth construction, all seven new volcanic craft jobs, 70 inputs →
  44 outputs + 26 loss, pending and completed combined save restore, all
  external stock from actual finite loose source receipts. Exact
  production state hash
  0911f542023db1afaad6ad2657e963e26753430820637c3c11cd7ce15b3c9756.

Catalog SHA256:
18787437020468c473e401786cdf098a10b834d6a7206fcf18cc7b0e1c1342e4.
Compatibility manifest SHA256:
e6c1619926bab557bbba75132ec2946e7461f500a8dfa26b25404967d523ce4b.

The full regression, scene/art verification and Android export/runtime
remain separately gated; these focused Linux results do not certify
physical Android 7 hardware or 35–60 FPS performance.

Additional focused existing-suite results: station expansion 209/209,
early recipe routes 57/57, regional fuel routes 60/60. The independent
session scene test's exterior check cannot pass in the source-only
reconstruction (no actual building GLB imported); its 31 other checks
passed. A genuine art-inclusive scene regression is required, not a
weakened assertion or substitute mesh.
