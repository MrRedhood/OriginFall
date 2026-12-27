# Core21 Android debug export evidence

Exact private main source commit `b8d58a9869c7eee74eb66289966b12f1f43f7a25`, tree `cca882f993c79c8c86b18638edfffe6f6fee3b18`. This evidence applies only to that runtime revision.

Independent immutable Git tree comparison verified 349/349 ordinary source blobs, including 148 runtime files, 178 exact GLB packs (319,952,420 bytes), 17 icon atlases, and six staging/export tools.

A fresh headless import finished in 112.257 wall-clock seconds without errors; ETC2 reimport took 11.187 seconds. Verified 512 actual ETC2 images, 211,630,232 compressed import bytes. Actual Linux menu → reference world → menu probe passed in 7.184 wall-clock seconds and 303,872 KiB peak child RSS. The reference scene reported 25/25 chunks, 40 animal entities, 1,152 plants, eight rendered animals and zero missing/failed/pending resources. Within that probe, world elapsed 5,702 ms, settled 3,890 ms and p95 process interval 19 ms across 120 samples. These are host measurements, not Android or GPU performance results.

Two separate signed debug APKs passed archive, ABI, native library, minimum SDK24, GLES3, package, 178 exact asset pack path, 17 icon atlas, 512 ETC2 texture and APK v2/v3 signature validation; no desktop texture variants or raw duplicated GLB packs were included.

| ABI | Bytes | SHA-256 |
| --- | ---: | --- |
| arm64-v8a | 317,968,954 | 10d2a1772fc7de790c68bc4f08a7adb61f900d6fa82e1ab264429bcca29931f5 |
| armeabi-v7a | 320,901,694 | a80ff122ca2c7f6c91f72d479fc38106e480bfd752df8a655b614ee2bec1c2f5 |

The x86_64 export was explicitly skipped because free disk before the next export was 781 MiB, below the preconfigured 1,024 MiB safety floor. This was not an x86 runtime failure; there is no Core21 x86 artifact or Android execution evidence. Core17's earlier actual x86 API24 software-emulator diagnostic remains separate and cannot verify Core21. Its immutable readiness gate failed. Physical ARM hardware, physical 3GB Android FPS, and release signing remain unverified.

The exact ARM64 developer preview was privately saved for the owner, with receipt size matching the verified local file. No public release was made. APK binaries, Library identifiers and debug signing credentials are not stored in this repository evidence directory.
