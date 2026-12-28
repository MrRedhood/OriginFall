# Integrated Android developer build

The separate `OriginFall integrated Android` GitHub workflow runs on a standard
Ubuntu runner, pinned Godot 4.8, JDK 17, Rust 1.101.0 and NDK 28.2.13676358 targeting
Android API 24. It checks out the exact OriginFall triggering main commit and
OriginAI commit pinned explicitly by workflow (current `755e27c80d099bd76c646f42335fc87c7633245d`; first integration used `0a7eb56d...`). The build script verifies the actual checkout against that exact ref and embeds it in native artifact metadata. No speculative runtime dependency,
external runtime service, publication or permanent release signing is involved.
The earlier independent Android workflow remains intact.

## Package checks

The workflow stages exact production GLBs, icon atlases, citizen registry and
citizen GLBs using the existing bounded stage tools. Citizen pack bytes, SHA-256,
Git blob identity and path uniqueness are validated; they enter the same ETC2
texture import and package-remap checks as all other packs. The combined visual
stage has a 420 MiB raw cap and 380 pack limit; the preexisting APK and unpacked
package caps remain mandatory.

Both native bridges share one OriginAI library per ABI. In an isolated project,
the canonical extension declares the one Android dependency; workforce links
that same library. A host build loads both extensions for editor imports. The
Android builds use API 24 compilers and 16 KiB maximum page-size link flags and
verify the exact exported OriginAI symbol list. APK verification checks:

- one target ABI and the preexisting API 24, target SDK, signature, ZIP, GLES,
  alignment, permission and actual mobile texture checks;
- exactly one each of `liboriginai.so`, `libcanonical.so`, and
  `libworkforce.so` at the correct ABI-specific paths;
- SHA-256 equality to compiled native library bytes, correct little-endian
  ELF class and machine, and both GDExtension metadata paths.

The temporary debug-signed developer APKs for arm64-v8a, armeabi-v7a and x86_64
are retained as workflow artifacts. They are not production-signed releases.

## Runtime smoke

A passive autoload is inserted only in the isolated integrated Android stage.
It records actual menu button screen coordinates, visible authoritative native
population, day, hash, scene identity, terrain and citizen model counts. The
API24 disposable x86_64 emulator script uses actual ADB input to launch the
app, tap Play, scroll to native settlement, start the five founders, advance one
native day, save, advance again, load and verify the exact saved native hash.
It inspects an actual loaded citizen and captures screenshots, logcat and
process PSS. Observation sequence numbers ensure old day-one markers cannot
falsely satisfy the checkpoint restoration assertion.

ARM APKs receive static build and ABI validation; physical or translated ARM
execution is not claimed by this workflow. Android 3 GB physical performance
and sustained frame rates remain unverified. A Linux smoke confirms probe
serialization and actual menu/native behavior; it is not emulator evidence.

## Local verification performed for this patch

- Shell syntax and Python compilation pass; workflow YAML parses.
- APK parser fixtures pass all three ELF architecture cases and reject missing,
  changed, incorrectly targeted, duplicated and metadata-missing native files.
- Real source/Git stage succeeds in an isolated committed QA fixture: 178
  independent GLBs, 17 icon atlases and 61 citizen GLB packs. Current fixture
  citizen source bytes: 50,489,328. No fixture commit is a published main commit.
- Actual Godot host native probe test uses one shared OriginAI library, loads
  both extensions, identifies all five canonical founders, displays a real
  citizen GLB and four native terrain chunks, advances native days and restores
  the exact day-one hash. Headless host evidence, not physical Android.
- Local environment had no SDK/NDK/adb, so the Android export and emulator
  workflow must run on GitHub before claiming integrated APK/runtime success.

A separate fresh Godot project with ETC2 enabled before the first import
(the same order as the workflow) imported all 61 exact citizen GLBs, then
verified **148/148 actual ETC2 imported texture files**. The compressed
texture files total 1,953,904 bytes versus 15,553,680 bytes of theoretical
RGBA8-equivalent mipmapped texture storage. Neither value represents physical
Android RAM. Reusing a previously imported desktop-only project can retain
stale cache, which is why the workflow always requires a new isolated stage.
