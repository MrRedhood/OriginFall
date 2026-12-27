# Early timber and fibre stock — EST-000001–000008

Eight original, individually exportable exterior stock assets with stable visual IDs and exact pre-existing canonical resource IDs. The EST namespace is an additive early-stock visual group only and was unused in the checked private-main completed register and new asset creation queue. It does not define new resource types. Standing flora, existing buildings and these harvested/processed stock displays have distinct roles. Foliage assets remain unchanged.

Source audit: the actual completed assets.md Git blob 3e6702cb37bed3390d233b999f8cd0d9bec06de2 and New OriginFall assets.md blob 70db0135e9bb1f262eaf1ec9cb5fa0ed1b498216 contained no EST IDs and no same named harvested/processed stock entries. The production catalog file world_generation/data/production_catalog.json has Git blob 740458eb6f310a5abbefc1411be23b16324d1242; its eight exact resource records and recipe IDs are preserved in the [manifest](../../assets/qa/early_timber_fiber_001_manifest.json). The original source CSV is docs/originfall_resource_catalog_cumulative.csv. The exact stock units and recipes remain authoritative and unchanged.

Human/NPC assets were deliberately NOT created. The newly fetched approved queue says: “The user explicitly deferred the NPC-character asset target. Do not create a new target or initiate NPC character production until the user decides the scope. Existing NPC-related files, if any, remain untouched.” Canon and existing appearance planning remain intact; the eight civilian stock visuals are unrelated to NPC appearance or OriginAI.

| Status | Stable asset ID | Visual | Canonical resource ID | R0/R1/R2 triangles |
|---|---|---|---|---|
| ✅ | EST-000001 | Oak log — cut roundwood stock | oak_log | 1322/128/80 |
| ✅ | EST-000002 | Green firewood — freshly split billets | green_firewood | 1476/100/64 |
| ✅ | EST-000003 | Dry firewood — seasoned split stack | dry_firewood | 1736/120/80 |
| ✅ | EST-000004 | Bamboo culm — cut segmented pole stock | bamboo_culm | 2056/480/240 |
| ✅ | EST-000005 | Common reed culm — harvested stem stock | common_reed_culm | 2048/380/192 |
| ✅ | EST-000006 | Common reed fiber — processed loose fibre stock | common_reed_fiber | 1808/780/400 |
| ✅ | EST-000007 | Common reed thatch — layered roofing stock | common_reed_thatch | 2560/544/240 |
| ✅ | EST-000008 | Willow twig — cut twig bundle stock | willow_twig | 1318/580/320 |

## Evidence and intended use

- [Editable Blender master](../../assets/blender/early_stock/Early_Timber_Fiber_001.blend), [Godot-compatible GLB](../../assets/runtime/early_stock/Early_Timber_Fiber_001.glb), [QA manifest](../../assets/qa/early_timber_fiber_001_manifest.json).
- [Inspected actual R0 contact](../../assets/qa/early_timber_fiber_001_contact.jpg), [all authored mobile tiers](../../assets/qa/early_timber_fiber_001_lods.jpg), [actual Blender-imported GLB roundtrip](../../assets/qa/early_timber_fiber_001_roundtrip.jpg), [pixel comparisons](../../assets/qa/early_timber_fiber_001_roundtrip_metrics.json).
- [Shared 512×256 icon atlas](../../assets/icons/early_stock/early_timber_fiber_001_icons.png) (eight independently indexed 128×128 tiles).
- 24 distinct mobile mesh geometries + eight master meshes, all independently named at centered local origin with matched visual bounds. Zero degenerates; exactly one shared vertex-color material, zero runtime 3D texture bytes; no interiors. Actual Godot 4.8 import matched every mobile mesh name/triangle count. Blender source reopened with exactly 32 meshes. Source vs roundtrip alpha IoU is 1.0 for all 24 images.
- Actual Godot profile/guide integration test: 100 checks, zero failures; actual existing icon regression: 139 references, zero failures, two-pack cache. The candidate tested against an isolated full copy of the current game and did not mutate the shared worktree.
- The geometry depicts only representative stock arrangements, not universal material quantities or scientific anatomy: fresh and seasoned split wood are distinct visual states, bamboo and reed show cut stems, fiber is loose processed ribbons, thatch is a layered broad bundle, willow is irregular cut twigs.
- Use a single named R0/R1/R2 mesh per visible display stock, cull/replace with icon at distance. Do not load this library into the currently active world or create ownership/stock from rendered geometry. Exact future stock location and amount must come from the one authoritative owner. No physical Android FPS or memory measurement.

## Reproduction of the art-validation pipeline

Authoring folder contains the exact authored catalog and Blender/QA scripts. From the authoring directory:
    blender -b --python create_early_stock.py -- ./batch
    python3 qa_early_stock.py ./batch
    blender -b --python render_roundtrip.py -- ./batch
    python3 compare_roundtrip.py ./batch

The three runtime tiers are explicitly modeled and validated, not counted as additional assets. The model is naturalistic city-scale prop art, not photoreal closeup. Active world stock placement/animation and physical device validation are deferred.
