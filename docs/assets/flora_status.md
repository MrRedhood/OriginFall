# OriginFall — Verified botanical exterior assets

**Verified flora primaries: 271.** Source profiles PLT-000001–000293 (twenty-two shared visual aliases, 271 unique primaries) from the botanical catalog (blob 0fdc1e4257db5b5e72108b595c32b13d5cc95318), mapped to existing resource IDs. These are representative common-name visual archetypes; taxonomy/stat calibration is still pending. Count only mature plant once, never every growth/LOD representation. No game implementation.

| Status | ID | Plant | R0 triangles | R1 | R2 | Visual distinctions |
|---|---|---|---:|---:|---:|---|
| ✅ | PLT-000001 | Wild apple | 706 | 200 | 6 | tree_wide; mature fruiting, seedling, fruitless and dead visuals. |
| ✅ | PLT-000002 | Wild pear | 776 | 256 | 6 | tree_column; mature fruiting, seedling, fruitless and dead visuals. |
| ✅ | PLT-000003 | Crabapple | 804 | 282 | 6 | tree_multi; mature fruiting, seedling, fruitless and dead visuals. |
| ✅ | PLT-000004 | Blackberry | 686 | 210 | 6 | cane_arch; mature fruiting, seedling, fruitless and dead visuals. |
| ✅ | PLT-000005 | Raspberry | 686 | 210 | 6 | cane_upright; mature fruiting, seedling, fruitless and dead visuals. |
| ✅ | PLT-000006 | Blueberry | 784 | 240 | 6 | bush_round; mature fruiting, seedling, fruitless and dead visuals. |
| ✅ | PLT-000007 | Elderberry | 686 | 210 | 6 | bush_vase; mature fruiting, seedling, fruitless and dead visuals. |
| ✅ | PLT-000008 | Wild strawberry | 304 | 100 | 6 | rosette; mature fruiting, seedling, fruitless and dead visuals. |
| ✅ | PLT-000009 | Sloe | 784 | 240 | 6 | bush_thorn; mature fruiting, seedling, fruitless and dead visuals. |
| ✅ | PLT-000010 | Hawthorn berry | 706 | 200 | 6 | tree_irregular; mature fruiting, seedling, fruitless and dead visuals. |

[Blender source](../../assets/blender/flora/Wild_Fruits_Flora_001.blend) · [Game GLB](../../assets/runtime/flora/Wild_Fruits_Flora_001.glb) · [Master and actual R0 contact sheet](../../assets/qa/wild_fruits_flora_001_contact.jpg) · [R1/R2 actual GLB comparisons](../../assets/qa/wild_fruits_flora_001_lods.jpg) · [Actual state views](../../assets/qa/wild_fruits_flora_001_states.jpg) · [32px projected comparison](../../assets/qa/wild_fruits_flora_001_projected_small.jpg) · [R3 map atlas](../../assets/runtime/map_icons/Wild_Fruits_Flora_001_map.png) · [Verified manifest](../../assets/qa/wild_fruits_flora_001_manifest.json).

**Original visual workflow:** 10 editable master models with individual foliage, branches, stems and fruit; 10 preserved non-exported geometric far references. Runtime R0/R1 branch and foliage geometries share two atlases (opaque bark/fruit 512×512; foliage cutout 2048×1024); R2 uses 3 orthogonal actual baked-view planes (6 triangles; 1024×512 shared atlas). Verified Godot alpha scissor and unlit far surface. Use R2 only when projected tiny (starting ≤32px, tune with real game); longer-distance ecology should render aggregate cover, not create objects for every plant. No actual FPS claimed. R0 304–804, R1 100–282; all 10 primary R0 raw mesh hashes unique, 60 actual Godot imports exact, zero degenerate, 50 R0/R1/state geometry and UV digests preserved before far optimization. Color calibration from actual rendered median foliage colors; source masters and shared material palettes retained. 80 Blender source meshes, 3 packed textures, real reopen.

**Remaining:** flowers, stressed/seasonal forms and harvest/dormancy visual refinements, canopy wind and simulation-driven growth, render density, shared instance variation, tagging and collisions when game implementation authorized. Do not count those as done.

## Batch 002: Further wild fruit plants

| Status | ID | Plant | R0 triangles | R1 | R2 | Visual distinctions |
|---|---|---|---:|---:|---:|---|
| ✅ | PLT-000011 | Rose hip | 686 | 210 | 6 | cane_arch; mature fruiting, seedling, fruitless and dead visuals. |
| ✅ | PLT-000012 | Bilberry | 784 | 240 | 6 | bush_round; mature fruiting, seedling, fruitless and dead visuals. |
| ✅ | PLT-000013 | Lingonberry | 588 | 180 | 6 | bush_prostrate; mature fruiting, seedling, fruitless and dead visuals. |
| ✅ | PLT-000014 | Cloudberry | 294 | 72 | 6 | herb_cloudberry; mature fruiting, seedling, fruitless and dead visuals. |
| ✅ | PLT-000015 | Mulberry | 706 | 200 | 6 | tree_wide; mature fruiting, seedling, fruitless and dead visuals. |
| ✅ | PLT-000016 | Wild fig | 804 | 282 | 6 | tree_multi; mature fruiting, seedling, fruitless and dead visuals. |
| ✅ | PLT-000017 | Baobab fruit | 494 | 134 | 6 | tree_baobab; mature fruiting, seedling, fruitless and dead visuals. |
| ✅ | PLT-000018 | Marula fruit | 706 | 200 | 6 | tree_savanna; mature fruiting, seedling, fruitless and dead visuals. |
| ✅ | PLT-000019 | Tamarind pod | 680 | 226 | 6 | tree_tamarind; mature fruiting, seedling, fruitless and dead visuals. |
| ✅ | PLT-000020 | Wild mango | 680 | 226 | 6 | tree_mango; mature fruiting, seedling, fruitless and dead visuals. |

[Editable Blender source](../../assets/blender/flora/Wild_Fruits_Flora_002.blend) · [Runtime GLB](../../assets/runtime/flora/Wild_Fruits_Flora_002.glb) · [Actual master and R0 sheet](../../assets/qa/wild_fruits_flora_002_contact.jpg) · [R1/R2 actual GLB sheet](../../assets/qa/wild_fruits_flora_002_lods.jpg) · [State visuals](../../assets/qa/wild_fruits_flora_002_states.jpg) · [32px projection](../../assets/qa/wild_fruits_flora_002_projected_small.jpg) · [Map atlas](../../assets/runtime/map_icons/Wild_Fruits_Flora_002_map.png) · [Validation manifest](../../assets/qa/wild_fruits_flora_002_manifest.json).

Distinct forms include low prostrate lingonberry, upright cloudberry herb, thick-trunk baobab, broad marula, fine-leaved tamarind and fuller mango tree. Original painted branch/leaf/fruit textures, detailed editable masters, R0 294–804 triangles, R1 72–282, far 6-triangle actual baked masked unlit views, geometry/UV preserved from verified near and state assets. Runtime GLB bytes identical to actual Godot-tested and rendered candidate after revised cloudberry master; source reopened 80 meshes and three packed atlas textures. Actual 60 named Godot meshes, no degenerates, ten unique primary geometries. No physical Android FPS or gameplay claim.


## Batch 003: Tropical fruits and nut trees

| Status | ID | Plant | R0 triangles | R1 | R2 | Visual distinctions |
|---|---|---|---:|---:|---:|---|
| ✅ | PLT-000021 | Breadfruit | 680 | 226 | 6 | tree_breadfruit; mature, seedling, fruitless, dead. |
| ✅ | PLT-000022 | Jackfruit | 616 | 272 | 6 | tree_jackfruit; mature, seedling, fruitless, dead. |
| ✅ | PLT-000023 | Guava | 804 | 282 | 6 | tree_multi; mature, seedling, fruitless, dead. |
| ✅ | PLT-000024 | Passion fruit | 722 | 248 | 6 | vine; mature, seedling, fruitless, dead. |
| ✅ | PLT-000025 | Prickly pear fruit | 256 | 224 | 6 | cactus; mature, seedling, fruitless, dead. |
| ✅ | PLT-000026 | Acorn | 524 | 184 | 6 | tree_oak; mature, seedling, fruitless, dead. |
| ✅ | PLT-000027 | Hazelnut | 686 | 210 | 6 | bush_vase; mature, seedling, fruitless, dead. |
| ✅ | PLT-000028 | Beechnut | 520 | 176 | 6 | tree_beech; mature, seedling, fruitless, dead. |
| ✅ | PLT-000029 | Chestnut | 524 | 184 | 6 | tree_chestnut; mature, seedling, fruitless, dead. |
| ✅ | PLT-000030 | Walnut | 488 | 226 | 6 | tree_walnut; mature, seedling, fruitless, dead. |

[Editable Blender source](../../assets/blender/flora/Wild_Fruits_Flora_003.blend) · [Runtime GLB](../../assets/runtime/flora/Wild_Fruits_Flora_003.glb) · [Actual master and R0 sheet](../../assets/qa/wild_fruits_flora_003_contact.jpg) · [R1/R2 actual GLB sheet](../../assets/qa/wild_fruits_flora_003_lods.jpg) · [State visuals](../../assets/qa/wild_fruits_flora_003_states.jpg) · [32px projection](../../assets/qa/wild_fruits_flora_003_projected_small.jpg) · [Map atlas](../../assets/runtime/map_icons/Wild_Fruits_Flora_003_map.png) · [Validation manifest](../../assets/qa/wild_fruits_flora_003_manifest.json).

Original distinct branching architecture, bark and foliage/fruit textures; prickly pear real closed opaque pad forms, passionfruit climbing on a representative host branch. Oak/acorn and beech/beechnut refer to one species archetype each rather than duplicating tree entity for timber. R0 256–804, R1 176–282, R2 6 triangles, verified actual Godot 60 meshes, unique primary geometry and zero degenerates. 80 source meshes reopened and three packed textures. No physical Android FPS or game logic. Growth/harvest ecology remains pending; near source textures and geometry preserved after far color calibration.

## Batch 004: Nut trees, coconut, and dandelion

| Status | ID | Plant | R0 triangles | R1 | R2 | Visual distinctions |
|---|---|---|---:|---:|---:|---|
| ✅ | PLT-000031 | Pine nut | 680 | 226 | 6 | tree_stone_pine; mature, seedling, fruitless, dead. |
| ✅ | PLT-000032 | Hickory nut | 520 | 176 | 6 | tree_hickory; mature, seedling, fruitless, dead. |
| ✅ | PLT-000033 | Pecan | 432 | 204 | 6 | tree_pecan; mature, seedling, fruitless, dead. |
| ✅ | PLT-000035 | Coconut | 280 | 152 | 6 | palm; mature, seedling, fruitless, dead. |
| ✅ | PLT-000036 | Brazil nut | 432 | 204 | 6 | tree_brazil; mature, seedling, fruitless, dead. |
| ✅ | PLT-000037 | Cashew nut | 524 | 184 | 6 | tree_cashew; mature, seedling, fruitless, dead. |
| ✅ | PLT-000038 | Macadamia nut | 520 | 176 | 6 | tree_macadamia; mature, seedling, fruitless, dead. |
| ✅ | PLT-000039 | Shea nut | 524 | 184 | 6 | tree_shea; mature, seedling, fruitless, dead. |
| ✅ | PLT-000040 | Kola nut | 520 | 176 | 6 | tree_kola; mature, seedling, fruitless, dead. |
| ✅ | PLT-000041 | Dandelion leaf | 236 | 156 | 6 | dandelion; mature, seedling, fruitless, dead. |

[Editable Blender source](../../assets/blender/flora/Nut_Trees_Flora_004.blend) · [Runtime GLB](../../assets/runtime/flora/Nut_Trees_Flora_004.glb) · [Actual master and R0 sheet](../../assets/qa/nut_trees_flora_004_contact.jpg) · [R1/R2 actual GLB sheet](../../assets/qa/nut_trees_flora_004_lods.jpg) · [State visuals](../../assets/qa/nut_trees_flora_004_states.jpg) · [32px projection](../../assets/qa/nut_trees_flora_004_projected_small.jpg) · [Map atlas](../../assets/runtime/map_icons/Nut_Trees_Flora_004_map.png) · [Validation manifest](../../assets/qa/nut_trees_flora_004_manifest.json).

Original distinct crown and branching architecture, stone pine needle sprays, coconut curved trunk and pinnate fronds, dandelion opaque serrated rosette and golden flower stalks. Beech mast PLT-000034 shares verified PLT-000028 tree exterior, distinct harvest remains in source catalog; no duplicate primary counted. R0 236–680, R1 152–226, R2 six triangles; actual Godot 60 meshes, unique primary geometry, zero degenerates, 80 editable source meshes reopened and three packed textures. No physical Android FPS or game logic. Near/state geometry preserved after far color calibration; far palm and rosette plane heights adjusted to real canopy.

## Batch 005: Wild leafy herbs and wetland plants

| Status | ID | Plant | R0 triangles | R1 | R2 | Visual distinctions |
|---|---|---|---:|---:|---:|---|
| ✅ | PLT-000042 | Nettle leaf | 264 | 114 | 6 | nettle; mature, seedling, fruitless, dead. |
| ✅ | PLT-000043 | Wild garlic | 584 | 280 | 6 | garlic; mature, seedling, fruitless, dead. |
| ✅ | PLT-000044 | Wild onion | 584 | 280 | 6 | onion; mature, seedling, fruitless, dead. |
| ✅ | PLT-000045 | Cattail rhizome | 252 | 156 | 6 | cattail; mature, seedling, fruitless, dead. |
| ✅ | PLT-000046 | Burdock root | 242 | 176 | 6 | burdock; mature, seedling, fruitless, dead. |
| ✅ | PLT-000047 | Chicory root | 348 | 206 | 6 | chicory; mature, seedling, fruitless, dead. |
| ✅ | PLT-000048 | Watercress | 488 | 222 | 6 | watercress; mature, seedling, fruitless, dead. |
| ✅ | PLT-000049 | Sorrel leaf | 300 | 220 | 6 | sorrel; mature, seedling, fruitless, dead. |
| ✅ | PLT-000050 | Purslane | 488 | 222 | 6 | purslane; mature, seedling, fruitless, dead. |
| ✅ | PLT-000051 | Lambsquarters | 240 | 102 | 6 | lambsquarters; mature, seedling, fruitless, dead. |

[Editable Blender source](../../assets/blender/flora/Wild_Herbs_Flora_005.blend) · [Runtime GLB](../../assets/runtime/flora/Wild_Herbs_Flora_005.glb) · [Actual master and R0 sheet](../../assets/qa/wild_herbs_flora_005_contact.jpg) · [R1/R2 actual GLB sheet](../../assets/qa/wild_herbs_flora_005_lods.jpg) · [State visuals](../../assets/qa/wild_herbs_flora_005_states.jpg) · [32px projection](../../assets/qa/wild_herbs_flora_005_projected_small.jpg) · [Map atlas](../../assets/runtime/map_icons/Wild_Herbs_Flora_005_map.png) · [Validation manifest](../../assets/qa/wild_herbs_flora_005_manifest.json).

Original distinct leaf and stem architecture: nettle upright foliage, broad white-flowering garlic, narrow purple onion, brown-spiked cattail, broad burdock, blue chicory, creeping watercress, sorrel, low purslane, and lambsquarters. Underground harvest types retain above-ground live exterior. R0 240–584, R1 102–280, far six triangles. Actual Godot 60 meshes, unique primary geometry, zero degens, editable 80 source meshes and three packed textures. Near and state geometry unchanged after actual far calibration. No ecological behavior, safety claim or measured physical Android FPS.

## Batch 006: Herbs, fern and willow

| Status | ID | Plant | R0 triangles | R1 | R2 | Visual distinctions |
|---|---|---|---:|---:|---:|---|
| ✅ | PLT-000052 | Fiddlehead fern | 700 | 184 | 6 | fern; mature, seedling, fruitless, dead. |
| ✅ | PLT-000053 | Yarrow | 696 | 220 | 6 | yarrow; mature, seedling, fruitless, dead. |
| ✅ | PLT-000054 | Chamomile | 396 | 212 | 6 | chamomile; mature, seedling, fruitless, dead. |
| ✅ | PLT-000055 | Willow bark | 712 | 280 | 6 | willow; mature, seedling, fruitless, dead. |
| ✅ | PLT-000056 | Peppermint leaf | 258 | 92 | 6 | mint; mature, seedling, fruitless, dead. |
| ✅ | PLT-000057 | Sage leaf | 402 | 108 | 6 | sage; mature, seedling, fruitless, dead. |
| ✅ | PLT-000058 | Thyme | 536 | 108 | 6 | thyme; mature, seedling, fruitless, dead. |
| ✅ | PLT-000059 | Lavender | 608 | 124 | 6 | lavender; mature, seedling, fruitless, dead. |
| ✅ | PLT-000060 | Rosemary | 680 | 132 | 6 | rosemary; mature, seedling, fruitless, dead. |
| ✅ | PLT-000061 | Plantain leaf | 160 | 112 | 6 | plantain; mature, seedling, fruitless, dead. |

[Editable Blender source](../../assets/blender/flora/Botanical_Herbs_Flora_006.blend) · [Runtime GLB](../../assets/runtime/flora/Botanical_Herbs_Flora_006.glb) · [Actual master and R0 sheet](../../assets/qa/botanical_herbs_flora_006_contact.jpg) · [R1/R2 actual GLB sheet](../../assets/qa/botanical_herbs_flora_006_lods.jpg) · [State visuals](../../assets/qa/botanical_herbs_flora_006_states.jpg) · [32px projection](../../assets/qa/botanical_herbs_flora_006_projected_small.jpg) · [Map atlas](../../assets/runtime/map_icons/Botanical_Herbs_Flora_006_map.png) · [Validation manifest](../../assets/qa/botanical_herbs_flora_006_manifest.json).

Original distinct leaf and stem architecture: fern fronds, yarrow umbels, chamomile flower heads, willow drooping crown, mint textured foliage, sage leaves, low thyme, lavender spikes, woody rosemary and plantain rosette. R0 160–712, R1 92–280, far six triangles. Actual Godot 60 meshes, unique primary geometry, zero degens, editable 80 source meshes and three packed textures. Near and state geometry unchanged after actual far calibration. No ecological behavior, safety claim or measured physical Android FPS.

## Batch 007: Medicinal plants and early grain species

| Status | ID | Plant | R0 triangles | R1 | R2 | Visual distinctions |
|---|---|---|---:|---:|---:|---|
| ✅ | PLT-000062 | Calendula flower | 414 | 196 | 6 | calendula; mature, seedling, fruitless, dead. |
| ✅ | PLT-000063 | Valerian root | 768 | 204 | 6 | valerian; mature, seedling, fruitless, dead. |
| ✅ | PLT-000064 | Echinacea | 196 | 66 | 6 | echinacea; mature, seedling, fruitless, dead. |
| ✅ | PLT-000065 | Aloe leaf | 256 | 80 | 6 | aloe; mature, seedling, fruitless, dead. |
| ✅ | PLT-000066 | Juniper berry | 372 | 128 | 6 | juniper; mature, seedling, fruitless, dead. |
| ✅ | PLT-000067 | Mugwort | 609 | 80 | 6 | mugwort; mature, seedling, fruitless, dead. |
| ✅ | PLT-000068 | Einkorn wheat | 320 | 138 | 6 | einkorn; mature, seedling, fruitless, dead. |
| ✅ | PLT-000069 | Emmer wheat | 416 | 138 | 6 | emmer; mature, seedling, fruitless, dead. |
| ✅ | PLT-000070 | Bread wheat | 416 | 138 | 6 | breadwheat; mature, seedling, fruitless, dead. |
| ✅ | PLT-000071 | Durum wheat | 416 | 150 | 6 | durum; mature, seedling, fruitless, dead. |

[Editable Blender source](../../assets/blender/flora/Medicinal_Grains_Flora_007.blend) · [Runtime GLB](../../assets/runtime/flora/Medicinal_Grains_Flora_007.glb) · [Actual master and R0 sheet](../../assets/qa/medicinal_grains_flora_007_contact.jpg) · [R1/R2 actual GLB sheet](../../assets/qa/medicinal_grains_flora_007_lods.jpg) · [State visuals](../../assets/qa/medicinal_grains_flora_007_states.jpg) · [32px projection](../../assets/qa/medicinal_grains_flora_007_projected_small.jpg) · [Map atlas](../../assets/runtime/map_icons/Medicinal_Grains_Flora_007_map.png) · [Validation manifest](../../assets/qa/medicinal_grains_flora_007_manifest.json).

Original botanical forms: orange calendula, clustered valerian, drooping echinacea petals, fleshy aloe rosette, dense juniper needles, lobed mugwort, and four related wheat forms with distinct spine/awn widths. R0 196–768, R1 66–204, far six triangles. Actual Godot 60 meshes, unique primary geometry, zero degens, editable 80 source meshes and three packed textures. Near and state geometry unchanged after actual far calibration. No ecological behavior, safety claim or measured physical Android FPS.

## Batch 008: Cereal and field crop species

| Status | ID | Plant | R0 triangles | R1 | R2 | Visual distinctions |
|---|---|---|---:|---:|---:|---|
| ✅ | PLT-000072 | Barley | 440 | 94 | 6 | barley; mature, seedling, fruitless, dead. |
| ✅ | PLT-000073 | Rye | 440 | 94 | 6 | rye; mature, seedling, fruitless, dead. |
| ✅ | PLT-000074 | Oats | 560 | 128 | 6 | oats; mature, seedling, fruitless, dead. |
| ✅ | PLT-000075 | Rice | 560 | 128 | 6 | rice; mature, seedling, fruitless, dead. |
| ✅ | PLT-000076 | Millet | 284 | 64 | 6 | millet; mature, seedling, fruitless, dead. |
| ✅ | PLT-000077 | Sorghum | 736 | 158 | 6 | sorghum; mature, seedling, fruitless, dead. |
| ✅ | PLT-000078 | Maize | 334 | 166 | 6 | maize; mature, seedling, fruitless, dead. |
| ✅ | PLT-000079 | Quinoa | 744 | 228 | 6 | quinoa; mature, seedling, fruitless, dead. |
| ✅ | PLT-000080 | Buckwheat | 732 | 200 | 6 | buckwheat; mature, seedling, fruitless, dead. |
| ✅ | PLT-000081 | Teff | 560 | 128 | 6 | teff; mature, seedling, fruitless, dead. |

[Editable Blender source](../../assets/blender/flora/Cereal_Field_Flora_008.blend) · [Runtime GLB](../../assets/runtime/flora/Cereal_Field_Flora_008.glb) · [Actual master and R0 sheet](../../assets/qa/cereal_field_flora_008_contact.jpg) · [R1/R2 actual GLB sheet](../../assets/qa/cereal_field_flora_008_lods.jpg) · [State visuals](../../assets/qa/cereal_field_flora_008_states.jpg) · [32px projection](../../assets/qa/cereal_field_flora_008_projected_small.jpg) · [Map atlas](../../assets/runtime/map_icons/Cereal_Field_Flora_008_map.png) · [Validation manifest](../../assets/qa/cereal_field_flora_008_manifest.json).

Original botanical field crop forms: elongated barley and rye heads, branched oat and teff panicles, drooping rice, compact millet head, dense red-brown sorghum cluster, maize cob and tassel, quinoa and white buckwheat flowers. R0 284–744, R1 64–228, far six triangles. Actual Godot 60 meshes, unique primary geometry, zero degens, editable 80 source meshes and three packed textures. Near and state geometry unchanged after actual far calibration. No ecological behavior, safety claim or measured physical Android FPS.

## Batch 009: Amaranth and legume crops

| Status | ID | Plant | R0 triangles | R1 | R2 | Visual distinctions |
|---|---|---|---:|---:|---:|---|
| ✅ | PLT-000082 | Amaranth grain | 438 | 156 | 6 | amaranth; mature, seedling, fruitless, dead. |
| ✅ | PLT-000083 | Lentil | 720 | 198 | 6 | lentil; mature, seedling, fruitless, dead. |
| ✅ | PLT-000084 | Chickpea | 720 | 198 | 6 | chickpea; mature, seedling, fruitless, dead. |
| ✅ | PLT-000085 | Pea | 504 | 124 | 6 | pea; mature, seedling, fruitless, dead. |
| ✅ | PLT-000086 | Fava bean | 516 | 164 | 6 | fava; mature, seedling, fruitless, dead. |
| ✅ | PLT-000087 | Soybean | 444 | 176 | 6 | soy; mature, seedling, fruitless, dead. |
| ✅ | PLT-000088 | Kidney bean | 296 | 88 | 6 | kidney; mature, seedling, fruitless, dead. |
| ✅ | PLT-000089 | Black bean | 592 | 176 | 6 | blackbean; mature, seedling, fruitless, dead. |
| ✅ | PLT-000090 | Mung bean | 444 | 176 | 6 | mung; mature, seedling, fruitless, dead. |
| ✅ | PLT-000091 | Cowpea | 296 | 88 | 6 | cowpea; mature, seedling, fruitless, dead. |

[Editable Blender source](../../assets/blender/flora/Legume_Amaranth_Flora_009.blend) · [Runtime GLB](../../assets/runtime/flora/Legume_Amaranth_Flora_009.glb) · [Actual master and R0 sheet](../../assets/qa/legume_amaranth_flora_009_contact.jpg) · [R1/R2 actual GLB sheet](../../assets/qa/legume_amaranth_flora_009_lods.jpg) · [State visuals](../../assets/qa/legume_amaranth_flora_009_states.jpg) · [32px projection](../../assets/qa/legume_amaranth_flora_009_projected_small.jpg) · [Map atlas](../../assets/runtime/map_icons/Legume_Amaranth_Flora_009_map.png) · [Validation manifest](../../assets/qa/legume_amaranth_flora_009_manifest.json).

Original botanical crop forms: dense amaranth panicle, paired lentil/chickpea leaflets and different pods, pea tendrils, upright fava, trifoliate soy and bean variants with different pods, upright mung and trailing cowpea. R0 296–720, R1 88–198, far six triangles. Actual Godot 60 meshes, unique primary geometry, zero degens, editable 80 source meshes and three packed textures. Near and state geometry unchanged after actual far calibration. No ecological behavior, safety claim or measured physical Android FPS.

## Batch 010: Root crops and pulses

| Status | ID | Plant | R0 triangles | R1 | R2 | Visual distinctions |
|---|---|---|---:|---:|---:|---|
| ✅ | PLT-000092 | Pigeon pea | 736 | 188 | 6 | pigeonpea; mature, seedling, fruitless, dead. |
| ✅ | PLT-000093 | Peanut | 424 | 222 | 6 | peanut; mature, seedling, fruitless, dead. |
| ✅ | PLT-000094 | Potato | 568 | 172 | 6 | potato; mature, seedling, fruitless, dead. |
| ✅ | PLT-000095 | Sweet potato | 540 | 168 | 6 | sweetpotato; mature, seedling, fruitless, dead. |
| ✅ | PLT-000096 | Cassava | 656 | 138 | 6 | cassava; mature, seedling, fruitless, dead. |
| ✅ | PLT-000097 | Yam | 472 | 114 | 6 | yam; mature, seedling, fruitless, dead. |
| ✅ | PLT-000098 | Carrot | 760 | 150 | 6 | carrot; mature, seedling, fruitless, dead. |
| ✅ | PLT-000099 | Turnip | 168 | 64 | 6 | turnip; mature, seedling, fruitless, dead. |
| ✅ | PLT-000100 | Beetroot | 168 | 64 | 6 | beet; mature, seedling, fruitless, dead. |
| ✅ | PLT-000101 | Parsnip | 820 | 150 | 6 | parsnip; mature, seedling, fruitless, dead. |

[Editable Blender source](../../assets/blender/flora/Roots_And_Pulses_Flora_010.blend) · [Runtime GLB](../../assets/runtime/flora/Roots_And_Pulses_Flora_010.glb) · [Actual master and R0 sheet](../../assets/qa/roots_and_pulses_flora_010_contact.jpg) · [R1/R2 actual GLB sheet](../../assets/qa/roots_and_pulses_flora_010_lods.jpg) · [State visuals](../../assets/qa/roots_and_pulses_flora_010_states.jpg) · [32px projection](../../assets/qa/roots_and_pulses_flora_010_projected_small.jpg) · [Map atlas](../../assets/runtime/map_icons/Roots_And_Pulses_Flora_010_map.png) · [Validation manifest](../../assets/qa/roots_and_pulses_flora_010_manifest.json).

Original crop forms: upright pigeon pea, low peanut and flowering potato, broad creeping sweet-potato vine, distinct palmate cassava, climbing yam, lacy carrot, broad turnip, red-petiole beet and pinnate parsnip. R0 168–820, R1 64–222, far six triangles. Actual Godot 60 meshes, unique primary geometry, zero degens, editable 80 source meshes and three packed textures. Near and state geometry unchanged after actual far calibration. No ecological behavior, safety claim or measured physical Android FPS.

## Batch 011: Vegetable garden

| Status | ID | Plant | R0 triangles | R1 | R2 | Visual distinctions |
|---|---|---|---:|---:|---:|---|
| ✅ | PLT-000102 | Radish | 480 | 192 | 6 | radish; mature, seedling, fruitless, dead. |
| ✅ | PLT-000103 | Onion | 288 | 120 | 6 | onion; mature, seedling, fruitless, dead. |
| ✅ | PLT-000104 | Garlic | 230 | 130 | 6 | garlic; mature, seedling, fruitless, dead. |
| ✅ | PLT-000105 | Leek | 172 | 68 | 6 | leek; mature, seedling, fruitless, dead. |
| ✅ | PLT-000106 | Cabbage | 638 | 180 | 6 | cabbage; mature, seedling, fruitless, dead. |
| ✅ | PLT-000107 | Kale | 596 | 194 | 6 | kale; mature, seedling, fruitless, dead. |
| ✅ | PLT-000108 | Lettuce | 408 | 132 | 6 | lettuce; mature, seedling, fruitless, dead. |
| ✅ | PLT-000109 | Cucumber | 792 | 284 | 6 | cucumber; mature, seedling, fruitless, dead. |
| ✅ | PLT-000110 | Pumpkin | 876 | 298 | 6 | pumpkin; mature, seedling, fruitless, dead. |
| ✅ | PLT-000111 | Squash | 798 | 284 | 6 | squash; mature, seedling, fruitless, dead. |

[Editable Blender source](../../assets/blender/flora/Vegetable_Garden_Flora_011.blend) · [Runtime GLB](../../assets/runtime/flora/Vegetable_Garden_Flora_011.glb) · [Actual master and R0 sheet](../../assets/qa/vegetable_garden_flora_011_contact.jpg) · [R1/R2 actual GLB sheet](../../assets/qa/vegetable_garden_flora_011_lods.jpg) · [State visuals](../../assets/qa/vegetable_garden_flora_011_states.jpg) · [32px projection](../../assets/qa/vegetable_garden_flora_011_projected_small.jpg) · [Map atlas](../../assets/runtime/map_icons/Vegetable_Garden_Flora_011_map.png) · [Validation manifest](../../assets/qa/vegetable_garden_flora_011_manifest.json).

Original crop forms: low radish leaf rosette, onion tubes, garlic blades and scape, leek fan, layered closed cabbage and ruffled kale, loose-leaf lettuce, crawling cucumber/pumpkin and higher bush squash. R0 172–876, R1 68–298, far six triangles. Actual Godot 60 meshes, unique primary geometry, zero degens, editable 80 source meshes and three packed textures. Near and state geometry unchanged after actual far calibration. No ecological behavior, safety claim or measured physical Android FPS.

## Batch 012: Orchard and garden

| Status | ID | Plant | R0 triangles | R1 | R2 | Visual distinctions |
|---|---|---|---:|---:|---:|---|
| ✅ | PLT-000112 | Tomato | 832 | 282 | 6 | tomato; mature, seedling, fruitless, dead. |
| ✅ | PLT-000113 | Eggplant | 540 | 212 | 6 | eggplant; mature, seedling, fruitless, dead. |
| ✅ | PLT-000114 | Okra | 778 | 242 | 6 | okra; mature, seedling, fruitless, dead. |
| ✅ | PLT-000115 | Spinach | 384 | 200 | 6 | spinach; mature, seedling, fruitless, dead. |
| ✅ | PLT-000116 | Apple tree | 660 | 206 | 6 | orchard_apple; mature, seedling, fruitless, dead. |
| ✅ | PLT-000117 | Pear tree | 700 | 274 | 6 | orchard_pear; mature, seedling, fruitless, dead. |
| ✅ | PLT-000118 | Peach | 660 | 206 | 6 | peach; mature, seedling, fruitless, dead. |
| ✅ | PLT-000119 | Plum | 788 | 270 | 6 | plum; mature, seedling, fruitless, dead. |
| ✅ | PLT-000120 | Apricot | 824 | 270 | 6 | apricot; mature, seedling, fruitless, dead. |
| ✅ | PLT-000121 | Cherry | 700 | 274 | 6 | cherry; mature, seedling, fruitless, dead. |

[Editable Blender source](../../assets/blender/flora/Orchard_And_Vegetable_Flora_012.blend) · [Runtime GLB](../../assets/runtime/flora/Orchard_And_Vegetable_Flora_012.glb) · [Actual master and R0 sheet](../../assets/qa/orchard_and_vegetable_flora_012_contact.jpg) · [R1/R2 actual GLB sheet](../../assets/qa/orchard_and_vegetable_flora_012_lods.jpg) · [State visuals](../../assets/qa/orchard_and_vegetable_flora_012_states.jpg) · [32px projection](../../assets/qa/orchard_and_vegetable_flora_012_projected_small.jpg) · [Map atlas](../../assets/runtime/map_icons/Orchard_And_Vegetable_Flora_012_map.png) · [Validation manifest](../../assets/qa/orchard_and_vegetable_flora_012_manifest.json).

Original crop forms: fruiting tomato and eggplant, tall palmate okra, spinach rosette, pruned cultivated apple and pear, open-vase peach, rounded plum, fuller apricot and tall cherry. R0 384–832, R1 200–282, far six triangles. District geometry is deliberately simplified for small projected sizes; no claim of device-tested transitions. Actual Godot 60 meshes, unique primary geometry, zero degens, editable 80 source meshes and three packed textures. Near and state geometry unchanged after actual far calibration. No ecological behavior, safety claim or measured physical Android FPS.

## Batch 013: Mediterranean and tropical crops

| Status | ID | Plant | R0 triangles | R1 | R2 | Visual distinctions |
|---|---|---|---:|---:|---:|---|
| ✅ | PLT-000122 | Olive tree | 668 | 212 | 6 | olive; mature, seedling, fruitless, dead. |
| ✅ | PLT-000123 | Date palm | 816 | 184 | 6 | date_palm; mature, seedling, fruitless, dead. |
| ✅ | PLT-000124 | Banana plant | 492 | 148 | 6 | banana; mature, seedling, fruitless, dead. |
| ✅ | PLT-000125 | Orange | 788 | 270 | 6 | orange; mature, seedling, fruitless, dead. |
| ✅ | PLT-000126 | Lemon | 788 | 270 | 6 | lemon; mature, seedling, fruitless, dead. |
| ✅ | PLT-000127 | Lime | 652 | 200 | 6 | lime; mature, seedling, fruitless, dead. |
| ✅ | PLT-000128 | Grapevine | 808 | 212 | 6 | grapevine; mature, seedling, fruitless, dead. |
| ✅ | PLT-000129 | Pomegranate | 780 | 264 | 6 | pomegranate; mature, seedling, fruitless, dead. |
| ✅ | PLT-000130 | Mango | 664 | 274 | 6 | orchard_mango; mature, seedling, fruitless, dead. |
| ✅ | PLT-000131 | Pineapple | 424 | 180 | 6 | pineapple; mature, seedling, fruitless, dead. |

[Editable Blender source](../../assets/blender/flora/Mediterranean_Tropical_Flora_013.blend) · [Runtime GLB](../../assets/runtime/flora/Mediterranean_Tropical_Flora_013.glb) · [Actual master and R0 sheet](../../assets/qa/mediterranean_tropical_flora_013_contact.jpg) · [R1/R2 actual GLB sheet](../../assets/qa/mediterranean_tropical_flora_013_lods.jpg) · [State visuals](../../assets/qa/mediterranean_tropical_flora_013_states.jpg) · [32px projection](../../assets/qa/mediterranean_tropical_flora_013_projected_small.jpg) · [Map atlas](../../assets/runtime/map_icons/Mediterranean_Tropical_Flora_013_map.png) · [Validation manifest](../../assets/qa/mediterranean_tropical_flora_013_manifest.json).

Original crop forms: gnarled silver-leaved olive, tall pinnate date palm, broad banana with curved fruit clusters, distinct orange, lemon and compact lime, supported grapevine, lower multi-stem pomegranate, cultivated mango, fruiting pineapple rosette. R0 424–816, R1 148–274, six-triangle far. Horizontal far canopy plane adjusted to actual crown rather than trunk center; no measured device transition/FPS. Actual Godot 60 meshes, unique primary geometry, zero degens, editable 80 source meshes and three packed textures. Near and state geometry unchanged after actual far calibration. No ecological behavior, safety claim or measured physical Android FPS.

## Batch 014: plantation and fiber crops

| Status | ID | Plant | R0 triangles | R1 | R2 | Visual distinctions |
|---|---|---|---:|---:|---:|---|
| ✅ | PLT-000132 | Cacao tree | 660 | 298 | 6 | cacao_tree; mature, seedling, fruitless, dead. |
| ✅ | PLT-000133 | Coffee shrub | 860 | 208 | 6 | coffee_shrub; mature, seedling, fruitless, dead. |
| ✅ | PLT-000134 | Tea shrub | 340 | 128 | 6 | tea_shrub; mature, seedling, fruitless, dead. |
| ✅ | PLT-000135 | Sugarcane | 600 | 132 | 6 | sugarcane; mature, seedling, fruitless, dead. |
| ✅ | PLT-000136 | Sugar beet | 250 | 122 | 6 | sugar_beet_rosette; mature, seedling, fruitless, dead. |
| ✅ | PLT-000137 | Flax | 784 | 296 | 6 | flax_blue_flower; mature, seedling, fruitless, dead. |
| ✅ | PLT-000138 | Hemp | 684 | 220 | 6 | hemp_palmate; mature, seedling, fruitless, dead. |
| ✅ | PLT-000139 | Cotton | 816 | 228 | 6 | cotton_white_boll; mature, seedling, fruitless, dead. |
| ✅ | PLT-000140 | Jute | 600 | 192 | 6 | jute_straight_stem; mature, seedling, fruitless, dead. |
| ✅ | PLT-000141 | Sisal | 224 | 96 | 6 | sisal_sword_rosette; mature, seedling, fruitless, dead. |

[Editable Blender source](../../assets/blender/flora/Plantation_Fiber_Flora_014.blend) · [Runtime GLB](../../assets/runtime/flora/Plantation_Fiber_Flora_014.glb) · [Actual master and R0 sheet](../../assets/qa/plantation_fiber_flora_014_contact.jpg) · [R1/R2 actual GLB sheet](../../assets/qa/plantation_fiber_flora_014_lods.jpg) · [State visuals](../../assets/qa/plantation_fiber_flora_014_states.jpg) · [32px projection](../../assets/qa/plantation_fiber_flora_014_projected_small.jpg) · [Map atlas](../../assets/runtime/map_icons/Plantation_Fiber_Flora_014_map.png) · [Validation manifest](../../assets/qa/plantation_fiber_flora_014_manifest.json).

Original plantation and fiber crop forms. R0 224–860, R1 96–298, six-triangle masked far. Actual Godot 60 meshes, unique primary geometry, zero degens, editable 80 source meshes and three packed textures. No ecological behavior or measured physical Android FPS.

## Batch 015: fiber crops and woodland timber species

| Status | ID | Plant | R0 triangles | R1 | R2 | Visual distinctions |
|---|---|---|---:|---:|---:|---|
| ✅ | PLT-000142 | Ramie | 340 | 114 | 6 | ramie; mature, seedling, fruitless, dead. |
| ✅ | PLT-000143 | Kenaf | 810 | 192 | 6 | kenaf; mature, seedling, fruitless, dead. |
| ✅ | PLT-000144 | Abaca | 376 | 62 | 6 | abaca; mature, seedling, fruitless, dead. |
| ✅ | PLT-000147 | Birch | 732 | 152 | 6 | birch; mature, seedling, fruitless, dead. |
| ✅ | PLT-000149 | Maple | 638 | 196 | 6 | maple; mature, seedling, fruitless, dead. |
| ✅ | PLT-000150 | Ash | 638 | 196 | 6 | ash; mature, seedling, fruitless, dead. |
| ✅ | PLT-000151 | Elm | 638 | 196 | 6 | elm; mature, seedling, fruitless, dead. |
| ✅ | PLT-000154 | Poplar | 780 | 176 | 6 | poplar; mature, seedling, fruitless, dead. |
| ✅ | PLT-000155 | Pine | 638 | 196 | 6 | scots_pine; mature, seedling, fruitless, dead. |
| ✅ | PLT-000156 | Spruce | 886 | 292 | 6 | spruce; mature, seedling, fruitless, dead. |

Shared visuals (not new primary assets): PLT-000145 Oak and PLT-000146 Acorn cup → PLT-000026 Acorn; PLT-000148 Beech → PLT-000028 Beechnut; PLT-000152 Willow → PLT-000055 Willow bark; PLT-000153 Hazel → PLT-000027 Hazelnut. Existing harvest IDs remain separate.

[Editable Blender source](../../assets/blender/flora/Fiber_Woodland_Flora_015.blend) · [Runtime GLB](../../assets/runtime/flora/Fiber_Woodland_Flora_015.glb) · [Actual master and R0 sheet](../../assets/qa/fiber_woodland_flora_015_contact.jpg) · [R1/R2 actual GLB sheet](../../assets/qa/fiber_woodland_flora_015_lods.jpg) · [State visuals](../../assets/qa/fiber_woodland_flora_015_states.jpg) · [32px projection](../../assets/qa/fiber_woodland_flora_015_projected_small.jpg) · [Map atlas](../../assets/runtime/map_icons/Fiber_Woodland_Flora_015_map.png) · [Validation manifest](../../assets/qa/fiber_woodland_flora_015_manifest.json).

Original fiber crop and woodland timber tree forms. R0 340–886, R1 62–292, six-triangle masked far. Actual Godot 60 meshes, unique primary geometry, zero degens, editable 80 source meshes and three packed textures. No ecological behavior or measured physical Android FPS.

## Batch 016: timber trees, bamboo and rattan palm

| Status | ID | Plant | R0 triangles | R1 | R2 | Visual distinctions |
|---|---|---|---:|---:|---:|---|
| ✅ | PLT-000157 | Fir | 874 | 274 | 6 | fir; mature, seedling, fruitless, dead. |
| ✅ | PLT-000158 | Cedar | 788 | 230 | 6 | cedar; mature, seedling, fruitless, dead. |
| ✅ | PLT-000159 | Larch | 788 | 230 | 6 | larch; mature, seedling, fruitless, dead. |
| ✅ | PLT-000161 | Teak | 732 | 152 | 6 | teak; mature, seedling, fruitless, dead. |
| ✅ | PLT-000162 | Mahogany | 690 | 196 | 6 | mahogany; mature, seedling, fruitless, dead. |
| ✅ | PLT-000163 | Bamboo | 816 | 252 | 6 | bamboo; mature, seedling, fruitless, dead. |
| ✅ | PLT-000165 | Rubber tree | 732 | 152 | 6 | rubber; mature, seedling, fruitless, dead. |
| ✅ | PLT-000166 | Cork oak | 638 | 196 | 6 | cork_oak; mature, seedling, fruitless, dead. |
| ✅ | PLT-000168 | Rattan palm | 848 | 200 | 6 | rattan; mature, seedling, fruitless, dead. |
| ✅ | PLT-000169 | Ebony | 638 | 196 | 6 | ebony; mature, seedling, fruitless, dead. |

Shared visuals (not new primary assets): PLT-000160 Juniper wood → PLT-000066 Juniper berry; PLT-000164 Coconut palm and PLT-000167 generic palm → PLT-000035 Coconut. Existing harvest IDs remain separate.

[Editable Blender source](../../assets/blender/flora/Timber_Palm_Flora_016.blend) · [Runtime GLB](../../assets/runtime/flora/Timber_Palm_Flora_016.glb) · [Actual master and R0 sheet](../../assets/qa/timber_palm_flora_016_contact.jpg) · [R1/R2 actual GLB sheet](../../assets/qa/timber_palm_flora_016_lods.jpg) · [State visuals](../../assets/qa/timber_palm_flora_016_states.jpg) · [32px projection](../../assets/qa/timber_palm_flora_016_projected_small.jpg) · [Map atlas](../../assets/runtime/map_icons/Timber_Palm_Flora_016_map.png) · [Validation manifest](../../assets/qa/timber_palm_flora_016_manifest.json).

Original timber species and palm/cane silhouettes. R0 638–874, R1 152–274, six-triangle masked far. Actual Godot 60 meshes, unique primary geometry, zero degens, editable 80 source meshes and three packed textures. No ecological behavior or measured physical Android FPS.


## Batch 017: sandalwood, wetlands and marine macroalgae

| Status | ID | Plant | R0 triangles | R1 | R2 | Visual distinctions |
|---|---|---|---:|---:|---:|---|
| ✅ | PLT-000170 | Sandalwood | 722 | 268 | 188 | sandalwood; mature, juvenile, postharvest, dead. |
| ✅ | PLT-000171 | Common reed | 710 | 264 | 160 | reed; mature, juvenile, postharvest, dead. |
| ✅ | PLT-000173 | Papyrus | 760 | 192 | 84 | papyrus; mature, juvenile, postharvest, dead. |
| ✅ | PLT-000174 | Bulrush | 500 | 192 | 176 | bulrush; mature, juvenile, postharvest, dead. |
| ✅ | PLT-000175 | Sedge | 460 | 240 | 144 | sedge; mature, juvenile, postharvest, dead. |
| ✅ | PLT-000176 | Water lily | 436 | 114 | 83 | water_lily; mature, juvenile, postharvest, dead. |
| ✅ | PLT-000177 | Lotus | 436 | 114 | 83 | lotus; mature, juvenile, postharvest, dead. |
| ✅ | PLT-000178 | Kelp | 406 | 210 | 104 | kelp; mature, juvenile, postharvest, dead. |
| ✅ | PLT-000179 | Nori seaweed | 206 | 106 | 62 | nori; mature, juvenile, postharvest, dead. |
| ✅ | PLT-000180 | Dulse seaweed | 466 | 202 | 98 | dulse; mature, juvenile, postharvest, dead. |

Shared visual (not a new primary asset): PLT-000172 Cattail → PLT-000045 Cattail rhizome. Existing harvest IDs remain separate.

[Editable Blender source](../../assets/blender/flora/Wetland_Marine_Flora_017.blend) · [Runtime GLB](../../assets/runtime/flora/Wetland_Marine_Flora_017.glb) · [Actual master and R0 sheet](../../assets/qa/wetland_marine_flora_017_contact.jpg) · [R1/R2 actual GLB sheet](../../assets/qa/wetland_marine_flora_017_lods.jpg) · [Growth state sheet](../../assets/qa/wetland_marine_flora_017_states.jpg) · [32px projection](../../assets/qa/wetland_marine_flora_017_projected_small.jpg) · [Map atlas](../../assets/runtime/map_icons/Wetland_Marine_Flora_017_map.png) · [Validation manifest](../../assets/qa/wetland_marine_flora_017_manifest.json).

Original sandalwood, distinct wetland culms/tussocks, floating lily versus raised lotus pads and three different marine algae silhouettes. Actual Godot 60 meshes, unique primary geometry, zero degenerates, editable 70 source meshes, two packed textures. Far geometry (not billboard), no ecology simulation or measured physical Android FPS.


## Batch 018: aquatic biomass, wetland herbs and woodland trees

| Status | ID | Plant | R0 triangles | R1 | R2 | Visual distinctions |
|---|---|---|---:|---:|---:|---|
| ✅ | PLT-000181 | Sea lettuce | 260 | 116 | 68 | sea_lettuce; mature, juvenile, postharvest, dead. |
| ✅ | PLT-000182 | Sargassum | 740 | 284 | 122 | sargassum; mature, juvenile, postharvest, dead. |
| ✅ | PLT-000183 | Water chestnut corms | 368 | 168 | 112 | water_chestnut; mature, juvenile, postharvest, dead. |
| ✅ | PLT-000185 | Duckweed biomass | 512 | 300 | 180 | duckweed; mature, juvenile, postharvest, dead. |
| ✅ | PLT-000186 | Azolla biomass | 96 | 60 | 36 | azolla; mature, juvenile, postharvest, dead. |
| ✅ | PLT-000187 | Marsh mallow roots | 776 | 236 | 156 | marsh_mallow; mature, juvenile, postharvest, dead. |
| ✅ | PLT-000188 | Marsh marigold seeds | 318 | 164 | 93 | marsh_marigold; mature, juvenile, postharvest, dead. |
| ✅ | PLT-000189 | Pickerelweed seeds | 428 | 182 | 126 | pickerelweed; mature, juvenile, postharvest, dead. |
| ✅ | PLT-000190 | Acacia | 722 | 268 | 188 | acacia; mature, juvenile, postharvest, dead. |
| ✅ | PLT-000192 | Eucalyptus | 722 | 268 | 188 | eucalyptus; mature, juvenile, postharvest, dead. |

Shared visuals (not new primary assets): PLT-000184 Watercress leaves → PLT-000048 Watercress; PLT-000191 Baobab tree → PLT-000017 Baobab fruit. Existing harvest IDs stay separate; new baobab/acacia/eucalyptus resource IDs remain pending.

[Editable Blender source](../../assets/blender/flora/Aquatic_Woodland_Flora_018.blend) · [Runtime GLB](../../assets/runtime/flora/Aquatic_Woodland_Flora_018.glb) · [Actual master and R0 sheet](../../assets/qa/aquatic_woodland_flora_018_contact.jpg) · [R1/R2 actual GLB sheet](../../assets/qa/aquatic_woodland_flora_018_lods.jpg) · [Growth state sheet](../../assets/qa/aquatic_woodland_flora_018_states.jpg) · [32px projection](../../assets/qa/aquatic_woodland_flora_018_projected_small.jpg) · [Map atlas](../../assets/runtime/map_icons/Aquatic_Woodland_Flora_018_map.png) · [Validation manifest](../../assets/qa/aquatic_woodland_flora_018_manifest.json).

Original sea lettuce and Sargassum macroalgae, water chestnut culms, submeter duckweed and Azolla patches, three distinct flowering wetland herbs, umbrella Acacia and pale-trunk Eucalyptus. Actual Godot 60 meshes, unique primary geometry, zero degenerates, editable 70 source meshes, two packed textures. Far geometry with masked tree foliage and flat Azolla micro-frond patches (not camera-facing billboards), no ecology simulation or measured physical Android FPS.


## Batch 019: forest, coastal and ornamental trees

| Status | ID | Plant | R0 triangles | R1 | R2 | Visual distinctions |
|---|---|---|---:|---:|---:|---|
| ✅ | PLT-000193 | Sequoia | 872 | 250 | 180 | giant_sequoia; mature, juvenile, postharvest, dead. |
| ✅ | PLT-000194 | Redwood | 812 | 226 | 156 | coast_redwood; mature, juvenile, postharvest, dead. |
| ✅ | PLT-000195 | Mangrove red | 776 | 244 | 184 | red_mangrove; mature, juvenile, postharvest, dead. |
| ✅ | PLT-000196 | Mangrove black | 740 | 224 | 200 | black_mangrove; mature, juvenile, postharvest, dead. |
| ✅ | PLT-000197 | Alder | 636 | 284 | 160 | alder; mature, juvenile, postharvest, dead. |
| ✅ | PLT-000198 | Aspen | 636 | 284 | 160 | aspen; mature, juvenile, postharvest, dead. |
| ✅ | PLT-000199 | Sycamore | 696 | 236 | 184 | sycamore; mature, juvenile, postharvest, dead. |
| ✅ | PLT-000200 | Ginkgo | 636 | 284 | 160 | ginkgo; mature, juvenile, postharvest, dead. |
| ✅ | PLT-000201 | Jacaranda | 636 | 284 | 160 | jacaranda; mature, juvenile, postharvest, dead. |
| ✅ | PLT-000202 | Neem | 636 | 284 | 160 | neem; mature, juvenile, postharvest, dead. |

No new shared visual aliases. All ten resource IDs pending source registry mapping; do not invent. Sequoia and redwood treated as distinct giant sequoia and coast redwood common-name representative visuals, exact taxa pending.

[Editable Blender source](../../assets/blender/flora/Forest_Coastal_Ornamental_Flora_019.blend) · [Runtime GLB](../../assets/runtime/flora/Forest_Coastal_Ornamental_Flora_019.glb) · [Actual master and R0 sheet](../../assets/qa/forest_coastal_ornamental_flora_019_contact.jpg) · [R1/R2 actual GLB sheet](../../assets/qa/forest_coastal_ornamental_flora_019_lods.jpg) · [Growth state sheet](../../assets/qa/forest_coastal_ornamental_flora_019_states.jpg) · [32px projection](../../assets/qa/forest_coastal_ornamental_flora_019_projected_small.jpg) · [Map atlas](../../assets/runtime/map_icons/Forest_Coastal_Ornamental_Flora_019_map.png) · [Validation manifest](../../assets/qa/forest_coastal_ornamental_flora_019_manifest.json).

Original forest/coastal/ornamental trees with distinct architectures, leaf/flower textures and bark atlas. Actual Godot 60 meshes, ten unique primary geometries, zero degenerates, editable 70 source meshes, two packed textures. Far geometry reduced with species-specific masked world-space canopy sprays (not camera-facing billboards), no ecology simulation or measured physical Android FPS.


## Batch 020: tropical trees, arid succulents and shrubs

| Status | ID | Plant | R0 triangles | R1 | R2 | Visual distinctions |
|---|---|---|---:|---:|---:|---|
| ✅ | PLT-000203 | Moringa | 632 | 276 | 152 | moringa; mature, juvenile, postharvest, dead. |
| ✅ | PLT-000206 | Avocado tree | 776 | 276 | 152 | avocado; mature, juvenile, postharvest, dead. |
| ✅ | PLT-000208 | Papaya plant | 455 | 188 | 137 | papaya; mature, juvenile, postharvest, dead. |
| ✅ | PLT-000209 | Dragon fruit cactus | 392 | 148 | 90 | dragon_fruit; mature, juvenile, postharvest, dead. |
| ✅ | PLT-000211 | Saguaro cactus | 444 | 140 | 112 | saguaro; mature, juvenile, postharvest, dead. |
| ✅ | PLT-000212 | Agave | 528 | 224 | 140 | agave; mature, juvenile, postharvest, dead. |
| ✅ | PLT-000217 | Gorse | 700 | 248 | 186 | gorse; mature, juvenile, postharvest, dead. |
| ✅ | PLT-000214 | Creosote bush | 686 | 248 | 186 | creosote; mature, juvenile, postharvest, dead. |
| ✅ | PLT-000215 | Sagebrush | 686 | 248 | 186 | sagebrush; mature, juvenile, postharvest, dead. |
| ✅ | PLT-000216 | Heather | 686 | 248 | 186 | heather; mature, juvenile, postharvest, dead. |

Shared visuals (not new primaries): PLT204 Breadfruit tree → PLT021, PLT205 Jackfruit tree → PLT022, PLT207 Guava tree → PLT023, PLT210 Prickly pear cactus → PLT025; PLT213 Aloe vera → PLT065. Existing harvest IDs remain separate; new output IDs remain pending.

[Editable Blender source](../../assets/blender/flora/Tropical_Arid_Shrub_Flora_020.blend) · [Runtime GLB](../../assets/runtime/flora/Tropical_Arid_Shrub_Flora_020.glb) · [Actual master and R0 sheet](../../assets/qa/tropical_arid_shrub_flora_020_contact.jpg) · [R1/R2 actual GLB sheet](../../assets/qa/tropical_arid_shrub_flora_020_lods.jpg) · [Growth state sheet](../../assets/qa/tropical_arid_shrub_flora_020_states.jpg) · [32px projection](../../assets/qa/tropical_arid_shrub_flora_020_projected_small.jpg) · [Map atlas](../../assets/runtime/map_icons/Tropical_Arid_Shrub_Flora_020_map.png) · [Validation manifest](../../assets/qa/tropical_arid_shrub_flora_020_manifest.json).

Original tropical woody plants, papaya, climbing and columnar cacti, thick succulent rosettes, dryland shrubs and heath plants with distinct exterior forms. Actual Godot 60 meshes, ten unique primary geometries, zero degenerates, editable 70 source meshes, two packed textures. Far geometry reduced with species-specific masked world-space tree/shrub foliage, closed cactus and succulent geometry (not camera-facing billboards), no ecology simulation or measured physical Android FPS.

## Batch 021: coastal shrub, spice vines, trees and herbs

| Status | ID | Plant | R0 triangles | R1 | R2 | Visual distinctions |
|---|---|---|---:|---:|---:|---|
| ✅ | PLT-000218 | Sea buckthorn | 700 | 248 | 168 | sea_buckthorn; mature, juvenile, postharvest, dead. |
| ✅ | PLT-000221 | Vanilla orchid | 576 | 212 | 112 | vanilla_orchid; mature, juvenile, postharvest, dead. |
| ✅ | PLT-000222 | Black pepper vine | 760 | 262 | 142 | black_pepper; mature, juvenile, postharvest, dead. |
| ✅ | PLT-000223 | Cinnamon tree | 750 | 276 | 188 | cinnamon; mature, juvenile, postharvest, dead. |
| ✅ | PLT-000224 | Clove tree | 730 | 276 | 188 | clove; mature, juvenile, postharvest, dead. |
| ✅ | PLT-000225 | Nutmeg tree | 730 | 276 | 188 | nutmeg; mature, juvenile, postharvest, dead. |
| ✅ | PLT-000226 | Cardamom | 668 | 282 | 162 | cardamom; mature, juvenile, postharvest, dead. |
| ✅ | PLT-000227 | Ginger | 812 | 258 | 172 | ginger; mature, juvenile, postharvest, dead. |
| ✅ | PLT-000228 | Turmeric | 548 | 222 | 142 | turmeric; mature, juvenile, postharvest, dead. |
| ✅ | PLT-000229 | Saffron crocus | 540 | 232 | 80 | saffron_crocus; mature, juvenile, postharvest, dead. |

Shared visuals (not new primaries): PLT219 Juniper shrub → PLT066 Juniper berry; PLT220 Blue agave → PLT212 Agave. Existing juniper_berry remains; new product mappings for browse/fiber/sap pending. Do not conflate distinct resource entries with visual aliases.

[Editable Blender source](../../assets/blender/flora/Spice_Coastal_Herb_Flora_021.blend) · [Runtime GLB](../../assets/runtime/flora/Spice_Coastal_Herb_Flora_021.glb) · [Actual master and R0 sheet](../../assets/qa/spice_coastal_herb_flora_021_contact.jpg) · [R1/R2 actual GLB sheet](../../assets/qa/spice_coastal_herb_flora_021_lods.jpg) · [Growth state sheet](../../assets/qa/spice_coastal_herb_flora_021_states.jpg) · [32px projection](../../assets/qa/spice_coastal_herb_flora_021_projected_small.jpg) · [Map atlas](../../assets/runtime/map_icons/Spice_Coastal_Herb_Flora_021_map.png) · [Validation manifest](../../assets/qa/spice_coastal_herb_flora_021_manifest.json).

Original coastal berry shrub, tropical climbing spice vines and woody spice trees, leaf-sheath herbs and saffron crocus with distinct botanical morphologies. Actual Godot 60 meshes, ten unique primary geometries, zero degenerates, editable 70 source meshes, two packed textures. Far geometry reduced with species-specific masked world-space woody foliage, real opaque vine/herb leaf/flower geometry (not camera-facing billboards), no ecology simulation or measured physical Android FPS.

## Batch 022: culinary herbs and cultivated vegetables

| Status | ID | Plant | R0 triangles | R1 | R2 | Visual distinctions |
|---|---|---|---:|---:|---:|---|
| ✅ | PLT-000230 | Basil | 842 | 250 | 154 | basil; mature, juvenile, postharvest, dead. |
| ✅ | PLT-000232 | Oregano | 806 | 218 | 146 | oregano; mature, juvenile, postharvest, dead. |
| ✅ | PLT-000233 | Coriander | 708 | 272 | 192 | coriander; mature, juvenile, postharvest, dead. |
| ✅ | PLT-000234 | Parsley | 552 | 248 | 96 | parsley; mature, juvenile, postharvest, dead. |
| ✅ | PLT-000235 | Dill | 708 | 272 | 192 | dill; mature, juvenile, postharvest, dead. |
| ✅ | PLT-000236 | Chili pepper | 764 | 168 | 148 | chili_pepper; mature, juvenile, postharvest, dead. |
| ✅ | PLT-000237 | Bell pepper | 816 | 180 | 148 | bell_pepper; mature, juvenile, postharvest, dead. |
| ✅ | PLT-000238 | Broccoli | 780 | 266 | 174 | broccoli; mature, juvenile, postharvest, dead. |
| ✅ | PLT-000239 | Cauliflower | 754 | 266 | 174 | cauliflower; mature, juvenile, postharvest, dead. |
| ✅ | PLT-000240 | Brussels sprouts | 582 | 248 | 176 | brussels_sprouts; mature, juvenile, postharvest, dead. |

Shared visual (not a new primary): PLT231 Mint → PLT056 Peppermint leaf. Existing peppermint_leaf remains; the new generic leaves product mapping pending. Distinct chili/bell and broccoli/cauliflower/Brussels cultivated harvest morphologies remain separate visuals.

[Editable Blender source](../../assets/blender/flora/Culinary_Herb_Vegetable_Flora_022.blend) · [Runtime GLB](../../assets/runtime/flora/Culinary_Herb_Vegetable_Flora_022.glb) · [Actual master and R0 sheet](../../assets/qa/culinary_herb_vegetable_flora_022_contact.jpg) · [R1/R2 actual GLB sheet](../../assets/qa/culinary_herb_vegetable_flora_022_lods.jpg) · [Growth state sheet](../../assets/qa/culinary_herb_vegetable_flora_022_states.jpg) · [32px projection](../../assets/qa/culinary_herb_vegetable_flora_022_projected_small.jpg) · [Map atlas](../../assets/runtime/map_icons/Culinary_Herb_Vegetable_Flora_022_map.png) · [Validation manifest](../../assets/qa/culinary_herb_vegetable_flora_022_manifest.json).

Original culinary herbs and distinct vegetable cultivar forms with true closed pepper fruit, flower head and axillary bud meshes. Actual Godot 60 meshes, ten unique primary geometries, zero degenerates, editable 70 source meshes, two packed textures. Far geometry reduced with species-specific masked fine herb foliage and actual opaque leaf/fruit/floret meshes (not camera-facing billboards), no ecology simulation or measured physical Android FPS.

## Batch 023: field crops, forage and vegetables

| Status | ID | Plant | R0 triangles | R1 | R2 | Visual distinctions |
|---|---|---|---:|---:|---:|---|
| ✅ | PLT-000241 | Asparagus | 634 | 186 | 183 | asparagus; mature, juvenile, postharvest, dead. |
| ✅ | PLT-000242 | Artichoke | 414 | 196 | 128 | artichoke; mature, juvenile, postharvest, dead. |
| ✅ | PLT-000243 | Celery | 592 | 280 | 104 | celery; mature, juvenile, postharvest, dead. |
| ✅ | PLT-000244 | Rhubarb | 320 | 145 | 108 | rhubarb; mature, juvenile, postharvest, dead. |
| ✅ | PLT-000245 | Triticale | 768 | 248 | 162 | triticale; mature, juvenile, postharvest, dead. |
| ✅ | PLT-000246 | Fonio | 612 | 220 | 126 | fonio; mature, juvenile, postharvest, dead. |
| ✅ | PLT-000247 | Alfalfa | 720 | 236 | 176 | alfalfa; mature, juvenile, postharvest, dead. |
| ✅ | PLT-000248 | Clover red | 834 | 292 | 180 | red_clover; mature, juvenile, postharvest, dead. |
| ✅ | PLT-000249 | Clover white | 776 | 292 | 180 | white_clover; mature, juvenile, postharvest, dead. |
| ✅ | PLT-000250 | Timothy grass | 492 | 168 | 126 | timothy_grass; mature, juvenile, postharvest, dead. |

No new shared visual aliases: PLT241–250 each a distinct above-grade botanical form. Triticale is a separately represented hybrid cereal, not a visual rename of rye or wheat. New product IDs pending source registry.

[Editable Blender source](../../assets/blender/flora/Field_Forage_Vegetable_Flora_023.blend) · [Runtime GLB](../../assets/runtime/flora/Field_Forage_Vegetable_Flora_023.glb) · [Actual master and R0 sheet](../../assets/qa/field_forage_vegetable_flora_023_contact.jpg) · [R1/R2 actual GLB sheet](../../assets/qa/field_forage_vegetable_flora_023_lods.jpg) · [Growth state sheet](../../assets/qa/field_forage_vegetable_flora_023_states.jpg) · [32px projection](../../assets/qa/field_forage_vegetable_flora_023_projected_small.jpg) · [Map atlas](../../assets/runtime/map_icons/Field_Forage_Vegetable_Flora_023_map.png) · [Validation manifest](../../assets/qa/field_forage_vegetable_flora_023_manifest.json).

Original field, forage and vegetable crop forms: real edible spears, artichoke bracts, celery stalks, red rhubarb petioles, cereal heads and clover florets. Actual Godot 60 meshes, ten unique primary geometries, zero degenerates, editable 70 source meshes, two packed textures. Far geometry reduced with fine asparagus/celery world-space foliage masks and real opaque leaf/spear/bud/ear/floret forms (not camera-facing billboards), no ecology simulation or measured physical Android FPS.

## Batch 024: energy crops and aquatic organisms

| Status | ID | Plant | R0 triangles | R1 | R2 | Visual distinctions |
|---|---|---|---:|---:|---:|---|
| ✅ | PLT-000251 | Ryegrass | 588 | 216 | 126 | ryegrass; mature, juvenile, postharvest, dead. |
| ✅ | PLT-000252 | Switchgrass | 762 | 252 | 126 | switchgrass; mature, juvenile, postharvest, dead. |
| ✅ | PLT-000253 | Miscanthus | 564 | 224 | 126 | miscanthus; mature, juvenile, postharvest, dead. |
| ✅ | PLT-000254 | Jatropha | 890 | 280 | 176 | jatropha; mature, juvenile, postharvest, dead. |
| ✅ | PLT-000256 | Eelgrass | 260 | 108 | 48 | eelgrass; mature, juvenile, postharvest, dead. |
| ✅ | PLT-000257 | Kelp giant | 860 | 276 | 172 | giant_kelp; mature, juvenile, postharvest, dead. |
| ✅ | PLT-000258 | Spirulina culture | 32 | 8 | 2 | spirulina_culture; mature, juvenile, postharvest, dead. |
| ✅ | PLT-000259 | Hornwort | 710 | 248 | 114 | hornwort; mature, juvenile, postharvest, dead. |
| ✅ | PLT-000260 | Water hyacinth | 622 | 256 | 188 | water_hyacinth; mature, juvenile, postharvest, dead. |
| ✅ | PLT-000262 | Taro | 328 | 150 | 112 | taro; mature, juvenile, postharvest, dead. |

Shared aliases (not new primaries): PLT255 Duckweed → PLT185 Duckweed biomass; PLT261 Water chestnut → PLT183 Water chestnut corms. Existing harvest IDs remain, new products pending. Giant kelp distinctly modeled as tall buoyancy-bulb-bearing forest stipes vs prior broad ribbon kelp. Cyanobacteria culture surface film only; no giant microbes.

[Editable Blender source](../../assets/blender/flora/Energy_Aquatic_Flora_024.blend) · [Runtime GLB](../../assets/runtime/flora/Energy_Aquatic_Flora_024.glb) · [Actual master and R0 sheet](../../assets/qa/energy_aquatic_flora_024_contact.jpg) · [R1/R2 actual GLB sheet](../../assets/qa/energy_aquatic_flora_024_lods.jpg) · [Growth state sheet](../../assets/qa/energy_aquatic_flora_024_states.jpg) · [32px projection](../../assets/qa/energy_aquatic_flora_024_projected_small.jpg) · [Map atlas](../../assets/runtime/map_icons/Energy_Aquatic_Flora_024_map.png) · [Validation manifest](../../assets/qa/energy_aquatic_flora_024_manifest.json).

Original grass panicles, toxic non-food Jatropha shrub, submerged eelgrass/giant kelp/hornwort, managed cyanobacteria surface concentration film, floating hyacinth and taro. Actual Godot 60 meshes, ten unique primary geometries, zero degenerates, editable 70 source meshes, two packed textures. Far geometry reduced with opaque grass/water-plant blades and seed/stipe anatomy, masked Miscanthus plumes and managed Spirulina film only (not camera-facing billboards), no ecology simulation or measured physical Android FPS.

## Batch 025: wetland, epiphytic and bryophyte plants

| Status | ID | Plant | R0 triangles | R1 | R2 | Visual distinctions |
|---|---|---|---:|---:|---:|---|
| ✅ | PLT-000263 | Wild rice | 690 | 220 | 126 | wild_rice; mature, juvenile, postharvest, dead. |
| ✅ | PLT-000264 | Pitcher plant | 508 | 244 | 132 | pitcher_plant; mature, juvenile, postharvest, dead. |
| ✅ | PLT-000265 | Venus flytrap | 602 | 208 | 126 | venus_flytrap; mature, juvenile, postharvest, dead. |
| ✅ | PLT-000266 | Sundew | 342 | 90 | 40 | sundew; mature, juvenile, postharvest, dead. |
| ✅ | PLT-000267 | Orchid epiphyte | 442 | 132 | 84 | orchid_epiphyte; mature, juvenile, postharvest, dead. |
| ✅ | PLT-000268 | Bromeliad | 346 | 134 | 70 | bromeliad; mature, juvenile, postharvest, dead. |
| ✅ | PLT-000269 | Air plant | 322 | 126 | 66 | air_plant; mature, juvenile, postharvest, dead. |
| ✅ | PLT-000270 | Moss cushion | 566 | 213 | 86 | moss_cushion; mature, juvenile, postharvest, dead. |
| ✅ | PLT-000271 | Sphagnum moss | 150 | 96 | 60 | sphagnum; mature, juvenile, postharvest, dead. |
| ✅ | PLT-000272 | Liverwort | 468 | 156 | 132 | liverwort; mature, juvenile, postharvest, dead. |

No new visual aliases: distinct wild rice Zizania-like form, named carnivorous trap morphologies, epiphytic orchid versus climbing vanilla, broad tank bromeliad vs narrow Tillandsia-like air plant, separate bryophyte colony forms. Product IDs pending source registry.

[Editable Blender source](../../assets/blender/flora/Wetland_Epiphyte_Bryophyte_Flora_025.blend) · [Runtime GLB](../../assets/runtime/flora/Wetland_Epiphyte_Bryophyte_Flora_025.glb) · [Actual master and R0 sheet](../../assets/qa/wetland_epiphyte_bryophyte_flora_025_contact.jpg) · [R1/R2 actual GLB sheet](../../assets/qa/wetland_epiphyte_bryophyte_flora_025_lods.jpg) · [Growth state sheet](../../assets/qa/wetland_epiphyte_bryophyte_flora_025_states.jpg) · [32px projection](../../assets/qa/wetland_epiphyte_bryophyte_flora_025_projected_small.jpg) · [Map atlas](../../assets/runtime/map_icons/Wetland_Epiphyte_Bryophyte_Flora_025_map.png) · [Validation manifest](../../assets/qa/wetland_epiphyte_bryophyte_flora_025_manifest.json).

Original wetland wild rice, three functional-looking static plant-trap morphologies, non-vanilla epiphytic orchid, tank bromeliad, narrow air plant, real-scale moss/Sphagnum/liverwort colonies. Actual Godot 60 meshes, ten unique primary geometries, zero degenerates, editable 70 source meshes, two packed textures. Far geometry reduced with actual opaque leaf, trap, blossom and colony surfaces plus Sphagnum small world-space capitula masks only (not camera-facing billboards), no ecology simulation or measured physical Android FPS.

## Batch 026: fern, tundra and Moonleaf plants

| Status | ID | Plant | R0 triangles | R1 | R2 | Visual distinctions |
|---|---|---|---:|---:|---:|---|
| ✅ | PLT-000273 | Fern bracken | 368 | 156 | 110 | bracken_fern; mature, juvenile, postharvest, dead. |
| ✅ | PLT-000274 | Tree fern | 492 | 192 | 138 | tree_fern; mature, juvenile, postharvest, dead. |
| ✅ | PLT-000275 | Horsetail | 808 | 290 | 152 | horsetail; mature, juvenile, postharvest, dead. |
| ✅ | PLT-000276 | Clubmoss | 622 | 132 | 94 | clubmoss; mature, juvenile, postharvest, dead. |
| ✅ | PLT-000277 | Arctic willow | 686 | 272 | 150 | arctic_willow; mature, juvenile, postharvest, dead. |
| ✅ | PLT-000278 | Dwarf birch | 686 | 272 | 150 | dwarf_birch; mature, juvenile, postharvest, dead. |
| ✅ | PLT-000279 | Arctic poppy | 402 | 212 | 82 | arctic_poppy; mature, juvenile, postharvest, dead. |
| ✅ | PLT-000280 | Snow grass | 352 | 148 | 78 | snow_grass; mature, juvenile, postharvest, dead. |
| ✅ | PLT-000281 | Edelweiss | 564 | 232 | 88 | edelweiss; mature, juvenile, postharvest, dead. |
| ✅ | PLT-000282 | Moonleaf shrub | 686 | 272 | 150 | moonleaf_shrub; mature, juvenile, postharvest, dead. |

No new visual aliases: truly distinct bracken/tree fern fronds, horsetail joints, clubmoss, prostrate Arctic willow and dwarf birch shrubs vs prior mature trees, native alpine blooms, fictional Moonleaf. Product IDs pending source registry.

[Editable Blender source](../../assets/blender/flora/Fern_Tundra_Moonleaf_Flora_026.blend) · [Runtime GLB](../../assets/runtime/flora/Fern_Tundra_Moonleaf_Flora_026.glb) · [Actual master and R0 sheet](../../assets/qa/fern_tundra_moonleaf_flora_026_contact.jpg) · [R1/R2 actual GLB sheet](../../assets/qa/fern_tundra_moonleaf_flora_026_lods.jpg) · [Growth state sheet](../../assets/qa/fern_tundra_moonleaf_flora_026_states.jpg) · [32px projection](../../assets/qa/fern_tundra_moonleaf_flora_026_projected_small.jpg) · [Map atlas](../../assets/runtime/map_icons/Fern_Tundra_Moonleaf_Flora_026_map.png) · [Validation manifest](../../assets/qa/fern_tundra_moonleaf_flora_026_manifest.json).

Original fern and spore-bearing species, tundra dwarf shrubby forms and alpine flowers, and fictional silver-blue Moonleaf foliage (visual only). Actual Godot 60 meshes, ten unique primary geometries, zero degenerates, editable 70 source meshes, two packed textures. Far geometry reduced with actual opaque stems, frond rachis and alpine floral anatomy; masked world-space fern pinnae and shrub leaves (not camera-facing billboards), no ecology simulation or measured physical Android FPS.

## Batch 027: final fictional biome botanical profiles

| Status | ID | Plant | R0 triangles | R1 | R2 | Visual distinctions |
|---|---|---|---:|---:|---:|---|
| ✅ | PLT-000283 | Ironroot tree | 696 | 246 | 156 | ironroot_tree; mature, juvenile, postharvest, dead. |
| ✅ | PLT-000284 | Mistcap reed | 636 | 234 | 150 | mistcap_reed; mature, juvenile, postharvest, dead. |
| ✅ | PLT-000285 | Starglass cactus | 506 | 136 | 72 | starglass_cactus; mature, juvenile, postharvest, dead. |
| ✅ | PLT-000286 | Glowfern | 306 | 156 | 88 | glowfern; mature, juvenile, postharvest, dead. |
| ✅ | PLT-000287 | Stormbark cedar | 636 | 222 | 132 | stormbark_cedar; mature, juvenile, postharvest, dead. |
| ✅ | PLT-000288 | Deepwater ribbonweed | 336 | 108 | 48 | deepwater_ribbonweed; mature, juvenile, postharvest, dead. |
| ✅ | PLT-000289 | Amberfruit vine | 624 | 196 | 140 | amberfruit_vine; mature, juvenile, postharvest, dead. |
| ✅ | PLT-000290 | Ashflower bush | 752 | 232 | 146 | ashflower_bush; mature, juvenile, postharvest, dead. |
| ✅ | PLT-000291 | Frostsilk grass | 432 | 200 | 100 | frostsilk_grass; mature, juvenile, postharvest, dead. |
| ✅ | PLT-000292 | Skyvine | 624 | 196 | 140 | skyvine; mature, juvenile, postharvest, dead. |
| ✅ | PLT-000293 | Duskberry shrub | 800 | 240 | 154 | duskberry_shrub; mature, juvenile, postharvest, dead. |

No new visual aliases. Final PLT283–293 complete source botanical profile coverage 293 (271 unique primary assets plus 22 shared visual aliases cumulative). Fictional canon traits interpreted visually only, all product IDs pending.

[Editable Blender source](../../assets/blender/flora/Fictional_Biome_Flora_027.blend) · [Runtime GLB](../../assets/runtime/flora/Fictional_Biome_Flora_027.glb) · [Actual master and R0 sheet](../../assets/qa/fictional_biome_flora_027_contact.jpg) · [R1/R2 actual GLB sheet](../../assets/qa/fictional_biome_flora_027_lods.jpg) · [Growth state sheet](../../assets/qa/fictional_biome_flora_027_states.jpg) · [32px projection](../../assets/qa/fictional_biome_flora_027_projected_small.jpg) · [Glowfern dark render](../../assets/qa/fictional_biome_flora_027_glowfern_dark.jpg) · [Map atlas](../../assets/runtime/map_icons/Fictional_Biome_Flora_027_map.png) · [Validation manifest](../../assets/qa/fictional_biome_flora_027_manifest.json).

Original fictional tree, reed, cactus, fern, aquatic ribbon, vine, shrub and grass forms. Actual Godot 66 meshes, eleven unique primary geometries, zero degenerates, editable 77 source meshes, three packed textures (two shared materials). Far geometry uses actual opaque anatomy and masked world-space foliage/plumes, isolated faint Glowfern emission texture (not camera-facing billboards), no ecology simulation or measured physical Android FPS.
