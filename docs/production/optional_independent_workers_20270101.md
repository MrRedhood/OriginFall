# Optional independent-runner two-worker rebase acceptance (host only)

## Exact scope and provenance

The patch is rebased against local `0ec567d1026386ba6cd5064684849a807aae9b9e` and published main `14a66c241c41a2553bbdde1f88630f6184b3359e`. Both base files match exactly by Git object ID (published checked with GitHub contents metadata):

| File | Base blob | Patched blob |
|---|---|---|
| `world_generation/tools/run_independent_regression.py` | fbe516eb7f366d4332daca589d3a2d1a2f9d9f08 | dc0aad3d84d4355c79128a722c5936b56d1ffe31 |
| `world_generation/tools/test_independent_regression_runner.py` | a1790191f6cbad5f9d65173412c2fb6b16404c82 | 08925e11117a3fbf91b283de835eee98169648df |

Patch 24,144 bytes, SHA256 `db1d5ab3fcfd6451ea343368e2425bf14cb067d035c0abd5596f1363e672e4d2`, unreferenced Git blob `9001f582fc9155c540bb8a0d349546e9f289a041`. Runner +162/-25, tests +142/-0; precisely two files, no workflow, asset, gameplay, or branch edits. Clean application and `git diff --check` pass. All 15 unit tests pass (8 old plus7 operational isolation/scheduler/process/mobile/coverage tests).

Runtime-evaluated registration objects compare identically: 419 independent +3 native =422 total test contracts, 18 excluded helpers, 2 external-evidence mappings, 5 suite selectors. No additions/deletions/reorders of these registry values, including latest parent-added tests. AST comparison verifies unchanged `classify`, `isolated_env`, `missing_native_files`, `copy_external_evidence`, `sha256`, `signal_group`, `write_json`; only old functions changed are `main` and `run_command`. Added four logical units: ProcessSupervisor, execute_tests, imported_tree_identity, prepare_worker. Existing gate remains full selected count + no missing/unclassified scripts; marker, timeout and diagnostic rules unchanged.

## Default1 before/after

* Old and new default select identical suites and registration order, fresh import the copied full stage, use a new per-test HOME/XDG/TMP, retain strict logs/exit/marker classification and ordered output. No threaded tests or second full copy in default1.
* Deliberate safety improvement even on default1: mobile source is copied into the fresh runner output and imported there, instead of modifying supplied input. Exact mobile script byte comparison remains; if no mobile project is supplied, original fallback remains, and the actual V1 LOD regression requires ProjectSettings v1 tier (so developer scope cannot silently pass). Existing official workflow always supplies the V1 project.
* ProcessSupervisor now owns each Unix process group, cancels outstanding work on SIGTERM/interrupt/exception, and reaps surviving helpers including after normal leader exit or timeout. Original timeout (TERM, 5s grace, KILL) stays.
* New summary fields: workers, worker_project_paths, test_phase_seconds; worker_snapshot_identity and copy seconds only with the second worker. Existing gates and fields remain. Command paths for actual mobile now point to isolated output/mobile-project.
* With explicit workers2, an identical imported whole-project tree and selected external evidence are copied and SHA-checked before work. One process per private stage; results published in registration order by main thread. Mobile is a serial barrier at original position. No shared writable project tree or per-test environment.

## Actual matching evidence

Pinned Blender4.3.2 + Pillow13.0.0 on exact candidate b6a9cf2b2db7558b37a0ded9fd7f0720d1496fc9, actual V1 generation 84 derived packs/167830508B; 26 citizen expected metadata reproduced, 179 packs and710 verified source blobs, exact legacy stage666. See stage evidence blob `db7b2eb3edc476cfd795ec721b55456bc9c12be1` and actual serial/parallel receipt `63051cdfde6f54fdd60e65e265d7c8da78894312` (SHA256 eb8d10b7f6053e65a5a79aa72693aac81aadb7aa06461d278d634c8d449a0ace). Driver blob `f1ce2be19146ba75fc94ae3ae0918b96dfb30568`.

| Workload | workers1 | workers2 |
|---|---:|---:|
| Actual selected checks, all markers identical | 1915/1915 | 1915/1915 |
| Storage yard named-worker actual session |21/21|21/21|
| Actual camera gestures |54/54|54/54|
| Actual V1 mobile LOD |1840/1840|1840/1840|
| Test phase |28.810s|25.460s|
| End-to-end fresh import/test |409.177s|388.989s|
| Extra worker copy and SHA |0|9.423s|

Both imports strict pass, no unexpected diagnostic, missing scripts, unclassified scripts or missing selected tests; result status selected_pass, not full pass. Ordered markers byte-identical. Original 662-file mobile and1238-file developer inputs unchanged on both runs. Copied imported stages contain every original input file, with only35 Godot WebP import metadata rewrites inside each private copy. Independent worker exact receipt 5376 files/993434708B SHA57ec96ef20e4e4ba8f0d6b055dd6bd5ebd204eee5028830a2a966528e1df1bff. Both input manifest SHA57e4532fce48c8596f41827e14e8df98fbed10fb0937c1ae49034162ae0032e6. Test commands prove actual V1 stage output/mobile-project and parallel camera in worker-2/project. V1 test verifies actual ProjectSettings tier, not just completion string.

Previous same-imported-tree five-suite timing (50,025 checks each) observed test phase104.621→55.078s, summed process-tree RSS ~1.059→1.875GB (+77%, not PSS). That is a separate workload. Current tiny mobile-inclusive subset saves3.35s test-phase vs9.423s copy overhead; total import variability on shared host makes the 20.188s end-to-end difference non-causal. Not physical Android performance or full419-suite measured speedup.

## Risks and future workflow (proposal only)

No full current419-test actual parallel completion has been established. Two workers consume about one extra1GB workspace and can increase aggregate memory/CPU, root host or CI contention, and per-test wall timeout risk; process-group cleanup is Unix-oriented. Isolated stage copies protect input but a test that secretly depends on another test's mutation would expose a failure in parallel. Imported caches are copied and verified byte-identically; absolute-path assumptions by untested scripts remain possible. Any such failure remains a strict failure, not suppression. Scope is host Godot, not 3GB phone certification. Retain serial default and current strict automatic push baseline. Consider one explicitly triggered complete-independent full suite only after current baseline green, compare exact source and source/coverage logs. Do not set workers2 by default without measured benefit and green result.

Potential manual-dispatch-only input in coding-ci.yml (NOT applied):

```yaml
workflow_dispatch:
  inputs:
    independent_workers:
      description: Strict independent regression workers (experimental)
      type: choice
      options: ['1', '2']
      default: '1'
```

For the existing strict step only, add env `INDEPENDENT_WORKERS: ${{ inputs.independent_workers || '1' }}` and validate shell value `case "$INDEPENDENT_WORKERS" in 1|2) ;; *) exit 2 ;; esac`. Append `--workers "$INDEPENDENT_WORKERS"` to unchanged full runner command; preserve strict full independent assertion and artifact upload. Automatic push still serial. Do not alter any other job, native lane, stage or test coverage. This note makes no YAML edit.

### Root integration candidate
Applied the isolated optional runner patch after the separate V1 admission candidate; exact literal registries unchanged (CORE329, SCENE91, EXCLUDED18, NATIVE3, EXTERNAL_EVIDENCE2, EXPECTED1), fresh Python15/15 pass. One optional manual `workflow_dispatch` choice 1/2, automatic push still defaults1; shell rejects every other count, strict completion/count/unclassified requirements unchanged. No manual full CI experiment triggered yet; this is an optional isolated development tool, not Android runtime performance. Exact paired mobile-inclusive results are 1,915 checks per mode, unchanged source files, serial409.177s total vs parallel388.989s on variable shared-host fresh imports; actual test phase28.810→25.460s, 9.423s second-worker copying makes this tiny workload not a net test/copy speedup. Full suite throughput remains unverified.
