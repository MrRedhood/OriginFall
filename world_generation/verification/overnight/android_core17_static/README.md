# Core17 exact Android developer preview artifacts

Source commit `37bf5a592cf914a3d2abae39150907ef3e07cfeb`, tree `e493765a3ab5a899c3740838c36f13fd6b2f47c4`, verified private main at build. All349 required Git ordinary-file blobs matched the immutable tree (24 tree requests):148 runtime files,178 GLBs319,952,420 bytes,17 declared icon atlases,6 build tools. Built from those sources and actual imported ETC2 texture data. All three are signed **debug previews** with the existing development certificate, not a production release.

| ABI | Exact bytes | SHA-256 |
|---|---:|---|
| arm64-v8a | 317,964,858 | `0764e0d4e7c6beab620d5156955ae2cdd55989db0b502367d24e926094eb6b3f` |
| armeabi-v7a | 320,897,598 | `b2eee9fadd066c7a3385c57da863d5f6cbbb7e400c0d3dbafeaf0092ff86476e` |
| x86_64 | 319,914,548 | `5246e8b8293c46c30bbe3f4d7f38481c9bc29864f71f4c4d05999ee14e8c3c83` |

Actual static inspection verified min SDK24 (Android 7), required GLES3, ABI-exclusive Godot/C++ native libraries, actual v2/v3 APK signatures, no desktop/raw duplicate asset packs, and512 actual ETC2 variants. 211,630,232 actual imported ETC2 disk bytes; theoretical all-texture RGBA8 equivalent1,337,631,764 bytes with mipmaps, estimated ETC2 upper bound334,426,112 bytes. These values are **disk/theoretical** only, not actual GPU resident RAM. UI atlases were unchanged. Keep selective runtime/texture/LOD residency rather than loading the whole asset library.

Actual Linux full preview from exact staged source reached all25 chunks,40 living animal entities,1,152 plants,8 rendered models, no missing/failed packs or pending decorations, valid life/workshop/UI, actual menu return. Wall6.345s, host process peak RSS303,712KiB. This is Linux host evidence only. APK static validation proves packaging and minimum platform declaration but not physical execution or FPS. Actual API24 software-emulator runtime evidence and limitations are separately documented. No ARM physical/translated runtime or 3GB phone frame-rate guarantee.

## Physical phone test (when available)

Use the matching architecture APK (ARM64 on a compatible phone); this is a debug developer preview and may conflict with a previously installed differently signed preview. Do not uninstall an existing build containing needed saves without backing them up first. Start a new nonzero seed, choose Performance/35 FPS cap on a low-memory device, allow real chunk/living/workshop loading, and check camera navigation and World guide/Build & craft. World Status has **Start 15s test** and **Copy report**; the player may voluntarily paste the local report into the chat. It measures process-frame intervals, not GPU timings or a guarantee. Record device Android version, memory, loading experience and any crash/ANR; do not report translated emulator data as device performance.
