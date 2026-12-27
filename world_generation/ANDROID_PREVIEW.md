# Android developer preview build and verification

This is an internal developer **preview**, not a final OriginFall game build or a public release. It is the current menu and independently playable scene with world streaming, plants, animals, construction, production and resource inspection. It does not integrate OriginAI, promise a finished game, or establish performance on a physical 3 GB device.

## Reproducible build

The private `android-preview.yml` workflow operates on the existing `main` branch and the exact triggering commit. It stages a separate, bounded runtime project from the checked manifests. It uses the actual registered Godot resources, not duplicate Blender masters or optional HQ assets. It records file content hashes, exact compiled and imported resources, Android metadata and signatures. The workflow neither publishes a release nor accesses the user's signing key.

- Godot 4.8 stable, official prebuilt Linux editor and corresponding Android export template. Both downloads are SHA256-pinned.
- Android SDK platform 36, build-tools 36.1.0, platform-tools 37.0.4, command-line tools 24, OpenJDK17 in CI. SDK archive SHA256s are pinned in the setup script.
- Android minimum API **24** (Android 7.0), target API **36** fixed by the prebuilt Godot template; GLES 3.0 hardware required. Renderer: Godot Compatibility / OpenGL ES.
- Split APK presets: `OriginFall Preview ARM64` (`arm64-v8a`), `OriginFall Preview ARMv7` (`armeabi-v7a`), `OriginFall Preview x86_64` (emulator/testing).
- Only a disposable debug key is generated. An APK from another workflow run may have a different key; installing it over an earlier debug APK can fail. Back up local preview saves before any uninstall. These are never represented as production-signed release APKs.
- No mandatory runtime internet, external storage permission, camera, microphone, or location permission. All assets/runtime data required by the checked preview are included locally.

The setup script takes a new, disposable toolchain root. The staging tool accepts `--repo-root`, `--source-commit`, and `--output` and refuses to overwrite an existing stage. Sparse checkout can use `--manifest-only` to determine exact runtime art paths before fetching binaries. For a local developer with the official toolchain installed:

```sh
python3 world_generation/tools/stage_android_preview.py --repo-root "$PWD" --source-commit "$(git rev-parse HEAD)" --output /tmp/originfall-export
bash world_generation/tools/setup_android_preview_toolchain.sh /tmp/originfall-sdk
source /tmp/originfall-sdk/env.sh
"$GODOT_BIN" --headless --path /tmp/originfall-export --editor --import
python3 world_generation/tools/optimize_preview_texture_imports.py --project /tmp/originfall-export --stage-manifest /tmp/originfall-export.manifest.json --report /tmp/texture-before.json
"$GODOT_BIN" --headless --path /tmp/originfall-export --editor --import
python3 world_generation/tools/optimize_preview_texture_imports.py --project /tmp/originfall-export --stage-manifest /tmp/originfall-export.manifest.json --verify-only --report /tmp/textures.json
"$GODOT_BIN" --headless --path /tmp/originfall-export -- --preview-probe-exit
"$GODOT_BIN" --headless --path /tmp/originfall-export --export-debug "OriginFall Preview ARM64" /tmp/OriginFall-preview-arm64.apk
python3 world_generation/tools/verify_android_preview_apk.py --apk /tmp/OriginFall-preview-arm64.apk --abi arm64-v8a --sdk "$ANDROID_SDK_ROOT" --stage-manifest /tmp/originfall-export.manifest.json --texture-report /tmp/textures.json --report /tmp/android-static.json
```

## Bounded package and texture processing

The stage includes exact natural, animal (registered juvenile overrides included), building and icon packs, versioned catalogs/profile shards and runtime scripts. Source GLBs are validated as glTF 2.0; checked hashes and source byte counts are compared before copying, and every staged binary is rehashed. Staging rejects missing references, unbounded source/data sizes and conflicting destination paths. Export checks ZIP CRC, unique paths, exact target ABI, native Godot library, min and target SDK, GLES, launcher, no sensitive permissions, Android signatures and 16 KiB native alignment. It checks the real ZIP for source data, registered GLB remaps, icon paths and every actual ETC2 import artifact.

The isolated export project uses ETC2 support and converts the extracted registered GLB textures to VRAM-compressed import mode with mipmaps; UI icons are untouched. Source GLBs and master art remain unchanged. A whole-catalog theoretical GPU texture estimate is not process RAM and does not represent simultaneous loaded textures. Actual GPU residency still needs device profiling, so no FPS or physical memory claim follows from compression ratios.

## Runtime validation

The export-only observational probe logs the real menu controls and the state of loaded chunks, ecology, rendered animals, pack queues, workshop, and UI readiness. It never creates a user world automatically. A Linux headless QA run with the explicit `--preview-probe-exit` option exercises the real menu signals, selects the fixed reference seed, waits for actual world readiness, samples process frames and exits. Android CI tests the normal launch experience with actual adb touch input, not the headless shortcut.

Private CI runs Android API24 and API30 x86_64 hosted emulators with 3 GB assigned RAM and software GPU rendering. It actually installs the APK, taps Play, types reference seed 20261227, taps Start New, waits for the settled world and writes screenshots/logcat and process PSS. API30 additionally attempts both ARM split APKs on a translated runtime only when the emulator advertises the requested ABI; unsupported translation is explicitly reported, never claimed as a pass. Desktop headless timing and emulator frames are not physical-phone FPS. Required native emulator tests must fail the workflow on a real runtime error.

Local build host lacks a usable KVM/emulator runtime. Static Android build verification is distinct from installation and physical-device testing; CI and actual phone results remain separate evidence.

## Primary sources

- [Official Godot 4.8 stable builds](https://github.com/godotengine/godot-builds/releases/tag/4.8-stable)
- [Godot 4.8 Android export documentation](https://docs.godotengine.org/en/4.8/tutorials/export/exporting_for_android.html)
- [Godot Android export class options](https://docs.godotengine.org/en/4.8/classes/class_editorexportplatformandroid.html)
- [Godot texture import formats](https://docs.godotengine.org/en/4.8/tutorials/assets_pipeline/importing_images.html)
- [Official Android repository metadata](https://dl.google.com/android/repository/repository2-1.xml)
- [Hosted Android emulator action source](https://github.com/ReactiveCircus/android-emulator-runner)

## Locally verified baseline build evidence

Frozen source/art baseline: private main commit `399b3d87fbf63a9d34d474a7fbc6c253191e4b9b`. All 241 exact original runtime file/pack/icon Git blob SHA checks matched. This baseline was built with the isolated developer export harness, no changes to original gameplay code and no final release. Newer assets need a new exact-commit build.

- 128 distinct runtime GLB files (227,999,892 source bytes), 8 icon atlases, 68 raw runtime JSON/GZIP files. This is a runtime pack count, not the number of unique individual assets.
- Actual 376 generated texture files were reimported to ETC2; source GLB hashes unchanged. All-texture RGBA8 with mips equivalent 994,398,228 bytes versus conservative ETC2 block upper bound 248,613,504 bytes, actual compressed .ctex file total 168,017,792 bytes. All 376 actual ETC2 files verified in each APK.
- Actual headless menu-to-world smoke: 25/25 chunks, 40 animals, 1,152 plants, 8 rendered animals, zero missing/pending packs/decorations, actual workshop and UI ready; seed 20261227. First run settled 20.433 seconds; peak host process RSS 252,748 KiB. Repeat verbose run settled 13.772 seconds with peak RSS 251,864 KiB. Process-frame p95 77/76 ms; **not phone FPS**. One initial shutdown warning (three leaked ObjectDB instances) did not recur in verbose repeat, so leak-free operation is not established.
- Build host official Godot4.8 Linux x86_64, OpenJDK21, pinned Android tools. CI uses JDK17. Actual local Android installation/execution was not possible because usable emulator acceleration/services were unavailable; this is static APK verification, not physical phone validation.

| Exact ABI | APK bytes | SHA256 |
|---|---:|---|
| arm64-v8a | 249,595,679 | `9b1fd60f6205db913522287c16268d8a487c97b6d720c35dfdd2055159f0e55b` |
| armeabi-v7a | 252,528,419 | `cb819d7fe0e87e739cd687d0587571c26a394b67cf2fa052427155f5c7e83012` |
| x86_64 | 251,545,369 | `67c45eb941ca8d7232f57eb5cbbe74b1f30f668dbd8a72b9555554eefc60b709` |

Expanded checked manifests were also scanned: 148 current GLBs after replacing shared adult animal packs with 32 individual overrides, plus 18 new registered station packs -> 166, 281,895,668 projected raw bytes from actual station manifest and existing hash-verified assets. Twelve additional juveniles project 178 exact packs. Cap increased from 180 to 220 after this measured inventory, retaining 360 MiB raw GLB, 24 MiB runtime data, 8 MiB icon and per-APK size ceilings. The expanded set needs a fresh actual import/export and runtime CI; the above APKs are only the earlier frozen baseline.
