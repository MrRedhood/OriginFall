# OriginFall — independent contribution review, 1 January 2027

Review scope: the 20 main-branch commits after live gameplay revision `0ea8b5edfbf59e556611cacb1140a60a73c49390` through `174bf3936bb3de2db6d9fa72fbe1fc79ad19f9de`. No changes to the live world_generation tree were introduced by these 20 commits. Preserve all source files and archival assets. A successful disposable fixture is not a shipped game mechanic.

## Published baseline
- Developer: 898 operational/conditional construction plans, 1,475 reference-only. Compact: 890 operational, 1,476 reference-only.
- 761 executable recipes, 94 reference-only; 97 research families (92 operational, 5 reference-only). 882 conditional resource routes, 673 acquisition witnesses. 209 resource gaps, 240 recipes still lack complete input chains, 198 terminal roots. Zero ordinary playable construction-stage material gaps. Baseline compiler 17,416/17,416.
- Morning commits 33bb15e and 0ea8b5e introduced actual source, workshop, education and climate improvements. The scheduled morning sprint was interrupted; unpublished experimental work is not counted.
- Exact baseline CI: coding job successful but complete-independent failed five regressions; V1 failed wild-seed parse check, despite geometry checks passing (4,345 source and 8,598 Godot checks). Developer preview, host and integrated Android workflows successful. No physical phone performance or new release verified.
- [Coding](https://github.com/MrRedhood/OriginFall/actions/runs/53080417149), [V1](https://github.com/MrRedhood/OriginFall/actions/runs/53080417130), [developer](https://github.com/MrRedhood/OriginFall/actions/runs/53080417080), [host](https://github.com/MrRedhood/OriginFall/actions/runs/53080417081), [integrated Android](https://github.com/MrRedhood/OriginFall/actions/runs/53080417098).

## Antigravity / other repository-model deliveries
| Commit | Review / disposition |
|---|---|
| bd613edab7fd | AG-A11: Build-card metadata reproduced exactly. Of 898 plans, 121 direct V1 atlas, 1 developer-only WebP, 755 gallery, 21 lacking direct keys (14 aliases, 7 lighting). Direct-key absence is not proof of missing runtime cards; existing game resolves aliases and schematics. Metadata accepted, no mass card replacement. |
| 05be4f3d5846 | AG-A06 audit regenerated exactly. Eleven eras; 42 recipe tokens, 33 usable/9 reference-only. No playable recipes in audit's Copper/Space/Far Future token groups; not a canonical research count or source witness. |
| 7011014ee55c | AG-W08 standalone livestock contract: 3/3 original tests passed. All five deliberately malformed rehashed saves accepted (nonexistent IDs, male pregnancy, forged worker, altered receipt, zero medicine debit), and healthy paired animals completed no birth in 280 days. Existing husbandry authority remains in charge. Reject replacement save/transfer/breeding/vet implementation. |
| 19c0434b4c2d | AG-A12 two asset briefs; seven proposed material IDs absent from canonical catalog. Not validated recipe or model production. |
| 3e357450d01c | Q01 manifest paths wrong; can report success checking zero manifests. Not an acceptance gate. |
| e798b1a104bc | Q02 only scans external image disk bytes, omits embedded GLB and ETC2 import; empty folder can pass. Not Android memory verification. |
| fc08547e7401 | Q03 accepts 99 km active window in 1 km world with 9,801 vs 1 chunks; negative chunk size accepted; memory-bound flag hardcoded. Not a streaming benchmark. |
| 67173f6a37dd | Q09 comparison output contains predetermined claims, not independent runtime evidence. |
| 6bb4a0fc7ddb | Q10 continuity script does not actually verify current live evidence. |
| afc22cf9244b | Final verification emits predetermined success/counts; not CI. |
| ba5f0e43baaa | Core readiness similarly does not establish actual game readiness. |
| 29107a0c28d4 | System integrity summary contains deterministic claims without executing underlying checks. |

Eleven exact tooling tests passed; broader sparse-checkout discovery ran 120 (110 successful, 10 errors with absent assets). No claim of full test suite success. A12 needs actual canonical resource IDs. Q01/Q02/Q03/Q09/Q10 need fail-closed data/provenance and actual measured evidence. Antigravity remains repository-only; Dot runs engine/asset/device verifications.

## Astra 6.3 deliveries
| Commit | Review / disposition |
|---|---|
| 19b9ab0a4eb9 | District, citizen, traffic/utility, damage owners and native/scale proposal, staged only. Incident fixtures independently tested. |
| 6d1a8f8d4b93 | Six sealed aromatic workshop recipe proposal, staged paid-process fixture 98/98. Reconcile exact site and recipe ownership before live activation. |
| 66b4d3e2e60e | Interrupted workshop replay, receipt reload memory and district milestones proposal. Backend/staged, no live proof. |
| 7cb7f23315dc | Timed paid watch dispatch, priority panel and route/replay journal. Staged only. |
| 835e18d06bcc | Household case/repair/portable recovery using paid commands. Staged only. |
| 84d76d94c7c9 | Bounded survey and stale arrival, bool/weather/checkpoint replay fixes. Staged only. |
| 5c1325ccef90 | Order/reserve, incident and dense district/replay fixes. Supply/carrier order modules have no live dispatch/panel binding. |
| 174bf3936bb3 | Broad manual-workbench proposal. 1,475 previously reference-only plans get generic support tasks, not their primary roles. For example gravity separation mills get emmer flour, power-generation sites get wood drying, clinics get linen weaving, sewage sites get water jars. Fixture-funded anonymous jobs and granted tech establish escrow, not actual source access or matching service. Never promote the 1,475 as fully operational; only activate narrow proven same-role work. |

All ten incident patches applied in disposable checkout at current main and independently ran AS_INCIDENT_QA 148/148, ASTRA_DISPATCH_QA 155/155 (303/303). Live incident save rejects orphan incident-watch reservations; incident owner missing from normal reservation index, wildfire/hail not produced by normal climate, 2,048-day cap too short for long games, trusted clock/replay/utility ownership pending. No live incident promotion. Android paired-parser tests 5/5; not physical-phone evidence.

## Integration rule
For each accepted change, retain canonical owner, matching primary role, finite paid inputs, true research gates and save authority. Mark completed only for actually activated and tested scope; maintain separate agent tasks. Do not equate a checked fixture, a raw visual key or a report count with playable content.

## Narrow activation candidates and regression evidence
- Primitive Woodworking Shelter BLD-000151 and Lumber Seasoning Yard PBL-000112: only existing exact oak/birch bark recovery and green-to-dry firewood recipes. 13-site actual session 640/640, 26 completed paid jobs, 62 actual craft shifts; new oak/birch jobs yielded 12 green firewood + 2 oak bark + 2 birch bark, and paid drying produced 7 dry firewood from 10 green firewood. No additional invented technology, material or production formula. The other generic support benches are not promoted.
- BLD-000117: exact six aromatic feed recipes with finite herbs/water/dry firewood/clay-pot bill, named craftsman shifts, 12 irreversible sealed vessels per site, no fabricated effluent treatment or free water. Process-only 98/98 plus compact content-profile 98/98 (not Android export); normal quota 190/190, quota reserves 96/96. Combined process plus two benches compiler 17,450/17,450; developer 901 playable/1,472 reference, 767 executable/88 reference recipes, 888 conditional resource routes, 679 acquisition witnesses, 92/5 research families, 34/8 tokens. Combined manifest SHA256 f571857df9e6d54e6a9258323941fa3979f746a585665eaa7cac74a4fcb19c0f. 
- Existing pasture HUD gains an observed adult male/female census by breeding species; only actual living nonelder adults, no promise of conception or extra state. Read-only owner fixture 13/13; unchanged snapshot and detached result.
- CI fixes: wild seed script indentation, exact research-tier receipt marker, boar profile links, historical manual charcoal workshop no longer routes to obsolete alias, exterior gate expected list changed only for four activated plans. Research-tier 779/779, animal guide 2,331/2,331, common guide 96/96; full staged exterior/wild checks still to be recorded.
- Full original Astra building harness independently reproduced 17,584/17,584 compiler, 7,434/7,434 session and 168/168 materials; 1,475 sites and 2,950 generic jobs. Rejection of mass promotion is semantic rather than a claim that the proposed test crashes.

## Combined runtime acceptance
- Combined exact source compiler repeated 17,450/17,450 and exact digest. Compact real catalog 893 playable / 1,473 reference of 2,366 total; 47 starter choices preserved. Developer actual build-menu category gate 405/405, actual imported developer guide 96/96.
- Five original CI regressions independently reproduced and fixed: research 779, exterior 5,643, alias 96, wild-seed 3,091, animal guide 2,331; 11,940 checks total, zero failures. Exterior and wild-seed ran against fully imported developer stage.
- Live livestock full regression 604/604, 600 days, six pens, 15 starting animals, 12 births, 197 milk, 505 eggs, 14 wool, 8,965 receipts; independent census 13/13. No new livestock transfer/veterinary owner.
- Baseline historical tests with noncanonical XDG path ran 1,832/1,833 solely because Godot DirAccess opened the project location rather than the profile; externally verified preserved corrupt file SHA exactly matched. Canonical-path full rerun is the proper test (no source save changes).
- Compact actual paid-alias/catalog acceptance 71/71 in imported developer stage with compact profile; 2,366 definitions, original catalog fingerprint preserved. This is not fresh Android export/emulator certification.
- Canonical profile rerun of historical migration suite: 1,833/1,833, zero failures. Exact corrupt quarantine bytes preserved and all six historical cohorts/legacy livestock accepted.
