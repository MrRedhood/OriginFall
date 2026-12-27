# Bounded ready-decoration batch

Actual seeded startup previously integrated one natural decoration group, one accepted pack completion, one pack request or one flora LOD swap per rendered frame. The revised render-only scheduler keeps all accepted engine load completion/failed-ticket drain, existing cache caps (2 pending pack requests, 8 pack cache, 48 selected meshes, 64 motion views), stale anchor/chunk cleanup and flora task priority. It permits at most three eligible **already warm** group instantiations in one frame, only if the previous operation costs less than 800µs and a 1.8ms soft scheduling window still has at least 800µs reserved for another operation. The second/third operation checks the deadline while scanning the queue and immediately before group creation. Additional instancing requires exact already selected mesh, already prepared motion variant and base R1 for vegetation, at most 32 items, no outstanding flora-swap tickets; it cannot request a new pack, build a cold variant, initiate a swap, or consume missing/failure records. Cold, expensive or no-progress work stops further batching. First operation retains exact existing functionality even on slow devices. A running engine operation cannot be preempted; this is no guarantee of a total frame-time deadline.

No simulation time, life/stock/ownership, seed generation, readiness gate, render geometry, LOD selection, asset IDs, or texture resources changed. This can fall back naturally to one group each frame if actual processing is slow. The batching decision uses wall time solely for render work; final completed visual state and owner data are unaffected.

## Alternating A/B evidence

Actual Godot 4.8 Linux x86_64 headless, shared host AMD EPYC 9V74, identical captured source inputs/assets and same reference planet seed 20261227, game speed paused at tick 0. Same process command and staged imported asset cache except the small decoration function patch. Warm-up before final alternating runs; three A/B pairs in Balanced60 and two in Performance35. All source data/assets and copied import cache files had unchanged modification times since the frozen baseline; compact SHA manifest and exact individual measurements in verification/overnight/decoration_batch_ab.json. This is real host engine streaming, not a physical Android timing/FPS claim.

| Measurement | Balanced60 baseline | Balanced60 batch | Performance35 baseline | Performance35 batch |
|---|---:|---:|---:|---:|
| Median fully settled scene | 4.890 s | 3.196 s | 7.214 s | 3.975 s |
| Faster by | — | 34.6% | — | 44.9% |
| Median decoration calls | 192 | 85 | 189 | 78 |
| Worst decoration call | 6.344 ms | 3.313 ms | 35.328 ms | 8.794 ms |
| Max newly batched call | — | 1.509 ms | — | 1.016 ms |
| Decoration calls > 8 ms | 0 | 0 | 2 | 1 |
| Decoration calls > 16 ms | 0 | 0 | 1 | 0 |
| Worst whole preview _process | 104.369 ms | 104.370 ms | 113.666 ms | 149.649 ms |

All six Balanced and four Performance runs ended with identical exact authoritative hashes, 175 live decoration groups/1,408 unique visible natural IDs, 40 animal entities/8 rendered, and 1,152 authoritative plant entities. No duplicate IDs, missing packs or loader cap overflow. This particular initial site selected R1 at both tested profiles; the separate actual LOD regression exercises R2 and R0.

Measurement nuance: median per-call p95 rises with more work per call (Balanced 0.577→0.696ms, Performance 0.937→2.000ms), while all observed newly batched calls were ≤1.509ms and decoration max/tail counts improved. Balanced worst complete preview frame was unchanged and entirely the preexisting world-worker completion step with no decorations. One Performance candidate outlier had whole-preview cost 149.649ms/full wall interval 310.5ms versus 113.666ms/184.144ms baseline; instrumented context added a terrain chunk and completed exactly one 8.794ms decoration operation (not batching). Thus the added batching work did not produce the outlier; overall host process intervals vary, and device-level stalls remain unverified. Full per-run contexts, including every decoration call >=2ms, are retained. Earlier exploratory runs also showed the same throughput trend before tightening the guard; final numbers are for the exact shipped patch only.

## Regression and reproduction

- Actual bounded guard fixture: 20 checks, 0 failures. Cold group only, max-three warm groups, exact identities, no extra request, failed token handling, oversized group deferred.
- Existing real injected failed-ticket regression: 30/30 (expected loader warnings for intentionally broken scenes).
- Existing actual flora LOD regression: 4,905 checks, zero failures. Real high R0 and low R2 swaps preserve the same MultiMesh identities/transforms, actual fall and quality return.
- Existing living preview: 25 chunks, 40 animals, eight rendered, actual harvested wood 240 and calendar day 2.
- Existing new seed preview: 25/25, natural groups and requests empty, zero missing packs. No altered readiness gate.

Stage source assets and import project normally, then run from world_generation:
    DECORATION_BENCH_VARIANT=B DECORATION_BENCH_PROFILE=balanced DECORATION_BENCH_CAP=60 godot --headless --path . --script res://tests/benchmark_decoration_startup.gd
    DECORATION_BENCH_VARIANT=B DECORATION_BENCH_PROFILE=low DECORATION_BENCH_CAP=35 godot --headless --path . --script res://tests/benchmark_decoration_startup.gd
    godot --headless --path . --script res://tests/verify_decoration_batch_budget.gd

For baseline, use an isolated copy of the exact previous preview source (checksum in JSON) and the same benchmark script, never a runtime flag or modified simulation. Physical Android performance, TCG/ARM latency and actual renderer/GPU throughput require separate validation.
