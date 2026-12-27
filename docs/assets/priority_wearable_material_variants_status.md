# Priority wearable material variants — noncounted visual completion

This add-on provides two actual alternate materials on **already-checked original primary meshes**. It must not increment the unique primary total. Select the relevant named variant LOD rather than displaying it simultaneously with the base asset.

| Queue row | Requested concept | Existing primary | Variant node prefix | New primary count |
|---:|---|---|---|---:|
| 56 | Silk saree wearable | WEA-000055 Cotton saree | WEA-000055_SILK_ | 0 |
| 73 | Suede leather sheet | WEA-000071 Tanned leather sheet | WEA-000071_SUEDE_ | 0 |

- **Silk**: peacock-teal satin-weave original texture and continuous woven gold border, roughness 0.28, subtle metallic 0.08. Preserves the established saree drape and original border layout without remodelling.
- **Suede**: original warm-toned fine directional brushed/nap texture, roughness 0.95 and metallic 0. Preserves the established irregular cut-hide sheet. No scientific or physical material certification.

Actual Blender reopen verified 8 editable meshes (source masters and three LODs per variant), one packed 256² original RGB atlas. GLB has six separately named runtime LOD nodes, two PBR materials using one shared texture image, zero degenerate triangles; all six oriented coordinate-triangle hashes match the corresponding original checked GLB nodes exactly. Actual Godot 4.8 headless Compatibility import verified each mesh triangle count, 256×256 albedo texture and PBR roughness. Optional sheen extension is supplementary; standard texture and roughness verified after import. Texture decoded source and embedded pixels match exactly. The source packs were checked against their published Git blob SHAs.

This is visual material completion only; rig fit, dynamic drape, garment simulation, physical textile properties, integration, and physical Android FPS remain unverified. The distinct material variants are **not** new primary IDs.

## Files
- [Editable source](../../assets/blender/wearables/Priority_Wearable_Material_Variants.blend)
- [Runtime GLB](../../assets/runtime/wearables/Priority_Wearable_Material_Variants.glb)
- [Original weave/nap atlas](../../assets/textures/wearables/Wearable_Material_Variants_Atlas.png)
- [Physically lit rendered proof](../../assets/qa/priority_wearable_material_variants_contact.jpg)
- [Manifest](../../assets/qa/priority_wearable_material_variants_manifest.json)
- [Geometry and Godot QA](../../assets/qa/priority_wearable_material_variants_geometry.json)
- [Icon atlas](../../assets/icons/wearables/priority_wearable_material_variants_icons.png) + [metadata](../../assets/icons/wearables/priority_wearable_material_variants_icons.json)
- [Authoring script](../../assets/authoring/create_wearable_material_variants.py) and [validation script](../../assets/authoring/validate_material_variants.py)

To reproduce, run the original authoring script in Blender with the two published source packs and a destination folder as the three arguments following `--`; run the validator from that folder against the original two GLBs. Neither source pack is edited.
