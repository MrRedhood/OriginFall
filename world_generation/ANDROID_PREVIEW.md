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

Local build host lacks KVM hardware acceleration. An official software-TCG API24 x86_64 emulator booted with 3 GB assigned RAM after about 5m08s, but the initial 251.5 MB APK install exceeded 180 seconds in the software emulator and did not complete. Static APK verification, emulator guest boot, actual app install/render and physical-device testing are distinct evidence.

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
- Build host official Godot4.8 Linux x86_64, OpenJDK21, pinned Android tools. CI uses JDK17. Actual local Android API24 emulator guest boot passed using software TCG (no KVM). Initial APK installation exceeded 180 seconds; no successful app launch/render result yet. This remains static APK verification, not physical phone validation.

| Exact ABI | APK bytes | SHA256 |
|---|---:|---|
| arm64-v8a | 249,595,679 | `9b1fd60f6205db913522287c16268d8a487c97b6d720c35dfdd2055159f0e55b` |
| armeabi-v7a | 252,528,419 | `cb819d7fe0e87e739cd687d0587571c26a394b67cf2fa052427155f5c7e83012` |
| x86_64 | 251,545,369 | `67c45eb941ca8d7232f57eb5cbbe74b1f30f668dbd8a72b9555554eefc60b709` |

Expanded checked manifests were also scanned: 148 current GLBs after replacing shared adult animal packs with 32 individual overrides, plus 18 new registered station packs -> 166, 281,895,668 projected raw bytes from actual station manifest and existing hash-verified assets. Twelve additional juveniles project 178 exact packs. Cap increased from 180 to 220 after this measured inventory, retaining 360 MiB raw GLB, 24 MiB runtime data, 8 MiB icon and per-APK size ceilings. The expanded set needs a fresh actual import/export and runtime CI; the above APKs are only the earlier frozen baseline.

Additional independent regression: incremental vegetation watch projection on 25×64 real plants reduced 20,800 repeated visual-stage reads to 1,600, preserving authoritative plant stock. Repeated stream-out removed all derived projection rows while preserving the actual 1,601 plants and active accepted tree-fall journal. The normal menu-return headless exit path was tested three times with zero ObjectDB leak warnings; the earlier immediate whole-tree exit warning was not hidden. These are desktop QA results, not device FPS guarantees.

## Core4 exact-commit local Android build (latest verified local APK set)

Private main `4a4df24d8a06f1bff9060573b32d92d083d8048d`, tree `f75029fbdfb9299f66d772379cbd421b39a81649`: independently verified **295/295** exact original Git blobs (121 runtime source/data, 166 GLB packs, 8 icons) against immutable Git tree metadata before importing. Zero mismatches. 281,895,668 raw GLB bytes and 10,584,783 data bytes. Actual imports exit0; 455 generated ETC2 textures verified, original art unchanged; all-catalog theoretical RGBA8+mips equivalent 1,165,665,536 bytes compared with conservative ETC2 block estimate 291,432,464 bytes, actual compressed .ctex storage 189,431,380 bytes. Not device memory or FPS measurements.

Actual Linux main-menu-to-reference-world repeat passed: 25/25 chunks, 40 simulated animal entities, 1,152 plants, 8 rendered animals, zero missing/pending natural and animal packs, workshop/UI ready. Click-to-result 8.731 seconds, total wall 10.290 seconds, peak Linux child process RSS 286,812 KiB measured using exact wait4 child resource usage. Headless process p95 23 ms; not device frame rate. The tested snapshot includes existing low-end graphics profile settings, expanded production/building catalog and vegetation projection fix.

| exact ABI | Actual signed APK bytes | SHA256 |
|---|---:|---|
| arm64-v8a | 286,086,790 | `cd6a71bdeb8bd5107b1275d81dd35336ef9ecfd06ab03864dd9da9adfdde244d` |
| armeabi-v7a | 289,019,530 | `638acba3c161d382c6f040ccf3030d1c2e8e879df8a229a7b18a19c1cca605b0` |
| x86_64 | 288,036,480 | `d5076e49cb3103fabdd0448af43d8ffbf37b4c61841e1b4a77ed35321bcf8ac8` |

All three actual APK static gates passed: exact ABI, API24 minimum/36 target, GLES3 Compatibility, 166 original GLB remaps, 8 icon remaps, 75 raw runtime data paths, 455 actual ETC2 texture files, ZIP integrity, 16 KiB alignment, and Android v2/v3 signatures verified for API24+ (v1 not needed). Disposable debug signing only. These exact build artifacts are kept out of the repository.

Hosted [run 52158561602](https://github.com/MrRedhood/OriginFall/actions/runs/52158561602) failed before any execution step: build job completed in 1 second with zero steps, logs returned BlobNotFound and downstream runtime was skipped. GitHub check reports one annotation not exposed through the authorized connector; the available browser was not signed into private GitHub. No root cause is claimed without that annotation. No tests are weakened. Official public GitHub status reported Actions operational at check time; account-specific runner or quota issues remain possible but unverified.

### Exact second workflow and API24 local execution
Hosted [run 52159735284](https://github.com/MrRedhood/OriginFall/actions/runs/52159735284), exact `2bd567722189bcddf702662fe1ec1ebf13a96fc2`, independently failed before execution steps (two seconds, empty steps, inaccessible annotation, BlobNotFound for logs, runtime skipped). No blind reruns or weakened gates. Local actual API24 x86_64 software-TCG 4 virtual cores / 3 GB: exact core4 APK installed, launched the real main menu, real adb Play tap and reference seed typing worked, Start New entered actual reference-world shell with UI/workshop ready. Probe timed out at 230,563 ms from click with zero loaded of 25 requested chunks and zero life entities; full playable Android runtime remains unverified on software emulator, not a physical low-end device rate. Earlier baseline also installed/launched but system ANR overlay prevented Play. Current independent development continues with exact host tests and later candidate build.
