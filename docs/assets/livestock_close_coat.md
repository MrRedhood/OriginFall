# Optional detailed livestock inspection visuals

These are three **visual refinements of existing canonical adult models**, not new primary animals: PAN-000026 cattle/draft ox, PAN-000051 domestic sheep and PAN-000052 domestic goat. The existing regular R0/R1 packs remain byte-identical to the verified originals, including their textures, low tiers, exact IDs and native animation data. No animal population, habitat, age, biology, reproduction, or OriginAI authority changed. The close tier is an optional independently placeable standalone rig/mesh for selection inspection only.

## Original art and anatomy

- Cattle retains its warm chestnut/brown palette and pale long horns. The rounded lower-neck pouch is reshaped into a more integrated cattle dewlap; rib, shoulder, rump and broad muzzle contours are refined while hooves and horn dimensions are retained. Fine directional hide hair, subtle regional pigment, dark muzzle leather, pale keratin and the dark terminal tail tuft improve the close material.
- Sheep retains its cream/greige fleece and dark hooves. The neck/face and compact wedge muzzle distinguish it from a goat, with a broader barrel and softer connected contours. A finer continuous crimped fleece surface replaces exaggerated coarse baked speckles: no repeated fluffy sphere geometry or cartoon wool clumps. The short-haired face, ears and lower legs retain their distinct surface response.
- Goat retains the original warm russet/brown coat, original beard, small tail and swept pale horns. The shoulder, leaner abdomen and angular hindquarters are individually refined. Coarse directional guard hair, darker natural dorsal variation, lighter ventral tone and warm muzzle detail improve the close coat. Pale horn texture and existing dark eyes/hooves are explicitly preserved.

These models use original authored Blender geometry and textures on the exact existing authorized asset meshes. The art remains procedural strategy-game realism, not photographic scans or species-perfect biology. Inherited small native eye and nostril ornament components remain simplified at extreme macro close-up; the visible coat/anatomical refinements improve strategy-scale inspection without replacing the entire original animal head rig. The new close source is a separate packed editable .blend with the actual original native rig and editable actions. Existing standard game sources/packs are not replaced.

| Existing ID | Regular R0 triangles | R0C selected triangles | Imported close vertices | Exact regular R1 triangles |
|---|---:|---:|---:|---:|
| PAN-000026 | 1,249 | 7,494 | 5,388 | 276 |
| PAN-000051 | 1,470 | 8,360 | 5,362 | 416 |
| PAN-000052 | 1,472 | 8,360 | 5,612 | 371 |

Every R0C is a standalone one-surface skin, under the existing 8,500-triangle / 3 MiB source pack caps. The three original standard packs and all 15 native clips, 25 native bones, inverse bind matrices, local rest transforms and 1,125 exact native animation sample channels per species are retained. Sheep/goat close geometry uses modest bounded post-subdivision reduction, with original components and hoof contact retained.

## Mobile texture and resource budget

Each close model adds one original 1024² albedo, one 1024² tangent normal map and one 512² roughness map. Skin/fur/fleece detail is in compact texture maps, with no extra fur-strand geometry. Actual all-nine mipmapped ETC2 files total 4,719,180 bytes on disk; the conservative 16-byte/block texture equivalent is 9,437,424 bytes across all three. At runtime the existing design should allow only one eligible nearby selected adult optional close pack, not all close assets loaded for distant animals. The separate lazy runtime binding rows are in livestock_close_binding_additions.json; integrating those requires the existing exact presenter/staging allowlists and separate actual scene QA. This art payload does not alter those systems. The actual Android-target resource archive comparison adds 6,281,532 PCK bytes and 3,881,376 ZIP bytes for all three close variants, with all nine ETC2 entries verified in the ZIP. This measures resource packaging, not whole APK size or measured GPU/RAM residency. Actual phone FPS/GPU residency remain unverified.

## Source, QA and exact runtime binding
- assets/runtime/fauna/close/Cattle_close.glb, Sheep_close.glb, DomesticGoat_close.glb. The exact visible node suffix is _R0C.
- assets/blender/fauna/overrides/PAN-000026_CLOSE_COAT.blend, PAN-000051_CLOSE_COAT.blend, PAN-000052_CLOSE_COAT.blend.
- Reproducible generation and verification in assets/authoring/fauna/livestock_close_coat/; shared tested raster/noise and GLB binary helpers are reused from the existing wildlife close pipeline.
- livestock_close_coat_manifest.json records exact file SHA-256, original baseline SHA, actual triangle/vertex counts, textures, animation channels, source SHA and close bind errors.
- livestock_close_coat_qa.json and livestock_close_test_evidence.txt contain actual test results. The two matched render galleries show original vs selected close geometry in Blender, not concept art. No primary asset count increment.
- The atlas raster records a small number of shared/overlapping texels from existing seam topology or close simplification, especially goat (1,335 of 291,475 covered texels, less than 0.5%); no claim of perfect UV uniqueness. Actual matched head/side/threequarter renders are reviewed for visible artefacts. Native motion is preserved, not replaced with newly invented behavioural animations.
