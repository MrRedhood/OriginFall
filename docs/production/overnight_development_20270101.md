# OriginFall — overnight development and acceptance report
**Development window:** 31 December 2026 late evening to 1 January 2027, 06:00 IST. This report captures verified work, exact CI evidence and remaining limits. It is not a release or a claim of complete parity with other games.

## 1. Scope and source control

OriginFall remains an original Android-only offline city builder/survival simulation. No first-person mode, story-game work, new planetary feature counts or unapproved warfare/diplomacy was introduced. Main only, no force push, no original source or archive pack permanently deleted.

Exact Git tree comparison, initial coordination baseline `e85b4b7b363a37f717908d3fd24b704837f47229` (23:06 IST) to `06fe81231861b7c3e75d4513253073f7dc118cdf` (05:20 IST; before this report), 69 published commits, 251 paths added, 81 modified, zero deleted. Text line counts 148,159 inserted /428 removed, 5 binary paths; most lines are agent audit data/evidence, not all new gameplay code. No tracked paths under assets/ or assets_archive/ deleted or modified between these exact trees.

| Area | Changed paths | Text insertions / deletions |
|---|---:|---:|
| Runtime scripts/UI (incl. 5 binary UI paths) |59|3,088 /281|
| Game tests/fixtures |60|4,890 /19|
| Tools/workflows |24|1,608 /59|
| Agent evidence/scripts |115|126,200 /0|
| Documentation/coordination |74|12,373 /69|

## 2. Catalog and playable content

Actual current compiler 17,237/17,237, source-manifest SHA `a06f2e1f25830d8965b803cb1dd7454603c25980142218e7d310b545eae3c11e`.

| Metric | Original evening problem | Overnight start | Current |
|---|---:|---:|---:|
| Developer operational construction plans |828|852|869|
| Developer reference-only plans |1,536|1,512|1,504|
| Ordinary construction plans with missing material path |47|5|0|
| Executable recipes |753|758|761|
| Conditional resource routes |860|862|868|
| Conservative acquisition witnesses |623|628|634|

Compact V1 is intentionally smaller: **861 operational /1,505 reference-only plans**, 2,366 total, 47 starter plans shown. Developer total2,373. Developer category counts: Homes520 (519 actual shelter), Craft112, Food73, Research44, Roads4, Services39, Stores68, Water9. Not all are unlocked at the beginning. See [catalog category audit](catalog_category_counts_20270101.md).

4,243 primary +32 juvenile identities =4,275 indexed visual identities. The reference catalog may be browsed but unsupported buildings do not pretend to have functionality. 94 reference recipes, 1,715 reference resources, 5 reference research families. **325 callable recipes and 234 conditional resources still lack complete conservative source/input-chain witnesses**; 210 exact distinct terminal acquisition roots require genuine routes. Zero ordinary stage gaps does not mean all 4,275 assets are playable or all metals domestically made. Bronze/aluminum dependent building routes are now finite researched imports, not domestic ore refining. No asset placeholder mechanics.

### Paid building/recipe additions and integration

- Exact authored variants admitted when genuine owner mechanics exist: farmhouse shelter, preserved-food storage, rainwater receiver, paid census office, grain elevator, manual reserve depot, industrial small-glass workshop, segmented raw-water receiver, seed bank, wooden flax-tool workshop, wooden wash-tub workshop, wooden clog cobbler. Existing original art/cards reused, corresponding old visual-only models remain non-operational unless explicitly mapped.
- Actual finite raw water stock, preservation custody and warehouse capacity; census is read-only real resident census, not a new tax/currency grant. Glass actual four panes after paid materials/worker shifts; seed bank exact witnessed seed IDs and finite stock; tools/tubs/clogs actual inventory items, not automatic equipment, water/healing, loyalty or movement buffs. Compact admits reserve and glass with zero extra model/card bytes and authenticated old/new save fingerprint.
- Exact paid worker evidence, older migrations and adjacent gameplay tests accompany each change in [continuity ledger](continuity_and_acceptance.md). Stage/material closure, plan review and exact source guide prevent dead visual references from becoming functional through a menu shortcut.

## 3. City simulation, utilities and economy
- Actual early settlement flag, 30 named founders (10 male/20 female), citizen follow, existing seasonal calendar, construction ownership, housing, labor, storage, pasture and resource search systems preserved. User's revised trade-only OriginCoin policy is verified: no fresh tax, construction money fee, automatic salaries or passive balance. Buy/sell exact finite owned goods; reserve and saved historical legitimate receipts conserved. 3,594 focused checks and 1,833 broad historical migration checks passed. [Trade verification](origincoin_trade_only_verification_20270101.md).
- Astra's bounded electricity and wastewater contributions integrated and independently verified: paid local solar→transformer→sawmill with actual named work, weather outages, active paid repairs and same saved ownership; actual wastewater paid pipe/washing/treatment/drainage, finite sparse cap drain and exact fully retired endpoint demolition. No broad citywide multi-route grid claimed. [Power evidence](commissioned_power_v1_20270101.md), [wastewater evidence](wastewater_endpoint_demolition_20270101.md).
- Actual deterministic whole-world addressability: 1,500 × 1,500 km; 22,500 regions; 12km active coarse window bounded36 sectors +25 near detail chunks, 61 holders. Seeded terrain, integer coordinate origin rebase, off-window occupied region ledger; far inactive regions are mathematical, not eager 3D scene allocation. Eight actual host world/streaming suites 104,940/104,940. Extreme-edge pan and save/return preserve actual citizen/stock identities. No claim that every region contains full live AI or that physical device never stutters.
- Broader zoning intent, planning overlays, road-related local service, limited logistics and local utility ownership exist. Full automatic density growth, advanced vehicle traffic/path dispatch, general distributed utility networks, maritime trade, extensive disasters, large city population lifecycle and full reference-game mechanics are still incomplete. Retain Astra's independent tasks for these.

## 4. Research and mobile UI
- 93 real research families (88 practical/5 reference), 20 branches, 33 playable/9 reference method tokens; not the requested future 20,000 nodes/500 branches. Ordered prerequisites, costs1–5, origin-specific schools. Nominal 3 min per month at 1× (starter35y, elementary30y, high25y, university15y; unaided250y); strongest staffed/qualified institute boost 3–20% nonstack, no false passive school. Practical attendance requires real teaching; ordinary structurally operational school clock current policy verified. Actual 1,738 research timing checks. 
- Settlement-inspired original HUD, 75% canvas scale with protected essential physical48px touch targets. Categories, exact building previews, research-lock navigation, stock resource guide, stable scroll/link identity, region/coverage and Plan district layout. No proprietary asset copies. Plan mode uses ordinary real construction resources/labor, not instant free duplication.
- Corrected stale periodic selection retargeting for build cards, resource/recipe guide and research. New research clock explains real next point, pause/rate and tier progress. Critical actual wrong-research-spend on held touch during list refresh fixed, exact action/owner validation before commit. 2,394 focused + full-world checks, actual compact latest CI action test27/27. [Research action audit](research_action_identity_20270101.md).

## 5. Asset geometry, streaming and Android 
- Current compact stage 179 GLB packs /229,090,380 raw bytes, 464 ETC2 assets/90,369,416 compressed disk bytes vs theoretical 652,766,472 RGBA8 mip bytes, zero compact resolution-cap violations. Original source and archive preserved; 7,605 source files/119 split groups checked. Developer stage intentionally larger213 packs/384,236,336 bytes; integrated274 packs/439,778,696, below unchanged421MiB cap. Developer/integrated texture cap exceptions are not approved compact.
- 26 active citizen archetypes (78 R0/R1/R2 tiers): 2,099–2,100 /476–500 /139–140 triangles. 112 other historic citizen models not yet certified/admitted. Future-only preparations:125 missing/overbudget vehicle far roles (14 original compliant unchanged), 67 animal far roles repaired outside roster (86 active primary +10 juveniles,3 compliant unadmitted),19 flora geometric far roles (one pecan blocked,156 unattempted). No claim that future prepared packs are already active, no mass admission loading all GLBs.
- Explicit benchmark overlay actual metrics, bounded frame observations, Android QA-only telemetry and ADB PSS. Latest V1 software emulator snapshots 479191/621697/688293/893500 KiB across native x86 API24/30 and translated ARMv7/ARM64. API24 QA guest ~3GB, sampled process PSS peak440828KiB, requested 1×/8×/120× actual 1/2/2 days/15s, observed p95 166.477/243.311/252.161ms. **Not phone FPS/certification**, physical thermal/GPU residency unknown. [Compact evidence](v1_ci_evidence_8cd_20270101.md), [developer/integrated evidence](android_evidence_8cd_20270101.md).

## 6. CI and save compatibility

Latest game runtime `8cd7d3b74c102a519b99c32359f3f5d341d94df6`:
- [Fast coding + complete independent](https://github.com/MrRedhood/OriginFall/actions/runs/53053401714): coding SUCCESS, complete running as of 05:20.
- [Compact V1](https://github.com/MrRedhood/OriginFall/actions/runs/53053401663): build and 4/4 emulator jobs SUCCESS; actual 202 verify logs clean and new research marker passed.
- [Developer](https://github.com/MrRedhood/OriginFall/actions/runs/53053401688): build and 4/4 SUCCESS.
- [Native integrated Android](https://github.com/MrRedhood/OriginFall/actions/runs/53053401723): build and 3/3 SUCCESS.
- [Host integrated](https://github.com/MrRedhood/OriginFall/actions/runs/53053401764): SUCCESS.

Older source ceaf strict411/411 previously green. Older797d [strict](https://github.com/MrRedhood/OriginFall/actions/runs/53046048204) 416/424 failed seven same diagnostic cases fixed in f33; actual fresh 14 dual-policy reruns 4,788/4,788, zero diagnostics. Eighth outdated historical prefix assertion fixed test-only on main55582c5, actual immutable predecessor digest both original/current matches, preserved exact invalid-save atomic rejection, actual49/49. [Strict failure repair](strict_797d_failure_triage_20270101.md). Latest test-only change triggers new [coding/full](https://github.com/MrRedhood/OriginFall/actions/runs/53057619922), [V1](https://github.com/MrRedhood/OriginFall/actions/runs/53057619891), [host](https://github.com/MrRedhood/OriginFall/actions/runs/53057619958) and [native](https://github.com/MrRedhood/OriginFall/actions/runs/53057619973) workflows; no game code change. No claim full latest strict is green until completed.

## 7. Agent coordination
- [Antigravity tasks](../../Antigravity.md), [Antigravity handover](../../Antigravity-handover.md). Explicit no cloud computer, Blender or Godot access; repository/data/code-only, actionable specific source and asset/LOD preparation, Dot runs real engine checks. Do not duplicate existing verified 26 mobile citizens or repeated broad inventories.
- [Astra6.3 tasks](../../Astra6.3.md), [Astra handover](../../Astra6.3-handover.md), cloud-enabled actual runtime mechanics; bounded utility work integrated, verified substeps marked ✅, unfinished breadth remains open. Distinct owners; no shared simultaneous edits. Dot reviews/accepts each new handover. No external new handover seen after the accepted overnight work.
- The 500 original design proposals were delivered at midnight; they are future suggestions, not implementation claims.

## 8. Remaining priority / physical validation
1. Complete the fresh full strict run; repair only actual failures, avoid claiming partial CI equals full green.
2. Close exact source roots and recipe chains (spring water, specific honey/fish/halite, domestic metal/refining). Continue qualifying asset classes via genuine owner mechanisms; do not promote 1,504 reference plans indiscriminately.
3. Extend actual livestock diseases/veterinary care, capacity-driven logistics and meaningful seasonal crisis/health/service effects where still absent.
4. Advanced zoning growth, traffic, distributed grids, city-scale water/sewage, long-duration saves and growing citizens. Test material/rate conservation and multi-region state rather than adding placeholder data.
5. Physical 3GB Android phone protocol: run exact compact ARM release-like APK, note device/OS/GPU/ABI/seed; test at 8 and12km, 16km request safely clamps12; cold/warm launch, notch/fullscreen, starter/crowd/forest/market/road, zoom/follow, pan/edge return, real build and save/reload background. Observe 1×,8×,120× actual processed days, p95/p99 frame intervals, PSS/VRAM if available, 20–30min thermal soak plus 60min release candidate, crash/ANR checks. On-phone Benchmark→sample→Copy report; optional ADB when available. Aim actual35–60FPS under documented hardware settings, not emulator-derived. See [telemetry manual](android_soak_telemetry.md) and [low-end certification checklist](android_low_end_performance.md).
6. No new production APK publication authorized. GitHub CI artifact does not mean release. Current benchmark performance on physical ARM still unknown.



## 9. Cutoff status (05:57 IST)

Exact test-only revision55582c5: [coding fast](https://github.com/MrRedhood/OriginFall/actions/runs/53057619922) SUCCESS; [integrated Android](https://github.com/MrRedhood/OriginFall/actions/runs/53057619973) build +3/3 emulator SUCCESS; [host integration](https://github.com/MrRedhood/OriginFall/actions/runs/53057619958) SUCCESS; [compact V1](https://github.com/MrRedhood/OriginFall/actions/runs/53057619891) build +4/4 emulator SUCCESS. Complete independent on the corrected fixture tree is still executing; no full green claim. Developer latest unchanged runtime8cd build+4 SUCCESS.

Previous exact runtime strict8cd [53053401714](https://github.com/MrRedhood/OriginFall/actions/runs/53053401714) finished **430 pass /2 fail of432**, no unclassified/missing. Authenticated artifact18369134222 ZIP SHA256 `9062bfbe03205bea785f30712a6de085ea963665c8cf3fb119f8eaa60ff42475`. Seven prior resource diagnostics no longer fail. One failure is the outdated segmented receiver predecessor assertion already corrected and actual49/49 tested on current main. The other is newly observed `verify_starter_market.gd`: actual full strict log reports "Strict exact 3-node approval", causing early exit "Actual original art renders at all three LODs". The test still assumes only three approved nodes in Starter.PACK, while a later paid cobbler variant reuses that exact shared pack. Need explicitly verify the union of precise approved node names by actual content policy and run the market LOD regression, not simply relax the check or declare it fixed. This remaining issue is flagged for next work if no verified patch before cutoff. No evidence from this failing test that the underlying paid market stock/citizen mechanic was lost; its LOD verification did not execute beyond the stale/mismatched allowlist assertion. No full strict green until corrected exact rerun terminates successfully.

At 06:00 IST Dot stops own overnight operations and 30-minute reports. GitHub Actions already launched may continue independently. User-authorized Astra handover-only watch remains separate after06:30. No release published; physical phone test remains.

### 05:59 final focused correction

The second failure was independently reproduced and verified as a stale test-only shared-pack allowlist assumption, not missing market artwork. Exact approved dictionary now requires all three Starter.GEOMETRY entries and, only when enabled by developer tier, the three exact Cobbler.TRIANGLES entries. Compact remains three, developer six; the assertion checks all exact approved identities/budgets rather than a loosened count. Actual original market GLB imported (SHA-256 `066e5f4bb0cb07fe929199a9de5a983a2f2a2664aac38babc66a8807bde996ca`), full Godot4.8 market gameplay and near/mid/far render passed **STARTER_MARKET_QA checks=454 failures=0 day=4 deposited=10 released=10 state_sha256=4576e5854f2a372fc53a7a5fc0885ba8925e703aa1a4e405f946d1d2fac2159e** with no error. Exact verified new test blob `33470abe7f57942c2db2d6e3141e4c97c4953c21`. One test +6/−1 only, no runtime assets, code, stock or save modifications. Both remaining prior strict8cd failures now have actual passing focused corrections, but the full corrected CI has not completed and may run after the cutoff.
