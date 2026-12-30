# Android stabilization: complete catalog receipts and checked thumbnail gallery

Baseline revision: `fdfe0c787ba11ee308ce8ae4fc262ff9536d3c87`.

## Verified original failures

- [Developer Android preview 52801917752](https://github.com/MrRedhood/OriginFall/actions/runs/52801917752), API24 runtime job 163443869885, report artifact 18262710974 (`x86_64/pid-logcat.txt`).
- [Integrated Android 52801917760](https://github.com/MrRedhood/OriginFall/actions/runs/52801917760), API24 runtime job 163446774667, report artifact 18263157754 (`independent/pid-logcat.txt`).
- Both actual logs contained a 1,023 UTF-8-byte `ORIGINFALL_CATALOG` record truncated inside the 77-ID starter catalog. The previous strict JSON parser independently reproduced `Unterminated string starting at: line 1 column 1000 (char 999)` on both original artifact logs. This was developer-probe transport, not evidence of a simulation or device crash.
- [V1 core export 52801917732](https://github.com/MrRedhood/OriginFall/actions/runs/52801917732), build job 163441283350, artifact 18261164310. `verify_colony_catalog.log` reported 376 checks, five failures: stale expected omission of the legacy preview atlas in V1, wrong reference-card count, wrong gallery swipe bound and wrong Pit House availability. The exact checked `stage-manifest.json` includes the index and all 32 admitted thumbnail sheets (4,687,067 bytes combined; sheets alone 4,558,804 bytes). They provide preview fallback for the expanded catalog and are not cold 3D asset packs.

## Fix and focused local evidence

The export-only developer probe now prints up to 32 actual ordered IDs per framed packet (with schema, sequence and part ordinal), then a bounded complete summary as the commit marker with ID count and SHA-256 over the full ordered ID list. Each packet must fit the existing 950 UTF-8-byte print bound. The common runtime verifier used by developer/V1/integrated lanes verifies full framing, every ID and exact ordering via digest; truncated JSON, unexpected/duplicate/missing parts, reordered sequences and malformed counts remain hard failures. No IDs or prior observables are dropped. The Android catalog's expected starter set uses the actual owner-backed Phase 2 playability classification alongside research/era/technology gates. Road filtering and the exact two eligible starter route IDs are unchanged.

The V1 legacy-owner fixture now requires the admitted 32-page atlas and exact 2,044 reference-only plus 118 authored construction cards, all categories, swipe window and reference-only selection that cannot construct. The actual V2 starter compact menu must still contain only currently unlocked operational blueprints and zero gallery entries. The staging policy and original asset bytes were not changed.

Local reproduction used pinned Blender 4.3.2 and Godot 4.8 Compatibility headless. Rebuilt exact checked geometry (84 noncitizen derivative packs plus 26 citizen packs) and isolated V1 stage: 166 packs, 216,505,532 raw staged GLB bytes and 659 exact verified source Git blobs. No Godot import error diagnostics. The original fixture reproduced the same five failures (376 checks); the corrected gallery fixture passed 415/415. The actual host map/receipt oracle passed 97/97, producing 75 ordered records covering all 2,360 real authoritative plan IDs. Measured packet maximum 494 bytes for the full-ID fixture; Python verified exact sequence/count/digest and full reassembly. Seven parser/polling unit tests passed (including malformed, missing, duplicate and foreign chunks, valid JSON modifications, corrupt count/digest, and the exact starter road set). Both archived truncated logs are still rejected.

These are isolated host staging, actual Godot and parser results, not a new emulator execution or physical-device FPS/PSS/thermal certification. Fresh Android CI executions remain necessary after integration.

### Combined candidate host verification

The actual 166-pack V1 imported UI passed 415/415 gallery checks and 97/97 map/probe checks. Its full 2,360-ID catalog receipt reconstructed exactly in 75 records (max 494 bytes). The actual V1 UI observer additionally exercised All, scrolled All, Roads, and closed states: 419/419 assertions, nine framed records, maximum 518 UTF-8 bytes. The same common Android smoke acceptance predicates passed against those emitted records. This validates real producer/consumer behavior on the Linux host, not a physical Android device or a completed emulator matrix.

Permit the existing stabilization branch to execute all read-only Android, character and host integration verification workflows before main promotion. Isolate branch concurrency by exact ref so candidates cannot cancel main. Keep the signed release workflow unchanged and main-only.
