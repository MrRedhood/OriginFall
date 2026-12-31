# Optional isolated two-worker independent runner — host evidence

**Status:** tested development-only candidate, not yet merged into the live CI runner or enabled in workflows. Current main remains serial. Actual paired benchmark and code proposal are retained for follow-up verification.

Default remains `--workers 1`; `--workers 2` is an explicit opt-in. This tool change does not modify workflow YAML, suite registry/coverage, completion-marker classification, exact diagnostic allowlist, native/independent distinction or global timeout multiplier. The full missing/unclassified gate remains a failure (including the explicit mock-engine full-suite regression). Subsets continue to report missing/unclassified scripts without pretending full coverage.

One exact project is copied from the input and imported with the existing strict import gate. With two workers, a second writable copy of the entire imported project (including cache) is created and independently SHA-256 checked file by file; fixed external evidence is separately copied/hash checked to the worker's own parent. The scheduler runs one subprocess per stage at any time, with each test's XDG/HOME/TMP isolated. Only the main thread publishes original-order result rows, logs and summaries; worker threads cannot change the strict reporting contract. The mobile test remains a single serial barrier in original selection order. When `--mobile-project` is explicitly supplied the runner now copies/imports it into its own output tree (also for default serial mode) rather than writing to the caller's stage. This input immutability and single-run contract was mock-engine tested, not re-certified against an actual V1 mobile export here; do not turn on CI concurrency solely from these host numbers.

The supervisor owns every new Unix subprocess group, kills active groups on interruption and ensures helper processes cannot outlive a clean/timeout exit. The prior timeout semantics and diagnostics remain strict. Added unit coverage includes exact worker copy/evidence independence, result ordering despite completion timing, maximum two active distinct stages, exclusive mobile barrier, mock full coverage failure, mock mobile input immutability, cancellation and a real Linux SIGTERM-ignoring helper. **15/15 runner unit tests passed** (eight existing plus seven new).

## Live six-suite runner experiment (not a controlled performance comparison)

Ran actual host Godot 4.8 gl_compatibility with separate output projects. The root also ran independent focused work on this shared 9-logical-CPU, ~10GB RAM host; physical Android is not represented. The serial input had 3,339 source files; the second run's source input changed (two unrelated new test files and nine source files changed during concurrent integration), so **the total-wall difference below is an observation only, not a valid controlled speedup**. Both runner invocations reported five passed and one failed, preserving the exact failing timber card diagnostic/counter; the known stale symbol-only timber test expectation was reported to the integrator for correction, not suppressed. There were two missing nonselected animation fixture scripts in the serial staged input; this is not a complete strict suite run.

| Observation | Serial | Two workers |
|---|---:|---:|
| Total host wall seconds | 205.931 | 168.300 |
| Fresh import seconds | 92.650 | 91.611 |
| Exact second-worker copy/hash seconds | — | 6.285 |
| Total child CPU seconds | 395.920 | 402.676 |
| Peak sampled sum of process-tree RSS (bytes) | 1,388,937,216 | 1,701,339,136 |
| Passed / failed | 5 / 1 | 5 / 1 |

Second imported worker proof: 5,344 files, 991,143,139 bytes, SHA256 `7ea252c247d786d6bfc2cd2f93dc6317f481f90b232a68d414b94bd6cbc99448`. Actual failing test marker was identical across executions: TIMBER_RAW_TANK_QA checks=72 failures=2; physical capacity, transferred amount and fingerprint preserved. The only two failures were obsolete UI symbol-only expectations, not worker scheduling or asset ownership. They remain a failure, not a test exclusion from the real strict suite.

The shell input manifests were SHA256 `686bc4b634d7035f24c4e536fdda7a1c8637e5ef01406d4df078c3e54e67e9b5` and `506a7013e1b980f300fd0c653bd700ad90c70d234ef693367588ccee64151d1c`; thus only a matched follow-up may support a timing comparison.

## Matched imported-snapshot, five-suite test-phase-only follow-up

To obtain a meaningful comparison, three isolated copies of the same already-imported serial baseline were prepared before timing. All 5,340 files (991,122,423 bytes per copy) matched full-tree SHA256 `bb7068cb5ec50cc2e544513de8cdd3f747a975ca012602f925e3ba0e887600e3`. We separately verified all 3,339 original serial input files after the run remained byte-identical; the only new non-cache file was one generated .uid. In this follow-up the exact five previously passing selected suites were rerun in the same order, deliberately excluding the documented stale timber UI oracle (which remains in the actual strict runner). Copy/import time is excluded here, and the one-run shared host experiment does not predict complete CI duration.

| Matched selected suite | Checks per run | Serial seconds | Two-worker seconds (individual, overlapping) |
|---|---:|---:|---:|
| Virtual game entry | 210 | 57.021 | 55.056 |
| Real camera gestures | 54 | 18.970 | 16.219 |
| Storage-yard session | 21 | 11.304 | 9.036 |
| Demographic cohorts | 26 | 4.427 | 5.200 |
| Virtual region scale | 49,714 | 12.870 | 11.077 |
| **Total passed checks** | **50,025** | | |

Both matched runs passed 5/5 without unexpected diagnostics or missing completion markers. All three actual region-scale deterministic state hashes matched across worker counts. Their scenario populations and results were unchanged; upload/frame performance metrics in actual raw logs are not expected identical.

| Matched host test phase | Serial | Two workers |
|---|---:|---:|
| Scheduler test-phase wall seconds | 104.621 | 55.078 |
| Driver wall seconds | 104.793 | 55.516 |
| Child CPU seconds | 123.419 | 114.180 |
| Peak sampled summed process-tree RSS (bytes) | 1,058,983,936 | 1,874,829,312 |
| Peak sampled single-process RSS (bytes) | 1,041,686,528 | 1,049,608,192 |

Observed test-phase wall reduction **47.35% (1.90×)** at **77.04% higher peak summed RSS**. RSS sampled every 0.2 seconds and may double-count shared pages; not PSS, not GPU VRAM. Three copies consumed about 3GB disk for this experiment. Production opt-in adds one extra independent imported project (observed ~991MB, 6.285s copy/hash in the unmatched full-run test). One matched sequence on a concurrently used 9-logical-CPU/~10GB cloud host is insufficient to establish general CI speed or reliability. The actual remaining full strict suite, mobile/V1 imported stage lane, and repeated equivalent workflow measurements are required before enabling concurrency in CI by default. Preserve `--workers 1` unless explicitly deciding to test the opt-in. No workflow change or physical-device claim.
