# Real construction exterior profile thumbnails

All 95 actual currently configured construction definitions (83 BLD and 12 PBL, 30 existing approved source GLBs) had lacked runtime profile icons. The existing 16 late-era building icon IDs are disjoint and retained byte-for-byte in their existing bindings. The new shared 960×960 transparent atlas contains 95 distinct 96×96 cells, 710,567 PNG bytes and 3,686,400 bytes (3.52 MiB) theoretical RGBA8 decoded pixel storage. Each cell has at least five pixels transparent border. No new building geometry, primary count, production logic, inventory, or NPC system; no 3D scene is loaded to display a profile/guide thumbnail.

The icons are actual approved original R0 exterior mesh positions, indices, normals, original embedded albedo and normal atlases (83 textured meshes) or original vertex colors (12 PBL), rendered with common orthographic framing and neutral stylized lighting via offscreen Mesa GLES3. Exact SHA-256 for all 30 source GLBs, approved unique node names, exact triangle/vertex counts, texture hashes, individual pixel hashes and atlas rectangles are in assets/qa/active_construction_profiles_001_manifest.json. 98,972 source triangles total, 204–2,086 triangles per selected actual exterior. All 95 rendered cell hashes unique; contact sheet inspected. No claim of actual Godot display screenshot, full photorealistic lighting, or mobile frame rate.

Source asset: assets/icons/buildings/active_construction_profiles_001.png
Original index: assets/icons/buildings/active_construction_profiles_001_index.json
Runtime staging copy: world_generation/game/resource_icons/active_construction_profiles_001.png (gitignored, exact bytes copied by the existing stage_resource_icons.py, no duplicate binary committed). The current resource_icon_bindings.json includes the one pack plus 95 canonical asset ID rows; existing resource and asset bindings must be preserved. Cache stays lazy, two atlases per existing ResourceVisuals instance, so if both profile and guide have separately loaded this atlas they could retain about 7.03 MiB of decoded RGBA combined before other cache entries; no full asset scene preload.

## Verification

Actual Godot4.8 imported Texture2D and exact AtlasTexture region for every ID, actual inspection profile and actual world-guide exact selection: 675 assertions, 0 failures. Every imported cell's alpha coverage and all fully opaque RGB values match exact source evidence; Godot's default alpha-edge repair modifies partially transparent edge RGB without changing alpha or opaque colors. Existing 16 late building icons retained; unknown IDs do not get fallback, existing aluminum resource lookup and bounded two-atlas cache remain. Existing resource-icon regression: 234 references, zero failures in the snapshot tested. Existing stage script 13 exact atlases copied, new source/runtime SHA256 matched exactly.

Reproduce:
    python world_generation/tools/stage_resource_icons.py
    godot --headless --path world_generation --editor --import
    godot --headless --path world_generation --script res://game/tests/verify_active_construction_icons.gd
    godot --headless --path world_generation --script res://game/tests/verify_resource_icons.gd
Developer render source (Python NumPy/Pillow and EGL/GLES3 only; no Android runtime dependency):
    python assets/authoring/render_active_construction_profile_icons.py --game world_generation/game --output /tmp/construction_icons --reproduce
This exact reproduction was executed on the same renderer and matched the source PNG SHA-256 byte-for-byte. The command uses existing bindings, checks exact source and output hashes and renders into a separate directory; an alternate GPU/driver may produce a different PNG and is not allowed to overwrite original art. On initial creation without bindings, omit --reproduce.
