# Priority terrain visuals — Batch 001

Created from the active `New OriginFall assets.md` list and checked against the 2,483 prior completed primary IDs. No duplicate new primary; WTR-000047 is reused for the floodplain embankment request.

| Status | Primary ID | Asset | R0 / R1 / R2 triangles |
|---|---|---|---|
| ✅ | TRN-000001 | Watershed outlet and stream junction | 2048 / 512 / 128 |
| ✅ | TRN-000002 | Coastal tidal inlet | 2048 / 512 / 128 |
| ✅ | TRN-000003 | Terraced hillside field | 2048 / 512 / 128 |

Each is a separately addressable 48 × 48 metre terrain visual with an editable 10,368 triangle master, consistent sampling at shared LOD coordinates, one opaque vertex-color material and zero texture residency. Water color is a representational visual; no volume, flow or flood logic. Distinct terrain-type boundaries need transition geometry; collision/navigation and integration are deferred. Actual Blender 4.3.2 reopen: 12 source meshes; GLB validation: 9 unique runtime meshes, zero degenerate triangles; actual Godot 4.8 Compatibility headless import: 9/9 meshes, exact triangle counts, nonempty vertex colors. Visual contact sheet inspected. Physical low-end Android FPS remains unmeasured.

[Blender source](../../assets/blender/terrain/Priority_Terrain_001.blend) · [GLB](../../assets/runtime/terrain/Priority_Terrain_001.glb) · [Contact sheet](../../assets/qa/priority_terrain_001_contact.jpg) · [Geometry checks](../../assets/qa/priority_terrain_001_geometry.json) · [Manifest](../../assets/qa/priority_terrain_001_manifest.json) · [Authoring](../../assets/authoring/priority_terrain_001.py) · [Validator](../../assets/authoring/validate_priority_terrain.py).
