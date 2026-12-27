# OriginFall — overnight development overview (28 December 2026)

**Verified runtime source:** [private main, Core21](https://github.com/MrRedhood/OriginFall/commit/b8d58a9869c7eee74eb66289966b12f1f43f7a25), Godot 4.8. This is an independently playable development preview, not a finished civilization game or a release-ready Android performance guarantee. OriginAI was not modified or integrated.

## Delivered

| Area | Verified result |
|---|---:|
| Unique checked primary art assets | 4,050 (104 new this session, from 3,946) |
| Building/site primary visuals | 2,146 |
| Other primary visuals | 1,904 |
| Dedicated young-animal variants, counted separately | 32 |
| Browseable asset/age profiles | 4,082 |
| Source-specific profiles improved this session | 1,285 |
| Canonical resource types | 2,368 |
| Authored, tested abstract recipes | 464 across 11 eras |
| Actual construction definitions / terrestrial station types | 95 / 73 |
| Mobile-selected 3D packs | 178 |

Counts are unique canonical IDs, not inflated by LODs, clips, icons, mesh roles or duplicate items. Existing animals were refined for silhouette, realistic anatomy, skin and motion preservation; all 156 base fauna art bindings and 32 dedicated age variants have tested supported motions and explicit fallbacks. New civilian stock, modern/future support visuals and buildings are exterior-only. Blender originals and Godot-ready LODs remain separate from the selective mobile runtime. Detailed does not mean photorealistic; not every art entry has a simulation or construction action.

### World and independent simulation

- A fictional sphere with exactly **10 trillion km²** surface area, one local unit = one metre. Three registered ocean areas: 500 billion, 700 billion and 1.3 trillion km²; 7.5 trillion km² non-ocean territory includes inland lakes. Terrain streams locally rather than allocating the entire planet. This is geometric scale, not simulated realistic planetary gravity.
- Actual procedural registry: 24,836 named geographic features (3 oceans, 325 mountains, 653 rivers, 884 lakes, 5,683 forests, 7,894 deposits, 3,452 caves, 5,942 rock formations). Seed-dependent world layout, geographic locator, terrain and habitat filters; no extractor stock granted from merely browsing. Extra independent Core18 developer QA: 10 signed seeds, 392,127 seed/habitat assertions and 5,208,895 geography/feature consistency assertions, all passed. This is sampled deterministic verification, not a scientific climate/geology model.
- New worlds use immutable flora revision2 with four further exact mapped woodland timber types, while old reference/revision0 and published revision1 worlds retain identical identity/generation contracts and progressed saves. 62 potential terrestrial flora archetypes, 29 with conditionally actionable mappings (35 current mapped actions, two later-era locked routes). Plant and wildlife catalog artwork is broader than actual spawn coverage. Cultivated crop art does not imply playable planting or cultivation.
- In-game clock drives growth, finite resource renewal, seasonal canopy and plant animation, weather, movement, feeding, survival, finite animal population/offspring and mother-linked eligible juvenile care; actual aquatic motion and species/habitat constraints. Growth is measured in simulated time, not real months. Playable wildlife/plant systems are bounded approximations, not exhaustive real-world biology or a simulated population for every hectare.
- Actual finite owned materials, extraction and weather-dependent rainwater, renewable source pools, staged construction with site assessment and rotation, real finite consumption/time/labor, station dependencies and recipe guide. Ordinary Stone Age player routes verified without fixture grants: hearth, yard, reed thatch, bamboo, wood splitting and four newly reachable woodland log routes. Of 84 Stone Age catalog recipes, 23 fall inside the optimistic static dependency closure; this is not a guarantee of local stock, prerequisite fulfillment or universal accessibility. Remaining catalog recipes and stations need operational support; do not present the entire 464 as playable today.
- Real menu, new/reference world, save/load with safe recovery, touch pan/pinch/tap, geographic map, bounded searchable guide, asset profile and exact resource/recipe/availability details, construction blueprint controls and compact responsive HUD. Read-only building/living/production presentation providers expose bounded stable records; local simulation retains ownership. Future OriginAI integration can attach through that explicit boundary under separate authorization, not as a second resource or population authority.

### Correctness fixes and tests

Three reproduced malformed-save integrity bugs fixed and separately tested:
1. Invalid fabricated hot animal resident identity, including nonexistent native admission slot, could pass checksum-valid restoration. Restored identity provenance now checked (20/20).
2. Falsely backdated loose-material receipt duplicated available renewable stock, although final stock was balanced. Capacity-clipped chronological validation now rejects it (20/20).
3. Falsely invented same-day mature plant generation allowed duplicate whole-tree harvesting. Conservative elapsed seed/growth validation now rejects both duplicate receipt and prematurely standing-generation representations; real day2585 regrowth and partial day restore still work (29/29).

Final exact Core21 host proof: **111/111 strict suites passed**, 48 core and 63 actual host scene suites, fresh Godot import49.949s, tests647.102s. All 112 raw import/test log sizes and SHA-256 values checked, no missing/unclassified suite. Exact input file manifest2812 entries incl external QA, SHA-256 `1bead3fe7fca6538a05aa7dcb6c8779910a93eec84d6d9ba8644e6919db99cf0`. Prior isolated source manifests all exactly preserved, no catalog/save-format change in the last three narrow fixes. Earlier 365-day actual scenario retains deterministic prior state hashes under budget1/64 and three midyear reloads. Full evidence: [strict report](../../world_generation/verification/overnight/core21_full_regression.json), [input manifest](../../world_generation/verification/overnight/core21_full_inputs.json), [extra seed QA](../../world_generation/verification/overnight/core18_seed_fidelity/README.md), [full chronological ledger](overnight_20261228.md).

## Android build and observed performance

Final Core21 signed **debug preview** APKs built and statically verified directly against 349 matched Git source blobs, API24 (Android 7) minimum, GLES3, 178 selected packs, 17 verified icon atlases, 512 actual ETC2 compressed textures and v2/v3 signatures. Each APK includes only its designated native ABI. Fresh import112.257s, ETC2 reimport11.187s, actual compressed texture bytes211,630,232. [Exact Core21 Android build evidence](evidence/android-core21-b8d58a98/README.md).

| ABI | APK bytes | SHA-256 | Evidence |
|---|---:|---|---|
| arm64-v8a | 317,968,954 | `10d2a1772fc7de790c68bc4f08a7adb61f900d6fa82e1ab264429bcca29931f5` | Export/static checks pass |
| armeabi-v7a | 320,901,694 | `a80ff122ca2c7f6c91f72d479fc38106e480bfd752df8a655b614ee2bec1c2f5` | Export/static checks pass |
| x86_64 | Not built for Core21 | — | Explicitly skipped: 781 MiB free, below 1,024 MiB build safety floor |

Actual latest Linux host menu/world/Home smoke passed in 7.184s, peak child RSS303,872 KiB; 25/25 chunks, 1,152 plants, 40 animal entities / 8 visibly rendered, zero pending/missing packs. This is **Linux host**, not actual Android GPU performance. Current Core21 Android runtime execution is not verified.

The earlier immutable Core17 x86_64 APK did actually run on Android API24, software TCG/SwiftShader, 3GB emulated memory. Its unchanged 180-second full-readiness gate failed (114 pending decoration groups; no steady frame sample). Late menu, guide and construction-status UI interaction succeeded, no Godot/shader errors, but only 2.2 process intervals/sec during streaming. This is a failed older software-emulated performance gate, not a passing Core21 or physical ARM measurement. See [Core17 evidence](evidence/android-core17-37bf5a59/README.md).

### Remaining priorities

- Run the latest APK on actual Android ARM hardware, including a 3 GB device; measure sustained frame pacing, memory, thermal effects and long-duration stability. **35–60 FPS is the target, not a verified result.**
- Expand genuine usable asset bindings and resource/recipe/building operation paths, cultivated crops, robust complete ecosystem breadth and later eras. Continue biome-faithful visuals; no claim every catalog entry is individually playable or realistic.
- Integrate OriginAI through a tested authoritative bridge only when separately approved. Human autonomy, full civilization progression, politics, diplomacy and all-era economies are not delivered by this independent preview.
- Resolve hosted workflow failures and production release signing separately. No green GitHub CI, public release, or physical-device acceptance is asserted by the successful local host/static checks.

