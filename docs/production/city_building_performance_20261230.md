# Building projection and worksite performance — 2026-12-30

Phase 3 host verification; this does not certify a physical low-memory Android phone.

## Measured changes

- Keep the existing construction owner and full public/save APIs; introduce compact copied scalar visual identities and workshop selector rows. No mutable authoritative dictionaries leave the owner.
- `resident_sites(limit)` returns the exact deterministic prefix; the default returns the previous full worksite list. Simulation assignment, wages, materials, recipes and retirement remain unchanged.
- Use the existing conservative metric spatial index for housing capacity, with safe fallback for other providers. Preserve exact operational and center-distance checks. Avoid full per-building bills for immutable roles, wear, radius and labels.
- Cache at most 48 ID/distance pairs for the exact unfiltered stationary-camera center/radius/limit. Configure/restore and occupation membership/position changes invalidate it. Current visual condition, construction status and geometry are projected anew on every call. Moving/filtered queries retain the conservative broad phase.
- Static building presenter compares exact mesh/material resource identity, transforms, asset roles and guard settings. Unchanged batches skip row/group reconstruction as well as GPU updates. Movement, LOD, reconstruction, rebasing, removal and changed guards still submit real work; rejecting a batch restores individually rendered buildings.
- Workshop caches local immutable definitions per binding and camp state, not live research, stock, site or selection. Generic external providers keep their fresh-snapshot behavior.

## Reproducible host comparison

Baseline: `5cf90050e52ab44e26d73dfa2b6a60f0eb43076d`. Candidate: the Phase 3 building-only patch, isolated from other concurrent changes. Godot `4.8-stable (official)` headless host `Linux x86_64`, `AMD EPYC 9V74 80-Core Processor`, 9 logical CPUs visible. Both had the exact same imported/staged assets, compiled source benchmark and deterministic synthetic suitable-terrain provider. Three fresh processes per variant, alternating order, all observations retained. The host was shared with concurrent development, not a dedicated hardware lab.

Actual 256 resident registry, 1,024 accepted nonoverlapping tile constructions, 960 completed through finite input/crew ledgers and 64 outstanding crew-bound projects; 48 authored buildings in four actual MultiMesh buckets. These are not 1,024 simultaneously rendered objects. Workshop includes all 2,360 construction plans and every placed selection, without declaring reference-only assets playable.

| Workload | Calls | Baseline total (ms) | Candidate total (ms) | Reduction | Baseline/candidate p95 (ms) | Baseline/candidate p99 (ms) |
|---|---:|---:|---:|---:|---:|---:|
| Housing, worksite, workstation and homes reads | 120 | 5949.064 | 602.825 | 89.87% | 56.462 / 6.587 | 90.863 / 7.034 |
| Local visible projection | 120 | 247.783 | 45.595 | 81.60% | 2.907 / 0.497 | 3.295 / 0.604 |
| Whole unchanged building refresh | 120 | 610.301 | 208.569 | 65.83% | 7.059 / 1.983 | 14.228 / 2.840 |
| Isolated unchanged batch sync | 120 | 55.854 | 0.140 | 99.75% | 0.502 / 0.002 | 0.561 / 0.003 |
| Immutable visual catalog projection | 12 | 1027.795 | 810.985 | 21.09% | 109.817 / 85.747 | 109.817 / 85.747 |
| Workshop refresh | 12 | 1242.801 | 323.837 | 73.94% | 201.932 / 31.428 | 201.932 / 31.428 |

The table is median of the three per-run totals/percentiles. Percentiles refer to each listed operation, **not frame times**. The isolated batch sync is included within full refresh and must not be added to it. Candidate had one actual accepted batch submission and 240 unchanged skips in every sample.

| Memory/time measure | Baseline median | Candidate median |
|---|---:|---:|
| Static memory before workload (bytes) | 247,644,439 | 245,152,308 |
| Static memory after workload (bytes) | 247,660,623 | 245,163,500 |
| Godot static peak (bytes) | 266,799,423 | 258,175,306 |
| Linux child peak RSS (KiB) | 376,824 | 357,932 |
| Whole benchmark wall time (s) | 17.051 | 10.995 |

Static peak difference 8.22 MiB. Host peak RSS difference 18.45 MiB. Godot static memory and Linux RSS are different metrics, neither is device PSS nor GPU allocation.

All six processes returned success with no error markers. Baseline 89/89 checks each, candidate 111/111 each. Exact matching hashes across all six:

- Benchmark source SHA256: `abdc38e0cf21c3fa7bd9f66d4ad9307a6c35e59191cca6bb3167c553d5be0f1d`
- Construction + finite stock + survival authoritative state SHA256: `bf4f54cc1c9ba4c878d1e58bf640382b731355d77d70d15ad448bb32a0b2997a`
- Rendered inspection/view snapshot SHA256: `c282b45b90297dc1eb41bf00b67f0f01a32c4a1c137c65946e049e7880062d57`

Raw observations and host metadata: [`city_building_performance_20261230.json`](city_building_performance_20261230.json). Rerun on two equivalent imported project stages by copying the current benchmark GDScript into both stages and invoking:

```sh
python world_generation/tools/benchmark_building_performance.py --godot /path/to/godot \
  --baseline /path/to/imported/pristine_baseline \
  --candidate /path/to/imported/candidate \
  --baseline-revision 5cf90050e52ab44e26d73dfa2b6a60f0eb43076d \
  --candidate-label phase3-building-optimization --runs 3 \
  --output /tmp/building-performance.json
```

The host runner rejects nonzero exits, missing/error markers, incorrect workload sizes, mismatched source hashes or state/view hashes. `benchmark_city_building_perf.gd` is also an explicit strict independent regression suite. Dedicated QA validates zero changes to all 64 worker assignments, preservation of the selected workshop item, fresh material/progress projections, cancellation invalidation, guard fallbacks, moving-sector transforms and mutable-copy isolation.

## Focused QA

- Static batching: 20/20, including true no-grouping skip, changed guard fallback and restored batch, movement.
- Local building view query: 251/251, including conservative distance/ranking parity and exact stationary cache after real material-backed progress and cancellation.
- Building view boundary: 48/48, including compact data mutation isolation.

## Limits

Host-only and synthetic benchmark, not physical ARM device performance. Dynamic rendering, camera sweeps, 1×/8×/120× accelerated soak, thermal, actual GPU memory and Android peak PSS still require the independent telemetry/device harness. No promise of frame rate or no-oom behavior. The building candidate alone does not raise citizen or simulation caps; no archive/assets were deleted or changed. Other Phase 3 changes must pass combined CI before production acceptance.
