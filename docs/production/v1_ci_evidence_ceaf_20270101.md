# Exact V1 Android CI evidence — ceaf875
Source `ceaf875b6b10e7baed11cabbec4bf8601541c862`, [53037841656](https://github.com/MrRedhood/OriginFall/actions/runs/53037841656), actual build and four Android runtime emulator lanes SUCCESS. Downloaded exact report artifact18361268339, four runtime artifacts, all ZIP digests checked before reading. No physical phone certification or new release.

- Exact staged179 GLB packs,229090380 bytes; runtime data15208958, icons6615006,708 verified exact source Git blobs, zero legacy extra. Stage SHA256 `2549c839b882c752b07c981062360abea3f0622bf9bb85a74abad50fe4ebc452`.
- Actual imported464 ETC2 textures (463 embedded+one terrain),90369416 compressed bytes,652766472 theoretical RGBA8 mip-equivalent, zero class cap violations. Texture report SHA256 `150e310207841dbc2db72267a924cfef43e99087b3b7995871ce813222146255`. Same texture bytes as previous d752, not overall device memory.

| API/ABI | Guest execution | PSS KiB | World creation ms | p95 process ms | Runtime artifact |
|---|---|---:|---:|---:|---:|
| 24 x86_64 | native x86 | 479020 | 28291 | 100 | 18362076483 |
| 30 x86_64 | native x86 | 620121 | 16225 | 35 | 18361007877 |
| 30 armeabi-v7a | ARM translated | 687050 | 47751 | 67 | 18361297556 |
| 35 arm64-v8a | ARM translated | 922827 | 63885 | 95 | 18362250884 |

All four actual touch New Game, camp placement, 30 settlers, district water coverage, citizen tap/follow/stop and 1500×1500 km map; all report12km active window and36 coarse sectors. Debug APK SHA256:
- x86_64 `7aa57e9dc089eb8c5f110dcdfbd7462ee57df8e35d8cf5487639aa0a6548b109`
- armeabi-v7a `730c2c0d650d2fc6c284348f86a5b052fbdc9b425f0a606f3567007d7da7e0b0`
- arm64-v8a `89749bc8c16c2e9ae41060abe0caeba0f195535185348f0e0a4d7bf67365f838`

## API24 test-only sampled telemetry
Actual x86 3,079,132 KiB guest RAM, low quality, 15 seconds per requested speed. Receipt SHA256 `22549f7be28f051129502b946e68098bb3ed5cf3cbe539e18e3ec86424f021e7`. Peak sampled PSS440279KiB; thermal unavailable.

| Speed request | p95 process ms | p99 process ms | Actual game days | Peak draws |
|---|---:|---:|---:|---:|
| 1× |105.565|355.600|2|344|
| 8× |131.537|301.806|3|344|
| 120× |137.255|309.949|4|340|

Reported VRAM sampled38.07–38.36MB, not total actual GPU residency. Differences versus d752 are measurements of different software-emulator workloads; no causal FPS improvement or literal speed throughput claim, and physical native ARM 3GB phone remains unverified.

ZIP exact SHA256: report `8ff6ca336a091bc40bc167758df65df71803e276110ba58d77da56ea3a510eb6`, API24 `c60d04e735c04e63e98a849157791ff6d4a48e0b7051f1bbed0dceb11d58a935`, API30 x86 `47b7fa44417bb5f4bc1fcb7a54e02121f9692e9c6c934c738609c113c426f9e3`, ARMv7 `ea555523bb97ae8fcaa7aea7bda1c32b2a4c52562078ed6c1fd1a125ac818c37`, ARM64 `4d0e0d0202bd165658aee790834c5806506a09414cd25b7f60933ce19420b0aa`.
