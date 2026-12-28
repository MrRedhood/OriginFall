# Detailed early wildlife close-inspection art

Three representative early-game adult animals (wild boar FAU-000029, deer FAU-000030, rabbit FAU-000031) receive separate original Blender-refined close-detail variants. No new primary IDs; no new species or creatures. Regular mobile R0/R1 pack files, asset IDs, textures and original animation registry are unchanged. Existing optional authored skin/coat identity is respected.

The R0C inspection meshes refine original anatomy through localized shoulder/haunch/cheek/neck shaping and smoother continuous surface transitions. The original UV charts and bone influences are reused. A new deterministic bake rasterizes actual 3D surface coordinates and semantic bone weights into close-only textures. Species-specific coat signals use continuous anisotropic short-bristle/fur fields; directional guard hair is finer than broad striped woodgrain. Baked source pigment is preserved as the base. Boar retains dark charcoal-brown coat with grizzled bristle tips, deer warm red/chestnut coat with darker neck and buff flank/belly, rabbit agouti gray-brown guard hair and paler underside. Muzzle, eyes, ears, hooves, ivory tusks and antlers are protected with regional masks and roughness. Tangent normal relief is subtle, nonmetallic, normalized, and derived from the continuous coat field, not geometry hair cards. UV-chart padding is nearest-surface dilation; sparse inherited overlapping UV texels are recorded in the manifest. All three new material maps are authored and packed in editable Blender source.

Each independent close GLB contains one R0C skinned mesh, one PBR material, 1024x1024 albedo/normal and 512x512 packed roughness. The regular models' native 25-bone rig, inverse binds, and all 15 animation clips per species are copied exactly, with 1,125 native channels per species byte-identical sample arrays. Standard assets are not duplicated in the new packs. There are no extra fur meshes, particle systems or cloud dependencies.

| Species | Triangles | GLB vertices | Imported vertices (Godot tangent splits) | Standalone GLB bytes |
|---|---:|---:|---:|---:|
| Wild boar | 8,136 | 5,473 | 5,492 | 2,295,528 |
| Deer | 8,142 | 5,843 | 5,915 | 1,845,568 |
| Rabbit | 8,172 | 5,286 | 5,292 | 2,396,064 |

## Verification and package cost

- 13,929 exact binary assertions covering old SHA preservation, checked skeleton, native channel/sample bytes, new geometry, packed PBR maps, normalized normal and four-weight skin, mipmapped sampler.
- 108 assertions on reopened editable Blender source, packed source texture bytes, native actions, rig and links.
- 3,775 clean Godot Compatibility assertions, comparing native bone transforms at sample times for 45 original clips and testing 92,775 actual skin points. All close poses match the original native skeleton; maximum sampled extent ratio 0.998 relative to standard geometry. Godot tangent generation legitimately splits a few imported vertices; both source and actual imported counts are tracked.
- The nine actual ETC2 mipmapped texture resources total 4,719,180 bytes (1,573,060 per species). Conservative all-texture RGBA8+mips equivalent is 37,748,724 bytes. This is not measured device residence, process memory or FPS. Actual imported close .scn sizes 518,656 / 488,451 / 510,362 bytes (geometry+rig+native clips).
- Actual Android platform exported resource PCK: 4,586,780 B regular baseline / 10,830,800 B baseline plus close art; incremental resource-pack cost 6,244,020 B. This is measured Android-targeted export package content, not a completed signed APK. Android SDK/template unavailable in this QA environment; final APK size and low-end physical performance remain unverified.
- Six actual matched 510x390 Cycles render frames in the published comparison gallery. First draft's overly long woodgrain-like markings were reduced to finer shorter fur and the roughness downsampling fixed; final draft reviewed. Higher-resolution side/head comparison is supplemental QA.

## Runtime boundary

These separate close art packs must load lazily for **at most a single selected nearby animal in explicit inspection / Detail mode**; never eagerly stage in memory or assign 8k triangles to every active animal. R0/R1 on ordinary animals remains unchanged. Actor-side selection and release implementation is a separate independently verified change; this art payload does not modify simulation, resource stock, NPC behavior, or runtime scripts. Physical Android 7 / 3GB phone performance must be measured before claiming target FPS.

See the source manifest for exact SHA256, source/pack paths, mesh IDs, texture bake metrics, native rig/clip identity, and imported budget. Authoring scripts use development-only Blender, NumPy, SciPy and Pillow, never Android runtime dependencies. Rebuild sequence: refine_close_animals.py in Blender with baseline repository path; bake_close_coats.py with baseline path; install_coat_materials.py in Blender; package_close_coats.py with baseline path. QA: verify_close_coat_binary.py, verify_close_coat_source.py, run_close_coat_qa.sh. Actual source GLBs, old mobile packs and standalone extracted map PNGs should not be duplicated in publication; textures are embedded in new GLBs and packed Blender sources.
