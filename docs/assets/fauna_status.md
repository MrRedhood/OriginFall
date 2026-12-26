# OriginFall — Wildlife primary asset status
Only actual Blender source and runtime-validated primary assets count. A species profile still needs its other age/sex/health variants and game behavior integration.
| Status | Profile | Primary asset | Master triangles | Near mobile R0 | District R1 | Optional close HQ | Bones/clips |
|---|---|---|---:|---:|---:|---:|---|
| ✅ | FAU-000001 | Adult male African elephant | 226848 | 1388 | 398 | 7556 | 21 / 15 |
- [Master sculpt](../../assets/blender/fauna/African_Elephant_MASTER.blend), [rigged source](../../assets/blender/fauna/African_Elephant_RIGGED.blend), [mobile GLB](../../assets/runtime/fauna/African_Elephant_mobile.glb), [optional close detail GLB](../../assets/runtime/fauna/African_Elephant_HQ.glb).
- [Actual model comparison](../../assets/qa/african_elephant_contact.jpg), [actual pose test sheet](../../assets/qa/african_elephant_poses.jpg), [map icon](../../assets/runtime/map_icons/African_Elephant_map.png), [validation manifest](../../assets/qa/african_elephant_manifest.json).
- All 15 named clips imported and moved actual skeleton bones in Godot, 21 joints; normalized weights, zero degenerate triangles and exact triangle totals checked. Near R0 at normal city-camera scale; R1 only at small projected district size. Optional HQ separate from baseline file. Physical Android performance and gameplay behavior not measured.
- Adult female, juvenile, health and seasonal variants remain pending. Gameplay movement, terrain IK and collision later, once authorized.
