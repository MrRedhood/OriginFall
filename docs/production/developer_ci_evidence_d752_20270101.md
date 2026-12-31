# Exact developer and native integration CI evidence on d752a11

Verified from the actual archived ZIP receipts (not an assumed Android result) and GitHub job status, 02:18 IST. Source commit `d752a117557d187c21cc435574de9c247a64b4e8`; developer build artifact 18358920316 stage manifest with verified_exact_commit, 212 original runtime packs, 383,386,604 raw GLB bytes, 659 exact git blobs. These are developer mode and native integrated mode, **not** the compact V1 export.

## Developer Android: run 53034015806, all four actual runtime lanes green after one unrelated launcher retry

| API / APK ABI | Native execution in guest? | PSS KiB | World load elapsed ms | p95 process-frame ms | Runtime artifact |
|---|---|---:|---:|---:|---:|
| 24 x86_64 | yes | 481,330 | 17,698 | 79 | 18359340394 |
| 30 x86_64 | yes | 626,374 | 12,083 | 35 | 18359425254 |
| 30 armeabi-v7a | translated | 692,860 | 47,638 | 74 | 18357439713 |
| 35 arm64-v8a | translated | 926,250 | 48,714 | 90 | 18359465935 |

All report runtime_verified=true and physical_android=false, actual camp, catalog, planning, citizen-follow and world map receipts. Earlier API35 attempt failed unrelated Pixel Launcher ANR; retained original failure artifact, then reran just that lane successfully. See android_ci_launcher_anr_20270101.md. No current phone FPS certification.

## Native integrated Android: run 53034015789, all three lanes green

OriginAI reference `33020999be6d9322372675cea72cb85af9d36e24`.

| API / APK ABI | Native execution in guest? | PSS KiB | Whole test elapsed seconds | Runtime artifact |
|---|---|---:|---:|---:|
| 24 x86_64 | yes | 220,948 | 30.594 | 18359710773 |
| 30 armeabi-v7a | translated | 426,059 | 58.966 | 18359116166 |
| 35 arm64-v8a | translated | 615,769 | 69.283 | 18359775064 |

All report runtime_verified=true, actual native/independent bindings, real observation and save/restore. This measures different scenario scope than developer/V1 startup, so do not compare directly or infer gameplay throughput. Host integration run 53034015826 SUCCESS.

[V1 run](https://github.com/MrRedhood/OriginFall/actions/runs/53034015804), [coding and full strict](https://github.com/MrRedhood/OriginFall/actions/runs/53034015823) remain separately gated. [Developer run](https://github.com/MrRedhood/OriginFall/actions/runs/53034015806) and [native integrated](https://github.com/MrRedhood/OriginFall/actions/runs/53034015789) verified green. No release was created; real 3GB ARM device lag/thermals remain unverified.
