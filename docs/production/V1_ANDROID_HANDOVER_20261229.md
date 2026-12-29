# OriginFall — V1 Android optimization handover

**Scope:** 29 December 2026, 21:26–22:30 IST development window. Replace the active globe with one seamless 1,000 × 1,000 km virtual world and optimize the existing art/gameplay for Android 7+ (API 24), GLES 3.0, 3 GB RAM targets. This is a substantially implemented V1 preview, not a certification of physical low-end phone FPS or completion of all city-building systems. The first-person idea remains on hold; no OriginAI repository changes.

## 1. New map and actual gameplay

- Finite square world of 1,000,000 km² (1,000,000 m per side), deterministic from seed, 100 × 100 coarse 10 km regions, integer absolute 128 m chunks and local-meter transforms. Camera position uses the exact region/chunk/local tuple. Existing entity save codecs are retained through a planar coordinate adapter; migrating every individual entity's persisted fields to the new tuple remains separate.
- 12 km default, 16 km hard ceiling, actual 8/12/16 km window selection. Near detail: up to 25 128 m chunks. Default coarse horizon: 36 2 km sectors (18,432 terrain triangles). Max: 64 coarse sectors (32,768 triangles). No full planet allocation. Tested origin shifting, deterministic terrain, edge clipping, map pan/zoom, exact campsite stock and coordinates after atomic save/load.
- 918 deterministic world assertions; 47 actual game-entry, 64 async/default/recovery, 20 final physical map/receipt assertions; 376 actual compact colony/placement checks. Actual headless host startup for seed 20261227: 5.071 s in final patched fixture. This is not physical device FPS.
- New default starts at campfire placement; confirm a valid spot and 30 actual residents arrive with one real initial shipment. Old sphere and native recovery code/assets remain intact; the isolated V1 menu does not offer modes whose archived art is missing. The old 1,851,593-byte reference atlas remains inert compatibility data in the V1 package, not loaded as the new map.

## 2. Asset roster and archive

| Metric | Result |
|---|---:|
| Original distinct primary visuals | 4,243 |
| Original juvenile age variants (nonprimary) | 32 |
| Core V1 primaries | 217 |
| Required natural support IDs | 313 |
| Additional animal lifecycle primaries / juvenile variants | 4 / 10 |
| Archived primary IDs / juvenile variants | 3,709 / 22 |
| Actual V1 construction definitions | 153 (151 authored visuals + 2 procedural routes) |
| Housing choices | 50 |
| Existing source asset files preserved | 7,596 |
| Complete split archive groups preserved | 119 |

The source archive is a verified indexed inventory and reversible materialization tool; isolated export staging excludes unused assets. Original files remain at checked paths so legacy modes and authoring references can be restored. No permanent source deletion, and no new primary 3D asset generation. Target ~150–250 **core** IDs is met; extra nature/lifecycle dependencies are retained for actual ecology and recipes, so it is not a claim that only 217 total source IDs are referenced. Shared GLB packages can still contain additional inactive mesh nodes. All 2,161 building visual records have catalog/bounds classification; unsupported buildings remain archived (not magically functional). 35 existing housing variants share validated archetype mechanics without duplicating costs or code.

## 3. Geometry and render optimization

| V1 selected models | Actual result |
|---|---|
| 26 human archetypes | R0 mean 7,922.3 → 2,099.6 triangles (max 2,100); R1 476–500; R2 139–140. Source 138 archetypes preserved. |
| 34 fauna presentations (including dependencies) | R2 148–149 triangles, original rig/UV/skin/clips retained. |
| 20 vehicles | R2 77–199 triangles; art prepared, vehicle transport AI not implemented by this batch. |
| 151 building exteriors | 148 standard bases exactly Y=0; 3 intentional below-grade foundations preserved. All 151 centered. |

Official Blender 4.3.2 reproduced all 26 citizen derivatives and 77 fauna/vehicle/building derivative packs byte-for-byte. Source art unchanged; generated V1 derivatives are reproducible in a separate build directory. Real male/female child/adult garment, hair and silhouette distinctions; age-appropriate clothed characters. No photoreal close-up claim.

Real Godot tests: citizen 180,819 V1 + 9,475 legacy assertions, 7,479 geometry/model import checks and 426,072 skinned vertex samples, 3,940 source checks, 1,504 actual fauna batch checks, 241 role checks, 48 tier policy, 31 actual camera/ecology integration. No failed assertions in those verified suites.

**Rendering:** 128 m MultiMesh buckets for completed static building shells, far structures, normal/far fauna, and far human crowd meshes; close animated R0 remains individual. Verified 48 actual identical shelter R1s → one bucket/one material surface, 13,440 triangles, exact picking and no separate completed-building meshes. Actual 30 human residents: 4 R0 +26 R1 =21,397 triangles, zoomed-out 30 R2 =4,200 triangles in six MultiMesh groups. Far beyond that uses a real 30-person summary marker. These are actual geometry and sector counts; “one material surface” does not assert measured GPU draw calls on a real phone.

## 4. Texture and APK size

| Measurement | Bytes |
|---|---:|
| Original assets/runtime (1,013 source files) | 1,187,101,837 |
| All 684 logical source GLBs | 1,155,334,360 |
| Selected 143 raw source GLBs | 246,879,352 |
| Selected geometry-optimized GLBs | 241,888,504 |
| Final selected textured GLBs | 194,156,948 |
| Selected embedded maps before → after | 103,675,777 → 55,974,253 |
| Actual 378 compressed ETC2 imports | 75,596,352 |
| Same complete texture/mip data as theoretical RGBA8 | 534,627,024 |
| Compact building cards, 3 × 1024² WebP | 1,851,892 |

83.19% fewer raw staged GLB bytes versus the full GLB source library, not a destructive repo reduction. 46.01% lower selected embedded image bytes. Actual all 378 ETC2 format, full mipmap and outer resolution checks passed, zero policy cap violations. All 684 source GLBs audited including split GLB reconstruct. 1,441 original embedded images identified, 53 exceeded 1024px. All V1 appropriate texture caps verified. The ctex byte count is compressed imported disk data, not live device VRAM. Android source/QA/archive/Blend/part/contact sheets/Python exclusions are checked statically.

### Patched signed debug preview artifacts

| ABI | APK bytes | SHA-256 |
|---|---:|---|
| arm64-v8a | 172,772,731 | eda6624103b0c19fb4b0d2a9e6b7146810ad017bd19ce8efafb06c466f3c28e5 |
| armeabi-v7a | 175,705,471 | c2b8f896e7492c7423a12c3e1ce9866b3cd74f3a9cdcbbb1de893ff106982766 |
| x86_64 | 174,722,421 | 630532d5a305d67bdd82c8fc56ea312e3617eb98b5b801c1949aca55fb609bac |

All statically verified signature, alignment, single ABI, min API 24, target 36, GLES 3.0, 143 pack paths, 24 icon atlases and 378 ETC2 paths. Built with official Godot 4.8 Android templates from 525 exact source blobs. Debug preview signing key is not a release signing key; do not uninstall an existing different-signed preview without backing up saves. Actual physical ARM hardware remains unverified.

## 5. Building UI and non-destructive growth

50 housing options, active 153-card catalog, actual horizontal browsing, era locks, exact preview and placement, existing finite materials/stages/material planning and paired save recovery; 970 actual compact catalog checks, 56 safe housing restyle checks, 376 colony/touch checks, 14 actual static building batch checks. All passed on actual imported V1 ETC2 assets. Fixed actual benchmark-button modal touch interception and restored seed/Start New above fold (327/327 existing full recovery menu checks).

Existing completed standard house can change to an exact same-role, same-archetype, same reserved-footprint variant without changing its building ID, occupants/capacity, condition, existing labor/material receipts or stocks. **No free upgrades/refunds**. Tier morphing that increases capacity, density upgrades, physical redevelopment/demolition materials salvage and partial refunds require additional transactional model work.

## 6. Background simulation and performance boundaries

Sparse integer region equation ledger implements explicit finite reserve-to-stock supply, demand/upkeep consumption, same-resource taxation, fractional seasonal modifiers, lossy decaying-throughput routes, explicit active/coarse ownership, bounded/resumable work and save cursor. 2,761 checks pass. Synthetic shared world 10,000 registered regions/50,000 population observations, one finite resource record per region, 365 simulated days: 41.194 s total host, p50/p95/p99 call 0.602/1.481/3.472 ms, worst call 154.536 ms under concurrent host work, snapshot 2,908,074 bytes. No population/resources created from nothing. This is a ledger stress scenario, **not individual autonomous AI**. Actual camp is registered as 30 real residents with no duplicate inventory; existing independent production/construction remains authoritative off-screen. Live multi-settlement regional trade, tax and demographic growth integration is incomplete.

Benchmark overlay: actual render FPS/counters, triangles, draw calls, static allocator and available VRAM counters, selected window, loaded chunks and background tick; unknown metrics N/A; 15s frame interval p50/p95/p99; disabled during modal interactions. Test 8,12,16 km on a real 3 GB Android phone; record CPU/thermal behavior, PSS and movement latency. Earlier host fine upload spikes show that minimum 35 FPS is **not certified**. Full off-window fidelity and extended memory plateau remain separate acceptance checks.

## 7. Android runtime and GitHub Actions

Actual corrected developer/recovery-stage preview [Actions run 52567440176](https://github.com/MrRedhood/OriginFall/actions/runs/52567440176): build and **all four runtime jobs passed**. The complete developer asset set differs from the compact V1 APK; these are actual new-map runtime checks, not proof of the compact APK's performance.

| Runtime | Elapsed ms | PSS KiB |
|---|---:|---:|
| API 24 x86_64 emulator | 26,649 | 249,475 |
| API 30 x86_64 emulator | 32,694 | 329,234 |
| API 30 ARMv7 translated emulator | 34,289 | 444,252 |
| API 35 ARM64 translated emulator | 44,509 | 631,957 |

The exact compact signed x86_64 APK installed and launched on the local 3 GB API24 software-rendered emulator, but its timed startup probe did not reach its success marker. No compact APK runtime pass is claimed for that environment. All three compact APKs passed static package checks; actual compact imported-art host gameplay tests passed.

Character model [Actions run 52566190772](https://github.com/MrRedhood/OriginFall/actions/runs/52566190772) passed. Compact V1 [run 52567593905](https://github.com/MrRedhood/OriginFall/actions/runs/52567593905) reproduced official Blender derivatives and checked ETC2; 5,461 host assertions across 11 suites passed before a missing test launch flag failed the next suite. Corrected flag committed to main at 10cc5ec4b13d81f5bdb4df6954a0ed65a8c8e079; [rerun 52568787017](https://github.com/MrRedhood/OriginFall/actions/runs/52568787017) was in progress at report preparation. [Coding](https://github.com/MrRedhood/OriginFall/actions/runs/52567593997) coding job passed, full independent job pending; [native host integration](https://github.com/MrRedhood/OriginFall/actions/runs/52567593856) and [integrated Android](https://github.com/MrRedhood/OriginFall/actions/runs/52567593881) in progress. No changes to OriginAI.

Final patched compact host streaming sweep: 40/40 checks, 10 transitions at 8/12/16km; 16/36/64 coarse chunks, maximum 89 resident chunks, 321 coarse evictions, unchanged camp population and stock. Measured Linux x86_64 headless process peak RSS 280,288 KiB (~273.7 MiB), wall 20.931 s, CPU user 15.069 s, system 1.642 s; engine static final 170.892 MB, peak 171.672 MB. Plants and animal records grew with exploration, so long-duration memory flatness and complete off-window aggregation remain unverified. Host measurements are not physical Android FPS/PSS.

## 8. Work boundary and next acceptance gates

The city-builder remains the project; first-person story game conversion is on hold. This one-hour V1 sprint ends at 22:30 IST on 29 December 2026. No follow-up development is scheduled. Already-submitted CI runs may finish independently. Remaining gates: final compact CI; actual 3 GB ARM device testing at 8/12/16km; sustained frame/thermal/memory measurements; full regional entity/economic authority plus migration into the coordinate tuple; complete safe density/tier/salvage/redevelopment transactions; archived asset activation only after validation. No production-ready or whole-game completion claim.
