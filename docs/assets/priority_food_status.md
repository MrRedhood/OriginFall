# Prioritized food serving visual catalog — 27 December 2026

**296 original Blender serving visual primaries; 4 existing-in-batch reuse aliases; all 300 approved named food concepts have a mapped serving visual.** Distinct visual objects, not functional recipes, nutrition values, cooking systems, commercial operations, food safety simulation or integrated gameplay. Recipe identities remain separate even where they share an art model.

Created from `New OriginFall assets.md` only; existing food preparation equipment was checked and does not stand in for individual prepared food. Shared visual reuse is recorded without another primary checkmark. Variation is composed from distinct ingredient forms, plate/bowl arrangement and visible cuts, layers, toppings or fillings; it is not a separate physics object per ingredient.

## Technical acceptance

- 12 editable compressed Blender source packs, 1,184 source/LOD meshes actually reopened in Blender 4.3.2.
- 12 GLB runtime packs; exact Godot 4.8 Compatibility-mode headless import of 888 individually named R0/R1/R2 nodes, nonempty vertex-color arrays and exact triangle counts; all 888 geometry fingerprints distinct, zero degenerate triangles.
- One shared opaque baked per-vertex color material per pack, no runtime texture residency for 3D meshes. R0 max 2,520 triangles (selected serving closeup only); R1 max 494; R2 max 216. Distant stock and ordinary economy should use icon/quantity data, not instantiate one mesh per food unit.
- Alpha icon atlases 128 × 128 cells, 5 columns, exact pixel rectangles in the per-pack row manifests; contact sheets from actual R0 Blender renders were visually reviewed.
- No physical Android FPS, full simulation, feature or gameplay verification. Serving models are stylized realistic-proportioned low-end art with color and ingredient forms, not photo-scanned food. Runtime placement: individually addressable `PFD-xxxxxx_R0/R1/R2` nodes; use one tier at a time, center-bottom origin. Food scale approximately 0.25–0.35 m plate setting.
- Actual [Godot import triangle report](../../assets/qa/priority_food_godot_verified.json), [Blender reopen report](../../assets/qa/priority_food_blender_reopen.json), [authoring scripts](../../assets/authoring/priority_food/), [import test](../../assets/qa/priority_food_import.gd).

## Runtime packs

| Pack | Primaries | Blender | Runtime GLB | Visual QA | Per-ID rows | Geometry QA | Icons |
|---|---:|---|---|---|---|---|---|
| 001_025 | 25 | [source](../../assets/blender/food/Priority_Foods_001_025.blend) | [GLB](../../assets/runtime/food/Priority_Foods_001_025.glb) | [sheet](../../assets/qa/priority_food_001_025_contact.jpg) | [rows](../../assets/qa/priority_food_001_025_rows.json) | [geometry](../../assets/qa/priority_food_001_025_geometry.json) | [atlas](../../assets/icons/food/priority_food_001_025.png) |
| 026_050 | 25 | [source](../../assets/blender/food/Priority_Foods_026_050.blend) | [GLB](../../assets/runtime/food/Priority_Foods_026_050.glb) | [sheet](../../assets/qa/priority_food_026_050_contact.jpg) | [rows](../../assets/qa/priority_food_026_050_rows.json) | [geometry](../../assets/qa/priority_food_026_050_geometry.json) | [atlas](../../assets/icons/food/priority_food_026_050.png) |
| 051_075 | 24 | [source](../../assets/blender/food/Priority_Foods_051_075.blend) | [GLB](../../assets/runtime/food/Priority_Foods_051_075.glb) | [sheet](../../assets/qa/priority_food_051_075_contact.jpg) | [rows](../../assets/qa/priority_food_051_075_rows.json) | [geometry](../../assets/qa/priority_food_051_075_geometry.json) | [atlas](../../assets/icons/food/priority_food_051_075.png) |
| 076_100 | 25 | [source](../../assets/blender/food/Priority_Foods_076_100.blend) | [GLB](../../assets/runtime/food/Priority_Foods_076_100.glb) | [sheet](../../assets/qa/priority_food_076_100_contact.jpg) | [rows](../../assets/qa/priority_food_076_100_rows.json) | [geometry](../../assets/qa/priority_food_076_100_geometry.json) | [atlas](../../assets/icons/food/priority_food_076_100.png) |
| 101_125 | 25 | [source](../../assets/blender/food/Priority_Foods_101_125.blend) | [GLB](../../assets/runtime/food/Priority_Foods_101_125.glb) | [sheet](../../assets/qa/priority_food_101_125_contact.jpg) | [rows](../../assets/qa/priority_food_101_125_rows.json) | [geometry](../../assets/qa/priority_food_101_125_geometry.json) | [atlas](../../assets/icons/food/priority_food_101_125.png) |
| 126_150 | 25 | [source](../../assets/blender/food/Priority_Foods_126_150.blend) | [GLB](../../assets/runtime/food/Priority_Foods_126_150.glb) | [sheet](../../assets/qa/priority_food_126_150_contact.jpg) | [rows](../../assets/qa/priority_food_126_150_rows.json) | [geometry](../../assets/qa/priority_food_126_150_geometry.json) | [atlas](../../assets/icons/food/priority_food_126_150.png) |
| 151_175 | 25 | [source](../../assets/blender/food/Priority_Foods_151_175.blend) | [GLB](../../assets/runtime/food/Priority_Foods_151_175.glb) | [sheet](../../assets/qa/priority_food_151_175_contact.jpg) | [rows](../../assets/qa/priority_food_151_175_rows.json) | [geometry](../../assets/qa/priority_food_151_175_geometry.json) | [atlas](../../assets/icons/food/priority_food_151_175.png) |
| 176_200 | 25 | [source](../../assets/blender/food/Priority_Foods_176_200.blend) | [GLB](../../assets/runtime/food/Priority_Foods_176_200.glb) | [sheet](../../assets/qa/priority_food_176_200_contact.jpg) | [rows](../../assets/qa/priority_food_176_200_rows.json) | [geometry](../../assets/qa/priority_food_176_200_geometry.json) | [atlas](../../assets/icons/food/priority_food_176_200.png) |
| 201_225 | 23 | [source](../../assets/blender/food/Priority_Foods_201_225.blend) | [GLB](../../assets/runtime/food/Priority_Foods_201_225.glb) | [sheet](../../assets/qa/priority_food_201_225_contact.jpg) | [rows](../../assets/qa/priority_food_201_225_rows.json) | [geometry](../../assets/qa/priority_food_201_225_geometry.json) | [atlas](../../assets/icons/food/priority_food_201_225.png) |
| 226_250 | 25 | [source](../../assets/blender/food/Priority_Foods_226_250.blend) | [GLB](../../assets/runtime/food/Priority_Foods_226_250.glb) | [sheet](../../assets/qa/priority_food_226_250_contact.jpg) | [rows](../../assets/qa/priority_food_226_250_rows.json) | [geometry](../../assets/qa/priority_food_226_250_geometry.json) | [atlas](../../assets/icons/food/priority_food_226_250.png) |
| 251_275 | 24 | [source](../../assets/blender/food/Priority_Foods_251_275.blend) | [GLB](../../assets/runtime/food/Priority_Foods_251_275.glb) | [sheet](../../assets/qa/priority_food_251_275_contact.jpg) | [rows](../../assets/qa/priority_food_251_275_rows.json) | [geometry](../../assets/qa/priority_food_251_275_geometry.json) | [atlas](../../assets/icons/food/priority_food_251_275.png) |
| 276_300 | 25 | [source](../../assets/blender/food/Priority_Foods_276_300.blend) | [GLB](../../assets/runtime/food/Priority_Foods_276_300.glb) | [sheet](../../assets/qa/priority_food_276_300_contact.jpg) | [rows](../../assets/qa/priority_food_276_300_rows.json) | [geometry](../../assets/qa/priority_food_276_300_geometry.json) | [atlas](../../assets/icons/food/priority_food_276_300.png) |

## Checked primary visual registry

| Status | Primary ID | Dish | Region | R0 | R1 | R2 | Queue row |
|---|---|---|---|---:|---:|---:|---:|
| ✅ | PFD-000001 | Chole bhature | North India | 1788 | 491 | 208 | 1 |
| ✅ | PFD-000002 | Rajma chawal | North India | 2004 | 492 | 211 | 2 |
| ✅ | PFD-000003 | Dal makhani | North India | 1388 | 432 | 211 | 3 |
| ✅ | PFD-000004 | Butter chicken | North India | 908 | 362 | 212 | 4 |
| ✅ | PFD-000005 | Paneer butter masala | North India | 956 | 408 | 212 | 5 |
| ✅ | PFD-000006 | Palak paneer | North India | 744 | 268 | 148 | 6 |
| ✅ | PFD-000007 | Shahi paneer | North India | 1048 | 400 | 212 | 7 |
| ✅ | PFD-000008 | Kadai paneer | North India | 1052 | 352 | 172 | 8 |
| ✅ | PFD-000009 | Aloo paratha | North India | 1480 | 492 | 210 | 9 |
| ✅ | PFD-000010 | Gobi paratha | North India | 1560 | 492 | 209 | 10 |
| ✅ | PFD-000011 | Mooli paratha | North India | 1704 | 491 | 209 | 11 |
| ✅ | PFD-000012 | Amritsari kulcha | North India | 1536 | 492 | 209 | 12 |
| ✅ | PFD-000013 | Sarson ka saag | North India | 1196 | 412 | 212 | 13 |
| ✅ | PFD-000014 | Makki di roti | North India | 828 | 304 | 192 | 14 |
| ✅ | PFD-000015 | Kadhi pakora | North India | 696 | 232 | 144 | 15 |
| ✅ | PFD-000016 | Jeera rice | North India | 1452 | 390 | 148 | 16 |
| ✅ | PFD-000017 | Tandoori roti | North India | 828 | 304 | 192 | 17 |
| ✅ | PFD-000018 | Naan | North India | 1020 | 334 | 200 | 18 |
| ✅ | PFD-000019 | Lachha paratha | North India | 1320 | 488 | 209 | 19 |
| ✅ | PFD-000020 | Tandoori chicken | North India | 1344 | 182 | 96 | 20 |
| ✅ | PFD-000021 | Chicken tikka | North India | 768 | 464 | 211 | 21 |
| ✅ | PFD-000022 | Seekh kebab | North India | 1188 | 158 | 116 | 22 |
| ✅ | PFD-000023 | Baingan bharta | North India | 1192 | 408 | 172 | 23 |
| ✅ | PFD-000024 | Aloo gobi | North India | 936 | 298 | 156 | 24 |
| ✅ | PFD-000025 | Gajar ka halwa | North India | 1232 | 422 | 144 | 25 |
| ✅ | PFD-000026 | Masala dosa | South India | 1506 | 492 | 211 | 26 |
| ✅ | PFD-000027 | Plain dosa | South India | 1218 | 492 | 210 | 27 |
| ✅ | PFD-000028 | Rava dosa | South India | 1412 | 492 | 211 | 28 |
| ✅ | PFD-000029 | Set dosa | South India | 1548 | 492 | 209 | 29 |
| ✅ | PFD-000030 | Idli | South India | 1116 | 492 | 212 | 30 |
| ✅ | PFD-000031 | Medu vada | South India | 1224 | 492 | 212 | 31 |
| ✅ | PFD-000032 | Sambar | South India | 1104 | 326 | 180 | 32 |
| ✅ | PFD-000033 | Rasam | South India | 912 | 262 | 144 | 33 |
| ✅ | PFD-000034 | Uttapam | South India | 1212 | 404 | 152 | 34 |
| ✅ | PFD-000035 | Pongal | South India | 1428 | 318 | 152 | 35 |
| ✅ | PFD-000036 | Ven pongal | South India | 1644 | 348 | 160 | 36 |
| ✅ | PFD-000037 | Bisi bele bath | South India | 1552 | 396 | 184 | 37 |
| ✅ | PFD-000038 | Lemon rice | South India | 1560 | 390 | 200 | 38 |
| ✅ | PFD-000039 | Tamarind rice | South India | 1548 | 348 | 152 | 39 |
| ✅ | PFD-000040 | Curd rice | South India | 1404 | 344 | 156 | 40 |
| ✅ | PFD-000041 | Coconut rice | South India | 1740 | 466 | 168 | 41 |
| ✅ | PFD-000042 | Upma | South India | 1776 | 448 | 168 | 42 |
| ✅ | PFD-000043 | Puttu | South India | 1332 | 492 | 210 | 43 |
| ✅ | PFD-000044 | Appam | South India | 756 | 408 | 212 | 44 |
| ✅ | PFD-000045 | Idiyappam | South India | 1386 | 432 | 212 | 45 |
| ✅ | PFD-000046 | Kerala parotta | South India | 1368 | 400 | 210 | 46 |
| ✅ | PFD-000047 | Avial | South India | 1192 | 408 | 172 | 47 |
| ✅ | PFD-000048 | Thoran | South India | 1296 | 442 | 144 | 48 |
| ✅ | PFD-000049 | Kootu | South India | 1144 | 336 | 156 | 49 |
| ✅ | PFD-000050 | Payasam | South India | 792 | 242 | 144 | 50 |
| ✅ | PFD-000051 | Luchi | East India | 1116 | 420 | 209 | 51 |
| ✅ | PFD-000052 | Alur dom | East India | 744 | 232 | 144 | 52 |
| ✅ | PFD-000053 | Shorshe ilish | East India | 1572 | 312 | 184 | 53 |
| ✅ | PFD-000054 | Macher jhol | East India | 1248 | 288 | 164 | 54 |
| ✅ | PFD-000055 | Chingri malai curry | East India | 1206 | 492 | 210 | 55 |
| ✅ | PFD-000056 | Kosha mangsho | East India | 856 | 324 | 160 | 56 |
| ✅ | PFD-000057 | Shukto | East India | 1192 | 408 | 172 | 57 |
| ✅ | PFD-000058 | Mochar ghonto | East India | 1176 | 388 | 140 | 58 |
| ✅ | PFD-000059 | Begun bhaja | East India | 792 | 432 | 212 | 59 |
| ✅ | PFD-000060 | Panta bhat | East India | 1532 | 360 | 180 | 60 |
| ✅ | PFD-000061 | Mishti doi | East India | 540 | 264 | 176 | 61 |
| ✅ | PFD-000062 | Rasgulla | East India | 1440 | 232 | 160 | 62 |
| ✅ | PFD-000063 | Sandesh | East India | 660 | 304 | 212 | 63 |
| ✅ | PFD-000064 | Chhena poda | East India | 524 | 158 | 80 | 64 |
| ✅ | PFD-000065 | Dalma | East India | 996 | 352 | 172 | 65 |
| ✅ | PFD-000067 | Santula | East India | 1180 | 372 | 92 | 67 |
| ✅ | PFD-000068 | Ghugni | East India | 1196 | 310 | 164 | 68 |
| ✅ | PFD-000069 | Muri ghonto | East India | 1708 | 466 | 168 | 69 |
| ✅ | PFD-000070 | Cholar dal | East India | 1296 | 348 | 164 | 70 |
| ✅ | PFD-000071 | Patishapta | East India | 628 | 276 | 184 | 71 |
| ✅ | PFD-000072 | Pithe | East India | 576 | 288 | 192 | 72 |
| ✅ | PFD-000073 | Radhaballabhi | East India | 1044 | 334 | 200 | 73 |
| ✅ | PFD-000074 | Dhokar dalna | East India | 884 | 296 | 160 | 74 |
| ✅ | PFD-000075 | Kheer kadam | East India | 1440 | 162 | 96 | 75 |
| ✅ | PFD-000076 | Dhokla | West India | 900 | 310 | 136 | 76 |
| ✅ | PFD-000077 | Khandvi | West India | 2004 | 488 | 211 | 77 |
| ✅ | PFD-000078 | Thepla | West India | 1188 | 354 | 200 | 78 |
| ✅ | PFD-000079 | Undhiyu | West India | 1264 | 382 | 180 | 79 |
| ✅ | PFD-000080 | Fafda | West India | 392 | 212 | 108 | 80 |
| ✅ | PFD-000081 | Jalebi | West India | 1320 | 492 | 212 | 81 |
| ✅ | PFD-000082 | Handvo | West India | 876 | 238 | 128 | 82 |
| ✅ | PFD-000083 | Gujarati kadhi | West India | 864 | 252 | 144 | 83 |
| ✅ | PFD-000084 | Dal dhokli | West India | 1088 | 372 | 156 | 84 |
| ✅ | PFD-000085 | Sev tameta | West India | 1304 | 464 | 172 | 85 |
| ✅ | PFD-000086 | Pav bhaji | West India | 1500 | 492 | 211 | 86 |
| ✅ | PFD-000087 | Vada pav | West India | 774 | 236 | 160 | 87 |
| ✅ | PFD-000088 | Misal pav | West India | 1500 | 492 | 211 | 88 |
| ✅ | PFD-000089 | Sabudana khichdi | West India | 1464 | 314 | 136 | 89 |
| ✅ | PFD-000090 | Puran poli | West India | 900 | 352 | 211 | 90 |
| ✅ | PFD-000091 | Bharli vangi | West India | 1494 | 272 | 184 | 91 |
| ✅ | PFD-000092 | Sol kadhi | West India | 432 | 212 | 136 | 92 |
| ✅ | PFD-000093 | Kothimbir vadi | West India | 844 | 264 | 128 | 93 |
| ✅ | PFD-000094 | Modak | West India | 792 | 432 | 212 | 94 |
| ✅ | PFD-000095 | Thalipeeth | West India | 988 | 292 | 140 | 95 |
| ✅ | PFD-000096 | Bajra rotla | West India | 828 | 304 | 192 | 96 |
| ✅ | PFD-000097 | Goan fish curry | West India | 1188 | 252 | 168 | 97 |
| ✅ | PFD-000098 | Chicken xacuti | West India | 1112 | 346 | 164 | 98 |
| ✅ | PFD-000099 | Vindaloo | West India | 916 | 288 | 168 | 99 |
| ✅ | PFD-000100 | Bebinca | West India | 448 | 268 | 132 | 100 |
| ✅ | PFD-000101 | Poha | Central & Northeast India | 1792 | 404 | 164 | 101 |
| ✅ | PFD-000102 | Bhutte ka kees | Central & Northeast India | 1224 | 274 | 128 | 102 |
| ✅ | PFD-000103 | Dal bafla | Central & Northeast India | 1848 | 354 | 216 | 103 |
| ✅ | PFD-000104 | Bafla | Central & Northeast India | 1008 | 102 | 72 | 104 |
| ✅ | PFD-000105 | Mawa bati | Central & Northeast India | 1170 | 132 | 96 | 105 |
| ✅ | PFD-000106 | Indori sev | Central & Northeast India | 1080 | 360 | 212 | 106 |
| ✅ | PFD-000107 | Khopra patties | Central & Northeast India | 828 | 372 | 204 | 107 |
| ✅ | PFD-000108 | Chakki ki shaak | Central & Northeast India | 940 | 324 | 160 | 108 |
| ✅ | PFD-000109 | Litti chokha | Central & Northeast India | 1284 | 230 | 132 | 109 |
| ✅ | PFD-000110 | Sattu paratha | Central & Northeast India | 1740 | 492 | 208 | 110 |
| ✅ | PFD-000111 | Thekua | Central & Northeast India | 684 | 324 | 212 | 111 |
| ✅ | PFD-000112 | Dhuskha | Central & Northeast India | 684 | 360 | 212 | 112 |
| ✅ | PFD-000113 | Pitha Assamese | Central & Northeast India | 712 | 324 | 216 | 113 |
| ✅ | PFD-000114 | Khar | Central & Northeast India | 968 | 352 | 160 | 114 |
| ✅ | PFD-000115 | Masor tenga | Central & Northeast India | 1220 | 260 | 164 | 115 |
| ✅ | PFD-000116 | Aloo pitika | Central & Northeast India | 764 | 272 | 132 | 116 |
| ✅ | PFD-000117 | Bamboo shoot pickle | Central & Northeast India | 1104 | 416 | 164 | 117 |
| ✅ | PFD-000118 | Smoked pork with bamboo shoot | Central & Northeast India | 1068 | 316 | 80 | 118 |
| ✅ | PFD-000119 | Eromba | Central & Northeast India | 952 | 332 | 128 | 119 |
| ✅ | PFD-000120 | Singju | Central & Northeast India | 1508 | 494 | 104 | 120 |
| ✅ | PFD-000121 | Jadoh | Central & Northeast India | 1564 | 446 | 160 | 121 |
| ✅ | PFD-000122 | Tungrymbai | Central & Northeast India | 1084 | 318 | 156 | 122 |
| ✅ | PFD-000123 | Northeastern momos | Central & Northeast India | 972 | 492 | 212 | 123 |
| ✅ | PFD-000124 | Northeastern thukpa | Central & Northeast India | 1556 | 492 | 184 | 124 |
| ✅ | PFD-000125 | Sel roti | Central & Northeast India | 612 | 264 | 176 | 125 |
| ✅ | PFD-000126 | Pizza margherita | Italy | 804 | 266 | 160 | 126 |
| ✅ | PFD-000127 | Pizza marinara | Italy | 948 | 348 | 164 | 127 |
| ✅ | PFD-000128 | Pizza quattro formaggi | Italy | 972 | 276 | 168 | 128 |
| ✅ | PFD-000129 | Pizza diavola | Italy | 924 | 350 | 196 | 129 |
| ✅ | PFD-000130 | Spaghetti carbonara | Italy | 1460 | 416 | 212 | 130 |
| ✅ | PFD-000131 | Spaghetti bolognese | Italy | 1460 | 416 | 212 | 131 |
| ✅ | PFD-000132 | Lasagna | Italy | 700 | 352 | 132 | 132 |
| ✅ | PFD-000133 | Pasta arrabbiata | Italy | 884 | 336 | 168 | 133 |
| ✅ | PFD-000134 | Pasta pesto | Italy | 884 | 336 | 168 | 134 |
| ✅ | PFD-000135 | Pasta alla norma | Italy | 1108 | 420 | 180 | 135 |
| ✅ | PFD-000136 | Risotto alla milanese | Italy | 1356 | 318 | 144 | 136 |
| ✅ | PFD-000137 | Risotto ai funghi | Italy | 1488 | 382 | 156 | 137 |
| ✅ | PFD-000138 | Gnocchi | Italy | 1064 | 298 | 124 | 138 |
| ✅ | PFD-000139 | Spinach ricotta ravioli | Italy | 924 | 304 | 116 | 139 |
| ✅ | PFD-000140 | Tortellini in brodo | Italy | 1782 | 432 | 212 | 140 |
| ✅ | PFD-000141 | Focaccia | Italy | 1100 | 248 | 136 | 141 |
| ✅ | PFD-000142 | Bruschetta | Italy | 1156 | 404 | 184 | 142 |
| ✅ | PFD-000143 | Caprese salad | Italy | 1872 | 486 | 206 | 143 |
| ✅ | PFD-000144 | Minestrone | Italy | 1480 | 448 | 180 | 144 |
| ✅ | PFD-000145 | Osso buco | Italy | 612 | 236 | 152 | 145 |
| ✅ | PFD-000146 | Arancini | Italy | 1008 | 102 | 72 | 146 |
| ✅ | PFD-000147 | Parmigiana di melanzane | Italy | 536 | 232 | 116 | 147 |
| ✅ | PFD-000148 | Tiramisu | Italy | 448 | 268 | 132 | 148 |
| ✅ | PFD-000149 | Panna cotta | Italy | 522 | 226 | 152 | 149 |
| ✅ | PFD-000150 | Gelato | Italy | 1188 | 222 | 152 | 150 |
| ✅ | PFD-000151 | Baguette | France | 792 | 274 | 184 | 151 |
| ✅ | PFD-000152 | Croissant | France | 1028 | 408 | 212 | 152 |
| ✅ | PFD-000153 | Pain au chocolat | France | 472 | 204 | 112 | 153 |
| ✅ | PFD-000154 | Quiche lorraine | France | 1028 | 412 | 168 | 154 |
| ✅ | PFD-000155 | Ratatouille | France | 2520 | 492 | 212 | 155 |
| ✅ | PFD-000156 | Bouillabaisse | France | 1530 | 328 | 211 | 156 |
| ✅ | PFD-000157 | Coq au vin | France | 1032 | 298 | 164 | 157 |
| ✅ | PFD-000158 | Boeuf bourguignon | France | 1080 | 380 | 172 | 158 |
| ✅ | PFD-000159 | Cassoulet | France | 1196 | 310 | 164 | 159 |
| ✅ | PFD-000160 | French onion soup | France | 612 | 312 | 208 | 160 |
| ✅ | PFD-000161 | Nicoise salad | France | 1440 | 332 | 120 | 161 |
| ✅ | PFD-000162 | Steak frites | France | 1152 | 270 | 88 | 162 |
| ✅ | PFD-000163 | Croque monsieur | France | 364 | 184 | 96 | 163 |
| ✅ | PFD-000164 | Croque madame | France | 526 | 266 | 152 | 164 |
| ✅ | PFD-000165 | Crepes | France | 856 | 256 | 140 | 165 |
| ✅ | PFD-000166 | Galette bretonne | France | 434 | 186 | 112 | 166 |
| ✅ | PFD-000167 | Souffle | France | 396 | 264 | 176 | 167 |
| ✅ | PFD-000168 | Gratin dauphinois | France | 548 | 168 | 80 | 168 |
| ✅ | PFD-000169 | Confit de canard | France | 954 | 196 | 84 | 169 |
| ✅ | PFD-000170 | Tarte tatin | France | 792 | 224 | 160 | 170 |
| ✅ | PFD-000171 | Macaron | France | 1116 | 492 | 212 | 171 |
| ✅ | PFD-000172 | Eclair | France | 1260 | 112 | 80 | 172 |
| ✅ | PFD-000173 | Madeleine | France | 576 | 288 | 192 | 173 |
| ✅ | PFD-000174 | Creme brulee | France | 288 | 192 | 128 | 174 |
| ✅ | PFD-000175 | Profiteroles | France | 1764 | 132 | 96 | 175 |
| ✅ | PFD-000176 | Paella valenciana | Spain & Portugal | 1532 | 404 | 184 | 176 |
| ✅ | PFD-000177 | Seafood paella | Spain & Portugal | 1726 | 492 | 208 | 177 |
| ✅ | PFD-000178 | Tortilla espanola | Spain & Portugal | 804 | 328 | 156 | 178 |
| ✅ | PFD-000179 | Patatas bravas | Spain & Portugal | 1036 | 290 | 88 | 179 |
| ✅ | PFD-000180 | Gazpacho | Spain & Portugal | 796 | 332 | 152 | 180 |
| ✅ | PFD-000181 | Salmorejo | Spain & Portugal | 768 | 304 | 152 | 181 |
| ✅ | PFD-000182 | Croquetas | Spain & Portugal | 1260 | 112 | 80 | 182 |
| ✅ | PFD-000183 | Churros con chocolate | Spain & Portugal | 1116 | 438 | 211 | 183 |
| ✅ | PFD-000184 | Pan con tomate | Spain & Portugal | 612 | 312 | 208 | 184 |
| ✅ | PFD-000185 | Pulpo a la gallega | Spain & Portugal | 2298 | 440 | 211 | 185 |
| ✅ | PFD-000186 | Fabada asturiana | Spain & Portugal | 1200 | 338 | 164 | 186 |
| ✅ | PFD-000187 | Pisto manchego | Spain & Portugal | 1092 | 352 | 84 | 187 |
| ✅ | PFD-000188 | Gambas al ajillo | Spain & Portugal | 1106 | 420 | 211 | 188 |
| ✅ | PFD-000189 | Bacalao al pil pil | Spain & Portugal | 916 | 206 | 108 | 189 |
| ✅ | PFD-000190 | Empanada gallega | Spain & Portugal | 468 | 216 | 144 | 190 |
| ✅ | PFD-000191 | Arroz negro | Spain & Portugal | 1726 | 492 | 208 | 191 |
| ✅ | PFD-000192 | Bacalao a bras | Spain & Portugal | 1936 | 492 | 180 | 192 |
| ✅ | PFD-000193 | Caldo verde | Spain & Portugal | 1176 | 418 | 168 | 193 |
| ✅ | PFD-000194 | Francesinha | Spain & Portugal | 854 | 382 | 160 | 194 |
| ✅ | PFD-000195 | Pastel de nata | Spain & Portugal | 1008 | 492 | 212 | 195 |
| ✅ | PFD-000196 | Arroz de pato | Spain & Portugal | 1276 | 418 | 180 | 196 |
| ✅ | PFD-000197 | Cataplana de marisco | Spain & Portugal | 1250 | 392 | 212 | 197 |
| ✅ | PFD-000198 | Bifana | Spain & Portugal | 1120 | 232 | 76 | 198 |
| ✅ | PFD-000199 | Piri piri chicken | Spain & Portugal | 1038 | 224 | 84 | 199 |
| ✅ | PFD-000200 | Queijadas | Spain & Portugal | 684 | 360 | 212 | 200 |
| ✅ | PFD-000201 | Fish and chips | Britain & Northern Europe | 1036 | 278 | 80 | 201 |
| ✅ | PFD-000202 | Shepherds pie | Britain & Northern Europe | 580 | 198 | 120 | 202 |
| ✅ | PFD-000204 | Full English breakfast | Britain & Northern Europe | 1094 | 260 | 144 | 204 |
| ✅ | PFD-000205 | Bangers and mash | Britain & Northern Europe | 1188 | 222 | 152 | 205 |
| ✅ | PFD-000206 | Yorkshire pudding | Britain & Northern Europe | 900 | 492 | 212 | 206 |
| ✅ | PFD-000207 | Beef Wellington | Britain & Northern Europe | 364 | 184 | 96 | 207 |
| ✅ | PFD-000208 | Cornish pasty | Britain & Northern Europe | 692 | 368 | 212 | 208 |
| ✅ | PFD-000209 | Scotch egg | Britain & Northern Europe | 864 | 428 | 212 | 209 |
| ✅ | PFD-000210 | Toad in the hole | Britain & Northern Europe | 1036 | 130 | 84 | 210 |
| ✅ | PFD-000211 | Sunday roast | Britain & Northern Europe | 1328 | 414 | 208 | 211 |
| ✅ | PFD-000213 | Welsh rarebit | Britain & Northern Europe | 364 | 184 | 96 | 213 |
| ✅ | PFD-000214 | Irish stew | Britain & Northern Europe | 1116 | 372 | 168 | 214 |
| ✅ | PFD-000215 | Colcannon | Britain & Northern Europe | 912 | 262 | 144 | 215 |
| ✅ | PFD-000216 | Irish soda bread | Britain & Northern Europe | 436 | 208 | 152 | 216 |
| ✅ | PFD-000217 | Haggis | Britain & Northern Europe | 876 | 238 | 128 | 217 |
| ✅ | PFD-000218 | Cullen skink | Britain & Northern Europe | 1216 | 410 | 168 | 218 |
| ✅ | PFD-000219 | Smorrebrod | Britain & Northern Europe | 940 | 260 | 112 | 219 |
| ✅ | PFD-000220 | Swedish meatballs | Britain & Northern Europe | 1836 | 324 | 216 | 220 |
| ✅ | PFD-000221 | Gravlax | Britain & Northern Europe | 680 | 252 | 116 | 221 |
| ✅ | PFD-000222 | Karelian pasty | Britain & Northern Europe | 1332 | 488 | 210 | 222 |
| ✅ | PFD-000223 | Nordic rye bread | Britain & Northern Europe | 308 | 128 | 72 | 223 |
| ✅ | PFD-000224 | Nordic cinnamon bun | Britain & Northern Europe | 996 | 492 | 212 | 224 |
| ✅ | PFD-000225 | Apple crumble | Britain & Northern Europe | 868 | 324 | 84 | 225 |
| ✅ | PFD-000226 | Cheeseburger | United States & Canada | 928 | 380 | 211 | 226 |
| ✅ | PFD-000227 | Hamburger | United States & Canada | 900 | 352 | 216 | 227 |
| ✅ | PFD-000228 | Hot dog | United States & Canada | 840 | 176 | 148 | 228 |
| ✅ | PFD-000229 | Barbecue brisket | United States & Canada | 532 | 352 | 168 | 229 |
| ✅ | PFD-000230 | Pulled pork sandwich | United States & Canada | 1456 | 344 | 136 | 230 |
| ✅ | PFD-000231 | Buffalo wings | United States & Canada | 1620 | 172 | 120 | 231 |
| ✅ | PFD-000232 | Mac and cheese | United States & Canada | 2322 | 492 | 212 | 232 |
| ✅ | PFD-000233 | Clam chowder | United States & Canada | 1024 | 316 | 156 | 233 |
| ✅ | PFD-000234 | New England lobster roll | United States & Canada | 1064 | 278 | 80 | 234 |
| ✅ | PFD-000235 | Cajun jambalaya | United States & Canada | 1816 | 440 | 176 | 235 |
| ✅ | PFD-000236 | Gumbo | United States & Canada | 988 | 298 | 164 | 236 |
| ✅ | PFD-000237 | Shrimp and grits | United States & Canada | 936 | 356 | 211 | 237 |
| ✅ | PFD-000238 | Cornbread | United States & Canada | 308 | 128 | 72 | 238 |
| ✅ | PFD-000239 | Biscuits and gravy | United States & Canada | 1020 | 410 | 212 | 239 |
| ✅ | PFD-000240 | Chicken fried steak | United States & Canada | 648 | 178 | 120 | 240 |
| ✅ | PFD-000241 | Maple syrup pancakes | United States & Canada | 784 | 292 | 188 | 241 |
| ✅ | PFD-000242 | Waffles | United States & Canada | 428 | 248 | 192 | 242 |
| ✅ | PFD-000243 | American apple pie | United States & Canada | 588 | 336 | 212 | 243 |
| ✅ | PFD-000244 | Pecan pie | United States & Canada | 948 | 286 | 160 | 244 |
| ✅ | PFD-000245 | Pumpkin pie | United States & Canada | 522 | 226 | 152 | 245 |
| ✅ | PFD-000246 | Poutine | United States & Canada | 1560 | 494 | 104 | 246 |
| ✅ | PFD-000247 | Montreal smoked meat sandwich | United States & Canada | 448 | 212 | 108 | 247 |
| ✅ | PFD-000248 | Butter tart | United States & Canada | 1008 | 492 | 212 | 248 |
| ✅ | PFD-000249 | Nanaimo bar | United States & Canada | 420 | 240 | 120 | 249 |
| ✅ | PFD-000250 | Tourtiere | United States & Canada | 468 | 216 | 144 | 250 |
| ✅ | PFD-000251 | Tacos al pastor | Mexico & Central America | 1660 | 492 | 144 | 251 |
| ✅ | PFD-000252 | Tacos de carnitas | Mexico & Central America | 1380 | 404 | 120 | 252 |
| ✅ | PFD-000253 | Tacos de barbacoa | Mexico & Central America | 1284 | 260 | 112 | 253 |
| ✅ | PFD-000254 | Tacos de pescado | Mexico & Central America | 1660 | 492 | 144 | 254 |
| ✅ | PFD-000255 | Quesadilla | Mexico & Central America | 332 | 152 | 96 | 255 |
| ✅ | PFD-000256 | Enchiladas verdes | Mexico & Central America | 1240 | 314 | 164 | 256 |
| ✅ | PFD-000258 | Chilaquiles | Mexico & Central America | 836 | 226 | 100 | 258 |
| ✅ | PFD-000259 | Tamales | Mexico & Central America | 748 | 352 | 212 | 259 |
| ✅ | PFD-000260 | Pozole | Mexico & Central America | 1464 | 378 | 172 | 260 |
| ✅ | PFD-000261 | Menudo | Mexico & Central America | 1320 | 410 | 168 | 261 |
| ✅ | PFD-000262 | Mole poblano | Mexico & Central America | 1236 | 162 | 80 | 262 |
| ✅ | PFD-000263 | Chiles rellenos | Mexico & Central America | 1500 | 142 | 88 | 263 |
| ✅ | PFD-000264 | Elote | Mexico & Central America | 1284 | 266 | 208 | 264 |
| ✅ | PFD-000265 | Esquites | Mexico & Central America | 1416 | 332 | 168 | 265 |
| ✅ | PFD-000266 | Tostadas | Mexico & Central America | 1036 | 270 | 124 | 266 |
| ✅ | PFD-000267 | Sopes | Mexico & Central America | 1108 | 318 | 156 | 267 |
| ✅ | PFD-000268 | Gorditas | Mexico & Central America | 860 | 328 | 168 | 268 |
| ✅ | PFD-000269 | Huaraches | Mexico & Central America | 1036 | 270 | 124 | 269 |
| ✅ | PFD-000270 | Cochinita pibil | Mexico & Central America | 1348 | 428 | 92 | 270 |
| ✅ | PFD-000271 | Birria | Mexico & Central America | 1276 | 464 | 172 | 271 |
| ✅ | PFD-000272 | Arroz rojo | Mexico & Central America | 1588 | 392 | 156 | 272 |
| ✅ | PFD-000273 | Frijoles refritos | Mexico & Central America | 640 | 256 | 108 | 273 |
| ✅ | PFD-000274 | Pupusas | Mexico & Central America | 468 | 216 | 144 | 274 |
| ✅ | PFD-000275 | Gallo pinto | Mexico & Central America | 1792 | 404 | 164 | 275 |
| ✅ | PFD-000276 | Feijoada | South America & Africa | 1204 | 328 | 164 | 276 |
| ✅ | PFD-000277 | Pao de queijo | South America & Africa | 1512 | 122 | 88 | 277 |
| ✅ | PFD-000278 | Moqueca | South America & Africa | 1500 | 372 | 176 | 278 |
| ✅ | PFD-000279 | Coxinha | South America & Africa | 684 | 360 | 212 | 279 |
| ✅ | PFD-000280 | Acaraje | South America & Africa | 1044 | 372 | 210 | 280 |
| ✅ | PFD-000281 | Brigadeiro | South America & Africa | 2492 | 492 | 128 | 281 |
| ✅ | PFD-000282 | Argentine asado | South America & Africa | 1170 | 132 | 96 | 282 |
| ✅ | PFD-000283 | Argentine empanadas | South America & Africa | 912 | 492 | 212 | 283 |
| ✅ | PFD-000284 | Chimichurri steak | South America & Africa | 720 | 150 | 96 | 284 |
| ✅ | PFD-000285 | Locro | South America & Africa | 1324 | 412 | 176 | 285 |
| ✅ | PFD-000286 | Peruvian ceviche | South America & Africa | 1258 | 390 | 92 | 286 |
| ✅ | PFD-000287 | Lomo saltado | South America & Africa | 1816 | 492 | 172 | 287 |
| ✅ | PFD-000288 | Aji de gallina | South America & Africa | 1656 | 472 | 204 | 288 |
| ✅ | PFD-000289 | Arepas | South America & Africa | 860 | 328 | 168 | 289 |
| ✅ | PFD-000290 | Bandeja paisa | South America & Africa | 1842 | 420 | 208 | 290 |
| ✅ | PFD-000291 | Jollof rice | South America & Africa | 1708 | 466 | 168 | 291 |
| ✅ | PFD-000292 | Egusi soup | South America & Africa | 1100 | 328 | 164 | 292 |
| ✅ | PFD-000293 | Fufu | South America & Africa | 396 | 168 | 112 | 293 |
| ✅ | PFD-000294 | Suya | South America & Africa | 864 | 474 | 212 | 294 |
| ✅ | PFD-000295 | Injera | South America & Africa | 1020 | 296 | 160 | 295 |
| ✅ | PFD-000296 | Doro wat | South America & Africa | 804 | 222 | 144 | 296 |
| ✅ | PFD-000297 | Shiro wat | South America & Africa | 912 | 262 | 144 | 297 |
| ✅ | PFD-000298 | Chicken tagine | South America & Africa | 916 | 328 | 120 | 298 |
| ✅ | PFD-000299 | Moroccan couscous | South America & Africa | 1940 | 492 | 168 | 299 |
| ✅ | PFD-000300 | Bobotie | South America & Africa | 548 | 158 | 80 | 300 |

## Shared visual aliases — do not increment primary count

| Queue row | Dish | Reused primary | Rationale |
|---:|---|---|---|
| 66 | Pakhala bhata | PFD-000060 | Same fermented rice serving; recipes remain separate. |
| 203 | Cottage pie | PFD-000202 | Same mashed potato crust serving; beef/lamb recipe difference invisible. |
| 212 | British chicken tikka masala | PFD-000004 | Same visible chicken in orange/red sauce; separate recipe. |
| 257 | Enchiladas rojas | PFD-000256 | Same rolled tortilla geometry, sauce color variant; separate recipe. |
