# Optional automated API24 native x86_64 soak fixture lane

This is a distinct **test-only** APK candidate. It is not the OriginFall
player or release APK. The normal three single-ABI V1 artifacts are built
and strictly verified first. The normal Android start, camp placement,
citizen catalog and map touch smoke is unchanged and must pass before the
disposable native API24 x86_64 emulator additionally runs the QA fixture.

The build step copies the exact verified V1 export stage into a separate
directory, uses package `com.originfall.telemetryqa` and a test-only main
scene, and retains the original rendering method, materials, models,
resources and ETC2 import settings. The static QA verifier checks signature,
alignment, API24/GLES3, ABI, permissions, exact APK SHA256 and launcher.
Every normal raw data payload, imported geometry resource and verified
ETC2 archive entry must be present and byte-identical by SHA256. The
normal player APK separately rejects QA fixture directories. The separate
CI artifact has a one-day retention and is never a release artifact.

The QA scenario is the identical checked host scenario: fixed seed,
actual camp/30 citizens, finite and explicitly labeled test-only stock
transactions, eight actual shelter plans, actual 1×/3×/5× speed controls,
fixed Performance graphics, 12 km window, three real 15-second samples.
The QA main scene does not exist in the normal stage or APK. The
automation refuses a physical phone, installs the separate QA package on
a disposable native API24 emulator only, stops the already-tested normal
app process (without uninstalling or deleting its data), obtains sampled
PSS/thermal where available, and requires actual fixture success and all
three complete measured receipts. It fails on runtime diagnostics,
missing or interrupted samples, incorrect device/package/ABI or differing
payloads. No player grant or simulation change is shipped.

## Archived local verification and limits

The following baseline measurements preceded the 2027-01-02 speed-control revision and used 1×/8×/120×. Current 1×/3×/5× samples require fresh actual CI evidence.

The separate QA stage preparation safety checks passed 3/3, including
refusal of existing/nested destinations and normal-stage fixture leakage.
The **actual isolated QA project's main scene**, copied from the exact
174-pack V1 stage, imported in Godot 4.8 with no diagnostics and ran to
completion: 69/69 host headless checks, all three complete 15-second
receipts reassembled by the host parser. Baseline QA host p95 intervals
25.398/25.879/24.476 ms, p99 195.184/198.329/33.191 ms (not display FPS).
Local Android SDK/export, emulator execution and physical hardware were
not available; QA APK assembly and rendered API24 runtime must be
verified by the actual CI job before declaring the emulator soak passed.
The physical checklist remains separate in `android_soak_telemetry.md`.
