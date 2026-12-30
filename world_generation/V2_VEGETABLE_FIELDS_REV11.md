# V2 revision 11 — edible vegetable fields and finite propagation

New V2 geography revision 11 keeps revision 10's already published plant,
water, and existing seed mappings byte-for-byte in the sampled test. The
additional seed-cache pass uses a distinct SHA-256 namespace on eligible
32 m cells that are empty under both prior seed rules. It has an 8.5%
candidate probability, then a conservative biome, temperature, and moisture
check. Existing positive sources are never replaced. These finite stocks
can be found by the existing player wilderness search; a search may still
fail, and no source grants inventory before successful normal collection.
Revision 0–10 saves retain prior sources and cannot use the new field crop
options. There is no eager world allocation.

## Exact crop resources and existing botanical models

| Existing visual ID | Owned field input | Harvest output | Suitable growth days | Units per planted tile |
|---|---|---|---:|---:|
| PLT-000094 | potato (whole seed tuber) | potato | 110 | 4 |
| PLT-000104 | garlic (cloves) | garlic | 180 | 3 |
| PLT-000227 | ginger_rhizome | ginger_rhizome | 210 | 3 |
| PLT-000098 | carrot_seed | carrot | 70 | 3 |
| PLT-000099 | turnip_seed | turnip | 120 | 3 |
| PLT-000100 | beetroot_seed | beetroot | 120 | 3 |
| PLT-000102 | radish_seed | radish | 45 | 3 |
| PLT-000103 | onion_seed | onion | 150 | 3 |
| PLT-000106 | cabbage_seed | cabbage | 85 | 3 |
| PLT-000108 | lettuce_seed | lettuce | 55 | 3 |
| PLT-000109 | cucumber_seed | cucumber | 65 | 4 |
| PLT-000110 | pumpkin_seed | pumpkin | 120 | 4 |
| PLT-000112 | tomato_seed | tomato | 125 | 4 |
| PLT-000113 | eggplant_seed | eggplant | 140 | 3 |
| PLT-000115 | spinach_seed | spinach | 50 | 3 |

All fifteen use an actual researched, completed dryland general farm
(PBL-000115); irrigated and specialty fields retain their validated separate
crop rules. Fields still require one exact stock unit per planted tile,
50 sowing tiles and 100 harvesting tiles per worker-day, climate/season
eligibility and real available crew. Growth days and yields are abstract
game balancing values rather than agricultural guarantees. Ginger's
longer rhizome harvest is separate from its source profile's vegetative
maturity timing. Harvest stock enters the authoritative production ledger
after the completed harvest work, once only; no automatic stock or seeds
are generated. Potato, garlic, and ginger can use retained harvest material
as next-cycle propagules. The twelve seed-grown food crops require fresh
finite discovered planting stock until an actual mature seed-saving mechanic
exists (a root harvest, for instance, is not a seed harvest).

The crop renderer displays distinct low green crown and vining/fruit
silhouettes from actual field stages, not archived GLBs on every tile.
Root and tuber stocks remain visually underground; colored fruit proxies
appear at represented ripeness. Maximum 100 clusters and 1,000 triangles.

The citizen food owner accepts nine exact ready raw vegetable game stocks
only in revision 11: carrot, turnip, beetroot, radish, cabbage, lettuce,
cucumber, tomato and spinach. Potato, eggplant, garlic, pumpkin and ginger
are not silently converted to ready meals; none of the twelve seeds is
accepted for rations. These are abstract game stocks, not a food-safety
or nutrition model.

## Verification

The actual procedural test sampled 12,100 cells at seed 20261230:
1,613 prior positive seed sites preserved exactly, 276 new finite caches,
10,211 misses, and all fifteen types discovered. It collected each actual
source through the normal session and validated the full revision11
save/restore, exhaustion, duplicate rejection and exact inventory.

The separate controlled-weather fixture connected actual production,
construction/field and survival owners. It used the measured cache
quantities, completed fifteen farms, consumed all committed propagation
units, grew and harvested with daily work, and credited 95 product units
by simulated day 469. It verified mid-growth and completed history reload,
missing receipt rejection, season and era gates, and subsequent actual
citizen ration consumption. This is not a physical Android benchmark.

Focused Godot checks: `verify_vegetable_fields_rev11.gd` 310/310;
`verify_crop_visuals.gd` 1197/1197, geometry max 1000 triangles;
`verify_flora_profile_truth.gd` 2520/2520;
`verify_city_resource_supply_coverage.gd` 190/190;
`verify_city_citizen_survival.gd` 206/206; revision10 ecosystem
regression 5675/5675, previous farms 63/63, expanded grain fields 114/114,
wild seed search 2876/2876. The natural reference audit now
reports 54 field-growth proxy crop identities and 112 wild-growth identities,
with 79 exact current finite wild gather species. Twelve new seed stock
identities are additive production-catalog resources, not additional
archived plant models or fake recipes.
