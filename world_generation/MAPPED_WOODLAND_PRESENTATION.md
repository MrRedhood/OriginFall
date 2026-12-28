# Verified-source mapped woodland presentation

The local seeded/fixed mapped-native scene now draws a source-conditioned woodland rather than a small patch of generic props. Ordinary planar native cover and the independent planet keep their existing behavior.

## Source and presentation boundary

- Existing verified 200 m spherical-source relief worker now retains one additional byte per grid vertex (2,401 bytes). This records dry forest-biome eligibility (biome 1–3), named-forest membership flag, boreal flag, and whether the same exact actual sample vegetation pool allows four existing tree visuals. The worker uses the **same** source samples and source digest; no new geography queries, whole-planet retention, source receipt or save schema changes.
- A decorative tree slot is allowed only in an actual resident **native Forest** chunk and inside a conservative four-corner intersection of verified dry forest samples. Where compatible actual pool models exist, choose from birch/maple/pine/spruce according to the exact source mask; otherwise an actual dry Forest class may use a clearly representative broadleaf/conifer silhouette from the same original pack. Neither membership nor the presence of a visual denotes an individual living tree or guarantees a discoverable species. There is no actual forest biomass, stock, ecology, harvest, deposit, collision, building obstruction, water or path rule introduced by this view.
- Cosmetic positions deterministically use sphere source digest, actual native cell, bounded/permuted 12.5 m slots, jitter and existing relief height. An 18 m clear centre leaves native cell resident/site diagrams inspectable. Tree variants, size and rotation are presentation only. Stable identities persist across camera views and exact source revalidation; no independent simulation state is changed.

## Existing asset reuse

All tree meshes are extracted and triangle-checked from the same existing authorized `Fiber_Woodland_Flora_015.glb` (SHA256 `351f229eb37ec79cc60f91327994bfd423e6ce3ec8893a5b1cc86c5547314ea6`), with no new pack, Blender asset, texture or source art changes:

| Existing visual | R1 triangles | Original far R2 triangles |
|---|---:|---:|
| Birch PLT-000147 | 152 | 6 |
| Maple PLT-000149 | 196 | 6 |
| Pine PLT-000155 | 196 | 6 |
| Spruce PLT-000156 | 292 | 6 |

R2 is the existing authored crossed cutout/unlit mesh, not newly generated billboard art. Near view (camera ≤100 m) uses exact R1 and no unnecessary far trees; middle (≤350 m) uses gradually distributed R1 and original R2 without duplicate positions; broader view draws the original R2 silhouettes over the visible woodland rather than concentrating only around the centre. Trees remain art appropriate for strategy-scale viewing, not photorealistic individual specimens.

## Bounded placement and rendering

| Effective quality | Total instance cap | Triangle cap | R1 tree cap | Work units per service |
|---|---:|---:|---:|---:|
| Performance | 720 | 24,000 | 48 | 128 |
| Balanced | 1,800 | 100,000 | 240 | 192 |
| Detail | 3,200 | 160,000 | 360 | 256 |

Only mapped mode uses these new instance limits; original planar limits/logic are unchanged. The layout's actual triangles include local class-based grass/stone accents. Far candidates are round-robin across the actual visible eligible cells using a coprime source-seeded permutation, not a nearest-only fill. Centre/zoom/aspect are quantized into view bands, and stable idle frames perform no duplicate planning. Maximum 1,767 scanned cells, profile candidate-attempt ceiling, one bounded resumable cell/slot work slice per service call and the existing one MultiMesh upload per service call are enforced. Each quality uses the same prior native cover triangle ceiling, no additional pack beyond the existing bounded cache, no tree shadow pass. Existing conservative actual-geometry offscreen culling remains bounded to 128 checks/frame; no stateful climate, no additional native queries or new render pass.

While a same-quality view changes, old geometry is retained only if its entire prior observed chunk-class receipt remains resident. New source/world, changed quality or missing chunk classes clear stale geometry immediately. Planning is deferred during actual pending native work and while the regional map hides the local scene. Old and new layouts are not simultaneously rendered. Temporary work arrays are bounded by the maximum candidate/instance policy; at most 3,200 actual resident MultiMesh transforms (153,600 bytes of packed transform payload, plus bounded mesh/cache/job overhead), not a planet-scale forest allocation. These are data-size/work ceilings, not measured physical-phone RAM or FPS.

## Evidence

Actual verified source samples:
- Seed 42891: all 2,401 chart vertices are actual dry named-forest and exact compatible tree-pool samples. Woodland mask hex SHA256 `a5e4001ba8c4e9b902b6ad56338aa0e12bee45e7b89e8aedc340575cd82679dc`. Original native day-0 hash `ef014485076c9c3bdeece3ab139ac7b6e8290f656f1baa78e7bad97618f2a32b`.
- Seed −72931: all 2,401 chart vertices are actual dry named-forest and exact compatible tree-pool samples. Woodland mask hex SHA256 `5163621cff546d679b6eb50d93dabe4518513eed5f27fc9533792cf6ba6d56c7`. Original native day-0 hash `e387388085747bf6c04e1de4703cf30760760dad2133940f3a4ea4f4555cac07`.
- Actual generated source 42891 shows temperate compatible birch/maple; negative seed shows boreal compatible pine/spruce. No claim of a native forest harvest or full sphere simulation.

Verification fixtures:
- `character_qa/verify_native_mapped_woodland.gd`: independent actual positive/negative source samples, exact pool flags, every displayed tree's resident class/height/slot/mask provenance, original mesh/cutout checks, quality and view budgets, equivalent layout across fixed work budgets, actual save/revalidate/load hash, map and native-pending job deferral.
- `character_qa/render_mapped_woodland.gd`: actual Godot 4.8 GLES 3.2 Compatibility host rendering at 80, 300, 900 and 1,400 m; use `WOODLAND_RENDER`, optional `WOODLAND_SEED`, `WOODLAND_QUALITY`. Before/after actual same source and authoritative day-0 hash.
- `character_qa/profile_native_mapped_woodland.gd`: host-only planner setup/slice wall-clock distributions and exact per-call work ceilings. Host CPU contention affects wall-clock latency; no physical Android FPS claim.

Final verification: **189,269 / 189,269** dedicated actual mapped woodland assertions, including suspended cosmetic planning on map-hidden and pending-native-day states; native day-0 authority remains identical through map, camera, profile, inspection, and save/re-verify/load. Actual mapped regression and unchanged ordinary paths also passed: ordinary native cover 23,278, idle/culling 31, native surface 391, geographic relief 20,160, mapped surface 5,253 and actual generated physical-control/save navigation 18 checks. Total 238,400 successful assertions across those seven suites (the extra ordinary/mapped regressions exercised the resumable candidate before the final jitter/tier-specific refinement; final dedicated suite exercised that refinement). The mapped UI explicitly identifies these decorative tree silhouettes as not harvestable trees.

Actual host matched 1280×720 before/after seed 42891 Balanced:

| Orthographic size | Previous resident cover | Mapped woodland |
|---|---:|---:|
| 80 m | 489 instances / 84,092 tris | 274 / 47,340 |
| 300 m | 489 / 84,092 | 1,762 / 56,136 |
| 900 m | 489 / 84,092 | 1,762 / 16,080 |
| 1,400 m | 489 / 84,092 | 1,762 / 16,080 |

At broad view approximately 81% fewer cover triangles while representing the actual wooded source over the viewport rather than only the old central area. Negative actual seed −72931 Detail: 414/96,816 (80 m), 3,154/113,928 (300 m), 3,154/27,672 (900 m and 1,400 m), within the same profile cap. Peak positive-seed test cover instances low/balanced/high 708/1,762/3,154; peak triangles 16,024/56,136/87,976. Maximum candidate attempts observed 3,971. Actual cover uses one shared forest pack plus existing ground pack(s); the graphical scenes reported two resident packs.

Host-only profiling of the actual negative source with wide aspect, under concurrent development load, measured a maximum p95 per sampled planning slice of 5.496 ms (Performance), 5.967 ms (Balanced), 9.603 ms (Detail); worst observed slice 16.755 ms. These timings reflect host scheduler contention, not physical Android FPS. Work units per runtime slice are exact caps even when wall time varies. No unchecked performance assertion is made.
