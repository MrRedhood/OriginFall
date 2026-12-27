# Android compatibility renderer verification

The project keeps Godot's existing OpenGL Compatibility renderer and default positional-light limits (8 per object, 32 renderable per frame). Do not reduce light budgets solely to silence the legacy software-emulator shader issue.

## Verified controlled device-side comparison

Godot 4.8 official debug template; actual Android 7.0/API 24 x86_64 disposable emulator, 3 GB configured RAM, CPU software TCG (no hardware virtualization). This is not physical Android hardware.

The exact same two private diagnostic APKs were installed and run on two explicitly supported emulator GPU backends. Their ten rendering source files were byte-identical between variants. They exercised the actual core11 initial reference-world terrain mesh, exact Willow PLT-000055 R1 GLB and existing vegetation/wind shader, and an actual named freshwater lake mesh using the normal water shader. Daylight was explicitly selected in this isolated render-only fixture so scene darkness could not explain missing geometry. The default variant uses existing light limits 8/32; the trial uses effective mobile overrides 2/8. Both logged their actual effective limits and 12 submitted frames.

| GPU backend | Light limits | Program-link / uniform-limit errors | Visual result |
|---|---:|---:|---|
| Legacy SwiftShader translator | 8/32 | 8 / 8 | Black terrain and lake, willow silhouettes |
| Legacy SwiftShader translator | 2/8 | 8 / 8 | Same black geometry |
| swangle (ANGLE on SwiftShader) | 8/32 | 0 / 0 | Correct green terrain, colored willow, blue animated lake |
| swangle (ANGLE on SwiftShader) | 2/8 | 0 / 0 | Correct same visual surfaces |

Both legacy tests also emitted one shader-bind compile warning. Both swangle tests emitted zero shader-bind compile warnings or other engine errors. Actual device screenshots were inspected. The same APK hashes were retained across backend changes:

- Default fixture: `89b0fc7ff686f48b610ebba49aef191fed2149c5957890b96643f5a20a56ae60`
- Reduced-limit fixture: `c80bd389adea008893256d4f6df1dadf6c000a128fd9e5a82c62d1c7f9fc8e57`

This proves the legacy software translator failure is backend-dependent for the verified geometry and shaders, and that the proposed lower light limits do not resolve it. It does not prove all physical GLES drivers are compatible or all other shader variants work. It agrees with the Godot maintainer's investigation of the same reported 261-uniform-vector failure in [Godot issue #109550](https://github.com/godotengine/godot/issues/109550). No production renderer setting was changed, and no unshaded fallback was forced.

## Future validation

When testing in this software-only emulator, use its explicitly supported `-gpu swangle` backend and record the actual Android API, ABI, engine and GLES driver from app logs. The successful fixture used ANGLE 2.1.17841 / OpenGL ES 3.1 on SwiftShader Vulkan, versus the failing legacy OpenGL ES 3.0 SwiftShader 4.0.0.1 translator. This is a QA backend selection, not an app driver change. Do not suppress shader diagnostics, count logical simulation readiness as rendered-scene success, or infer physical FPS from software TCG.

The entire game APK still needs its actual menu→world readiness and rendered-scene smoke. Core11 exact main commit `a84268afc8fb69808cfd650416d1d40f5bfa86f8` on the legacy backend installed and progressed to 25/25 chunks, living/workshop ready, 40 animal entities/1152 plants/8 rendered animals by the immutable 180.711 s probe deadline, but had 113 decoration groups outstanding, shader-link errors and no steady frame sample. The gate therefore failed. Later observational screenshots did not retroactively pass the one-shot deadline. Final APK builds must independently verify their exact commit and execute an honest runtime gate; unavailable physical hardware remains explicitly unverified.

Quantitative screenshot cross-check: the recorded fixed terrain ROI was 97.38% black under both legacy variants and 0% under both swangle variants; lake ROI was 100% black under both legacy variants and 0% under swangle. See `verification/overnight/android_renderer/actual_screenshot_pixel_comparison.json` and the unedited screenshots. This supports the specific backend diagnosis, not a physical-device compatibility guarantee.

The exact core14 full swangle runtime probe showed correctly rendered terrain and trees but failed its immutable180s readiness gate. A separate real-touch Settings trial used the **same signed APK and backend** and actually saved `profile=low, fps_cap=35`; no injected preference. Performance35 gate likewise failed at180.345s (13/25 chunks,82 pending decorations,40 animal entities,1152 plants,8 rendered,253935KiB PSS) versus the Balanced60 trial at180.430s (14/25 chunks,81 pending,253858KiB PSS). Both had zero app-PID Godot shader-link and compile errors. At the 240s diagnostic horizon Performance35 still rendered green terrain/winter vegetation (256494KiB PSS); event-end measurement 256642KiB. TCG input timing and software rendering differ between trials, so no measurable loading improvement or physical FPS can be inferred. Exact runtime JSON, actual settings screenshot and persisted preference evidence are saved under `verification/overnight/android_renderer/core14_performance35/`.
