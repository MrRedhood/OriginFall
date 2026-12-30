# OriginFall — Asset production status

**Reconciled register (30 December 2026) lists 4,243 primary visuals including 1,957 BLD and 204 PBL, plus 32 separately tracked juvenile variants.** Counts reflect registered visual identities. They do not certify operational buildings, completed animations or device performance. Use the current [completed assets register](../../completed%20assets.md) and [current asset intake](../../new%20assets%20creation.md). The older dated counts and art-only authorization below are historical; current independent game scope is described in [START_HERE](../production/START_HERE.md). New [early timber/fibre stock QA](early_timber_fiber_001_status.md) contains eight exact new civilian stock visual primaries. These checkmarks indicate visual creation/import, not all gameplay, physical FPS, or OriginAI integration.

**Asset creation only authorized on 26 December 2026. Game implementation remains planning-only.**

**Verified canonical BLD exterior primaries: 1910.** Original 1,830 checked building primaries retain 10,980 named runtime meshes, condition variants and map icons; 80 selected legacy canonical BLD exteriors add 240 exact imported R0/R1/R2 nodes and indexed icons (not new damage/frame variants). The separate 204 PBL priority exterior primaries are listed in their own batch status records; no double counting. Complete game integration, site collisions and physical Android FPS unverified.

**Verified canonical FAU wildlife primary models: 96 (plus 60 separately checked PAN priorities). Combined primary asset count: 3946.** [Wildlife status and QA](fauna_status.md). Building mesh/icon count above excludes wildlife tiers. Primary adult is checked, not all biological variants.

**Verified flora primary models: 271.** 1626 named runtime botanical meshes and 271 map icons, separate from building and wildlife variants. [Flora status and visual QA](flora_status.md). Mature resource-linked plant forms checked; original source masters and representative seedling, fruitless and dead visual states included. No ecology simulation or device FPS claim.

**Crop visual crosswalk:** 171 of 193 source crop profiles share verified botanical visuals; 22 new distinct CRP primary models verified, all 193 visually mapped. [Crop status and crosswalk](crop_status.md). Shared crop visuals do not increment primary counts; preserve crop/product/harvest records. **Verified distinct crop primary models: 22**, with 198 runtime/state meshes and 22 icons.

**Verified priority terrain visuals: 3.** [QA and independent placement](priority_terrain_status.md). No hydrology, collision/navigation or tile blending integration yet.

## ✅ Created primary exterior shells (Batch 001)

| Status | ID | Name | Android R0 triangles | R1 | R2 | Remaining variants / scope |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-000001 | Lean-to Branch Shelter | 814 | 280 | 188 | Dedicated collapsed cover/ruin included in supplement; generic damaged proxy retained. |
| ✅ | BLD-000002 | Reed Windbreak | 1876 | 440 | 232 | Dedicated weathered version review pending; damaged reed proxy included. |
| ✅ | BLD-000003 | Hide Tent | 539 | 299 | 139 | Packed and snow-covered tent variants pending. |
| ✅ | BLD-000004 | Brushwood Dome Hut | 1392 | 767 | 224 | Detailed staged rib/brush assembly pending; frame proxy included. |
| ✅ | BLD-000005 | Grass-Thatch Roundhouse | 1167 | 762 | 232 | Daub/wattle intermediate state refinement pending; frame/damaged proxies included. |
| ✅ | BLD-000006 | Pit House | 723 | 429 | 239 | Excavation and flooded variants pending; roof-frame proxy included. |
| ✅ | BLD-000007 | Rock Overhang Enclosure | 852 | 428 | 248 | Requires actual terrain rock overhang; attachment only. Site integration pending game creation. |
| ✅ | BLD-000008 | Timber Post Shelter | 688 | 412 | 240 | Additional damage/repair state refinement pending. |
| ✅ | BLD-000009 | Snow Shelter | 598 | 478 | 94 | Melted/collapsed variant pending; partial construction/damaged proxies included. |
| ✅ | BLD-000010 | Raised Wetland Hut | 1026 | 376 | 212 | Specific pile, platform, flood/rot state variants pending; frame/damaged proxies included. |

[Full per-profile checklist (gzip CSV)](asset_checklist.csv.gz) — status column first; ✅ denotes a verified primary exterior model only, not the full source profile feature. PENDING_REVIEW for other entries; update only after actual asset proof.

## Batch 001 files and usage

- [Editable Blender source pack](../../assets/blender/buildings/Primitive_Shelters_001.blend): ten named collections, MASTER plus optimized meshes.
- [Game-ready GLB pack](../../assets/runtime/buildings/Primitive_Shelters_001.glb): actual 50 named meshes; one shared atlas material; instantiate only requested profile/LOD/state, never the whole library scene at one origin. No game code.
- [Contact sheet](../../assets/qa/primitive_shelters_001_contact.jpg): actual Blender MASTER and R0 renders for comparison.
- [Validation manifest](../../assets/qa/primitive_shelters_001_manifest.json): dimensions, exported vertex and triangle counts, source roles, unique mesh hashes, 0 degenerate triangles.
- [Blender authoring script](../../assets/authoring/primitive_shelters_001.py): reproducible original asset geometry and shared textures; development throughput aid, never a replacement for visual review.


## ✅ Created primary exterior shells (Batch 002: early housing)

| Status | ID | Name | R0 triangles | R1 | R2 | Remaining variants / scope |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-000011 | Wattle-and-Daub Cottage | 1586 | 768 | 240 | Lattice frame and roof damage proxy; granular daub/ruin stages pending. |
| ✅ | BLD-000012 | Adobe Brick House | 1176 | 360 | 156 | Low wall construction and roof damage proxies; brick stacks and weather-specific rain damage pending. |
| ✅ | BLD-000013 | Fieldstone Cottage | 1322 | 414 | 122 | Wall lift and damaged roof proxies; masonry weathering refinement pending. |
| ✅ | BLD-000014 | Timber Longhouse | 1490 | 755 | 222 | Modular bays and roof damage included; additional designed roof variants pending. |
| ✅ | BLD-000015 | Courtyard Mudbrick House | 1060 | 768 | 240 | Open-air courtyard, abstract indoor rooms; detailed staged walls/shade refinements pending. |
| ✅ | BLD-000016 | Fired-Brick Cottage | 1402 | 450 | 158 | Brick wall-lift and damaged roof proxies; alternate plaster states pending. |
| ✅ | BLD-000017 | Stilt Village House | 1270 | 768 | 225 | Raised piles, deck, exterior steps and roof; flooded/roof variants pending. |
| ✅ | BLD-000018 | Earth-Sheltered Dwelling | 484 | 276 | 160 | Site requires terrain cut; exterior retaining shell, source-specific drainage/terrain integration pending. |
| ✅ | BLD-000019 | Plastered Stone House | 1366 | 454 | 134 | Lime-plaster and stone, wall/roof states; alternative plaster/roof variants pending. |
| ✅ | BLD-000020 | Early Urban Rowhouse | 1686 | 630 | 174 | Two-storey narrow street-facing exterior; source-specific additional construction and damage stages pending. |

[Blender pack](../../assets/blender/buildings/Early_Housing_002.blend) · [Android GLB pack](../../assets/runtime/buildings/Early_Housing_002.glb) · [actual contact sheet](../../assets/qa/early_housing_002_contact.jpg) · [validation manifest](../../assets/qa/early_housing_002_manifest.json) · [Blender source script](../../assets/authoring/early_housing_002.py). All 10 verified original primary housing shell forms: framed daub, adobe flat roof, stone slate, longhouse frame bays, open courtyard, fired brick, elevated stilt, turf hillside, plaster hipped roof, narrow two-storey urban. 484–1,686 R0 triangles, one shared material, zero degenerate triangles, 50 unique geometry hashes, 60 Blender source meshes incl. 10 masters and exact Godot import 50 runtime meshes; contact sheet inspected. R3 world-map symbolic representation not yet integrated; alternate states and physical Android testing explicitly outstanding.

[Reusable asset validator](../../assets/authoring/validate_pack.py) compares real Godot import triangle counts with actual glTF buffer data, bounds/UV validity and unique hashes; does not prove physical FPS.


## ✅ Created primary exterior shells (Batch 003: storage and preservation)

| Status | ID | Name | R0 triangles | R1 | R2 | Remaining variants / scope |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-000021 | Raised Basket Cache | 762 | 578 | 234 | Weathered basket weave refinement pending; actual exterior raised cache and basket cluster. |
| ✅ | BLD-000022 | Underground Storage Pit | 179 | 161 | 134 | Sealed lid, excavation rim and damage proxies; linked underground logical storage and lined-pit stage pending. |
| ✅ | BLD-000023 | Clay Jar Storehouse | 1236 | 784 | 240 | Exterior loading jars and covered alcove; interior racks simulated abstractly, detailed stage variants pending. |
| ✅ | BLD-000024 | Raised Timber Granary | 1018 | 768 | 228 | Raised legs with rodent baffles, door and steps; abstract interior bins, additional staged/decay variants pending. |
| ✅ | BLD-000025 | Smoke-Drying Hut | 634 | 258 | 152 | Exterior drying rack and chimney; smoke emission only from actual operating state later, indoor hearth abstract. |
| ✅ | BLD-000026 | Root Cellar | 344 | 228 | 222 | Earth mound, entrance and vents; actual terrain integration and flood state pending. |
| ✅ | BLD-000027 | Community Granary | 1002 | 786 | 218 | Large storage exterior, loading platform/piers; bins abstract, additional variants pending. |
| ✅ | BLD-000028 | Salted-Food Store | 1798 | 732 | 221 | Exterior barrel staging and covered access; internal racks/bins abstract, staged variants pending. |
| ✅ | BLD-000029 | Ice House | 728 | 330 | 116 | Round thick insulated stone chamber and thatch; ice inventory and melt state abstract, integrated terrain pending. |
| ✅ | BLD-000030 | Early Trade Warehouse | 1314 | 767 | 240 | Warehouse facade, three cargo doors and exterior crates/loading platform; handling and detailed stage variants pending. |

[Blender pack](../../assets/blender/buildings/Storage_Preservation_003.blend) · [Android GLB pack](../../assets/runtime/buildings/Storage_Preservation_003.glb) · [actual contact sheet](../../assets/qa/storage_preservation_003_contact.jpg) · [validation manifest](../../assets/qa/storage_preservation_003_manifest.json) · [Blender source script](../../assets/authoring/storage_preservation_003.py). 10 separate exterior silhouettes/functions; 179–1,798 near triangles, 50 unique meshes of one surface, 0 degenerate triangles, 60 source meshes including 10 masters and two packed atlas images. Exact Godot import count 50, real master and R0 contact renders inspected. First trial 2,586-triangle rodent-baffle granary exceeded ordinary asset target; reduced unnecessary hoop geometry to 1,018 triangles without removing its functional disk baffles. No modeled inner rooms. Android FPS not yet measured.


## ✅ Created primary exterior shells (Batch 004: settlement infrastructure)

| Status | ID | Name | R0 triangles | R1 | R2 | Remaining variants / scope |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-000031 | Communal Fire Hearth | 606 | 516 | 240 | Static hearth and coal exterior; actual fuel/glow, embers and smoke state later tied to simulation. |
| ✅ | BLD-000032 | Rainwater Catchment Pit | 440 | 280 | 184 | Basin, partial cover and representative water surface; actual water-level/contamination state integration pending. |
| ✅ | BLD-000033 | Hand-Dug Well | 1092 | 769 | 244 | Masonry ring, post frame, rope and bucket; lifting animation and groundwater simulation pending. |
| ✅ | BLD-000034 | Village Latrine | 720 | 344 | 240 | Private exterior shelter only; latrine stock/closure state abstract, specific closure variant pending. |
| ✅ | BLD-000035 | Palisade Segment | 576 | 448 | 240 | Modular visual stockade; abstract defense state and placement, detailed breach states pending. |
| ✅ | BLD-000036 | Timber Watchtower | 978 | 768 | 248 | Timber platform/access ladder; signal/fire state and activity animation pending. |
| ✅ | BLD-000037 | Village Meeting Shelter | 896 | 672 | 240 | Open exterior assembly hall; no indoor seating/furniture, decoration variants pending. |
| ✅ | BLD-000038 | Dirt Road Segment | 652 | 104 | 54 | 100 m flat road strip with rut/mud proxy; terrain stitching, routing, surface state and traffic after authorization. |
| ✅ | BLD-000039 | Wooden Footbridge | 676 | 556 | 240 | 8 m timber deck/abutment; terrain alignment, load/decay and precise broken state pending. |
| ✅ | BLD-000040 | Village Pottery Kiln | 672 | 624 | 238 | Exterior kiln and pottery stock; firing glow/smoke only with game operation later; no interior. |

[Blender pack](../../assets/blender/buildings/Settlement_Infrastructure_004.blend) · [Android GLB pack](../../assets/runtime/buildings/Settlement_Infrastructure_004.glb) · [actual contact sheet](../../assets/qa/settlement_infrastructure_004_contact.jpg) · [validation manifest](../../assets/qa/settlement_infrastructure_004_manifest.json) · [Blender source](../../assets/authoring/settlement_infrastructure_004.py). 440–1,092 R0 triangles, actual Godot import 50 named meshes, one shared material and two atlas images; all 50 geometry hashes unique, zero degenerate. Catchment and well had duplicate R0/R1 first draft geometry; reduced intermediate ring/edge detail and revalidated. Road and tower separately reframed in visual QA. No actual game state, colliders, stock or FPS implementation.


## ✅ Created primary exterior shells (Batch 005: early agriculture)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-000041 | Communal Field Shelter | 310 | 270 | 220 | Finished exterior, frame, damaged, distinctive ruined, R0/R1/R2, transparent R3 map icon verified at asset level. Game integration/colliders and physical Android FPS pending. |
| ✅ | BLD-000042 | Seed Sorting Hut | 1242 | 654 | 238 | Finished exterior, frame, damaged, distinctive ruined, R0/R1/R2, transparent R3 map icon verified at asset level. Game integration/colliders and physical Android FPS pending. |
| ✅ | BLD-000043 | Raised Seed Store | 580 | 362 | 239 | Finished exterior, frame, damaged, distinctive ruined, R0/R1/R2, transparent R3 map icon verified at asset level. Game integration/colliders and physical Android FPS pending. |
| ✅ | BLD-000044 | Hand-Tool Shed | 560 | 268 | 216 | Finished exterior, frame, damaged, distinctive ruined, R0/R1/R2, transparent R3 map icon verified at asset level. Game integration/colliders and physical Android FPS pending. |
| ✅ | BLD-000045 | Threshing Floor | 718 | 566 | 240 | Finished exterior, frame, damaged, distinctive ruined, R0/R1/R2, transparent R3 map icon verified at asset level. Game integration/colliders and physical Android FPS pending. |
| ✅ | BLD-000046 | Small Farmhouse | 1720 | 767 | 236 | Finished exterior, frame, damaged, distinctive ruined, R0/R1/R2, transparent R3 map icon verified at asset level. Game integration/colliders and physical Android FPS pending. |
| ✅ | BLD-000047 | Field Boundary Fence | 648 | 392 | 225 | Finished exterior, frame, damaged, distinctive ruined, R0/R1/R2, transparent R3 map icon verified at asset level. Game integration/colliders and physical Android FPS pending. |
| ✅ | BLD-000048 | Terrace Retaining Wall | 1452 | 636 | 240 | Finished exterior, frame, damaged, distinctive ruined, R0/R1/R2, transparent R3 map icon verified at asset level. Game integration/colliders and physical Android FPS pending. |
| ✅ | BLD-000049 | Orchard Care Shelter | 336 | 332 | 240 | Finished exterior, frame, damaged, distinctive ruined, R0/R1/R2, transparent R3 map icon verified at asset level. Game integration/colliders and physical Android FPS pending. |
| ✅ | BLD-000050 | Primitive Nursery Bed | 416 | 278 | 230 | Finished exterior, frame, damaged, distinctive ruined, R0/R1/R2, transparent R3 map icon verified at asset level. Game integration/colliders and physical Android FPS pending. |

[Blender pack](../../assets/blender/buildings/Early_Agriculture_005.blend) · [Android GLB pack](../../assets/runtime/buildings/Early_Agriculture_005.glb) · [actual intact contact sheet](../../assets/qa/early_agriculture_005_contact.jpg) · [actual construction/damage/ruin contact sheet](../../assets/qa/early_agriculture_005_states.jpg) · [transparent R3 map icon atlas](../../assets/runtime/map_icons/Early_Agriculture_005_map.png) · [validation manifest and atlas rectangles](../../assets/qa/early_agriculture_005_manifest.json) · [Blender source script](../../assets/authoring/early_agriculture_005.py) · [state QA render script](../../assets/authoring/render_agriculture_states_005.py). Real Blender source reload: 70 meshes, 10 source masters. 310–1,720 near triangles, 60 unique mesh geometries and zero degenerate triangles, one shared material and actual Godot import triangle count matching. Finished, construction, damaged and asset-specific ruined exterior geometry, plus transparent 128x128 per-profile icons packed into 640×256 atlas. Individually rendered and visually reviewed; a first generic ruin set was redesigned to preserve the original functions (round seed-bin remains, shutter, round floor, porch masonry, orchard rack and nursery rows). No game logic or physical Android FPS test.


## ✅ Created primary exterior shells (Batch 006: Early Livestock 006)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-000051 | Woven Animal Pen | 1122 | 614 | 226 | Finished exterior, R0/R1/R2, frame/damaged/ruined and transparent R3 icon asset-level checked. Gameplay integration/colliders and real Android FPS remain pending. |
| ✅ | BLD-000052 | Goat Shelter | 680 | 192 | 174 | Finished exterior, R0/R1/R2, frame/damaged/ruined and transparent R3 icon asset-level checked. Gameplay integration/colliders and real Android FPS remain pending. |
| ✅ | BLD-000053 | Sheep Fold | 1022 | 626 | 232 | Finished exterior, R0/R1/R2, frame/damaged/ruined and transparent R3 icon asset-level checked. Gameplay integration/colliders and real Android FPS remain pending. |
| ✅ | BLD-000054 | Cattle Byre | 656 | 440 | 240 | Finished exterior, R0/R1/R2, frame/damaged/ruined and transparent R3 icon asset-level checked. Gameplay integration/colliders and real Android FPS remain pending. |
| ✅ | BLD-000055 | Pig Enclosure | 960 | 636 | 230 | Finished exterior, R0/R1/R2, frame/damaged/ruined and transparent R3 icon asset-level checked. Gameplay integration/colliders and real Android FPS remain pending. |
| ✅ | BLD-000056 | Poultry Coop | 674 | 540 | 237 | Finished exterior, R0/R1/R2, frame/damaged/ruined and transparent R3 icon asset-level checked. Gameplay integration/colliders and real Android FPS remain pending. |
| ✅ | BLD-000057 | Fodder Drying Rack | 2412 | 648 | 192 | Finished exterior, R0/R1/R2, frame/damaged/ruined and transparent R3 icon asset-level checked. Gameplay integration/colliders and real Android FPS remain pending. |
| ✅ | BLD-000058 | Hay Barn | 922 | 730 | 226 | Finished exterior, R0/R1/R2, frame/damaged/ruined and transparent R3 icon asset-level checked. Gameplay integration/colliders and real Android FPS remain pending. |
| ✅ | BLD-000059 | Animal Watering Trough | 110 | 62 | 20 | Finished exterior, R0/R1/R2, frame/damaged/ruined and transparent R3 icon asset-level checked. Gameplay integration/colliders and real Android FPS remain pending. |
| ✅ | BLD-000060 | Primitive Milking Shed | 1274 | 646 | 236 | Finished exterior, R0/R1/R2, frame/damaged/ruined and transparent R3 icon asset-level checked. Gameplay integration/colliders and real Android FPS remain pending. |

[Blender pack](../../assets/blender/buildings/Early_Livestock_006.blend) · [Android GLB pack](../../assets/runtime/buildings/Early_Livestock_006.glb) · [actual intact contact sheet](../../assets/qa/early_livestock_006_contact.jpg) · [actual condition sheet](../../assets/qa/early_livestock_006_states.jpg) · [R3 map icon atlas](../../assets/runtime/map_icons/Early_Livestock_006_map.png) · [validation manifest and icon rectangles](../../assets/qa/early_livestock_006_manifest.json) · [Blender source](../../assets/authoring/early_livestock_006.py) · [state QA render](../../assets/authoring/render_early_livestock_006_states.py). 10 real primary assets, 110–2412 R0 triangles, actual 60 named mesh Godot import and per-mesh triangle matches, 60 unique hashes, zero degenerate geometry. One shared atlas material and two texture images. Distinct exterior forms/state shapes; no gameplay or measured Android FPS.


## ✅ Created primary exterior shells (Batch 007: Early Fishing 007)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-000061 | Riverbank Fishing Shelter | 410 | 406 | 238 | Finished exterior, R0/R1/R2, frame/damaged/ruined and transparent R3 icon asset-level checked. Gameplay integration/colliders and real Android FPS remain pending. |
| ✅ | BLD-000062 | Net-Drying Frame | 672 | 480 | 240 | Finished exterior, R0/R1/R2, frame/damaged/ruined and transparent R3 icon asset-level checked. Gameplay integration/colliders and real Android FPS remain pending. |
| ✅ | BLD-000063 | Fish Smoking Hut | 894 | 338 | 186 | Finished exterior, R0/R1/R2, frame/damaged/ruined and transparent R3 icon asset-level checked. Gameplay integration/colliders and real Android FPS remain pending. |
| ✅ | BLD-000064 | Fish Drying Platform | 1032 | 720 | 240 | Finished exterior, R0/R1/R2, frame/damaged/ruined and transparent R3 icon asset-level checked. Gameplay integration/colliders and real Android FPS remain pending. |
| ✅ | BLD-000065 | Small Fishing Jetty | 836 | 620 | 240 | Finished exterior, R0/R1/R2, frame/damaged/ruined and transparent R3 icon asset-level checked. Gameplay integration/colliders and real Android FPS remain pending. |
| ✅ | BLD-000066 | Reed Fishing Weir | 520 | 394 | 240 | Finished exterior, R0/R1/R2, frame/damaged/ruined and transparent R3 icon asset-level checked. Gameplay integration/colliders and real Android FPS remain pending. |
| ✅ | BLD-000067 | Canoe Landing | 652 | 556 | 240 | Finished exterior, R0/R1/R2, frame/damaged/ruined and transparent R3 icon asset-level checked. Gameplay integration/colliders and real Android FPS remain pending. |
| ✅ | BLD-000068 | Shellfish Gathering Station | 528 | 524 | 236 | Finished exterior, R0/R1/R2, frame/damaged/ruined and transparent R3 icon asset-level checked. Gameplay integration/colliders and real Android FPS remain pending. |
| ✅ | BLD-000069 | Earthen Fish Pond | 536 | 376 | 240 | Finished exterior, R0/R1/R2, frame/damaged/ruined and transparent R3 icon asset-level checked. Gameplay integration/colliders and real Android FPS remain pending. |
| ✅ | BLD-000070 | Fishing Gear Workshop | 1268 | 676 | 232 | Finished exterior, R0/R1/R2, frame/damaged/ruined and transparent R3 icon asset-level checked. Gameplay integration/colliders and real Android FPS remain pending. |

[Blender pack](../../assets/blender/buildings/Early_Fishing_007.blend) · [Android GLB pack](../../assets/runtime/buildings/Early_Fishing_007.glb) · [actual intact contact sheet](../../assets/qa/early_fishing_007_contact.jpg) · [actual condition sheet](../../assets/qa/early_fishing_007_states.jpg) · [R3 map icon atlas](../../assets/runtime/map_icons/Early_Fishing_007_map.png) · [validation manifest and icon rectangles](../../assets/qa/early_fishing_007_manifest.json) · [Blender source](../../assets/authoring/early_fishing_007.py) · [state QA render](../../assets/authoring/render_early_fishing_007_states.py). 10 real primary assets, 410–1268 R0 triangles, actual 60 named mesh Godot import and per-mesh triangle matches, 60 unique hashes, zero degenerate geometry. One shared atlas material and two texture images. Distinct exterior forms/state shapes; no gameplay or measured Android FPS.


## ✅ Created primary exterior shells (Batch 008: Early Water 008)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-000071 | Hand-Dug Irrigation Ditch | 58 | 42 | 30 | Finished exterior, R0/R1/R2, frame/damaged/ruined and transparent R3 icon asset-level checked. Gameplay integration/colliders and real Android FPS remain pending. |
| ✅ | BLD-000072 | Stone-Lined Irrigation Canal | 634 | 426 | 222 | Finished exterior, R0/R1/R2, frame/damaged/ruined and transparent R3 icon asset-level checked. Gameplay integration/colliders and real Android FPS remain pending. |
| ✅ | BLD-000073 | Small Earthen Reservoir | 446 | 278 | 66 | Finished exterior, R0/R1/R2, frame/damaged/ruined and transparent R3 icon asset-level checked. Gameplay integration/colliders and real Android FPS remain pending. |
| ✅ | BLD-000074 | Primitive Water-Lifting Station | 560 | 272 | 248 | Finished exterior, R0/R1/R2, frame/damaged/ruined and transparent R3 icon asset-level checked. Gameplay integration/colliders and real Android FPS remain pending. |
| ✅ | BLD-000075 | Grain Grinding Hut | 970 | 352 | 224 | Finished exterior, R0/R1/R2, frame/damaged/ruined and transparent R3 icon asset-level checked. Gameplay integration/colliders and real Android FPS remain pending. |
| ✅ | BLD-000076 | Hand-Press Oil Workshop | 1132 | 616 | 239 | Finished exterior, R0/R1/R2, frame/damaged/ruined and transparent R3 icon asset-level checked. Gameplay integration/colliders and real Android FPS remain pending. |
| ✅ | BLD-000077 | Fermentation House | 1035 | 580 | 238 | Finished exterior, R0/R1/R2, frame/damaged/ruined and transparent R3 icon asset-level checked. Gameplay integration/colliders and real Android FPS remain pending. |
| ✅ | BLD-000078 | Community Bread Oven | 1007 | 270 | 182 | Finished exterior, R0/R1/R2, frame/damaged/ruined and transparent R3 icon asset-level checked. Gameplay integration/colliders and real Android FPS remain pending. |
| ✅ | BLD-000079 | Root Crop Storage Cellar | 662 | 134 | 102 | Finished exterior, R0/R1/R2, frame/damaged/ruined and transparent R3 icon asset-level checked. Gameplay integration/colliders and real Android FPS remain pending. |
| ✅ | BLD-000080 | Water Distribution Cistern | 648 | 164 | 160 | Finished exterior, R0/R1/R2, frame/damaged/ruined and transparent R3 icon asset-level checked. Gameplay integration/colliders and real Android FPS remain pending. |

[Blender pack](../../assets/blender/buildings/Early_Water_008.blend) · [Android GLB pack](../../assets/runtime/buildings/Early_Water_008.glb) · [actual intact contact sheet](../../assets/qa/early_water_008_contact.jpg) · [actual condition sheet](../../assets/qa/early_water_008_states.jpg) · [R3 map icon atlas](../../assets/runtime/map_icons/Early_Water_008_map.png) · [validation manifest and icon rectangles](../../assets/qa/early_water_008_manifest.json) · [Blender source](../../assets/authoring/early_water_008.py) · [state QA render](../../assets/authoring/render_early_water_008_states.py). 10 real primary assets, 58–1132 R0 triangles, actual 60 named mesh Godot import and per-mesh triangle matches, 60 unique hashes, zero degenerate geometry. One shared atlas material and two texture images. Distinct exterior forms/state shapes; no gameplay or measured Android FPS.


## ✅ Created primary exterior shells (Batch 009: Animal Processing 009)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-000081 | Primitive Butcher’s Shelter | 364 | 348 | 240 | Finished exterior, R0/R1/R2, frame/damaged/ruined and transparent R3 icon asset-level checked. Gameplay integration/colliders and real Android FPS remain pending. |
| ✅ | BLD-000082 | Butcher’s Workshop | 1238 | 600 | 240 | Finished exterior, R0/R1/R2, frame/damaged/ruined and transparent R3 icon asset-level checked. Gameplay integration/colliders and real Android FPS remain pending. |
| ✅ | BLD-000083 | Slaughter Yard | 746 | 502 | 240 | Finished exterior, R0/R1/R2, frame/damaged/ruined and transparent R3 icon asset-level checked. Gameplay integration/colliders and real Android FPS remain pending. |
| ✅ | BLD-000084 | Slaughterhouse | 2094 | 686 | 242 | Finished exterior, R0/R1/R2, frame/damaged/ruined and transparent R3 icon asset-level checked. Gameplay integration/colliders and real Android FPS remain pending. |
| ✅ | BLD-000085 | Smoke-Curing Hut | 694 | 178 | 106 | Finished exterior, R0/R1/R2, frame/damaged/ruined and transparent R3 icon asset-level checked. Gameplay integration/colliders and real Android FPS remain pending. |
| ✅ | BLD-000086 | Meat Drying Racks | 240 | 224 | 176 | Finished exterior, R0/R1/R2, frame/damaged/ruined and transparent R3 icon asset-level checked. Gameplay integration/colliders and real Android FPS remain pending. |
| ✅ | BLD-000087 | Fat-Rendering Hut | 810 | 314 | 238 | Finished exterior, R0/R1/R2, frame/damaged/ruined and transparent R3 icon asset-level checked. Gameplay integration/colliders and real Android FPS remain pending. |
| ✅ | BLD-000088 | Bone Workshop | 1008 | 580 | 239 | Finished exterior, R0/R1/R2, frame/damaged/ruined and transparent R3 icon asset-level checked. Gameplay integration/colliders and real Android FPS remain pending. |
| ✅ | BLD-000089 | Horn Workshop | 1126 | 582 | 240 | Finished exterior, R0/R1/R2, frame/damaged/ruined and transparent R3 icon asset-level checked. Gameplay integration/colliders and real Android FPS remain pending. |
| ✅ | BLD-000090 | Glue-Making Workshop | 1175 | 560 | 240 | Finished exterior, R0/R1/R2, frame/damaged/ruined and transparent R3 icon asset-level checked. Gameplay integration/colliders and real Android FPS remain pending. |

[Blender pack](../../assets/blender/buildings/Animal_Processing_009.blend) · [Android GLB pack](../../assets/runtime/buildings/Animal_Processing_009.glb) · [actual intact contact sheet](../../assets/qa/animal_processing_009_contact.jpg) · [actual condition sheet](../../assets/qa/animal_processing_009_states.jpg) · [R3 map icon atlas](../../assets/runtime/map_icons/Animal_Processing_009_map.png) · [validation manifest and icon rectangles](../../assets/qa/animal_processing_009_manifest.json) · [Blender source](../../assets/authoring/animal_processing_009.py) · [state QA render](../../assets/authoring/render_animal_processing_009_states.py). 10 real primary assets, 240–2094 R0 triangles, actual 60 named mesh Godot import and per-mesh triangle matches, 60 unique hashes, zero degenerate geometry. One shared atlas material and two texture images. Distinct exterior forms/state shapes; no gameplay or measured Android FPS.


## ✅ Created primary exterior shells (Batch 010: Hide Textiles 010)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-000091 | Hide Scraping Shelter | 243 | 232 | 157 | Finished exterior, R0/R1/R2, frame/damaged/ruined and transparent R3 icon asset-level checked. Gameplay integration/colliders and real Android FPS remain pending. |
| ✅ | BLD-000092 | Hide Curing Shed | 1147 | 544 | 239 | Finished exterior, R0/R1/R2, frame/damaged/ruined and transparent R3 icon asset-level checked. Gameplay integration/colliders and real Android FPS remain pending. |
| ✅ | BLD-000093 | Primitive Tannery | 978 | 414 | 240 | Finished exterior, R0/R1/R2, frame/damaged/ruined and transparent R3 icon asset-level checked. Gameplay integration/colliders and real Android FPS remain pending. |
| ✅ | BLD-000094 | Vegetable Tannery | 1646 | 670 | 233 | Finished exterior, R0/R1/R2, frame/damaged/ruined and transparent R3 icon asset-level checked. Gameplay integration/colliders and real Android FPS remain pending. |
| ✅ | BLD-000095 | Leatherworking Workshop | 1121 | 666 | 237 | Finished exterior, R0/R1/R2, frame/damaged/ruined and transparent R3 icon asset-level checked. Gameplay integration/colliders and real Android FPS remain pending. |
| ✅ | BLD-000096 | Fur-Processing Hut | 437 | 192 | 103 | Finished exterior, R0/R1/R2, frame/damaged/ruined and transparent R3 icon asset-level checked. Gameplay integration/colliders and real Android FPS remain pending. |
| ✅ | BLD-000097 | Wool Washing Station | 750 | 302 | 240 | Finished exterior, R0/R1/R2, frame/damaged/ruined and transparent R3 icon asset-level checked. Gameplay integration/colliders and real Android FPS remain pending. |
| ✅ | BLD-000098 | Wool Carding Workshop | 1126 | 574 | 240 | Finished exterior, R0/R1/R2, frame/damaged/ruined and transparent R3 icon asset-level checked. Gameplay integration/colliders and real Android FPS remain pending. |
| ✅ | BLD-000099 | Spinning Hut | 518 | 246 | 116 | Finished exterior, R0/R1/R2, frame/damaged/ruined and transparent R3 icon asset-level checked. Gameplay integration/colliders and real Android FPS remain pending. |
| ✅ | BLD-000100 | Felt-Making Workshop | 748 | 244 | 196 | Finished exterior, R0/R1/R2, frame/damaged/ruined and transparent R3 icon asset-level checked. Gameplay integration/colliders and real Android FPS remain pending. |

[Blender pack](../../assets/blender/buildings/Hide_Textiles_010.blend) · [Android GLB pack](../../assets/runtime/buildings/Hide_Textiles_010.glb) · [actual intact contact sheet](../../assets/qa/hide_textiles_010_contact.jpg) · [actual condition sheet](../../assets/qa/hide_textiles_010_states.jpg) · [R3 map icon atlas](../../assets/runtime/map_icons/Hide_Textiles_010_map.png) · [validation manifest and icon rectangles](../../assets/qa/hide_textiles_010_manifest.json) · [Blender source](../../assets/authoring/hide_textiles_010.py) · [state QA render](../../assets/authoring/render_hide_textiles_010_states.py). 10 real primary assets, 243–1646 R0 triangles, actual 60 named mesh Godot import and per-mesh triangle matches, 60 unique hashes, zero degenerate geometry. One shared atlas material and two texture images. Distinct exterior forms/state shapes; no gameplay or measured Android FPS.


## ✅ Created primary exterior shells (Batch 011: Dairy and Food 011)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-000101 | Milking Shelter | 1002 | 446 | 239 | Finished exterior, R0/R1/R2, frame/damaged/ruined and transparent R3 icon asset-level checked. Gameplay integration/colliders and real Android FPS remain pending. |
| ✅ | BLD-000102 | Milk Collection House | 1440 | 702 | 239 | Finished exterior, R0/R1/R2, frame/damaged/ruined and transparent R3 icon asset-level checked. Gameplay integration/colliders and real Android FPS remain pending. |
| ✅ | BLD-000103 | Butter-Churning Hut | 769 | 326 | 128 | Finished exterior, R0/R1/R2, frame/damaged/ruined and transparent R3 icon asset-level checked. Gameplay integration/colliders and real Android FPS remain pending. |
| ✅ | BLD-000104 | Cheesemaking Hut | 1296 | 742 | 237 | Finished exterior, R0/R1/R2, frame/damaged/ruined and transparent R3 icon asset-level checked. Gameplay integration/colliders and real Android FPS remain pending. |
| ✅ | BLD-000105 | Creamery | 2040 | 768 | 240 | Finished exterior, R0/R1/R2, frame/damaged/ruined and transparent R3 icon asset-level checked. Gameplay integration/colliders and real Android FPS remain pending. |
| ✅ | BLD-000106 | Dairy Processing House | 1970 | 767 | 237 | Finished exterior, R0/R1/R2, frame/damaged/ruined and transparent R3 icon asset-level checked. Gameplay integration/colliders and real Android FPS remain pending. |
| ✅ | BLD-000107 | Honey Extraction Hut | 1224 | 374 | 208 | Finished exterior, R0/R1/R2, frame/damaged/ruined and transparent R3 icon asset-level checked. Gameplay integration/colliders and real Android FPS remain pending. |
| ✅ | BLD-000108 | Beeswax Workshop | 908 | 416 | 240 | Finished exterior, R0/R1/R2, frame/damaged/ruined and transparent R3 icon asset-level checked. Gameplay integration/colliders and real Android FPS remain pending. |
| ✅ | BLD-000109 | Fish Cleaning Station | 853 | 347 | 239 | Finished exterior, R0/R1/R2, frame/damaged/ruined and transparent R3 icon asset-level checked. Gameplay integration/colliders and real Android FPS remain pending. |
| ✅ | BLD-000110 | Fish Smoking House | 1220 | 552 | 240 | Finished exterior, R0/R1/R2, frame/damaged/ruined and transparent R3 icon asset-level checked. Gameplay integration/colliders and real Android FPS remain pending. |

[Blender pack](../../assets/blender/buildings/Dairy_Food_011.blend) · [Android GLB pack](../../assets/runtime/buildings/Dairy_Food_011.glb) · [actual intact contact sheet](../../assets/qa/dairy_food_011_contact.jpg) · [actual condition sheet](../../assets/qa/dairy_food_011_states.jpg) · [R3 map icon atlas](../../assets/runtime/map_icons/Dairy_Food_011_map.png) · [validation manifest and icon rectangles](../../assets/qa/dairy_food_011_manifest.json) · [Blender source](../../assets/authoring/dairy_food_011.py) · [state QA render](../../assets/authoring/render_dairy_food_011_states.py). 10 real primary assets, 769–2040 R0 triangles, actual 60 named mesh Godot import and per-mesh triangle matches, 60 unique hashes, zero degenerate geometry. One shared atlas material and two texture images. Distinct exterior forms/state shapes; no gameplay or measured Android FPS.


## First 40: ruined condition and R3 map icon supplements

40 individually authored ruin meshes with matching material atlases and 40 transparent R0-derived icons. All 40 import into Godot, per-mesh triangle counts match; original intact assets untouched. This is supplemental coverage, not 40 additional primary assets. Specialized weather/flood/site states, animation and gameplay/colliders remain separate requirements.

- BLD-000001–000010: [Blender ruin source](../../assets/blender/buildings/Primitive_Shelters_Ruins_001.blend), [runtime ruin GLB](../../assets/runtime/buildings/Primitive_Shelters_Ruins_001.glb), [map atlas](../../assets/runtime/map_icons/Primitive_Shelters_Ruins_001_map.png), [actual preview](../../assets/qa/primitive_shelters_ruins_001_contact.jpg), [manifest and map rectangles](../../assets/qa/primitive_shelters_ruins_001_manifest.json).
- BLD-000011–000020: [Blender ruin source](../../assets/blender/buildings/Early_Housing_Ruins_002.blend), [runtime ruin GLB](../../assets/runtime/buildings/Early_Housing_Ruins_002.glb), [map atlas](../../assets/runtime/map_icons/Early_Housing_Ruins_002_map.png), [actual preview](../../assets/qa/early_housing_ruins_002_contact.jpg), [manifest and map rectangles](../../assets/qa/early_housing_ruins_002_manifest.json).
- BLD-000021–000030: [Blender ruin source](../../assets/blender/buildings/Storage_Preservation_Ruins_003.blend), [runtime ruin GLB](../../assets/runtime/buildings/Storage_Preservation_Ruins_003.glb), [map atlas](../../assets/runtime/map_icons/Storage_Preservation_Ruins_003_map.png), [actual preview](../../assets/qa/storage_preservation_ruins_003_contact.jpg), [manifest and map rectangles](../../assets/qa/storage_preservation_ruins_003_manifest.json).
- BLD-000031–000040: [Blender ruin source](../../assets/blender/buildings/Settlement_Infrastructure_Ruins_004.blend), [runtime ruin GLB](../../assets/runtime/buildings/Settlement_Infrastructure_Ruins_004.glb), [map atlas](../../assets/runtime/map_icons/Settlement_Infrastructure_Ruins_004_map.png), [actual preview](../../assets/qa/settlement_infrastructure_ruins_004_contact.jpg), [manifest and map rectangles](../../assets/qa/settlement_infrastructure_ruins_004_manifest.json).


## ✅ Created primary exterior shells (Batch 012: Plant Processing 012)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-000111 | Fiber Retting Station | 872 | 280 | 224 | Finished exterior, R0/R1/R2, frame/damaged/ruined and transparent R3 icon asset-level checked. Gameplay integration/colliders and real Android FPS remain pending. |
| ✅ | BLD-000112 | Flax Breaking Workshop | 844 | 324 | 220 | Finished exterior, R0/R1/R2, frame/damaged/ruined and transparent R3 icon asset-level checked. Gameplay integration/colliders and real Android FPS remain pending. |
| ✅ | BLD-000113 | Hemp Fiber Workshop | 1212 | 692 | 239 | Finished exterior, R0/R1/R2, frame/damaged/ruined and transparent R3 icon asset-level checked. Gameplay integration/colliders and real Android FPS remain pending. |
| ✅ | BLD-000114 | Cotton Ginning Workshop | 1274 | 658 | 240 | Finished exterior, R0/R1/R2, frame/damaged/ruined and transparent R3 icon asset-level checked. Gameplay integration/colliders and real Android FPS remain pending. |
| ✅ | BLD-000115 | Oilseed Pressing Hut | 657 | 346 | 220 | Finished exterior, R0/R1/R2, frame/damaged/ruined and transparent R3 icon asset-level checked. Gameplay integration/colliders and real Android FPS remain pending. |
| ✅ | BLD-000116 | Herbal Drying House | 822 | 596 | 240 | Finished exterior, R0/R1/R2, frame/damaged/ruined and transparent R3 icon asset-level checked. Gameplay integration/colliders and real Android FPS remain pending. |
| ✅ | BLD-000117 | Dye Extraction Workshop | 998 | 366 | 246 | Finished exterior, R0/R1/R2, frame/damaged/ruined and transparent R3 icon asset-level checked. Gameplay integration/colliders and real Android FPS remain pending. |
| ✅ | BLD-000118 | Basket Weaving Hut | 715 | 314 | 160 | Finished exterior, R0/R1/R2, frame/damaged/ruined and transparent R3 icon asset-level checked. Gameplay integration/colliders and real Android FPS remain pending. |
| ✅ | BLD-000119 | Rope-Making Workshop | 262 | 258 | 190 | Finished exterior, R0/R1/R2, frame/damaged/ruined and transparent R3 icon asset-level checked. Gameplay integration/colliders and real Android FPS remain pending. |
| ✅ | BLD-000120 | Plant Starch Processing Hut | 1112 | 548 | 240 | Finished exterior, R0/R1/R2, frame/damaged/ruined and transparent R3 icon asset-level checked. Gameplay integration/colliders and real Android FPS remain pending. |

[Blender pack](../../assets/blender/buildings/Plant_Processing_012.blend) · [Android GLB pack](../../assets/runtime/buildings/Plant_Processing_012.glb) · [actual intact contact sheet](../../assets/qa/plant_processing_012_contact.jpg) · [actual condition sheet](../../assets/qa/plant_processing_012_states.jpg) · [R3 map icon atlas](../../assets/runtime/map_icons/Plant_Processing_012_map.png) · [validation manifest and icon rectangles](../../assets/qa/plant_processing_012_manifest.json) · [Blender source](../../assets/authoring/plant_processing_012.py) · [state QA render](../../assets/authoring/render_plant_processing_012_states.py). 10 real primary assets, 262–1274 R0 triangles, actual 60 named mesh Godot import and per-mesh triangle matches, 60 unique hashes, zero degenerate geometry. One shared atlas material and two texture images. Distinct exterior forms/state shapes; no gameplay or measured Android FPS.


## ✅ Created primary exterior shells (Batch 013: Forest Gathering 013)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-000121 | Primitive Wood Gathering Camp | 396 | 206 | 134 | Finished exterior, R0/R1/R2, frame/damaged/ruined and transparent R3 icon asset-level checked. Gameplay integration/colliders and real Android FPS remain pending. |
| ✅ | BLD-000122 | Forest Logging Shelter | 1428 | 634 | 240 | Finished exterior, R0/R1/R2, frame/damaged/ruined and transparent R3 icon asset-level checked. Gameplay integration/colliders and real Android FPS remain pending. |
| ✅ | BLD-000123 | Woodland Resource Depot | 2112 | 628 | 240 | Finished exterior, R0/R1/R2, frame/damaged/ruined and transparent R3 icon asset-level checked. Gameplay integration/colliders and real Android FPS remain pending. |
| ✅ | BLD-000124 | Tree Felling Station | 510 | 370 | 240 | Finished exterior, R0/R1/R2, frame/damaged/ruined and transparent R3 icon asset-level checked. Gameplay integration/colliders and real Android FPS remain pending. |
| ✅ | BLD-000125 | Forest Survey Hut | 226 | 222 | 154 | Finished exterior, R0/R1/R2, frame/damaged/ruined and transparent R3 icon asset-level checked. Gameplay integration/colliders and real Android FPS remain pending. |
| ✅ | BLD-000126 | Bark Harvesting Shelter | 812 | 324 | 244 | Finished exterior, R0/R1/R2, frame/damaged/ruined and transparent R3 icon asset-level checked. Gameplay integration/colliders and real Android FPS remain pending. |
| ✅ | BLD-000127 | Tree Resin Collection Station | 881 | 477 | 239 | Finished exterior, R0/R1/R2, frame/damaged/ruined and transparent R3 icon asset-level checked. Gameplay integration/colliders and real Android FPS remain pending. |
| ✅ | BLD-000128 | Tree Sap Collection Hut | 908 | 508 | 239 | Finished exterior, R0/R1/R2, frame/damaged/ruined and transparent R3 icon asset-level checked. Gameplay integration/colliders and real Android FPS remain pending. |
| ✅ | BLD-000129 | Forest Mushroom Gathering Camp | 561 | 348 | 240 | Finished exterior, R0/R1/R2, frame/damaged/ruined and transparent R3 icon asset-level checked. Gameplay integration/colliders and real Android FPS remain pending. |
| ✅ | BLD-000130 | Forest Fruit and Nut Gathering Hut | 1297 | 656 | 240 | Finished exterior, R0/R1/R2, frame/damaged/ruined and transparent R3 icon asset-level checked. Gameplay integration/colliders and real Android FPS remain pending. |

[Blender pack](../../assets/blender/buildings/Forest_Gathering_013.blend) · [Android GLB pack](../../assets/runtime/buildings/Forest_Gathering_013.glb) · [actual intact contact sheet](../../assets/qa/forest_gathering_013_contact.jpg) · [actual condition sheet](../../assets/qa/forest_gathering_013_states.jpg) · [R3 map icon atlas](../../assets/runtime/map_icons/Forest_Gathering_013_map.png) · [validation manifest and icon rectangles](../../assets/qa/forest_gathering_013_manifest.json) · [Blender source](../../assets/authoring/forest_gathering_013.py) · [state QA render](../../assets/authoring/render_forest_gathering_013_states.py). 10 real primary assets, 226–2112 R0 triangles, actual 60 named mesh Godot import and per-mesh triangle matches, 60 unique hashes, zero degenerate geometry. One shared atlas material and two texture images. Distinct exterior forms/state shapes; no gameplay or measured Android FPS.


## ✅ Created primary exterior shells (Batch 014: Timber Sawmills 014)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-000131 | Log Sorting Yard | 840 | 364 | 228 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000132 | Timber Drying Shelter | 1808 | 664 | 238 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000133 | Primitive Wood Splitting Yard | 606 | 292 | 192 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000134 | Hand-Sawing Workshop | 1516 | 480 | 240 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000135 | Pit-Sawing Station | 210 | 194 | 168 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000136 | Water-Powered Sawmill | 2384 | 768 | 221 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000137 | Wind-Powered Sawmill | 984 | 504 | 246 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000138 | Steam-Powered Sawmill | 2078 | 768 | 240 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000139 | Electric Sawmill | 1888 | 704 | 212 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000140 | Industrial Timber Processing Complex | 1036 | 788 | 240 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Timber_Sawmills_014.blend) · [Runtime GLB](../../assets/runtime/buildings/Timber_Sawmills_014.glb) · [Actual intact contact sheet](../../assets/qa/timber_sawmills_014_contact.jpg) · [Actual condition sheet](../../assets/qa/timber_sawmills_014_states.jpg) · [R3 map atlas](../../assets/runtime/map_icons/Timber_Sawmills_014_map.png) · [QA manifest](../../assets/qa/timber_sawmills_014_manifest.json) · [Authoring script](../../assets/authoring/timber_sawmills_014.py) · [State QA render](../../assets/authoring/render_timber_sawmills_014_states.py). 10 primary assets; R0 210–2384 triangles. Actual Godot import matches 60 unique mesh hashes and zero degenerate geometry. No gameplay or physical Android FPS claim.


## ✅ Created primary exterior shells (Batch 015: Fuel and Biomass 015)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-000141 | Primitive Charcoal Pit | 302 | 188 | 131 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000142 | Earthen Charcoal Mound | 444 | 242 | 98 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000143 | Clay Charcoal Kiln | 1000 | 278 | 142 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000144 | Brick Charcoal Kiln | 1082 | 280 | 150 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000145 | Industrial Charcoal Retort | 1664 | 736 | 240 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000146 | Firewood Cutting Yard | 712 | 324 | 164 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000147 | Woodchip Production Workshop | 1654 | 694 | 238 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000148 | Wood Pellet Factory | 728 | 616 | 240 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000149 | Wood Ash Collection and Processing Yard | 1258 | 500 | 240 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000150 | Wood Tar and Pitch Production Kiln | 1314 | 466 | 238 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Fuel_Biomass_015.blend) · [Runtime GLB](../../assets/runtime/buildings/Fuel_Biomass_015.glb) · [Actual intact contact sheet](../../assets/qa/fuel_biomass_015_contact.jpg) · [Actual condition sheet](../../assets/qa/fuel_biomass_015_states.jpg) · [R3 map atlas](../../assets/runtime/map_icons/Fuel_Biomass_015_map.png) · [QA manifest](../../assets/qa/fuel_biomass_015_manifest.json) · [Authoring script](../../assets/authoring/fuel_biomass_015.py) · [State QA render](../../assets/authoring/render_fuel_biomass_015_states.py). 10 primary assets; R0 302–1664 triangles. Actual Godot import matches 60 unique mesh hashes and zero degenerate geometry. No gameplay or physical Android FPS claim.


## ✅ Created primary exterior shells (Batch 016: Woodcraft and Manufacturing 016)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-000151 | Primitive Woodworking Shelter | 1054 | 392 | 240 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000152 | Carpenter's Workshop | 1570 | 728 | 240 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000153 | Wooden Tool Workshop | 1156 | 628 | 239 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000154 | Furniture Workshop | 1648 | 770 | 238 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000155 | Wooden Container Workshop | 1512 | 768 | 237 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000156 | Cart and Wagon Workshop | 1516 | 766 | 209 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000157 | Wooden Boatbuilding Yard | 1726 | 478 | 238 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000158 | Timber Frame Construction Workshop | 1312 | 360 | 240 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000159 | Plywood and Veneer Factory | 844 | 788 | 240 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000160 | Engineered Timber Manufacturing Plant | 568 | 536 | 240 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Woodcraft_Manufacturing_016.blend) · [Runtime GLB](../../assets/runtime/buildings/Woodcraft_Manufacturing_016.glb) · [Actual intact contact sheet](../../assets/qa/woodcraft_manufacturing_016_contact.jpg) · [Actual condition sheet](../../assets/qa/woodcraft_manufacturing_016_states.jpg) · [R3 map atlas](../../assets/runtime/map_icons/Woodcraft_Manufacturing_016_map.png) · [QA manifest](../../assets/qa/woodcraft_manufacturing_016_manifest.json) · [Authoring script](../../assets/authoring/woodcraft_manufacturing_016.py) · [State QA render](../../assets/authoring/render_woodcraft_manufacturing_016_states.py). 10 primary assets; R0 568–1726 triangles. Actual Godot import matches 60 unique mesh hashes and zero degenerate geometry. No gameplay or physical Android FPS claim.


## ✅ Created primary exterior shells (Batch 017: Geological Gathering 017)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-000161 | Surface Stone Gathering Camp | 592 | 378 | 230 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000162 | River Pebble Collection Station | 1038 | 472 | 240 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000163 | Flint Nodule Gathering Shelter | 498 | 260 | 164 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000164 | Obsidian Collection Camp | 1136 | 524 | 240 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000165 | Coastal Cobble Sorting Yard | 1152 | 480 | 240 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000166 | Desert Surface Mineral Camp | 532 | 392 | 224 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000167 | Mountain Scree Collection Shelter | 1092 | 428 | 238 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000168 | Clay Hand-Digging Pit | 353 | 335 | 173 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000169 | River Sand Gathering Yard | 1078 | 320 | 248 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000170 | Salt Flat Harvesting Station | 1056 | 358 | 250 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Geological_Gathering_017.blend) · [Runtime GLB](../../assets/runtime/buildings/Geological_Gathering_017.glb) · [Actual intact contact sheet](../../assets/qa/geological_gathering_017_contact.jpg) · [Actual condition sheet](../../assets/qa/geological_gathering_017_states.jpg) · [R3 map atlas](../../assets/runtime/map_icons/Geological_Gathering_017_map.png) · [QA manifest](../../assets/qa/geological_gathering_017_manifest.json) · [Authoring script](../../assets/authoring/geological_gathering_017.py) · [State QA render](../../assets/authoring/render_geological_gathering_017_states.py). 10 primary assets; R0 353–1152 triangles. Actual Godot import matches 60 unique mesh hashes and zero degenerate geometry. No gameplay or physical Android FPS claim.


## ✅ Created primary exterior shells (Batch 018: Quarry Exteriors 018)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-000171 | Primitive Bedrock Quarry | 618 | 434 | 240 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000172 | Limestone Quarry | 362 | 310 | 218 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000173 | Sandstone Quarry | 374 | 322 | 218 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000174 | Granite Quarry | 766 | 498 | 240 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000175 | Marble Quarry | 304 | 256 | 184 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000176 | Slate Quarry | 374 | 322 | 218 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000177 | Basalt Quarry | 778 | 522 | 238 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000178 | Gypsum Extraction Pit | 318 | 216 | 152 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000179 | Chalk Quarry | 430 | 330 | 234 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000180 | Industrial Aggregate Quarry | 884 | 604 | 239 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Quarry_Exteriors_018.blend) · [Runtime GLB](../../assets/runtime/buildings/Quarry_Exteriors_018.glb) · [Actual intact contact sheet](../../assets/qa/quarry_exteriors_018_contact.jpg) · [Actual condition sheet](../../assets/qa/quarry_exteriors_018_states.jpg) · [R3 map atlas](../../assets/runtime/map_icons/Quarry_Exteriors_018_map.png) · [QA manifest](../../assets/qa/quarry_exteriors_018_manifest.json) · [Authoring script](../../assets/authoring/quarry_exteriors_018.py) · [State QA render](../../assets/authoring/render_quarry_exteriors_018_states.py). 10 primary assets; R0 304–884 triangles. Actual Godot import matches 60 unique mesh hashes and zero degenerate geometry. No gameplay or physical Android FPS claim.


## ✅ Created primary exterior shells (Batch 019: Mining Exteriors 019)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-000181 | Alluvial Gold Panning Camp | 1078 | 420 | 240 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000182 | Shallow Copper Ore Pit | 404 | 264 | 168 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000183 | Tin Ore Streamworks | 1126 | 338 | 240 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000184 | Iron Ore Surface Mine | 478 | 310 | 198 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000185 | Coal Drift Mine | 466 | 326 | 230 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000186 | Primitive Shaft Mine | 1246 | 422 | 240 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000187 | Deep Underground Ore Mine | 576 | 440 | 240 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000188 | Open-Pit Metal Mine | 426 | 258 | 134 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000189 | Gemstone Prospecting Station | 513 | 425 | 219 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000190 | Sulfur Collection Station | 480 | 364 | 219 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Mining_Exteriors_019.blend) · [Runtime GLB](../../assets/runtime/buildings/Mining_Exteriors_019.glb) · [Actual intact contact sheet](../../assets/qa/mining_exteriors_019_contact.jpg) · [Actual condition sheet](../../assets/qa/mining_exteriors_019_states.jpg) · [R3 map atlas](../../assets/runtime/map_icons/Mining_Exteriors_019_map.png) · [QA manifest](../../assets/qa/mining_exteriors_019_manifest.json) · [Authoring script](../../assets/authoring/mining_exteriors_019.py) · [State QA render](../../assets/authoring/render_mining_exteriors_019_states.py). 10 primary assets; R0 404–1246 triangles. Actual Godot import matches 60 unique mesh hashes and zero degenerate geometry. No gameplay or physical Android FPS claim.


## ✅ Created primary exterior shells (Batch 020: Mineral Workshops 020)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-000191 | Ore Sorting Shelter | 1034 | 426 | 238 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000192 | Ore Crushing Yard | 572 | 340 | 204 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000193 | Ore Washing Station | 1186 | 394 | 240 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000194 | Gravity Mineral Separation Mill | 1688 | 768 | 240 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000195 | Stonecutting Workshop | 1324 | 476 | 240 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000196 | Stone Polishing Workshop | 1242 | 574 | 240 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000197 | Gravel Screening Yard | 1792 | 768 | 228 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000198 | Clay Refining and Settling Yard | 1174 | 370 | 240 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000199 | Mineral Assay Laboratory | 1520 | 768 | 240 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000200 | Mineral Concentrate Storage Depot | 2132 | 768 | 223 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Mineral_Workshops_020.blend) · [Runtime GLB](../../assets/runtime/buildings/Mineral_Workshops_020.glb) · [Actual intact contact sheet](../../assets/qa/mineral_workshops_020_contact.jpg) · [Actual condition sheet](../../assets/qa/mineral_workshops_020_states.jpg) · [R3 map atlas](../../assets/runtime/map_icons/Mineral_Workshops_020_map.png) · [QA manifest](../../assets/qa/mineral_workshops_020_manifest.json) · [Authoring script](../../assets/authoring/mineral_workshops_020.py) · [State QA render](../../assets/authoring/render_mineral_workshops_020_states.py). 10 primary assets; R0 572–2132 triangles. Actual Godot import matches 60 unique mesh hashes and zero degenerate geometry. No gameplay or physical Android FPS claim.


## ✅ Created primary exterior shells (Batch 021: Metallurgy Furnace 021)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-000201 | Copper Smelting Furnace | 724 | 190 | 156 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000202 | Tin Smelting Furnace | 810 | 294 | 218 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000203 | Bronze Smelting Furnace | 1086 | 292 | 192 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000204 | Iron Smelting Furnace | 1690 | 680 | 240 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000205 | Steel Smelting Furnace | 778 | 742 | 240 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000206 | Lead Smelting Furnace | 1498 | 712 | 240 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000207 | Zinc Smelting Furnace | 1082 | 242 | 190 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000208 | Silver Smelting Furnace | 1360 | 536 | 240 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000209 | Gold Smelting Furnace | 1336 | 600 | 240 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000210 | Aluminum Smelting Furnace | 1116 | 768 | 236 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Metallurgy_Furnace_021.blend) · [Runtime GLB](../../assets/runtime/buildings/Metallurgy_Furnace_021.glb) · [Actual intact contact sheet](../../assets/qa/metallurgy_furnace_021_contact.jpg) · [Actual condition sheet](../../assets/qa/metallurgy_furnace_021_states.jpg) · [R3 map atlas](../../assets/runtime/map_icons/Metallurgy_Furnace_021_map.png) · [QA manifest](../../assets/qa/metallurgy_furnace_021_manifest.json) · [Authoring script](../../assets/authoring/metallurgy_furnace_021.py) · [State QA render](../../assets/authoring/render_metallurgy_furnace_021_states.py). 10 primary assets; R0 724–1690 triangles. Actual Godot import matches 60 unique mesh hashes and zero degenerate geometry. No gameplay or physical Android FPS claim.


## ✅ Created primary exterior shells (Batch 022: Metal Refining 022)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-000211 | Copper Refining Works | 1322 | 312 | 174 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000212 | Tin Refining Works | 1202 | 254 | 142 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000213 | Bronze Refining Works | 1282 | 230 | 128 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000214 | Iron Refining Works | 1528 | 388 | 206 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000215 | Steel Refining Works | 1644 | 392 | 180 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000216 | Lead Refining Works | 636 | 240 | 170 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000217 | Zinc Refining Works | 1170 | 300 | 108 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000218 | Silver Refining Works | 1224 | 258 | 182 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000219 | Gold Refining Works | 612 | 216 | 158 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000220 | Aluminum Refining Works | 1498 | 380 | 192 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Metal_Refining_022.blend) · [Runtime GLB](../../assets/runtime/buildings/Metal_Refining_022.glb) · [Actual intact contact sheet](../../assets/qa/metal_refining_022_contact.jpg) · [Actual condition sheet](../../assets/qa/metal_refining_022_states.jpg) · [R3 map atlas](../../assets/runtime/map_icons/Metal_Refining_022_map.png) · [QA manifest](../../assets/qa/metal_refining_022_manifest.json) · [Authoring script](../../assets/authoring/metal_refining_022.py) · [State QA render](../../assets/authoring/render_metal_refining_022_states.py). 10 primary assets; R0 612–1644 triangles. Actual Godot import matches 60 unique mesh hashes and zero degenerate geometry. No gameplay or physical Android FPS claim.

Batch 022 also includes [actual R1/R2 contact sheet](../../assets/qa/metal_refining_022_lods.jpg) and [reproducible LOD QA renderer](../../assets/authoring/render_metal_refining_022_lods.py). R1 216–392 triangles; R2 108–206. Rejecting first attempt with duplicated LOD geometry reduced cost while maintaining silhouette.


## ✅ Created primary exterior shells (Batch 023: Casting Foundries 023)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-000221 | Copper Casting Foundry | 1104 | 286 | 184 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000222 | Tin Casting Foundry | 702 | 228 | 150 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000223 | Bronze Casting Foundry | 1126 | 368 | 242 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000224 | Iron Casting Foundry | 1140 | 294 | 162 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000225 | Steel Casting Foundry | 1642 | 512 | 212 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000226 | Lead Casting Foundry | 866 | 220 | 144 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000227 | Zinc Casting Foundry | 1590 | 410 | 198 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000228 | Silver Casting Foundry | 1008 | 274 | 184 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000229 | Gold Casting Foundry | 780 | 252 | 170 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000230 | Aluminum Casting Foundry | 1886 | 472 | 158 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Casting_Foundries_023.blend) · [Runtime GLB](../../assets/runtime/buildings/Casting_Foundries_023.glb) · [Actual intact contact sheet](../../assets/qa/casting_foundries_023_contact.jpg) · [Actual condition sheet](../../assets/qa/casting_foundries_023_states.jpg) · [R3 map atlas](../../assets/runtime/map_icons/Casting_Foundries_023_map.png) · [QA manifest](../../assets/qa/casting_foundries_023_manifest.json) · [Authoring script](../../assets/authoring/casting_foundries_023.py) · [State QA render](../../assets/authoring/render_casting_foundries_023_states.py). 10 primary assets; R0 702–1886 triangles. Actual Godot import matches 60 unique mesh hashes and zero degenerate geometry. No gameplay or physical Android FPS claim.

Batch 023 includes [actual intermediate/far LOD comparisons](../../assets/qa/casting_foundries_023_lods.jpg) and [LOD QA renderer](../../assets/authoring/render_casting_foundries_023_lods.py). R1 220–512 and R2 144–242 triangles.

### Cross-pack mesh budget audit (230 buildings)

[Machine-readable audited counts and priority queue](building_mesh_budget_audit_230.json). The 230 R0, 230 R1 and 230 R2 records independently have unique recorded geometry hashes, zero recorded degenerate triangles, and all R0 meshes have <=2500 triangles. 22 earlier R1 meshes are above the provisional 800-triangle target and 122 earlier R2 meshes above the 250-triangle target. These are usable checked primary exteriors with lower-LOD budget work outstanding, not proof of finished dense-scene optimization. Refine those earlier representations without changing primary source designs; visually verify after simplification and do not inflate primary counts. Physical 3 GB Android FPS and thermal profiling remain outstanding.

### Distance optimization progress — original batch 014–021 revisions

[Verified revised LOD registry](distance_lod_progress_230.json): 53 earlier distance meshes now meet target (R1/R2 remaining above target: 14/77). The 8 original Blender source packs and GLBs were revised in place, keeping original masters, unaffected runtime mesh hashes, atlas bytes, original IDs and primary counts. Actual Godot import and before/after round-trip renders at two angles confirmed. No additional primary asset count or physical device FPS claim.

### Distance optimization progress — original batch 001–013 revisions

89 additional earlier R1/R2 meshes now meet target. Across 230 original buildings, 142 of 144 previously over-budget distance meshes have been revised and verified. All but BLD-000033 well R1/R2 now meet proposed triangle caps; retained its original versions when far mesh failed silhouette fidelity and revised mid mesh would have broken ordered LOD sizes. Original masters, packed images and unchanged runtime mesh hashes matched; actual two-angle GLB render review and Godot import passed. See [revision result and remaining queue](distance_lod_progress_230.json). No game-level Android FPS claim.


## ✅ Created primary exterior shells (Batch 024: Forging Workshops 024)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-000231 | Copper Forging Workshop | 830 | 250 | 184 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000232 | Tin Forging Workshop | 750 | 182 | 134 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000233 | Bronze Forging Workshop | 1258 | 318 | 220 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000234 | Iron Forging Workshop | 1366 | 330 | 184 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000235 | Steel Forging Workshop | 1632 | 388 | 196 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000236 | Lead Forging Workshop | 574 | 220 | 170 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000237 | Zinc Forging Workshop | 872 | 248 | 122 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000238 | Silver Forging Workshop | 998 | 240 | 148 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000239 | Gold Forging Workshop | 590 | 144 | 120 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000240 | Aluminum Forging Workshop | 1788 | 464 | 222 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Forging_Workshops_024.blend) · [Runtime GLB](../../assets/runtime/buildings/Forging_Workshops_024.glb) · [Actual intact contact sheet](../../assets/qa/forging_workshops_024_contact.jpg) · [Actual condition sheet](../../assets/qa/forging_workshops_024_states.jpg) · [R3 map atlas](../../assets/runtime/map_icons/Forging_Workshops_024_map.png) · [QA manifest](../../assets/qa/forging_workshops_024_manifest.json) · [Authoring script](../../assets/authoring/forging_workshops_024.py) · [State QA render](../../assets/authoring/render_forging_workshops_024_states.py). 10 primary assets; R0 574–1788 triangles. Actual Godot import matches 60 unique mesh hashes and zero degenerate geometry. No gameplay or physical Android FPS claim.

Batch 024 also includes [actual intermediate/far LOD comparisons](../../assets/qa/forging_workshops_024_lods.jpg) and [LOD QA renderer](../../assets/authoring/render_forging_workshops_024_lods.py). R1 144–464 and R2 120–222 triangles.

### Well intermediate tier refinement

BLD-000033 R1 is now 769 triangles with actual 2-angle pass, original R2 was retained at 750 in this historical revision until a later silhouette-preserving far proxy passed. [Actual well R1 comparison](../../assets/qa/distance_lod_004_well_mid_comparison.jpg). 143/144 prior over-budget distance variants corrected. No new primary count for this refinement; only the far well remained above the provisional cap at this historical 230-building audit; see the current controlled repair below.


## ✅ Created primary exterior shells (Batch 025: Metal Finishing 025)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-000241 | Copper Metal Finishing Works | 728 | 230 | 152 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000242 | Tin Metal Finishing Works | 430 | 118 | 78 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000243 | Bronze Metal Finishing Works | 1156 | 290 | 188 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000244 | Iron Metal Finishing Works | 1346 | 332 | 180 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000245 | Steel Metal Finishing Works | 1206 | 312 | 132 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000246 | Lead Metal Finishing Works | 754 | 256 | 170 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000247 | Zinc Metal Finishing Works | 1128 | 224 | 90 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000248 | Silver Metal Finishing Works | 680 | 194 | 116 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000249 | Gold Metal Finishing Works | 750 | 256 | 134 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000250 | Aluminum Metal Finishing Works | 1600 | 460 | 212 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Metal_Finishing_025.blend) · [Runtime GLB](../../assets/runtime/buildings/Metal_Finishing_025.glb) · [Actual intact contact sheet](../../assets/qa/metal_finishing_025_contact.jpg) · [Actual condition sheet](../../assets/qa/metal_finishing_025_states.jpg) · [R3 map atlas](../../assets/runtime/map_icons/Metal_Finishing_025_map.png) · [QA manifest](../../assets/qa/metal_finishing_025_manifest.json) · [Authoring script](../../assets/authoring/metal_finishing_025.py) · [State QA render](../../assets/authoring/render_metal_finishing_025_states.py). 10 primary assets; R0 430–1600 triangles. Actual Godot import matches 60 unique mesh hashes and zero degenerate geometry. No gameplay or physical Android FPS claim.

Batch 025 includes [actual intermediate/far LOD comparisons](../../assets/qa/metal_finishing_025_lods.jpg) and [LOD renderer](../../assets/authoring/render_metal_finishing_025_lods.py). R1 118–460 and R2 78–212 triangles.


## ✅ Created primary exterior shells (Batch 026: Clay Preparation 026)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-000251 | Adobe Clay Preparation Yard | 298 | 232 | 114 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000252 | Fired Clay Clay Preparation Yard | 512 | 280 | 158 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000253 | Terracotta Clay Preparation Yard | 896 | 282 | 193 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000254 | Stoneware Clay Preparation Yard | 920 | 282 | 102 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000255 | Porcelain Clay Preparation Yard | 630 | 270 | 96 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000256 | Refractory Clay Clay Preparation Yard | 1052 | 352 | 126 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000257 | Lime Clay Preparation Yard | 342 | 200 | 144 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000258 | Gypsum Clay Preparation Yard | 854 | 332 | 174 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000259 | Concrete Clay Preparation Yard | 876 | 360 | 140 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000260 | Composite Masonry Clay Preparation Yard | 1608 | 396 | 178 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Clay_Preparation_026.blend) · [Runtime GLB](../../assets/runtime/buildings/Clay_Preparation_026.glb) · [Actual intact contact sheet](../../assets/qa/clay_preparation_026_contact.jpg) · [Actual condition sheet](../../assets/qa/clay_preparation_026_states.jpg) · [R3 map atlas](../../assets/runtime/map_icons/Clay_Preparation_026_map.png) · [QA manifest](../../assets/qa/clay_preparation_026_manifest.json) · [Authoring script](../../assets/authoring/clay_preparation_026.py) · [State QA render](../../assets/authoring/render_clay_preparation_026_states.py). 10 primary assets; R0 298–1608 triangles. Actual Godot import matches 60 unique mesh hashes and zero degenerate geometry. No gameplay or physical Android FPS claim.


## ✅ Created primary exterior shells (Batch 027: Kiln Complexes 027)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-000261 | Adobe Kiln Complex | 450 | 184 | 144 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000262 | Fired Clay Kiln Complex | 477 | 251 | 161 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000263 | Terracotta Kiln Complex | 346 | 222 | 122 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000264 | Stoneware Kiln Complex | 800 | 218 | 68 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000265 | Porcelain Kiln Complex | 444 | 318 | 168 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000266 | Refractory Kiln Complex | 1044 | 258 | 98 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000267 | Lime Kiln Complex | 221 | 157 | 107 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000268 | Gypsum Kiln Complex | 820 | 198 | 64 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000269 | Concrete Kiln Complex | 1088 | 238 | 102 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000270 | Composite Masonry Kiln Complex | 1622 | 392 | 164 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Kiln_Complexes_027.blend) · [Runtime GLB](../../assets/runtime/buildings/Kiln_Complexes_027.glb) · [Actual intact contact sheet](../../assets/qa/kiln_complexes_027_contact.jpg) · [Actual condition sheet](../../assets/qa/kiln_complexes_027_states.jpg) · [R3 map atlas](../../assets/runtime/map_icons/Kiln_Complexes_027_map.png) · [QA manifest](../../assets/qa/kiln_complexes_027_manifest.json) · [Authoring script](../../assets/authoring/kiln_complexes_027.py) · [State QA render](../../assets/authoring/render_kiln_complexes_027_states.py). 10 primary assets; R0 221–1622 triangles. Actual Godot import matches 60 unique mesh hashes and zero degenerate geometry. No gameplay or physical Android FPS claim.


## ✅ Created primary exterior shells (Batch 028: Masonry Brickworks 028)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-000271 | Adobe Brickworks | 778 | 256 | 170 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000272 | Fired Clay Brickworks | 1558 | 394 | 242 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000273 | Terracotta Brickworks | 1246 | 256 | 150 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000274 | Stoneware Brickworks | 736 | 226 | 128 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000275 | Porcelain Brickworks | 1574 | 344 | 186 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000276 | Refractory Brickworks | 1520 | 256 | 120 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000277 | Lime Brickworks | 1220 | 312 | 216 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000278 | Gypsum Brickworks | 1366 | 304 | 156 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000279 | Concrete Brickworks | 1540 | 400 | 182 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000280 | Composite Masonry Brickworks | 1866 | 452 | 218 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Masonry_Brickworks_028.blend) · [Runtime GLB](../../assets/runtime/buildings/Masonry_Brickworks_028.glb) · [Actual intact contact sheet](../../assets/qa/masonry_brickworks_028_contact.jpg) · [Actual condition sheet](../../assets/qa/masonry_brickworks_028_states.jpg) · [R3 map atlas](../../assets/runtime/map_icons/Masonry_Brickworks_028_map.png) · [QA manifest](../../assets/qa/masonry_brickworks_028_manifest.json) · [Authoring script](../../assets/authoring/masonry_brickworks_028.py) · [State QA render](../../assets/authoring/render_masonry_brickworks_028_states.py). 10 primary assets; R0 736–1866 triangles. Actual Godot import matches 60 unique mesh hashes and zero degenerate geometry. No gameplay or physical Android FPS claim.


## ✅ Created primary exterior shells (Batch 029: Tile Workshops 029)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-000281 | Adobe Tile Workshop | 758 | 128 | 78 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000282 | Fired Clay Tile Workshop | 974 | 192 | 114 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000283 | Terracotta Tile Workshop | 822 | 162 | 102 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000284 | Stoneware Tile Workshop | 1014 | 220 | 130 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000285 | Porcelain Tile Workshop | 1726 | 254 | 118 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000286 | Refractory Tile Workshop | 1172 | 284 | 156 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000287 | Lime Tile Workshop | 970 | 152 | 78 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000288 | Gypsum Tile Workshop | 1090 | 160 | 70 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000289 | Concrete Tile Workshop | 1610 | 294 | 148 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000290 | Composite Masonry Tile Workshop | 1858 | 372 | 186 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Tile_Workshops_029.blend) · [Runtime GLB](../../assets/runtime/buildings/Tile_Workshops_029.glb) · [Actual intact contact sheet](../../assets/qa/tile_workshops_029_contact.jpg) · [Actual condition sheet](../../assets/qa/tile_workshops_029_states.jpg) · [R3 map atlas](../../assets/runtime/map_icons/Tile_Workshops_029_map.png) · [QA manifest](../../assets/qa/tile_workshops_029_manifest.json) · [Authoring script](../../assets/authoring/tile_workshops_029.py) · [State QA render](../../assets/authoring/render_tile_workshops_029_states.py). 10 primary assets; R0 758–1858 triangles. Actual Godot import matches 60 unique mesh hashes and zero degenerate geometry. No gameplay or physical Android FPS claim.


## ✅ Created primary exterior shells (Batch 030: Masonry Works 030)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-000291 | Adobe Masonry Works | 322 | 148 | 110 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000292 | Fired Clay Masonry Works | 1124 | 228 | 126 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000293 | Terracotta Masonry Works | 1170 | 222 | 126 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000294 | Stoneware Masonry Works | 908 | 188 | 96 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000295 | Porcelain Masonry Works | 984 | 168 | 84 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000296 | Refractory Masonry Works | 1184 | 268 | 108 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000297 | Lime Masonry Works | 1026 | 240 | 170 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000298 | Gypsum Masonry Works | 1392 | 196 | 72 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000299 | Concrete Masonry Works | 1266 | 246 | 112 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000300 | Composite Masonry Masonry Works | 1690 | 280 | 114 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Masonry_Works_030.blend) · [Runtime GLB](../../assets/runtime/buildings/Masonry_Works_030.glb) · [Actual intact contact sheet](../../assets/qa/masonry_works_030_contact.jpg) · [Actual condition sheet](../../assets/qa/masonry_works_030_states.jpg) · [R3 map atlas](../../assets/runtime/map_icons/Masonry_Works_030_map.png) · [QA manifest](../../assets/qa/masonry_works_030_manifest.json) · [Authoring script](../../assets/authoring/masonry_works_030.py) · [State QA render](../../assets/authoring/render_masonry_works_030_states.py). 10 primary assets; R0 322–1690 triangles. Actual Godot import matches 60 unique mesh hashes and zero degenerate geometry. No gameplay or physical Android FPS claim.


## ✅ Created primary exterior shells (Batch 031: Grain Cleaning Mills 031)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-000301 | Wheat Cleaning Mill | 1102 | 262 | 80 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000302 | Barley Cleaning Mill | 988 | 336 | 126 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000303 | Rye Cleaning Mill | 1224 | 218 | 80 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000304 | Oat Cleaning Mill | 1508 | 408 | 108 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000305 | Rice Cleaning Mill | 920 | 378 | 172 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000306 | Maize Cleaning Mill | 1050 | 296 | 82 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000307 | Millet Cleaning Mill | 524 | 376 | 132 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000308 | Sorghum Cleaning Mill | 1566 | 370 | 184 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000309 | Buckwheat Cleaning Mill | 628 | 286 | 128 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000310 | Cassava Cleaning Mill | 828 | 340 | 168 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Grain_Cleaning_Mills_031.blend) · [Runtime GLB](../../assets/runtime/buildings/Grain_Cleaning_Mills_031.glb) · [Actual intact contact sheet](../../assets/qa/grain_cleaning_mills_031_contact.jpg) · [Actual condition sheet](../../assets/qa/grain_cleaning_mills_031_states.jpg) · [R3 map atlas](../../assets/runtime/map_icons/Grain_Cleaning_Mills_031_map.png) · [QA manifest](../../assets/qa/grain_cleaning_mills_031_manifest.json) · [Authoring script](../../assets/authoring/grain_cleaning_mills_031.py) · [State QA render](../../assets/authoring/render_grain_cleaning_mills_031_states.py). 10 primary assets; R0 524–1566 triangles. Actual Godot import matches 60 unique mesh hashes and zero degenerate geometry. No gameplay or physical Android FPS claim.


## ✅ Created primary exterior shells (Batch 032: Crop Grinding Mills 032)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-000311 | Wheat Grinding Mill | 1470 | 310 | 103 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000312 | Barley Grinding Mill | 698 | 226 | 139 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000313 | Rye Grinding Mill | 1168 | 322 | 107 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000314 | Oat Grinding Mill | 1482 | 312 | 134 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000315 | Rice Grinding Mill | 1492 | 558 | 235 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000316 | Maize Grinding Mill | 1982 | 384 | 168 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000317 | Millet Grinding Mill | 754 | 420 | 206 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000318 | Sorghum Grinding Mill | 1640 | 390 | 140 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000319 | Buckwheat Grinding Mill | 898 | 266 | 87 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000320 | Cassava Grinding Mill | 922 | 400 | 190 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Crop_Grinding_Mills_032.blend) · [Runtime GLB](../../assets/runtime/buildings/Crop_Grinding_Mills_032.glb) · [Actual intact contact sheet](../../assets/qa/crop_grinding_mills_032_contact.jpg) · [Actual condition sheet](../../assets/qa/crop_grinding_mills_032_states.jpg) · [R3 map atlas](../../assets/runtime/map_icons/Crop_Grinding_Mills_032_map.png) · [QA manifest](../../assets/qa/crop_grinding_mills_032_manifest.json) · [Authoring script](../../assets/authoring/crop_grinding_mills_032.py) · [State QA render](../../assets/authoring/render_crop_grinding_mills_032_states.py). 10 primary assets; R0 698–1982 triangles. Actual Godot import matches 60 unique mesh hashes and zero degenerate geometry. No gameplay or physical Android FPS claim.


## ✅ Created primary exterior shells (Batch 033: Fermentation Houses 033)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-000321 | Wheat Fermentation House | 836 | 246 | 96 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000322 | Barley Fermentation House | 1222 | 260 | 82 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000323 | Rye Fermentation House | 1174 | 260 | 82 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000324 | Oat Fermentation House | 1580 | 360 | 122 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000325 | Rice Fermentation House | 1652 | 476 | 236 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000326 | Maize Fermentation House | 1468 | 296 | 128 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000327 | Millet Fermentation House | 400 | 260 | 108 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000328 | Sorghum Fermentation House | 1562 | 336 | 138 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000329 | Buckwheat Fermentation House | 924 | 228 | 62 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000330 | Cassava Fermentation House | 1016 | 270 | 136 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Fermentation_Houses_033.blend) · [Runtime GLB](../../assets/runtime/buildings/Fermentation_Houses_033.glb) · [Actual intact contact sheet](../../assets/qa/fermentation_houses_033_contact.jpg) · [Actual condition sheet](../../assets/qa/fermentation_houses_033_states.jpg) · [R3 map atlas](../../assets/runtime/map_icons/Fermentation_Houses_033_map.png) · [QA manifest](../../assets/qa/fermentation_houses_033_manifest.json) · [Authoring script](../../assets/authoring/fermentation_houses_033.py) · [State QA render](../../assets/authoring/render_fermentation_houses_033_states.py). 10 primary assets; R0 400–1652 triangles. Actual Godot import matches 60 unique mesh hashes and zero degenerate geometry. No gameplay or physical Android FPS claim.


## ✅ Created primary exterior shells (Batch 034: Crop Baking Houses 034)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-000331 | Wheat Baking House | 1006 | 299 | 164 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000332 | Barley Baking House | 1002 | 328 | 230 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000333 | Rye Baking House | 1136 | 234 | 96 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000334 | Oat Baking House | 1204 | 356 | 206 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000335 | Rice Baking House | 1324 | 515 | 246 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000336 | Maize Baking House | 1032 | 340 | 226 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000337 | Millet Baking House | 586 | 377 | 196 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000338 | Sorghum Baking House | 1548 | 330 | 168 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000339 | Buckwheat Baking House | 702 | 235 | 166 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000340 | Cassava Baking House | 1384 | 431 | 198 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Crop_Baking_Houses_034.blend) · [Runtime GLB](../../assets/runtime/buildings/Crop_Baking_Houses_034.glb) · [Actual intact contact sheet](../../assets/qa/crop_baking_houses_034_contact.jpg) · [Actual condition sheet](../../assets/qa/crop_baking_houses_034_states.jpg) · [R3 map atlas](../../assets/runtime/map_icons/Crop_Baking_Houses_034_map.png) · [QA manifest](../../assets/qa/crop_baking_houses_034_manifest.json) · [Authoring script](../../assets/authoring/crop_baking_houses_034.py) · [State QA render](../../assets/authoring/render_crop_baking_houses_034_states.py). 10 primary assets; R0 586–1548 triangles. Actual Godot import matches 60 unique mesh hashes and zero degenerate geometry. No gameplay or physical Android FPS claim.


## ✅ Created primary exterior shells (Batch 035: Crop Food Packaging Works 035)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-000341 | Wheat Food Packaging Works | 1620 | 500 | 206 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000342 | Barley Food Packaging Works | 1746 | 354 | 128 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000343 | Rye Food Packaging Works | 1736 | 416 | 208 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000344 | Oat Food Packaging Works | 1778 | 332 | 130 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000345 | Rice Food Packaging Works | 1594 | 506 | 246 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000346 | Maize Food Packaging Works | 1800 | 382 | 158 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000347 | Millet Food Packaging Works | 1306 | 388 | 250 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000348 | Sorghum Food Packaging Works | 1856 | 556 | 246 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000349 | Buckwheat Food Packaging Works | 1314 | 398 | 234 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000350 | Cassava Food Packaging Works | 1826 | 518 | 242 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Crop_Food_Packaging_Works_035.blend) · [Runtime GLB](../../assets/runtime/buildings/Crop_Food_Packaging_Works_035.glb) · [Actual intact contact sheet](../../assets/qa/crop_food_packaging_works_035_contact.jpg) · [Actual condition sheet](../../assets/qa/crop_food_packaging_works_035_states.jpg) · [R3 map atlas](../../assets/runtime/map_icons/Crop_Food_Packaging_Works_035_map.png) · [QA manifest](../../assets/qa/crop_food_packaging_works_035_manifest.json) · [Authoring script](../../assets/authoring/crop_food_packaging_works_035.py) · [State QA render](../../assets/authoring/render_crop_food_packaging_works_035_states.py). 10 primary assets; R0 1306–1856 triangles. Actual Godot import matches 60 unique mesh hashes and zero degenerate geometry. No gameplay or physical Android FPS claim.


## ✅ Created primary exterior shells (Batch 036: Animal Processing Shelters 036)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-000351 | Cattle Processing Shelter | 1042 | 476 | 246 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000352 | Sheep Processing Shelter | 474 | 384 | 242 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000353 | Goat Processing Shelter | 1216 | 470 | 246 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000354 | Pig Processing Shelter | 1608 | 430 | 222 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000355 | Deer Processing Shelter | 788 | 410 | 248 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000356 | Poultry Processing Shelter | 1244 | 368 | 168 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000357 | Fish Processing Shelter | 1144 | 644 | 250 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000358 | Shellfish Processing Shelter | 1236 | 516 | 226 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000359 | Rabbit Processing Shelter | 744 | 318 | 140 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000360 | Camel Processing Shelter | 906 | 412 | 250 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Animal_Processing_Shelters_036.blend) · [Runtime GLB](../../assets/runtime/buildings/Animal_Processing_Shelters_036.glb) · [Actual intact contact sheet](../../assets/qa/animal_processing_shelters_036_contact.jpg) · [Actual condition sheet](../../assets/qa/animal_processing_shelters_036_states.jpg) · [R3 map atlas](../../assets/runtime/map_icons/Animal_Processing_Shelters_036_map.png) · [QA manifest](../../assets/qa/animal_processing_shelters_036_manifest.json) · [Authoring script](../../assets/authoring/animal_processing_shelters_036.py) · [State QA render](../../assets/authoring/render_animal_processing_shelters_036_states.py). 10 primary assets; R0 474–1608 triangles. Actual Godot import matches 60 unique mesh hashes and zero degenerate geometry. No gameplay or physical Android FPS claim.


## ✅ Created primary exterior shells (Batch 037: Animal Preservation Houses 037)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-000361 | Cattle Preservation House | 1266 | 424 | 178 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000362 | Sheep Preservation House | 1368 | 350 | 92 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000363 | Goat Preservation House | 1074 | 384 | 150 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000364 | Pig Preservation House | 1770 | 496 | 222 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000365 | Deer Preservation House | 940 | 310 | 170 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000366 | Poultry Preservation House | 1644 | 504 | 144 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000367 | Fish Preservation House | 1564 | 494 | 236 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000368 | Shellfish Preservation House | 1134 | 282 | 138 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000369 | Rabbit Preservation House | 718 | 258 | 94 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000370 | Camel Preservation House | 2088 | 628 | 246 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Animal_Preservation_Houses_037.blend) · [Runtime GLB](../../assets/runtime/buildings/Animal_Preservation_Houses_037.glb) · [Actual intact contact sheet](../../assets/qa/animal_preservation_houses_037_contact.jpg) · [Actual condition sheet](../../assets/qa/animal_preservation_houses_037_states.jpg) · [R3 map atlas](../../assets/runtime/map_icons/Animal_Preservation_Houses_037_map.png) · [QA manifest](../../assets/qa/animal_preservation_houses_037_manifest.json) · [Authoring script](../../assets/authoring/animal_preservation_houses_037.py) · [State QA render](../../assets/authoring/render_animal_preservation_houses_037_states.py). 10 primary assets; R0 718–2088 triangles. Actual Godot import matches 60 unique mesh hashes and zero degenerate geometry. No gameplay or physical Android FPS claim.


## ✅ Created primary exterior shells (Batch 038: Animal Fat and Oil Works 038)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-000371 | Cattle Fat and Oil Works | 1580 | 464 | 174 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000372 | Sheep Fat and Oil Works | 1480 | 486 | 234 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000373 | Goat Fat and Oil Works | 622 | 544 | 172 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000374 | Pig Fat and Oil Works | 1778 | 504 | 226 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000375 | Deer Fat and Oil Works | 1020 | 482 | 192 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000376 | Poultry Fat and Oil Works | 1554 | 512 | 136 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000377 | Fish Fat and Oil Works | 1384 | 398 | 250 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000378 | Shellfish Fat and Oil Works | 2140 | 528 | 246 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000379 | Rabbit Fat and Oil Works | 1352 | 508 | 224 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000380 | Camel Fat and Oil Works | 1632 | 660 | 248 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Animal_Fat_Oil_Works_038.blend) · [Runtime GLB](../../assets/runtime/buildings/Animal_Fat_Oil_Works_038.glb) · [Actual intact contact sheet](../../assets/qa/animal_fat_oil_works_038_contact.jpg) · [Actual condition sheet](../../assets/qa/animal_fat_oil_works_038_states.jpg) · [R3 map atlas](../../assets/runtime/map_icons/Animal_Fat_Oil_Works_038_map.png) · [QA manifest](../../assets/qa/animal_fat_oil_works_038_manifest.json) · [Authoring script](../../assets/authoring/animal_fat_oil_works_038.py) · [State QA render](../../assets/authoring/render_animal_fat_oil_works_038_states.py). 10 primary assets; R0 622–2140 triangles. Actual Godot import matches 60 unique mesh hashes and zero degenerate geometry. No gameplay or physical Android FPS claim.


## ✅ Created primary exterior shells (Batch 039: Animal Protein Processing Works 039)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-000381 | Cattle Protein Processing Works | 1470 | 420 | 166 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000382 | Sheep Protein Processing Works | 1052 | 254 | 96 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000383 | Goat Protein Processing Works | 1542 | 410 | 176 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000384 | Pig Protein Processing Works | 2202 | 544 | 230 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000385 | Deer Protein Processing Works | 1372 | 278 | 104 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000386 | Poultry Protein Processing Works | 1852 | 470 | 154 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000387 | Fish Protein Processing Works | 1886 | 656 | 150 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000388 | Shellfish Protein Processing Works | 1960 | 440 | 180 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000389 | Rabbit Protein Processing Works | 1064 | 332 | 192 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000390 | Camel Protein Processing Works | 1808 | 608 | 244 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Animal_Protein_Processing_Works_039.blend) · [Runtime GLB](../../assets/runtime/buildings/Animal_Protein_Processing_Works_039.glb) · [Actual intact contact sheet](../../assets/qa/animal_protein_processing_works_039_contact.jpg) · [Actual condition sheet](../../assets/qa/animal_protein_processing_works_039_states.jpg) · [R3 map atlas](../../assets/runtime/map_icons/Animal_Protein_Processing_Works_039_map.png) · [QA manifest](../../assets/qa/animal_protein_processing_works_039_manifest.json) · [Authoring script](../../assets/authoring/animal_protein_processing_works_039.py) · [State QA render](../../assets/authoring/render_animal_protein_processing_works_039_states.py). 10 primary assets; R0 1052–2202 triangles. Actual Godot import matches 60 unique mesh hashes and zero degenerate geometry. No gameplay or physical Android FPS claim.


## ✅ Created primary exterior shells (Batch 040: Animal Byproduct Workshops 040)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-000391 | Cattle Byproduct Workshop | 1420 | 556 | 248 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000392 | Sheep Byproduct Workshop | 1468 | 562 | 250 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000393 | Goat Byproduct Workshop | 802 | 316 | 134 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000394 | Pig Byproduct Workshop | 1518 | 484 | 242 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000395 | Deer Byproduct Workshop | 1084 | 326 | 150 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000396 | Poultry Byproduct Workshop | 1644 | 470 | 242 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000397 | Fish Byproduct Workshop | 866 | 344 | 158 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000398 | Shellfish Byproduct Workshop | 1164 | 564 | 244 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000399 | Rabbit Byproduct Workshop | 562 | 316 | 138 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000400 | Camel Byproduct Workshop | 1696 | 528 | 250 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Animal_Byproduct_Workshops_040.blend) · [Runtime GLB](../../assets/runtime/buildings/Animal_Byproduct_Workshops_040.glb) · [Actual intact contact sheet](../../assets/qa/animal_byproduct_workshops_040_contact.jpg) · [Actual condition sheet](../../assets/qa/animal_byproduct_workshops_040_states.jpg) · [R3 map atlas](../../assets/runtime/map_icons/Animal_Byproduct_Workshops_040_map.png) · [QA manifest](../../assets/qa/animal_byproduct_workshops_040_manifest.json) · [Authoring script](../../assets/authoring/animal_byproduct_workshops_040.py) · [State QA render](../../assets/authoring/render_animal_byproduct_workshops_040_states.py). 10 primary assets; R0 562–1696 triangles. Actual Godot import matches 60 unique mesh hashes and zero degenerate geometry. No gameplay or physical Android FPS claim.


## ✅ Created primary exterior shells (Batch 041: Fiber Preparation Houses 041)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-000401 | Flax Fiber Preparation House | 1178 | 358 | 136 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000402 | Hemp Fiber Preparation House | 832 | 308 | 150 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000403 | Cotton Fiber Preparation House | 1342 | 464 | 204 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000404 | Wool Fiber Preparation House | 1102 | 402 | 182 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000405 | Silk Fiber Preparation House | 1308 | 312 | 156 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000406 | Jute Fiber Preparation House | 1308 | 490 | 186 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000407 | Ramie Fiber Preparation House | 1338 | 522 | 170 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000408 | Nettle Fiber Preparation House | 376 | 304 | 116 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000409 | Bamboo Fiber Fiber Preparation House | 1596 | 538 | 242 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000410 | Synthetic Fiber Fiber Preparation House | 1678 | 532 | 242 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Fiber_Preparation_Houses_041.blend) · [Runtime GLB](../../assets/runtime/buildings/Fiber_Preparation_Houses_041.glb) · [Actual intact contact sheet](../../assets/qa/fiber_preparation_houses_041_contact.jpg) · [Actual condition sheet](../../assets/qa/fiber_preparation_houses_041_states.jpg) · [R3 map atlas](../../assets/runtime/map_icons/Fiber_Preparation_Houses_041_map.png) · [QA manifest](../../assets/qa/fiber_preparation_houses_041_manifest.json) · [Authoring script](../../assets/authoring/fiber_preparation_houses_041.py) · [State QA render](../../assets/authoring/render_fiber_preparation_houses_041_states.py). 10 primary assets; R0 376–1678 triangles. Actual Godot import matches 60 unique mesh hashes and zero degenerate geometry. No gameplay or physical Android FPS claim.


## ✅ Created primary exterior shells (Batch 042: Spinning Workshops 042)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-000411 | Flax Spinning Workshop | 970 | 272 | 124 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000412 | Hemp Spinning Workshop | 1826 | 506 | 230 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000413 | Cotton Spinning Workshop | 2008 | 408 | 164 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000414 | Wool Spinning Workshop | 1284 | 286 | 120 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000415 | Silk Spinning Workshop | 1018 | 292 | 122 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000416 | Jute Spinning Workshop | 1696 | 298 | 112 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000417 | Ramie Spinning Workshop | 1778 | 560 | 172 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000418 | Nettle Spinning Workshop | 644 | 224 | 72 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000419 | Bamboo Fiber Spinning Workshop | 1096 | 286 | 104 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000420 | Synthetic Fiber Spinning Workshop | 2214 | 574 | 172 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Spinning_Workshops_042.blend) · [Runtime GLB](../../assets/runtime/buildings/Spinning_Workshops_042.glb) · [Actual intact contact sheet](../../assets/qa/spinning_workshops_042_contact.jpg) · [Actual condition sheet](../../assets/qa/spinning_workshops_042_states.jpg) · [R3 map atlas](../../assets/runtime/map_icons/Spinning_Workshops_042_map.png) · [QA manifest](../../assets/qa/spinning_workshops_042_manifest.json) · [Authoring script](../../assets/authoring/spinning_workshops_042.py) · [State QA render](../../assets/authoring/render_spinning_workshops_042_states.py). 10 primary assets; R0 644–2214 triangles. Actual Godot import matches 60 unique mesh hashes and zero degenerate geometry. No gameplay or physical Android FPS claim.


## ✅ Created primary exterior shells (Batch 043: Weaving Halls 043)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-000421 | Flax Weaving Hall | 1520 | 444 | 188 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000422 | Hemp Weaving Hall | 1562 | 334 | 104 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000423 | Cotton Weaving Hall | 2086 | 350 | 78 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000424 | Wool Weaving Hall | 800 | 214 | 54 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000425 | Silk Weaving Hall | 1746 | 318 | 90 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000426 | Jute Weaving Hall | 2026 | 454 | 146 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000427 | Ramie Weaving Hall | 1242 | 370 | 172 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000428 | Nettle Weaving Hall | 664 | 266 | 112 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000429 | Bamboo Fiber Weaving Hall | 732 | 354 | 216 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000430 | Synthetic Fiber Weaving Hall | 1388 | 482 | 176 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Weaving_Halls_043.blend) · [Runtime GLB](../../assets/runtime/buildings/Weaving_Halls_043.glb) · [Actual intact contact sheet](../../assets/qa/weaving_halls_043_contact.jpg) · [Actual condition sheet](../../assets/qa/weaving_halls_043_states.jpg) · [R3 map atlas](../../assets/runtime/map_icons/Weaving_Halls_043_map.png) · [QA manifest](../../assets/qa/weaving_halls_043_manifest.json) · [Authoring script](../../assets/authoring/weaving_halls_043.py) · [State QA render](../../assets/authoring/render_weaving_halls_043_states.py). 10 primary assets; R0 664–2086 triangles. Actual Godot import matches 60 unique mesh hashes and zero degenerate geometry. No gameplay or physical Android FPS claim.


## ✅ Created primary exterior shells (Batch 044: Dyeing Houses 044)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-000431 | Flax Dyeing House | 1226 | 374 | 160 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000432 | Hemp Dyeing House | 1412 | 362 | 187 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000433 | Cotton Dyeing House | 1764 | 398 | 128 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000434 | Wool Dyeing House | 570 | 344 | 140 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000435 | Silk Dyeing House | 1102 | 368 | 185 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000436 | Jute Dyeing House | 1906 | 486 | 139 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000437 | Ramie Dyeing House | 1296 | 456 | 246 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000438 | Nettle Dyeing House | 686 | 274 | 128 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000439 | Bamboo Fiber Dyeing House | 746 | 416 | 158 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000440 | Synthetic Fiber Dyeing House | 1426 | 442 | 174 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Dyeing_Houses_044.blend) · [Runtime GLB](../../assets/runtime/buildings/Dyeing_Houses_044.glb) · [Actual intact contact sheet](../../assets/qa/dyeing_houses_044_contact.jpg) · [Actual condition sheet](../../assets/qa/dyeing_houses_044_states.jpg) · [R3 map atlas](../../assets/runtime/map_icons/Dyeing_Houses_044_map.png) · [QA manifest](../../assets/qa/dyeing_houses_044_manifest.json) · [Authoring script](../../assets/authoring/dyeing_houses_044.py) · [State QA render](../../assets/authoring/render_dyeing_houses_044_states.py). 10 primary assets; R0 570–1906 triangles. Actual Godot import matches 60 unique mesh hashes and zero degenerate geometry. No gameplay or physical Android FPS claim.


## ✅ Created primary exterior shells (Batch 045: Textile Finishing Works 045)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-000441 | Flax Textile Finishing Works | 1312 | 350 | 128 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000442 | Hemp Textile Finishing Works | 1400 | 394 | 170 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000443 | Cotton Textile Finishing Works | 1462 | 390 | 126 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000444 | Wool Textile Finishing Works | 772 | 274 | 112 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000445 | Silk Textile Finishing Works | 1512 | 336 | 84 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000446 | Jute Textile Finishing Works | 2074 | 410 | 146 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000447 | Ramie Textile Finishing Works | 1330 | 402 | 184 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000448 | Nettle Textile Finishing Works | 968 | 262 | 122 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000449 | Bamboo Fiber Textile Finishing Works | 1624 | 400 | 164 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000450 | Synthetic Fiber Textile Finishing Works | 2326 | 612 | 244 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Textile_Finishing_Works_045.blend) · [Runtime GLB](../../assets/runtime/buildings/Textile_Finishing_Works_045.glb) · [Actual intact contact sheet](../../assets/qa/textile_finishing_works_045_contact.jpg) · [Actual condition sheet](../../assets/qa/textile_finishing_works_045_states.jpg) · [R3 map atlas](../../assets/runtime/map_icons/Textile_Finishing_Works_045_map.png) · [QA manifest](../../assets/qa/textile_finishing_works_045_manifest.json) · [Authoring script](../../assets/authoring/textile_finishing_works_045.py) · [State QA render](../../assets/authoring/render_textile_finishing_works_045_states.py). 10 primary assets; R0 772–2326 triangles. Actual Godot import matches 60 unique mesh hashes and zero degenerate geometry. No gameplay or physical Android FPS claim.


## ✅ Created primary exterior shells (Batch 046: Wood Sorting Yards 046)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-000451 | Oak Sorting Yard | 934 | 396 | 192 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000452 | Pine Sorting Yard | 850 | 388 | 170 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000453 | Birch Sorting Yard | 1124 | 400 | 176 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000454 | Bamboo Sorting Yard | 1036 | 408 | 204 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000455 | Cedar Sorting Yard | 1554 | 386 | 172 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000456 | Teak Sorting Yard | 1096 | 314 | 140 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000457 | Palm Sorting Yard | 1046 | 436 | 218 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000458 | Willow Sorting Yard | 878 | 292 | 138 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000459 | Cork Sorting Yard | 1510 | 298 | 136 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000460 | Recycled Wood Sorting Yard | 1956 | 436 | 180 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Wood_Sorting_Yards_046.blend) · [Runtime GLB](../../assets/runtime/buildings/Wood_Sorting_Yards_046.glb) · [Actual intact contact sheet](../../assets/qa/wood_sorting_yards_046_contact.jpg) · [Actual condition sheet](../../assets/qa/wood_sorting_yards_046_states.jpg) · [R3 map atlas](../../assets/runtime/map_icons/Wood_Sorting_Yards_046_map.png) · [QA manifest](../../assets/qa/wood_sorting_yards_046_manifest.json) · [Authoring script](../../assets/authoring/wood_sorting_yards_046.py) · [State QA render](../../assets/authoring/render_wood_sorting_yards_046_states.py) · [LOD QA sheet](../../assets/qa/wood_sorting_yards_046_lods.jpg). 10 primary assets; R0 850–1956 triangles. Actual Godot import matches 60 unique mesh hashes and zero degenerate geometry. No gameplay or physical Android FPS claim.


## ✅ Created primary exterior shells (Batch 047: Wood Drying Houses 047)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-000461 | Oak Drying House | 1164 | 270 | 134 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000462 | Pine Drying House | 1618 | 524 | 230 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000463 | Birch Drying House | 888 | 210 | 96 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000464 | Bamboo Drying House | 1666 | 424 | 240 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000465 | Cedar Drying House | 1156 | 252 | 100 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000466 | Teak Drying House | 932 | 302 | 152 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000467 | Palm Drying House | 908 | 302 | 162 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000468 | Willow Drying House | 1406 | 196 | 106 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000469 | Cork Drying House | 1758 | 390 | 194 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000470 | Recycled Wood Drying House | 1974 | 504 | 222 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Wood_Drying_Houses_047.blend) · [Runtime GLB](../../assets/runtime/buildings/Wood_Drying_Houses_047.glb) · [Actual intact contact sheet](../../assets/qa/wood_drying_houses_047_contact.jpg) · [Actual condition sheet](../../assets/qa/wood_drying_houses_047_states.jpg) · [R3 map atlas](../../assets/runtime/map_icons/Wood_Drying_Houses_047_map.png) · [QA manifest](../../assets/qa/wood_drying_houses_047_manifest.json) · [Authoring script](../../assets/authoring/wood_drying_houses_047.py) · [State QA render](../../assets/authoring/render_wood_drying_houses_047_states.py) · [LOD QA sheet](../../assets/qa/wood_drying_houses_047_lods.jpg). 10 primary assets; R0 888–1974 triangles. Actual Godot import matches 60 unique mesh hashes and zero degenerate geometry. No gameplay or physical Android FPS claim.


## ✅ Created primary exterior shells (Batch 048: Wood Cutting Mills 048)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-000471 | Oak Cutting Mill | 1728 | 482 | 237 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000472 | Pine Cutting Mill | 1530 | 396 | 246 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000473 | Birch Cutting Mill | 1692 | 338 | 152 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000474 | Bamboo Cutting Mill | 828 | 296 | 230 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000475 | Cedar Cutting Mill | 1350 | 324 | 214 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000476 | Teak Cutting Mill | 1506 | 336 | 170 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000477 | Palm Cutting Mill | 796 | 308 | 192 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000478 | Willow Cutting Mill | 1116 | 200 | 132 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000479 | Cork Cutting Mill | 1700 | 410 | 168 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000480 | Recycled Wood Cutting Mill | 2108 | 488 | 226 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Wood_Cutting_Mills_048.blend) · [Runtime GLB](../../assets/runtime/buildings/Wood_Cutting_Mills_048.glb) · [Actual intact contact sheet](../../assets/qa/wood_cutting_mills_048_contact.jpg) · [Actual condition sheet](../../assets/qa/wood_cutting_mills_048_states.jpg) · [R3 map atlas](../../assets/runtime/map_icons/Wood_Cutting_Mills_048_map.png) · [QA manifest](../../assets/qa/wood_cutting_mills_048_manifest.json) · [Authoring script](../../assets/authoring/wood_cutting_mills_048.py) · [State QA render](../../assets/authoring/render_wood_cutting_mills_048_states.py) · [LOD QA sheet](../../assets/qa/wood_cutting_mills_048_lods.jpg). 10 primary assets; R0 796–2108 triangles. Actual Godot import matches 60 unique mesh hashes and zero degenerate geometry. No gameplay or physical Android FPS claim.


## ✅ Created primary exterior shells (Batch 049: Wood Pressing Works 049)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-000481 | Oak Pressing Works | 1472 | 312 | 116 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000482 | Pine Pressing Works | 1812 | 448 | 186 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000483 | Birch Pressing Works | 1762 | 426 | 230 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000484 | Bamboo Pressing Works | 1016 | 288 | 116 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000485 | Cedar Pressing Works | 1192 | 252 | 88 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000486 | Teak Pressing Works | 1312 | 364 | 132 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000487 | Palm Pressing Works | 1680 | 472 | 232 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000488 | Willow Pressing Works | 1170 | 286 | 124 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000489 | Cork Pressing Works | 1098 | 290 | 94 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000490 | Recycled Wood Pressing Works | 1920 | 474 | 242 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Wood_Pressing_Works_049.blend) · [Runtime GLB](../../assets/runtime/buildings/Wood_Pressing_Works_049.glb) · [Actual intact contact sheet](../../assets/qa/wood_pressing_works_049_contact.jpg) · [Actual condition sheet](../../assets/qa/wood_pressing_works_049_states.jpg) · [Distance LOD sheet](../../assets/qa/wood_pressing_works_049_lods.jpg) · [R3 map atlas](../../assets/runtime/map_icons/Wood_Pressing_Works_049_map.png) · [QA manifest](../../assets/qa/wood_pressing_works_049_manifest.json) · [Authoring script](../../assets/authoring/wood_pressing_works_049.py) · [State QA render](../../assets/authoring/render_wood_pressing_works_049_states.py). 10 primary assets; R0 1016–1920 triangles. Actual Godot import matches 60 unique mesh hashes and zero degenerate geometry. No gameplay or physical Android FPS claim.


## ✅ Created primary exterior shells (Batch 050: Timber biomass conversion plants)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-000491 | Oak Biomass Conversion Plant | 866 | 206 | 76 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000492 | Pine Biomass Conversion Plant | 1550 | 376 | 154 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000493 | Birch Biomass Conversion Plant | 1428 | 294 | 118 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000494 | Bamboo Biomass Conversion Plant | 1148 | 308 | 148 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000495 | Cedar Biomass Conversion Plant | 1182 | 294 | 148 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000496 | Teak Biomass Conversion Plant | 1856 | 440 | 164 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000497 | Palm Biomass Conversion Plant | 1390 | 374 | 178 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000498 | Willow Biomass Conversion Plant | 948 | 282 | 126 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000499 | Cork Biomass Conversion Plant | 1294 | 278 | 118 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000500 | Recycled Wood Biomass Conversion Plant | 1176 | 320 | 232 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Wood_Biomass_Plants_050.blend) · [Runtime GLB](../../assets/runtime/buildings/Wood_Biomass_Plants_050.glb) · [Actual intact sheet](../../assets/qa/wood_biomass_plants_050_contact.jpg) · [Condition sheet](../../assets/qa/wood_biomass_plants_050_states.jpg) · [Distance LOD sheet](../../assets/qa/wood_biomass_plants_050_lods.jpg) · [R3 map atlas](../../assets/runtime/map_icons/Wood_Biomass_Plants_050_map.png) · [QA manifest](../../assets/qa/wood_biomass_plants_050_manifest.json). 10 unique primary assets, 60 geometry fingerprints and actual Godot imports. No process engineering or game simulation, no physical device FPS claim.


## ✅ Created primary exterior shells (Batch 051: Crop seed selection houses)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-000501 | Wheat Seed Selection House | 1176 | 458 | 116 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000502 | Rice Seed Selection House | 1098 | 432 | 196 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000503 | Maize Seed Selection House | 1164 | 434 | 92 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000504 | Barley Seed Selection House | 1126 | 364 | 58 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000505 | Millet Seed Selection House | 1062 | 460 | 138 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000506 | Potato Seed Selection House | 1386 | 472 | 102 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000507 | Legume Seed Selection House | 1286 | 438 | 124 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000508 | Cotton Seed Selection House | 1400 | 516 | 108 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000509 | Flax Seed Selection House | 1144 | 430 | 84 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000510 | Vegetable Seed Selection House | 1486 | 510 | 158 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Seed_Selection_Houses_051.blend) · [Runtime GLB](../../assets/runtime/buildings/Seed_Selection_Houses_051.glb) · [Actual intact sheet](../../assets/qa/seed_selection_houses_051_contact.jpg) · [Condition sheet](../../assets/qa/seed_selection_houses_051_states.jpg) · [Distance LOD sheet](../../assets/qa/seed_selection_houses_051_lods.jpg) · [R3 map atlas](../../assets/runtime/map_icons/Seed_Selection_Houses_051_map.png) · [QA manifest](../../assets/qa/seed_selection_houses_051_manifest.json). 10 unique primary assets, 60 geometry fingerprints and actual Godot imports. No crop stock, breeding or game simulation, no physical device FPS claim.


## ✅ Created primary exterior shells (Batch 052: Crop nurseries)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-000511 | Wheat Crop Nursery | 880 | 338 | 104 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000512 | Rice Crop Nursery | 1392 | 524 | 146 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000513 | Maize Crop Nursery | 1106 | 398 | 124 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000514 | Barley Crop Nursery | 1134 | 340 | 70 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000515 | Millet Crop Nursery | 940 | 372 | 116 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000516 | Potato Crop Nursery | 1204 | 382 | 122 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000517 | Legume Crop Nursery | 1156 | 434 | 170 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000518 | Cotton Crop Nursery | 1538 | 508 | 96 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000519 | Flax Crop Nursery | 952 | 372 | 104 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000520 | Vegetable Crop Nursery | 1246 | 554 | 246 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Crop_Nurseries_052.blend) · [Runtime GLB](../../assets/runtime/buildings/Crop_Nurseries_052.glb) · [Actual intact sheet](../../assets/qa/crop_nurseries_052_contact.jpg) · [Condition sheet](../../assets/qa/crop_nurseries_052_states.jpg) · [Distance LOD sheet](../../assets/qa/crop_nurseries_052_lods.jpg) · [R3 map atlas](../../assets/runtime/map_icons/Crop_Nurseries_052_map.png) · [QA manifest](../../assets/qa/crop_nurseries_052_manifest.json). 10 unique primary assets, 60 geometry fingerprints and actual Godot imports. No crop stock, breeding or game simulation, no physical device FPS claim.



## ✅ Created primary exterior shells (Batch 053: Crop cultivation stations)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-000521 | Wheat Cultivation Station | 1590 | 334 | 70 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000522 | Rice Cultivation Station | 1714 | 466 | 140 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000523 | Maize Cultivation Station | 1738 | 380 | 92 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000524 | Barley Cultivation Station | 1226 | 302 | 50 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000525 | Millet Cultivation Station | 1362 | 362 | 114 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000526 | Potato Cultivation Station | 1326 | 284 | 54 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000527 | Legume Cultivation Station | 1146 | 292 | 50 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000528 | Cotton Cultivation Station | 1954 | 342 | 70 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000529 | Flax Cultivation Station | 1280 | 350 | 50 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000530 | Vegetable Cultivation Station | 1242 | 330 | 60 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Crop_Cultivation_Stations_053.blend) · [Runtime GLB](../../assets/runtime/buildings/Crop_Cultivation_Stations_053.glb) · [Actual intact sheet](../../assets/qa/crop_cultivation_stations_053_contact.jpg) · [Condition sheet](../../assets/qa/crop_cultivation_stations_053_states.jpg) · [Distance LOD sheet](../../assets/qa/crop_cultivation_stations_053_lods.jpg) · [R3 map atlas](../../assets/runtime/map_icons/Crop_Cultivation_Stations_053_map.png) · [QA manifest](../../assets/qa/crop_cultivation_stations_053_manifest.json). 10 unique primary exterior assets, 60 unique geometry fingerprints and actual Godot imports. No farming, logistics or physical device FPS claim.



## ✅ Created primary exterior shells (Batch 054: Crop harvest handling yards)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-000531 | Wheat Harvest Handling Yard | 1172 | 462 | 100 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000532 | Rice Harvest Handling Yard | 1304 | 436 | 158 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000533 | Maize Harvest Handling Yard | 1162 | 684 | 216 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000534 | Barley Harvest Handling Yard | 830 | 352 | 66 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000535 | Millet Harvest Handling Yard | 1010 | 512 | 178 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000536 | Potato Harvest Handling Yard | 1510 | 538 | 136 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000537 | Legume Harvest Handling Yard | 980 | 464 | 128 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000538 | Cotton Harvest Handling Yard | 1478 | 536 | 108 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000539 | Flax Harvest Handling Yard | 1168 | 596 | 124 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000540 | Vegetable Harvest Handling Yard | 1310 | 596 | 140 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Crop_Harvest_Handling_Yards_054.blend) · [Runtime GLB](../../assets/runtime/buildings/Crop_Harvest_Handling_Yards_054.glb) · [Actual intact sheet](../../assets/qa/crop_harvest_handling_yards_054_contact.jpg) · [Condition sheet](../../assets/qa/crop_harvest_handling_yards_054_states.jpg) · [Distance LOD sheet](../../assets/qa/crop_harvest_handling_yards_054_lods.jpg) · [R3 map atlas](../../assets/runtime/map_icons/Crop_Harvest_Handling_Yards_054_map.png) · [QA manifest](../../assets/qa/crop_harvest_handling_yards_054_manifest.json). 10 unique primary exterior assets, 60 unique geometry fingerprints and actual Godot imports. No farming, logistics or physical device FPS claim.



## ✅ Created primary exterior shells (Batch 055: Crop storage facilities)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-000541 | Wheat Crop Storage Facility | 1262 | 430 | 80 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000542 | Rice Crop Storage Facility | 1276 | 488 | 122 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000543 | Maize Crop Storage Facility | 1518 | 508 | 102 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000544 | Barley Crop Storage Facility | 958 | 396 | 46 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000545 | Millet Crop Storage Facility | 780 | 496 | 114 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000546 | Potato Crop Storage Facility | 580 | 364 | 56 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000547 | Legume Crop Storage Facility | 1192 | 430 | 60 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000548 | Cotton Crop Storage Facility | 1366 | 504 | 120 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000549 | Flax Crop Storage Facility | 674 | 342 | 50 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000550 | Vegetable Crop Storage Facility | 1062 | 408 | 92 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Crop_Storage_Facilities_055.blend) · [Runtime GLB](../../assets/runtime/buildings/Crop_Storage_Facilities_055.glb) · [Actual intact sheet](../../assets/qa/crop_storage_facilities_055_contact.jpg) · [Condition sheet](../../assets/qa/crop_storage_facilities_055_states.jpg) · [Distance LOD sheet](../../assets/qa/crop_storage_facilities_055_lods.jpg) · [R3 map atlas](../../assets/runtime/map_icons/Crop_Storage_Facilities_055_map.png) · [QA manifest](../../assets/qa/crop_storage_facilities_055_manifest.json). 10 unique primary exterior assets, 60 unique geometry fingerprints and actual Godot imports. No crop storage, breeding, feed logistics or physical device FPS claim.



## ✅ Created primary exterior shells (Batch 056: Animal breeding shelters)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-000551 | Cattle Breeding Shelter | 1030 | 632 | 174 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000552 | Sheep Breeding Shelter | 954 | 552 | 152 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000553 | Goat Breeding Shelter | 1310 | 600 | 190 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000554 | Pig Breeding Shelter | 1164 | 478 | 112 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000555 | Chicken Breeding Shelter | 1208 | 588 | 216 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000556 | Duck Breeding Shelter | 1258 | 522 | 158 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000557 | Horse Breeding Shelter | 1746 | 670 | 152 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000558 | Camel Breeding Shelter | 1120 | 670 | 206 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000559 | Yak Breeding Shelter | 952 | 486 | 100 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000560 | Buffalo Breeding Shelter | 1002 | 546 | 186 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Animal_Breeding_Shelters_056.blend) · [Runtime GLB](../../assets/runtime/buildings/Animal_Breeding_Shelters_056.glb) · [Actual intact sheet](../../assets/qa/animal_breeding_shelters_056_contact.jpg) · [Condition sheet](../../assets/qa/animal_breeding_shelters_056_states.jpg) · [Distance LOD sheet](../../assets/qa/animal_breeding_shelters_056_lods.jpg) · [R3 map atlas](../../assets/runtime/map_icons/Animal_Breeding_Shelters_056_map.png) · [QA manifest](../../assets/qa/animal_breeding_shelters_056_manifest.json). 10 unique primary exterior assets, 60 unique geometry fingerprints and actual Godot imports. No crop storage, breeding, feed logistics or physical device FPS claim.



## ✅ Created primary exterior shells (Batch 057: Animal feed preparation houses)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-000561 | Cattle Feed Preparation House | 962 | 524 | 140 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000562 | Sheep Feed Preparation House | 1108 | 490 | 116 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000563 | Goat Feed Preparation House | 924 | 492 | 104 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000564 | Pig Feed Preparation House | 1294 | 502 | 108 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000565 | Chicken Feed Preparation House | 1314 | 580 | 164 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000566 | Duck Feed Preparation House | 1306 | 536 | 146 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000567 | Horse Feed Preparation House | 1466 | 458 | 98 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000568 | Camel Feed Preparation House | 1042 | 568 | 126 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000569 | Yak Feed Preparation House | 1128 | 464 | 108 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000570 | Buffalo Feed Preparation House | 1538 | 578 | 120 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Animal_Feed_Preparation_Houses_057.blend) · [Runtime GLB](../../assets/runtime/buildings/Animal_Feed_Preparation_Houses_057.glb) · [Actual intact sheet](../../assets/qa/animal_feed_preparation_houses_057_contact.jpg) · [Condition sheet](../../assets/qa/animal_feed_preparation_houses_057_states.jpg) · [Distance LOD sheet](../../assets/qa/animal_feed_preparation_houses_057_lods.jpg) · [R3 map atlas](../../assets/runtime/map_icons/Animal_Feed_Preparation_Houses_057_map.png) · [QA manifest](../../assets/qa/animal_feed_preparation_houses_057_manifest.json). 10 unique primary exterior assets, 60 unique geometry fingerprints and actual Godot imports. No crop storage, breeding, feed logistics or physical device FPS claim.



## ✅ Created primary exterior shells (Batch 058: Animal housing facilities)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-000571 | Cattle Animal Housing Facility | 1400 | 632 | 184 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000572 | Sheep Animal Housing Facility | 1408 | 474 | 110 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000573 | Goat Animal Housing Facility | 1592 | 648 | 234 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000574 | Pig Animal Housing Facility | 1056 | 454 | 86 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000575 | Chicken Animal Housing Facility | 1588 | 646 | 206 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000576 | Duck Animal Housing Facility | 1636 | 628 | 218 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000577 | Horse Animal Housing Facility | 1436 | 546 | 154 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000578 | Camel Animal Housing Facility | 1104 | 510 | 170 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000579 | Yak Animal Housing Facility | 1146 | 404 | 94 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000580 | Buffalo Animal Housing Facility | 790 | 432 | 134 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Animal_Housing_Facilities_058.blend) · [Runtime GLB](../../assets/runtime/buildings/Animal_Housing_Facilities_058.glb) · [Actual intact sheet](../../assets/qa/animal_housing_facilities_058_contact.jpg) · [Condition sheet](../../assets/qa/animal_housing_facilities_058_states.jpg) · [Distance LOD sheet](../../assets/qa/animal_housing_facilities_058_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Animal_Housing_Facilities_058_map.png) · [QA manifest](../../assets/qa/animal_housing_facilities_058_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Larger permanent species-specific housing wings, ventilated roofs and circulation pens; no livestock operation. No game simulation or physical-device FPS.



## ✅ Created primary exterior shells (Batch 059: Animal veterinary stations)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-000581 | Cattle Veterinary Station | 1112 | 452 | 136 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000582 | Sheep Veterinary Station | 716 | 328 | 156 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000583 | Goat Veterinary Station | 1208 | 524 | 232 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000584 | Pig Veterinary Station | 1182 | 464 | 192 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000585 | Chicken Veterinary Station | 1022 | 378 | 194 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000586 | Duck Veterinary Station | 1156 | 418 | 176 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000587 | Horse Veterinary Station | 1400 | 484 | 156 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000588 | Camel Veterinary Station | 820 | 406 | 168 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000589 | Yak Veterinary Station | 938 | 268 | 118 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000590 | Buffalo Veterinary Station | 1338 | 472 | 188 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Animal_Veterinary_Stations_059.blend) · [Runtime GLB](../../assets/runtime/buildings/Animal_Veterinary_Stations_059.glb) · [Actual intact sheet](../../assets/qa/animal_veterinary_stations_059_contact.jpg) · [Condition sheet](../../assets/qa/animal_veterinary_stations_059_states.jpg) · [Distance LOD sheet](../../assets/qa/animal_veterinary_stations_059_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Animal_Veterinary_Stations_059_map.png) · [QA manifest](../../assets/qa/animal_veterinary_stations_059_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Compact species-specific care stations with sheltered observation bays and access lanes; no veterinary simulation. No game simulation or physical-device FPS.



## ✅ Created primary exterior shells (Batch 060: Animal product collection houses)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-000591 | Cattle Product Collection House | 1484 | 568 | 124 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000592 | Sheep Product Collection House | 988 | 454 | 116 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000593 | Goat Product Collection House | 1480 | 602 | 184 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000594 | Pig Product Collection House | 1608 | 420 | 108 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000595 | Chicken Product Collection House | 1236 | 450 | 136 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000596 | Duck Product Collection House | 1470 | 508 | 146 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000597 | Horse Product Collection House | 1266 | 324 | 94 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000598 | Camel Product Collection House | 990 | 564 | 170 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000599 | Yak Product Collection House | 1224 | 390 | 88 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000600 | Buffalo Product Collection House | 1692 | 638 | 146 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Animal_Product_Collection_Houses_060.blend) · [Runtime GLB](../../assets/runtime/buildings/Animal_Product_Collection_Houses_060.glb) · [Actual intact sheet](../../assets/qa/animal_product_collection_houses_060_contact.jpg) · [Condition sheet](../../assets/qa/animal_product_collection_houses_060_states.jpg) · [Distance LOD sheet](../../assets/qa/animal_product_collection_houses_060_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Animal_Product_Collection_Houses_060_map.png) · [QA manifest](../../assets/qa/animal_product_collection_houses_060_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Original product collection exterior and cans, bales, crates and egg tray staging; no production simulation. No game simulation or physical-device FPS.



## ✅ Created primary exterior shells (Batch 061: Aquatic landing stations)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-000601 | River Fish Landing Station | 1490 | 406 | 118 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000602 | Lake Fish Landing Station | 1638 | 502 | 178 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000603 | Coastal Fish Landing Station | 1364 | 494 | 148 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000604 | Deepwater Fish Landing Station | 1824 | 532 | 124 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000605 | Shrimp Landing Station | 1402 | 534 | 202 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000606 | Crab Landing Station | 1174 | 428 | 114 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000607 | Oyster Landing Station | 1358 | 488 | 126 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000608 | Mussel Landing Station | 1316 | 454 | 142 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000609 | Seaweed Landing Station | 1558 | 428 | 136 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000610 | Freshwater Algae Landing Station | 1044 | 420 | 172 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Aquatic_Landing_Stations_061.blend) · [Runtime GLB](../../assets/runtime/buildings/Aquatic_Landing_Stations_061.glb) · [Actual intact sheet](../../assets/qa/aquatic_landing_stations_061_contact.jpg) · [Condition sheet](../../assets/qa/aquatic_landing_stations_061_states.jpg) · [Distance LOD sheet](../../assets/qa/aquatic_landing_stations_061_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Aquatic_Landing_Stations_061_map.png) · [QA manifest](../../assets/qa/aquatic_landing_stations_061_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Source-specific river/lake/coastal/deepwater stations, T/L/U piers, stone quay and waterline visual proxies; no active water or land placement simulation. No game simulation or physical-device FPS.



## ✅ Created primary exterior shells (Batch 062: Aquatic hatcheries)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-000611 | River Fish Hatchery | 1536 | 462 | 146 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000612 | Lake Fish Hatchery | 1452 | 498 | 230 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000613 | Coastal Fish Hatchery | 1052 | 446 | 152 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000614 | Deepwater Fish Hatchery | 1454 | 508 | 192 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000615 | Shrimp Hatchery | 1368 | 534 | 206 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000616 | Crab Hatchery | 1354 | 436 | 138 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000617 | Oyster Hatchery | 1094 | 428 | 126 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000618 | Mussel Hatchery | 1142 | 426 | 154 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000619 | Seaweed Hatchery | 1476 | 472 | 156 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000620 | Freshwater Algae Hatchery | 984 | 396 | 204 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Aquatic_Hatcheries_062.blend) · [Runtime GLB](../../assets/runtime/buildings/Aquatic_Hatcheries_062.glb) · [Actual intact sheet](../../assets/qa/aquatic_hatcheries_062_contact.jpg) · [Condition sheet](../../assets/qa/aquatic_hatcheries_062_states.jpg) · [Distance LOD sheet](../../assets/qa/aquatic_hatcheries_062_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Aquatic_Hatcheries_062_map.png) · [QA manifest](../../assets/qa/aquatic_hatcheries_062_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Species/habitat-specific round and rectangular tank arrays, shoreline access and green/water proxies; breeding, water dynamics and tank functionality deferred. No game simulation or physical-device FPS.



## ✅ Created primary exterior shells (Batch 063: Aquatic grow-out facilities)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-000621 | River Fish Grow-Out Facility | 1330 | 434 | 130 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000622 | Lake Fish Grow-Out Facility | 1810 | 654 | 214 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000623 | Coastal Fish Grow-Out Facility | 874 | 386 | 110 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000624 | Deepwater Fish Grow-Out Facility | 1524 | 536 | 152 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000625 | Shrimp Grow-Out Facility | 1304 | 534 | 214 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000626 | Crab Grow-Out Facility | 1086 | 480 | 118 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000627 | Oyster Grow-Out Facility | 1050 | 340 | 174 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000628 | Mussel Grow-Out Facility | 1102 | 350 | 194 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000629 | Seaweed Grow-Out Facility | 1390 | 504 | 216 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000630 | Freshwater Algae Grow-Out Facility | 914 | 422 | 164 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Aquatic_Grow_Out_Facilities_063.blend) · [Runtime GLB](../../assets/runtime/buildings/Aquatic_Grow_Out_Facilities_063.glb) · [Actual intact sheet](../../assets/qa/aquatic_grow_out_facilities_063_contact.jpg) · [Condition sheet](../../assets/qa/aquatic_grow_out_facilities_063_states.jpg) · [Distance LOD sheet](../../assets/qa/aquatic_grow_out_facilities_063_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Aquatic_Grow_Out_Facilities_063_map.png) · [QA manifest](../../assets/qa/aquatic_grow_out_facilities_063_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Distinct square/circular cages, shore ponds, rotated culture raft arrays and green seaweed rows; no growth, water or production simulation. No game simulation or physical-device FPS.



## ✅ Created primary exterior shells (Batch 064: Aquatic catch processing houses)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-000631 | River Fish Catch Processing House | 1334 | 418 | 156 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000632 | Lake Fish Catch Processing House | 1174 | 424 | 114 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000633 | Coastal Fish Catch Processing House | 1224 | 414 | 136 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000634 | Deepwater Fish Catch Processing House | 1932 | 468 | 164 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000635 | Shrimp Catch Processing House | 1350 | 586 | 240 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000636 | Crab Catch Processing House | 1178 | 352 | 114 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000637 | Oyster Catch Processing House | 998 | 368 | 110 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000638 | Mussel Catch Processing House | 1146 | 466 | 180 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000639 | Seaweed Catch Processing House | 1534 | 544 | 152 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000640 | Freshwater Algae Catch Processing House | 912 | 432 | 164 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Aquatic_Catch_Processing_Houses_064.blend) · [Runtime GLB](../../assets/runtime/buildings/Aquatic_Catch_Processing_Houses_064.glb) · [Actual intact sheet](../../assets/qa/aquatic_catch_processing_houses_064_contact.jpg) · [Condition sheet](../../assets/qa/aquatic_catch_processing_houses_064_states.jpg) · [Distance LOD sheet](../../assets/qa/aquatic_catch_processing_houses_064_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Aquatic_Catch_Processing_Houses_064_map.png) · [QA manifest](../../assets/qa/aquatic_catch_processing_houses_064_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Distinct loading decks, handling trays, drying surfaces, shading, sealed-goods staging and shore roof architecture; no processing or logistics simulation. No game simulation or physical-device FPS.



## ✅ Created primary exterior shells (Batch 065: Aquatic cold storage stations)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-000641 | River Fish Cold Storage Station | 784 | 222 | 70 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000642 | Lake Fish Cold Storage Station | 858 | 240 | 84 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000643 | Coastal Fish Cold Storage Station | 882 | 402 | 72 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000644 | Deepwater Fish Cold Storage Station | 840 | 360 | 96 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000645 | Shrimp Cold Storage Station | 652 | 316 | 114 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000646 | Crab Cold Storage Station | 1060 | 388 | 188 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000647 | Oyster Cold Storage Station | 2268 | 480 | 156 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000648 | Mussel Cold Storage Station | 1760 | 404 | 154 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000649 | Seaweed Cold Storage Station | 1114 | 366 | 96 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000650 | Freshwater Algae Cold Storage Station | 588 | 336 | 108 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Aquatic_Cold_Storage_Stations_065.blend) · [Runtime GLB](../../assets/runtime/buildings/Aquatic_Cold_Storage_Stations_065.glb) · [Actual intact sheet](../../assets/qa/aquatic_cold_storage_stations_065_contact.jpg) · [Condition sheet](../../assets/qa/aquatic_cold_storage_stations_065_states.jpg) · [Distance LOD sheet](../../assets/qa/aquatic_cold_storage_stations_065_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Aquatic_Cold_Storage_Stations_065_map.png) · [QA manifest](../../assets/qa/aquatic_cold_storage_stations_065_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Diverse massing: earth vault, octagonal chamber, industrial sawtooth roof, raised polygon pod, twin cylinders/breezeway, U-courtyard, perpendicular vault/gable wings, barrel and green roof stepped suite; no refrigeration, terrain or storage operation. No game simulation or physical-device FPS.


## ✅ Controlled cumulative far-LOD refinements (16 existing assets)

Independent whole-catalog actual runtime audit identified 16 published R2 meshes above 250 triangles. Seven source packs were corrected without changing primary asset count. Actual 410 Godot 4.8 GL Compatibility mesh imports matched exact triangles; 394 unrelated mesh streams, original source master and other mesh fingerprints, materials and atlas bytes preserved; all 16 revised R2 unique and non-degenerate. Two-angle original-vs-new silhouette IoU ≥0.91427, mean RGB error ≤0.02833. Well retained its stone-ring gaps, posts, beam, rope, bucket and hollow bore; stone simplification is only a far-tier proxy. Physical FPS not measured.

| ID | Previous R2 | Revised R2 | Actual comparison |
|---|---:|---:|---|
| BLD-000033 | 750 | 244 | [Pack 004 two-angle review](../../assets/qa/distance_lod_repair_004_20261226_comparison.jpg) |
| BLD-000345 | 302 | 246 | [Pack 035 two-angle review](../../assets/qa/distance_lod_repair_035_20261226_comparison.jpg) |
| BLD-000347 | 266 | 250 | [Pack 035 two-angle review](../../assets/qa/distance_lod_repair_035_20261226_comparison.jpg) |
| BLD-000348 | 276 | 246 | [Pack 035 two-angle review](../../assets/qa/distance_lod_repair_035_20261226_comparison.jpg) |
| BLD-000351 | 270 | 246 | [Pack 036 two-angle review](../../assets/qa/distance_lod_repair_036_20261226_comparison.jpg) |
| BLD-000353 | 254 | 246 | [Pack 036 two-angle review](../../assets/qa/distance_lod_repair_036_20261226_comparison.jpg) |
| BLD-000357 | 306 | 250 | [Pack 036 two-angle review](../../assets/qa/distance_lod_repair_036_20261226_comparison.jpg) |
| BLD-000358 | 360 | 226 | [Pack 036 two-angle review](../../assets/qa/distance_lod_repair_036_20261226_comparison.jpg) |
| BLD-000360 | 262 | 250 | [Pack 036 two-angle review](../../assets/qa/distance_lod_repair_036_20261226_comparison.jpg) |
| BLD-000370 | 348 | 246 | [Pack 037 two-angle review](../../assets/qa/distance_lod_repair_037_20261226_comparison.jpg) |
| BLD-000378 | 292 | 246 | [Pack 038 two-angle review](../../assets/qa/distance_lod_repair_038_20261226_comparison.jpg) |
| BLD-000380 | 364 | 248 | [Pack 038 two-angle review](../../assets/qa/distance_lod_repair_038_20261226_comparison.jpg) |
| BLD-000390 | 268 | 244 | [Pack 039 two-angle review](../../assets/qa/distance_lod_repair_039_20261226_comparison.jpg) |
| BLD-000391 | 288 | 248 | [Pack 040 two-angle review](../../assets/qa/distance_lod_repair_040_20261226_comparison.jpg) |
| BLD-000392 | 266 | 250 | [Pack 040 two-angle review](../../assets/qa/distance_lod_repair_040_20261226_comparison.jpg) |
| BLD-000400 | 288 | 250 | [Pack 040 two-angle review](../../assets/qa/distance_lod_repair_040_20261226_comparison.jpg) |

[Exact original/replacement SHA1 and audit](distance_lod_repair_20261226.md). Authoring and verification scripts in assets/authoring/lod_optimization/r2_repair_20261226.



## ✅ Created primary exterior shells (Batch 066: Water intake stations)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-000651 | River Intake Station | 1238 | 322 | 136 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000652 | Lake Intake Station | 524 | 272 | 108 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000653 | Groundwater Intake Station | 1214 | 246 | 116 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000654 | Rainwater Intake Station | 840 | 300 | 190 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000655 | Spring Intake Station | 306 | 218 | 84 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000656 | Brackish Water Intake Station | 1228 | 422 | 174 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000657 | Seawater Intake Station | 628 | 400 | 122 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000658 | Glacial Melt Intake Station | 830 | 310 | 90 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000659 | Reclaimed Water Intake Station | 578 | 350 | 84 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000660 | Stormwater Intake Station | 1124 | 278 | 68 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Water_Intake_Stations_066.blend) · [Runtime GLB](../../assets/runtime/buildings/Water_Intake_Stations_066.glb) · [Actual intact sheet](../../assets/qa/water_intake_stations_066_contact.jpg) · [Condition sheet](../../assets/qa/water_intake_stations_066_states.jpg) · [Distance LOD sheet](../../assets/qa/water_intake_stations_066_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Water_Intake_Stations_066_map.png) · [QA manifest](../../assets/qa/water_intake_stations_066_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Distinct river piers, lake pavilion, groundwater tower court, rain collector, spring vault, brackish channels, marine receiver, glacial arch, reclaimed sawtooth and stormwater basin; static visual water/pipe proxy only. No game simulation or physical-device FPS.



## ✅ Created primary exterior shells (Batch 067: Water treatment works)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-000661 | River Treatment Works | 902 | 300 | 82 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000662 | Lake Treatment Works | 842 | 462 | 110 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000663 | Groundwater Treatment Works | 1336 | 328 | 156 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000664 | Rainwater Treatment Works | 1422 | 432 | 76 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000665 | Spring Treatment Works | 1218 | 362 | 114 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000666 | Brackish Water Treatment Works | 408 | 270 | 84 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000667 | Seawater Treatment Works | 1250 | 582 | 150 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000668 | Glacial Melt Treatment Works | 910 | 362 | 88 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000669 | Reclaimed Water Treatment Works | 1584 | 420 | 158 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000670 | Stormwater Treatment Works | 492 | 360 | 94 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Water_Treatment_Works_067.blend) · [Runtime GLB](../../assets/runtime/buildings/Water_Treatment_Works_067.glb) · [Actual intact sheet](../../assets/qa/water_treatment_works_067_contact.jpg) · [Condition sheet](../../assets/qa/water_treatment_works_067_states.jpg) · [Distance LOD sheet](../../assets/qa/water_treatment_works_067_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Water_Treatment_Works_067_map.png) · [QA manifest](../../assets/qa/water_treatment_works_067_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Distinct basins, clarifiers, pressure-vessel yard, filter wings, spring/polygon hall, double brackish channels, seawater vault, glacial raised beds and stormwater vegetated detention visual proxies only. No game simulation or physical-device FPS.



## ✅ Created primary exterior shells (Batch 068: Water storage reservoirs)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-000671 | River Storage Reservoir | 1081 | 203 | 107 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000672 | Lake Storage Reservoir | 838 | 226 | 106 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000673 | Groundwater Storage Reservoir | 982 | 310 | 146 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000674 | Rainwater Storage Reservoir | 480 | 228 | 96 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000675 | Spring Storage Reservoir | 764 | 200 | 88 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000676 | Brackish Water Storage Reservoir | 1556 | 224 | 128 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000677 | Seawater Storage Reservoir | 910 | 284 | 96 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000678 | Glacial Melt Storage Reservoir | 1096 | 240 | 114 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000679 | Reclaimed Water Storage Reservoir | 1026 | 246 | 78 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000680 | Stormwater Storage Reservoir | 1258 | 172 | 128 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Water_Storage_Reservoirs_068.blend) · [Runtime GLB](../../assets/runtime/buildings/Water_Storage_Reservoirs_068.glb) · [Actual intact sheet](../../assets/qa/water_storage_reservoirs_068_contact.jpg) · [Condition sheet](../../assets/qa/water_storage_reservoirs_068_states.jpg) · [Distance LOD sheet](../../assets/qa/water_storage_reservoirs_068_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Water_Storage_Reservoirs_068_map.png) · [QA manifest](../../assets/qa/water_storage_reservoirs_068_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Diverse trapezoid/circular reservoirs, elevated water bowl, capped cisterns, earth-covered spring dome, twin ponds, marine cylinders and stormwater vegetated lobes; no water storage/overflow operation. No game simulation or physical-device FPS.



## ✅ Created primary exterior shells (Batch 069: Water pumping stations)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-000681 | River Pumping Station | 1514 | 522 | 134 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000682 | Lake Pumping Station | 1074 | 440 | 132 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000683 | Groundwater Pumping Station | 1320 | 410 | 182 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000684 | Rainwater Pumping Station | 902 | 532 | 192 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000685 | Spring Pumping Station | 872 | 326 | 76 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000686 | Brackish Water Pumping Station | 1878 | 694 | 170 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000687 | Seawater Pumping Station | 1466 | 754 | 198 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000688 | Glacial Melt Pumping Station | 638 | 382 | 92 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000689 | Reclaimed Water Pumping Station | 958 | 702 | 138 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000690 | Stormwater Pumping Station | 1072 | 568 | 140 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Water_Pumping_Stations_069.blend) · [Runtime GLB](../../assets/runtime/buildings/Water_Pumping_Stations_069.glb) · [Actual intact sheet](../../assets/qa/water_pumping_stations_069_contact.jpg) · [Condition sheet](../../assets/qa/water_pumping_stations_069_states.jpg) · [Distance LOD sheet](../../assets/qa/water_pumping_stations_069_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Water_Pumping_Stations_069_map.png) · [QA manifest](../../assets/qa/water_pumping_stations_069_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Distinct tall monitor brick river hall, polygon lake pavilion, wellhead tower, rain canopy pods, spring vault, wetland trestle, arched marine/pipe bridge, steep glacial hall and stormwater channel; mounted static pump shells only, no function. No game simulation or physical-device FPS.

**Food visual catalog:** 34 unique FOD props, 68 runtime meshes and 34 icons; all 150 functional profiles reviewed, including 26 shared, 23 host/composition candidates, 48 abstract and 19 pending host visuals. [Food status and QA](food_status.md) and [crosswalk](food_profile_visual_crosswalk.csv). Unresolved host visuals and unimplemented compositions remain explicit; no duplicate primary count.



## ✅ Created primary exterior shells (Batch 070: Water distribution hubs)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-000691 | River Distribution Hub | 2170 | 634 | 140 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000692 | Lake Distribution Hub | 1284 | 672 | 150 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000693 | Groundwater Distribution Hub | 1152 | 556 | 216 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000694 | Rainwater Distribution Hub | 792 | 576 | 160 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000695 | Spring Distribution Hub | 1734 | 560 | 88 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000696 | Brackish Water Distribution Hub | 1980 | 662 | 200 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000697 | Seawater Distribution Hub | 1390 | 646 | 216 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000698 | Glacial Melt Distribution Hub | 1420 | 540 | 142 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000699 | Reclaimed Water Distribution Hub | 1778 | 724 | 132 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000700 | Stormwater Distribution Hub | 1182 | 666 | 128 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Water_Distribution_Hubs_070.blend) · [Runtime GLB](../../assets/runtime/buildings/Water_Distribution_Hubs_070.glb) · [Actual intact sheet](../../assets/qa/water_distribution_hubs_070_contact.jpg) · [Condition sheet](../../assets/qa/water_distribution_hubs_070_states.jpg) · [Distance LOD sheet](../../assets/qa/water_distribution_hubs_070_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Water_Distribution_Hubs_070_map.png) · [QA manifest](../../assets/qa/water_distribution_hubs_070_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. River L-wing shore court, lake polygon fan junction, groundwater stepped tower, rain butterfly canopy, spring court, raised brackish wings, marine sawtooth blocks, glacial wings, reclaimed vaults and stormwater diverging channels; static exterior only. No game simulation or physical-device FPS.



## ✅ Created primary exterior shells (Batch 071: Fuel preparation yards)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-000701 | Wood Fuel Preparation Yard | 1184 | 450 | 140 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000702 | Charcoal Fuel Preparation Yard | 890 | 329 | 80 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000703 | Coal Fuel Preparation Yard | 634 | 376 | 74 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000704 | Oil Fuel Preparation Yard | 994 | 400 | 108 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000705 | Natural Gas Fuel Preparation Yard | 1502 | 368 | 150 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000706 | Hydropower Fuel Preparation Yard | 948 | 398 | 140 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000707 | Wind Fuel Preparation Yard | 762 | 266 | 94 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000708 | Solar Fuel Preparation Yard | 894 | 450 | 154 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000709 | Geothermal Fuel Preparation Yard | 586 | 362 | 98 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000710 | Nuclear Fuel Preparation Yard | 1076 | 488 | 180 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Fuel_Preparation_Yards_071.blend) · [Runtime GLB](../../assets/runtime/buildings/Fuel_Preparation_Yards_071.glb) · [Actual intact sheet](../../assets/qa/fuel_preparation_yards_071_contact.jpg) · [Condition sheet](../../assets/qa/fuel_preparation_yards_071_states.jpg) · [Distance LOD sheet](../../assets/qa/fuel_preparation_yards_071_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Fuel_Preparation_Yards_071_map.png) · [QA manifest](../../assets/qa/fuel_preparation_yards_071_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Distinct wood shelter, charcoal arch, coal sawtooth, oil cargo hall, gas closed logistics blocks, hydro staging, wind warehouse, solar canopy, geothermal workshop and generic closed civil nuclear receiving hall; static art, no technical process. No game simulation or physical-device FPS.



## ✅ Created primary exterior shells (Batch 072: Energy generation houses)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-000711 | Wood Generation House | 1598 | 446 | 124 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000712 | Charcoal Generation House | 1676 | 411 | 145 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000713 | Coal Generation House | 913 | 665 | 150 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000714 | Oil Generation House | 922 | 432 | 128 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000715 | Natural Gas Generation House | 820 | 572 | 144 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000716 | Hydropower Generation House | 1454 | 570 | 162 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000717 | Wind Generation House | 746 | 330 | 110 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000718 | Solar Generation House | 638 | 466 | 74 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000719 | Geothermal Generation House | 968 | 422 | 156 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000720 | Nuclear Generation House | 698 | 506 | 156 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Energy_Generation_Houses_072.blend) · [Runtime GLB](../../assets/runtime/buildings/Energy_Generation_Houses_072.glb) · [Actual intact sheet](../../assets/qa/energy_generation_houses_072_contact.jpg) · [Condition sheet](../../assets/qa/energy_generation_houses_072_states.jpg) · [Distance LOD sheet](../../assets/qa/energy_generation_houses_072_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Energy_Generation_Houses_072_map.png) · [QA manifest](../../assets/qa/energy_generation_houses_072_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Distinct wood/charcoal/coal houses, oil tanks, gas hall, hydro channel, wind control, solar panel roof, geothermal exterior markers and opaque civil nuclear power dome; representational art only, no reactor internals or operational process. No game simulation or physical-device FPS.

## ✅ Independent cumulative 1,013-asset audit

[Exact pinned audit JSON](cumulative_asset_audit_1013.json), commit 87396e86a42897af5dabe74dbe5e1993066f7fd3: 143 actual GLBs, 6,044 mesh nodes, 119 QA manifests, all 16 prior building R2 fixes preserved; no discrepancies. All 20 fauna at that checkpoint have 15 clips. Theoretical mobile textures 775.25 MiB if simultaneously decoded, not actual residency; streaming and dedup required. No physical Android FPS claim. This is historical exact pinned evidence, not a claim of re-auditing current added packs.



## ✅ Created primary exterior shells (Batch 073: Energy conversion plant exteriors)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-000721 | Wood Conversion Plant | 626 | 482 | 128 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000722 | Charcoal Conversion Plant | 1253 | 375 | 138 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000723 | Coal Conversion Plant | 978 | 726 | 166 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000724 | Oil Conversion Plant | 1086 | 410 | 120 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000725 | Natural Gas Conversion Plant | 1506 | 532 | 120 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000726 | Hydropower Conversion Plant | 710 | 534 | 140 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000727 | Wind Conversion Plant | 1124 | 494 | 98 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000728 | Solar Conversion Plant | 870 | 426 | 110 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000729 | Geothermal Conversion Plant | 1198 | 562 | 200 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000730 | Nuclear Conversion Plant | 1260 | 542 | 112 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Energy_Conversion_Plants_073.blend) · [Runtime GLB](../../assets/runtime/buildings/Energy_Conversion_Plants_073.glb) · [Actual intact sheet](../../assets/qa/energy_conversion_plants_073_contact.jpg) · [Condition sheet](../../assets/qa/energy_conversion_plants_073_states.jpg) · [Distance LOD sheet](../../assets/qa/energy_conversion_plants_073_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Energy_Conversion_Plants_073_map.png) · [QA manifest](../../assets/qa/energy_conversion_plants_073_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Distinct wood sloped hall, charcoal polygon wing, coal monitor and tall annex, oil vault, gas offset vaults, hydro waterfront, wind office, solar hip wing, geothermal stepped compound and generic opaque civil nuclear flat-roof enclosure; static visual only. No game simulation or physical-device FPS.



## ✅ Created primary exterior shells (Batch 074: Energy storage facility exteriors)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-000731 | Wood Energy Storage Facility | 632 | 520 | 180 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000732 | Charcoal Energy Storage Facility | 618 | 398 | 93 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000733 | Coal Energy Storage Facility | 540 | 324 | 70 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000734 | Oil Energy Storage Facility | 502 | 318 | 80 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000735 | Natural Gas Energy Storage Facility | 598 | 518 | 184 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000736 | Hydropower Energy Storage Facility | 1087 | 211 | 133 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000737 | Wind Energy Storage Facility | 1170 | 498 | 140 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000738 | Solar Energy Storage Facility | 564 | 420 | 136 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000739 | Geothermal Energy Storage Facility | 628 | 420 | 168 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000740 | Nuclear Energy Storage Facility | 1302 | 590 | 176 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Energy_Storage_Facilities_074.blend) · [Runtime GLB](../../assets/runtime/buildings/Energy_Storage_Facilities_074.glb) · [Actual intact sheet](../../assets/qa/energy_storage_facilities_074_contact.jpg) · [Condition sheet](../../assets/qa/energy_storage_facilities_074_states.jpg) · [Distance LOD sheet](../../assets/qa/energy_storage_facilities_074_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Energy_Storage_Facilities_074_map.png) · [QA manifest](../../assets/qa/energy_storage_facilities_074_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Distinct covered log shelter, charcoal silos, coal bunker, oil tank cluster, gas globe markers, hydro retention basins, wind grid modules, solar dark wings, geothermal green dome and generic opaque grid storage halls; static exterior only. No game simulation or physical-device FPS.



## ✅ Created primary exterior shells (Batch 075: Energy distribution substations)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-000741 | Wood Distribution Substation | 1886 | 502 | 192 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000742 | Charcoal Distribution Substation | 1530 | 526 | 200 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000743 | Coal Distribution Substation | 1452 | 720 | 234 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000744 | Oil Distribution Substation | 1438 | 618 | 192 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000745 | Natural Gas Distribution Substation | 1490 | 716 | 204 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000746 | Hydropower Distribution Substation | 974 | 654 | 224 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000747 | Wind Distribution Substation | 1242 | 786 | 212 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000748 | Solar Distribution Substation | 766 | 580 | 202 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000749 | Geothermal Distribution Substation | 988 | 712 | 212 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000750 | Nuclear Distribution Substation | 1200 | 540 | 230 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Energy_Distribution_Substations_075.blend) · [Runtime GLB](../../assets/runtime/buildings/Energy_Distribution_Substations_075.glb) · [Actual intact sheet](../../assets/qa/energy_distribution_substations_075_contact.jpg) · [Condition sheet](../../assets/qa/energy_distribution_substations_075_states.jpg) · [Distance LOD sheet](../../assets/qa/energy_distribution_substations_075_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Energy_Distribution_Substations_075_map.png) · [QA manifest](../../assets/qa/energy_distribution_substations_075_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Distinct small gable, charcoal polygon yard, coal stepped portal, oil arch, gas monitor, hydro waterfront, wind mast, solar canopy, geothermal stepped wings and civil grid protected U courtyard; decorative opaque electrical exterior only, no operating engineering. No game simulation or physical-device FPS.

**Household utilities:** 30 new original HUT primaries, 180 static runtime/state meshes and 30 icons; eight optional animated replacements (16 mesh nodes, eight actual clips) excluded from unique count. [Household status](household_status.md), [crosswalk](household_visual_crosswalk.csv); all 142 HUT source profiles reviewed; no interior models, service simulation or actual physical FPS.



## ✅ Created primary exterior shells (Batch 076: Transport loading depots)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-000751 | Footpath Loading Depot | 1032 | 276 | 150 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000752 | Pack Animal Loading Depot | 1506 | 528 | 226 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000753 | Cart Loading Depot | 1924 | 404 | 176 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000754 | River Barge Loading Depot | 1288 | 476 | 164 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000755 | Sailing Ship Loading Depot | 1892 | 512 | 156 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000756 | Rail Loading Depot | 984 | 550 | 144 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000757 | Road Truck Loading Depot | 1440 | 504 | 186 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000758 | Air Cargo Loading Depot | 1068 | 476 | 128 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000759 | Pipeline Loading Depot | 960 | 552 | 140 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000760 | Orbital Cargo Loading Depot | 1030 | 430 | 150 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Transport_Loading_Depots_076.blend) · [Runtime GLB](../../assets/runtime/buildings/Transport_Loading_Depots_076.glb) · [Actual intact sheet](../../assets/qa/transport_loading_depots_076_contact.jpg) · [Condition sheet](../../assets/qa/transport_loading_depots_076_states.jpg) · [Distance LOD sheet](../../assets/qa/transport_loading_depots_076_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Transport_Loading_Depots_076_map.png) · [QA manifest](../../assets/qa/transport_loading_depots_076_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Footpath shelter, pack stable, cart wings, barge timber deck, sail stone wharf, rail platform, truck dock, air cargo vault, pipeline service block and orbital ground-side terminal; original visibly separate exterior forms. No game simulation or physical-device FPS.



## ✅ Created primary exterior shells (Batch 077: Transport transfer terminals)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-000761 | Footpath Transfer Terminal | 1392 | 246 | 96 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000762 | Pack Animal Transfer Terminal | 2320 | 678 | 226 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000763 | Cart Transfer Terminal | 1944 | 406 | 180 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000764 | River Barge Transfer Terminal | 1792 | 558 | 208 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000765 | Sailing Ship Transfer Terminal | 2326 | 604 | 188 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000766 | Rail Transfer Terminal | 1816 | 526 | 218 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000767 | Road Truck Transfer Terminal | 1988 | 468 | 160 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000768 | Air Cargo Transfer Terminal | 1698 | 412 | 132 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000769 | Pipeline Transfer Terminal | 942 | 596 | 140 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000770 | Orbital Cargo Transfer Terminal | 1658 | 546 | 172 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Transport_Transfer_Terminals_077.blend) · [Runtime GLB](../../assets/runtime/buildings/Transport_Transfer_Terminals_077.glb) · [Actual intact sheet](../../assets/qa/transport_transfer_terminals_077_contact.jpg) · [Condition sheet](../../assets/qa/transport_transfer_terminals_077_states.jpg) · [Distance LOD sheet](../../assets/qa/transport_transfer_terminals_077_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Transport_Transfer_Terminals_077_map.png) · [QA manifest](../../assets/qa/transport_transfer_terminals_077_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Crossroads shelter, pack U court, cart canopy, twin barge docks, paired stone sail piers, rail island, truck U cross dock, air cargo perpendicular halls, pipeline service block and faceted orbital ground terminal. Static visual only. No game simulation or physical-device FPS.



## ✅ Created primary exterior shells (Batch 078: Transport maintenance workshops)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-000771 | Footpath Maintenance Workshop | 792 | 286 | 120 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000772 | Pack Animal Maintenance Workshop | 1582 | 672 | 232 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000773 | Cart Maintenance Workshop | 960 | 554 | 140 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000774 | River Barge Maintenance Workshop | 1408 | 578 | 192 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000775 | Sailing Ship Maintenance Workshop | 1974 | 622 | 170 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000776 | Rail Maintenance Workshop | 2120 | 552 | 146 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000777 | Road Truck Maintenance Workshop | 1068 | 516 | 188 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000778 | Air Cargo Maintenance Workshop | 1432 | 384 | 112 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000779 | Pipeline Maintenance Workshop | 724 | 490 | 130 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000780 | Orbital Cargo Maintenance Workshop | 432 | 244 | 112 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Transport_Maintenance_Workshops_078.blend) · [Runtime GLB](../../assets/runtime/buildings/Transport_Maintenance_Workshops_078.glb) · [Actual intact sheet](../../assets/qa/transport_maintenance_workshops_078_contact.jpg) · [Condition sheet](../../assets/qa/transport_maintenance_workshops_078_states.jpg) · [Distance LOD sheet](../../assets/qa/transport_maintenance_workshops_078_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Transport_Maintenance_Workshops_078_map.png) · [QA manifest](../../assets/qa/transport_maintenance_workshops_078_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Hipped tool hut, raised stable, broken-pitch cart shed, shore barge landing, sail vault, rail angled garages, truck closed repair hall, air offset vaults, pipeline inert cargo and orbital faceted ground workshop, static art only. No game simulation or physical-device FPS.



## ✅ Created primary exterior shells (Batch 079: Freight storage hubs)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-000781 | Footpath Freight Storage Hub | 940 | 272 | 150 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000782 | Pack Animal Freight Storage Hub | 2090 | 472 | 184 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000783 | Cart Freight Storage Hub | 2286 | 328 | 130 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000784 | River Barge Freight Storage Hub | 1466 | 378 | 78 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000785 | Sailing Ship Freight Storage Hub | 2102 | 520 | 126 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000786 | Rail Freight Storage Hub | 1038 | 462 | 102 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000787 | Road Truck Freight Storage Hub | 822 | 368 | 104 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000788 | Air Cargo Freight Storage Hub | 1558 | 350 | 104 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000789 | Pipeline Freight Storage Hub | 654 | 378 | 104 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000790 | Orbital Cargo Freight Storage Hub | 328 | 228 | 98 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Freight_Storage_Hubs_079.blend) · [Runtime GLB](../../assets/runtime/buildings/Freight_Storage_Hubs_079.glb) · [Actual intact sheet](../../assets/qa/freight_storage_hubs_079_contact.jpg) · [Condition sheet](../../assets/qa/freight_storage_hubs_079_states.jpg) · [Distance LOD sheet](../../assets/qa/freight_storage_hubs_079_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Freight_Storage_Hubs_079_map.png) · [QA manifest](../../assets/qa/freight_storage_hubs_079_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Distinct round footpath store, raised pack loft, cart L-plan, hipped river quay, gambrel sailing warehouse, sawtooth rail hall, stepped road hub, vaulted air cargo, opaque pipeline cargo and faceted orbital ground depot. No game simulation or physical-device FPS.



## ✅ Created primary exterior shells (Batch 080: Dispatch center exteriors)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-000791 | Footpath Dispatch Center | 994 | 310 | 172 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000792 | Pack Animal Dispatch Center | 686 | 440 | 170 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000793 | Cart Dispatch Center | 1034 | 326 | 178 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000794 | River Barge Dispatch Center | 1402 | 562 | 208 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000795 | Sailing Ship Dispatch Center | 1192 | 544 | 130 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000796 | Rail Dispatch Center | 1692 | 582 | 178 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000797 | Road Truck Dispatch Center | 356 | 298 | 150 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000798 | Air Cargo Dispatch Center | 940 | 392 | 120 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000799 | Pipeline Dispatch Center | 452 | 368 | 118 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000800 | Orbital Cargo Dispatch Center | 416 | 316 | 114 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Dispatch_Centers_080.blend) · [Runtime GLB](../../assets/runtime/buildings/Dispatch_Centers_080.glb) · [Actual intact sheet](../../assets/qa/dispatch_centers_080_contact.jpg) · [Condition sheet](../../assets/qa/dispatch_centers_080_states.jpg) · [Distance LOD sheet](../../assets/qa/dispatch_centers_080_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Dispatch_Centers_080_map.png) · [QA manifest](../../assets/qa/dispatch_centers_080_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Gabled woodland lodge, octagonal pack dispatch, hipped cart reception, river barge office, harbor tower, monitor rail station, terraced road office/canopy, high air cargo office, opaque pipeline office, faceted orbital ground-side office. Static art. No game simulation or physical-device FPS.



## ✅ Created primary exterior shells (Batch 081: Care shelter exteriors)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-000801 | Herbal Care Care Shelter | 608 | 332 | 152 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000802 | Midwifery Care Shelter | 904 | 410 | 122 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000803 | Trauma Care Care Shelter | 1174 | 318 | 142 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000804 | Infection Control Care Shelter | 1332 | 262 | 100 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000805 | Dentistry Care Shelter | 1224 | 350 | 140 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000806 | Surgery Care Shelter | 1260 | 258 | 78 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000807 | Maternal Care Care Shelter | 1580 | 324 | 130 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000808 | Pediatrics Care Shelter | 1560 | 314 | 106 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000809 | Rehabilitation Care Shelter | 1414 | 508 | 166 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000810 | Emergency Care Care Shelter | 482 | 356 | 124 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Care_Shelters_081.blend) · [Runtime GLB](../../assets/runtime/buildings/Care_Shelters_081.glb) · [Actual intact sheet](../../assets/qa/care_shelters_081_contact.jpg) · [Condition sheet](../../assets/qa/care_shelters_081_states.jpg) · [Distance LOD sheet](../../assets/qa/care_shelters_081_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Care_Shelters_081_map.png) · [QA manifest](../../assets/qa/care_shelters_081_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Herbal earth hut, hipped care cottage, wide masonry trauma shelter, separated infection pavilions, dentistry porch, vaulted treatment shell, maternal L-plan, twins pediatric wings, rehab garden and emergency shelter. Exterior representational art only. No game simulation or physical-device FPS.



## ✅ Created primary exterior shells (Batch 082: Treatment clinic exteriors)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-000811 | Herbal Care Treatment Clinic | 1620 | 324 | 106 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000812 | Midwifery Treatment Clinic | 1370 | 476 | 114 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000813 | Trauma Care Treatment Clinic | 386 | 278 | 102 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000814 | Infection Control Treatment Clinic | 586 | 334 | 132 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000815 | Dentistry Treatment Clinic | 920 | 370 | 160 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000816 | Surgery Treatment Clinic | 460 | 304 | 152 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000817 | Maternal Care Treatment Clinic | 1142 | 450 | 148 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000818 | Pediatrics Treatment Clinic | 594 | 382 | 150 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000819 | Rehabilitation Treatment Clinic | 686 | 442 | 168 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000820 | Emergency Care Treatment Clinic | 646 | 466 | 126 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Treatment_Clinics_082.blend) · [Runtime GLB](../../assets/runtime/buildings/Treatment_Clinics_082.glb) · [Actual intact sheet](../../assets/qa/treatment_clinics_082_contact.jpg) · [Condition sheet](../../assets/qa/treatment_clinics_082_states.jpg) · [Distance LOD sheet](../../assets/qa/treatment_clinics_082_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Treatment_Clinics_082_map.png) · [QA manifest](../../assets/qa/treatment_clinics_082_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Distinct L/U courts, two-story clinic, vault, separate pavilions, polygon reception, enclosed garden care and covered arrivals. Static exteriors, no medical procedures or game operation. No game simulation or physical-device FPS.

**Lighting visuals:** 62 original LGT primaries, 305 static lit/off/medium/distant mesh nodes including mutually exclusive color states, eight actual optional R0 motion clips excluded from primary count. [Lighting status](lighting_status.md) and [crosswalk](lighting_visual_crosswalk.csv). No live lights, fuel, terrain illumination or physical-device FPS.



## ✅ Created primary exterior shells (Batch 083: Healthcare specialist center exteriors)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-000821 | Herbal Care Specialist Center | 1880 | 496 | 148 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000822 | Midwifery Specialist Center | 800 | 476 | 148 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000823 | Trauma Care Specialist Center | 502 | 326 | 130 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000824 | Infection Control Specialist Center | 812 | 508 | 122 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000825 | Dentistry Specialist Center | 608 | 376 | 190 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000826 | Surgery Specialist Center | 716 | 400 | 130 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000827 | Maternal Care Specialist Center | 928 | 650 | 182 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000828 | Pediatrics Specialist Center | 684 | 532 | 146 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000829 | Rehabilitation Specialist Center | 1014 | 532 | 200 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000830 | Emergency Care Specialist Center | 800 | 608 | 188 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Specialist_Centers_083.blend) · [Runtime GLB](../../assets/runtime/buildings/Specialist_Centers_083.glb) · [Actual intact sheet](../../assets/qa/specialist_centers_083_contact.jpg) · [Condition sheet](../../assets/qa/specialist_centers_083_states.jpg) · [Distance LOD sheet](../../assets/qa/specialist_centers_083_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Specialist_Centers_083_map.png) · [QA manifest](../../assets/qa/specialist_centers_083_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Distinct monitor/twin wings, hipped reception, faceted modern, separated sawtooth and hip blocks, stepped civic, tranverse vault, U court, radial polygon angled, glazed terrace and tall offset emergency tower. Static exterior art only. No game simulation or physical-device FPS.



## ✅ Created primary exterior shells (Batch 084: Diagnostic laboratory exteriors)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-000831 | Herbal Care Diagnostic Laboratory | 934 | 380 | 124 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000832 | Midwifery Diagnostic Laboratory | 592 | 394 | 148 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000833 | Trauma Care Diagnostic Laboratory | 536 | 358 | 132 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000834 | Infection Control Diagnostic Laboratory | 598 | 398 | 144 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000835 | Dentistry Diagnostic Laboratory | 724 | 324 | 114 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000836 | Surgery Diagnostic Laboratory | 574 | 358 | 156 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000837 | Maternal Care Diagnostic Laboratory | 640 | 514 | 168 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000838 | Pediatrics Diagnostic Laboratory | 594 | 468 | 160 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000839 | Rehabilitation Diagnostic Laboratory | 470 | 348 | 122 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000840 | Emergency Care Diagnostic Laboratory | 534 | 456 | 164 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Diagnostic_Laboratories_084.blend) · [Runtime GLB](../../assets/runtime/buildings/Diagnostic_Laboratories_084.glb) · [Actual intact sheet](../../assets/qa/diagnostic_laboratories_084_contact.jpg) · [Condition sheet](../../assets/qa/diagnostic_laboratories_084_states.jpg) · [Distance LOD sheet](../../assets/qa/diagnostic_laboratories_084_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Diagnostic_Laboratories_084_map.png) · [QA manifest](../../assets/qa/diagnostic_laboratories_084_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Distinct monitor, hip, shed and gable, transverse annex, faceted polygon, stepped tower twin wings, staggered triple volumes, sloping ribbon and terraced arrivals; exterior visual only, no scientific equipment or operational detail. No game simulation or physical-device FPS.



## ✅ Created primary exterior shells (Batch 085: Medical supply facility exteriors)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-000841 | Herbal Care Medical Supply Facility | 1770 | 436 | 164 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000842 | Midwifery Medical Supply Facility | 726 | 440 | 164 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000843 | Trauma Care Medical Supply Facility | 776 | 518 | 112 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000844 | Infection Control Medical Supply Facility | 714 | 468 | 132 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000845 | Dentistry Medical Supply Facility | 860 | 408 | 162 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000846 | Surgery Medical Supply Facility | 1152 | 482 | 126 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000847 | Maternal Care Medical Supply Facility | 1240 | 510 | 150 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000848 | Pediatrics Medical Supply Facility | 656 | 410 | 136 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000849 | Rehabilitation Medical Supply Facility | 568 | 394 | 178 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000850 | Emergency Care Medical Supply Facility | 542 | 440 | 178 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Medical_Supply_Facilities_085.blend) · [Runtime GLB](../../assets/runtime/buildings/Medical_Supply_Facilities_085.glb) · [Actual intact sheet](../../assets/qa/medical_supply_facilities_085_contact.jpg) · [Condition sheet](../../assets/qa/medical_supply_facilities_085_states.jpg) · [Distance LOD sheet](../../assets/qa/medical_supply_facilities_085_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Medical_Supply_Facilities_085_map.png) · [QA manifest](../../assets/qa/medical_supply_facilities_085_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Distinct raised dry store, hip, sawtooth, separate monitor/shed, tall gable, vault, U court, polygon, terraced and faceted cargo shells; sealed generic cargo only, no operational medical systems. No game simulation or physical-device FPS.



## ✅ Created primary exterior shells (Batch 086: Teaching shelter exteriors)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-000851 | Literacy Teaching Shelter | 878 | 336 | 176 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000852 | Numeracy Teaching Shelter | 408 | 322 | 128 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000853 | Agronomy Teaching Shelter | 1456 | 492 | 246 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000854 | Carpentry Teaching Shelter | 880 | 346 | 120 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000855 | Masonry Teaching Shelter | 682 | 314 | 112 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000856 | Metallurgy Teaching Shelter | 1324 | 500 | 158 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000857 | Navigation Teaching Shelter | 1000 | 418 | 118 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000858 | Medicine Teaching Shelter | 1142 | 426 | 176 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000859 | Engineering Teaching Shelter | 600 | 516 | 134 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000860 | Computing Teaching Shelter | 556 | 466 | 174 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Teaching_Shelters_086.blend) · [Runtime GLB](../../assets/runtime/buildings/Teaching_Shelters_086.glb) · [Actual intact sheet](../../assets/qa/teaching_shelters_086_contact.jpg) · [Condition sheet](../../assets/qa/teaching_shelters_086_states.jpg) · [Distance LOD sheet](../../assets/qa/teaching_shelters_086_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Teaching_Shelters_086_map.png) · [QA manifest](../../assets/qa/teaching_shelters_086_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Thatched literacy, octagonal study, raised agronomy garden, hipped carpentry, gambrel masonry, monitor metallurgy, elevated navigation, vault, sawtooth engineering and terraced computing; exterior visual props only. No game simulation or physical-device FPS.



## ✅ Created primary exterior shells (Batch 087: Apprenticeship workshop exteriors)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-000861 | Literacy Apprenticeship Workshop | 1592 | 374 | 104 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000862 | Numeracy Apprenticeship Workshop | 950 | 342 | 98 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000863 | Agronomy Apprenticeship Workshop | 1060 | 424 | 200 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000864 | Carpentry Apprenticeship Workshop | 1642 | 624 | 170 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000865 | Masonry Apprenticeship Workshop | 1146 | 320 | 104 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000866 | Metallurgy Apprenticeship Workshop | 776 | 518 | 160 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000867 | Navigation Apprenticeship Workshop | 736 | 514 | 144 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000868 | Medicine Apprenticeship Workshop | 842 | 448 | 162 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000869 | Engineering Apprenticeship Workshop | 582 | 504 | 190 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000870 | Computing Apprenticeship Workshop | 496 | 490 | 150 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Apprenticeship_Workshops_087.blend) · [Runtime GLB](../../assets/runtime/buildings/Apprenticeship_Workshops_087.glb) · [Actual intact sheet](../../assets/qa/apprenticeship_workshops_087_contact.jpg) · [Condition sheet](../../assets/qa/apprenticeship_workshops_087_states.jpg) · [Distance LOD sheet](../../assets/qa/apprenticeship_workshops_087_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Apprenticeship_Workshops_087_map.png) · [QA manifest](../../assets/qa/apprenticeship_workshops_087_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Distinct hip, round, gambrel, monitor, vault, sawtooth, tower, modern and other apprenticeship study/craft exteriors, corrected workyard paving. Static visual only. No game simulation or physical-device FPS.



## ✅ Created primary exterior shells (Batch 088: Learning hall exteriors)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-000871 | Literacy Learning Hall | 942 | 384 | 128 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000872 | Numeracy Learning Hall | 774 | 516 | 192 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000873 | Agronomy Learning Hall | 1190 | 462 | 148 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000874 | Carpentry Learning Hall | 1918 | 608 | 180 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000875 | Masonry Learning Hall | 1236 | 386 | 166 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000876 | Metallurgy Learning Hall | 716 | 638 | 160 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000877 | Navigation Learning Hall | 846 | 584 | 186 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000878 | Medicine Learning Hall | 794 | 536 | 166 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000879 | Engineering Learning Hall | 702 | 624 | 174 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000880 | Computing Learning Hall | 398 | 392 | 168 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Learning_Halls_088.blend) · [Runtime GLB](../../assets/runtime/buildings/Learning_Halls_088.glb) · [Actual intact sheet](../../assets/qa/learning_halls_088_contact.jpg) · [Condition sheet](../../assets/qa/learning_halls_088_states.jpg) · [Distance LOD sheet](../../assets/qa/learning_halls_088_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Learning_Halls_088_map.png) · [QA manifest](../../assets/qa/learning_halls_088_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Distinct hipped hall portico, rotunda, U-court, timber monitor, civic vault, sawtooth, observation tower, hipped polygonal, stepped tall wing and faceted exterior. Educational exterior props only. No game simulation or physical-device FPS.



## ✅ Created primary exterior shells (Batch 089: Technical school exteriors)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-000881 | Literacy Technical School | 1468 | 620 | 212 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000882 | Numeracy Technical School | 1152 | 642 | 194 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000883 | Agronomy Technical School | 784 | 488 | 142 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000884 | Carpentry Technical School | 1668 | 624 | 212 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000885 | Masonry Technical School | 1000 | 426 | 154 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000886 | Metallurgy Technical School | 1024 | 694 | 174 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000887 | Navigation Technical School | 900 | 650 | 216 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000888 | Medicine Technical School | 1010 | 690 | 228 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000889 | Engineering Technical School | 692 | 614 | 138 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000890 | Computing Technical School | 582 | 576 | 198 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Technical_Schools_089.blend) · [Runtime GLB](../../assets/runtime/buildings/Technical_Schools_089.glb) · [Actual intact sheet](../../assets/qa/technical_schools_089_contact.jpg) · [Condition sheet](../../assets/qa/technical_schools_089_states.jpg) · [Distance LOD sheet](../../assets/qa/technical_schools_089_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Technical_Schools_089_map.png) · [QA manifest](../../assets/qa/technical_schools_089_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Distinct courtyard wings, polygon hall, angled gardens, monitor tower, paired vaults, sawtooth link, navigation tower round annex, staggered medical school, sloped engineering and faceted computing masses. Visual only. No game simulation or physical-device FPS.



## ✅ Created primary exterior shells (Batch 090: Knowledge archive exteriors)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-000891 | Literacy Knowledge Archive | 408 | 310 | 118 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000892 | Numeracy Knowledge Archive | 516 | 338 | 116 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000893 | Agronomy Knowledge Archive | 1108 | 436 | 146 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000894 | Carpentry Knowledge Archive | 738 | 332 | 144 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000895 | Masonry Knowledge Archive | 506 | 400 | 148 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000896 | Metallurgy Knowledge Archive | 406 | 336 | 160 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000897 | Navigation Knowledge Archive | 494 | 396 | 170 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000898 | Medicine Knowledge Archive | 562 | 418 | 140 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000899 | Engineering Knowledge Archive | 528 | 450 | 192 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000900 | Computing Knowledge Archive | 466 | 340 | 146 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Knowledge_Archives_090.blend) · [Runtime GLB](../../assets/runtime/buildings/Knowledge_Archives_090.glb) · [Actual intact sheet](../../assets/qa/knowledge_archives_090_contact.jpg) · [Condition sheet](../../assets/qa/knowledge_archives_090_states.jpg) · [Distance LOD sheet](../../assets/qa/knowledge_archives_090_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Knowledge_Archives_090_map.png) · [QA manifest](../../assets/qa/knowledge_archives_090_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Distinct hipped archive, rotunda, U court, gambrel, transverse vault, stepped tower, twin polygon reception, monitor step and faceted civic forms, static educational exterior only. No game simulation or physical-device FPS.



## ✅ Created primary exterior shells (Batch 091: Observation station exteriors)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-000901 | Stone Tools Observation Station | 634 | 346 | 150 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000902 | Fire Management Observation Station | 846 | 308 | 84 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000903 | Crop Selection Observation Station | 1264 | 454 | 218 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000904 | Animal Breeding Observation Station | 1466 | 466 | 164 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000905 | Metallurgy Observation Station | 702 | 350 | 124 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000906 | Mechanics Observation Station | 1350 | 516 | 162 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000907 | Chemistry Observation Station | 490 | 384 | 122 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000908 | Electricity Observation Station | 406 | 352 | 146 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000909 | Computing Observation Station | 432 | 342 | 148 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000910 | Space Systems Observation Station | 426 | 360 | 148 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Observation_Stations_091.blend) · [Runtime GLB](../../assets/runtime/buildings/Observation_Stations_091.glb) · [Actual intact sheet](../../assets/qa/observation_stations_091_contact.jpg) · [Condition sheet](../../assets/qa/observation_stations_091_states.jpg) · [Distance LOD sheet](../../assets/qa/observation_stations_091_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Observation_Stations_091_map.png) · [QA manifest](../../assets/qa/observation_stations_091_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Distinct thatched sample shelter, stone court, raised crop lodge, empty animal-viewing pen, stone/gambrel/monitor, vault/stepped/faceted observation architecture. Exterior art only. No game simulation or physical-device FPS.

**Water exterior visuals:** 39 WTR primary, 237 static mesh nodes including three steel variants (alias WTR026 shares WTR025 family), 12 optional decorative motion clips excluded from count. [Water status](water_status.md) and [crosswalk](water_visual_crosswalk.csv). No hydraulic, water-quality, structural or gameplay certification.



## ✅ Created primary exterior shells (Batch 092: Experimental workshops)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-000911 | Stone Tools Experimental Workshop | 832 | 314 | 128 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000912 | Fire Management Experimental Workshop | 868 | 294 | 64 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000913 | Crop Selection Experimental Workshop | 1548 | 444 | 212 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000914 | Animal Breeding Experimental Workshop | 930 | 446 | 152 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000915 | Metallurgy Experimental Workshop | 1178 | 368 | 116 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000916 | Mechanics Experimental Workshop | 574 | 490 | 122 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000917 | Chemistry Experimental Workshop | 576 | 450 | 180 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000918 | Electricity Experimental Workshop | 520 | 394 | 180 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000919 | Computing Experimental Workshop | 544 | 454 | 174 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000920 | Space Systems Experimental Workshop | 398 | 284 | 156 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Experimental_Workshops_092.blend) · [Runtime GLB](../../assets/runtime/buildings/Experimental_Workshops_092.glb) · [Actual intact sheet](../../assets/qa/experimental_workshops_092_contact.jpg) · [Condition sheet](../../assets/qa/experimental_workshops_092_states.jpg) · [Distance LOD sheet](../../assets/qa/experimental_workshops_092_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Experimental_Workshops_092_map.png) · [QA manifest](../../assets/qa/experimental_workshops_092_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. distinct visual-only research workshop shells: hipped stone-tool shelter, round fire-management earth lodge with decorative weathered court, raised crop workshop, empty animal-viewing court, vaulted metallurgy shell, mechanics sawtooth pavilion, chemistry monitor and flat building, electricity stepped/faceted wing, computing glazed terrace, space ground-side faceted structure. Inert sealed samples and architecture only, no experiments, operational machinery, chemical/biological/electrical procedures or vehicle/launch engineering. No game simulation or physical-device FPS.



## ✅ Created primary exterior shells (Batch 093: Applied research laboratories)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-000921 | Stone Tools Applied Research Laboratory | 1204 | 262 | 116 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000922 | Fire Management Applied Research Laboratory | 558 | 374 | 76 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000923 | Crop Selection Applied Research Laboratory | 628 | 428 | 118 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000924 | Animal Breeding Applied Research Laboratory | 692 | 542 | 182 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000925 | Metallurgy Applied Research Laboratory | 468 | 362 | 144 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000926 | Mechanics Applied Research Laboratory | 646 | 520 | 164 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000927 | Chemistry Applied Research Laboratory | 426 | 356 | 150 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000928 | Electricity Applied Research Laboratory | 418 | 364 | 146 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000929 | Computing Applied Research Laboratory | 476 | 410 | 138 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000930 | Space Systems Applied Research Laboratory | 398 | 328 | 170 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Applied_Research_Laboratories_093.blend) · [Runtime GLB](../../assets/runtime/buildings/Applied_Research_Laboratories_093.glb) · [Actual intact sheet](../../assets/qa/applied_research_laboratories_093_contact.jpg) · [Condition sheet](../../assets/qa/applied_research_laboratories_093_states.jpg) · [Distance LOD sheet](../../assets/qa/applied_research_laboratories_093_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Applied_Research_Laboratories_093_map.png) · [QA manifest](../../assets/qa/applied_research_laboratories_093_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. separate visual-only research structures: gabled stone tools and round sample pavilion, fire-management hip/lean-to and weathered court, crop paired hip/gable wings, animal monitor and empty fenced shelter, metallurgy vaulted and sloped annex, mechanics sawtooth and taller block, chemistry stepped/polygonal, electricity terraced/slope, computing faceted/modern wing, space ground-side stepped/angular office. Nonfunctional decorative exterior elements only; no technical equipment, operating experiments, dangerous processes, chemical/biological/electrical systems, aerospace or weapons. No game simulation or physical-device FPS.



## ✅ Created primary exterior shells (Batch 094: Prototype testing facilities)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-000931 | Stone Tools Prototype Testing Facility | 1126 | 382 | 138 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000932 | Fire Management Prototype Testing Facility | 1186 | 340 | 96 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000933 | Crop Selection Prototype Testing Facility | 938 | 334 | 138 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000934 | Animal Breeding Prototype Testing Facility | 750 | 434 | 130 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000935 | Metallurgy Prototype Testing Facility | 890 | 364 | 102 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000936 | Mechanics Prototype Testing Facility | 632 | 506 | 160 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000937 | Chemistry Prototype Testing Facility | 598 | 422 | 144 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000938 | Electricity Prototype Testing Facility | 386 | 316 | 158 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000939 | Computing Prototype Testing Facility | 744 | 474 | 166 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000940 | Space Systems Prototype Testing Facility | 436 | 322 | 144 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Prototype_Testing_Facilities_094.blend) · [Runtime GLB](../../assets/runtime/buildings/Prototype_Testing_Facilities_094.glb) · [Actual intact sheet](../../assets/qa/prototype_testing_facilities_094_contact.jpg) · [Condition sheet](../../assets/qa/prototype_testing_facilities_094_states.jpg) · [Distance LOD sheet](../../assets/qa/prototype_testing_facilities_094_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Prototype_Testing_Facilities_094_map.png) · [QA manifest](../../assets/qa/prototype_testing_facilities_094_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. distinct visual-only exterior facilities: hipped craft pavilion, round records shelter, field lodge/raised view, gambrel empty animal court, heavy vaulted stone shell, sawtooth hall and orthogonal office, separate monitor/shed blocks, stepped/faceted wing, glazed/polygonal campus, terrestrial faceted and vaulted facility. Generic decorative scenery only, no prototypes, functional testing apparatus, dangerous processes, operational technical procedures or aerospace/weapon engineering. No game simulation or physical-device FPS.



## ✅ Created primary exterior shells (Batch 095: Research archives)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-000941 | Stone Tools Research Archive | 728 | 320 | 154 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000942 | Fire Management Research Archive | 848 | 428 | 158 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000943 | Crop Selection Research Archive | 1172 | 452 | 148 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000944 | Animal Breeding Research Archive | 858 | 534 | 162 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000945 | Metallurgy Research Archive | 512 | 360 | 174 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000946 | Mechanics Research Archive | 546 | 422 | 170 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000947 | Chemistry Research Archive | 520 | 404 | 152 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000948 | Electricity Research Archive | 500 | 448 | 148 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000949 | Computing Research Archive | 476 | 410 | 138 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000950 | Space Systems Research Archive | 510 | 392 | 184 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Research_Archives_095.blend) · [Runtime GLB](../../assets/runtime/buildings/Research_Archives_095.glb) · [Actual intact sheet](../../assets/qa/research_archives_095_contact.jpg) · [Condition sheet](../../assets/qa/research_archives_095_states.jpg) · [Distance LOD sheet](../../assets/qa/research_archives_095_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Research_Archives_095_map.png) · [QA manifest](../../assets/qa/research_archives_095_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Distinct civic archive exteriors; original visual-only designs and no equipment or technical systems. No game simulation or physical-device FPS.



## ✅ Created primary exterior shells (Batch 096: Biome-specific household shelters)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-000951 | Forest Household Shelter | 292 | 168 | 56 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000952 | Desert Household Shelter | 254 | 162 | 50 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000953 | Mountain Household Shelter | 306 | 244 | 76 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000954 | Riverside Household Shelter | 428 | 300 | 148 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000955 | Lakeside Household Shelter | 470 | 236 | 85 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000956 | Coastal Household Shelter | 274 | 174 | 58 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000957 | Plains Household Shelter | 338 | 128 | 53 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000958 | Wetland Household Shelter | 432 | 304 | 148 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000959 | Tundra Household Shelter | 362 | 152 | 77 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000960 | Volcanic Household Shelter | 290 | 192 | 36 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Household_Shelters_096.blend) · [Runtime GLB](../../assets/runtime/buildings/Household_Shelters_096.glb) · [Actual intact sheet](../../assets/qa/household_shelters_096_contact.jpg) · [Condition sheet](../../assets/qa/household_shelters_096_states.jpg) · [Distance LOD sheet](../../assets/qa/household_shelters_096_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Household_Shelters_096_map.png) · [QA manifest](../../assets/qa/household_shelters_096_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Distinct Stone Age–Neolithic forest, arid, mountain, river, lake, coast, plains, wetland, tundra and volcanic representative exterior designs. No game simulation or physical-device FPS.



## ✅ Created primary exterior shells (Batch 097: Biome-specific family residences)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-000961 | Forest Family Residence | 442 | 294 | 102 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000962 | Desert Family Residence | 410 | 296 | 84 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000963 | Mountain Family Residence | 456 | 370 | 122 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000964 | Riverside Family Residence | 676 | 524 | 196 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000965 | Lakeside Family Residence | 462 | 300 | 105 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000966 | Coastal Family Residence | 388 | 284 | 84 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000967 | Plains Family Residence | 470 | 336 | 90 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000968 | Wetland Family Residence | 680 | 528 | 196 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000969 | Tundra Family Residence | 470 | 260 | 114 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000970 | Volcanic Family Residence | 430 | 308 | 76 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Family_Residences_097.blend) · [Runtime GLB](../../assets/runtime/buildings/Family_Residences_097.glb) · [Actual intact sheet](../../assets/qa/family_residences_097_contact.jpg) · [Condition sheet](../../assets/qa/family_residences_097_states.jpg) · [Distance LOD sheet](../../assets/qa/family_residences_097_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Family_Residences_097_map.png) · [QA manifest](../../assets/qa/family_residences_097_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Ten different biome-specific early family residence silhouettes, compounds, stilt and paired shelters; exterior-only. No game simulation or physical-device FPS.



## ✅ Created primary exterior shells (Batch 098: Biome-specific communal residences)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-000971 | Forest Communal Residence | 638 | 436 | 102 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000972 | Desert Communal Residence | 628 | 564 | 100 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000973 | Mountain Communal Residence | 644 | 502 | 126 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000974 | Riverside Communal Residence | 724 | 576 | 196 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000975 | Lakeside Communal Residence | 434 | 300 | 122 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000976 | Coastal Communal Residence | 466 | 338 | 84 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000977 | Plains Communal Residence | 514 | 372 | 140 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000978 | Wetland Communal Residence | 732 | 580 | 196 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000979 | Tundra Communal Residence | 494 | 356 | 151 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000980 | Volcanic Communal Residence | 672 | 552 | 116 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Communal_Residences_098.blend) · [Runtime GLB](../../assets/runtime/buildings/Communal_Residences_098.glb) · [Actual intact sheet](../../assets/qa/communal_residences_098_contact.jpg) · [Condition sheet](../../assets/qa/communal_residences_098_states.jpg) · [Distance LOD sheet](../../assets/qa/communal_residences_098_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Communal_Residences_098_map.png) · [QA manifest](../../assets/qa/communal_residences_098_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Ten distinct biome-specific communal exteriors, irregular habitat patches and larger traditional compound shapes. No game simulation or physical-device FPS.



## ✅ Created primary exterior shells (Batch 099: Biome-specific worker housing)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-000981 | Forest Worker Housing | 584 | 382 | 100 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000982 | Desert Worker Housing | 512 | 406 | 82 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000983 | Mountain Worker Housing | 622 | 460 | 138 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000984 | Riverside Worker Housing | 674 | 490 | 122 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000985 | Lakeside Worker Housing | 488 | 400 | 94 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000986 | Coastal Worker Housing | 458 | 298 | 90 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000987 | Plains Worker Housing | 512 | 370 | 88 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000988 | Wetland Worker Housing | 542 | 446 | 102 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000989 | Tundra Worker Housing | 492 | 336 | 106 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000990 | Volcanic Worker Housing | 554 | 440 | 76 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Worker_Housing_099.blend) · [Runtime GLB](../../assets/runtime/buildings/Worker_Housing_099.glb) · [Actual intact sheet](../../assets/qa/worker_housing_099_contact.jpg) · [Condition sheet](../../assets/qa/worker_housing_099_states.jpg) · [Distance LOD sheet](../../assets/qa/worker_housing_099_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Worker_Housing_099_map.png) · [QA manifest](../../assets/qa/worker_housing_099_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Ten original early worker housing exteriors, climate-specific roofs and quay/stilt access, no interiors or operation. No game simulation or physical-device FPS.

**Energy exteriors:** 26 unique inert ENG primary, 156 static mesh nodes and three optional decorative motion clips, not counted as assets. [Status](energy_status.md), [crosswalk](energy_visual_crosswalk.csv). No energy/power/fuel engineering or gameplay.



## ✅ Created primary exterior shells (Batch 100: Biome-specific multiunit residences)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-000991 | Forest Multiunit Residence | 746 | 576 | 112 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000992 | Desert Multiunit Residence | 710 | 660 | 106 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000993 | Mountain Multiunit Residence | 734 | 542 | 124 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000994 | Riverside Multiunit Residence | 838 | 686 | 152 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000995 | Lakeside Multiunit Residence | 720 | 618 | 122 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000996 | Coastal Multiunit Residence | 580 | 468 | 108 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000997 | Plains Multiunit Residence | 730 | 562 | 110 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000998 | Wetland Multiunit Residence | 694 | 654 | 132 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-000999 | Tundra Multiunit Residence | 572 | 408 | 114 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001000 | Volcanic Multiunit Residence | 788 | 670 | 100 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Multiunit_Residences_100.blend) · [Runtime GLB](../../assets/runtime/buildings/Multiunit_Residences_100.glb) · [Actual intact sheet](../../assets/qa/multiunit_residences_100_contact.jpg) · [Condition sheet](../../assets/qa/multiunit_residences_100_states.jpg) · [Distance LOD sheet](../../assets/qa/multiunit_residences_100_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Multiunit_Residences_100_map.png) · [QA manifest](../../assets/qa/multiunit_residences_100_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Ten original climate-adapted multilevel residence exteriors, differentiated stacked forms, covered entries, balconies and roof designs. No game simulation or physical-device FPS.



## ✅ Created primary exterior shells (Batch 101: Gathering camps)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-001001 | Berries Gathering Camp | 730 | 274 | 82 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001002 | Mushrooms Gathering Camp | 227 | 161 | 54 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001003 | Medicinal Herbs Gathering Camp | 505 | 225 | 77 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001004 | Reeds Gathering Camp | 572 | 236 | 72 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001005 | Wild Grains Gathering Camp | 315 | 225 | 74 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001006 | Resin Gathering Camp | 401 | 255 | 69 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001007 | Honey Gathering Camp | 458 | 226 | 78 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001008 | Loose Stone Gathering Camp | 411 | 157 | 60 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001009 | Clay Gathering Camp | 275 | 259 | 56 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001010 | Seaweed Gathering Camp | 355 | 265 | 82 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Gathering_Camps_101.blend) · [Runtime GLB](../../assets/runtime/buildings/Gathering_Camps_101.glb) · [Actual intact sheet](../../assets/qa/gathering_camps_101_contact.jpg) · [Condition sheet](../../assets/qa/gathering_camps_101_states.jpg) · [Distance LOD sheet](../../assets/qa/gathering_camps_101_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Gathering_Camps_101_map.png) · [QA manifest](../../assets/qa/gathering_camps_101_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Original functional-looking early resource-gathering shelters with distinct habitat/resource cues; exterior art only. No game simulation or physical-device FPS.



## ✅ Created primary exterior shells (Batch 102: Harvest shelters)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-001011 | Berries Harvest Shelter | 779 | 361 | 78 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001012 | Mushrooms Harvest Shelter | 274 | 231 | 50 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001013 | Medicinal Herbs Harvest Shelter | 342 | 272 | 56 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001014 | Reeds Harvest Shelter | 806 | 338 | 94 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001015 | Wild Grains Harvest Shelter | 657 | 373 | 111 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001016 | Resin Harvest Shelter | 361 | 263 | 55 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001017 | Honey Harvest Shelter | 437 | 311 | 88 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001018 | Loose Stone Harvest Shelter | 585 | 223 | 68 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001019 | Clay Harvest Shelter | 515 | 301 | 75 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001020 | Seaweed Harvest Shelter | 723 | 401 | 90 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Harvest_Shelters_102.blend) · [Runtime GLB](../../assets/runtime/buildings/Harvest_Shelters_102.glb) · [Actual intact sheet](../../assets/qa/harvest_shelters_102_contact.jpg) · [Condition sheet](../../assets/qa/harvest_shelters_102_states.jpg) · [Distance LOD sheet](../../assets/qa/harvest_shelters_102_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Harvest_Shelters_102_map.png) · [QA manifest](../../assets/qa/harvest_shelters_102_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Original early receiving/storage shelter exteriors with trays, arches, porches, raised landings, distinct footprints. No game simulation or physical-device FPS.

**Infrastructure exteriors:** 44 unique INF primary, 222 static mesh nodes, R2 map-only per canonical, two optional decorative motion clips. [Status](infrastructure_status.md), [crosswalk](infrastructure_visual_crosswalk.csv). No terrain/engineering/gameplay.



## ✅ Created primary exterior shells (Batch 103: Sorting stations)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-001021 | Berries Sorting Station | 502 | 372 | 74 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001022 | Mushrooms Sorting Station | 427 | 342 | 66 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001023 | Medicinal Herbs Sorting Station | 530 | 436 | 84 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001024 | Reeds Sorting Station | 962 | 486 | 114 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001025 | Wild Grains Sorting Station | 833 | 447 | 132 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001026 | Resin Sorting Station | 553 | 403 | 83 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001027 | Honey Sorting Station | 525 | 419 | 74 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001028 | Loose Stone Sorting Station | 738 | 386 | 132 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001029 | Clay Sorting Station | 521 | 455 | 134 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001030 | Seaweed Sorting Station | 566 | 462 | 106 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Sorting_Stations_103.blend) · [Runtime GLB](../../assets/runtime/buildings/Sorting_Stations_103.glb) · [Actual intact sheet](../../assets/qa/sorting_stations_103_contact.jpg) · [Condition sheet](../../assets/qa/sorting_stations_103_states.jpg) · [Distance LOD sheet](../../assets/qa/sorting_stations_103_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Sorting_Stations_103_map.png) · [QA manifest](../../assets/qa/sorting_stations_103_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Distinct original sorting exterior divided trays, material bays, arched/hipped/gabled shade and waterfront platforms; visual only. No game simulation or physical-device FPS.



## ✅ Created primary exterior shells (Batch 104: Preservation depots)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-001031 | Berries Preservation Depot | 648 | 516 | 128 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001032 | Mushrooms Preservation Depot | 283 | 236 | 70 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001033 | Medicinal Herbs Preservation Depot | 800 | 676 | 158 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001034 | Reeds Preservation Depot | 808 | 574 | 142 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001035 | Wild Grains Preservation Depot | 654 | 442 | 161 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001036 | Resin Preservation Depot | 606 | 498 | 77 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001037 | Honey Preservation Depot | 683 | 521 | 123 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001038 | Loose Stone Preservation Depot | 600 | 522 | 214 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001039 | Clay Preservation Depot | 596 | 568 | 165 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001040 | Seaweed Preservation Depot | 607 | 519 | 124 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Preservation_Depots_104.blend) · [Runtime GLB](../../assets/runtime/buildings/Preservation_Depots_104.glb) · [Actual intact sheet](../../assets/qa/preservation_depots_104_contact.jpg) · [Condition sheet](../../assets/qa/preservation_depots_104_states.jpg) · [Distance LOD sheet](../../assets/qa/preservation_depots_104_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Preservation_Depots_104_map.png) · [QA manifest](../../assets/qa/preservation_depots_104_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Distinct early storage exterior archetypes with raised and closed weather-protected spaces; visual only. No game simulation or physical-device FPS.



## ✅ Created primary exterior shells (Batch 105: Regeneration station exteriors)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-001041 | Berries Regeneration Station | 964 | 472 | 98 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001042 | Mushrooms Regeneration Station | 355 | 294 | 72 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001043 | Medicinal Herbs Regeneration Station | 670 | 450 | 88 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001044 | Reeds Regeneration Station | 680 | 302 | 84 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001045 | Wild Grains Regeneration Station | 772 | 456 | 106 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001046 | Resin Regeneration Station | 650 | 414 | 54 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001047 | Honey Regeneration Station | 830 | 354 | 72 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001048 | Loose Stone Regeneration Station | 314 | 298 | 70 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001049 | Clay Regeneration Station | 382 | 176 | 57 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001050 | Seaweed Regeneration Station | 310 | 238 | 60 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Regeneration_Stations_105.blend) · [Runtime GLB](../../assets/runtime/buildings/Regeneration_Stations_105.glb) · [Actual intact sheet](../../assets/qa/regeneration_stations_105_contact.jpg) · [Condition sheet](../../assets/qa/regeneration_stations_105_states.jpg) · [Distance LOD sheet](../../assets/qa/regeneration_stations_105_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Regeneration_Stations_105_map.png) · [QA manifest](../../assets/qa/regeneration_stations_105_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Distinct habitat stewardship exteriors and surrounding decorative landscape; no actual ecosystem or geological regeneration claim. No game simulation or physical-device FPS.



## ✅ Created primary exterior shells (Batch 106: Prospecting camps)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-001051 | Flint Prospecting Camp | 698 | 376 | 131 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001052 | Obsidian Prospecting Camp | 340 | 312 | 100 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001053 | Limestone Prospecting Camp | 402 | 344 | 144 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001054 | Granite Prospecting Camp | 436 | 360 | 114 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001055 | Marble Prospecting Camp | 484 | 358 | 129 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001056 | Clay Prospecting Camp | 330 | 310 | 94 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001057 | Sand Prospecting Camp | 670 | 372 | 88 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001058 | Copper Ore Prospecting Camp | 504 | 342 | 137 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001059 | Iron Ore Prospecting Camp | 534 | 406 | 137 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001060 | Coal Prospecting Camp | 558 | 436 | 147 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Prospecting_Camps_106.blend) · [Runtime GLB](../../assets/runtime/buildings/Prospecting_Camps_106.glb) · [Actual intact sheet](../../assets/qa/prospecting_camps_106_contact.jpg) · [Condition sheet](../../assets/qa/prospecting_camps_106_states.jpg) · [Distance LOD sheet](../../assets/qa/prospecting_camps_106_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Prospecting_Camps_106_map.png) · [QA manifest](../../assets/qa/prospecting_camps_106_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Ten original visually varied field shelter exteriors with geological outcrop cues; no actual extraction or engineering. No game simulation or physical-device FPS.



## ✅ Created primary exterior shells (Batch 107: Extraction face exteriors)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-001061 | Flint Extraction Face | 660 | 320 | 102 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001062 | Obsidian Extraction Face | 338 | 256 | 100 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001063 | Limestone Extraction Face | 348 | 272 | 116 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001064 | Granite Extraction Face | 394 | 272 | 108 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001065 | Marble Extraction Face | 334 | 246 | 80 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001066 | Clay Extraction Face | 372 | 290 | 100 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001067 | Sand Extraction Face | 592 | 288 | 72 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001068 | Copper Ore Extraction Face | 430 | 262 | 116 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001069 | Iron Ore Extraction Face | 370 | 282 | 124 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001070 | Coal Extraction Face | 430 | 296 | 126 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Extraction_Faces_107.blend) · [Runtime GLB](../../assets/runtime/buildings/Extraction_Faces_107.glb) · [Actual intact sheet](../../assets/qa/extraction_faces_107_contact.jpg) · [Condition sheet](../../assets/qa/extraction_faces_107_states.jpg) · [Distance LOD sheet](../../assets/qa/extraction_faces_107_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Extraction_Faces_107_map.png) · [QA manifest](../../assets/qa/extraction_faces_107_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Distinct geology-led decorative exposed face scenes and varied low field shells; no actual extraction process or engineering. No game simulation or physical-device FPS.



## ✅ Created primary exterior shells (Batch 108: Haulage station exteriors)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-001071 | Flint Haulage Station | 874 | 540 | 179 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001072 | Obsidian Haulage Station | 590 | 530 | 96 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001073 | Limestone Haulage Station | 738 | 404 | 155 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001074 | Granite Haulage Station | 526 | 420 | 136 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001075 | Marble Haulage Station | 412 | 362 | 90 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001076 | Clay Haulage Station | 590 | 540 | 152 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001077 | Sand Haulage Station | 756 | 434 | 124 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001078 | Copper Ore Haulage Station | 676 | 534 | 166 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001079 | Iron Ore Haulage Station | 664 | 566 | 134 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001080 | Coal Haulage Station | 730 | 576 | 191 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Haulage_Stations_108.blend) · [Runtime GLB](../../assets/runtime/buildings/Haulage_Stations_108.glb) · [Actual intact sheet](../../assets/qa/haulage_stations_108_contact.jpg) · [Condition sheet](../../assets/qa/haulage_stations_108_states.jpg) · [Distance LOD sheet](../../assets/qa/haulage_stations_108_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Haulage_Stations_108_map.png) · [QA manifest](../../assets/qa/haulage_stations_108_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Original varied covered load/storage exterior archetypes, static cart silhouettes and material-specific visual cues; no operation. No game simulation or physical-device FPS.



## ✅ Created primary exterior shells (Batch 109: Ore preparation works exteriors)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-001081 | Flint Ore Preparation Works | 650 | 498 | 160 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001082 | Obsidian Ore Preparation Works | 414 | 358 | 80 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001083 | Limestone Ore Preparation Works | 600 | 436 | 140 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001084 | Granite Ore Preparation Works | 636 | 508 | 136 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001085 | Marble Ore Preparation Works | 468 | 408 | 112 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001086 | Clay Ore Preparation Works | 668 | 620 | 146 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001087 | Sand Ore Preparation Works | 610 | 476 | 122 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001088 | Copper Ore Ore Preparation Works | 696 | 552 | 152 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001089 | Iron Ore Ore Preparation Works | 796 | 632 | 190 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001090 | Coal Ore Preparation Works | 660 | 580 | 152 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Ore_Preparation_Works_109.blend) · [Runtime GLB](../../assets/runtime/buildings/Ore_Preparation_Works_109.glb) · [Actual intact sheet](../../assets/qa/ore_preparation_works_109_contact.jpg) · [Condition sheet](../../assets/qa/ore_preparation_works_109_states.jpg) · [Distance LOD sheet](../../assets/qa/ore_preparation_works_109_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Ore_Preparation_Works_109_map.png) · [QA manifest](../../assets/qa/ore_preparation_works_109_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Original inert material work halls, distinct monitors/hip/flat/circular/yard forms. No actual material processing or engineering. No game simulation or physical-device FPS.



## ✅ Created primary exterior shells (Batch 110: Mine safety station exteriors)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-001091 | Flint Mine Safety Station | 530 | 376 | 88 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001092 | Obsidian Mine Safety Station | 480 | 414 | 78 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001093 | Limestone Mine Safety Station | 366 | 300 | 72 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001094 | Granite Mine Safety Station | 634 | 496 | 156 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001095 | Marble Mine Safety Station | 516 | 426 | 110 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001096 | Clay Mine Safety Station | 490 | 432 | 97 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001097 | Sand Mine Safety Station | 512 | 452 | 74 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001098 | Copper Ore Mine Safety Station | 592 | 438 | 98 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001099 | Iron Ore Mine Safety Station | 500 | 418 | 110 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001100 | Coal Mine Safety Station | 568 | 450 | 98 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Mine_Safety_Stations_110.blend) · [Runtime GLB](../../assets/runtime/buildings/Mine_Safety_Stations_110.glb) · [Actual intact sheet](../../assets/qa/mine_safety_stations_110_contact.jpg) · [Condition sheet](../../assets/qa/mine_safety_stations_110_states.jpg) · [Distance LOD sheet](../../assets/qa/mine_safety_stations_110_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Mine_Safety_Stations_110_map.png) · [QA manifest](../../assets/qa/mine_safety_stations_110_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Original inert check-in/refuge exterior designs, covered/rest courtyards and decorative geological setting, no operational safety engineering. No game simulation or physical-device FPS.

**Vehicle exteriors:** 90 unique civilian VEH primary, 450 static mesh nodes, far route-token only, eighty-four decorative motion clips. [Status](vehicle_status.md), [crosswalk](vehicle_visual_crosswalk.csv). No real mechanics, rider/transport/gameplay.



## ✅ Created primary exterior shells (Batch 111: Community office exteriors)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-001101 | Village Community Office | 380 | 268 | 80 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001102 | Town Community Office | 592 | 428 | 164 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001103 | City Community Office | 734 | 566 | 154 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001104 | Regional Community Office | 736 | 540 | 200 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001105 | Trade Community Office | 416 | 308 | 86 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001106 | Water Community Office | 506 | 418 | 132 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001107 | Agricultural Community Office | 534 | 398 | 144 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001108 | Industrial Community Office | 508 | 400 | 136 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001109 | Health Community Office | 538 | 458 | 170 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001110 | Emergency Community Office | 568 | 436 | 156 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Community_Offices_111.blend) · [Runtime GLB](../../assets/runtime/buildings/Community_Offices_111.glb) · [Actual intact sheet](../../assets/qa/community_offices_111_contact.jpg) · [Condition sheet](../../assets/qa/community_offices_111_states.jpg) · [Distance LOD sheet](../../assets/qa/community_offices_111_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Community_Offices_111_map.png) · [QA manifest](../../assets/qa/community_offices_111_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Distinct civilian civic exterior architecture, village timber, town, city and regional office silhouettes; no interior or operation. No game simulation or physical-device FPS.



## ✅ Created primary exterior shells (Batch 112: Records halls)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-001111 | Village Records Hall | 460 | 352 | 120 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001112 | Town Records Hall | 466 | 376 | 126 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001113 | City Records Hall | 582 | 462 | 158 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001114 | Regional Records Hall | 788 | 608 | 224 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001115 | Trade Records Hall | 446 | 336 | 106 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001116 | Water Records Hall | 516 | 426 | 136 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001117 | Agricultural Records Hall | 452 | 338 | 120 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001118 | Industrial Records Hall | 624 | 476 | 198 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001119 | Health Records Hall | 590 | 458 | 154 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001120 | Emergency Records Hall | 546 | 418 | 134 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Records_Halls_112.blend) · [Runtime GLB](../../assets/runtime/buildings/Records_Halls_112.glb) · [Actual intact sheet](../../assets/qa/records_halls_112_contact.jpg) · [Condition sheet](../../assets/qa/records_halls_112_states.jpg) · [Distance LOD sheet](../../assets/qa/records_halls_112_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Records_Halls_112_map.png) · [QA manifest](../../assets/qa/records_halls_112_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Original distinct archive civic exteriors, narrow opaque windows, vaults, towers and regional porticoes; no interior or operation. No game simulation or physical-device FPS.



## ✅ Created primary exterior shells (Batch 113: Public Service Centers)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-001121 | Village Public Service Center | 628 | 512 | 144 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001122 | Town Public Service Center | 568 | 484 | 126 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001123 | City Public Service Center | 770 | 638 | 156 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001124 | Regional Public Service Center | 876 | 656 | 176 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001125 | Trade Public Service Center | 508 | 400 | 102 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001126 | Water Public Service Center | 532 | 444 | 150 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001127 | Agricultural Public Service Center | 568 | 452 | 130 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001128 | Industrial Public Service Center | 636 | 528 | 124 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001129 | Health Public Service Center | 574 | 514 | 134 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001130 | Emergency Public Service Center | 714 | 582 | 146 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Public_Service_Centers_113.blend) · [Runtime GLB](../../assets/runtime/buildings/Public_Service_Centers_113.glb) · [Actual intact sheet](../../assets/qa/public_service_centers_113_contact.jpg) · [Condition sheet](../../assets/qa/public_service_centers_113_states.jpg) · [Distance LOD sheet](../../assets/qa/public_service_centers_113_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Public_Service_Centers_113_map.png) · [QA manifest](../../assets/qa/public_service_centers_113_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Original diverse civilian civic service exterior shells and public colonnades; no functions or interiors. No game simulation or physical-device FPS.



## ✅ Created primary exterior shells (Batch 114: Inspection Offices)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-001131 | Village Inspection Office | 504 | 400 | 100 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001132 | Town Inspection Office | 670 | 494 | 166 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001133 | City Inspection Office | 684 | 540 | 148 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001134 | Regional Inspection Office | 644 | 468 | 180 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001135 | Trade Inspection Office | 500 | 380 | 98 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001136 | Water Inspection Office | 584 | 484 | 134 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001137 | Agricultural Inspection Office | 532 | 432 | 126 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001138 | Industrial Inspection Office | 630 | 510 | 120 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001139 | Health Inspection Office | 536 | 444 | 170 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001140 | Emergency Inspection Office | 660 | 516 | 162 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Inspection_Offices_114.blend) · [Runtime GLB](../../assets/runtime/buildings/Inspection_Offices_114.glb) · [Actual intact sheet](../../assets/qa/inspection_offices_114_contact.jpg) · [Condition sheet](../../assets/qa/inspection_offices_114_states.jpg) · [Distance LOD sheet](../../assets/qa/inspection_offices_114_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Inspection_Offices_114_map.png) · [QA manifest](../../assets/qa/inspection_offices_114_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Original civilian office shells and decorative observation bays; no inspection procedures or actual operations. No game simulation or physical-device FPS.



## ✅ Created primary exterior shells (Batch 115: Civic Coordination Hubs)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-001141 | Village Civic Coordination Hub | 510 | 430 | 138 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001142 | Town Civic Coordination Hub | 572 | 456 | 142 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001143 | City Civic Coordination Hub | 720 | 588 | 128 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001144 | Regional Civic Coordination Hub | 690 | 534 | 170 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001145 | Trade Civic Coordination Hub | 588 | 456 | 140 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001146 | Water Civic Coordination Hub | 572 | 520 | 160 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001147 | Agricultural Civic Coordination Hub | 590 | 494 | 164 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001148 | Industrial Civic Coordination Hub | 562 | 464 | 164 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001149 | Health Civic Coordination Hub | 454 | 392 | 116 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001150 | Emergency Civic Coordination Hub | 648 | 564 | 140 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Civic_Coordination_Hubs_115.blend) · [Runtime GLB](../../assets/runtime/buildings/Civic_Coordination_Hubs_115.glb) · [Actual intact sheet](../../assets/qa/civic_coordination_hubs_115_contact.jpg) · [Condition sheet](../../assets/qa/civic_coordination_hubs_115_states.jpg) · [Distance LOD sheet](../../assets/qa/civic_coordination_hubs_115_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Civic_Coordination_Hubs_115_map.png) · [QA manifest](../../assets/qa/civic_coordination_hubs_115_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Distinct civilian civic hub exterior visual forms across geography and eras; no operations. No game simulation or physical-device FPS.



## ✅ Created primary exterior shells (Batch 116: Orbital Materials Preparation Units)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-001151 | Orbital Materials Preparation Unit | 258 | 214 | 148 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001152 | Lunar Materials Preparation Unit | 360 | 224 | 138 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001153 | Martian Materials Preparation Unit | 350 | 274 | 180 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001154 | Asteroid Materials Preparation Unit | 296 | 230 | 164 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001155 | Deep Space Materials Preparation Unit | 278 | 234 | 148 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001156 | Cryogenic Materials Preparation Unit | 410 | 274 | 166 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001157 | Vacuum Materials Preparation Unit | 278 | 234 | 162 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001158 | Radiation Shielded Materials Preparation Unit | 280 | 204 | 138 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001159 | Microgravity Materials Preparation Unit | 362 | 258 | 150 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001160 | Closed Loop Materials Preparation Unit | 402 | 298 | 178 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Materials_Preparation_Units_116.blend) · [Runtime GLB](../../assets/runtime/buildings/Materials_Preparation_Units_116.glb) · [Actual intact sheet](../../assets/qa/materials_preparation_units_116_contact.jpg) · [Condition sheet](../../assets/qa/materials_preparation_units_116_states.jpg) · [Distance LOD sheet](../../assets/qa/materials_preparation_units_116_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Materials_Preparation_Units_116_map.png) · [QA manifest](../../assets/qa/materials_preparation_units_116_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Generic speculative civilian opaque architectural shells only, no hazardous processing, radiation engineering or mechanisms. No game simulation or physical-device FPS.



## ✅ Created primary exterior shells (Batch 117: Fabrication Modules)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-001161 | Orbital Fabrication Module | 122 | 102 | 82 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001162 | Lunar Fabrication Module | 202 | 134 | 106 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001163 | Martian Fabrication Module | 178 | 126 | 106 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001164 | Asteroid Fabrication Module | 198 | 146 | 118 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001165 | Deep Space Fabrication Module | 198 | 162 | 118 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001166 | Cryogenic Fabrication Module | 210 | 158 | 130 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001167 | Vacuum Fabrication Module | 180 | 144 | 116 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001168 | Radiation Shielded Fabrication Module | 200 | 148 | 128 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001169 | Microgravity Fabrication Module | 166 | 146 | 110 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001170 | Closed Loop Fabrication Module | 212 | 176 | 140 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Fabrication_Modules_117.blend) · [Runtime GLB](../../assets/runtime/buildings/Fabrication_Modules_117.glb) · [Actual intact sheet](../../assets/qa/fabrication_modules_117_contact.jpg) · [Condition sheet](../../assets/qa/fabrication_modules_117_states.jpg) · [Distance LOD sheet](../../assets/qa/fabrication_modules_117_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Fabrication_Modules_117_map.png) · [QA manifest](../../assets/qa/fabrication_modules_117_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Inert speculative civilian shell exteriors, no operational fabrication, pressure, shielding, propulsion or weapons. No game simulation or physical-device FPS.



## ✅ Created primary exterior shells (Batch 118: Research Modules)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-001171 | Orbital Research Module | 360 | 250 | 120 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001172 | Lunar Research Module | 374 | 244 | 126 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001173 | Martian Research Module | 490 | 348 | 190 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001174 | Asteroid Research Module | 390 | 248 | 130 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001175 | Deep Space Research Module | 404 | 294 | 148 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001176 | Cryogenic Research Module | 432 | 290 | 140 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001177 | Vacuum Research Module | 262 | 242 | 132 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001178 | Radiation Shielded Research Module | 318 | 266 | 148 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001179 | Microgravity Research Module | 470 | 360 | 172 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001180 | Closed Loop Research Module | 356 | 258 | 140 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Research_Modules_118.blend) · [Runtime GLB](../../assets/runtime/buildings/Research_Modules_118.glb) · [Actual intact sheet](../../assets/qa/research_modules_118_contact.jpg) · [Condition sheet](../../assets/qa/research_modules_118_states.jpg) · [Distance LOD sheet](../../assets/qa/research_modules_118_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Research_Modules_118_map.png) · [QA manifest](../../assets/qa/research_modules_118_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Generic civilian inert domed/capped/tower atrium architectural shells and annexes, no technical scientific equipment. No game simulation or physical-device FPS.



## ✅ Created primary exterior shells (Batch 119: Life Support Modules)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-001181 | Orbital Life Support Module | 298 | 250 | 122 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001182 | Lunar Life Support Module | 304 | 224 | 116 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001183 | Martian Life Support Module | 392 | 312 | 176 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001184 | Asteroid Life Support Module | 366 | 286 | 152 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001185 | Deep Space Life Support Module | 358 | 310 | 162 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001186 | Cryogenic Life Support Module | 346 | 266 | 138 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001187 | Vacuum Life Support Module | 332 | 284 | 136 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001188 | Radiation Shielded Life Support Module | 362 | 286 | 152 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001189 | Microgravity Life Support Module | 378 | 330 | 174 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001190 | Closed Loop Life Support Module | 318 | 270 | 146 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Life_Support_Modules_119.blend) · [Runtime GLB](../../assets/runtime/buildings/Life_Support_Modules_119.glb) · [Actual intact sheet](../../assets/qa/life_support_modules_119_contact.jpg) · [Condition sheet](../../assets/qa/life_support_modules_119_states.jpg) · [Distance LOD sheet](../../assets/qa/life_support_modules_119_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Life_Support_Modules_119_map.png) · [QA manifest](../../assets/qa/life_support_modules_119_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Generic inert speculative civilian rounded architecture with angular wings; no real life support, hazardous or propulsion apparatus. No game simulation or physical-device FPS.



## ✅ Created primary exterior shells (Batch 120: Maintenance Bays)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-001191 | Orbital Maintenance Bay | 294 | 198 | 94 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001192 | Lunar Maintenance Bay | 342 | 190 | 94 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001193 | Martian Maintenance Bay | 274 | 176 | 92 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001194 | Asteroid Maintenance Bay | 364 | 236 | 126 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001195 | Deep Space Maintenance Bay | 362 | 242 | 118 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001196 | Cryogenic Maintenance Bay | 318 | 190 | 106 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001197 | Vacuum Maintenance Bay | 306 | 186 | 82 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001198 | Radiation Shielded Maintenance Bay | 344 | 216 | 112 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001199 | Microgravity Maintenance Bay | 270 | 204 | 104 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001200 | Closed Loop Maintenance Bay | 326 | 230 | 110 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Maintenance_Bays_120.blend) · [Runtime GLB](../../assets/runtime/buildings/Maintenance_Bays_120.glb) · [Actual intact sheet](../../assets/qa/maintenance_bays_120_contact.jpg) · [Condition sheet](../../assets/qa/maintenance_bays_120_states.jpg) · [Distance LOD sheet](../../assets/qa/maintenance_bays_120_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Maintenance_Bays_120_map.png) · [QA manifest](../../assets/qa/maintenance_bays_120_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Distinct civilian inert facade and curved/fold/slant/double roof architecture; no apparatus or operational engineering. No game simulation or physical-device FPS.



## ✅ Created primary exterior shells (Batch 121: Raised Shore Cottages)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-001201 | Tropical Palm Raised Shore Cottage | 546 | 362 | 86 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001202 | Temperate Timber Raised Shore Cottage | 612 | 404 | 106 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001203 | Coral-Lime Masonry Raised Shore Cottage | 526 | 396 | 86 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001204 | Volcanic Basalt Raised Shore Cottage | 638 | 428 | 118 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001205 | Mangrove Pile Raised Shore Cottage | 688 | 456 | 118 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001206 | Windward Island Raised Shore Cottage | 530 | 392 | 110 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001207 | Cyclone-Resistant Raised Shore Cottage | 498 | 368 | 86 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001208 | Tidal Lagoon Raised Shore Cottage | 660 | 428 | 118 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001209 | Cold Maritime Raised Shore Cottage | 664 | 424 | 118 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001210 | Salt-Resistant Modern Raised Shore Cottage | 556 | 434 | 104 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Raised_Shore_Cottages_121.blend) · [Runtime GLB](../../assets/runtime/buildings/Raised_Shore_Cottages_121.glb) · [Actual intact sheet](../../assets/qa/raised_shore_cottages_121_contact.jpg) · [Condition sheet](../../assets/qa/raised_shore_cottages_121_states.jpg) · [Distance LOD sheet](../../assets/qa/raised_shore_cottages_121_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Raised_Shore_Cottages_121_map.png) · [QA manifest](../../assets/qa/raised_shore_cottages_121_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Original civilian shore exteriors in varied tropical, temperate, coral-lime, basalt, mangrove, lagoon and cold maritime landscape; inert architecture only, no storm engineering or functionality. No game simulation or physical-device FPS.



## ✅ Created primary exterior shells (Batch 122: Storm-Resistant Houses)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-001211 | Tropical Palm Storm-Resistant House | 384 | 260 | 96 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001212 | Temperate Timber Storm-Resistant House | 508 | 340 | 122 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001213 | Coral-Lime Masonry Storm-Resistant House | 328 | 258 | 120 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001214 | Volcanic Basalt Storm-Resistant House | 540 | 394 | 116 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001215 | Mangrove Pile Storm-Resistant House | 654 | 470 | 178 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001216 | Windward Island Storm-Resistant House | 458 | 360 | 134 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001217 | Cyclone-Resistant Storm-Resistant House | 322 | 256 | 122 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001218 | Tidal Lagoon Storm-Resistant House | 676 | 444 | 178 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001219 | Cold Maritime Storm-Resistant House | 592 | 392 | 142 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001220 | Salt-Resistant Modern Storm-Resistant House | 482 | 464 | 146 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Storm_Resistant_Houses_122.blend) · [Runtime GLB](../../assets/runtime/buildings/Storm_Resistant_Houses_122.glb) · [Actual intact sheet](../../assets/qa/storm_resistant_houses_122_contact.jpg) · [Condition sheet](../../assets/qa/storm_resistant_houses_122_states.jpg) · [Distance LOD sheet](../../assets/qa/storm_resistant_houses_122_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Storm_Resistant_Houses_122_map.png) · [QA manifest](../../assets/qa/storm_resistant_houses_122_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Distinct civilian biome-specific exterior art; varies regional materials, roof/wing, side and courtyard porches, raised mangrove/lagoon, steep cold and stepped modern. No actual storm engineering or certification. No game simulation or physical-device FPS.

## ✅ Created primary exterior shells (Batch 123: Island Longhouses)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-001221 | Tropical Palm Island Longhouse | 686 | 310 | 86 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001222 | Temperate Timber Island Longhouse | 768 | 344 | 130 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001223 | Coral-Lime Masonry Island Longhouse | 454 | 292 | 90 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001224 | Volcanic Basalt Island Longhouse | 490 | 248 | 102 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001225 | Mangrove Pile Island Longhouse | 914 | 466 | 166 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001226 | Windward Island Island Longhouse | 624 | 372 | 90 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001227 | Cyclone-Resistant Island Longhouse | 450 | 230 | 84 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001228 | Tidal Lagoon Island Longhouse | 696 | 296 | 158 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001229 | Cold Maritime Island Longhouse | 778 | 376 | 130 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001230 | Salt-Resistant Modern Island Longhouse | 620 | 416 | 102 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Island_Longhouses_123.blend) · [Runtime GLB](../../assets/runtime/buildings/Island_Longhouses_123.glb) · [Actual intact sheet](../../assets/qa/island_longhouses_123_contact.jpg) · [Condition sheet](../../assets/qa/island_longhouses_123_states.jpg) · [Distance LOD sheet](../../assets/qa/island_longhouses_123_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Island_Longhouses_123_map.png) · [QA manifest](../../assets/qa/island_longhouses_123_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Long ridges with regional galleries, pile decks, cross gables, stepped roofs and lagoon landings. Exterior art only. No game simulation or physical-device FPS.

## ✅ Created primary exterior shells (Batch 124: Lagoon Dwellings)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-001231 | Tropical Palm Lagoon Dwelling | 750 | 350 | 158 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001232 | Temperate Timber Lagoon Dwelling | 916 | 492 | 190 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001233 | Coral-Lime Masonry Lagoon Dwelling | 676 | 362 | 164 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001234 | Volcanic Basalt Lagoon Dwelling | 686 | 332 | 134 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001235 | Mangrove Pile Lagoon Dwelling | 966 | 518 | 190 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001236 | Windward Island Lagoon Dwelling | 710 | 356 | 158 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001237 | Cyclone-Resistant Lagoon Dwelling | 688 | 312 | 146 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001238 | Tidal Lagoon Lagoon Dwelling | 952 | 504 | 202 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001239 | Cold Maritime Lagoon Dwelling | 808 | 352 | 142 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001240 | Salt-Resistant Modern Lagoon Dwelling | 862 | 548 | 194 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Lagoon_Dwellings_124.blend) · [Runtime GLB](../../assets/runtime/buildings/Lagoon_Dwellings_124.glb) · [Actual intact sheet](../../assets/qa/lagoon_dwellings_124_contact.jpg) · [Condition sheet](../../assets/qa/lagoon_dwellings_124_states.jpg) · [Distance LOD sheet](../../assets/qa/lagoon_dwellings_124_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Lagoon_Dwellings_124_map.png) · [QA manifest](../../assets/qa/lagoon_dwellings_124_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Lagoon homes with offset jetties, canopy galleries, stepped lime roofs, raised annexes and basalt or timber stacks. Exterior art only. No game simulation or physical-device FPS.

## ✅ Created primary exterior shells (Batch 125: Harbor Residences)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-001241 | Tropical Palm Harbor Residence | 540 | 356 | 108 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001242 | Temperate Timber Harbor Residence | 870 | 582 | 160 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001243 | Coral-Lime Masonry Harbor Residence | 664 | 540 | 146 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001244 | Volcanic Basalt Harbor Residence | 658 | 452 | 154 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001245 | Mangrove Pile Harbor Residence | 878 | 514 | 174 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001246 | Windward Island Harbor Residence | 524 | 362 | 108 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001247 | Cyclone-Resistant Harbor Residence | 670 | 430 | 108 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001248 | Tidal Lagoon Harbor Residence | 900 | 488 | 174 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001249 | Cold Maritime Harbor Residence | 946 | 626 | 172 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001250 | Salt-Resistant Modern Harbor Residence | 664 | 540 | 146 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Harbor_Residences_125.blend) · [Runtime GLB](../../assets/runtime/buildings/Harbor_Residences_125.glb) · [Actual intact sheet](../../assets/qa/harbor_residences_125_contact.jpg) · [Condition sheet](../../assets/qa/harbor_residences_125_states.jpg) · [Distance LOD sheet](../../assets/qa/harbor_residences_125_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Harbor_Residences_125_map.png) · [QA manifest](../../assets/qa/harbor_residences_125_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Harbor homes with continuous quays, upper galleries, tiled arcades, mooring posts and offset wings. Exterior art only. No game simulation or physical-device FPS.

## ✅ Created primary exterior shells (Batch 126: Forest Cabins)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-001251 | Temperate Deciduous Forest Cabin | 666 | 266 | 138 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001252 | Boreal Conifer Forest Cabin | 804 | 376 | 164 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001253 | Tropical Rainforest Forest Cabin | 552 | 232 | 108 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001254 | Monsoon Forest Forest Cabin | 304 | 192 | 104 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001255 | Bamboo Grove Forest Cabin | 764 | 264 | 128 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001256 | Cloud Forest Forest Cabin | 536 | 312 | 124 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001257 | Dry Woodland Forest Cabin | 238 | 180 | 92 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001258 | Flooded Forest Forest Cabin | 632 | 264 | 128 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001259 | Mountain Forest Forest Cabin | 678 | 278 | 150 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001260 | Fire-Adapted Woodland Forest Cabin | 576 | 364 | 152 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Forest_Cabins_126.blend) · [Runtime GLB](../../assets/runtime/buildings/Forest_Cabins_126.glb) · [Actual intact sheet](../../assets/qa/forest_cabins_126_contact.jpg) · [Condition sheet](../../assets/qa/forest_cabins_126_states.jpg) · [Distance LOD sheet](../../assets/qa/forest_cabins_126_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Forest_Cabins_126_map.png) · [QA manifest](../../assets/qa/forest_cabins_126_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Cabins with log courses, cross gables, stone plinths, pile decks and sun canopies. All 60 meshes tested individually with ground level at zero. No terrain or vegetation included. Exterior art only. No game simulation or physical-device FPS.

## ✅ Created primary exterior shells (Batch 127: Canopy Platform Dwellings)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-001261 | Temperate Deciduous Canopy Platform Dwelling | 904 | 636 | 200 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001262 | Boreal Conifer Canopy Platform Dwelling | 862 | 648 | 176 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001263 | Tropical Rainforest Canopy Platform Dwelling | 944 | 604 | 144 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001264 | Monsoon Forest Canopy Platform Dwelling | 836 | 616 | 180 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001265 | Bamboo Grove Canopy Platform Dwelling | 976 | 588 | 164 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001266 | Cloud Forest Canopy Platform Dwelling | 956 | 616 | 144 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001267 | Dry Woodland Canopy Platform Dwelling | 746 | 580 | 180 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001268 | Flooded Forest Canopy Platform Dwelling | 1048 | 660 | 164 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001269 | Mountain Forest Canopy Platform Dwelling | 892 | 624 | 176 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001270 | Fire-Adapted Woodland Canopy Platform Dwelling | 746 | 580 | 156 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Canopy_Platform_Dwellings_127.blend) · [Runtime GLB](../../assets/runtime/buildings/Canopy_Platform_Dwellings_127.glb) · [Actual intact sheet](../../assets/qa/canopy_platform_dwellings_127_contact.jpg) · [Condition sheet](../../assets/qa/canopy_platform_dwellings_127_states.jpg) · [Distance LOD sheet](../../assets/qa/canopy_platform_dwellings_127_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Canopy_Platform_Dwellings_127_map.png) · [QA manifest](../../assets/qa/canopy_platform_dwellings_127_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Raised dwellings with freestanding timber or stone supports, split railings and ladder access. All 60 meshes tested individually with ground level at zero. No terrain or vegetation included. Exterior art only. No game simulation or physical-device FPS.

## ✅ Created primary exterior shells (Batch 128: Timber Longhouses)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-001271 | Temperate Deciduous Timber Longhouse | 522 | 286 | 114 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001272 | Boreal Conifer Timber Longhouse | 414 | 256 | 88 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001273 | Tropical Rainforest Timber Longhouse | 728 | 336 | 132 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001274 | Monsoon Forest Timber Longhouse | 400 | 236 | 92 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001275 | Bamboo Grove Timber Longhouse | 784 | 368 | 152 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001276 | Cloud Forest Timber Longhouse | 528 | 296 | 88 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001277 | Dry Woodland Timber Longhouse | 388 | 224 | 80 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001278 | Flooded Forest Timber Longhouse | 808 | 368 | 152 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001279 | Mountain Forest Timber Longhouse | 414 | 256 | 88 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001280 | Fire-Adapted Woodland Timber Longhouse | 596 | 316 | 96 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Timber_Longhouses_128.blend) · [Runtime GLB](../../assets/runtime/buildings/Timber_Longhouses_128.glb) · [Actual intact sheet](../../assets/qa/timber_longhouses_128_contact.jpg) · [Condition sheet](../../assets/qa/timber_longhouses_128_states.jpg) · [Distance LOD sheet](../../assets/qa/timber_longhouses_128_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Timber_Longhouses_128_map.png) · [QA manifest](../../assets/qa/timber_longhouses_128_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Long timber halls with repeated bays, covered entries and raised variants. All 60 meshes tested individually with ground level at zero. No terrain or vegetation included. Exterior art only. No game simulation or physical-device FPS.

## ✅ Created primary exterior shells (Batch 129: Bamboo Family Houses)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-001281 | Temperate Deciduous Bamboo Family House | 962 | 474 | 202 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001282 | Boreal Conifer Bamboo Family House | 932 | 468 | 200 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001283 | Tropical Rainforest Bamboo Family House | 852 | 412 | 168 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001284 | Monsoon Forest Bamboo Family House | 852 | 412 | 168 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001285 | Bamboo Grove Bamboo Family House | 932 | 444 | 188 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001286 | Cloud Forest Bamboo Family House | 1016 | 508 | 200 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001287 | Dry Woodland Bamboo Family House | 828 | 412 | 168 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001288 | Flooded Forest Bamboo Family House | 932 | 444 | 188 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001289 | Mountain Forest Bamboo Family House | 956 | 468 | 200 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001290 | Fire-Adapted Woodland Bamboo Family House | 1072 | 540 | 220 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Bamboo_Family_Houses_129.blend) · [Runtime GLB](../../assets/runtime/buildings/Bamboo_Family_Houses_129.glb) · [Actual intact sheet](../../assets/qa/bamboo_family_houses_129_contact.jpg) · [Condition sheet](../../assets/qa/bamboo_family_houses_129_states.jpg) · [Distance LOD sheet](../../assets/qa/bamboo_family_houses_129_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Bamboo_Family_Houses_129_map.png) · [QA manifest](../../assets/qa/bamboo_family_houses_129_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Reed screens, bamboo ribs and raised family verandas. All 60 meshes tested individually with ground level at zero. No terrain or vegetation included. Exterior art only. No game simulation or physical-device FPS.

## ✅ Created primary exterior shells (Batch 130: Forest Edge Lodges)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-001291 | Temperate Deciduous Forest Edge Lodge | 612 | 362 | 164 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001292 | Boreal Conifer Forest Edge Lodge | 490 | 342 | 156 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001293 | Tropical Rainforest Forest Edge Lodge | 856 | 474 | 208 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001294 | Monsoon Forest Forest Edge Lodge | 410 | 280 | 136 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001295 | Bamboo Grove Forest Edge Lodge | 912 | 506 | 228 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001296 | Cloud Forest Forest Edge Lodge | 464 | 310 | 136 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001297 | Dry Woodland Forest Edge Lodge | 478 | 300 | 144 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001298 | Flooded Forest Forest Edge Lodge | 856 | 474 | 208 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001299 | Mountain Forest Forest Edge Lodge | 624 | 374 | 176 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001300 | Fire-Adapted Woodland Forest Edge Lodge | 532 | 330 | 144 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Forest_Edge_Lodges_130.blend) · [Runtime GLB](../../assets/runtime/buildings/Forest_Edge_Lodges_130.glb) · [Actual intact sheet](../../assets/qa/forest_edge_lodges_130_contact.jpg) · [Condition sheet](../../assets/qa/forest_edge_lodges_130_states.jpg) · [Distance LOD sheet](../../assets/qa/forest_edge_lodges_130_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Forest_Edge_Lodges_130_map.png) · [QA manifest](../../assets/qa/forest_edge_lodges_130_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Forest lodges with attached wings, covered entries and chimneys. All 60 meshes tested individually with ground level at zero. No terrain or vegetation included. Exterior art only. No game simulation or physical-device FPS.

## ✅ Created primary exterior shells (Batch 131: Adobe Courtyard Homes)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-001301 | Hot Sand Desert Adobe Courtyard Home | 1092 | 276 | 156 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001302 | Rocky Desert Adobe Courtyard Home | 1190 | 310 | 156 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001303 | Cold Desert Adobe Courtyard Home | 914 | 238 | 150 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001304 | Salt Desert Adobe Courtyard Home | 1128 | 276 | 156 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001305 | Oasis Margin Adobe Courtyard Home | 1008 | 276 | 168 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001306 | Wadi Terrace Adobe Courtyard Home | 1236 | 300 | 156 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001307 | Semi-Arid Steppe Adobe Courtyard Home | 950 | 238 | 150 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001308 | High Plateau Adobe Courtyard Home | 1106 | 286 | 156 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001309 | Coastal Arid Adobe Courtyard Home | 1008 | 276 | 168 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001310 | Desert Mountain Adobe Courtyard Home | 1190 | 310 | 156 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Adobe_Courtyard_Homes_131.blend) · [Runtime GLB](../../assets/runtime/buildings/Adobe_Courtyard_Homes_131.glb) · [Actual intact sheet](../../assets/qa/adobe_courtyard_homes_131_contact.jpg) · [Condition sheet](../../assets/qa/adobe_courtyard_homes_131_states.jpg) · [Distance LOD sheet](../../assets/qa/adobe_courtyard_homes_131_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Adobe_Courtyard_Homes_131_map.png) · [QA manifest](../../assets/qa/adobe_courtyard_homes_131_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Enclosed adobe courts with timber gates, wing walls and terrace rooms. All 60 meshes tested individually with ground level at zero. No terrain or vegetation included. Exterior art only. No game simulation or physical-device FPS.

## ✅ Created primary exterior shells (Batch 132: Oasis Family Houses)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-001311 | Hot Sand Desert Oasis Family House | 1178 | 298 | 132 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001312 | Rocky Desert Oasis Family House | 1178 | 298 | 132 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001313 | Cold Desert Oasis Family House | 1226 | 298 | 132 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001314 | Salt Desert Oasis Family House | 1200 | 288 | 132 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001315 | Oasis Margin Oasis Family House | 1202 | 298 | 132 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001316 | Wadi Terrace Oasis Family House | 1224 | 288 | 132 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001317 | Semi-Arid Steppe Oasis Family House | 1238 | 298 | 132 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001318 | High Plateau Oasis Family House | 1190 | 298 | 132 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001319 | Coastal Arid Oasis Family House | 1238 | 298 | 132 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001320 | Desert Mountain Oasis Family House | 1178 | 298 | 132 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Oasis_Family_Houses_132.blend) · [Runtime GLB](../../assets/runtime/buildings/Oasis_Family_Houses_132.glb) · [Actual intact sheet](../../assets/qa/oasis_family_houses_132_contact.jpg) · [Condition sheet](../../assets/qa/oasis_family_houses_132_states.jpg) · [Distance LOD sheet](../../assets/qa/oasis_family_houses_132_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Oasis_Family_Houses_132_map.png) · [QA manifest](../../assets/qa/oasis_family_houses_132_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Oasis homes with slatted entrance canopies and raised roof rooms. All 60 meshes tested individually with ground level at zero. No terrain or vegetation included. Exterior art only. No game simulation or physical-device FPS.

## ✅ Created primary exterior shells (Batch 133: Stone Desert Dwellings)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-001321 | Hot Sand Desert Stone Desert Dwelling | 1140 | 216 | 84 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001322 | Rocky Desert Stone Desert Dwelling | 1154 | 226 | 84 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001323 | Cold Desert Stone Desert Dwelling | 974 | 178 | 78 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001324 | Salt Desert Stone Desert Dwelling | 1188 | 216 | 84 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001325 | Oasis Margin Stone Desert Dwelling | 972 | 192 | 96 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001326 | Wadi Terrace Stone Desert Dwelling | 1212 | 216 | 84 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001327 | Semi-Arid Steppe Stone Desert Dwelling | 1010 | 178 | 78 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001328 | High Plateau Stone Desert Dwelling | 1178 | 226 | 84 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001329 | Coastal Arid Stone Desert Dwelling | 984 | 192 | 96 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001330 | Desert Mountain Stone Desert Dwelling | 1166 | 226 | 84 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Stone_Desert_Dwellings_133.blend) · [Runtime GLB](../../assets/runtime/buildings/Stone_Desert_Dwellings_133.glb) · [Actual intact sheet](../../assets/qa/stone_desert_dwellings_133_contact.jpg) · [Condition sheet](../../assets/qa/stone_desert_dwellings_133_states.jpg) · [Distance LOD sheet](../../assets/qa/stone_desert_dwellings_133_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Stone_Desert_Dwellings_133_map.png) · [QA manifest](../../assets/qa/stone_desert_dwellings_133_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Stone homes with offset side chambers and contrasting lintels. All 60 meshes tested individually with ground level at zero. No terrain or vegetation included. Exterior art only. No game simulation or physical-device FPS.

## ✅ Created primary exterior shells (Batch 134: Earth-Sheltered Houses)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-001331 | Hot Sand Desert Earth-Sheltered House | 876 | 396 | 152 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001332 | Rocky Desert Earth-Sheltered House | 622 | 238 | 94 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001333 | Cold Desert Earth-Sheltered House | 646 | 262 | 106 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001334 | Salt Desert Earth-Sheltered House | 876 | 396 | 152 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001335 | Oasis Margin Earth-Sheltered House | 498 | 234 | 90 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001336 | Wadi Terrace Earth-Sheltered House | 868 | 364 | 120 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001337 | Semi-Arid Steppe Earth-Sheltered House | 654 | 294 | 138 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001338 | High Plateau Earth-Sheltered House | 622 | 238 | 94 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001339 | Coastal Arid Earth-Sheltered House | 900 | 420 | 164 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001340 | Desert Mountain Earth-Sheltered House | 498 | 234 | 90 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Earth-Sheltered_Houses_134.blend) · [Runtime GLB](../../assets/runtime/buildings/Earth-Sheltered_Houses_134.glb) · [Actual intact sheet](../../assets/qa/earth-sheltered_houses_134_contact.jpg) · [Condition sheet](../../assets/qa/earth-sheltered_houses_134_states.jpg) · [Distance LOD sheet](../../assets/qa/earth-sheltered_houses_134_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Earth-Sheltered_Houses_134_map.png) · [QA manifest](../../assets/qa/earth-sheltered_houses_134_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Stepped earthen side walls and roof caps. All 60 meshes tested individually with ground level at zero. No terrain or vegetation included. Exterior art only. No game simulation or physical-device FPS.

## ✅ Created primary exterior shells (Batch 135: Nomadic Seasonal Residences)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-001341 | Hot Sand Desert Nomadic Seasonal Residence | 638 | 212 | 87 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001342 | Rocky Desert Nomadic Seasonal Residence | 746 | 320 | 124 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001343 | Cold Desert Nomadic Seasonal Residence | 506 | 176 | 51 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001344 | Salt Desert Nomadic Seasonal Residence | 746 | 320 | 124 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001345 | Oasis Margin Nomadic Seasonal Residence | 638 | 212 | 87 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001346 | Wadi Terrace Nomadic Seasonal Residence | 746 | 320 | 124 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001347 | Semi-Arid Steppe Nomadic Seasonal Residence | 638 | 212 | 87 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001348 | High Plateau Nomadic Seasonal Residence | 614 | 284 | 88 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001349 | Coastal Arid Nomadic Seasonal Residence | 638 | 212 | 87 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001350 | Desert Mountain Nomadic Seasonal Residence | 746 | 320 | 124 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Nomadic_Seasonal_Residences_135.blend) · [Runtime GLB](../../assets/runtime/buildings/Nomadic_Seasonal_Residences_135.glb) · [Actual intact sheet](../../assets/qa/nomadic_seasonal_residences_135_contact.jpg) · [Condition sheet](../../assets/qa/nomadic_seasonal_residences_135_states.jpg) · [Distance LOD sheet](../../assets/qa/nomadic_seasonal_residences_135_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Nomadic_Seasonal_Residences_135_map.png) · [QA manifest](../../assets/qa/nomadic_seasonal_residences_135_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Round fabric shelters, tension cords and vestibules. All 60 meshes tested individually with ground level at zero. No terrain or vegetation included. Exterior art only. No game simulation or physical-device FPS.

## ✅ Created primary exterior shells (Batch 136: Alpine Stone Cottages)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-001351 | Granite Highlands Alpine Stone Cottage | 674 | 234 | 116 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001352 | Limestone Ridge Alpine Stone Cottage | 646 | 266 | 112 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001353 | Alpine Meadow Alpine Stone Cottage | 488 | 168 | 80 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001354 | Subalpine Forest Alpine Stone Cottage | 644 | 228 | 116 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001355 | Permafrost Mountain Alpine Stone Cottage | 512 | 192 | 80 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001356 | Rainy Highland Alpine Stone Cottage | 670 | 290 | 112 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001357 | Seismic Mountain Alpine Stone Cottage | 644 | 228 | 116 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001358 | Volcanic Highland Alpine Stone Cottage | 512 | 192 | 80 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001359 | Windy Pass Alpine Stone Cottage | 698 | 258 | 116 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001360 | Steep Terrace Alpine Stone Cottage | 670 | 290 | 112 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Alpine_Stone_Cottages_136.blend) · [Runtime GLB](../../assets/runtime/buildings/Alpine_Stone_Cottages_136.glb) · [Actual intact sheet](../../assets/qa/alpine_stone_cottages_136_contact.jpg) · [Condition sheet](../../assets/qa/alpine_stone_cottages_136_states.jpg) · [Distance LOD sheet](../../assets/qa/alpine_stone_cottages_136_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Alpine_Stone_Cottages_136_map.png) · [QA manifest](../../assets/qa/alpine_stone_cottages_136_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Stone plinths, tiled ridge and chimney. All 60 meshes tested individually with ground level at zero. No terrain or vegetation included. Exterior art only. No game simulation or physical-device FPS.

## ✅ Created primary exterior shells (Batch 137: Terraced Hillside Homes)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-001361 | Granite Highlands Terraced Hillside Home | 1060 | 496 | 168 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001362 | Limestone Ridge Terraced Hillside Home | 1152 | 468 | 152 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001363 | Alpine Meadow Terraced Hillside Home | 1226 | 518 | 198 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001364 | Subalpine Forest Terraced Hillside Home | 974 | 434 | 148 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001365 | Permafrost Mountain Terraced Hillside Home | 1060 | 496 | 168 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001366 | Rainy Highland Terraced Hillside Home | 1152 | 468 | 152 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001367 | Seismic Mountain Terraced Hillside Home | 1030 | 490 | 180 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001368 | Volcanic Highland Terraced Hillside Home | 1170 | 462 | 166 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001369 | Windy Pass Terraced Hillside Home | 1084 | 520 | 180 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001370 | Steep Terrace Terraced Hillside Home | 1028 | 464 | 148 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Terraced_Hillside_Homes_137.blend) · [Runtime GLB](../../assets/runtime/buildings/Terraced_Hillside_Homes_137.glb) · [Actual intact sheet](../../assets/qa/terraced_hillside_homes_137_contact.jpg) · [Condition sheet](../../assets/qa/terraced_hillside_homes_137_states.jpg) · [Distance LOD sheet](../../assets/qa/terraced_hillside_homes_137_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Terraced_Hillside_Homes_137_map.png) · [QA manifest](../../assets/qa/terraced_hillside_homes_137_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Split levels, stepped roofs and lower wing. All 60 meshes tested individually with ground level at zero. No terrain or vegetation included. Exterior art only. No game simulation or physical-device FPS.

## ✅ Created primary exterior shells (Batch 138: Snow-Shedding Lodges)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-001371 | Granite Highlands Snow-Shedding Lodge | 746 | 258 | 116 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001372 | Limestone Ridge Snow-Shedding Lodge | 718 | 290 | 112 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001373 | Alpine Meadow Snow-Shedding Lodge | 560 | 192 | 80 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001374 | Subalpine Forest Snow-Shedding Lodge | 692 | 228 | 116 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001375 | Permafrost Mountain Snow-Shedding Lodge | 560 | 192 | 80 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001376 | Rainy Highland Snow-Shedding Lodge | 718 | 290 | 112 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001377 | Seismic Mountain Snow-Shedding Lodge | 692 | 228 | 116 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001378 | Volcanic Highland Snow-Shedding Lodge | 560 | 192 | 80 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001379 | Windy Pass Snow-Shedding Lodge | 746 | 258 | 116 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001380 | Steep Terrace Snow-Shedding Lodge | 718 | 290 | 112 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Snow-Shedding_Lodges_138.blend) · [Runtime GLB](../../assets/runtime/buildings/Snow-Shedding_Lodges_138.glb) · [Actual intact sheet](../../assets/qa/snow-shedding_lodges_138_contact.jpg) · [Condition sheet](../../assets/qa/snow-shedding_lodges_138_states.jpg) · [Distance LOD sheet](../../assets/qa/snow-shedding_lodges_138_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Snow-Shedding_Lodges_138_map.png) · [QA manifest](../../assets/qa/snow-shedding_lodges_138_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Steep ridge, deep hall and timber posts. All 60 meshes tested individually with ground level at zero. No terrain or vegetation included. Exterior art only. No game simulation or physical-device FPS.

## ✅ Created primary exterior shells (Batch 139: Cliff Anchored Houses)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-001381 | Granite Highlands Cliff Anchored House | 952 | 364 | 144 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001382 | Limestone Ridge Cliff Anchored House | 1134 | 486 | 200 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001383 | Alpine Meadow Cliff Anchored House | 952 | 364 | 144 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001384 | Subalpine Forest Cliff Anchored House | 952 | 364 | 144 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001385 | Permafrost Mountain Cliff Anchored House | 952 | 364 | 144 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001386 | Rainy Highland Cliff Anchored House | 1134 | 486 | 200 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001387 | Seismic Mountain Cliff Anchored House | 952 | 364 | 144 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001388 | Volcanic Highland Cliff Anchored House | 952 | 364 | 144 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001389 | Windy Pass Cliff Anchored House | 952 | 364 | 144 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001390 | Steep Terrace Cliff Anchored House | 1134 | 486 | 200 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Cliff_Anchored_Houses_139.blend) · [Runtime GLB](../../assets/runtime/buildings/Cliff_Anchored_Houses_139.glb) · [Actual intact sheet](../../assets/qa/cliff_anchored_houses_139_contact.jpg) · [Condition sheet](../../assets/qa/cliff_anchored_houses_139_states.jpg) · [Distance LOD sheet](../../assets/qa/cliff_anchored_houses_139_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Cliff_Anchored_Houses_139_map.png) · [QA manifest](../../assets/qa/cliff_anchored_houses_139_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Braced cantilever gallery and high stair. All 60 meshes tested individually with ground level at zero. No terrain or vegetation included. Exterior art only. No game simulation or physical-device FPS.

## ✅ Created primary exterior shells (Batch 140: Highland Communal Houses)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-001391 | Granite Highlands Highland Communal House | 1060 | 392 | 172 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001392 | Limestone Ridge Highland Communal House | 842 | 294 | 116 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001393 | Alpine Meadow Highland Communal House | 874 | 326 | 136 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001394 | Subalpine Forest Highland Communal House | 974 | 330 | 152 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001395 | Permafrost Mountain Highland Communal House | 874 | 326 | 136 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001396 | Rainy Highland Highland Communal House | 842 | 294 | 116 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001397 | Seismic Mountain Highland Communal House | 1006 | 362 | 172 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001398 | Volcanic Highland Highland Communal House | 842 | 294 | 116 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001399 | Windy Pass Highland Communal House | 1060 | 392 | 172 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001400 | Steep Terrace Highland Communal House | 842 | 294 | 116 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Highland_Communal_Houses_140.blend) · [Runtime GLB](../../assets/runtime/buildings/Highland_Communal_Houses_140.glb) · [Actual intact sheet](../../assets/qa/highland_communal_houses_140_contact.jpg) · [Condition sheet](../../assets/qa/highland_communal_houses_140_states.jpg) · [Distance LOD sheet](../../assets/qa/highland_communal_houses_140_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Highland_Communal_Houses_140_map.png) · [QA manifest](../../assets/qa/highland_communal_houses_140_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Wide assembly hall, end bay and hearth stack. All 60 meshes tested individually with ground level at zero. No terrain or vegetation included. Exterior art only. No game simulation or physical-device FPS.

## ✅ Created primary exterior shells (Batch 141: Riverbank Cottages)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-001401 | Braided River Riverbank Cottage | 710 | 270 | 116 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001402 | Meandering River Riverbank Cottage | 892 | 392 | 148 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001403 | Tropical Delta Riverbank Cottage | 678 | 286 | 108 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001404 | Temperate Delta Riverbank Cottage | 680 | 264 | 116 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001405 | Seasonal Floodplain Riverbank Cottage | 734 | 294 | 116 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001406 | High Sediment River Riverbank Cottage | 892 | 392 | 148 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001407 | Cold River Riverbank Cottage | 704 | 288 | 128 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001408 | Reed-Fringed Bank Riverbank Cottage | 654 | 262 | 96 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001409 | Urban Canal Riverbank Cottage | 758 | 318 | 128 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001410 | Mountain River Riverbank Cottage | 892 | 392 | 148 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Riverbank_Cottages_141.blend) · [Runtime GLB](../../assets/runtime/buildings/Riverbank_Cottages_141.glb) · [Actual intact sheet](../../assets/qa/riverbank_cottages_141_contact.jpg) · [Condition sheet](../../assets/qa/riverbank_cottages_141_states.jpg) · [Distance LOD sheet](../../assets/qa/riverbank_cottages_141_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Riverbank_Cottages_141_map.png) · [QA manifest](../../assets/qa/riverbank_cottages_141_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Compact entry porch and landing. All 60 meshes tested individually with ground level at zero. No terrain or vegetation included. Exterior art only. No game simulation or physical-device FPS.

## ✅ Created primary exterior shells (Batch 142: Floodplain Stilt Homes)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-001411 | Braided River Floodplain Stilt Home | 982 | 370 | 132 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001412 | Meandering River Floodplain Stilt Home | 1164 | 492 | 188 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001413 | Tropical Delta Floodplain Stilt Home | 982 | 370 | 132 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001414 | Temperate Delta Floodplain Stilt Home | 928 | 340 | 132 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001415 | Seasonal Floodplain Floodplain Stilt Home | 982 | 370 | 132 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001416 | High Sediment River Floodplain Stilt Home | 1164 | 492 | 188 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001417 | Cold River Floodplain Stilt Home | 1008 | 372 | 152 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001418 | Reed-Fringed Bank Floodplain Stilt Home | 982 | 370 | 132 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001419 | Urban Canal Floodplain Stilt Home | 982 | 370 | 132 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001420 | Mountain River Floodplain Stilt Home | 1244 | 524 | 208 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Floodplain_Stilt_Homes_142.blend) · [Runtime GLB](../../assets/runtime/buildings/Floodplain_Stilt_Homes_142.glb) · [Actual intact sheet](../../assets/qa/floodplain_stilt_homes_142_contact.jpg) · [Condition sheet](../../assets/qa/floodplain_stilt_homes_142_states.jpg) · [Distance LOD sheet](../../assets/qa/floodplain_stilt_homes_142_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Floodplain_Stilt_Homes_142_map.png) · [QA manifest](../../assets/qa/floodplain_stilt_homes_142_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. High flood deck with stairs and rails. All 60 meshes tested individually with ground level at zero. No terrain or vegetation included. Exterior art only. No game simulation or physical-device FPS.

## ✅ Created primary exterior shells (Batch 143: Delta Cluster Houses)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-001421 | Braided River Delta Cluster House | 1196 | 524 | 208 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001422 | Meandering River Delta Cluster House | 978 | 426 | 152 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001423 | Tropical Delta Delta Cluster House | 1034 | 482 | 184 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001424 | Temperate Delta Delta Cluster House | 1110 | 462 | 188 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001425 | Seasonal Floodplain Delta Cluster House | 1010 | 458 | 172 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001426 | High Sediment River Delta Cluster House | 978 | 426 | 152 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001427 | Cold River Delta Cluster House | 1246 | 550 | 240 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001428 | Reed-Fringed Bank Delta Cluster House | 978 | 426 | 152 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001429 | Urban Canal Delta Cluster House | 1220 | 548 | 220 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001430 | Mountain River Delta Cluster House | 1058 | 458 | 172 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Delta_Cluster_Houses_143.blend) · [Runtime GLB](../../assets/runtime/buildings/Delta_Cluster_Houses_143.glb) · [Actual intact sheet](../../assets/qa/delta_cluster_houses_143_contact.jpg) · [Condition sheet](../../assets/qa/delta_cluster_houses_143_states.jpg) · [Distance LOD sheet](../../assets/qa/delta_cluster_houses_143_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Delta_Cluster_Houses_143_map.png) · [QA manifest](../../assets/qa/delta_cluster_houses_143_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Joined pile-supported rooms. All 60 meshes tested individually with ground level at zero. No terrain or vegetation included. Exterior art only. No game simulation or physical-device FPS.

## ✅ Created primary exterior shells (Batch 144: Canal-Side Residences)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-001431 | Braided River Canal-Side Residence | 894 | 390 | 142 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001432 | Meandering River Canal-Side Residence | 1052 | 488 | 174 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001433 | Tropical Delta Canal-Side Residence | 888 | 376 | 148 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001434 | Temperate Delta Canal-Side Residence | 894 | 390 | 142 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001435 | Seasonal Floodplain Canal-Side Residence | 894 | 390 | 142 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001436 | High Sediment River Canal-Side Residence | 1052 | 488 | 174 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001437 | Cold River Canal-Side Residence | 968 | 408 | 168 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001438 | Reed-Fringed Bank Canal-Side Residence | 864 | 352 | 136 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001439 | Urban Canal Canal-Side Residence | 918 | 414 | 154 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001440 | Mountain River Canal-Side Residence | 1102 | 482 | 188 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Canal-Side_Residences_144.blend) · [Runtime GLB](../../assets/runtime/buildings/Canal-Side_Residences_144.glb) · [Actual intact sheet](../../assets/qa/canal-side_residences_144_contact.jpg) · [Condition sheet](../../assets/qa/canal-side_residences_144_states.jpg) · [Distance LOD sheet](../../assets/qa/canal-side_residences_144_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Canal-Side_Residences_144_map.png) · [QA manifest](../../assets/qa/canal-side_residences_144_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Upper gable, covered gallery and jetty. All 60 meshes tested individually with ground level at zero. No terrain or vegetation included. Exterior art only. No game simulation or physical-device FPS.

## ✅ Created primary exterior shells (Batch 145: River Trading Houses)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-001441 | Braided River River Trading House | 934 | 338 | 160 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001442 | Meandering River River Trading House | 902 | 306 | 140 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001443 | Tropical Delta River Trading House | 878 | 330 | 152 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001444 | Temperate Delta River Trading House | 902 | 306 | 140 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001445 | Seasonal Floodplain River Trading House | 958 | 362 | 160 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001446 | High Sediment River River Trading House | 926 | 330 | 140 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001447 | Cold River River Trading House | 958 | 362 | 172 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001448 | Reed-Fringed Bank River Trading House | 822 | 274 | 120 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001449 | Urban Canal River Trading House | 982 | 386 | 172 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001450 | Mountain River River Trading House | 926 | 330 | 140 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/River_Trading_Houses_145.blend) · [Runtime GLB](../../assets/runtime/buildings/River_Trading_Houses_145.glb) · [Actual intact sheet](../../assets/qa/river_trading_houses_145_contact.jpg) · [Condition sheet](../../assets/qa/river_trading_houses_145_states.jpg) · [Distance LOD sheet](../../assets/qa/river_trading_houses_145_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/River_Trading_Houses_145_map.png) · [QA manifest](../../assets/qa/river_trading_houses_145_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Twin counters and low store wing. All 60 meshes tested individually with ground level at zero. No terrain or vegetation included. Exterior art only. No game simulation or physical-device FPS.

## ✅ Created primary exterior shells (Batch 146: Lakeshore Cabins)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-001451 | Freshwater Lake Lakeshore Cabin | 734 | 294 | 128 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001452 | Alkaline Lake Lakeshore Cabin | 706 | 326 | 124 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001453 | Glacial Lake Lakeshore Cabin | 548 | 228 | 92 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001454 | Crater Lake Lakeshore Cabin | 680 | 264 | 128 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001455 | Shallow Marsh Lakeshore Cabin | 492 | 220 | 72 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001456 | Deep Marsh Lakeshore Cabin | 650 | 318 | 104 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001457 | Reedbed Lakeshore Cabin | 600 | 232 | 108 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001458 | Peat Bog Lakeshore Cabin | 548 | 228 | 92 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001459 | Seasonal Lake Lakeshore Cabin | 734 | 294 | 128 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001460 | Tropical Lake Lakeshore Cabin | 626 | 294 | 104 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Lakeshore_Cabins_146.blend) · [Runtime GLB](../../assets/runtime/buildings/Lakeshore_Cabins_146.glb) · [Actual intact sheet](../../assets/qa/lakeshore_cabins_146_contact.jpg) · [Condition sheet](../../assets/qa/lakeshore_cabins_146_states.jpg) · [Distance LOD sheet](../../assets/qa/lakeshore_cabins_146_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Lakeshore_Cabins_146_map.png) · [QA manifest](../../assets/qa/lakeshore_cabins_146_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Hearth stack and offset landing. All 60 meshes tested individually with ground level at zero. No terrain or vegetation included. Exterior art only. No game simulation or physical-device FPS.

## ✅ Created primary exterior shells (Batch 147: Lake Stilt Homes)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-001461 | Freshwater Lake Lake Stilt Home | 1062 | 402 | 152 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001462 | Alkaline Lake Lake Stilt Home | 1244 | 524 | 208 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001463 | Glacial Lake Lake Stilt Home | 1062 | 402 | 152 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001464 | Crater Lake Lake Stilt Home | 1008 | 372 | 152 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001465 | Shallow Marsh Lake Stilt Home | 982 | 370 | 132 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001466 | Deep Marsh Lake Stilt Home | 1164 | 492 | 188 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001467 | Reedbed Lake Stilt Home | 928 | 340 | 132 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001468 | Peat Bog Lake Stilt Home | 1062 | 402 | 152 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001469 | Seasonal Lake Lake Stilt Home | 1062 | 402 | 152 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001470 | Tropical Lake Lake Stilt Home | 1164 | 492 | 188 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Lake_Stilt_Homes_147.blend) · [Runtime GLB](../../assets/runtime/buildings/Lake_Stilt_Homes_147.glb) · [Actual intact sheet](../../assets/qa/lake_stilt_homes_147_contact.jpg) · [Condition sheet](../../assets/qa/lake_stilt_homes_147_states.jpg) · [Distance LOD sheet](../../assets/qa/lake_stilt_homes_147_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Lake_Stilt_Homes_147_map.png) · [QA manifest](../../assets/qa/lake_stilt_homes_147_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Raised lakeside gallery and steps. All 60 meshes tested individually with ground level at zero. No terrain or vegetation included. Exterior art only. No game simulation or physical-device FPS.

## ✅ Created primary exterior shells (Batch 148: Marsh Reed Houses)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-001471 | Freshwater Lake Marsh Reed House | 982 | 370 | 132 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001472 | Alkaline Lake Marsh Reed House | 978 | 426 | 152 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001473 | Glacial Lake Marsh Reed House | 876 | 336 | 116 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001474 | Crater Lake Marsh Reed House | 1008 | 372 | 152 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001475 | Shallow Marsh Marsh Reed House | 796 | 304 | 96 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001476 | Deep Marsh Marsh Reed House | 978 | 426 | 152 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001477 | Reedbed Marsh Reed House | 928 | 340 | 132 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001478 | Peat Bog Marsh Reed House | 796 | 304 | 96 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001479 | Seasonal Lake Marsh Reed House | 982 | 370 | 132 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001480 | Tropical Lake Marsh Reed House | 978 | 426 | 152 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Marsh_Reed_Houses_148.blend) · [Runtime GLB](../../assets/runtime/buildings/Marsh_Reed_Houses_148.glb) · [Actual intact sheet](../../assets/qa/marsh_reed_houses_148_contact.jpg) · [Condition sheet](../../assets/qa/marsh_reed_houses_148_states.jpg) · [Distance LOD sheet](../../assets/qa/marsh_reed_houses_148_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Marsh_Reed_Houses_148_map.png) · [QA manifest](../../assets/qa/marsh_reed_houses_148_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Low piles and reed hip roof. All 60 meshes tested individually with ground level at zero. No terrain or vegetation included. Exterior art only. No game simulation or physical-device FPS.

## ✅ Created primary exterior shells (Batch 149: Floating Mooring Homes)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-001481 | Freshwater Lake Floating Mooring Home | 888 | 280 | 96 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001482 | Alkaline Lake Floating Mooring Home | 888 | 280 | 96 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001483 | Glacial Lake Floating Mooring Home | 968 | 312 | 116 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001484 | Crater Lake Floating Mooring Home | 968 | 312 | 116 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001485 | Shallow Marsh Floating Mooring Home | 888 | 280 | 96 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001486 | Deep Marsh Floating Mooring Home | 888 | 280 | 96 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001487 | Reedbed Floating Mooring Home | 888 | 280 | 96 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001488 | Peat Bog Floating Mooring Home | 888 | 280 | 96 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001489 | Seasonal Lake Floating Mooring Home | 888 | 280 | 96 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001490 | Tropical Lake Floating Mooring Home | 888 | 280 | 96 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Floating_Mooring_Homes_149.blend) · [Runtime GLB](../../assets/runtime/buildings/Floating_Mooring_Homes_149.glb) · [Actual intact sheet](../../assets/qa/floating_mooring_homes_149_contact.jpg) · [Condition sheet](../../assets/qa/floating_mooring_homes_149_states.jpg) · [Distance LOD sheet](../../assets/qa/floating_mooring_homes_149_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Floating_Mooring_Homes_149_map.png) · [QA manifest](../../assets/qa/floating_mooring_homes_149_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Pontoon deck and mooring landing. All 60 meshes tested individually with ground level at zero. No terrain or vegetation included. Exterior art only. No game simulation or physical-device FPS.

## ✅ Created primary exterior shells (Batch 150: Peatland Raised Cottages)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-001491 | Freshwater Lake Peatland Raised Cottage | 1062 | 402 | 152 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001492 | Alkaline Lake Peatland Raised Cottage | 1244 | 524 | 208 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001493 | Glacial Lake Peatland Raised Cottage | 1086 | 426 | 164 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001494 | Crater Lake Peatland Raised Cottage | 1008 | 372 | 152 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001495 | Shallow Marsh Peatland Raised Cottage | 982 | 370 | 132 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001496 | Deep Marsh Peatland Raised Cottage | 1164 | 492 | 188 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001497 | Reedbed Peatland Raised Cottage | 952 | 364 | 144 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001498 | Peat Bog Peatland Raised Cottage | 1062 | 402 | 152 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001499 | Seasonal Lake Peatland Raised Cottage | 1086 | 426 | 164 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001500 | Tropical Lake Peatland Raised Cottage | 1164 | 492 | 188 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Peatland_Raised_Cottages_150.blend) · [Runtime GLB](../../assets/runtime/buildings/Peatland_Raised_Cottages_150.glb) · [Actual intact sheet](../../assets/qa/peatland_raised_cottages_150_contact.jpg) · [Condition sheet](../../assets/qa/peatland_raised_cottages_150_states.jpg) · [Distance LOD sheet](../../assets/qa/peatland_raised_cottages_150_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Peatland_Raised_Cottages_150_map.png) · [QA manifest](../../assets/qa/peatland_raised_cottages_150_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Short pile base and covered entrance. All 60 meshes tested individually with ground level at zero. No terrain or vegetation included. Exterior art only. No game simulation or physical-device FPS.

## ✅ Created primary exterior shells (Batch 151: Pastoral Grass Huts)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-001501 | Temperate Prairie Pastoral Grass Hut | 638 | 212 | 87 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001502 | Eurasian Steppe Pastoral Grass Hut | 746 | 320 | 124 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001503 | Savanna Pastoral Grass Hut | 506 | 176 | 51 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001504 | Flooded Grassland Pastoral Grass Hut | 746 | 320 | 124 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001505 | Dry Grassland Pastoral Grass Hut | 638 | 212 | 87 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001506 | Loess Plain Pastoral Grass Hut | 746 | 320 | 124 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001507 | Alluvial Plain Pastoral Grass Hut | 638 | 212 | 87 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001508 | High Grassland Pastoral Grass Hut | 614 | 284 | 88 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001509 | Cold Steppe Pastoral Grass Hut | 638 | 212 | 87 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001510 | Monsoon Plain Pastoral Grass Hut | 746 | 320 | 124 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Pastoral_Grass_Huts_151.blend) · [Runtime GLB](../../assets/runtime/buildings/Pastoral_Grass_Huts_151.glb) · [Actual intact sheet](../../assets/qa/pastoral_grass_huts_151_contact.jpg) · [Condition sheet](../../assets/qa/pastoral_grass_huts_151_states.jpg) · [Distance LOD sheet](../../assets/qa/pastoral_grass_huts_151_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Pastoral_Grass_Huts_151_map.png) · [QA manifest](../../assets/qa/pastoral_grass_huts_151_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Round reed walls with conical thatch. All 60 meshes tested individually with ground level at zero. No terrain or vegetation included. Exterior art only. No game simulation or physical-device FPS.

## ✅ Created primary exterior shells (Batch 152: Earth Block Cottages)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-001511 | Temperate Prairie Earth Block Cottage | 846 | 342 | 116 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001512 | Eurasian Steppe Earth Block Cottage | 818 | 374 | 112 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001513 | Savanna Earth Block Cottage | 702 | 294 | 106 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001514 | Flooded Grassland Earth Block Cottage | 816 | 336 | 116 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001515 | Dry Grassland Earth Block Cottage | 660 | 276 | 80 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001516 | Loess Plain Earth Block Cottage | 818 | 374 | 112 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001517 | Alluvial Plain Earth Block Cottage | 816 | 336 | 128 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001518 | High Grassland Earth Block Cottage | 678 | 270 | 94 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001519 | Cold Steppe Earth Block Cottage | 870 | 366 | 128 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001520 | Monsoon Plain Earth Block Cottage | 818 | 374 | 112 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Earth_Block_Cottages_152.blend) · [Runtime GLB](../../assets/runtime/buildings/Earth_Block_Cottages_152.glb) · [Actual intact sheet](../../assets/qa/earth_block_cottages_152_contact.jpg) · [Condition sheet](../../assets/qa/earth_block_cottages_152_states.jpg) · [Distance LOD sheet](../../assets/qa/earth_block_cottages_152_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Earth_Block_Cottages_152_map.png) · [QA manifest](../../assets/qa/earth_block_cottages_152_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Block walls and offset upper room. All 60 meshes tested individually with ground level at zero. No terrain or vegetation included. Exterior art only. No game simulation or physical-device FPS.

## ✅ Created primary exterior shells (Batch 153: Steppe Longhouses)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-001521 | Temperate Prairie Steppe Longhouse | 1012 | 344 | 160 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001522 | Eurasian Steppe Steppe Longhouse | 794 | 246 | 104 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001523 | Savanna Steppe Longhouse | 850 | 302 | 136 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001524 | Flooded Grassland Steppe Longhouse | 950 | 306 | 140 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001525 | Dry Grassland Steppe Longhouse | 826 | 278 | 124 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001526 | Loess Plain Steppe Longhouse | 794 | 246 | 104 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001527 | Alluvial Plain Steppe Longhouse | 982 | 338 | 172 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001528 | High Grassland Steppe Longhouse | 794 | 246 | 104 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001529 | Cold Steppe Steppe Longhouse | 1036 | 368 | 172 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001530 | Monsoon Plain Steppe Longhouse | 794 | 246 | 104 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Steppe_Longhouses_153.blend) · [Runtime GLB](../../assets/runtime/buildings/Steppe_Longhouses_153.glb) · [Actual intact sheet](../../assets/qa/steppe_longhouses_153_contact.jpg) · [Condition sheet](../../assets/qa/steppe_longhouses_153_states.jpg) · [Distance LOD sheet](../../assets/qa/steppe_longhouses_153_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Steppe_Longhouses_153_map.png) · [QA manifest](../../assets/qa/steppe_longhouses_153_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Long low ridge and annex. All 60 meshes tested individually with ground level at zero. No terrain or vegetation included. Exterior art only. No game simulation or physical-device FPS.

## ✅ Created primary exterior shells (Batch 154: Wind-Sheltered Homestead)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-001531 | Temperate Prairie Wind-Sheltered Homestead | 790 | 218 | 112 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001532 | Eurasian Steppe Wind-Sheltered Homestead | 924 | 316 | 144 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001533 | Savanna Wind-Sheltered Homestead | 766 | 218 | 112 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001534 | Flooded Grassland Wind-Sheltered Homestead | 612 | 184 | 108 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001535 | Dry Grassland Wind-Sheltered Homestead | 766 | 218 | 112 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001536 | Loess Plain Wind-Sheltered Homestead | 924 | 316 | 144 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001537 | Alluvial Plain Wind-Sheltered Homestead | 712 | 188 | 112 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001538 | High Grassland Wind-Sheltered Homestead | 790 | 218 | 112 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001539 | Cold Steppe Wind-Sheltered Homestead | 642 | 214 | 108 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001540 | Monsoon Plain Wind-Sheltered Homestead | 924 | 316 | 144 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Wind-Sheltered_Homestead_154.blend) · [Runtime GLB](../../assets/runtime/buildings/Wind-Sheltered_Homestead_154.glb) · [Actual intact sheet](../../assets/qa/wind-sheltered_homestead_154_contact.jpg) · [Condition sheet](../../assets/qa/wind-sheltered_homestead_154_states.jpg) · [Distance LOD sheet](../../assets/qa/wind-sheltered_homestead_154_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Wind-Sheltered_Homestead_154_map.png) · [QA manifest](../../assets/qa/wind-sheltered_homestead_154_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Windbreak court with a low side wall. All 60 meshes tested individually with ground level at zero. No terrain or vegetation included. Exterior art only. No game simulation or physical-device FPS.

## ✅ Created primary exterior shells (Batch 155: Prairie Village House)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-001541 | Temperate Prairie Prairie Village House | 722 | 222 | 104 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001542 | Eurasian Steppe Prairie Village House | 856 | 320 | 136 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001543 | Savanna Prairie Village House | 698 | 222 | 104 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001544 | Flooded Grassland Prairie Village House | 668 | 192 | 104 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001545 | Dry Grassland Prairie Village House | 698 | 222 | 104 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001546 | Loess Plain Prairie Village House | 856 | 320 | 136 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001547 | Alluvial Plain Prairie Village House | 644 | 192 | 104 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001548 | High Grassland Prairie Village House | 722 | 222 | 104 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001549 | Cold Steppe Prairie Village House | 698 | 222 | 104 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001550 | Monsoon Plain Prairie Village House | 856 | 320 | 136 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Prairie_Village_House_155.blend) · [Runtime GLB](../../assets/runtime/buildings/Prairie_Village_House_155.glb) · [Actual intact sheet](../../assets/qa/prairie_village_house_155_contact.jpg) · [Condition sheet](../../assets/qa/prairie_village_house_155_states.jpg) · [Distance LOD sheet](../../assets/qa/prairie_village_house_155_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Prairie_Village_House_155_map.png) · [QA manifest](../../assets/qa/prairie_village_house_155_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Painted village porch with a projecting canopy. All 60 meshes tested individually with ground level at zero. No terrain or vegetation included. Exterior art only. No game simulation or physical-device FPS.

## ✅ Created primary exterior shells (Batch 156: Turf Insulated House)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-001551 | Coastal Tundra Turf Insulated House | 794 | 294 | 164 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001552 | Inland Tundra Turf Insulated House | 742 | 326 | 160 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001553 | Alpine Tundra Turf Insulated House | 770 | 294 | 164 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001554 | Permafrost Plain Turf Insulated House | 740 | 264 | 164 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001555 | Seasonal Snowfield Turf Insulated House | 584 | 228 | 128 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001556 | Polar Coast Turf Insulated House | 742 | 326 | 160 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001557 | Glacial Valley Turf Insulated House | 716 | 264 | 164 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001558 | Subarctic Forest Edge Turf Insulated House | 608 | 228 | 128 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001559 | Wind Scoured Plateau Turf Insulated House | 770 | 294 | 164 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001560 | Arctic Island Turf Insulated House | 742 | 326 | 160 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Turf_Insulated_House_156.blend) · [Runtime GLB](../../assets/runtime/buildings/Turf_Insulated_House_156.glb) · [Actual intact sheet](../../assets/qa/turf_insulated_house_156_contact.jpg) · [Condition sheet](../../assets/qa/turf_insulated_house_156_states.jpg) · [Distance LOD sheet](../../assets/qa/turf_insulated_house_156_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Turf_Insulated_House_156_map.png) · [QA manifest](../../assets/qa/turf_insulated_house_156_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Stepped turf eaves and thick wall returns. All 60 meshes tested individually with ground level at zero. No terrain or vegetation included. Exterior art only. No game simulation or physical-device FPS.

## ✅ Created primary exterior shells (Batch 157: Snow Emergency Shelter)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-001561 | Coastal Tundra Snow Emergency Shelter | 524 | 200 | 61 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001562 | Inland Tundra Snow Emergency Shelter | 500 | 200 | 61 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001563 | Alpine Tundra Snow Emergency Shelter | 500 | 200 | 61 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001564 | Permafrost Plain Snow Emergency Shelter | 524 | 200 | 61 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001565 | Seasonal Snowfield Snow Emergency Shelter | 500 | 200 | 61 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001566 | Polar Coast Snow Emergency Shelter | 500 | 200 | 61 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001567 | Glacial Valley Snow Emergency Shelter | 500 | 200 | 61 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001568 | Subarctic Forest Edge Snow Emergency Shelter | 524 | 200 | 61 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001569 | Wind Scoured Plateau Snow Emergency Shelter | 500 | 200 | 61 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001570 | Arctic Island Snow Emergency Shelter | 500 | 200 | 61 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Snow_Emergency_Shelter_157.blend) · [Runtime GLB](../../assets/runtime/buildings/Snow_Emergency_Shelter_157.glb) · [Actual intact sheet](../../assets/qa/snow_emergency_shelter_157_contact.jpg) · [Condition sheet](../../assets/qa/snow_emergency_shelter_157_states.jpg) · [Distance LOD sheet](../../assets/qa/snow_emergency_shelter_157_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Snow_Emergency_Shelter_157_map.png) · [QA manifest](../../assets/qa/snow_emergency_shelter_157_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Segmented snow dome and entrance tunnel. All 60 meshes tested individually with ground level at zero. No terrain or vegetation included. Exterior art only. No game simulation or physical-device FPS.

## ✅ Created primary exterior shells (Batch 158: Permafrost Pile Home)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-001571 | Coastal Tundra Permafrost Pile Home | 1122 | 402 | 152 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001572 | Inland Tundra Permafrost Pile Home | 912 | 336 | 116 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001573 | Alpine Tundra Permafrost Pile Home | 1098 | 402 | 152 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001574 | Permafrost Plain Permafrost Pile Home | 1068 | 372 | 152 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001575 | Seasonal Snowfield Permafrost Pile Home | 912 | 336 | 116 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001576 | Polar Coast Permafrost Pile Home | 912 | 336 | 116 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001577 | Glacial Valley Permafrost Pile Home | 1044 | 372 | 152 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001578 | Subarctic Forest Edge Permafrost Pile Home | 936 | 336 | 116 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001579 | Wind Scoured Plateau Permafrost Pile Home | 1098 | 402 | 152 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001580 | Arctic Island Permafrost Pile Home | 912 | 336 | 116 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Permafrost_Pile_Home_158.blend) · [Runtime GLB](../../assets/runtime/buildings/Permafrost_Pile_Home_158.glb) · [Actual intact sheet](../../assets/qa/permafrost_pile_home_158_contact.jpg) · [Condition sheet](../../assets/qa/permafrost_pile_home_158_states.jpg) · [Distance LOD sheet](../../assets/qa/permafrost_pile_home_158_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Permafrost_Pile_Home_158_map.png) · [QA manifest](../../assets/qa/permafrost_pile_home_158_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Raised perimeter deck and access stairs. All 60 meshes tested individually with ground level at zero. No terrain or vegetation included. Exterior art only. No game simulation or physical-device FPS.

## ✅ Created primary exterior shells (Batch 159: Polar Field Cabin)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-001581 | Coastal Tundra Polar Field Cabin | 746 | 246 | 116 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001582 | Inland Tundra Polar Field Cabin | 880 | 344 | 148 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001583 | Alpine Tundra Polar Field Cabin | 722 | 246 | 116 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001584 | Permafrost Plain Polar Field Cabin | 692 | 216 | 116 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001585 | Seasonal Snowfield Polar Field Cabin | 722 | 246 | 116 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001586 | Polar Coast Polar Field Cabin | 880 | 344 | 148 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001587 | Glacial Valley Polar Field Cabin | 668 | 216 | 116 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001588 | Subarctic Forest Edge Polar Field Cabin | 746 | 246 | 116 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001589 | Wind Scoured Plateau Polar Field Cabin | 722 | 246 | 116 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001590 | Arctic Island Polar Field Cabin | 880 | 344 | 148 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Polar_Field_Cabin_159.blend) · [Runtime GLB](../../assets/runtime/buildings/Polar_Field_Cabin_159.glb) · [Actual intact sheet](../../assets/qa/polar_field_cabin_159_contact.jpg) · [Condition sheet](../../assets/qa/polar_field_cabin_159_states.jpg) · [Distance LOD sheet](../../assets/qa/polar_field_cabin_159_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Polar_Field_Cabin_159_map.png) · [QA manifest](../../assets/qa/polar_field_cabin_159_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Compact panel cabin with a marker mast. All 60 meshes tested individually with ground level at zero. No terrain or vegetation included. Exterior art only. No game simulation or physical-device FPS.

## ✅ Created primary exterior shells (Batch 160: Arctic Communal Lodge)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-001591 | Coastal Tundra Arctic Communal Lodge | 1060 | 380 | 172 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001592 | Inland Tundra Arctic Communal Lodge | 1004 | 348 | 152 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001593 | Alpine Tundra Arctic Communal Lodge | 1036 | 380 | 172 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001594 | Permafrost Plain Arctic Communal Lodge | 974 | 318 | 152 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001595 | Seasonal Snowfield Arctic Communal Lodge | 1036 | 380 | 172 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001596 | Polar Coast Arctic Communal Lodge | 1004 | 348 | 152 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001597 | Glacial Valley Arctic Communal Lodge | 982 | 350 | 172 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001598 | Subarctic Forest Edge Arctic Communal Lodge | 1028 | 348 | 152 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001599 | Wind Scoured Plateau Arctic Communal Lodge | 1036 | 380 | 172 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001600 | Arctic Island Arctic Communal Lodge | 1004 | 348 | 152 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Arctic_Communal_Lodge_160.blend) · [Runtime GLB](../../assets/runtime/buildings/Arctic_Communal_Lodge_160.glb) · [Actual intact sheet](../../assets/qa/arctic_communal_lodge_160_contact.jpg) · [Condition sheet](../../assets/qa/arctic_communal_lodge_160_states.jpg) · [Distance LOD sheet](../../assets/qa/arctic_communal_lodge_160_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Arctic_Communal_Lodge_160_map.png) · [QA manifest](../../assets/qa/arctic_communal_lodge_160_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Long communal hall with enclosed vestibule. All 60 meshes tested individually with ground level at zero. No terrain or vegetation included. Exterior art only. No game simulation or physical-device FPS.

## ✅ Created primary exterior shells (Batch 161: Basalt Stone Home)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-001601 | Dormant Basalt Field Basalt Stone Home | 690 | 238 | 132 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001602 | Old Lava Plateau Basalt Stone Home | 638 | 270 | 128 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001603 | Volcanic Island Basalt Stone Home | 666 | 238 | 132 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001604 | Geothermal Valley Basalt Stone Home | 636 | 208 | 132 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001605 | Ashfall Region Basalt Stone Home | 480 | 172 | 96 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001606 | Pumice Plain Basalt Stone Home | 638 | 270 | 128 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001607 | Volcanic Highlands Basalt Stone Home | 612 | 208 | 132 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001608 | Tuff Plateau Basalt Stone Home | 504 | 172 | 96 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001609 | Caldera Rim Safe Zone Basalt Stone Home | 666 | 238 | 132 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001610 | Volcanic Coastal Shelf Basalt Stone Home | 638 | 270 | 128 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Basalt_Stone_Home_161.blend) · [Runtime GLB](../../assets/runtime/buildings/Basalt_Stone_Home_161.glb) · [Actual intact sheet](../../assets/qa/basalt_stone_home_161_contact.jpg) · [Condition sheet](../../assets/qa/basalt_stone_home_161_states.jpg) · [Distance LOD sheet](../../assets/qa/basalt_stone_home_161_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Basalt_Stone_Home_161_map.png) · [QA manifest](../../assets/qa/basalt_stone_home_161_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Dark masonry buttresses and pale trim. All 60 meshes tested individually with ground level at zero. No terrain or vegetation included. Exterior art only. No game simulation or physical-device FPS.

## ✅ Created primary exterior shells (Batch 162: Ash-Resistant Cottage)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-001611 | Dormant Basalt Field Ash-Resistant Cottage | 746 | 246 | 116 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001612 | Old Lava Plateau Ash-Resistant Cottage | 880 | 344 | 148 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001613 | Volcanic Island Ash-Resistant Cottage | 722 | 246 | 116 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001614 | Geothermal Valley Ash-Resistant Cottage | 692 | 216 | 116 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001615 | Ashfall Region Ash-Resistant Cottage | 722 | 246 | 116 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001616 | Pumice Plain Ash-Resistant Cottage | 880 | 344 | 148 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001617 | Volcanic Highlands Ash-Resistant Cottage | 668 | 216 | 116 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001618 | Tuff Plateau Ash-Resistant Cottage | 746 | 246 | 116 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001619 | Caldera Rim Safe Zone Ash-Resistant Cottage | 722 | 246 | 116 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001620 | Volcanic Coastal Shelf Ash-Resistant Cottage | 880 | 344 | 148 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Ash-Resistant_Cottage_162.blend) · [Runtime GLB](../../assets/runtime/buildings/Ash-Resistant_Cottage_162.glb) · [Actual intact sheet](../../assets/qa/ash-resistant_cottage_162_contact.jpg) · [Condition sheet](../../assets/qa/ash-resistant_cottage_162_states.jpg) · [Distance LOD sheet](../../assets/qa/ash-resistant_cottage_162_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Ash-Resistant_Cottage_162_map.png) · [QA manifest](../../assets/qa/ash-resistant_cottage_162_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Steep metal roof and chimney. All 60 meshes tested individually with ground level at zero. No terrain or vegetation included. Exterior art only. No game simulation or physical-device FPS.

## ✅ Created primary exterior shells (Batch 163: Geothermal Village House)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-001621 | Dormant Basalt Field Geothermal Village House | 690 | 238 | 108 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001622 | Old Lava Plateau Geothermal Village House | 638 | 270 | 104 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001623 | Volcanic Island Geothermal Village House | 790 | 242 | 112 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001624 | Geothermal Valley Geothermal Village House | 636 | 208 | 108 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001625 | Ashfall Region Geothermal Village House | 480 | 172 | 72 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001626 | Pumice Plain Geothermal Village House | 638 | 270 | 104 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001627 | Volcanic Highlands Geothermal Village House | 612 | 208 | 108 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001628 | Tuff Plateau Geothermal Village House | 628 | 176 | 76 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001629 | Caldera Rim Safe Zone Geothermal Village House | 666 | 238 | 108 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001630 | Volcanic Coastal Shelf Geothermal Village House | 638 | 270 | 104 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Geothermal_Village_House_163.blend) · [Runtime GLB](../../assets/runtime/buildings/Geothermal_Village_House_163.glb) · [Actual intact sheet](../../assets/qa/geothermal_village_house_163_contact.jpg) · [Condition sheet](../../assets/qa/geothermal_village_house_163_states.jpg) · [Distance LOD sheet](../../assets/qa/geothermal_village_house_163_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Geothermal_Village_House_163_map.png) · [QA manifest](../../assets/qa/geothermal_village_house_163_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Twin vent stacks and stepped porch. All 60 meshes tested individually with ground level at zero. No terrain or vegetation included. Exterior art only. No game simulation or physical-device FPS.

## ✅ Created primary exterior shells (Batch 164: Lava-Field Edge Shelter)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-001631 | Dormant Basalt Field Lava-Field Edge Shelter | 666 | 214 | 108 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001632 | Old Lava Plateau Lava-Field Edge Shelter | 800 | 312 | 140 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001633 | Volcanic Island Lava-Field Edge Shelter | 642 | 214 | 108 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001634 | Geothermal Valley Lava-Field Edge Shelter | 612 | 184 | 108 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001635 | Ashfall Region Lava-Field Edge Shelter | 642 | 214 | 108 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001636 | Pumice Plain Lava-Field Edge Shelter | 800 | 312 | 140 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001637 | Volcanic Highlands Lava-Field Edge Shelter | 588 | 184 | 108 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001638 | Tuff Plateau Lava-Field Edge Shelter | 666 | 214 | 108 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001639 | Caldera Rim Safe Zone Lava-Field Edge Shelter | 642 | 214 | 108 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001640 | Volcanic Coastal Shelf Lava-Field Edge Shelter | 800 | 312 | 140 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Lava-Field_Edge_Shelter_164.blend) · [Runtime GLB](../../assets/runtime/buildings/Lava-Field_Edge_Shelter_164.glb) · [Actual intact sheet](../../assets/qa/lava-field_edge_shelter_164_contact.jpg) · [Condition sheet](../../assets/qa/lava-field_edge_shelter_164_states.jpg) · [Distance LOD sheet](../../assets/qa/lava-field_edge_shelter_164_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Lava-Field_Edge_Shelter_164_map.png) · [QA manifest](../../assets/qa/lava-field_edge_shelter_164_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Heavy entrance screen and pier base. All 60 meshes tested individually with ground level at zero. No terrain or vegetation included. Exterior art only. No game simulation or physical-device FPS.

## ✅ Created primary exterior shells (Batch 165: Volcanic Terrace Home)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-001641 | Dormant Basalt Field Volcanic Terrace Home | 850 | 346 | 130 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001642 | Old Lava Plateau Volcanic Terrace Home | 794 | 314 | 110 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001643 | Volcanic Island Volcanic Terrace Home | 950 | 350 | 134 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001644 | Geothermal Valley Volcanic Terrace Home | 764 | 284 | 110 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001645 | Ashfall Region Volcanic Terrace Home | 826 | 346 | 130 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001646 | Pumice Plain Volcanic Terrace Home | 918 | 318 | 114 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001647 | Volcanic Highlands Volcanic Terrace Home | 772 | 316 | 130 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001648 | Tuff Plateau Volcanic Terrace Home | 942 | 318 | 114 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001649 | Caldera Rim Safe Zone Volcanic Terrace Home | 826 | 346 | 130 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001650 | Volcanic Coastal Shelf Volcanic Terrace Home | 794 | 314 | 110 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Volcanic_Terrace_Home_165.blend) · [Runtime GLB](../../assets/runtime/buildings/Volcanic_Terrace_Home_165.glb) · [Actual intact sheet](../../assets/qa/volcanic_terrace_home_165_contact.jpg) · [Condition sheet](../../assets/qa/volcanic_terrace_home_165_states.jpg) · [Distance LOD sheet](../../assets/qa/volcanic_terrace_home_165_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Volcanic_Terrace_Home_165_map.png) · [QA manifest](../../assets/qa/volcanic_terrace_home_165_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Offset upper terrace over a masonry hall. All 60 meshes tested individually with ground level at zero. No terrain or vegetation included. Exterior art only. No game simulation or physical-device FPS.

## ✅ Created primary exterior shells (Batch 166: Seasonal Foraging Camp)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-001651 | Forest Berries Seasonal Foraging Camp | 572 | 224 | 73 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001652 | Grassland Seeds Seasonal Foraging Camp | 704 | 272 | 109 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001653 | Wetland Reeds Seasonal Foraging Camp | 620 | 272 | 85 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001654 | Desert Succulents Seasonal Foraging Camp | 572 | 224 | 73 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001655 | Mountain Herbs Seasonal Foraging Camp | 704 | 272 | 109 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001656 | Tropical Fruits Seasonal Foraging Camp | 620 | 272 | 85 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001657 | Coastal Halophytes Seasonal Foraging Camp | 548 | 224 | 73 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001658 | Savanna Tubers Seasonal Foraging Camp | 728 | 272 | 109 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001659 | Tundra Berries Seasonal Foraging Camp | 620 | 272 | 85 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001660 | Riverbank Medicinals Seasonal Foraging Camp | 548 | 224 | 73 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Seasonal_Foraging_Camp_166.blend) · [Runtime GLB](../../assets/runtime/buildings/Seasonal_Foraging_Camp_166.glb) · [Actual intact sheet](../../assets/qa/seasonal_foraging_camp_166_contact.jpg) · [Condition sheet](../../assets/qa/seasonal_foraging_camp_166_states.jpg) · [Distance LOD sheet](../../assets/qa/seasonal_foraging_camp_166_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Seasonal_Foraging_Camp_166_map.png) · [QA manifest](../../assets/qa/seasonal_foraging_camp_166_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Round seasonal hut and collecting racks. All 60 meshes tested individually with ground level at zero. No terrain or vegetation included. Exterior art only. No game simulation or physical-device FPS.

## ✅ Created primary exterior shells (Batch 167: Plant Sorting Shelter)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-001661 | Forest Berries Plant Sorting Shelter | 410 | 262 | 174 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001662 | Grassland Seeds Plant Sorting Shelter | 422 | 286 | 186 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001663 | Wetland Reeds Plant Sorting Shelter | 338 | 286 | 162 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001664 | Desert Succulents Plant Sorting Shelter | 410 | 262 | 174 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001665 | Mountain Herbs Plant Sorting Shelter | 422 | 286 | 186 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001666 | Tropical Fruits Plant Sorting Shelter | 338 | 286 | 162 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001667 | Coastal Halophytes Plant Sorting Shelter | 410 | 262 | 174 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001668 | Savanna Tubers Plant Sorting Shelter | 422 | 286 | 186 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001669 | Tundra Berries Plant Sorting Shelter | 338 | 286 | 162 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001670 | Riverbank Medicinals Plant Sorting Shelter | 410 | 262 | 174 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Plant_Sorting_Shelter_167.blend) · [Runtime GLB](../../assets/runtime/buildings/Plant_Sorting_Shelter_167.glb) · [Actual intact sheet](../../assets/qa/plant_sorting_shelter_167_contact.jpg) · [Condition sheet](../../assets/qa/plant_sorting_shelter_167_states.jpg) · [Distance LOD sheet](../../assets/qa/plant_sorting_shelter_167_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Plant_Sorting_Shelter_167_map.png) · [QA manifest](../../assets/qa/plant_sorting_shelter_167_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Open sorting canopy with divided benches. All 60 meshes tested individually with ground level at zero. No terrain or vegetation included. Exterior art only. No game simulation or physical-device FPS.

## ✅ Created primary exterior shells (Batch 168: Seed Collection Station)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-001671 | Forest Berries Seed Collection Station | 668 | 252 | 80 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001672 | Grassland Seeds Seed Collection Station | 696 | 256 | 96 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001673 | Wetland Reeds Seed Collection Station | 668 | 276 | 92 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001674 | Desert Succulents Seed Collection Station | 668 | 252 | 80 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001675 | Mountain Herbs Seed Collection Station | 696 | 256 | 96 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001676 | Tropical Fruits Seed Collection Station | 668 | 276 | 92 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001677 | Coastal Halophytes Seed Collection Station | 644 | 252 | 80 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001678 | Savanna Tubers Seed Collection Station | 720 | 256 | 96 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001679 | Tundra Berries Seed Collection Station | 668 | 276 | 92 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001680 | Riverbank Medicinals Seed Collection Station | 644 | 252 | 80 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Seed_Collection_Station_168.blend) · [Runtime GLB](../../assets/runtime/buildings/Seed_Collection_Station_168.glb) · [Actual intact sheet](../../assets/qa/seed_collection_station_168_contact.jpg) · [Condition sheet](../../assets/qa/seed_collection_station_168_states.jpg) · [Distance LOD sheet](../../assets/qa/seed_collection_station_168_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Seed_Collection_Station_168_map.png) · [QA manifest](../../assets/qa/seed_collection_station_168_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Seed store with partitioned bins. All 60 meshes tested individually with ground level at zero. No terrain or vegetation included. Exterior art only. No game simulation or physical-device FPS.

## ✅ Created primary exterior shells (Batch 169: Wild Fiber Harvest Yard)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-001681 | Forest Berries Wild Fiber Harvest Yard | 696 | 244 | 120 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001682 | Grassland Seeds Wild Fiber Harvest Yard | 884 | 312 | 176 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001683 | Wetland Reeds Wild Fiber Harvest Yard | 696 | 268 | 132 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001684 | Desert Succulents Wild Fiber Harvest Yard | 696 | 244 | 120 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001685 | Mountain Herbs Wild Fiber Harvest Yard | 884 | 312 | 176 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001686 | Tropical Fruits Wild Fiber Harvest Yard | 696 | 268 | 132 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001687 | Coastal Halophytes Wild Fiber Harvest Yard | 672 | 244 | 120 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001688 | Savanna Tubers Wild Fiber Harvest Yard | 908 | 312 | 176 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001689 | Tundra Berries Wild Fiber Harvest Yard | 696 | 268 | 132 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001690 | Riverbank Medicinals Wild Fiber Harvest Yard | 672 | 244 | 120 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Wild_Fiber_Harvest_Yard_169.blend) · [Runtime GLB](../../assets/runtime/buildings/Wild_Fiber_Harvest_Yard_169.glb) · [Actual intact sheet](../../assets/qa/wild_fiber_harvest_yard_169_contact.jpg) · [Condition sheet](../../assets/qa/wild_fiber_harvest_yard_169_states.jpg) · [Distance LOD sheet](../../assets/qa/wild_fiber_harvest_yard_169_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Wild_Fiber_Harvest_Yard_169_map.png) · [QA manifest](../../assets/qa/wild_fiber_harvest_yard_169_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Fiber yard with tall timber frames. All 60 meshes tested individually with ground level at zero. No terrain or vegetation included. Exterior art only. No game simulation or physical-device FPS.

## ✅ Created primary exterior shells (Batch 170: Botanical Resource Depot)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-001691 | Forest Berries Botanical Resource Depot | 900 | 280 | 144 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001692 | Grassland Seeds Botanical Resource Depot | 820 | 260 | 124 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001693 | Wetland Reeds Botanical Resource Depot | 948 | 328 | 156 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001694 | Desert Succulents Botanical Resource Depot | 776 | 276 | 140 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001695 | Mountain Herbs Botanical Resource Depot | 696 | 256 | 120 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001696 | Tropical Fruits Botanical Resource Depot | 948 | 328 | 156 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001697 | Coastal Halophytes Botanical Resource Depot | 876 | 280 | 144 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001698 | Savanna Tubers Botanical Resource Depot | 844 | 260 | 124 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001699 | Tundra Berries Botanical Resource Depot | 824 | 324 | 152 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001700 | Riverbank Medicinals Botanical Resource Depot | 752 | 276 | 140 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Botanical_Resource_Depot_170.blend) · [Runtime GLB](../../assets/runtime/buildings/Botanical_Resource_Depot_170.glb) · [Actual intact sheet](../../assets/qa/botanical_resource_depot_170_contact.jpg) · [Condition sheet](../../assets/qa/botanical_resource_depot_170_states.jpg) · [Distance LOD sheet](../../assets/qa/botanical_resource_depot_170_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Botanical_Resource_Depot_170_map.png) · [QA manifest](../../assets/qa/botanical_resource_depot_170_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Double-height depot and loading platform. All 60 meshes tested individually with ground level at zero. No terrain or vegetation included. Exterior art only. No game simulation or physical-device FPS.

## ✅ Created primary exterior shells (Batch 171: Surface Collection Camp)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-001701 | Flint Nodules Surface Collection Camp | 564 | 208 | 84 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001702 | Chert Pebbles Surface Collection Camp | 776 | 288 | 140 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001703 | Obsidian Fragments Surface Collection Camp | 612 | 256 | 96 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001704 | River Gravel Surface Collection Camp | 564 | 208 | 84 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001705 | Beach Pebbles Surface Collection Camp | 776 | 288 | 140 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001706 | Clay Soil Surface Collection Camp | 612 | 256 | 96 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001707 | Kaolin Clay Surface Collection Camp | 540 | 208 | 84 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001708 | Sand Deposits Surface Collection Camp | 800 | 288 | 140 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001709 | Limestone Rubble Surface Collection Camp | 612 | 256 | 96 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001710 | Volcanic Pumice Surface Collection Camp | 540 | 208 | 84 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Surface_Collection_Camp_171.blend) · [Runtime GLB](../../assets/runtime/buildings/Surface_Collection_Camp_171.glb) · [Actual intact sheet](../../assets/qa/surface_collection_camp_171_contact.jpg) · [Condition sheet](../../assets/qa/surface_collection_camp_171_states.jpg) · [Distance LOD sheet](../../assets/qa/surface_collection_camp_171_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Surface_Collection_Camp_171_map.png) · [QA manifest](../../assets/qa/surface_collection_camp_171_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Canvas camp with stone sample trays. All 60 meshes tested individually with ground level at zero. No terrain or vegetation included. Exterior art only. No game simulation or physical-device FPS.

## ✅ Created primary exterior shells (Batch 172: Material Grading Yard)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-001711 | Flint Nodules Material Grading Yard | 434 | 274 | 150 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001712 | Chert Pebbles Material Grading Yard | 422 | 286 | 162 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001713 | Obsidian Fragments Material Grading Yard | 314 | 274 | 138 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001714 | River Gravel Material Grading Yard | 434 | 274 | 150 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001715 | Beach Pebbles Material Grading Yard | 422 | 286 | 162 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001716 | Clay Soil Material Grading Yard | 314 | 274 | 138 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001717 | Kaolin Clay Material Grading Yard | 434 | 274 | 150 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001718 | Sand Deposits Material Grading Yard | 422 | 286 | 162 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001719 | Limestone Rubble Material Grading Yard | 314 | 274 | 138 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001720 | Volcanic Pumice Material Grading Yard | 434 | 274 | 150 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Material_Grading_Yard_172.blend) · [Runtime GLB](../../assets/runtime/buildings/Material_Grading_Yard_172.glb) · [Actual intact sheet](../../assets/qa/material_grading_yard_172_contact.jpg) · [Condition sheet](../../assets/qa/material_grading_yard_172_states.jpg) · [Distance LOD sheet](../../assets/qa/material_grading_yard_172_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Material_Grading_Yard_172_map.png) · [QA manifest](../../assets/qa/material_grading_yard_172_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Covered grading yard with masonry dividers. All 60 meshes tested individually with ground level at zero. No terrain or vegetation included. Exterior art only. No game simulation or physical-device FPS.

## ✅ Created primary exterior shells (Batch 173: Field Washing Station)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-001721 | Flint Nodules Field Washing Station | 588 | 220 | 60 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001722 | Chert Pebbles Field Washing Station | 776 | 288 | 116 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001723 | Obsidian Fragments Field Washing Station | 588 | 244 | 72 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001724 | River Gravel Field Washing Station | 588 | 220 | 60 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001725 | Beach Pebbles Field Washing Station | 776 | 288 | 116 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001726 | Clay Soil Field Washing Station | 588 | 244 | 72 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001727 | Kaolin Clay Field Washing Station | 564 | 220 | 60 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001728 | Sand Deposits Field Washing Station | 800 | 288 | 116 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001729 | Limestone Rubble Field Washing Station | 588 | 244 | 72 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001730 | Volcanic Pumice Field Washing Station | 564 | 220 | 60 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Field_Washing_Station_173.blend) · [Runtime GLB](../../assets/runtime/buildings/Field_Washing_Station_173.glb) · [Actual intact sheet](../../assets/qa/field_washing_station_173_contact.jpg) · [Condition sheet](../../assets/qa/field_washing_station_173_states.jpg) · [Distance LOD sheet](../../assets/qa/field_washing_station_173_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Field_Washing_Station_173_map.png) · [QA manifest](../../assets/qa/field_washing_station_173_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Shallow washing courts and shaded store. All 60 meshes tested individually with ground level at zero. No terrain or vegetation included. Exterior art only. No game simulation or physical-device FPS.

## ✅ Created primary exterior shells (Batch 174: Drying And Stockpile Shelter)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-001731 | Flint Nodules Drying & Stockpile Shelter | 542 | 298 | 210 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001732 | Chert Pebbles Drying & Stockpile Shelter | 530 | 310 | 222 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001733 | Obsidian Fragments Drying & Stockpile Shelter | 422 | 298 | 198 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001734 | River Gravel Drying & Stockpile Shelter | 542 | 298 | 210 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001735 | Beach Pebbles Drying & Stockpile Shelter | 530 | 310 | 222 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001736 | Clay Soil Drying & Stockpile Shelter | 422 | 298 | 198 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001737 | Kaolin Clay Drying & Stockpile Shelter | 542 | 298 | 210 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001738 | Sand Deposits Drying & Stockpile Shelter | 530 | 310 | 222 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001739 | Limestone Rubble Drying & Stockpile Shelter | 422 | 298 | 198 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001740 | Volcanic Pumice Drying & Stockpile Shelter | 542 | 298 | 210 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Drying_And_Stockpile_Shelter_174.blend) · [Runtime GLB](../../assets/runtime/buildings/Drying_And_Stockpile_Shelter_174.glb) · [Actual intact sheet](../../assets/qa/drying_and_stockpile_shelter_174_contact.jpg) · [Condition sheet](../../assets/qa/drying_and_stockpile_shelter_174_states.jpg) · [Distance LOD sheet](../../assets/qa/drying_and_stockpile_shelter_174_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Drying_And_Stockpile_Shelter_174_map.png) · [QA manifest](../../assets/qa/drying_and_stockpile_shelter_174_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Drying rails alongside a stockpile canopy. All 60 meshes tested individually with ground level at zero. No terrain or vegetation included. Exterior art only. No game simulation or physical-device FPS.

## ✅ Created primary exterior shells (Batch 175: Hand Tool Extraction Station)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-001741 | Flint Nodules Hand Tool Extraction Station | 644 | 240 | 104 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001742 | Chert Pebbles Hand Tool Extraction Station | 696 | 256 | 120 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001743 | Obsidian Fragments Hand Tool Extraction Station | 692 | 288 | 116 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001744 | River Gravel Hand Tool Extraction Station | 644 | 240 | 104 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001745 | Beach Pebbles Hand Tool Extraction Station | 696 | 256 | 120 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001746 | Clay Soil Hand Tool Extraction Station | 692 | 288 | 116 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001747 | Kaolin Clay Hand Tool Extraction Station | 620 | 240 | 104 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001748 | Sand Deposits Hand Tool Extraction Station | 720 | 256 | 120 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001749 | Limestone Rubble Hand Tool Extraction Station | 692 | 288 | 116 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001750 | Volcanic Pumice Hand Tool Extraction Station | 620 | 240 | 104 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Hand_Tool_Extraction_Station_175.blend) · [Runtime GLB](../../assets/runtime/buildings/Hand_Tool_Extraction_Station_175.glb) · [Actual intact sheet](../../assets/qa/hand_tool_extraction_station_175_contact.jpg) · [Condition sheet](../../assets/qa/hand_tool_extraction_station_175_states.jpg) · [Distance LOD sheet](../../assets/qa/hand_tool_extraction_station_175_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Hand_Tool_Extraction_Station_175_map.png) · [QA manifest](../../assets/qa/hand_tool_extraction_station_175_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Compact tool store with exterior workbench. All 60 meshes tested individually with ground level at zero. No terrain or vegetation included. Exterior art only. No game simulation or physical-device FPS.

## ✅ Created primary exterior shells (Batch 176: Forest Harvest Shelter)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-001751 | Pine Resin Forest Harvest Shelter | 722 | 222 | 104 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001752 | Maple Sap Forest Harvest Shelter | 776 | 288 | 116 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001753 | Birch Sap Forest Harvest Shelter | 722 | 246 | 116 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001754 | Cork Bark Forest Harvest Shelter | 668 | 192 | 104 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001755 | Tannin Bark Forest Harvest Shelter | 618 | 190 | 84 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001756 | Wild Mushrooms Forest Harvest Shelter | 880 | 344 | 148 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001757 | Forest Nuts Forest Harvest Shelter | 644 | 192 | 104 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001758 | Tree Gums Forest Harvest Shelter | 642 | 190 | 84 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001759 | Medicinal Bark Forest Harvest Shelter | 722 | 246 | 116 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001760 | Forest Honey Forest Harvest Shelter | 856 | 320 | 136 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Forest_Harvest_Shelter_176.blend) · [Runtime GLB](../../assets/runtime/buildings/Forest_Harvest_Shelter_176.glb) · [Actual intact sheet](../../assets/qa/forest_harvest_shelter_176_contact.jpg) · [Condition sheet](../../assets/qa/forest_harvest_shelter_176_states.jpg) · [Distance LOD sheet](../../assets/qa/forest_harvest_shelter_176_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Forest_Harvest_Shelter_176_map.png) · [QA manifest](../../assets/qa/forest_harvest_shelter_176_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Forest shelter with deep covered porch. All 60 meshes tested individually with ground level at zero. No terrain or vegetation included. Exterior art only. No game simulation or physical-device FPS.

## ✅ Created primary exterior shells (Batch 177: Sap Collection Yard)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-001761 | Pine Resin Sap Collection Yard | 522 | 190 | 84 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001762 | Maple Sap Sap Collection Yard | 710 | 258 | 140 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001763 | Birch Sap Sap Collection Yard | 522 | 214 | 96 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001764 | Cork Bark Sap Collection Yard | 522 | 190 | 84 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001765 | Tannin Bark Sap Collection Yard | 710 | 258 | 140 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001766 | Wild Mushrooms Sap Collection Yard | 522 | 214 | 96 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001767 | Forest Nuts Sap Collection Yard | 498 | 190 | 84 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001768 | Tree Gums Sap Collection Yard | 734 | 258 | 140 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001769 | Medicinal Bark Sap Collection Yard | 522 | 214 | 96 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001770 | Forest Honey Sap Collection Yard | 498 | 190 | 84 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Sap_Collection_Yard_177.blend) · [Runtime GLB](../../assets/runtime/buildings/Sap_Collection_Yard_177.glb) · [Actual intact sheet](../../assets/qa/sap_collection_yard_177_contact.jpg) · [Condition sheet](../../assets/qa/sap_collection_yard_177_states.jpg) · [Distance LOD sheet](../../assets/qa/sap_collection_yard_177_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Sap_Collection_Yard_177_map.png) · [QA manifest](../../assets/qa/sap_collection_yard_177_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Collection yard with vats and plank stands. All 60 meshes tested individually with ground level at zero. No terrain or vegetation included. Exterior art only. No game simulation or physical-device FPS.

## ✅ Created primary exterior shells (Batch 178: Bark Preparation Shed)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-001771 | Pine Resin Bark Preparation Shed | 644 | 240 | 104 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001772 | Maple Sap Bark Preparation Shed | 696 | 256 | 120 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001773 | Birch Sap Bark Preparation Shed | 692 | 288 | 116 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001774 | Cork Bark Bark Preparation Shed | 644 | 240 | 104 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001775 | Tannin Bark Bark Preparation Shed | 696 | 256 | 120 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001776 | Wild Mushrooms Bark Preparation Shed | 692 | 288 | 116 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001777 | Forest Nuts Bark Preparation Shed | 620 | 240 | 104 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001778 | Tree Gums Bark Preparation Shed | 720 | 256 | 120 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001779 | Medicinal Bark Bark Preparation Shed | 692 | 288 | 116 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001780 | Forest Honey Bark Preparation Shed | 620 | 240 | 104 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Bark_Preparation_Shed_178.blend) · [Runtime GLB](../../assets/runtime/buildings/Bark_Preparation_Shed_178.glb) · [Actual intact sheet](../../assets/qa/bark_preparation_shed_178_contact.jpg) · [Condition sheet](../../assets/qa/bark_preparation_shed_178_states.jpg) · [Distance LOD sheet](../../assets/qa/bark_preparation_shed_178_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Bark_Preparation_Shed_178_map.png) · [QA manifest](../../assets/qa/bark_preparation_shed_178_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Bark shed with long sheltered table. All 60 meshes tested individually with ground level at zero. No terrain or vegetation included. Exterior art only. No game simulation or physical-device FPS.

## ✅ Created primary exterior shells (Batch 179: Wild Product Drying Hut)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-001781 | Pine Resin Wild Product Drying Hut | 776 | 276 | 140 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001782 | Maple Sap Wild Product Drying Hut | 804 | 280 | 156 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001783 | Birch Sap Wild Product Drying Hut | 776 | 300 | 152 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001784 | Cork Bark Wild Product Drying Hut | 776 | 276 | 140 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001785 | Tannin Bark Wild Product Drying Hut | 804 | 280 | 156 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001786 | Wild Mushrooms Wild Product Drying Hut | 776 | 300 | 152 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001787 | Forest Nuts Wild Product Drying Hut | 752 | 276 | 140 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001788 | Tree Gums Wild Product Drying Hut | 828 | 280 | 156 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001789 | Medicinal Bark Wild Product Drying Hut | 776 | 300 | 152 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001790 | Forest Honey Wild Product Drying Hut | 752 | 276 | 140 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Wild_Product_Drying_Hut_179.blend) · [Runtime GLB](../../assets/runtime/buildings/Wild_Product_Drying_Hut_179.glb) · [Actual intact sheet](../../assets/qa/wild_product_drying_hut_179_contact.jpg) · [Condition sheet](../../assets/qa/wild_product_drying_hut_179_states.jpg) · [Distance LOD sheet](../../assets/qa/wild_product_drying_hut_179_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Wild_Product_Drying_Hut_179_map.png) · [QA manifest](../../assets/qa/wild_product_drying_hut_179_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Eave drying poles on a timber hut. All 60 meshes tested individually with ground level at zero. No terrain or vegetation included. Exterior art only. No game simulation or physical-device FPS.

## ✅ Created primary exterior shells (Batch 180: Forest Product Store)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-001791 | Pine Resin Forest Product Store | 696 | 244 | 120 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001792 | Maple Sap Forest Product Store | 776 | 288 | 140 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001793 | Birch Sap Forest Product Store | 868 | 296 | 136 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001794 | Cork Bark Forest Product Store | 696 | 244 | 120 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001795 | Tannin Bark Forest Product Store | 776 | 288 | 140 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001796 | Wild Mushrooms Forest Product Store | 744 | 292 | 132 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001797 | Forest Nuts Forest Product Store | 672 | 244 | 120 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001798 | Tree Gums Forest Product Store | 924 | 292 | 144 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001799 | Medicinal Bark Forest Product Store | 744 | 292 | 132 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001800 | Forest Honey Forest Product Store | 672 | 244 | 120 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Forest_Product_Store_180.blend) · [Runtime GLB](../../assets/runtime/buildings/Forest_Product_Store_180.glb) · [Actual intact sheet](../../assets/qa/forest_product_store_180_contact.jpg) · [Condition sheet](../../assets/qa/forest_product_store_180_states.jpg) · [Distance LOD sheet](../../assets/qa/forest_product_store_180_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Forest_Product_Store_180_map.png) · [QA manifest](../../assets/qa/forest_product_store_180_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Forest warehouse with raised receiving deck. All 60 meshes tested individually with ground level at zero. No terrain or vegetation included. Exterior art only. No game simulation or physical-device FPS.

## ✅ Created primary exterior shells (Batch 181: Tidal Harvest Camp)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-001801 | Edible Seaweed Tidal Harvest Camp | 564 | 208 | 84 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001802 | Kelp Tidal Harvest Camp | 776 | 288 | 140 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001803 | Mussels Tidal Harvest Camp | 612 | 256 | 96 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001804 | Oysters Tidal Harvest Camp | 564 | 208 | 84 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001805 | Clams Tidal Harvest Camp | 776 | 288 | 140 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001806 | Crabs Tidal Harvest Camp | 612 | 256 | 96 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001807 | Sea Salt Tidal Harvest Camp | 540 | 208 | 84 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001808 | Driftwood Tidal Harvest Camp | 800 | 288 | 140 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001809 | Coastal Reeds Tidal Harvest Camp | 612 | 256 | 96 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001810 | Marine Shells Tidal Harvest Camp | 540 | 208 | 84 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Tidal_Harvest_Camp_181.blend) · [Runtime GLB](../../assets/runtime/buildings/Tidal_Harvest_Camp_181.glb) · [Actual intact sheet](../../assets/qa/tidal_harvest_camp_181_contact.jpg) · [Condition sheet](../../assets/qa/tidal_harvest_camp_181_states.jpg) · [Distance LOD sheet](../../assets/qa/tidal_harvest_camp_181_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Tidal_Harvest_Camp_181_map.png) · [QA manifest](../../assets/qa/tidal_harvest_camp_181_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Shore shelter and raised landing rack. All 60 meshes tested individually with ground level at zero. No terrain or vegetation included. Exterior art only. No game simulation or physical-device FPS.

## ✅ Created primary exterior shells (Batch 182: Shore Sorting Station)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-001811 | Edible Seaweed Shore Sorting Station | 410 | 262 | 174 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001812 | Kelp Shore Sorting Station | 422 | 286 | 186 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001813 | Mussels Shore Sorting Station | 338 | 286 | 162 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001814 | Oysters Shore Sorting Station | 410 | 262 | 174 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001815 | Clams Shore Sorting Station | 422 | 286 | 186 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001816 | Crabs Shore Sorting Station | 338 | 286 | 162 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001817 | Sea Salt Shore Sorting Station | 410 | 262 | 174 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001818 | Driftwood Shore Sorting Station | 422 | 286 | 186 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001819 | Coastal Reeds Shore Sorting Station | 338 | 286 | 162 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001820 | Marine Shells Shore Sorting Station | 410 | 262 | 174 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Shore_Sorting_Station_182.blend) · [Runtime GLB](../../assets/runtime/buildings/Shore_Sorting_Station_182.glb) · [Actual intact sheet](../../assets/qa/shore_sorting_station_182_contact.jpg) · [Condition sheet](../../assets/qa/shore_sorting_station_182_states.jpg) · [Distance LOD sheet](../../assets/qa/shore_sorting_station_182_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Shore_Sorting_Station_182_map.png) · [QA manifest](../../assets/qa/shore_sorting_station_182_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Tidal sorting shed with tray tables. All 60 meshes tested individually with ground level at zero. No terrain or vegetation included. Exterior art only. No game simulation or physical-device FPS.

## ✅ Created primary exterior shells (Batch 183: Intertidal Storage Shed)

| Status | ID | Name | R0 triangles | R1 | R2 | State and map asset coverage |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-001821 | Edible Seaweed Intertidal Storage Shed | 1122 | 402 | 152 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001822 | Kelp Intertidal Storage Shed | 832 | 304 | 96 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001823 | Mussels Intertidal Storage Shed | 1122 | 426 | 164 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001824 | Oysters Intertidal Storage Shed | 1068 | 372 | 152 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001825 | Clams Intertidal Storage Shed | 832 | 304 | 96 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001826 | Crabs Intertidal Storage Shed | 936 | 360 | 128 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001827 | Sea Salt Intertidal Storage Shed | 1044 | 372 | 152 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001828 | Driftwood Intertidal Storage Shed | 856 | 304 | 96 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001829 | Coastal Reeds Intertidal Storage Shed | 1122 | 426 | 164 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |
| ✅ | BLD-001830 | Marine Shells Intertidal Storage Shed | 912 | 336 | 116 | Primary exterior verified with 3 mesh LODs, frame/damage/ruin and R3 map icon. Game integration and physical Android FPS remain pending. |

[Blender source](../../assets/blender/buildings/Intertidal_Storage_Shed_183.blend) · [Runtime GLB](../../assets/runtime/buildings/Intertidal_Storage_Shed_183.glb) · [Actual intact sheet](../../assets/qa/intertidal_storage_shed_183_contact.jpg) · [Condition sheet](../../assets/qa/intertidal_storage_shed_183_states.jpg) · [Distance LOD sheet](../../assets/qa/intertidal_storage_shed_183_lods.jpg) · [R3 atlas](../../assets/runtime/map_icons/Intertidal_Storage_Shed_183_map.png) · [QA manifest](../../assets/qa/intertidal_storage_shed_183_manifest.json). Ten primary exteriors, 60 actual Godot imports and unique geometry hashes. Elevated storage enclosure with rail deck. All 60 meshes tested individually with ground level at zero. No terrain or vegetation included. Exterior art only. No game simulation or physical-device FPS.

## Verification and next step

Each completed pack has its own recorded mesh counts, exact per-LOD triangle ranges, visual QA and Godot import evidence in the linked manifests and tables above. Source materials and shared atlases are validated per pack; these are asset-level checks, not whole-game benchmarks. Android 7/3GB framerate cannot yet be measured without the actual game and physical device. User explicitly wants detailed realistic art, so iterate on natural source textures, silhouettes and appropriate construction/weather variants; no claims beyond actual validated models. Next BLD-001831 onward plus source-specific state refinements, follow production playbook. Notify only after 100 completed primary assets, deeper audit at 1,000.


**Priority transport equipment 001: 11 checked unique primary visuals.** [Priority transport equipment 001 QA](priority_transport_status_001.md). No game integration or physical Android claims.


**Priority commercial buildings 001: 12 checked unique primary visuals.** [Priority commercial buildings 001 QA](priority_commercial_status_001.md). No game integration or physical Android claims.


**Priority geology and mineral resources 001: 19 checked unique primary visuals.** [Priority geology and mineral resources 001 QA](priority_resources_status.md). No game integration or physical Android claims.


**Priority footwear 001: 10 checked unique primary visuals.** [Priority footwear 001 QA](priority_wearables_status_001.md). No game integration or physical Android claims.


**Priority planting stocks 002: 28 checked unique primary visuals.** [Priority planting stocks 002 QA](priority_resources_status_002.md). No game integration or physical Android claims.


**Priority industrial buildings 002: 26 checked unique primary visuals.** [Priority industrial buildings 002 QA](priority_commercial_status_002.md). No game integration or physical Android claims.


**Priority footwear 002–004: 28 checked unique primary visuals.** [Priority footwear 002–004 QA](priority_wearables_status_002_004.md). No game integration or physical Android claims.


**Priority machinery 001–004: 83 checked unique primary visuals.** [Priority machinery 001–004 QA](priority_machinery_status_001_004.md). No game integration or physical Android claims.


**Priority apparel and components 005–009: 45 checked unique primary visuals.** [Priority apparel and components 005–009 QA](priority_wearables_status_005_009.md). No game integration or physical Android claims.


**Priority civic and modern buildings 003: 24 checked unique primary visuals.** [Priority civic and modern buildings 003 QA](priority_commercial_status_003.md). No game integration or physical Android claims.


**Priority raw fibres 003: 21 checked unique primary visuals.** [Priority raw fibres 003 QA](priority_resources_status_003.md). No game integration or physical Android claims.


**Priority fictional machinery and tools 005–006: 38 checked unique primary visuals.** [Priority fictional machinery and tools 005–006 QA](priority_machinery_status_005_006.md). No game integration or physical Android claims.


**Priority food dishes 001–100: 99 checked unique primary visuals.** [Priority food dishes 001–100 QA](priority_food_status_001_100.md). No game integration or physical Android claims.


**Priority retail buildings 004: 29 checked unique primary visuals.** [Priority retail buildings 004 QA](priority_commercial_status_004.md). No game integration or physical Android claims.


**Priority domestic poultry 001–002: 22 checked unique primary visuals.** [Priority domestic poultry 001–002 QA](priority_birds_status_001_002.md). No game integration or physical Android claims.


**Priority natural terrain 002: 2 checked unique primary visuals.** [Priority natural terrain 002 QA](priority_terrain_status_002.md). No game integration or physical Android claims.


**Complete previously underway American alligator: 1 checked unique primary visuals.** [Complete previously underway American alligator QA](fauna_status.md). No game integration or physical Android claims.


**Priority mining-site exterior modules 004: 14 checked unique primary visuals.** [Priority mining-site exterior modules 004 QA](priority_resources_status_004.md). No game integration or physical Android claims.


**Priority machinery supplement 007: 3 checked unique primary visuals.** [Priority machinery supplement 007 QA](priority_machinery_status_007.md). No game integration or physical Android claims.


**Priority food dishes 101–200: 100 checked unique primary visuals.** [Priority food dishes 101–200 QA](priority_food_status_101_200.md). No game integration or physical Android claims.


**Priority food dishes 201–300: 97 checked unique primary visuals.** [Priority food dishes 201–300 QA](priority_food_status_201_300.md). No game integration or physical Android claims.


**Priority husbandry and farm field modules 005–006: 41 checked unique primary visuals.** [Priority husbandry and farm field modules 005–006 QA](priority_commercial_status_005_006.md). No game integration or physical Android claims.


**Priority poultry products and materials 006: 19 checked unique primary visuals.** [Priority poultry products and materials 006 QA](priority_resources_status_006.md). No game integration or physical Android claims.


**Priority draft equids 003: 3 checked unique primary visuals.** [Priority draft equids 003 QA](priority_draft_equids_003.md). No game integration or physical Android claims.


**Priority draft bovines and small ecology 004: 9 checked unique primary visuals.** [Priority draft bovines and small ecology 004 QA](priority_bovines_ecology_004.md). No game integration or physical Android claims.


**Priority fictional larger wildlife 005: 8 checked unique primary visuals.** [Priority fictional larger wildlife 005 QA](priority_fictional_fauna_005.md). No game integration or physical Android claims.


**Priority medical and utility props 008: 11 checked unique primary visuals.** [Priority medical and utility props 008 QA](priority_machinery_status_008.md). No game integration or physical Android claims.


**Priority wearable and packing supplements 010: 10 checked unique primary visuals.** [Priority wearable and packing supplements 010 QA](priority_wearables_status_010.md). No game integration or physical Android claims.


**Priority resources and habitat supplements 007–009: 15 checked unique primary visuals.** [Priority resources and habitat supplements 007–009 QA](priority_resources_status_007_009.md). No game integration or physical Android claims.


**Priority utilities, industry and community exteriors 007–008: 36 checked unique primary visuals.** [Priority utilities, industry and community exteriors 007–008 QA](priority_commercial_status_007_008.md). No game integration or physical Android claims.


**Priority vehicles and transport modules 002: 12 checked unique primary visuals.** [Priority vehicles and transport modules 002 QA](priority_transport_status_002.md). No game integration or physical Android claims.


**Priority fictional wetland and forest fauna 006: 6 checked unique primary visuals.** [Priority fictional wetland and forest fauna 006 QA](priority_fictional_fauna_006.md). No game integration or physical Android claims.


**Priority livestock and food equipment 009: 12 checked unique primary visuals.** [Priority livestock and food equipment 009 QA](priority_machinery_status_009.md). No game integration or physical Android claims.


**Priority civilian support components 003: 3 checked unique primary visuals.** [Priority civilian support components 003 QA](priority_transport_status_003.md). No game integration or physical Android claims.


**Priority domestic pig and juvenile boar 007: 2 checked unique primary visuals.** [Priority domestic pig and juvenile boar 007 QA](priority_domestic_pig_007.md). No game integration or physical Android claims.


**Priority domestic dog, cat, sheep and goat 008: 4 checked unique primary visuals.** [Priority domestic dog, cat, sheep and goat 008 QA](priority_domestic_animals_008.md). No game integration or physical Android claims.


**Priority final fictional, river and honeybee fauna 009: 6 checked unique primary visuals.** [Priority final fictional, river and honeybee fauna 009 QA](priority_final_fauna_009.md). No game integration or physical Android claims.


**Priority final exterior and fibre field modules 009–010: 36 checked unique primary visuals.** [Priority final exterior and fibre field modules 009–010 QA](priority_commercial_status_009_010.md). No game integration or physical Android claims.


**Priority wearable material variants: 0 checked unique primary visuals.** [Priority wearable material variants QA](priority_wearable_material_variants_status.md). No game integration or physical Android claims.


**Final named priority visual reuse reconciliation: 0 checked unique primary visuals.** [Final named priority visual reuse reconciliation QA](priority_final_reuse_20261227.md). No game integration or physical Android claims.


**Priority Gravemica cave exterior replacement: 1 checked unique primary visuals.** [Priority Gravemica cave exterior replacement QA](priority_gravemica_cave_exterior.md). No game integration or physical Android claims.


**Legacy priority civilian air and rail 001: 20 checked unique primary visuals.** [Legacy priority civilian air and rail 001 QA](legacy_priority_air_rail_001.md). No game integration or physical Android claims.


**Legacy priority industrial exteriors 001: 20 checked unique primary visuals.** [Legacy priority industrial exteriors 001 QA](legacy_priority_buildings_001.md). No game integration or physical Android claims.


**Legacy priority production, infrastructure and civic exteriors 002–004: 60 checked unique primary visuals.** [Legacy priority production, infrastructure and civic exteriors 002–004 QA](legacy_priority_buildings_002_004.md). No game integration or physical Android claims.


**Legacy priority civilian road and farm vehicles 002: 18 checked unique primary visuals.** [Legacy priority civilian road and farm vehicles 002 QA](legacy_priority_road_agri_002.md). No game integration or physical Android claims.


**Legacy priority edible harvest and processed stock visuals: 103 checked unique primary visuals.** [Legacy priority edible harvest and processed stock visuals QA](priority_food_stocks_status.md). No game integration or physical Android claims.


**Legacy priority historical tools and productive equipment: 59 checked unique primary visuals.** [Legacy priority historical tools and productive equipment QA](legacy_priority_tools_equipment_status.md). No game integration or physical Android claims.


**Legacy priority mineral, sediment and construction stocks 010–013: 83 checked unique primary visuals.** [Legacy priority mineral, sediment and construction stocks 010–013 QA](legacy_priority_resources_010_013.md). No game integration or physical Android claims.


**Legacy priority natural landscape exteriors 014: 15 checked unique primary visuals.** [Legacy priority natural landscape exteriors 014 QA](legacy_priority_terrain_014.md). No game integration or physical Android claims.


**Legacy priority garments and handmade visual accessories: 53 checked unique primary visuals.** [Legacy priority garments and handmade visual accessories QA](legacy_priority_wearables_status.md). No game integration or physical Android claims.


**Legacy priority real wildlife 60 primaries: 60 checked unique primary visuals.** [Legacy priority real wildlife 60 primaries QA](legacy_priority_real_wildlife_status.md). No game integration or physical Android claims.


**Legacy priority civilian watercraft 003: 11 checked unique primary visuals.** [Legacy priority civilian watercraft 003 QA](legacy_priority_watercraft_003.md). No game integration or physical Android claims.


**Legacy priority exterior roads, transit and crossing modules 004: 12 checked unique primary visuals and one non-counted modular road alternative.** [Legacy priority exterior roads, transit and crossing modules 004 QA](legacy_priority_routes_004.md). No game integration or physical Android claims.
