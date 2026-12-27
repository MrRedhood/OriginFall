# Animal proximity: complete bounded spherical neighbourhoods

The animal ecology owner uses 512-metre latitude bands whose longitude column count changes per band on the spherical planet. Previously it sampled nine points at offsets -512, 0 and +512 metres. That was not a valid cover of the supported 650-metre query, or even short polar queries. Missing neighbors could vanish from a visible wildlife snapshot, and fail to enter real predation, mating, or danger/care checks.

## Corrected ownership and geometry

`game/scripts/animal_ecology.gd` now enumerates the conservative tile cover of the actual spherical cap: the latitude span, great-circle longitude span, and identical per-row column quantization as the existing index. It handles dateline wrap and caps reaching either pole, and deduplicates full longitude coverage. Final membership still uses the same `world.distance_m` and exact requested threshold; the conservative angular margin does not expand the accepted range. Results still sort by distance, then stable actor ID. The query does not generate patches, mutate owners, change actor/asset IDs, or scan the entire population. It rejects invalid or unsupported internal ranges outside 0–650 metres; public rendering still applies its existing stricter snapshot boundary.

In ordinary local areas the search spans at most a few bands and columns. Polar longitude coverage grows only where the bands themselves contain very few columns. All runtime inputs remain bounded by 650 metres; a fixed 1,800-query seeded property check found at most 34 tile keys. The 80-key assertion in the test is a conservative test bound, not a truncation policy. This patch does not deliberately drop a legitimate neighbor to meet a render budget. Existing 24/64 render result limits remain unchanged.

This is a behavior correctness fix, not a new simulation. When the old index missed an actual actor, the corrected result may change a subsequent legitimate owner decision. Existing saves, schemas, persisted identities, resource conservation, and lifecycle parameters are unchanged. Synthetic pole fixtures stress geography only; they do not add polar wildlife to actual native habitat selection.

## Actual verification on Linux/Godot 4.8

- Exact original core15 owner file SHA-256 `a3f1444e29216738e05c7545e69833dc762bb00631d6554c857a2fa414175330`.
- Old source, strengthened reproducer: **58/1,546 expected failures** (exit 1). A real owner-admitted actor at 568.32m across two row boundaries was invisible; the south-pole 55m query had 5 of 27 actual neighbors. A directly admitted synthetic 2.0000002m predator/prey pair failed to execute an actual hunt or consume its carcass.
- Corrected source: **24,948 checks, 0 failures** (exit 0). Includes 1,360 actual owner-admitted synthetic animals across ten localities (equator, dateline, ±85°, near both poles, exact poles); exact independent full-scan oracle for 0/55/60/180/450/650m, result tie order/exclusion/limit, read-only state hashes, complete snapshot/actual atomic file restore, 1,800 deterministic random local tile covers and 12 points each. The true 2m synthetic predator/prey case now records one attack, one death, one meal and exact carcass conservation.
- Existing actual checks passed: animal ecology (native cohort, budget invariance, actual attack/consumption, managed stock, mid-tick save/replay); living ecology (finite grazing, day-285 true birth, preserved baby identity and save); 56 lifecycle; 15 survival; 105 parental care and native baby GLB animation; 11 archive lineage; 600 ecology archive; 365-day exact calendar budget replay; 195 actual living-view boundary; living preview with real wildlife/plants and tree felling; 36 actual renderer pause/movement/calendar tests. Initial isolated test run lacked copied Godot import sidecars; all affected real-view/native-GLB checks were rerun with actual imported assets and passed. Logs record those successes.
- Ten deterministic location-specific owner state hashes are identical under old and new query-only tests. Actual reference scene paused owner hash `e6dc81f5fccc95a069b9f553de9e5b22a6ff03bbe5dd960acec1c057af80eb63` matches previous verified paused rendering.

## Local microbenchmark (tile-key construction only)

Seeded 10,000 geographic inputs, median of three runs per radius, including 10% near-pole locations:

| Radius | Old µs/query | New µs/query | Old mean tile keys | New mean / max keys |
|---:|---:|---:|---:|---:|
| 55m | 49.8612 | 8.3552 | 8.9905 | 1.4772 / 4 |
| 180m | 48.6673 | 9.0465 | 8.9905 | 2.8974 / 6 |
| 450m | 46.7674 | 19.8889 | 8.9905 | 7.623 / 17 |
| 650m | 37.8093 | 24.5573 | 8.9905 | 12.5528 / 34 |

Linux headless microbenchmark on a concurrently used development machine, not end-to-end FPS, Android RAM, or a physical-phone performance claim. No assets or textures are added. The most common biology query (180m) now generally checks fewer keys and avoids the old nine geodesic calculations; the largest visual query correctly examines more where necessary.

Reproduction: `godot --headless --path world_generation --script game/tests/verify_animal_proximity.gd`. Benchmark: `godot --headless --path world_generation --script game/tests/benchmark_animal_proximity.gd`. The saved strengthened baseline reproducer is supplied as evidence, not a passing-suite requirement.
