# Priority building exterior reference profiles

This update improves all 204 previously generic PBL asset-reference descriptions. It does not add art, construction definitions, services, recipes, stock IDs, harvest permissions, ownership, NPC behavior, or OriginAI integration.

## Exact evidence

Frozen private main: `53c74090ded401106e1fa1134b546bbfc0adb124`.

- All 204 rows confirmed from exact checked completed-register blob `46c8b8636fb17214ad1cf7ab567b98b719d09062`. Names and original status paths match the profile shard.
- All ten original priority GLB packs' local binary bytes match their fixed Git blobs. Their actual GLB JSON mesh nodes include each exact primary's R0/R1/R2 nodes. All ten exact manifest and ten geometry files and all seven original status documents match fixed Git blobs. Nominal dimensions are the authored visual footprint, not a validated placement or engineering dimension.
- The ten historical local authoring payloads supply the original planning rows (including their then-unchecked markers). They are retained as historical metadata, not as today's status. The exact current completed-register lines, not the historical queue text, establish whether these assets are checked. Current civilization behavior derives exclusively from gameplay definitions.
- The original PBL shard, construction definitions, active building asset manifest, and production catalog match the fixed Git blobs recorded in [validation JSON](priority_building_profile_enrichment_validation.json).

## Actual status

| Scope | Profiles | Meaning |
|---|---:|---|
| Exterior art only | 163 | No exact current construction definition or station recipes. Location/role is proposed design context, not a site rule or a working service. |
| Field/HLOD-cover art only | 29 | Authored 12 m × 12 m cover tiles. These are not botanical primaries, inventories, individual planting sites, harvest rights or currently working cultivated fields. |
| Conditional abstract production station | 10 | Exact construction definition with actual finite staged placement and a catalog recipe. Still requires correct era, technology, site, completed operational structure, separately held inputs, time, available crew and valid production command. No automatic production; no machine or explorable interior is simulated. |
| Abstract construction with blocked operation | 2 | PBL-000135 and PBL-000155 have valid construction definitions; execution is explicitly blocked by their existing missing process/service requirements. |

The 12 exact existing PBL stations collectively have 43 catalog records (40 non-blocked conditional recipe records and 3 blocked records). The reference describes actual output names and exact station association without creating or changing recipe/resource links. No stock or construction authority is granted by reading profiles. PBL art has intact R0/R1/R2 geometry only; the current active station construction/damage states use tinted intact mesh proxies rather than claiming separately created construction/ruin meshes.

No manufacturing procedures, chemical handling methods, military functions, electrical or nuclear engineering specifications, or other real-world operational instructions are supplied. Sealed hazardous-industrial forms remain abstract inert exterior scenery only.

Each profile now has an individual appearance description and nominal visual footprint, distinct planned purpose/location, and explicit current availability. Original stable IDs, display names, categories, era/search rows, source paths and existing stock-link behavior are unchanged. Index and search assets are untouched. The reference shard remains on its existing bounded lazy path (maximum three cached profile namespaces).

## Verification

Actual Godot 4.8 headless isolated candidate execution: dedicated PBL profile test (1,564 checks, zero failures); station expansion (209 checks, zero failures); building view boundary (46 checks, zero failures); full profile/reference/scene/recipe guide (8,259 checks, zero failures with all 4,082 existing reference rows and cache bounded to 3). Food, utility, geology, animal, civilian, recent civilian art and early-stock regression suites also passed. Detailed evidence is in [test log](priority_building_profile_enrichment_tests.log).

No Android physical-device or rendering performance claim; no generated model count change.
