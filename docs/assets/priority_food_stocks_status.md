# Prioritized edible resource stocks — legacy catalog reconciliation

**103 new original detached edible-stock primary visual models**, sourced from exact approved pending rows in `New OriginFall assets.md` on main commit `a802f379b3818b6bdc517e4f842d06aa0a711fbb` and mapped to the original resource numbers in `docs/originfall_resources.csv`, `docs/resource_catalog.md` and `docs/resource.md`.

These are harvested produce, grains/ingredients, preserved edible products and non-graphic commercial seafood/meat stocks. Not duplicate living plants/wildlife, seeds, preparation equipment or finished dish servings. They are representative inventory and closeup visual art, not photo scans, cooking procedures, nutritional claims, simulation, health/food safety or gameplay integration. Use one selected LOD per primary; ordinary economy should use index quantities or icon atlases instead of one mesh per stock item.

- Actual Blender 4.3.2 reopening and mesh validation: 412 editable source/master/runtime meshes; all exported mesh validity warnings cleared by cleaning invalid intermediate decimation records before final re-export.
- Actual Godot 4.8 Compatibility headless import: 309 independently named runtime meshes with exact triangle counts and nonempty baked vertex-color arrays.
- All 309 geometry fingerprints distinct; zero degenerate triangles. Max R0 1,192, R1 492, R2 214 triangles; one shared opaque natural color palette material per pack, no scene texture allocations (icon atlases separate).
- All five actual R0 contact sheets visually checked, with fixes to root/leaf shapes, cut fillets, mushroom caps, shellfish profiles and meaningful geometry LOD separation; no physical Android FPS claim.

## Packs

| Pack | Primary count | Source | Runtime | Visual QA | Per-ID atlas/LOD rows | Geometry QA | Icon atlas |
|---|---:|---|---|---|---|---|---|
| 001_020 | 20 | [Blender](../../assets/blender/food_stocks/Priority_Ingredient_Stocks_001_020.blend) | [GLB](../../assets/runtime/food_stocks/Priority_Ingredient_Stocks_001_020.glb) | [Contact](../../assets/qa/priority_food_stocks_001_020_contact.jpg) | [Rows](../../assets/qa/priority_food_stocks_001_020_rows.json) | [Geometry](../../assets/qa/priority_food_stocks_001_020_geometry.json) | [Icons](../../assets/icons/food/priority_food_stocks_001_020.png) |
| 021_040 | 20 | [Blender](../../assets/blender/food_stocks/Priority_Ingredient_Stocks_021_040.blend) | [GLB](../../assets/runtime/food_stocks/Priority_Ingredient_Stocks_021_040.glb) | [Contact](../../assets/qa/priority_food_stocks_021_040_contact.jpg) | [Rows](../../assets/qa/priority_food_stocks_021_040_rows.json) | [Geometry](../../assets/qa/priority_food_stocks_021_040_geometry.json) | [Icons](../../assets/icons/food/priority_food_stocks_021_040.png) |
| 041_060 | 20 | [Blender](../../assets/blender/food_stocks/Priority_Ingredient_Stocks_041_060.blend) | [GLB](../../assets/runtime/food_stocks/Priority_Ingredient_Stocks_041_060.glb) | [Contact](../../assets/qa/priority_food_stocks_041_060_contact.jpg) | [Rows](../../assets/qa/priority_food_stocks_041_060_rows.json) | [Geometry](../../assets/qa/priority_food_stocks_041_060_geometry.json) | [Icons](../../assets/icons/food/priority_food_stocks_041_060.png) |
| 061_080 | 20 | [Blender](../../assets/blender/food_stocks/Priority_Ingredient_Stocks_061_080.blend) | [GLB](../../assets/runtime/food_stocks/Priority_Ingredient_Stocks_061_080.glb) | [Contact](../../assets/qa/priority_food_stocks_061_080_contact.jpg) | [Rows](../../assets/qa/priority_food_stocks_061_080_rows.json) | [Geometry](../../assets/qa/priority_food_stocks_061_080_geometry.json) | [Icons](../../assets/icons/food/priority_food_stocks_061_080.png) |
| 081_103 | 23 | [Blender](../../assets/blender/food_stocks/Priority_Ingredient_Stocks_081_103.blend) | [GLB](../../assets/runtime/food_stocks/Priority_Ingredient_Stocks_081_103.glb) | [Contact](../../assets/qa/priority_food_stocks_081_103_contact.jpg) | [Rows](../../assets/qa/priority_food_stocks_081_103_rows.json) | [Geometry](../../assets/qa/priority_food_stocks_081_103_geometry.json) | [Icons](../../assets/icons/food/priority_food_stocks_081_103.png) |

[Godot exact tri report](../../assets/qa/priority_food_stocks_godot_verified.json) · [Blender reopen report](../../assets/qa/priority_food_stocks_blender_reopen.json) · [Authoring](../../assets/authoring/priority_food_stocks)

## Created primary registry

| Status | Primary ID | Asset | Resource catalog ID | Exact old source name | R0 | R1 | R2 |
|---|---|---|---:|---|---:|---:|---:|
| ✅ | PFS-000001 | Apple harvest stock | 1 | Wild apple | 882 | 492 | 206 |
| ✅ | PFS-000002 | Pear harvest stock | 2 | Wild pear | 758 | 486 | 210 |
| ✅ | PFS-000003 | Blackberry harvest stock | 4 | Blackberry | 1192 | 180 | 144 |
| ✅ | PFS-000004 | Blueberry harvest stock | 6 | Blueberry | 1192 | 120 | 112 |
| ✅ | PFS-000005 | Strawberry harvest stock | 8 | Wild strawberry | 1074 | 492 | 197 |
| ✅ | PFS-000006 | Fig harvest stock | 16 | Wild fig | 1014 | 442 | 210 |
| ✅ | PFS-000007 | Baobab pod harvest | 17 | Baobab fruit | 656 | 156 | 122 |
| ✅ | PFS-000008 | Tamarind pod harvest | 19 | Tamarind pod | 1044 | 348 | 212 |
| ✅ | PFS-000009 | Mango harvest stock | 20 | Wild mango | 664 | 176 | 142 |
| ✅ | PFS-000010 | Breadfruit harvest stock | 21 | Breadfruit | 834 | 286 | 194 |
| ✅ | PFS-000011 | Jackfruit harvest stock | 22 | Jackfruit | 740 | 180 | 112 |
| ✅ | PFS-000012 | Guava harvest stock | 23 | Guava | 1002 | 442 | 207 |
| ✅ | PFS-000013 | Passion fruit harvest stock | 24 | Passion fruit | 1038 | 452 | 207 |
| ✅ | PFS-000014 | Prickly pear harvest stock | 25 | Prickly pear fruit | 888 | 60 | 32 |
| ✅ | PFS-000015 | Peach harvest stock | 128 | Peach | 938 | 488 | 209 |
| ✅ | PFS-000016 | Cherry harvest stock | 131 | Cherry | 976 | 120 | 112 |
| ✅ | PFS-000017 | Olive harvest stock | 132 | Olive | 336 | 20 | 16 |
| ✅ | PFS-000018 | Date fruit harvest stock | 133 | Date | 300 | 20 | 16 |
| ✅ | PFS-000019 | Banana fruit bunch | 134 | Banana | 884 | 280 | 212 |
| ✅ | PFS-000020 | Orange harvest stock | 135 | Orange | 654 | 394 | 208 |
| ✅ | PFS-000021 | Lemon harvest stock | 136 | Lemon | 706 | 434 | 212 |
| ✅ | PFS-000022 | Grape bunch harvest | 138 | Grape | 766 | 106 | 86 |
| ✅ | PFS-000023 | Pomegranate harvest stock | 139 | Pomegranate | 1192 | 466 | 208 |
| ✅ | PFS-000024 | Pineapple harvest stock | 141 | Pineapple | 1192 | 370 | 212 |
| ✅ | PFS-000025 | Cocoa bean stock | 142 | Cocoa bean | 480 | 30 | 16 |
| ✅ | PFS-000026 | Coffee cherry harvest stock | 143 | Coffee cherry | 410 | 36 | 18 |
| ✅ | PFS-000027 | Tea leaf harvested stock | 144 | Tea leaf | 312 | 36 | 12 |
| ✅ | PFS-000028 | Coconut harvest stock | 35 | Coconut | 544 | 210 | 148 |
| ✅ | PFS-000029 | Hazelnut stock | 27 | Hazelnut | 240 | 20 | 16 |
| ✅ | PFS-000030 | Chestnut stock | 29 | Chestnut | 960 | 240 | 168 |
| ✅ | PFS-000031 | Walnut stock | 30 | Walnut | 340 | 20 | 16 |
| ✅ | PFS-000032 | Pine nut stock | 31 | Pine nut | 480 | 30 | 16 |
| ✅ | PFS-000033 | Pecan stock | 33 | Pecan | 340 | 20 | 16 |
| ✅ | PFS-000034 | Cashew nut stock | 37 | Cashew nut | 460 | 112 | 112 |
| ✅ | PFS-000035 | Brazil nut stock | 36 | Brazil nut | 140 | 40 | 24 |
| ✅ | PFS-000036 | Harvested chanterelle mushrooms | 68 | Chanterelle | 924 | 420 | 212 |
| ✅ | PFS-000037 | Harvested porcini mushrooms | 69 | Porcini | 672 | 420 | 212 |
| ✅ | PFS-000038 | Harvested morel mushrooms | 70 | Morel | 1092 | 492 | 196 |
| ✅ | PFS-000039 | Harvested oyster mushrooms | 71 | Oyster mushroom | 828 | 360 | 212 |
| ✅ | PFS-000040 | Harvested shiitake mushrooms | 72 | Shiitake | 924 | 420 | 212 |
| ✅ | PFS-000041 | Harvested lion’s mane mushrooms | 74 | Lion’s mane mushroom | 1192 | 318 | 212 |
| ✅ | PFS-000042 | Sweet potato root harvest | 105 | Sweet potato | 880 | 166 | 130 |
| ✅ | PFS-000043 | Cassava root harvest | 106 | Cassava | 880 | 166 | 130 |
| ✅ | PFS-000044 | Yam tuber harvest | 107 | Yam | 672 | 30 | 24 |
| ✅ | PFS-000045 | Carrot root harvest | 108 | Carrot | 558 | 294 | 212 |
| ✅ | PFS-000046 | Turnip root harvest | 109 | Turnip | 810 | 414 | 212 |
| ✅ | PFS-000047 | Beetroot harvest | 110 | Beetroot | 1018 | 492 | 209 |
| ✅ | PFS-000048 | Parsnip root harvest | 111 | Parsnip | 558 | 294 | 212 |
| ✅ | PFS-000049 | Radish harvest stock | 112 | Radish | 810 | 414 | 212 |
| ✅ | PFS-000050 | Onion bulb harvest | 113 | Onion | 1098 | 489 | 206 |
| ✅ | PFS-000051 | Leek harvest stock | 115 | Leek | 462 | 192 | 156 |
| ✅ | PFS-000052 | Cabbage head harvest | 116 | Cabbage | 1080 | 206 | 162 |
| ✅ | PFS-000053 | Lettuce head harvest | 118 | Lettuce | 432 | 60 | 48 |
| ✅ | PFS-000054 | Cucumber fruit harvest | 119 | Cucumber | 692 | 156 | 122 |
| ✅ | PFS-000055 | Pumpkin harvest stock | 120 | Pumpkin | 1187 | 216 | 174 |
| ✅ | PFS-000056 | Squash harvest stock | 121 | Squash | 592 | 246 | 190 |
| ✅ | PFS-000057 | Tomato fruit harvest | 122 | Tomato | 966 | 450 | 212 |
| ✅ | PFS-000058 | Eggplant harvest stock | 123 | Eggplant | 658 | 334 | 212 |
| ✅ | PFS-000059 | Okra pod harvest | 124 | Okra | 364 | 244 | 214 |
| ✅ | PFS-000060 | Spinach leaf harvest | 125 | Spinach | 432 | 60 | 48 |
| ✅ | PFS-000061 | Sugarcane harvested cane bundle | 145 | Sugarcane | 1188 | 489 | 209 |
| ✅ | PFS-000062 | Sugar beet root harvest | 146 | Sugar beet | 922 | 490 | 209 |
| ✅ | PFS-000063 | Wheat flour stock | 480 | Wheat flour | 384 | 240 | 168 |
| ✅ | PFS-000064 | Wheat bran stock | 3059 | Wheat bran | 924 | 320 | 194 |
| ✅ | PFS-000065 | Grain flake stock | 3070 | Wheat grain flakes | 824 | 230 | 162 |
| ✅ | PFS-000066 | Puffed grain stock | 3071 | Wheat puffed grain | 824 | 230 | 162 |
| ✅ | PFS-000067 | Sprouted grain food stock | 3069 | Wheat sprouted grain | 980 | 230 | 162 |
| ✅ | PFS-000068 | Dry noodle bundle | 3075 | Wheat dry noodles | 304 | 128 | 120 |
| ✅ | PFS-000069 | Fresh noodle nests | 3076 | Wheat fresh noodles | 1120 | 492 | 212 |
| ✅ | PFS-000070 | Refined sugar crystals | 494 | Refined sugar | 792 | 300 | 198 |
| ✅ | PFS-000071 | Molasses stock | 495 | Molasses | 384 | 240 | 168 |
| ✅ | PFS-000072 | Dried fruit stock | 490 | Dried fruit | 1056 | 360 | 212 |
| ✅ | PFS-000073 | Fruit jam stock | 491 | Fruit jam | 592 | 260 | 162 |
| ✅ | PFS-000074 | Pickled vegetable stock | 492 | Pickled vegetables | 656 | 404 | 212 |
| ✅ | PFS-000075 | Canned bean stock | 496 | Canned beans | 768 | 250 | 142 |
| ✅ | PFS-000076 | Canned fish stock | 497 | Canned fish | 756 | 90 | 60 |
| ✅ | PFS-000077 | Edible oil bottle | 498 | Vegetable oil | 316 | 200 | 138 |
| ✅ | PFS-000078 | Milk powder stock | 500 | Milk powder | 288 | 180 | 126 |
| ✅ | PFS-000079 | Chocolate bar stock | 502 | Chocolate | 392 | 280 | 168 |
| ✅ | PFS-000080 | Roasted coffee bean stock | 503 | Roasted coffee | 480 | 30 | 16 |
| ✅ | PFS-000081 | Cheese wheel and wedge | 486 | Cheese | 224 | 78 | 58 |
| ✅ | PFS-000082 | Butter block stock | 488 | Butter | 112 | 80 | 48 |
| ✅ | PFS-000083 | Honeycomb honey stock | 253 | Honey | 784 | 412 | 210 |
| ✅ | PFS-000084 | Cow milk stock | 229 | Cow milk | 480 | 328 | 212 |
| ✅ | PFS-000085 | Beef raw cut stock | 5086 | Cattle raw meat | 1192 | 308 | 212 |
| ✅ | PFS-000086 | Smoked beef stock | 5087 | Cattle smoked meat | 112 | 80 | 48 |
| ✅ | PFS-000087 | Meat jerky stock | 5092 | Cattle meat jerky | 168 | 60 | 36 |
| ✅ | PFS-000088 | Gelatin stock | 5082 | Cattle gelatin | 168 | 60 | 36 |
| ✅ | PFS-000089 | Meat broth stock | 5091 | Cattle meat stock | 436 | 280 | 202 |
| ✅ | PFS-000090 | Cod fillet stock | 5737 | Atlantic cod fillet | 208 | 128 | 48 |
| ✅ | PFS-000091 | Salmon fillet stock | 6127 | Atlantic salmon fillet | 208 | 128 | 48 |
| ✅ | PFS-000092 | Dried split cod stock | 5738 | Atlantic cod dried flesh | 208 | 128 | 48 |
| ✅ | PFS-000093 | Fish roe stock | 5755 | Atlantic cod fish roe | 1040 | 260 | 130 |
| ✅ | PFS-000094 | Dried nori sheet stock | 290 | Nori seaweed | 140 | 60 | 36 |
| ✅ | PFS-000095 | Harvested kelp bundle | 289 | Kelp | 144 | 40 | 24 |
| ✅ | PFS-000096 | Scallop food stock | 287 | Scallop | 1192 | 462 | 206 |
| ✅ | PFS-000097 | Oyster food stock | 284 | Oyster | 1192 | 402 | 207 |
| ✅ | PFS-000098 | Mussel food stock | 286 | Mussel | 1192 | 402 | 212 |
| ✅ | PFS-000099 | Shrimp food stock | 283 | Shrimp | 660 | 396 | 212 |
| ✅ | PFS-000100 | Lobster tail stock | 282 | Lobster | 494 | 68 | 46 |
| ✅ | PFS-000101 | Squid ring food stock | 280 | Squid | 480 | 240 | 168 |
| ✅ | PFS-000102 | Crab meat food stock | 281 | Crab | 370 | 48 | 30 |
| ✅ | PFS-000103 | Clam food stock | 285 | Clam | 1192 | 492 | 206 |
