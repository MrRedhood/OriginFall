# Core17 Android debug preview: bounded validation, not a release

Exact immutable private main commit `37bf5a592cf914a3d2abae39150907ef3e07cfeb`, tree `e493765a3ab5a899c3740838c36f13fd6b2f47c4`. Evidence is for this commit only; do not apply it to a later source revision.

## Source, exports and host

- 349/349 expected ordinary Git blobs matched the exact commit: 148 runtime files, 178 GLB packs (319,952,420 bytes), 17 atlas icons, six build/verification tools. Full remote matching manifest is preserved.
- Separate signed debug APKs for ARM64, ARMv7, x86_64 each passed archive/static inspection, API 24 minimum, GLES 3.0 requirement, ABI-exclusive native libraries, APK v2/v3 verification, 512 ETC2 textures, and checked pack/icon paths. APKs are not embedded here. This is debug signing, not a production release or physical ARM execution.
- Linux actual menu/world host probe passed: 25/25 chunks, 40 animal entities, 1,152 plants and eight rendered animals, zero pending/missing/failed resources; world latency 4,911 ms, 109 frame samples, p95 process interval 20 ms. This does not establish Android performance.

## Android API24 runtime (software emulator)

A 3GB x86_64 API24 emulator with software TCG CPU and requested `swangle` backend installed the exact x86_64 signed APK, launched the real menu, entered seed 20261227 and tapped Start. Actual renderer was ANGLE OpenGL ES 3.1 via Vulkan SwiftShader. App PID 2624 remained alive. The immutable full-readiness probe **failed** at 180,687 ms world time: 25/25 chunks, 40 animal entities, 1,152 plants, eight rendered animals, live/workshop/UI ready, no missing or failed packs, but 114 pending decoration groups and zero settled frame samples. PSS was 256,633 KiB. Runtime result and original probe JSON are preserved byte-for-byte, with no reversal of this failed gate.

A separately labelled extended observation to 600 seconds showed visible green terrain and deciduous tree branches, 25/25 chunks, 53 animal entities, 1,536 plants at the actual Status dialog and PSS 259,654 KiB during loading. The actual Status dialog displayed the local weather/terrain and accepted the 15-second frame-observation button. A later real dialog reported **2.2 process/submission intervals per second**, 33 samples in 15.2 seconds, p50 402.29 ms, p95 815.72 ms, p99 927.47 ms. The sample was taken while streaming was still in progress; these are not stable GPU frame times, not a physical-phone FPS result, and do not meet the 35–60 FPS target. There were 58 animal entities and 1,664 plants shown at that point.

Other actual UI actions: World reference guide displayed 2,368 resource results, selecting Abaca fiber displayed its Neolithic/fiber-crop profile; Build & craft displayed the genuine Lean-to Branch Shelter site assessment, materials and prerequisite block, later Conditional with one standing vegetation source; the explicit return-to-menu confirmation completed back at Home. No construction, gathering or save mutation was attempted. End-of-test PSS after returning to Home was 138,015 KiB. The app-PID scoped run had no Godot engine errors, shader link errors or shader compile warnings. Unrelated emulator/Android/audio warnings have not been reclassified as passes.

## Evidence and limitations

The immutable probe, complete structured runtime report, exact scoped app-PID log, three measured PSS samples, actual screenshots and APK/host evidence have a byte-level SHA-256 manifest. All captured data is from this exact run; screenshots are unedited. `ui-04.png` contains the real frame observation, `ui-07.png` the selected resource profile, `ui-10.png` the construction assessment, `ui-13.png` the later conditional assessment and confirmation, and `ui-14.png` the successful return to Home. Runtime JSON also references additional intermediate local screenshots; only the most relevant evidence is included here. PSS is process-specific and not whole-device RAM. Physical Android 7+/3GB performance, ARM runtime, steady Android frame latency, actual playable-game performance, and final visual quality remain unverified. The full readiness gate must remain failed.
