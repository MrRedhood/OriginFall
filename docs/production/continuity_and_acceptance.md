# OriginFall — Session continuity and mandatory acceptance checklist

This is a decision and working discipline for Dot when context is lost or a task resumes. **Planning only until explicit user authorization to begin implementation.** Do not implement assets/game code merely because this file exists.

## Start each work session

- Read root INSTRUCTIONS.md and production START_HERE.md first, latest committed changes and last continuity checkpoint. Verify current main HEAD, desired milestone, exact owner authorization, blockers, pending tasks and known defects. Preserve existing working functionality.
- Read relevant original source by ID and exact source range from design routing index; use original catalog as evidence, not generic templates or quarantined retrofit. Check manifest/hash if compressed, reference related categories and overlap ledger. Do not treat a planning example as empirical data. Follow new owner decisions if they override old generic thresholds, and document the override.
- Select one testable end-to-end work unit; specify expected user-visible behavior/actual state transition, failure modes, dependencies, source IDs, design diversity signatures, asset performance budget and tests before coding. Avoid partial features and isolated placeholder buttons.
- Confirm where changes belong (exact existing main, checked nonforce; no uncontrolled publication, release, secrets or destructive writes). No changes to unrelated project/repository. Work on reversible changes within already-authorized scope.

## Before creating an asset

Read full original record, establish canonical mapping and function/era/biome/geometry/site; compare closest existing designs, justify modules and visible differences, keep editable source and provenance; produce low-cost variants/LODs and actual game/readability test. For inventory-only/internal abstractions no detailed model. Record source hash and part/asset version, geometry and texture budget, contact-sheet review and exceptions. Reject inconsistent historical/biome design, duplicated cosmetic-only count or unsupported technology. Save original planning IDs even when common runtime archetype is used.

## Before marking a feature complete

1. Actual source code or data and actual usable asset exist (after explicit start). Correct canonical ID and typed data connections. No giant generic placeholders.
2. Real gameplay entry point works, including expected failure handling, save/load, pause/resume, related UI interaction, Android touch and accessibility.
3. Unit/integration tests for input/output conservation, reference resolvability, event order, deterministic replay, camera/FPS/SLOD invariance, invalid operations and persistence. Resource/technology data checks before game asset expansion. No fake success from animation, mock result, empty source or bypassed test.
4. Validate art in actual game at minimum visual quality and representative density; record FPS/1% low, p95/p99 CPU/GPU, peak PSS, memory/thermal, loads, touch and relevant scenario. Android7/API24 functional verification plus actual physical 3 GB old hardware performance proof. If measured target unmet, diagnose and optimize; don't claim passed. Cap high-end embellishments until minimum tier passes.
5. Independent review or additional reproducible QA where available; rerun affected tests, preserve current working functionality. Record exact commit, build/run/seed, device, tests passed/failed/skipped and limitations. Deliver only validated milestone result with exact remaining tasks.

## Checkpoint template (create/update actual continuity file only after authorized development)

- Date, user authorization, active milestone and exact main/source version.
- Completed systems + canonical IDs and asset fingerprints; why choices were made; real test evidence and source references.
- Current outstanding requirements, known bugs, blockers, unresolved assumptions, risks, approved visual reuse and semantic alias decisions, pending tests; no passwords/API keys/private signing material.
- Performance by device/OS/GPU/ABI/build/preset/scene/seed; 35–60 baseline target vs measured outcomes, 60+ only measured. Regression baseline and budget changes.
- Next smallest coherent unit, files and source records to read, dependency ordering, precise acceptance conditions, no repeated implementation.
- On pause or stop: save safe coherent work, update status honestly, stop any unauthorized continuous work. If new user directions arrive, update root instructions and precedence.

## New planning sources

Preserve exact originals, byte lengths and SHA-256, avoid duplicates, record any quarantined conflicts; use subsystem-specific files not the huge master plan. Add all new file paths and intended later use to root INSTRUCTIONS.md; update relevant canonical registry/overlap/routing index. New IDs must not renumber old ones. Crosswalk shared entities rather than double-counting them. Use separate notes for draft, approved, implemented, verified, blocked. No game code or assets until explicit authorization.

## 2026-12-30 • Live placement regression

Branch `fix/live-placement-tile-quote`, commit `03358ee6`. Updated `world_generation/game/tests/verify_real_live_placement_touch.gd` to derive expected tile coordinates from the camera, wait for the requested rotation and retain both marker assertions. No gameplay change. Source readback passed. Main job 163084157443 failed four waits before this change. Recheck normal and slow frames in Godot 4.8. Branch pushes do not trigger main CI.

## 2026-12-30 • Research catalog totals

`game/scripts/settlement_research.gd` indexes unique grant and recipe IDs on rebuild. Queries expose those totals, building gates and purchased family counts independently of filters. Added actual catalog assertions in `game/tests/verify_city_calendar_research.gd` under `world_generation`. Godot 4.8 isolated two-family test passed shared IDs, paid purchase, one-row pagination, empty search results and index reset. Full city fixture pending.

## 2026-12-30 • Research details panel

`world_generation/game/scripts/world_hud_layout.gd` displays purchased families and catalog coverage in the existing scrollable details, including empty searches. `verify_virtual_game_entry.gd` checks the new settlement panel. Standalone Godot 4.8 formatting and missing-data checks passed. Next run full menu, research, placement and Android touch checks. No new building or technology content claimed.

## 2026-12-30 • Branch validation

Started [coding and independent CI run 55](https://github.com/MrRedhood/OriginFall/actions/runs/52701207737) at `ebaf4572`. Branch concurrency separated from main in `.github/workflows/coding-ci.yml`. Restore the original trigger before merging. Results pending.

## 2026-12-30 • Research unlock guidance

`world_generation/game/scripts/settlement_research.gd` and `world_hud_layout.gd` show remaining era, prerequisite and RP shortfall on paged rows. Purchases still use the ledger. Extended calendar and virtual entry tests. Godot 4.8 passed isolated ledger and extracted HUD controls for blocked, ready, purchased and empty results. Production workflow restored in `14004ab5`. Run 55 predates this guidance.

## 2026-12-30 • Full-game research and placement checkpoint

[Run 57](https://github.com/MrRedhood/OriginFall/actions/runs/52701636627) passed after restoring Godot import omitted in focused run 56. Calendar fixture 376/376, full V2 game entry 177/177, live placement touch 16/16. V2 reported 750 construction definitions, 707 gated buildings, 80 research families and 20 branches. The smaller calendar fixture reports 69 families, 15 branches, 103 gates, 520 linked recipes and 36 grants. Keep these scopes separate. Production workflow restored unchanged.

## 2026-12-30 • V2 link audit

Added distinct grant and recipe counts plus building-to-family ownership verification in `world_generation/game/tests/verify_virtual_game_entry.gd`. Reports starter entries separately. Validate via the staged V2 entry test.

## 2026-12-30 • Verified full V2 coverage

[Run 58](https://github.com/MrRedhood/OriginFall/actions/runs/52702162247) passed 179/179. Full V2 has 39 unique family grants, 8 starter entries and 520 distinct linked recipes. Building gate ownership matched. Standard and slow live touch both passed 16/16 in run 55. That run subsequently failed downstream stock hints for PFS-000006 and PFS-000008.

## 2026-12-30 • Regional stock guide assertions

`verify_late_regional_processing.gd` previously required exactly one recipe per stock. Verified PFS.json has two fig routes, four tamarind routes and one each for passion fruit and Brazil nuts. Assert exact sorted IDs and retain the nonempty usage check. No stock or recipe edits. Focused regression pending.

## 2026-12-30 • Regional guide verification

[Run 59](https://github.com/MrRedhood/OriginFall/actions/runs/52702771979) passed all 175 checks, including seven regional processing operations through day 29 and exact downstream links. The original CI workflow is restored. Next run both complete suites against this revision before release. Earlier run 55 is historical and excludes the updated stock assertions.

## 2026-12-30 • Combined regression dispatch

[Run 60](https://github.com/MrRedhood/OriginFall/actions/runs/52703203748) scheduled for both original suites at 8240da4e with all code changes included. Check both jobs before merge. No release or physical device validation.

## 2026-12-30 • All construction plans

Added All plans to the research-enabled build browser with available cards first and locked requirements searchable. No era or material bypass. Added coverage and clinic checks to verify_virtual_game_entry.gd. Only construction definitions have placement rules. Validation pending.

## 2026-12-30 • Seeded animal discoveries

Animal ecology uses the crop grid with a separate deterministic 10% candidate roll, climate filtering, one adult per qualifying site and an existing managed admission receipt with zero supplied feed. Reports up to three live unowned animals within 160 m. No species, stock or coordinates supplied by the player. Session guard mirrors seed search. Validation pending.

## 2026-12-30 • Animal search control

Cultivation now offers Search wilderness for animals alongside seeds. The planet preview resolves position and day, rejects extra fields and reports sightings. No automatic pasture transfer.

## 2026-12-30 • Pasture requirement correction

Owner clarified that only citizens may capture and bring animals home. Scouting now returns tracks and existing wild sightings only. Building operation requires a live animal delivered to its home pen. A complete but empty pasture stays inactive. Supersedes earlier direct discovery behavior.

## 2026-12-30 • Citizen pasture expeditions

Selected-cell search now requires a completed pen. A free named adult searches the chosen wilderness cell, captures a suitable animal on a later shift and escorts it back on a third shift. Live count stays zero until delivery. Trip stored with the session. One active expedition, sampled 1.5 km dry route and 14-day interruption timeout. No automatic search or direct player capture. Validation pending.

## 2026-12-30 • Remaining exterior index

All plans now includes view-only building, facility, household, water, lighting and infrastructure profiles after registered plans. Reuses the validated guide index and virtualized card window. No fabricated functions for models lacking construction definitions. Added tests for unique coverage and the citizen expedition sequence.

## 2026-12-30 • Model roster and building coverage

Run 62 verified 182/182 entry checks, 2,360 unique cards and 750 build plans. Animal distribution failed because the V2 world also uses the shared V1 roster guard. Replaced the blanket exclusion with per-model admission checks. Only staged species are eligible.

## 2026-12-30 • Staged model distribution

Run 63 found nine adult models across seven species. The test pen was initialized below the construction condition threshold (1,000 versus minimum 3,000). Corrected the fixture to 10,000 and asserted structural readiness separately. Added a duplicate receipt check.

## 2026-12-30 • Verified discovery and escort

[Run 64](https://github.com/MrRedhood/OriginFall/actions/runs/52708105021) passed 3,077 checks across 2,500 cells including seed regressions, search without a pen, no available worker, capture, interrupted escort, actual delivery, duplicate rejection and ecology reload. Tests inject a completed 10×10 pasture and pass a real resident ID directly into daily shifts. Full autonomous scheduling, mid-trip save/reload and Android travel visuals remain unverified. [Run 62](https://github.com/MrRedhood/OriginFall/actions/runs/52707036322) separately passed 182 game entry checks. Staged livestock species include sheep, horse, goat, pig, chicken, cattle and duck. Turkey and ostrich require additional roster models.

## 2026-12-30 • Full domestic search pool

Expanded habitat candidates to all 21 domestic species including companion animals. Full packs use the existing managed bindings. Reduced V1 packages remain restricted to their bundled models. Native wilderness roster and digest unchanged. Area selection and crew integration follow.

## 2026-12-30 • Area resource sources

Loose stock now owns replenishing branch and cobble sources plus seeded crop and herb sites. Uses the existing stock ledger, limits, ecology clock and receipt validation. One-day common stock regeneration, 30-day crop and herb regeneration. Searchable dry land only.

## 2026-12-30 • Area work orders

One queued rectangle, 1–6 cells per side. Available adults are filtered against real work and service assignments before leisure. One cell per worker, excess workers share. Wood and stone collected on every eligible cell. Other requested resources may miss. Animal finds enter the existing capture and return stages. Area orders persist across saves. Validation pending.

## 2026-12-30 • Touch search selection

The V2 Cultivation panel now selects wood, stone, seeds, crops, herbs or domestic animals. Tap or drag terrain for a 32–192 m rectangle, preview the footprint and confirm. Legacy direct buttons hidden in this world UI. Test coverage pending.

## 2026-12-30 • Crew and selection checks

Run 65 confirmed 30 idle adults, 8 branches and 8 cobbles. Corrected the save test to provide the scene-owned camera and regional population. Added coverage for six actions, real terrain tap, preview resize and cancellation. Expanded the distribution test for rare warm habitats.

## 2026-12-30 • Growing search workforce

Use the current survival roster and family age on the shift day, including the exact 18th birthday. Exclude withheld, dead, occupied, assigned and not-yet-joined residents. No opening population or 32-worker cap. Smaller crews cover multiple cells. Extra workers share the same finite sources.

## 2026-12-30 • Search menu availability

Run 67 passed 3,087 wilderness assertions including all 21 species on full packs and both queued and completed stock reloads. One live scene visibility assertion failed during transient view refresh. V2 selection now stays available while the authoritative send guard still checks readiness. Added a 100-resident synthetic growth test.

## 2026-12-30 • Verified growing crews and tap selection

[Run 68](https://github.com/MrRedhood/OriginFall/actions/runs/52711611826) passed 3,090 wilderness checks and 186 virtual game entry checks. Synthetic second generation reached 130 eligible adults. With one each assigned, withheld, deceased and busy, 126 remained eligible. Full-content habitat samples found all 21 domestic species. Tap selection, drag, cancel, queued save, reload, wood and stone receipts verified. Daily simulated shifts, no new walking animation. One active order, one escorted animal at a time. Reduced V1 roster and physical Android performance not validated by this run.

## 2026-12-30 • Android domestic coverage

The V1 staging script adds only missing managed adult models from the checked animation registry. The renderer uses R1 for these search-only packs, including static distance batches. No native roster expansion. Measured the extra canonical R1 models at 296–490 triangles each. Both tiers now require all 21 species in the wilderness check. Export validation pending.

## 2026-12-30 • Search travel presentation

Assigned worker IDs now publish transient cell destinations. SettlerView walks existing models toward the cell, pauses, returns home or visits the assigned pen. Uses terrain samples with an eight-sample frame budget, existing 64-slot LOD cap and pause controls. Presentation grants no resources. Tests pending.

## 2026-12-30 • Travel regression

Extended verify_settler_pause_arrival.gd with a flat-world presentation fixture for the real movement controller. Checks walk and idle clip changes, pause behavior, the pen waypoint, return and duplicate refresh.

## 2026-12-30 • Focused Godot regression

[Focused run](https://github.com/MrRedhood/OriginFall/actions/runs/52713819065) passed 15 travel/arrival, 3,090 wilderness and 186 virtual entry checks. Travel used a flat fixture with real animation controls. Android export run 52713768517 pending.

## 2026-12-30 • Android construction gate

Android run 52713768517 staged 166 GLB packs (216,505,532 bytes) and stopped at verify_construction_tiles. Replaced the obsolete empty-barn operation assumption with separate completion and inactivity assertions. Added near/far renderer checks for all 15 supplemental adult packs.

## 2026-12-30 • Android travel and animal verification

[Android run 52714649159](https://github.com/MrRedhood/OriginFall/actions/runs/52714649159) passed all five jobs at acc95511. The temporary workflow trigger was restored in 85ac17c1. Export staged 166 packs (216,505,532 GLB bytes). All 21 adult domestic species have near and far rendering coverage.

Four focused suites passed 3,411 checks with zero failures (40 construction, 3,120 wilderness, 15 settler travel/arrival, 236 virtual entry). Emulator smoke tests passed on API 24 and 30 x86_64, API 30 translated ARMv7 and API 35 translated ARM64. These covered game entry, campfire placement, citizens and map input. Travel used a flat Godot fixture. Physical Android travel and frame rate remain unverified.

## 2026-12-30 • V2 exterior construction

Append 1,610 formerly view-only IDs after the 750 specialized plans. All 2,360 appear once in All plans, with existing era and research rules. New costs, dimensions and progression are gameplay estimates by type and age. New Homes support residents. Other additions are buildable exteriors without new service, production, lighting, transport or livestock effects. Keep specialized plans authoritative. Staging now includes 32 existing gallery pages for 1,420 of the additions. The other 190 use isometric part illustrations. New placed models are simplified procedural representations.

## 2026-12-30 • Preview bills

The build browser, locked plans, placement review and live plot drag show quantities across all stages, available stock, shortages and OriginCoin. Barter remains until currency research. Money is debited on successful planning. Materials are reserved and consumed by stage. A paid site waits for unavailable stock. Resizing and material upgrades use authoritative quantities.

## 2026-12-30 • Local construction checks

Godot 4.8 headless against extracted Android runtime resources with edited source scripts passed verify_exterior_costs.gd (5,604 checks, zero failures). Tested 2,360 priced plans, 1,610 new site meshes and fallback pictures, the V1 card filter in V2, locked preview, live 31 × 31 plot bill, insufficient funds, failed overlap, missing materials, exact consumption and construction restore. Currency and vegetation were isolated in the test. Gallery pages absent in the older APK, so this run verified fallback images. Staging Python compiled. Fresh Android export and phone performance unverified.

## 2026-12-30 • Phase 1 regression repair

Run 52703203748 had 279 passes, nine failures and two timeouts. Reproduced the shared household failure and the independent construction mismatch locally. Updated exact production bindings, including eight additional PBL-000020 jam routes. Corrected UI tests for V2 origin rebasing, theme, daily clock and readiness. The recorded Maple location requires the original spherical world. Stage the V1-only LOD case separately and classify the new exterior cost test. Local targeted reruns passed. Both complete CI jobs remain required before Phase 2.

## 2026-12-30 • Build evidence gate

Main 6a4c3cd5 and development fe23f697 matched on all three requested files. Both had a stale asset status headline. The register and checked profile shards agree on 4,243 primaries including 1,957 BLD and 204 PBL, with 32 separate juvenile variants. Validate the register, citations, search index, profile shards, status and the 95 base definition model bindings on CI. Runtime expansions are separate from raw definitions.

## 2026-12-30 • Phase 1 mobile staging repair

Run 52768927857 verified BUILD_EVIDENCE primary=4243 juvenile=32 base_plans=95 git_tree=True. Independent staging looked for an uncommitted African_Leopard_mobile.glb. Match Android's pinned Blender generation and checked geometry-root staging. Isolate branch concurrency so the branch cannot cancel a main run.

## 2026-12-30 • Phase 1 compact placement and prefix regression

Run 52769220058 passed coding and 289/291 strict cases. All 11 previously failing or timed-out scripts passed. The compact 640 × 320 review fitted a 32-unit glyph line into a 30-unit label. Size it from measured font height. Check full scrollable costs, status, orientation and assessment on both displays. Verify 750 remains an exact catalog prefix with 1,610 appended exterior plans. Local results COMPACT_SITE_REVIEW checks=64 failures=0 and CITY_SPECIALTY_PUBLIC_SESSION_QA checks=12 failures=0 predecessor=745 active=2360. Rerun both jobs before Phase 2.

### Phase 1 follow-up — 2026-12-30

- Run 52776605236: coding passed; complete-independent 290/291 suites passed. The only reported failure was compact-site review classification: the actual Godot log recorded 64 checks, zero failures and exit 0; runner still required the obsolete exact 62-check marker.
- Corrected the runner's expected exact count to 64, without changing test assertions or diagnostic/error/timeout rejection. Reclassified the original uploaded log; it passes the corrected marker, while synthetic nonzero exit, timeout and failure-counter cases still reject. Fresh CI is required before promoting the branch.
- Reconciliation: completed assets.md and building_definitions.json have identical Git blob IDs on main and the handover branch. asset_status.md differs by the corrected headline. No archived assets removed.
- Phase 2–4 remain gated on a successful exact CI run.

### Phase 1 camera regression follow-up — 2026-12-30, evening

- Exact run 52786661437: coding passed, complete-independent passed 290/291; corrected compact-site review marker passed. The sole new failure was `verify_real_camera_gestures`, 39 assertions with 12 cascading failures.
- Reproduced the archived failure locally with the same seed, imported 205-pack legacy stage, and real viewport dispatch. The exact archived picked identity `W:20261227:2736811:5473604:1` projected to (181.7434, 547.9722); Godot reported the actual hovered Control as OriginCoinFinance. The test tapped its real UI button and opened the finance overlay, so subsequent world gesture checks failed. Production input correctly gave HUD priority.
- Fix the fixture only: use a real unobstructed viewport hover, select an exact stable natural instance, wait for tap debounce before acquiring a candidate, confirm the same identity after a frame, then dispatch actual touch without a stale delay. Add a genuine assertion that a HUD-covered ray cannot qualify; preserve all previous 39 assertions and actual touch/desktop/UI/rebase behaviors. No production input routing or error handling weakened.
- Prior focused local manifest and production stage checks: 4,243 primary visual IDs, 32 juvenile variants, 95 base plans with verified Git tree; five deliberate invalid manifest cases rejected. Actual local compact-site review 64/64, specialty-session compatibility 12/12 and exterior costs 5,604/5,604. Exact catalog probe: 2,360 construction definitions, including 1,507 simplified exterior-only designs with no service effect, 103 simplified housing plans and 750 preceding specialized definitions. 2,581 stock resource IDs; all plans are not operational equivalently.
- Preserve all source/archives: branch difference from main contains no changes to assets or assets_archive. Phase 2 remains blocked until fresh full CI passes.
- Fixed exact final fixture passed 7/7 executions (280/280 assertions: three runs at host max 20 FPS, three at 60 FPS, one exact original test path through the strict diagnostic classifier). All selected the same real plant identity with real touch input, zero failures/unexpected diagnostic lines. The instrumented original fixture reproduced all 12 CI failures at the exact archived target. [Machine-readable evidence](stabilization_camera_20261230.json). Host timing caps are fixture stress settings, not device FPS claims.

### Phase 1 gate closed — 2026-12-30, evening

- [52794310366](https://github.com/MrRedhood/OriginFall/actions/runs/52794310366): actual coding job success, strict independent 291/291, receipt 18262425805. Main fast-forwarded from 6a4c3cd5 to fdfe0c787ba11ee308ce8ae4fc262ff9536d3c87; 129 commits ahead, zero diverging commits. Exact branch comparison verified after update. All 7,605 archive blobs preserved.
- Main push triggered broader Android and integration workflows. Character and host integration passed; developer-preview Android runtime jobs failed because a catalog JSON receipt was truncated at logcat's line limit (run 52801917752); V1 export failed separately after actual virtual gameplay tests passed (run 52801917732). Both are being investigated; neither is reported as Android validation success.

### Phase 2 — citizen audit and requested close camera

- Actual regenerated V1 citizen coverage: 26 human archetypes, 78/78 tiers, R0 2,099–2,100; R1 476–500; R2 139–140; no invalid skin weights, UVs or degenerate triangles. Godot 4.8 ran 180,819 checks, zero failures. The 112 non-V1 source archetypes remain oversized at R0 and lack R2; do not claim the entire legacy/integrated asset library is optimized. See the machine-readable citizen audit in docs/assets.
- Add a five-metre minimum city-builder camera zoom and exact stable resident-ID following, including existing presented search travel. The selected profile identifies current duty and the follow control displays the actual presentation route activity. Manual pan, map/build mode, world jump, world reset or disappearance releases tracking. No work, stock or biological authority is introduced by the camera. Bounded resident lookup (64 rendered slots); expensive streaming refreshes only after four metres of travel or a render-origin shift. Close zoom is valid in existing view snapshots; malformed values below five metres reject.
- Local real GUI touch/desktop/route tests: 54 checks, six independent runs at 20 and 60 maximum host FPS, 324/324 strict assertions; include exact citizen selection, existing search presentation, stop control tap, manual pan cancellation, and disk-encoded save component validation. [Machine evidence](stabilization_camera_follow_20261230.json). Actual 166-pack V1 virtual game entry passed 243/243 checks, including the new R2-to-close identity and close-follow assertions, before livestock integration. No physical Android performance result claimed.

### Phase 2 combined closure candidate — 2026-12-30, 23:27 IST

- All six actual adjustable livestock plot types now associate immutable wilderness admission receipts with stable constructed pens, finite daily keeper/feed/water/forage allocations, existing gestation and birth events, capacity enforcement, and 33 exact supported stock products. Existing 10–200 tile dimensions, material plans and archive contents remain intact. The independent 600-game-day seeded fixture passes 179/179 assertions, 15 admissions, 12 births, 197 cow milk, 505 chicken eggs, 14 sheep wool, 8,965 real receipts and 6,812 forage units grown and consumed; deterministic ecology hash d0097fb74e08c9d4650a53d3b973accac7cdbf86766eeb6935aaa4b5a5a52020. Full-session/mid-day save, budget 64 versus 7 replay, forged incompatible output, unknown keeper, duplicate stock and receipt cap checks passed. Existing complete livestock pens intentionally cannot be demolished; detailed managed neonatal nursing, veterinary care and trade remain incomplete. See [managed livestock evidence](managed_livestock_20261230.md).
- Eight existing juvenile GLBs add 7,588,692 raw bytes to the tested V1 stage (174 selected packs total). Actual compact import and wilderness/capture/juvenile render regression: 3,170/3,170. All sixteen managed juvenile models present; additional search-only juveniles without approved R2 use bounded static R1 fallback, not false R2 certification.
- Build-time and runtime read-only catalog classification after the actual livestock source map: 815 operational-effect building definitions / 1,545 reference-only; 847 resources with supported routes / 1,734 reference-only; 742 executable recipe bindings / 100 references; 87 research families with actual effects or prerequisite role / 6 reference-only. Checked-in compact fixture SHA-256 8fe8b1cd5c1200c29bc22ffb887b7e7f5740ef772da1a3f5e29dd6d49d5932f1. Combined compiler 13,577/13,577. All 4,275 visual identities still inspectable; no fake operational unlocks or new placement of reference-only plans. 610 resources have an abstract acquisition-chain witness, but 165 operational building plans still require at least one material without a witnessed chain. Do not treat the catalog as universally constructible. See [catalog evidence](city_playability_20261230.md).
- Two new independent suites are classified: city playability and livestock economy. All existing independent suites retained. Expanded Android catalogue receipt framing fixes both developer and integrated emulator logcat truncation; actual complete host UI receipt max 518 UTF-8 bytes. The old V1 gallery fixture now verifies existing 32 atlas pages and exact reference behavior. Preview, V1, integrated, character and host integration workflows accept the existing stabilization branch with separate concurrency by ref so full Android CI can run before main promotion; release workflow unchanged.
- Long-era simulation has an explicit bounded-ledger blocker rather than technical starvation: 50,000 livestock daily-pen history records and global 100,000 production receipts; safe compaction must preserve exact cross-owner evidence and remains future work. No schema history deletion, source-asset deletion, OriginAI modification or first-person content.
- Phase 3 remains gated on actual combined CI. Physical 3 GB Android FPS/PSS/thermal validation remains outstanding.

### Phase 2 verified and promoted — 2026-12-31, 00:13 IST

All six exact workflows at 5cf90050e52ab44e26d73dfa2b6a60f0eb43076d succeeded on the existing stabilization branch: [coding plus full independent](https://github.com/MrRedhood/OriginFall/actions/runs/52808091615), [character models](https://github.com/MrRedhood/OriginFall/actions/runs/52808091714), [V1 Android](https://github.com/MrRedhood/OriginFall/actions/runs/52808091698), [developer Android](https://github.com/MrRedhood/OriginFall/actions/runs/52808091697), [integrated Android](https://github.com/MrRedhood/OriginFall/actions/runs/52808091733), and [host integration](https://github.com/MrRedhood/OriginFall/actions/runs/52808091628). Strict full independent: 293/293, exact receipt artifact 18266783241; both new suites passed. Main fast-forwarded from fdfe0c7 with zero divergence and exact ref verification. No public release was issued.

Actual V1 build staged 174 asset packs (221,781,168 raw GLB bytes, 669 checked Git blobs), verified 462 actual ETC2 image imports (89,495,472 bytes versus 645,775,968 RGBA8 equivalent with mipmaps), and produced a 201,854,890-byte ARM64 debug APK. All eleven Android runtime configurations passed, including the integrated API24 native/generated bridge and translated ARM targets. V1 API24 x86_64 PSS 446,723 KiB, startup process-frame p95 105 ms; API30 x86_64 580,489 KiB / 57 ms; translated ARMv7 653,568 KiB / 74 ms; translated ARM64 816,135 KiB / 62 ms. These are actual emulator process/PSS and startup intervals, not sustained game FPS or physical Android measurements. See the [machine-readable CI baseline](stabilization_phase2_ci_20261231.json) for exact artifact checksums and selected acceptance receipts.

Phase 3 begins from this verified main: restore compatibility across progression and catalog changes, reduce repeated citizen and building projection work while preserving authoritative state, and add bounded Android performance/soak telemetry. Receipt compaction must not destroy the existing exact conservation evidence; continue to report its capacity limit unless a safe verified implementation is achieved. Phase 4 remains blocked pending Phase 3 verification.

### Phase 3 integrated candidate — 2026-12-31, 00:44 IST

- Verified combined local source against the exact 205-pack legacy and 174-pack V1 stages: all 20 isolated suites passed (14 legacy, six V1). Strict classifier admits 298 independent scripts, with no missing or unclassified scripts. The final actual V1 headless 15-second × three-speed fixture passed 72/72; 30 living citizens, eight real shelter plans, finite stock receipts and exact conserved ownership. Observed game days advanced 2, 19 and 35 at 1×, 8× and 120× respectively; p95 process intervals 22.171, 24.103 and 25.051 ms, p99 30.743, 224.987 and 30.684 ms. These are headless process timing, not display FPS, physical Android or a claim that actual calendar speed equals the configured multiplier. [Combined local machine receipt](stabilization_phase3_combined_20261231.json).
- Bounded citizen render roster/reused buffers and compact building projections/batch reuse reduce measured workload without changing full authoritative population/stock. [Citizen performance](citizen_render_projection_20261231.md); [building performance](city_building_performance_20261230.md); [revision-aware stock refresh, ETC2 timestamp-race repair](stabilization_phase3_hud_texture_20261231.md); [adaptive bounded fast-calendar budget](city_fast_calendar_budget_20261231.md).
- Six original checksummed historical saves verified 1,833/1,833 assertions, exact old building/research/currency/HUD/pen identity and ledger reconciliation, deterministic bounded continuation and strict invalid-save rejection. [Migration evidence](city_legacy_migration_results_20261231.json). A previously migrated intermediate buggy save without serialized provenance is not silently stripped of explicit capabilities. Global 100,000-receipt and pen history caps are explicit safety limits, not solved by unsafe data loss.
- Toggleable 15/60/180s telemetry includes process p95/p99, rendering counts, separately visible and allocated citizen LOD, static/VRAM when available, active chunks/background timing. Twelve collector tests and three isolated QA-stage tests passed. Android CI adds a distinct debug-only API24 x86_64 soak APK with an explicit test-only package and exact normal-resource equality checks; no changes to player package or release. [Phone checklist](android_soak_telemetry.md); [QA lane](android_soak_qa_ci.md). Actual rendered and Android CI acceptance remains pending. Physical 3 GB phone validation remains blocked without hardware.
- Candidate retains every original and archive asset. Phase 4 begins only after all six exact candidate workflows pass, not just local verification.

### Phase 3 follow-up verification — 2026-12-31, 00:58 IST

- Actual extended V1 Linux headless scene soak 72/72, same production code with test-only 60s/60s/180s sample duration: 9/82/379 game days progressed, total 470. Process p95 22.865/23.683/25.923ms, p99 34.008/29.524/34.931ms. Sampled PSS after first 20s 487,555–508,239KiB; first six sample median 503,047 to last six median 507,829KiB. This shows bounded behavior over this finite test, not long-era leak freedom or physical phone performance. [Extended soak](stabilization_phase3_extended_soak_20261231.json).
- Actual V1 paused camera sweep 69/69: 12 distant world locations including all four corners, then the same original camp; 8/10/12km windows, 5/420/1000m zoom, no population/stock changes, original 30 rendered residents rehydrated. At most 25 detailed and 36 coarse sectors, settled 385–1,225ms on Linux headless, max sampled static allocation 391,981,107 bytes. [Pan sweep](stabilization_phase3_pan_sweep_20261231.json).
- Existing registered regional math stress 49,714/49,714 checks, including the entire 22,500-region grid (225,000 synthetic inhabitants and 22,500 finite stock records, two game days). Exact authoritative snapshot matches work budget128 vs2048 and serialization/restore, SHA256 6f925609542b533f02181b4016fc54f383e14ffc2059bdce2c4b9d63c8919a22, 6,754,665-byte save, budget128 p95 657us/p99 962us, measured wall309.835ms. This is aggregate equations over explicitly registered stock and population, not 225,000 actual NPCs. [Regional scale](stabilization_phase3_regional_scale_20261231.json).
- Main Phase 2 rerun [52815770325](https://github.com/MrRedhood/OriginFall/actions/runs/52815770325) completed coding and complete-independent successfully, as did all other exact main workflows after the character same-second import rerun. Phase3 candidate 239d6b6 coding, character, and developer Android passed. [V1 candidate 52821241085](https://github.com/MrRedhood/OriginFall/actions/runs/52821241085) passed all geometry, texture, ordinary gameplay and 72/72 actual headless telemetry checks. New rendered GLES harness failed its initial exact 30-rendered-citizen assertion although all three subsequent real rendered telemetry samples observed 30. Actual archived failure artifact 18271416411, SHA256 efa87aaf4845daca4a5b2f4e110dedaeeeb2dc4c77141cf7d5dc71732bc877ba. Investigate and repair the underlying UI/metrics synchronization before any phase promotion; no removal or weakening of the assertion. Android QA build/runtime skipped on this failure, so not yet verified.

The rendered fixture's initial overlay report was a cached half-second HUD snapshot read across opening and two viewport resizes; twelve frames are not a wall-time or asynchronous actor-publication fence. The following candidate adds a bounded 15-second wait for the live visible R0/R1/R2 sum to equal exactly 30, explicitly refreshes the same real overlay provider, and requires exact per-tier equality between the fresh report and live metrics. Logs include cached, pre-fence and fresh counts, actual actor node and arrival counts. The three actual speed observations and all original checks remain mandatory. This is a synchronization correction to the test oracle; no production rendering or simulation policy changed.

### Phase 3 gate closed — 2026-12-31, 01:58 IST

Corrected 9472efce1a22c5bee10be250eb228207fc0b7312 (test-only synchronization and documentation relative to 239d6b6). [V1 52824000778](https://github.com/MrRedhood/OriginFall/actions/runs/52824000778) actually passed: headless and real Mesa llvmpipe/X11 rendered 72/72 each; 180,837/180,837 citizen checks; 462 actual ETC2 files 89,495,472 bytes, 174 raw staged GLB packs 221,781,168 bytes/669 Git blobs; isolated QA-only native x86_64 APK 203,837,909 bytes, 820 exact normal payloads byte-identical. Normal player package unchanged, fixture excluded.

All four V1 emulator jobs passed: API24 x86_64 startup elapsed 23,913ms/PSS 444,776KiB/p95 startup interval 86ms; API30 x86_64 24,659ms/581,616KiB/59ms; API30 translated ARMv7 63,561ms/653,183KiB/85ms; API35 translated ARM64 56,024ms/893,900KiB/81ms. CI runner variation is not controlled A/B or physical hardware.

Actual separate API24 native Android QA soak passed 72/72 and 3/3 samples, 27 OS polls (ranchu x86_64, guest RAM 3,079,132KiB). At 1×/8×/120×: process p95 95.637/146.473/114.767ms, p99 122.136/315.197/236.826ms; sampled contained peak PSS 415,041/415,299/415,455KiB; draw-call peaks 305/329/326, reported VRAM peak 37,893,880/37,942,302/37,863,662 bytes; visible citizens 30, visible R0≤4, hidden allocation peak5 at8×. Observed process cadence ≈14.1/13.2/13.5 intervals/s, actual calendar advanced only 2/4/4 game days in the respective 15s samples. API24 thermal service unavailable. These are real software-rendered emulator measurements, **not 35–60 FPS certification on a physical ARM phone or full requested speed achieved**. [Machine-readable downloaded receipts](stabilization_phase3_ci_20261231.json) include exact artifact SHA256s, device classification, full QA telemetry and host rendered samples. Runtime QA artifact18270714223; build report18272571847.

Original production candidate [coding/strict 52821241054](https://github.com/MrRedhood/OriginFall/actions/runs/52821241054) passed 298/298, artifact18272037790. Corrected [host integration 52824000838](https://github.com/MrRedhood/OriginFall/actions/runs/52824000838) and [integrated Android 52824000936](https://github.com/MrRedhood/OriginFall/actions/runs/52824000936) passed all actual checks and three integrated runtime configurations. Developer preview 52821241306 and character 52821240992 passed original exact production candidate; path-filter unaffected by test-only correction. Final exact corrected [coding/strict 52824000784](https://github.com/MrRedhood/OriginFall/actions/runs/52824000784) passed coding and STRICT_FULL_INDEPENDENT_PASS 298; artifact18274514499. Both refs checked for divergence, main fast-forwarded nonforce to 9472efce1a22c5bee10be250eb228207fc0b7312, verified identical. No source/archive deletions or release. **Phase 4 work begins only after this gate.**

### Phase 4 core candidate — local integration checkpoint

- Regional freight extends the original paid carrier, depot basket, named-worker, receipt and inventory owner, not a competing economy. Actual deterministic 12,000m interregional terrain-screened route (regions1509→1510): food24 dispatched and returned preserving23 with1 spoiled; durable oak24 delivered intact. Actual OriginCoin charges debit public balance to the communal treasury, no minting or foreign sovereign assumption. Regional component 120/120, exact cargo digest 6360360581a059325d7eb9f4c80bf000d9b7219e4f71ce68b0cd9697c996f08d; ordinary historical school save real-world full session 26/26 by agent, 159 actual collection receipts, 30 survivors, paid depot/carrier/cloth research, cargo day26→29, exact continuation budgets1/128. See [freight evidence](../../world_generation/CITY_REGIONAL_FREIGHT.md). True independent civilizations, foreign trade contracts and customs duties remain unimplemented; this is same-owner interregional logistics with real freight charges.
- Actual crises: 857 focused checks, crop41, full session14, prior regressions. Untreated sanitation cohort 164 illness-person-days vs 73 after real funded wash service (192 completed visits); 30 workers recovered with protected water. Eight adult workers voluntarily refused high-tax work after actual income tax; tax adjustment permitted gradual recovery, 12,000 OriginCoin conserved. Twelve consecutive drought growth days produce exact 960 wheat vs 1,200 unchanged legacy potential, 240 units potential loss, no duplicate/wrong credits. Root event journal uses actual credited yield and real named events, tax review 33/33 at actual camp; 80→70% real policy command, no stock or immediate wallet mutation. Individual follow/inspection now projects the exact single resident directly, updates health and actual labor status on the completed day rather than scanning lifetime identities. See [crisis evidence](phase4_crises_20261231.md).
- District blueprint copy/paste: 280 focused, 21 full seeded save/replay, actual integrated UI31/31. Bounded 24 plans, exact geometry/rotation, real site/research/material/OriginCoin checks, explicit partial-result stop, no copied work or stock. Four actual evidence layers 81 local cells, compact scrollable UI and one optional on-demand world heatmap mesh 324 triangles/181 terrain samples; footprint outlines independently capped at24, no 24 art meshes loaded. Max-size warm quote median93.258→4.130ms in actual host controlled test after immutable-catalog hash cache. 130 local sites capped128 with explicit truncation. See [district planning](city_district_planning_20261231.md), [policy and planning wiring](city_policy_planning_integration_20261231.md).
- Data-only optional content: 14/14 Python security tests, actual enabled39/39 and disabled21/21, 4 explicitly compatible reference groups with 7 existing IDs; all 4,275 indexed visual identities and exact 205 legacy runtime packs preserved. Verified actual staged opt-in helper compares raw source receipts and catalog hash, does not load untrusted scripts/native mods or change simulation/research authority. Actual default remains disabled. See [optional content](optional_content_packs.md). New optional visual/gameplay modules remain a later explicit integration, not inherently playable.
- Conservative acquisition fix: additive finite granite fragments only on formerly empty eligible existing V2 mountain margins. Existing nonempty source outcomes 2,561/2,561 identical across 10,383 queries on three seeds, 29 newly eligible previously empty sites and no new named geographic features. Actual seeded finite capacity8, three receipts 3+3+2, four exact granite consumed by actual Grain Grinding Hut completed day9, four retained; existing mill consumes ten finite QA wheat into eight flour, conservation valid. Actual 50/50. Classifier 13,577/13,577, abstract material-chain witness610→611; resource category847/1734→848/1733; otherwise-operational definitions with ≥1 unwitnessed material165→134 (31 sole granite gaps). Existing815/1545 operational-effect vs reference-only buildings and all technology/recipe counts unchanged. Abstract witness does not certify availability at every location or materially complete gameplay; legacy limestone route descriptor may overstate V2 terrain availability. [Exact changed IDs and input/file hashes](phase4_granite_acquisition_20261231.json).
- Main Phase 3 remains verified 9472efc until new exact Phase 4 candidate CI passes. Further authorized area work queue and real wheat residue work are separate dependency-ready patches, not yet included at this checkpoint. No source/archive deletion, public release, OriginAI repository change, new planetary feature counts, diplomacy, warfare or civilization splitting. Actual physical Android testing remains outstanding.

### Phase 4 local acceptance closure — candidate before remote verification

- Actual combined core legacy 30/30 suites, 29,024 explicit passing assertions (some non-counter suites separately verified, including 365-day budget1/64 reference-world replay). Additional final revised merged suites and planning physical-observer results in [machine-readable local receipts](stabilization_phase4_final_local_20261231.json). Original wrong local save-recovery test path was corrected to actual path and 55/55 checks passed; no product fix/assertion removal.
- Actual independent review reproduced two save tampering defects before publication: newborn could inherit forged illness before joining the world; freight worker history accepted moving an intermediate shift to actual storm-closed day. Fixed conservative eligible water receipt chronology and recency, and replay each regional historical crew movement against route, day, weather, actual speed/direction and completion. Actual newborn regression28/28 and regional chronology32/32 (tampering rejected, previous validated owners unchanged). Regional fault boundary139/139: actual river barrier, observed storm, complete spoilage exactly once and actual 100,000-receipt ceiling rejection before mutating clocks/crew/escrow. Previous legacy 1,833/1,833 still passes.
- Additional bounded area queue: 8 distinct pending areas, partial cursor across days, actual unique worker proof and cancellation, existing single animal escort remains exclusive. Actual three orders use 28 separate day-one idle workers; 76 cells processed by day3, 152 unique source receipts/84 worker-shifts; 281/281 actual queue checks and previous wilderness3091/3091, UI188/188, husbandry182/182. Exact replay hash6d15eab4553d07501ceebec8397414c9da5c6a9a95bea01dd7e0b9eacdf5f1ac. [Details](area_queue_20261231.md).
- Actual weather-scaled wheat straw byproduct from newly planted wheat cycles only. Atomic owner validates consumed seed and complete paired stock/receipt capacity; no partial grain credit if straw blocked; old active/completed cycles grandfathered, no retroactive straw. From 400 tiles actual 20% weather damage: 960 grain + 320 straw (unchanged grain yield); normal grain1,200 + straw400. Cottage consumes22 harvested straw exactly; actual seeded V2 session9 tiles→27 grain+9 straw day347, save/restore and forged receipt rejection. 61/61 focused, 25/25 real session, original crop64/64 and weather41/41; actual classifier13,577/13,577. Updated material supply routes849/1732 (previous Phase2 847/1734), abstract acquisition witnesses612, operational plans with ≥1 unwitnessed material165→93 (31 granite +41 straw sole missing gaps). 815 operational-effect and 1545 reference-only building plans unchanged; acquisition graph **not** universal actual constructibility and remaining material routes still need engineering. [Wheat receipts and exact IDs](phase4_wheat_straw_20261231.json).
- Actual host physical planning observer18/18, landscape640×320, Plan and pause touch, close48px and inspect48px actual transformed screen targets, panel bounds [434,29,637,287], 324 terrain overlay triangles/181 shared samples, real close clears. Added real Android ADB Plan open, paused policy, water overlay inspection and close only after actual catalog touch/close verification, and additional software-rendered host planning suite; Android results pending exact candidate workflow. Observer does not issue commands. Physical 3 GB Android remains unverified.

## 2026-12-31 03:31 IST • Phase 4 acceptance gate and promotion

Exact source candidate `4ed162e9d2c12e569a8c9c0e698a01efa5a66be9` passed [315/315 strict independent suites](https://github.com/MrRedhood/OriginFall/actions/runs/52840333491), coding, four developer Android runtime lanes, three native integrated lanes, and host integration. Initial V1 rendered planning repeated in shared user-data storage after the async menu's actual save of seed20261227; the existing guard correctly aborted. Reproduced actual 64-check async fixture, shared-directory planning exit 1, fresh-directory planning 31/31 on exact legacy host stage. This did not require changing a single gameplay assertion or deleting any save. Exact corrected workflow-only commit `83fc6af9a2d58ee3b1bb34cb4dd1e4ebd767bd1c` passed [V1 build, rendered planning, rendered/headless soak and all four Android ABI/API lanes](https://github.com/MrRedhood/OriginFall/actions/runs/52845671310). Actual Android touch planning on both developer and V1 APKs verified 48px targets at 640×320, 181 terrain samples, 324 triangles, coverage cleared on close. Main and the existing development branch were non-force fast-forwarded to the exact corrected tree. No asset or archive changes or removed files in Phase 4. Machine-readable final gate results: `stabilization_phase4_ci_20261231.json`. Physical ARM phone performance remains unverified.

Supplemental high-value work after all four gates: independently test citizen-follow on actual Android touch, optimize receipt membership without relaxing history caps, correct finite material sources/real paid recipes, and evaluate one safe paid density replacement. Only verified changes will be accepted; no new work after 06:00 IST.

## 2026-12-31 • Supplemental post-gate mobile and economic integration

After all four stabilization gates passed, four bounded changes were merged from isolated, independently tested work. The original Phase 4 accepted source remains the rollback/reference point, and no model/archive assets are changed.

- **Citizen follow:** visible Stop follow control scales to at least 48 physical pixels. The developer-only observational probe selects a genuine unobstructed citizen mesh with stable ID and a five-ray physical-pixel margin, then a real ADB touch verifies automatic zoom, profile ID, camera target and offset, accessible stop and profile closure. A fresh settled map receipt after the new camera position prevents accepting pre-follow map state. Four actual Linux host combinations (legacy/V1, 640×320/960×600) passed 33/33 each plus 16 framed receipts; moving-worker/pan cancellation 54/54, actual V1 entry243/243, parser10/10, catalog parser7/7, integrated helper21/21. The host results do not replace actual new Android CI. See `citizen_follow_host_20261231.json`.
- **Receipt ownership validation:** build a temporary membership dictionary from existing already-validated farm/orchard, haul/tank/lamp/livestock receipt IDs, without changing identity, schema, limits or any original ledger. Actual complete six-pen Session median reconciliation 264.299→45.171 ms; complete restore 2.383→2.141 s, identical authority hash. Six-pasture 600-day result, 8,965 receipts, 12 births, exact deterministic hash unchanged. Cap and 35-year practical progression remain blocked for large active workloads; no truncation or artificial cap bump. See `receipt_owner_index_20261231.{md,json}`.
- **Material closure:** finite V2 limestone only at seed-derived otherwise-empty dry sedimentary freshwater margins; actual 28,050-cell seeded comparison preserved all 5,853 existing sources exactly, added 895 formerly-empty source cells. Actual 66 limestone and 6 granite finite receipts paid a real Stonecutting Workshop (50 limestone+5 granite), then ten owned limestone produced eight cut blocks. Existing pottery kiln has a new genuine paid alternate roof-tile recipe with existing canonical quantities/gate, original route unchanged; actual eight tiles and exact prior 842-recipe migration, now 843 recipes, 20 verified catalog ancestors. Classifier: 815 operational/1,545 reference-only construction plans, 743 playable/100 reference recipes, 850 playable/1,731 reference resources, 613 abstract material witnesses. Fifty roof-tile requirements now have a route; 93 operational building definitions still lack other material routes. No invented complete lime or metallurgy chain. See `materials_closure_20261231.json`.
- **Paid density redevelopment:** actual supported 12×10 source shelter (4 beds) to equivalent-footprint 8-bed target; preserve sufficient other shelter, explicit two-step quote, target tech, full bill, paid 109 OriginCoin, exact ordinary 20% refund, original construction ledger, new ordinary plan only. Actual 36 beds before, 32 during, 40 after day53 completion; exact construction, stock and money owner JSON state restore, stale/invalid/cap/tampered checks. This single pair is not arbitrary density morphing or instant same-ID upgrade. See `city_density_redevelopment_20261231.{md,json}`.

The new strict classification is 319 independent tests, no missing or unclassified scripts. Local combined actual legacy/V1 source-overlay regression evidence is recorded separately; the exact combined GitHub gate and physical 3 GB ARM phone remain distinct.

## 2026-12-31 04:29 IST • Supplemental CI diagnosis and final follow readability

Original supplemental source `5ce971c7cd508d76beae235f2807528d56ba298d` passed coding, native host and native Android, and all four actual developer Android touch probes. V1 initially failed before tests because the new exact prior 842-recipe catalog fixture was omitted from sparse checkout; the workflow-only `616295fb24e3c79ef4227ffb5dc839c62cfff154` adds the path and early immutable blob check. Corrected V1 [52853044113](https://github.com/MrRedhood/OriginFall/actions/runs/52853044113) passed the build, all four runtime environments, actual new livestock/density/limestone/roof recipes and host/rendered soak. Both V1 and developer APKs followed real resident IDs with actual ADB touches, zero target/offset error and a visible 48px Stop control.

The original [319-suite independent run](https://github.com/MrRedhood/OriginFall/actions/runs/52852040481) passed 318 and failed only the base-construction exact binding count: 691 observed after the intended single added kiln recipe, old test asserted 690. Actual local reproduction failed identically. The corrected test is stricter: loads the original immutable catalog and compares all 690 old complete workstation recipe dictionaries, verifies the exact prior digest and the *sole* intended 691st binding to BLD-000040. Two fresh actual tests 600/600 each; the test is added to the fast coding lane as well. No production rule, previous assertion or historical catalog was removed to get green.

Actual Android screenshots showed the earlier 64×48 physical Stop control truncated the resident name/activity, although its touch function passed. The isolated final presentation polish now reserves 180px width at 640×320 and puts the real selected resident name in the profile header, current movement at the top of the profile, and the original appearance archetype explicitly in the body; underlying asset identity and simulation state remain unchanged. Four final actual host compact/wide legacy/V1 tests 34/34 each with strict wire16/16, plus profile/guide/camera/entry/planning regressions passed. Actual Android re-verification of the wider control is required before main promotion. See `follow_label_polish_20261231.json` and `supplemental_ci_20261231.json` for evidence.

Additional actual post-supplemental headless stress: 69/69 pan sweep at 8/10/12 km over thirteen positions (unchanged population/stock, max detail25/coarse36), 72/72 prolonged 60/60/180 s observations advanced 383 game days, one additional visible resident, PSS sampled 492083–511935 KiB after startup. No physical Android performance claim; no save/receipt ceilings relaxed.

## 2026-12-31 05:08 IST • Final exact source accepted

The final candidate `07495641b0ed300a2bc020c1827d5327bc247da7` (tree `bde511ce70d272f9dd15e34e877094d986330fab`) passed [319/319 strict independent suites and coding](https://github.com/MrRedhood/OriginFall/actions/runs/52858323226) (actual artifact18287487674; 253 explicit counters sum538,944, 66 other completion receipts, no missing/unclassified scripts). The corrected historical station binding test passed600/600. Actual [V1 Android](https://github.com/MrRedhood/OriginFall/actions/runs/52858323365), [developer Android](https://github.com/MrRedhood/OriginFall/actions/runs/52858323338), [integrated Android](https://github.com/MrRedhood/OriginFall/actions/runs/52858323394) and [host integration](https://github.com/MrRedhood/OriginFall/actions/runs/52858323270) all passed. Main was fast-forwarded non-force to this exact code; subsequent evidence-only documentation does not alter runtime or original archive data.

The actual final 8 Android touch paths verified named citizen/profile, current movement, 180×48 physical stop, zero target/offset error, real stop/profile close and fresh settled map. The physical device target remains unverified. See the complete [overnight report](overnight_stabilization_final_20261231.md), exact [acceptance evidence](final_acceptance_ci_20261231.json), and [catalog material backlog](catalog_backlog_20261231.json). The receipt cap and multi-decade research horizon, remaining material chain closure and non-operational legacy designs are the next priorities.

## 2026-12-31 05:42 IST • Fresh main-source reruns all green

All five post-promotion workflows independently repeated on the accepted source `07495641b0ed300a2bc020c1827d5327bc247da7` and passed. Main strict [52863545700](https://github.com/MrRedhood/OriginFall/actions/runs/52863545700) 319/319, artifact18289334485, exact same 1,096-file input manifest and 538,944 explicitly counted checks. Main V1 52863545718, developer Android 52863545662, integrated Android 52863545756, host integration 52863545738 all success. Only documentation changed after acceptance, so the verified runtime is unchanged. No physical ARM device testing was fabricated. All overnight tasks were completed through the stated milestone scope; unresolved gameplay/material/history limitations remain explicitly documented, not labeled production-ready.

## 2026-12-31 • Compact UI request (06:26 IST)

- Owner requested the existing city-builder UI be 25% smaller. The default Godot canvas stretch factor is now 0.75 (previously 1.0); fullscreen aspect expansion stays enabled. World dimensions, camera distances, gameplay, assets and save schema remain unchanged. Previously adaptive physical touch minima remain protected: core HUD/build/camp targets are at least 48 physical pixels on the small test viewport, menu Play at least 44; compact typography is still bounded for readability.
- Regression fixtures that explicitly require identity logical pixels now set factor 1.0. Physical-input tests exercise the actual 0.75 setting and use the final transform for screen events; no direct button signal replaced a previously real input test. Camera picking searches the actual unobstructed viewport; the catalog swipe crosses multiple compact-card columns rather than assuming the previous stride.
- Godot 4.8 staged 205 legacy packs (628 verified Git blobs), import passed. Local suites passed: screen geometry 56, stretched menu 30, premium menu 327, world HUD 751, compact site review 64, citizen follow probe 34, camera gestures 54, live placement 16, asset profiles 8647, colony build 297, settlement needs 126, planet overview 153, recipe dependency guide 138 (10,693 total checks). Exact .75 transform verified at six resolutions from 640×320 to 2400×1080. Actual small-screen site action and follow targets remained 48px. Native-specific and Android hardware/CI verification not claimed locally.

## 2026-12-31 • Noon city-builder adaptation sprint

Owner authorized parallel development until 12:00 IST, existing main only. First sprint scope and exact proof/limitations in [noon sprint ledger](noon_city_builder_sprint_20261231.md) and [remaining material routes](noon_catalog_backlog_20261231.json). Native compact HUD actual host 52880759359 succeeded; prior independent CI exposed logical/physical theme assertions and real world-selection scroll/touch issue, both reproduced and repaired locally. First merged candidate includes shared repeat production, ration reserve warnings, actual workshop and project requested-crew transfers, seasonal auto-harvest, livestock target/priority/welfare policies, finite limestone camp, lime & pozzolanic concrete routes with additive historical cohorts, per-shipment source reserve, and capacity diagnostics. No new assets/deletion or OriginAI repo edits. Do not claim exact combined CI green until the actual workflow completes.

## 2026-12-31 07:57 IST • Morning sprint progress
The authorized city-builder development window ends at noon IST. Work only on existing main. Main has two actual gameplay commits (7e031496..., 03aff45b...), no new branch or public release. Main second-commit CI 52885218570 / 52885218670 / 52885218564 / 52885218591 must be checked for actual outcomes; prior V1 failed a stale orchard assertion which now validates exactly the six newly added recipe IDs and all 842 prior rows (local 4836/4836). The latest local third increment is being regression-tested before publishing. See [living sprint implementation ledger](noon_city_builder_sprint_20261231.md) and [machine-readable remaining material routes](noon_catalog_backlog_20261231.json). Continue exact approved small systems, preserve existing asset sources, worker autonomy and all save/receipt identities; no first-person, OriginAI repository edits, diplomacy, warfare or new planetary feature counts. Remaining 51 material-gated plans require genuine glass/metal supply systems; physical Android performance is still unverified.

## 2026-12-31 08:28 IST • Fourth city-builder increment
Main 4cd3d10a0443c74bd08590a607c68de321078cd8; previous exact 03aff45 passed strict332/332 and all Android/host workflows. Third V1 diagnosed missing exact historical QA fixture; fixed pin/copy and deliberate preflight failure. Fourth local 821 operational plans and 751 executable recipes, genuine regional replenishment, auto-sow/rotation, four additional housing upgrade pairs, actual livestock profiles, sanitation, original winnowing yard, staffing/population and full searchable life history, performance indexes and stock detail. See the [noon ledger](noon_city_builder_sprint_20261231.md). New authorized owner priorities: thermal ranges/indicators, founding marker only, starter fixed market and resizable storage yard, separate warehouse and actual citizen site clearance. Existing main only; no new branches, no OriginAI modifications, no physical-device claim. Latest exact candidate must pass actual workflows.

### 2026-12-31 08:42 IST — Fifth sprint candidate
Fourth main `c56468e...` has 821 operational plans and 751 executable recipes; actual current CI IDs recorded in [sprint ledger](noon_city_builder_sprint_20261231.md). Previous exact second commit 03aff45b completed all four required workflows (332/332 independent). The third candidate exposed missing historical V1 fixture and actual API24 native menu navigation overshoot/stale log selection, both repaired with exact evidence; fourth/fifth CI results require fresh verification. Latest local fifth candidate activates two exact paid new starter IDs (yard BLD-930001 and fixed market BLD-930002), without changing original 2360 definition prefix, adds named worker clearing, finite thermal warmth/shade and true nearby status markers, real stock/cargo report, barter-era actual market distribution, and byte-identical streamed save writer. Current verified classifier 823/1539 operational/reference of2362; 51 material gaps remain, source witnesses620. See actual tests and measured limits in ledger. All code uses main only; no new visual IDs or OriginAI repo changes. Current full exact local regression not yet published; physical Android still unverified. Further work is scoped to dependency-ready warehouse/housing/clothing and material processing plus bounded owner performance, not feature-count inflation. Stop at noon IST.

### 2026-12-31 08:58 IST — Fifth main published
Fifth exact source `860ffe6a2da2d1d2a3be9ccee07aff7fb412ec15`, tree `3d263a76058873aa22cfbd754fbb01d0373f0d62` non-force advanced existing main. Fourth V1 run52890740770 build and four actual Android emulator lanes all passed, and developer run52890740371 all four lanes passed. Fourth host and coding passed; integrated API24 retained same known physical menu navigation failure; fifth includes verified adaptive scroll/sequence repair. Fifth exact new workflow IDs: coding/full52893990002, V1 Android52893989799, integrated52893989850, host52893989777, developer52893989804, character52893989784. Do not claim latest green until actual finish. Sixth local after frozen fifth has 826/1538 operational/reference, 753/97 executable/reference recipes, 860/1722 playable/reference resources, 623 source witnesses, 90/6 research families, 31/9 tokens, 47/81 remaining material gaps. Actual 521/521 paid wrought iron route includes original imported R0/R1/R2, no steel/power. Sixth combined thermal clothing, acute needs, housing inspection, storage search, career projection and research horizon verified locally; full merged old-save/mobile regressions underway. See sprint ledger and exact machine-readable backlog. All work remains on main, Android physical device unavailable.

### 2026-12-31 09:40 IST — Trade-only economy main published
Owner correction 09:13–09:15 supersedes all earlier tax, salary, living-charge and building-fee rules. Main `d4edd2afeb50e031c096cc38a5b01a512be2f22a` (tree `30747676ef693da3c4b83987a3598acf6be722d4`) is the actual trade-only candidate, published without force, exact local frozen `eb0e22b`. New player zero coin after research, real sold stock only earns coin, purchases transfer available finite stock, no taxes or currency fees for construction/route/freight. Authentic old financial records preserved, not refunded or removed. Real materials yard and Classical warehouse share one merchant reserve; actual root trade478/478 and warehouse120/120, storage104/104, blueprints1117/1117, density696/696, historical migrations1833/1833, full scene196/196. Current catalog828 operational /1536 reference,753 executable/97 reference recipes,860/1722 resource paths,623 source witnesses,87/6 research,31/9 tokens;47 plans/81 material gaps. Actual CI: [coding/full](https://github.com/MrRedhood/OriginFall/actions/runs/52898906239), [host](https://github.com/MrRedhood/OriginFall/actions/runs/52898906343), [V1](https://github.com/MrRedhood/OriginFall/actions/runs/52898906201), [developer](https://github.com/MrRedhood/OriginFall/actions/runs/52898906192), [integrated](https://github.com/MrRedhood/OriginFall/actions/runs/52898906207); running at publication. Previous sixth failed raw staging and historical energy predecessor; exact local fixes in replacement. See [trade policy](trade_only_origincoin_20261231.md), [sprint ledger](noon_city_builder_sprint_20261231.md). Physical 3GB ARM phone not verified. Continue existing main only, cutoff noon IST.
