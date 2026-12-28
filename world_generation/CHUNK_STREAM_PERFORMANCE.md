# Independent preview: bounded decoration and map publication
A reference-world profiling run isolated main-thread startup and a physical camera drag (seed 20261227, Performance profile, game speed paused for repeatability). The world has 25 local chunks; after the drag it replaces five chunks. This work changes presentation scheduling only.

## Implementation
1. The **existing** world generation worker prepares the detached 1000×500 CPU map image (same RGB8 bytes). Main thread joins the result and creates the texture, without repeating the 500,000-pixel color loop. No additional worker, whole-world render allocation, or map approximation. Both reference and generated/restored branches use the same path.
2. Ordinary imported static GLB natural packs expose their named Mesh resources via Godot's read-only SceneState. The pack cache no longer needs to instantiate/free large temporary MeshInstance3D hierarchies to find those meshes. Original mesh name selection and bounded caches remain; inherited, instanced, scripted, local-to-scene, duplicate-name or otherwise unsupported scenes retain the previous fallback. All 36 actually staged natural GLBs were checked, matching 1,692 exact Mesh resource objects and deterministic names/order.
3. First-time wind-variant duplication is separated from actual MultiMesh group publication. The ticket is retained with identical plant IDs/transforms until a subsequent frame uses the same cached variant. If a valid completed chunk is waiting while a cold visual operation happens, its optional upload may defer **one** frame; the next frame prioritizes it ahead of optional dirty-decoration work. Revision and visible-chunk checks still apply; no starvation and no wall-time-derived simulation policy.

## Observed baseline vs candidate
Host call-level instrumentation used the exact same reference seed/touch input, low detail and existing atlas. The graphical runs used **real Godot Compatibility OpenGL ES 3.2 Mesa llvmpipe** (CPU software rendering), not Android hardware. One before/after pair per mode is descriptive evidence, not a robust global benchmark. See `verification/overnight/chunk-stream-performance.json` for raw structured receipts and exact owner/identity hashes.

| Measurement | Headless baseline → candidate | Graphical GLES baseline → candidate |
|---|---:|---:|
| Foreground map CPU work | 125.1 → 0 ms | 151.1 → 0 ms |
| Worker map preparation (new) | 100.4 ms | 170.6 ms |
| Startup publication callback | 253.9 → 91.5 ms | 1051.5 → 116.1 ms |
| Startup max chunk callback | 15.2 → 18.5 ms | 142.1 → 11.6 ms |
| Pan max chunk callback | 13.2 → 5.1 ms | 12.8 → 4.2 ms |
| Pan max preview callback | 18.9 → 7.5 ms | 39.9 → 7.4 ms |
| Startup wall settle | 7.66 → 5.31 s | 20.94 → 15.70 s |
| Pan wall settle | 0.70 → 0.54 s | 9.70 → 3.79 s |

The graphical startup p95 **preview callback** worsened 21.9→70.8 ms in this pair; the baseline also included an unrelated 838.7 ms workshop/UI/scheduler outlier. Software renderer and shared-host scheduling vary significantly, so report the actual map CPU relocation, object-allocation reduction and bounded staging, not universal FPS/latency improvement. One cold botanical pack used 14.7 ms for legacy instance creation alone versus 0.78 ms for candidate index extraction. Exactly 3 headless and 9 graphical startup chunk publications deferred one frame in the observed profile; the strict final priority test saw 2 deferrals with max consecutive one.

All four profiling receipts settle 25/25 chunks with exactly 1,408 natural/rendered IDs initially and 1,416 after the drag. The corresponding natural and rendered ID hashes, atlas/environment, plants, ecology and production-stock hashes match exactly across before/after per phase. No resource, owner, life-cycle, calendar, terrain seam or flora LOD semantics changed.

## Automated verification
- `tests/verify_prepared_world_map.gd`: actual reference and generated worker preparation, exact map bytes, geography hashes and flora revisions.
- `tests/verify_natural_pack_mesh_index.gd`: all staged natural GLBs, exact resource object identities, nested fallback, source material preservation and cold/warm ticket retention.
- `tests/verify_chunk_stream_priority.gd`: real startup, touch pan across chunk boundary, exact independent visible IDs, actual cache bounds, map controls, stock/time conservation and no consecutive deferred frame.
- Existing terrain surface/geometry, flora LOD, failed ticket, decoration budget and asynchronous menu regression suites remain applicable.

Physical Android FPS, memory and thermal behavior are not verified by this host measurement. The Android runtime probe may report the cumulative `chunk_publish_deferrals` counter alongside its existing maximum chunk/decoration apply durations; all are observational only.
