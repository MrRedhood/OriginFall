# Dedicated magic and science campus exteriors (BLD-910001–910015)

This visual production batch provides 15 individually placeable original Blender exterior designs and matching icons for existing gameplay IDs. These are **compact institutions at the existing inherited gameplay dimensions**, not giant campuses that would exceed the player's reserved site. They do not add gameplay buildings, spells, resource recipes, staffing systems, real mechanisms, interiors, or new canon. Every window is an opaque exterior surface; all artwork is original and headless runtime compatible.

## Visual design
- Arcane University: tall slate-roofed stone hall, arched frontage and rear turret.
- Ley Observatory: compact circular copper dome and ornamental ring.
- Restoration Infirmary: pale plaster clinic with sheltered exterior entrance and planters.
- Verdant Conservatory: framed opaque glazed exterior, roof vents and planted borders.
- Tidal Sanctum: circular turquoise shrine with exterior ornamental basins.
- Runic Forge: dark masonry craft hall, roof chimney and carved architectural accents.
- Ward Bastion: compact protective station, stone piers and symbolic rooftop parapet.
- Spirit Sanctuary: timber shrine, tiered roof and external lantern posts.
- Alchemical Dispensary: timber-framed bay-window façade and terracotta roof.
- Magitech Institute: asymmetric stepped laboratory and abstract decorative research motif.
- Battle Magic Academy: educational hall, burgundy roof, double-door façade and banners, no weapons.
- Rift Watchtower: slender tapered observation tower with decorative roof ring.
- Wildwood Lodge: timber hall with exterior annex, side chimney and porch.
- Solar Temple: sandstone shrine and portico, symbolic sun-disc ornament.
- University of Applied Science: brick academic workplace with glazed rooftop pavilion.

The exact 15 inherited nominal and site dimensions are recorded in `dedicated_campus_exteriors_dimensions.json`. All meshes preserve local ground origin and fit their original reserved site bounds.

## Android-oriented visual contract
One compressed editable Blender source, one GLB pack with **75 exact individually rooted meshes**, and one small 5×3 RGBA icon atlas (160×160 per icon, 800×480 total). Every building has its own named R0 near, R1 medium, R2 far, frame construction and damaged exterior roles. Construction frame is visual representation of partial work, not a construction simulation; damaged state is weathering and rubble, not simulated structural collapse. Original packed 512×512 albedo and normal atlases, one shared PBR material with UV/tangent data and vertex palettes across all meshes. Runtime loader extracts only the chosen mesh; source art is not exported into APK.

The existing historical `Campus.expand()` definition dictionary is intentionally unchanged: it contains the inherited canonical civilian-kit reference, materials, labor, capacity, and site fields that contribute to existing save fingerprints. A separate campus visual manifest and renderer override replace the temporary art. Existing gameplay IDs, placement, construction and staffing semantics are unchanged. All campus icons use exact IDs rather than the old generic kit icon. The dedicated profile shard lets the selected campus display its own description and icon after the profile index accepts these 15 verified entries. Do not change `building_definitions.json` to register the models; this would alter the save/catalog contract.

## Integration checklist
The visual production lane deliberately does not mark ✅ or increase the main primary asset count. Root accepts the individually verified designs and updates both asset registers after integration.

1. Copy the new `assets/`, `docs/`, `world_generation/game/data/campus_visual_manifest.json`, profile shard `BLD_7109.json`, and test script.
2. Apply `patches/dedicated_campus_visuals.patch` (or merge the minimal hunks with the latest concurrent changes). Keep the legacy canonical building manifest/counts unchanged. The patch adds the visual-only manifest to local staging and Android stage discovery and retains the existing campus activity beacon.
3. Append the exact `packs` and `assets` dictionaries from `patches/dedicated_campus_icon_bindings_append.json` to the current `resource_icon_bindings.json`, rejecting collisions; do not replace older entries.
4. After root accepts all 15 entries in the primary asset register, add `counts.BLD_7109=15` and increment `primary_count` and `design_enriched` by 15 in the current profile index, preserving other counts; update the source description and rebuild `search_index.json` with `world_generation/tools/build_asset_profile_search.py`. This lane supplies `patches/dedicated_campus_profile_bindings_append.json` as explicit instructions, rather than editing a shared count/index. Verify the finalized profile coverage against the accepted register.
5. Re-run the complete project's integration and Android pipelines. The changed Android staging manifest-only discovery was tested, but physical Android runtime and frame rate were **not** measured in this modeling lane.

## Rebuild and QA
From repository root, run:
- `blender -b -t 2 -P assets/authoring/buildings/create_dedicated_campus_exteriors.py -- "$PWD"`
- `blender -b -t 2 -P assets/authoring/buildings/render_dedicated_campus_exteriors.py -- "$PWD"`
- optional role review: same render command with the trailing argument `roles`
- `python assets/authoring/buildings/assemble_dedicated_campus_icons.py "$PWD"` (Pillow is a development dependency only)
- `python assets/authoring/buildings/verify_dedicated_campus_binary.py`
- `blender -b -t 2 -P assets/authoring/buildings/verify_dedicated_campus_source.py -- "$PWD"`
- after staging assets/icons, import the Godot project in headless editor, then run `CAMPUS_ART_QA="$PWD/docs/assets/dedicated_campus_exteriors_manifest.json" CAMPUS_ICON_QA="$PWD/docs/assets/dedicated_campus_exteriors_icon_manifest.json" godot --headless --path world_generation --script res://game/tests/verify_dedicated_campus_visuals.gd`.

The source render contact sheet contains all 15 actual R0 meshes. The role review contains 3 representative buildings with all 5 actual mesh states.

## Verified lane evidence
Python exact binary and icon QA: 657/657. Blender 4.3.2 reopen, packed source atlas pixels and role geometry QA: 529/529. Godot 4.8 actual imported mesh, render provider, 5 role transitions, orientation, original save fingerprint, presenter beacons, taps, exact imported icon pixels, profiles, and World Guide search: 666/666. Local building stage and verify-only both passed (31 packs, 110 canonical+campus types, 526 explicit runtime roles); missing campus role rejected. Android stage discovery included exact new GLB, atlas, manifest and profile shard; duplicate campus ID rejected. Source visual review identified and corrected coplanar threshold strips, a duplicate column and hidden annex. These outcomes verify the art and mapping in an isolated test project, not physical-device FPS or full release integration.

## Root acceptance

The merged preview's actual Godot QA passed 666/666 after staging all 179
runtime packs. The 15 new IDs independently appear in the checked primary
register, exact resource icon lookup and World Guide; the primary count is
4,191 including 126 citizen archetypes. Construction catalog/fingerprint
unchanged. See the overnight integration ledger for CI and Android execution.
