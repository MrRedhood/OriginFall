# Camp fruit-and-nut ration stock appearance (PFS-000104)

One original primary inventory/reference stock model for the existing canonical resource camp_fruit_nut_ration. Distinct from the previously checked generic dried-fruit stock PFS-000072 (shared visual alias for camp_dried_wild_forage only) and raw hazelnut stock PFS-000029. No new resource, recipe, production operation, NPC feeding, physiology, nutrition or shelf-life mechanics are added. The original recipe catalog, its compatibility digest and ownership rules are untouched.

The serving depicts a modest natural woven tray with dark dried-looking berry pieces, irregular golden fruit bits and tan hazelnut kernels. Original editable Blender source, one shared original 512² PBR atlas with albedo, tangent relief and roughness. Three independent metre-scale LODs rooted at exact origin: R0 2,672 triangles, R1 688, R2 196. Lower quality tiers use simplified aggregate pieces to preserve a representative mixed-stock silhouette; mesh piece count is not a game inventory quantity. No interior, new gameplay placement or ambient-spawn mechanics. Exact player icon generated from actual R0 source render.

Only camp_fruit_nut_ration is bound as the canonical resource icon/profile. The helper apply_camp_ration_profile.py adds one distinct PFS primary, one exact asset icon and one exact resource icon. It rejects collisions, preserves the separate dried-forage shared visual alias, preserves prior mappings and updates existing reference search. The canonical game already has two exact ration routes at a completed communal hearth with owned finite ingredients, relevant knowledge and crew. The stock profile references these exact IDs; it does not supply real-life preparation instructions or claim food health benefits.

## Verification

- 48 binary assertions: exact independent mesh roots and ground, LOD triangle/UV budgets, unique geometry, one actual PBR material, compact maps and exact rendered icon binding.
- 36 reopened-source Blender assertions: exact mesh geometry, valid atlas UV/material, packed original source texture bytes.
- 42 Godot Compatibility assertions with actual imported meshes, exact icon/profile/search integration, preserved dried/raw stock aliases, and both real canonical game-stock transactions verified.
- Actual broad food profile regression: 532 tested, 202 exact resource-backed, 330 explicitly unlinked, 250 exact recipe relationships, one shared dried alias. Updated test patch adds one exact ration assertion rather than relaxing other checks.
- Actual three mipmapped ETC2 .ctex imports 524,484 bytes; conservative RGBA8 mip equivalent 4,194,300 bytes. Physical Android device FPS not measured.
- Additive merge twice tested, one new primary only, preserving all 103 prior PFS records, 406 prior asset icon mappings, 224 prior resource mappings, 20 prior icon packs from tested baseline. Canonical production catalog source SHA verified unchanged.
- Actual final R0, R1, R2 and top renders reviewed: improved fullness and exact ground pivots, simplified lower tiers without creating other primaries. See gallery and verification JSON.

Integrate by copying the exact checked payload, running the additive profile helper and applying the included food profile test patch to the existing test. Keep original resource catalog unchanged. Add this one primary to the checked asset register exactly once and label it verified inventory/reference art. Existing guide and profile code use the exact new icon binding. Do not automatically load all 3D stock packs or claim a new gameplay capability from an art asset.

Development-only rebuild: bake_camp_ration_atlas.py, Blender create_camp_ration.py, Blender render_camp_ration.py, assemble_camp_ration_icon.py. The source textures are packed in the editable Blender file and embedded in the runtime GLB; do not publish duplicate extracted maps. QA: verify_camp_ration_binary.py, Blender verify_camp_ration_source.py, run_camp_ration_qa.sh.

## Canonical icon correction
The shared asset/resource icon is now exactly 128×128, directly rendered from the unchanged original R0 art. Only the exact earlier 160-pixel ration mapping and its old icon SHA are accepted by the idempotent migration helper; all unrelated icon mappings and profile counts remain unchanged. Actual full icon regression: 632 references, zero failures, cache 2, 21 staged packs. Ration appearance/recipe regression: 42/42; binary 48/48; reopened Blender 36/36. Full food profile regression: 532 profiles, 202 exact links, 330 unlinked, 250 exact relations, 4,134 search rows. This correction adds **zero** new primary assets.
