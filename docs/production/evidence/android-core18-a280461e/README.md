# Core18 Android debug export evidence

Exact private main commit `a280461eb120cca3ee6df24f14ee398a7d3ed4f3`, tree `d8249dd515094957bab2787f088b0f35ccdc4265`. This evidence applies only to that runtime revision.

Independent immutable Git tree comparison verified 349/349 ordinary source blobs, including 148 runtime files, 178 exact GLB packs (319,952,420 bytes), 17 icon atlases, and six staging/export tools.

A fresh headless import finished in 113.100 wall-clock seconds without errors; ETC2 reimport took 8.758 seconds. Verified 512 actual ETC2 images, 211,630,232 compressed import bytes. Actual Linux menu → reference world → menu probe passed in 6.333 wall-clock seconds and 303,960 KiB peak child RSS. Actual 25/25 chunks, 40 animal entities, 1,152 plants, 8 rendered animals and zero missing/failed/pending resources were reported. This is host evidence, not an Android or GPU performance measurement.

Two separate signed debug APKs passed archive, ABI, native library, min SDK24, GLES3, package, 178 exact asset pack path, 17 icon atlas, 512 ETC2 texture and APK v2/v3 signature validation; no desktop texture variants or raw duplicated GLB packs were included.

| ABI | Bytes | SHA-256 |
| --- | ---: | --- |
| arm64-v8a | 317,964,858 | f4a63a11ff40488decad62e3f118a68bd71b8504384b552099984306cc0f8999 |
| armeabi-v7a | 320,901,694 | e40026ff5a3e0b06181cc84e0fe3c5717220cb6188275fffbe462e501e5a662e |

The x86_64 export was explicitly skipped because free disk before the next export was 981 MiB, below the preconfigured 1,024 MiB safety floor. This was not an x86 runtime failure; there is no Core18 x86 artifact or Android execution evidence. Core17's actual x86 API24 software-emulator diagnostic remains separate and cannot verify Core18. Physical ARM hardware, physical 3GB Android FPS, and release signing remain unverified.

The exact ARM64 developer preview was privately saved for the owner, with receipt size matching the verified local file. No release/publication was made. APK binaries, Library identifiers and debug signing credentials are not stored in this repository evidence directory.
