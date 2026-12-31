# OriginFall — Overnight stabilization and mobile gameplay report
**Verification period:** December 30–31, 2026, IST. This is an Android city-builder, not a first-person game.

## Repository and acceptance
- Repository: [MrRedhood/OriginFall](https://github.com/MrRedhood/OriginFall), public as configured by the owner.
- Development branch: existing `fix/live-placement-tile-quote`; verified changes promoted to `main` only by non-force fast-forward.
- Final verified source: `07495641b0ed300a2bc020c1827d5327bc247da7` (main fast-forwarded after all five final workflows passed). Final documented main: this evidence-only descendant of the verified code (no further runtime modifications).
- No new branches, no force-push, no permanent source/archive deletion, no OriginAI repository changes, no public release. CI debug APK artifacts are not a release.
- Physical 3 GB ARM phone performance remains unverified. This is not a claim that all assets are playable or that the game is production-ready.

## Acceptance gates and changes
| Phase | Exact accepted evidence | Changes relative to prior phase |
|---|---|---|
| 1. CI and manifest | [291 strict suites](https://github.com/MrRedhood/OriginFall/actions/runs/52794310366), commit `fdfe0c787ba11ee308ce8ae4fc262ff9536d3c87` | 4 files, +111/−5 lines, 2 commits |
| 2. Livestock, catalog, LOD | [293 strict suites](https://github.com/MrRedhood/OriginFall/actions/runs/52808091615) and all Android/integration lanes, `5cf90050e52ab44e26d73dfa2b6a60f0eb43076d` | 51 files, +3,599/−100 |
| 3. RAM, save and telemetry | [298 strict suites](https://github.com/MrRedhood/OriginFall/actions/runs/52824000784), [V1 Android](https://github.com/MrRedhood/OriginFall/actions/runs/52824000778), `9472efce1a22c5bee10be250eb228207fc0b7312` | 70 files, +6,636/−271 over 2 commits |
| 4. Logistics, crises, planning, packs | [315 strict suites](https://github.com/MrRedhood/OriginFall/actions/runs/52840333491), [corrected V1 Android](https://github.com/MrRedhood/OriginFall/actions/runs/52845671310), source `83fc6af9a2d58ee3b1bb34cb4dd1e4ebd767bd1c` | 78 files, +9,245/−203 including verified documentation |
| Supplemental polish | [319 strict suites](https://github.com/MrRedhood/OriginFall/actions/runs/52858323226), [V1 Android](https://github.com/MrRedhood/OriginFall/actions/runs/52858323365), [developer Android](https://github.com/MrRedhood/OriginFall/actions/runs/52858323338), [native integrated Android](https://github.com/MrRedhood/OriginFall/actions/runs/52858323394), [host integration](https://github.com/MrRedhood/OriginFall/actions/runs/52858323270); all success | 52 files, +48,139/−61 lines over 3 commits; includes exact archived recipe fixture and test evidence, no changes to asset/archive paths |

The original failing late-stage Phase 1 camera assertion was reproduced over the HUD instead of the actual intended world point; the test now uses a genuine unobstructed picked entity. The same-second ETC2 sidecar import issue and a delayed citizen visibility observation were repaired without weakening actual checks. Phase 4 rendered planning initially reused a prior async-menu save; a fresh XDG test environment preserved the guard. Supplemental V1 initially omitted the exact 842-recipe fixture from sparse checkout; the exact archived Git blob is now included and checked before geometry work. Original supplemental full test result 318/319: one stale hard-coded station count (690→691 for the legitimate kiln recipe). The strengthened oracle checks the exact prior digest, every full original recipe dictionary and only the one intended additional kiln binding; actual local corrected test 600/600 twice and added to fast CI.

## Assets and actual gameplay catalog
- 4,243 registered primary visual IDs, plus 32 juvenile identities = 4,275 indexed. Original archive and authoring assets retained.
- 2,360 construction definitions: 815 owner-backed mechanisms, 1,545 reference-only (1,507 generic exteriors). Reference-only designs remain inspectable but do not pretend to operate or appear as working unlocked V2 buildings.
- 815 operational roles: 519 homes, 146 processing, 58 storage, 54 civic, 6 farm, 6 livestock, 7 lighting, 7 surface collection, 5 water, 3 training, 2 safety, 1 road, 1 path.
- Operational by era: Stone 55; Neolithic 587; Copper 18; Bronze 56; Iron 0; Classical 43; Medieval 4; Industrial 32; Modern 19; Space 1; Far Future 0. This is a foundation, not a complete advanced civilization economy.
- Final catalog: 850 implemented conditional resource routes, 1,731 reference-only of 2,581; 743 executable recipe bindings, 100 reference-only of 843; 87 playable research families, 6 reference-only of 93; 27/11 production tech tokens. Twenty thousand technologies and 500 branches are architecture targets, not implemented counts.
- 613 abstract acquisition witnesses. 93 operational building definitions still have unwitnessed inputs (lime mortar 56, glass 38, concrete 32, structural steel beams 32, rebar 6, wrought iron 4, bronze 3, aluminum 2, overlapping counts). Exact 93-definition backlog is recorded in `catalog_backlog_20261231.json`; the actual current compiler passed 13,583 checks.

The exact final independent suite ran 319/319; 253 scripts printed explicit counters totaling 538,944 checks and 66 used other completion receipts. No missing/unclassified scripts. The original root baseline Astra revision 079626ba → final source comprises 11 commits and 201 changed paths, 117 added paths and zero removed paths; no changes under asset/archive paths.

## Simulation features verified
- Finite seamless 1,500 × 1,500 km square = 2.25 million km², 22,500 addressable 10 km regions; render window 8/10/12 km with hard maximum 12, origin shifts, deterministic terrain and bounded region equations. At most 25 detailed and 36 coarse loaded chunks in tested pan sweeps. No claim that every inhabitant is a full individual AI offscreen.
- 30 initial independent settlers (10 men, 20 women), identities, families, birth/death, survival, professional autonomy, education, research, OriginCoin, taxes, building placement, season/weather-sensitive crops; existing independently tested native OriginAI integration separate from the local independent authority.
- Six genuine adjustable livestock plots with habitat-based discovery/capture and assignments, feeding/water/grazing, reproduction and finite goods: 600-day fixture, 15 admissions, 12 births, 197 milk, 505 eggs, 14 wool, 8,965 receipts, 6,812 forage grown and consumed. 33 product routes; veterinary care, animal transport trade, complete veterinary/slaughter/neonatal systems remain partial.
- Actual same-owner regional freight: 12 km depot route, finite capacity, storage reservation, travel delay from weather, spoilage/return, actual OriginCoin fee, save/replay and invalid history rejection. Not diplomacy or independent-civilization trading.
- Actual crises: 35-day unsafe-water fixture 164 illness-person-days vs 73 with 192 real washing visits; 12 drought days→20% crop loss; 8 voluntary strikes under tax; maroon tax policy review changes real tax rate, never mind-controls citizens or invents criminal conduct.
- Blueprint planning: copy, rotate and review up to 24 exact sites (not copied stock, labor or inhabitants), ordinary construction; bounded 81-cell local coverage produces 324 triangles/181 terrain samples. Actual Android Plan/Inspect/Close touches at 640×320.
- Wilderness multiple search queues (8 bounded, no duplicate shifts); finite granite and limestone without displacing prior sources; wheat harvest includes straw from actual owned grain cycles, not arbitrary grant.
- Actual limestone downstream: 66 finite limestone + 6 granite acquired, cost 50+5 for actual Stonecutting Workshop finished day 46, then 10 limestone→8 blocks; real paid roof tiles at existing pottery kiln, exact old catalog preserved. Fifty roof tile material gaps now witnessed but other overlapping requirements remain.
- Paid density redevelopment: real 4-bed same-12×10 shelter replaced by ordinary planned 8-bed house, 109 OriginCoin paid, exact 20% eligible salvage, enough other housing, 36 beds before, 32 during, 40 after actual completion day 53. Existing old material/payment records retained, not instant same-ID morph. Full component owner JSON exact; ordinary six historic save migrations pass.
- Close camera 5m minimum (host gesture test) and actual tap follows selected citizen; automatic close follow 38→12 m, current movement and actual resident name, visible 180×48 physical pixel stop on compact device. Actual ADB checks the same resident, target/offset error 0, stops, closes profile and opens a fresh settled world map. Moving-worker and manual pan cancellation separately verified on host.
- Four optional data-only existing-asset collections with manifest validation, disabled by default; no executable mods or unapproved new simulation authority.

## Android and performance
V1 regenerates 174 approved packs, 221,781,168 raw GLB bytes (373,370,576-byte legacy stage is a direct comparison, about 40.6% lower raw pack bytes), verified 462 ETC2 files 89,495,472 bytes versus 645,775,968-byte RGBA8 equivalent. These numbers are not measured GPU allocations or APK extracted size. No new model art was needed.

Active V1 human LODs (26 archetypes, 78 tiers): R0 2,099–2,100 triangles, R1 476–500, R2 139–140, four visible R0 at most. 96 real clips, 127,327 skin samples, 180,837 actual import checks; the 112 non-admitted original archetypes remain a separate legacy asset set, not claimed optimized. 34 admitted fauna and 20 vehicles get low-tier derivatives under their target budgets. Original art retained.

Controlled Linux measurements:
- Citizen projection 100 paired workloads, 256 living/1,024 lifetime: 890,199→104,446 µs (88.27% less); temporary static allocations 899,316→50,844 B (94.35% less), exact hash.
- Building housing/worksite queries 5,949.064→602.825 ms cumulative (89.87% less); unchanged refresh 610.301→208.569 ms; batch synchronization 55.854→0.140 ms; workshop 1,242.801→323.837 ms. Host peak RSS down 18.45 MiB in the measured 256-person/1,024-building/48-batch fixture, not phone memory.
- Unchanged 2,581-stock-ID HUD polls 400→1 snapshot, cumulative median 1,166,571→3,164 µs.
- Actual full Session six-pen owner reconciliation 264.299→45.171 ms (82.9% less); complete restore 2.383→2.141 s (10.2% less), same authoritative hash. Existing history all preserved.
- Actual final pan sweep 69/69, 13 positions, 698–2,139 ms settle on shared host, at most 25 detailed + 36 coarse chunks, no population/stock change. Extended 60/60/180s host soak 72/72, 383 days, real visible resident count up to31, sampled process PSS 492,083–511,935 KiB after startup, p95 35.179/43.093/37.959 ms. Headless is not screen FPS; actual high-speed request may be budget-limited.
- Synthetic regional scale: 49,714 checks across all 22,500 regions with 225,000 synthetic aggregate inhabitants, exact deterministic hash by budgets128/2048, two days, 6,754,665-byte save. Not 225,000 live individual NPCs.

**Final exact V1 APK startup measurements** (actual emulator, not physical hardware):

| Environment | Recorded process PSS KiB | Startup ms | Startup process p95 ms |
|---|---:|---:|---:|
| Android 7 API24 native x86_64 | 455,516 | 38,569 | 160 |
| Android 11 API30 native x86_64 | 592,377 | 28,832 | 71 |
| API30 translated ARMv7 | 664,878 | 42,362 | 89 |
| API35 translated ARM64 | 883,122 | 75,135 | 88 |

PSS is the recorded total process sample, not a continuous memory peak. All eight developer/V1 actual runtime touch paths passed, including named citizen label and 180×48 stop. The final separate QA-only API24 3GB x86_64 emulator recorded 72/72 with requested speeds 1×/8×/120×, 15 seconds each: process p95 157.890/182.423/233.341 ms, p99 208.471/505.941/424.656 ms, sampled PSS 417,413/418,488/418,619 KiB, peak draw submissions 343/343/329, engine-reported VRAM around37.9MB. Actual days advanced 1/2/3; this software emulator run was slower than prior samples and not evidence of device FPS or literal speed multiplier.

**Debug artifact links:** [ARM64](https://github.com/MrRedhood/OriginFall/actions/runs/52858323365/artifacts/18286231717), [ARMv7](https://github.com/MrRedhood/OriginFall/actions/runs/52858323365/artifacts/18286586138), [x86_64](https://github.com/MrRedhood/OriginFall/actions/runs/52858323365/artifacts/18286715738). These are CI artifacts, not public releases. ARM64 APK SHA256 `d8d67cdca22568aca597a3efa4972e92a4138298622c4c3d6c290a9803ff4c93`.

Physical device: API24 software emulator 3GB guest and translated ARM tests are real APK execution, but not a physical ARM phone. No sustained 35–60 FPS guarantee, no thermal/battery certification. Reported emulator process interval and VRAM fields are separate measurements. No fabricated hardware results.

## Persistence and blockers
- Six genuine historical save generations, 1,833 migration checks; corrected pre-research entitlement overgrant, old livestock ownership adoption, exact old catalog history through 20 pinned ancestors. No fabricated material/inhabitant recovery.
- Living population cap 256 and lifetime identity cap 4,096 current independent mode. Global production receipt cap 100,000, owner histories also bounded (livestock 50,000 etc.). At six-pen workload ~15 receipts/day alone, the ceiling can stop a working city before 35 game years; do not simply increase caps or discard receipt history. A non-lossy compact archive/journal with exact owner references and atomic day-boundary checkpointing is the next critical architecture task.
- 1,545 construction designs still reference-only, 93 operational plans still missing material chain witnesses, high eras especially unfinished. Full livestock services and logistics between independent civilizations remain partial. No diplomacy/warfare/new world feature counts added.
- Native OriginAI integration tested as existing option; independent mode is a separate simulation definition. No changes to OriginAI repository.
- Physical Android 3GB device, long thermal soak, large real-population performance, literal 120× sustained simulation, and hundreds of operational buildings/advanced economy chains still require further verified work. This is not production-ready.

## Manual 3GB Android device checklist
1. Install the verified **debug player V1 APK** matching CPU ABI (ARM64 if the phone supports it), from final workflow artifacts, not QA-only package. Record exact device, Android version, RAM/temperature and commit; no public release published.
2. Begin with Performance/low preset, fixed 60FPS cap, compare auto separately. Start a functioning settlement with adequate food/water/shelter; save first.
3. Use Benchmark overlay 15/60/180-second samples at 1×, 8×, 120× and each supported 8/10/12 km window; compare 35FPS 28.6 ms vs 60FPS 16.7 ms frame interval targets. Do not use unsupported 16 km.
4. Pan/zoom across neighborhoods, test corner maps and return to camp; tap citizen, inspect real name/activity, zoom to 5m, follow travel and stop by touch/manual pan; check roster, stock, population, LOD, map and no missing ground. Test construction, blueprint and pasture/resource collection, save/reload.
5. Repeat after 10–15 minutes and during 60/180 s accelerated stress; watch OS termination, sustained frame spikes, thermal degradation, PSS (if authorized ADB), reported VRAM and draw calls. Use Copy report if phone-only. No desktop required for in-game report.
6. Do not interpret emulator translation or host headless samples as physical FPS. Report any physical measurements to enable device-specific tuning.

## Reproducible evidence
See `docs/production/continuity_and_acceptance.md`, `stabilization_phase2_ci_20261231.json`, `stabilization_phase3_ci_20261231.json`, `stabilization_phase4_ci_20261231.json`, `supplemental_combined_local_20261231.json`, `supplemental_ci_20261231.json`, `follow_label_polish_20261231.json`, `receipt_owner_index_20261231.json`, `materials_closure_20261231.json`, and `city_density_redevelopment_20261231.json`. Final exact acceptance evidence `final_acceptance_ci_20261231.json` and `catalog_backlog_20261231.json`, strict artifact [18287487674](https://github.com/MrRedhood/OriginFall/actions/runs/52858323226/artifacts/18287487674).

## Post-promotion main branch confirmation (05:42 IST)

All five fresh actual main-source workflow runs also completed successfully: [319/319 independent and coding](https://github.com/MrRedhood/OriginFall/actions/runs/52863545700), [V1 Android](https://github.com/MrRedhood/OriginFall/actions/runs/52863545718), [developer Android](https://github.com/MrRedhood/OriginFall/actions/runs/52863545662), [native integrated Android](https://github.com/MrRedhood/OriginFall/actions/runs/52863545756) and [host integration](https://github.com/MrRedhood/OriginFall/actions/runs/52863545738). The fresh strict report [artifact 18289334485](https://github.com/MrRedhood/OriginFall/actions/runs/52863545700/artifacts/18289334485) had identical 1,096-file input manifest digest and 538,944 explicit checks across 253 scripts, plus 66 other successful completion receipts. No missing/unclassified scripts. This is an independent second exact-source pass, not a physical device result.
