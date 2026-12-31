# Exact developer Android evidence — f33aa543

Source `f33aa543c66c4735530d3faf43d6d76d3430aae8`, [developer Android run 53049523013](https://github.com/MrRedhood/OriginFall/actions/runs/53049523013), build and all four actual emulator runtime jobs succeeded. Downloaded and authenticated the five report ZIPs against the server's SHA-256 digests. These are debug/developer-tier APKs, not the smaller V1 preview or a published release.

- Exact source stage: 213 GLB packs, 384,236,336 raw GLB bytes, 432 runtime source entries, 674 verified Git blobs, 7,941,952 additional legacy-operational asset bytes. No new asset bytes for the three new production aliases.
- Actual Godot 4.8 Compatibility loaded all 611 ETC2 resources with full mip chains; 240,450,708 compressed ctex disk bytes versus theoretical 1,567,794,064 RGBA8-equivalent bytes with mips. **223 developer-tier textures exceed the low-end class caps**: developer proof is intentionally distinct from V1 cap compliance and must not be cited as 3GB-device certification.
- Each emulator installed the actual APK, used launcher/Play/seed input/camp placement, rendered 30 settlers (10 male, 20 female), matched all 47 exact initial build-card IDs, tested road menu, district water overlay, citizen profile and camera follow/stop, and opened/panned/returned from the 1,500 × 1,500 km virtual map. Exact follow targets had 0m error and 180×48 physical Stop Follow controls; active coarse 12km window 36 sectors and 25 detailed chunks.

| API | APK ABI | Execution | PSS snapshot KiB | Startup probe ms | Observed process-frame p95 ms |
|---|---|---|---:|---:|---:|
|24|x86_64|native x86 emulator|483324|40253|182|
|30|x86_64|native x86 emulator|627771|25678|84|
|30|armeabi-v7a|translated ARM emulator|693576|69022|95|
|35|arm64-v8a|translated ARM emulator|945369|48681|128|

Software-rendered emulator process measurements are not physical-phone sustained FPS, GPU memory, thermal or long-duration results. The V1 optimization target remains separate. No release published.

## Authenticated artifact SHA-256

- Build reports 18364422664: `643fcd6c0a1b4a322646dc86f51323460f223ddef9cc7f2d042dca01b87d2cf0`
- API24 18365735049: `220a5af163a96b2c93502f5883271def20cd0fc2b841ce5dbed1bbd2164a89ae`
- API30 x86 18365705199: `51370115c90afaf79ad14d38ad574520f0cd6a40994a8bc308c93f7b9c853be1`
- API30 ARMv7 18364434747: `73760dd155152b9a43250f6027b94d5ced62ce08715101f42cc78ed01ef12a83`
- API35 ARM64 18364597777: `cecf596141a648dcce96ba376701981535c473211eeb0adfff3fa1acf362c7fb`

Exact underlying APK hashes (runtime receipts): x86_64 `74da037da360ad1d0b5aa9afc336eb1b0e9e597014e389690eb83bfec989cb03`, ARMv7 `70f4e8fb33d9148bfa7b91d8a12da8d9b4df3fcb058beede741defe833c3e7cc`, ARM64 `ff48cb69c51d851947d09f38f9367d84818d9b25990f2bb98a29e0fafae6269a`.
