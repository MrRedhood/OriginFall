# Reproducible independent Godot regression gate (host only)

The developer workstation runner uses an **already staged** OriginFall world-generation project containing actual natural, animal, building and resource-icon assets, not a stub project or APK. It does not integrate OriginAI, alter any simulation authority, export Android artifacts, or change GitHub workflows. Use Godot 4.8 (the tested version) and Python 3.10+ on Linux.

## Run

From `world_generation/`, after staging the expected assets by the existing documented staging workflow:

```sh
python3 tools/test_independent_regression_runner.py
python3 tools/run_independent_regression.py \
  --project "$PWD" \
  --godot /absolute/path/to/Godot_v4.8-stable_linux.x86_64 \
  --output /tmp/originfall-regression-unique \
  --suite all \
  --source-label "local checkout or exact externally verified commit SHA"
```

`--output` must not exist and must be outside the input project. The runner creates an independent source copy, dereferences staged asset symlinks into that copy, hashes its input files, and builds a fresh `.godot` cache there. It does not write to the input project. Fresh XDG data/config/cache/state/runtime, home and temp directories are allocated separately for import and every test. This isolates mutable saves, settings, logs and fixture paths. Imported resources in the temporary project are reused sequentially; no concurrent editor/import process touches the input or this cache. No Android build is attempted, and inherited SDK paths are removed from the host test process environment.

Choose `--suite core` or `--suite scene` for a deliberately partial run. Repeat `--only tests/verify_production.gd` etc. to choose explicit tests. The complete declared manifest includes production and legacy saves, construction and stations, resources and gathering, site clearance/occupation/orientation, local water and separate water-surface presentation, early recipe routes, plants/phenology/animals/lifecycle/care/archive, actual imported visuals/animations, profile and icon catalogs, menus, touch, saves/recovery, atlas/geography, bounded scheduling, and render-view/load-ticket regressions. Fixture generators/exporters, benchmark entrypoints, stubs and manual reproductions are listed as exclusions instead of being silently executed as acceptance tests. A newly added or missing test is visible in the report; a full gate fails until new verification scripts are explicitly reviewed and registered. A subset result is labeled `selected_pass`, never a full pass.

## Failure policy and evidence

- A real exit code 0 **and** the registered completion marker are required. Script errors, unexpected Godot errors/warnings, nonzero failure counters, missing tests and deadline expiry fail the relevant gate. A missing source file is recorded rather than silently skipped.
- Each test has a bounded wall-clock timeout; a hung process group receives SIGTERM then SIGKILL. `--timeout-factor` is bounded (0.25–4) and does not disable the test's own internal deadlines. Failure does not stop later independent tests.
- The intentionally malformed threaded-resource regression injects four broken `user://originfall_qa_...tscn` load attempts. Precisely four matching absent-file errors, four absent-resource load errors, eight matching specific parse errors and four matching broken-resource load errors are expected under tested Godot 4.8. These messages must be present in exactly that test, in exactly those counts, and the test must report its patched successful completion. Extra or different errors remain failures. This is not a blanket suppression of loader or parser errors. Update the expectation only after investigating changed engine behavior.
- Raw merged stdout/stderr logs are retained unmodified with per-log SHA-256, byte size, elapsed seconds, actual process exit code, completion marker, expected and unexpected diagnostics. `summary.json` is replaced atomically after import and each test; an interrupted run remains explicitly incomplete. `input-files.json` records the copied files and SHA-256 before import. The source label is supplied by the operator, not proof of GitHub identity; immutable remote verification is a separate build process.
- The six runner unit tests exercise real subprocess timeout and termination, isolation, missing marker, bad exit, unexpected error and warning, exact malformed fixture counts, nonzero failure counters, and raw log hashes.

This is Linux host scene and simulation verification, **not** an Android runtime test, physical-device benchmark, screenshot validation, or FPS measurement. The existing dedicated Android staging/export/static inspection and device smoke tools remain separate. A full host pass does not imply the APK is physically playable. Keep the evidence and exact source identity together when reporting results.

If a gate fails, inspect its actual log, preserve the failure, fix the underlying source or test only with a justified change, and rerun on a fresh source snapshot/output. Do not silence diagnostics or count unexecuted scripts as passing.

## External exact QA evidence
The actual active construction icon test compares imported tile alpha/opaque RGB against the original checked QA manifest outside the Godot project. The first 86-suite core13 isolation run correctly failed just this test (85 passed) because the project copy omitted that sibling file. The runner now copies only the fixed canonical external manifest into the isolated output sibling, validates size/path, rejects symlinks or missing evidence, and includes its SHA in the input manifest. The same unmodified strict test passed in a fresh isolated selected rerun; runner self-tests now7/7. Preserve initial failure evidence and require a complete current rerun. This developer evidence is not included in Android runtime.

The final revision1 candidate additionally includes actual supplemental-flora generation/finite harvest/save compatibility and viewport tests, both animal and priority exterior profile checks, and the bounded decoration budget guard. The two supplemental and decoration benchmarks remain correctly excluded from mandatory regression completion counts; their measured reports are retained separately. The immediately preceding isolated core14 run completed all 92 selected suites with zero failures, including the same unchanged active construction icon check that initially failed in core13 isolation.

## Optional resource-bounded parallel host execution

Serial execution remains the default for automatic CI. On a suitable workstation, add
`--workers 20` to request up to twenty independent test workers. Manual coding CI
also offers 1, 2, 4, 8, 12 and 20 requests. **A requested worker count is not
a guarantee of concurrency.** After import, the runner caps actual workers by the
largest non-mobile test wave, CPU affinity, available RAM (2 GiB per worker plus
1 GiB host reserve), and free disk for independently copied imported trees
(1 GiB reserve). Unknown available RAM falls back to serial. Container memory
limits are considered when visible. These are conservative host scheduling
heuristics, not measured device requirements.

Each worker gets an exact SHA-256-verified copy of the imported project,
including external canonical evidence. One test per writable tree, separate
XDG directories per test, original selected reporting order, and exclusive
mobile test execution are unchanged. `summary.json` records requested and
effective worker counts, resource limits, snapshot identity and copy time.
The scheduler can use up to 20 workers in its isolated synthetic unit test;
reported actual Godot timings must use the effective count. Never claim a
selected pass is full regression coverage or an Android performance result.
