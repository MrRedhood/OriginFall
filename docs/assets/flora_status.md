# OriginFall — Verified botanical exterior assets

**Verified flora primaries: 10.** Source profiles PLT-000001–000010 from the botanical catalog (blob 0fdc1e4257db5b5e72108b595c32b13d5cc95318), mapped to existing resource IDs. These are representative common-name visual archetypes; taxonomy/stat calibration is still pending. Count only mature plant once, never every growth/LOD representation. No game implementation.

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
