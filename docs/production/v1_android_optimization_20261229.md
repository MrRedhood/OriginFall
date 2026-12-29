# OriginFall V1 Android optimization — acceptance ledger

Scope requested 29 December 2026: 1,000 × 1,000 km virtual world first, then V1 roster/archive, geometry and LOD, textures/export, batching and growth. Prior spherical world sources and saves are preserved; no new primary models are created during triage. Target Android 7 / 3 GB; physical phone performance is not established by host tests. All actual new developments target OriginFall main, not OriginAI.

## Baseline

Initial main inspected: `fd578ad6116e1deff3721c3e2a64d5ede4eb6167`.
- 4,243 primary visual IDs; 32 previously authored juvenile variants are additional age representations, not new species.
- 95 base construction definitions, 3 civic definitions, plus 15 campus, 2 procedural paths, 2 early workplaces and 1 river workplace = 118 current gameplay definitions; preserve all actual systems and legacy saves.
- Exact source audit of 683 direct runtime GLBs and one verified split GLB: 684 packs, 1,155,334,360 GLB bytes, 1,441 embedded images totaling 469,991,266 bytes; 53 images exceed 1024 pixels on an edge and 466 exceed their proposed class cap.
- Raw source repository size is not APK size, VRAM, PSS, or live memory. No absolute physical-phone FPS claim.

## Verification rules

- Retain exact source files and stable IDs. Quarantine via isolated allowlisted export and recoverable archive inventory; never silently delete raw sources or original imported pack nodes. Count primary assets separately from LOD meshes, juvenile variants, previews, and supporting dependencies.
- Authoritative gameplay definitions retain existing costs, capacities, labor, rules, IDs, and saved references. A visual variant may share verified archetype mechanics only when its role and footprint are justified. Unsupported visuals are explicitly catalogued/archived, not made into fake functional buildings.
- V1 character budgets R0 ≤ 2,200, R1 ≤ 650, R2 ≤ 150 actual triangles; validate actual meshes, weights, UVs, retained clips, and age/sex silhouettes. Existing authoritative identity and original unmodified source files remain.
- Vehicles R2 ≤ 200; animals R2 ≤ 150 with original rig preserved. Ground pivots normalized only where geometry and foundation intent are verified.
- Compatibility renderer uses staged ETC2 VRAM compression and mipmaps on appropriate 3D maps. Texture source caps differ by class; preserve alpha, normal and PBR data. Measure extracted and imported image bytes, and actual staged APK separately.
- Seamless square world uses sparse integer macro coordinates, bounded 8/12/16 km render windows and local render transforms. Keep world time independent of camera. No globe allocation. Legacy sphere stays recoverable; do not pretend native planar mode or legacy globe shares the new 1M m square authority.

## Sparse regional equation layer: host verification

`game/scripts/virtual_region_state.gd` implements explicit finite reserve→stock production, demand/upkeep consumption, same-resource tax transfers, deterministic fixed-point seasonal factors, capacity-decaying lossy route transfers, exclusive coarse/active ownership, bounded incremental work, and exact resumption of partial-day cursors. Untouched regions remain absent; no invented inhabitants or resource balances. It does not invent human births or duplicate the existing independent/native production authority. Current gameplay-specific regional ownership, production rate, tax, and demographic integration must be tested separately; synthetic ledger benchmarks are not evidence of full civilization simulation.

Actual Godot 4.8 host QA: 2,761 assertions passed (daily conservation, one-unit cursor save/resume, signed seed, malformed save rejection, active handoff, viewport-independent simulation and benchmark overlay checks).

Synthetic shared-world region workload: one real finite stock record per region and five explicitly registered population-count observations; 365 simulated days, work budget 128 per call. This tests equation ledger throughput, not individual AI or demographic reproduction. Current detailed measurement (host, graphics headless, concurrent development processes):

| Regions | Observed population | Calls | Simulation | p50 / p95 / p99 call | Maximum call | Snapshot bytes | Engine static peak |
|---:|---:|---:|---:|---:|---:|---:|---:|
|100|500|571|0.260 s|0.414 / 0.700 / 1.011 ms|2.867 ms|29,064|49,452,862 B|
|1,000|5,000|5,704|4.268 s|0.647 / 1.107 / 3.571 ms|35.352 ms|289,974|64,573,074 B|
|10,000|50,000|57,032|41.194 s|0.602 / 1.481 / 3.472 ms|154.536 ms|2,908,074|236,893,274 B|

All three saved and restored with matching deterministic hashes and exact conservation. Largest state hash: `44c4ddc954db53e378dbf19afab2dd44e9320e6d76db757f1f3e66fa49374442`. Host max intervals show scheduling spikes; this is not a 35 FPS guarantee. Engine allocator peak is not process PSS/RSS.

## Static batching: host verification

`virtual_multimesh_buckets.gd` uses real Godot MultiMeshInstance3D nodes, keyed by exact pack/node/mesh/material and 128 m local sectors, exact custom AABB, bounded group/triangle/instance guards, no GPU upload for unchanged instances, and explicit eviction. 16/16 focused checks pass (500 identical static box fixtures, one surface-group submission, 6,000 triangles).

The actual `building_presenter.gd` batches completed, healthy authored shells; planned/under-construction/repairing/damaged geometry, unique path surfaces, and campus beacons retain individual presentation. Existing picking uses copied bounds and transforms. Actual imported `Primitive_Shelters_001.glb` test: 48 R1 buildings → one MultiMesh sector and one material surface, 13,440 triangles, zero separate completed-building MeshInstance nodes, exact picking/legacy snapshot equivalence, correct near/far LOD transition and eviction. 14/14 new tests and 46/46 existing building-view boundary checks pass. Draw-call reduction on a physical GPU, broader citizen/animal/vehicle batch integration, and planned city workloads still require verification.

## On-device benchmark checklist (8, 12, 16 km)

1. Use an actual ARM device with Android 7 or later and about 3 GB RAM; record model, Android version, ABI, build commit, and chosen graphics quality. Do not infer physical hardware from an emulator.
2. Start a new virtual world with fixed seed; place the camp, repeat the same camera pan/zoom route and build/placement actions at 8, 12, then 16 km. Use the overlay's window control (or build setting / command-line flag). Run a 15-second sample for each window after streaming settles; separately sample an active long-distance pan.
3. Copy reports: FPS, frame interval p50/p95/p99, actual submitted draw calls and primitives, known triangle counters, static allocator bytes, reported VRAM (unavailable is not zero), loaded detail/coarse chunks, origin shifts, background tick and backlog. Record OS process PSS/RSS and thermal/battery effects separately using device tools.
4. Repeat a long pan/rebase to edges, return to camp, confirm same buildings/resources/identities/progress, and save/reopen without duplicated inventory or new stock. Monitor memory plateau after at least 5 minutes; note any loading stalls, jank, missing materials, or Android process kills.
5. Accept minimum 35 FPS only when measured on target phone during representative gameplay; aim for 60 where supported. Reduce window/budget automatically only through explicit reproducible configuration, never silently change simulation time or authority.

The actual wider construction overview query uses the existing occupation buckets, 15 km bounded broad query/256 marker cap (exact selected-square clipping), and does not alter the 420 m detailed shell budget. The V1-only marker layer renders real placed structure statuses through batched billboards within the selected square, not invented cities. 35/35 host checks on actual virtual-world construction placement, 8/12/16 km clipping, deterministic nearest query, rebase, and unchanged construction/stock snapshots passed.


## V1 roster, geometry and Android stage results (verified candidate)

- 217 primary core visual IDs, plus 313 natural primary dependencies, four animal lifecycle primaries and ten juvenile age variants. 153 actual gameplay building definitions (151 authored visuals, two surveyed procedural paths), 50 housing cards. Archive inventory covers all 4,243 primary IDs, 32 age variants, 7,596 source asset files and 119 verified split groups. 3,709 primary IDs and 22 extra age variants remain cold. Original paths/binaries preserved; isolated V1 export is the quarantine boundary, not a destructive repository move.
- Exact runtime source inventory: 1,013 files / 1,187,101,837 bytes. The 143 selected GLB source packs total 246,879,352 bytes; verified geometry derivatives 241,888,504 bytes; final texture-filtered raw GLB stage 194,156,948 bytes. 377 embedded images, 55,974,253 encoded bytes, zero policy-cap violations. Actual 378 ETC2 compressed imports (including terrain), 75,596,352 bytes, zero format/mipmap/size failures. This is staged content and compressed import disk size, not measured resident device VRAM.
- Citizen R0 mean 2,099.6 (26 archetypes; max 2,100); R1 mean 496.3, R2 mean 139.9. Full official Blender 4.3.2 replay reproduced every GLB hash; 180,819 V1 import/render/skin checks and 9,475 existing legacy checks passed. Actual 30-resident fixture: 4 close +26 normal ~21,399 triangles; 30 R2 instances ~4,200 triangles with zero individual meshes. Visual differentiation via practical garments, hair and silhouette; children age-appropriate.
- 34 selected fauna/lifecycle +20 vehicle R2s pass actual triangle/rig validation; 148–149 fauna triangles and 77–199 vehicle triangles. 151 building exteriors audited, all 148 standard models exact ground base/center, three documented foundations retain their intended subgrade. 7,479 actual model-import/pose checks, 426,072 skinned vertex samples, 241 fauna role checks, 1,504 actual MultiMesh structural checks, 48 camera policy checks; official full 77 derivative-pack hashes reproduced. Original sources remain immutable.
- Compact build cards: 153 actual cards (151 authored building renders, one road reference render, one path symbol) in three 1024² WebP pages, 1,851,892 bytes versus 5,405,776 bytes in 33 legacy pages. Actual compact ETC2-stage build catalog 970/970 and safe same-archetype housing appearance 56/56 passed. Stable building ID, occupancy, consumed material receipts and condition preserved, with no refund or free capacity. True tier/density upgrades and physical redevelopment with salvage are not complete.
- Legacy source globe remains recoverable; current isolated V1 APK retains an inert 1,851,593-byte old reference atlas for compatibility. It is not loaded as the V1 active world or accessible via the V1 menu. Native OriginAI modes remain separate.

Exact combined source tree `07dd1317216aa5e67438000c7d4531b050ba62ea` published on main as gameplay commit `9abe12a48a002995abf9f27a533c1739f4a833f8`. Isolated local build candidate `628089763d78124433c448b177be72bdb8bc1ad1` has the byte-identical tree; all 525 staged source blobs were verified. Exact compact Godot stage passed 47 game-entry, 64 async/default/recovery, 16 actual responsive map gestures, 970 build catalog, 56 housing appearance, 376 colony placement and menu, 14 building batching, and 31 fauna camera-tier assertions. All 378 actual ETC2 resources loaded with expected format/full mip chains. The test-only follow-up checks the valid compact "Map" caption and exact "World map" metadata without changing runtime code. Host 25 fine + 36 coarse terrain chunks, observed near/crowd triangles 21,397/4,200 for 30 citizens. Physical Android device FPS remains unverified. See the machine-readable final host summary.
