# OriginFall — 3,001 primary asset review

Exact asset baseline: `18393d0f0a22c9d1b73ed7e62e10c7b6ab39cb46`, 3,001 distinct checked IDs. Latest run contributed 518 new art primaries. The 2,483 older records were reconciled by unique ID and existing evidence, not freshly reimported as part of this audit.

| New category | Primaries | Highest R0 tris | Highest R1 | Highest R2 |
|---|---:|---:|---:|---:|
| Buildings and farm modules | 91 | 2160 | 360 | 168 |
| Machinery and tools | 124 | 1932 | 868 | 620 |
| Wearables and clothing components | 83 | 1632 | 640 | 410 |
| Resources and mining sites | 82 | 1960 | 800 | 580 |
| Terrain | 5 | 2304 | 744 | 248 |
| Animals and birds | 23 | 1662 | 528 | 174 |
| Food visuals | 99 | 2004 | 492 | 212 |
| Transport equipment | 11 | 1560 | 464 | 284 |

All 518 new IDs matched per-pack Blender/Godot evidence. The source meshes stay offline, and only required named runtime nodes are instantiated. 28 R2 models exceed 300 triangles (mostly machinery/site modules and a few paired wearables); use indexed map icons or local HLOD instead of many concurrent far meshes. The total R0 catalog triangle count for these 518 is 414,299, above any single intended scene budget, so do not load all R0 assets concurrently. For selectively viewed alligator use the optional 7,312-triangle HQ tier only as needed; its low-tier close-up bake flecks remain documented. Indexed icons and shared materials avoid unnecessarily large texture residency. No physical 3 GB phone FPS/latency/PSS or integrated gameplay claims. Complete game performance requires a later APK and representative low-end device test.

[Machine-readable per-asset audit](priority_cumulative_asset_audit_3001.json).
