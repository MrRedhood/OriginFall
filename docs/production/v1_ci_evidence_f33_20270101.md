# Compact Android V1 export evidence — efed268

Exact source `efed268de6fc0e0cf3205d9f8dd06f870e416f4c` (same gameplay tree as f33aa543, with the V1-only sparse workflow checkout correction), [V1 Android run 53049749174](https://github.com/MrRedhood/OriginFall/actions/runs/53049749174). The build completed successfully. The compact gameplay/geometry/import/export/static checks are verified here, independently of the four actual-device-emulator runtime jobs.

- 179 preselected runtime GLB packs, 229,090,380 raw staged bytes; compared to 290,562,312 original selected raw bytes, a 61,471,932-byte reduction in this V1 stage. 717 verified Git blobs, 426 runtime source entries, no developer-only extra GLB allowance used. No originals deleted; stage derivative copies are different by design.
- 464 actual compressed ETC2 textures with full mip chains, 90,369,416 ctex disk bytes vs theoretical 652,766,472 RGBA8-equivalent bytes; **zero V1 texture class cap violations**. Theoretical/disk values are not measured resident GPU VRAM.
- 26 active citizen archetypes, 78 verified R0/R1/R2 tiers. R0 2,099–2,100 triangles (mean 2,099.58 versus 7,922.31 original selected mean), R1 476–500, R2 139–140. Selected citizen bytes 15,433,444→9,727,384. Original high-detail models preserved. Not a claim that all 138 historical citizen models are admitted or optimized.
- Catalog wire 2,366 exact records and 75 receipt checks; V1 861 operational and 1,505 reference-only. Core verification 1,786 checks: 7,605 source files and 119 split groups preserved. Actual compact Reserve Depot 55/55 with paid day192 delivery and Glass Workshop 90/90 with paid day149 production of four panes, exact V1 alternate-save fingerprint acceptance 42/42.
- The previously failing orchard resource guide is clean (84/84); research clock387/387, build catalog refresh30/30, full actual compact virtual game entry319/319. Authenticated reports contain 201 distinct `verify_*.log` files; no SCRIPT ERROR, Parse Error or leading ERROR diagnostic in any. All workflow build stages passed including geometry, ETC2 import, real V1 gameplay and all ABI static APK checks.

Authenticated build report ZIP 18366396177 SHA-256 `b4ff34bd18e74173d507242a2776a56fed19be22e9be01b8954b192c1846060e`. Exact V1 output artifact ZIP sizes: x86_64 207,384,143 bytes, ARMv7 208,367,248 bytes, ARM64 205,434,486 bytes. These are CI artifacts, **not release publication**. Physical 3 GB ARM device and real sustained FPS remain unverified.

## Completed runtime matrix (04:40 IST)
All four actual Android emulator runtime jobs also passed. Authenticated ZIPs: API24 18366775681 `556c5438f0a577479c917665d0aacc3f56d6a57ab6083da51eee11b70a6813a1`, API30 x86 18364574493 `9fea5c42287fbbe7566679aea7db946aa3c4fae0e0ba4fe29a4f11644056f0d7`, API30 ARMv7 18366860012 `7ecd268a559e57323ce3937ee5a2d28264fe0aee036365f3733a95c794bf7456`, API35 ARM64 18366456836 `e90172835bc1dca82a85575c765ace998b692e78f7e1a3f6dbc49b07f9a80e65`.

| API/ABI | Execution | PSS snapshot KiB | Startup probe ms | Initial p95 process interval ms |
|---|---|---:|---:|---:|
|24 x86_64|native x86 emulator|479611|40342|184|
|30 x86_64|native x86 emulator|621466|26327|77|
|30 ARMv7|translated ARM emulator|680574|65751|87|
|35 ARM64|translated ARM emulator|908451|50697|90|

Each installed the actual compact APK, verified V1 citizen registry, exact 47 starter cards, 30 founders, 25 near chunks and 36 coarse sectors, and real 48px Stop Follow. API24 separately ran the non-player telemetry QA package in a 3,079,132 KiB emulator; 15-second samples at requested 1×/8×/120× advanced 1/2/2 actual game days, p95 process interval 223.839/178.527/299.514ms, 311/335/335 sampled max draw submissions and 175365/252486/255481 active-triangle peaks; measured sampled process PSS peak 440275KiB. Thermal and GPU physical measurements unavailable. Software-emulator cadence neither guarantees target physical FPS nor literal accelerated simulation progress.

Exact runtime APK SHA-256 x86_64 `a21ed3886235df18ce5076c10173188985cf299434d699c8b8a2700a7e8ae0dc`, ARMv7 `43a856760db35c760a1e098e58c4d9b933fea793b00179bb3db85d58f7998c70`, ARM64 `0de90fd609e73a9febaf5aa216607fdb469000a27301735c8e098bbffd6ac943`.
