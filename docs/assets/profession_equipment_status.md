# Civilian profession equipment visual batch

This batch addresses all 36 named JOB-EQ queue references. **35 original independent primary visuals** (PMC-000221–PMC-000255) are distinct from all existing canonical profile IDs; JOB-EQ-035 reuses WEA-000151, Welding face shield, rather than creating a duplicate. No citizen, resource, recipe, job, building or device authority is introduced. These are reference or eventual inventory/exterior-prop models only; no interior building scenes are constructed and no equipment is usable or sufficient to grant a gameplay profession. No medical functions, diagnostic information, safety claims or real-world operation guidance are implied.

The exact manifest names each model and its own independent R0/R1 mesh in one of five small packs, local metre-scale bounds, triangle count, source SHA, runtime SHA, icon rectangle, queue ID, intended profession and facility reference. These latter references record the queue's intended association, not a verified operational job/station mapping. Existing face shield reuse records exact canonical packed roots with independently observed GLB. A standalone prop's authored placement origin is ground contact; future presenter must select one exact role, never instantiate the entire multi-object pack as a building or inventory item.

## Authoring and mobile budget

Original editable Blender 4.3 source with independently joined object per tier. R0 uses rounded manufactured edges, cable and strap curves, distinct case/pedestal/grip/screen/wood silhouettes and material differentiation. R1 simplifies detail and segmentation while retaining object identity. Materials use bounded metallic/roughness PBR parameters; no large bitmap texture overhead. These are game strategy-camera art models, not photorealistic product scans or certified engineering representations. The icon atlas consists of rendered actual R0 geometry. No new runtime prop placement logic was introduced. Reference profiles and icon pixels may be loaded lazily through the existing catalog; GLBs should not all be loaded on Android. The isolated test imports every exact authored tier; physical Android 7 / 3 GB FPS remains unverified.

## Developer verification

- Existing completed registry, 4,097 profile records (including 32 age variants), and 1,904 exact historical nonbuilding visual-index rows audited; no new ID overlap and no other exact requested title/synonym identified. Face shield reuse source GLB inspected (R0/R1/R2 roots present).
- 2,495 binary assertions: 35 independent models, 70 different tier meshes, grounded identity transforms, actual triangle counts and finite material geometry, unique icon pixels.
- 491 Blender assertions: saved source reopened, 70 source meshes, triangle/ground/material ID contract.
- 1,338 Godot 4.8 assertions: actual imported GLBs, independent mesh extraction, exact triangles, local ground, real profile and search index, unique icon pixels, existing reuse.
- Additive catalog merge tested twice: preserves 206 old PMC rows, 370 old icons, 18 old icon packs, and existing age-variant count, second application adds zero.
- Actual contact sheet inspected; corrected ground-origin alignment and cable shapes before final verification.
- Total 4,324 assertions. No physical-device or whole-game performance evidence is implied.

## Integration

The checked developer artifacts are in assets/runtime/machinery/Profession_Equipment_01.glb through _05.glb, assets/blender/machinery/Profession_Equipment.blend, assets/icons/machinery/profession_equipment_icons.png, and the manifest. See profession_equipment_profile_additions.json and profession_equipment_icon_additions.json for additive catalog entries. The authoring helper apply_profession_prop_profiles.py <repository-root> validates existing ID conflicts, adds exact profiles and icon bindings, and rebuilds the existing search index. Root review must update completed/new asset tracking and primary count exactly once, marking welding mask as existing reuse rather than a new primary. Do not add new GLB packs to Android startup/loading or place interiors for these references. An on-demand exact model presenter can later stage this known bounded data if explicitly needed.
