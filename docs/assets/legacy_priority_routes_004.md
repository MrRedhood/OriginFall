# Legacy priority exterior roads, transit and crossing modules 004

13 useful world-space route art modules (12 independent primary visuals plus one non-counted packed-earth road alternate) drawn from actual old INF definitions, added to wave-2 new queue before production. Preserved canonical INF IDs. Actual Blender 52 editable source meshes reopened, 39 unique GLB runtime LOD geometry meshes, zero degenerate triangles; actual Godot 4.8 exact indexed imports and vertex colors. One baked vertex palette, no textures, indexed icon atlas and real contact sheet inspected. Includes distinct historic cart/stone/brick/gravel/desert road appearances, mountain switchback, rail/crossing and canal shore visual modules. Use R1/HLOD baseline for long repeated routes to avoid overloading Android; no seamless edge blending, real structural engineering, track/lock operation, route topology, game integration or physical FPS claim.

| Primary | Asset | R0/R1/R2 |
|---|---|---|
| INF-000005 (alternate of BLD-000038) | Packed-earth cart road | 800/288/72 |
| INF-000006 | Gravel farm lane | 1056/368/72 |
| INF-000007 | Cobblestone town road | 1632/492/156 |
| INF-000008 | Mountain switchback road | 814/302/86 |
| INF-000009 | Desert caravan track | 832/320/104 |
| INF-000012 | Brick urban street | 1572/324/108 |
| INF-000013 | Macadam regional road | 896/288/72 |
| INF-000015 | Concrete arterial road | 144/120/96 |
| INF-000038 | Steam railway line | 232/136/88 |
| INF-000039 | Rail passing loop | 384/228/180 |
| INF-000055 | Canoe beach | 824/312/96 |
| INF-000064 | Canal lock | 264/168/120 |
| INF-000078 | Taxiway | 168/96/72 |

- [Legacy_Routes_004.blend](../../assets/blender/transport/Legacy_Routes_004.blend)
- [Legacy_Routes_004.glb](../../assets/runtime/transport/Legacy_Routes_004.glb)
- [legacy_routes_004_contact.jpg](../../assets/qa/legacy_routes_004_contact.jpg)
- [legacy_routes_004_geometry.json](../../assets/qa/legacy_routes_004_geometry.json)
- [legacy_routes_004_manifest.json](../../assets/qa/legacy_routes_004_manifest.json)
- [legacy_routes_004_godot_verify.log](../../assets/qa/legacy_routes_004_godot_verify.log)
- [legacy_routes_004.py](../../assets/authoring/legacy_routes_004.py)
- [validate_legacy_routes_004.py](../../assets/authoring/validate_legacy_routes_004.py)
- [legacy_routes_004_import.gd](../../assets/qa/legacy_routes_004_import.gd)
- [legacy_routes_004.png](../../assets/icons/transport/legacy_routes_004.png)
- [legacy_routes_004_index.json](../../assets/icons/transport/legacy_routes_004_index.json)

**Final reconciliation:** BLD-000038 already covers a 100 m dirt road with ruts. INF-000005's 12 m terrain strip is a checked optional modular alternative, not another primary. Old SHARED_VISUAL WTR-000084 has the paired gate shape only: INF-000064 adds the complete exterior basin with distinct geometry. Other prior host/composite rows now have concrete role-specific independent road/terrain/rail modules, still requiring game route connections.
