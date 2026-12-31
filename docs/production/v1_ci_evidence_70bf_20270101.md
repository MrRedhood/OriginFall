# Actual current V1 Android CI evidence — source 70bf32a

Verified current debug Android V1 [workflow 53026951046](https://github.com/MrRedhood/OriginFall/actions/runs/53026951046), exact runtime source `70bf32afa1d276c4bd5b7624097ec9a159d635eb`. Build and all four emulator jobs succeeded. No production release or physical-phone certification. The subsequently published 7efca20 is a documentation-only main descendant; runtime source is unchanged.

| Verified GitHub artifact | artifact ID | ZIP SHA256 |
|---|---:|---|
| Build reports | 18356641818 | 16cb0c2241bf0782a29a73c3347acac372d4bdc1554fbd1622be83937be16963 |
| API24 native x86_64 | 18356067787 | d004c11e9b01588faf45b199d902350e319af1890f004cbee8e4736d85e538aa |
| API30 native x86_64 | 18357341289 | dedf3f7cb21d9e14585fe3d699620f10e19bd1f53b710828685bcf8e0089e424 |
| API30 translated ARMv7 | 18355144806 | b9a08f098c33fcde2b4cf5ae9317e404283da98dbcb65cf068b47f83b5eaf84b |
| API35 translated ARM64 | 18357530645 | 3c2c941119fab882cfe5d203992e4617e8ec9596e6a98c406c5d2433080d0d33 |

Each small report ZIP was separately downloaded and its SHA256 recomputed to match GitHub metadata. Actual stage-manifest: 179 selected packs, 229,090,380 raw staged GLB bytes, 707 verified Git blobs. Actual Godot texture receipt: 464 ETC2 resources (463 embedded and one standalone terrain), 90,369,416 ctex disk bytes vs theoretical 652,766,472 RGBA8 mip-equivalent, 0 texture cap violations. Actual generated geometry and ETC2 imports, gameplay and all three ABI static export checks passed. No claim that ctex disk bytes equal device VRAM.

| Emulator lane | Actual startup probe elapsed ms | Snapshot PSS KiB | APK ABI / translation |
|---|---:|---:|---|
| API24 | 28,638 | 475,977 | x86_64 native emulator |
| API30 | 20,436 | 620,403 | x86_64 native emulator |
| API30 | 53,602 | 687,481 | ARMv7 translated |
| API35 | 46,174 | 911,667 | ARM64 translated |

All four actual runtime receipts `ok=true`, Android gl_compatibility, 30 settlers (10 male/20 female), 47 initial unlocked cards, 17 houses, zero forbidden visible cards, 25 detail chunks and 36 coarse 2km sectors (12km active window), 18,432 coarse triangles. Actual follow/stop/close and interactive whole-map initial/expanded/zoomed/panned/restored receipts present. These are x86-hosted SWANGLE emulators, not physical-device performance.

Separate API24 native x86 QA-only APK (3,079,132 KiB emulator device RAM) 15s samples:

| Requested speed | p95 process ms | p99 process ms | Actual calendar day advance | Peak draw calls | Reported VRAM bytes |
|---|---:|---:|---:|---:|---:|
| 1x | 113.396 | 139.769 | 1 | 349 | 38,078,072 |
| 8x | 138.961 | 365.150 | 4 | 349 | 38,129,350 |
| 120x | 149.720 | 318.882 | 4 | 336 | 38,359,896 |

QA observed peak polled PSS439,766 KiB; thermal unavailable. Software emulator process observations around 10.8–11.5Hz do NOT establish native physical FPS or literal accelerated-calendar multiplier. Target 35–60 FPS, prolonged thermal behavior and actual mobile battery/RAM remain unverified.

Actual separately signed debug APK SHA256 (reported in runtime receipt, not a released APK): x86_64 f27dc65ac2a4ea5d8a4c2b99bf9ec9c68b516154ad13c9f1c8d08c2f181577cf; ARMv7 7a9bd2969e2d162c01ad023d2d1f878a289690581f195903163699428de59c25; ARM64 1099fa4598f1d0eab72fe965f32f534c19b1e9bf626f3bca74f15e94449d77e2. No report ZIP size is mislabeled raw APK size. Coding fast job, host and integrated Android lanes also passed on 70bf; complete strict independent job was still running at review.

### 02:22 IST — full independent gate confirmed green

Run 53026951028 complete-independent job 164193720856 completed **SUCCESS**. Downloaded exact artifact 18358158787; source_label `70bf32afa1d276c4bd5b7624097ec9a159d635eb`, strict `status=pass`, **405/405 suites**, zero missing or unclassified scripts. Summary SHA256 `98de18774b6e975a0e7bdf8dc3e6b7971f7fe74d4dc18f423ca7e4ea87cce3a7`; archive ZIP SHA256 `5ec38525cceda3169acf6676c9d4379413ebc2e0bdb1d03b9b0023d2c945a6a2`. Sum of actual per-suite elapsed times 2,624.76 seconds (43.75 minutes, excluding independent project preparation/import). This completes all prior 70bf gates. Later d752a11 full strict gate started separately; do not transfer this green claim to newer source.
