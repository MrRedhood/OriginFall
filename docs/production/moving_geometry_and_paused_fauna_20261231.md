# Active V1 moving geometry and paused-fauna render path

Audit scope: actual compact 1,500 km virtual city roles on commit 6fe72ffc10134f4068455087fba2449971a6cdaa. The available world roster is revisions 0–7 (96 actual life-stage visual identities; not all archived fauna). Pinned Blender 4.3.2 reproduced all 39 derived fauna pack digests using the actual 40 fauna source packs (one approved original unchanged pack), and all 26 citizen GLB derivatives and checked metadata. The source checkout was sparse; missing citizen originals were recovered from local Git blobs by exact paths, not by inventing geometry or deleting archives. The read-only `world_generation/tools/audit_v1_moving_geometry.py` consumes the existing approved geometry staging root and verifies binary geometry, triangle ceilings, source/derivative hashes and actual role coverage.

| Active role | Count | triangles min–max | aggregate |
| --- | ---: | ---: | ---: |
| Citizen R0 | 26 | 2,099–2,100 | 54,589 |
| Citizen R1 | 26 | 476–500 | 12,904 |
| Citizen R2 | 26 | 139–140 | 3,638 |
| Compact fauna R1 | 96 | 172–490 | 40,256 |
| Compact fauna R2 | 96 | 100–150 | 14,140 |
| Moving mature vegetation R1 | 293 | 8–300 | 56,207 |
| Approved geometric vegetation R2 | 100 | 36–192 | 13,367 |

All compact animal R1/R2 and all active citizen tiers have zero degenerate triangles, bad skin vertices or bad UV accessors. 34 fauna roles retain skinned R1/R2 and declared native clips; 62 are intentionally static compact roles. This is not a claim that all animals animate at close detail. Legacy close R0 animal originals (800–2,999 triangles, 22 degenerate triangles across 96 roles) are not used by the compact city, which uses animated R1 or static R1 and batched R2. The 193 mature vegetation models without approved geometric R2 already use their bounded R1 rather than unsafe flattened cards, with no R0 promotion in the compact city. All 945 authored growth-state mesh roles exist (8–324 triangles) in 29 actual source packs. No new visual identities or source/archived asset deletion.

Run after normal CI derivative preparation:
```sh
python world_generation/tools/audit_v1_moving_geometry.py --repo-root . --geometry-root /path/to/v1-geometry --report /path/to/moving-geometry.json
```

## CPU presentation optimization
The existing `LivingWorld._present` already skips redundant mesh writes. Its unchanged paused/day-advance presentation nevertheless recomputed interpolation and distance/LOD for every actor. A strictly read-only fast path now checks exact camera focus/zoom/content tier, publication ID, held track target and pose, and the actual presenter wrapper/token/near admission. Only a fully unchanged paused track skips that redundant calculation. Camera movement, zoom, detail-cap changes, external wrapper retirement, fresh publication and resume use the original full path. All authority, budgets, growth, animation state and persistence remain unchanged.

Paired local Godot 4.8 CPU benchmark: actual owned adapter fixture, 12 cattle + 12 hens, at the genuine 24-row visible cap, imported canonical R2 (3,552 triangles, two MultiMeshes, 32 instance capacity), alternating 10 rounds of 1,800 held-pose frame calls for old and new code. Baseline median 369,681 µs; candidate 251,819.5 µs; 31.88% less CPU presentation work (0.2054 → 0.1399 ms per call). This is an isolated host dummy-renderer CPU measurement, not a device FPS or total frame-time claim. Both trajectories had exact state hash `d7cd1746b65a593358da69d93ae066625296720832df1e554687f743cad8db41`, identical rendered tracks/positions, no repeated visual applications. Paired assertions 32/32. Original + extended actual imported V1 living fauna regression 48/48, including camera zoom/pan, changed LOD admission, token eviction, fresh publications, resume and busy-calendar held-pose reuse. Existing regression workflow uses the same staged V1 test.

To repeat a paired timing comparison, stage the checked R1/R2 cattle (`PAN-000026`) and hen (`PAN-000001`) derivatives in the V1 test project, reproduce the new crowded fixture in `verify_v1_living_fauna_lods.gd`, and compare the same repeated `_present(1.0/60)` loops against a temporary baseline `living_world.gd` from commit above. Alternate round order and compare actual state/pose hashes. No strict wall-clock timing threshold is used in CI.
