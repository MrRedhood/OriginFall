# Exact V2 spring-water acquisition — 2027-01-01

## Owner and limits

The existing Nearby discovery, `LooseSources`, independent session and production ledger now have a distinct procedural spring seep source. No recipe input was renamed, no river/lake water is converted, and no new resource/recipe IDs or starting grants were created.

- Only previously empty V2 loose geographic cells on real moist inland slopes may qualify. The candidate is deterministic by seed and source cell, samples actual uphill/downhill topography and keeps all original geographic source classifications first. V1 and the retired sphere receive no new source.
- A candidate contains a finite 12–20-unit pool; discovery is read-only. A manual collection consumes that actual stock and credits the exact `spring_water` inventory via existing external receipt ownership and idempotency rules. The UI uses normal Nearby source details and collection. It is not a new inventory or a grant through an asset.
- A real completed calendar step replenishes at most two units when local weather permits; frost, drought, storm, deep snow, unsafe land access and built-over collection sites are denied. This is a local game microfeature model, not actual groundwater flow, an aquifer survey or real-world potability guidance.
- Ordinary source saves retain the same schema and earlier source classifications. Exact immutable regenerated source identity is checked during restore, plus receipt, stock and historical weather validation; original source files were not removed.

## Actual acceptance

Godot 4.8 headless, real V2 seeds 20261230 and 20261229, 30 deterministically discovered candidates in each sampled seed; exact same-seed replay. Focused regression:

`SPRING_SEEP_QA checks=39 failures=0 candidates=30 second_seed_candidates=30 capacity=20 collected=24 regenerated=4 freeze_day=103 site=SITE:20261230:43806182:87563906:spring_water`

This verifies the actual Nearby UI selection → independent-session collection signal → exact external receipt → exhausted pool, rejects duplicate/conflicting replay and fabricated source records, round-trips the exhausted source through the actual combined save owner, advances two real days, and collects exactly four genuinely replenished units. It also verifies the seed's actual winter closure, unsafe/remote/building occupation denial, no river/lake alias and a guide link to the exact source. No phone benchmark is claimed.

Independent full compiler baseline vs spring-only source:

| Metric | Before | Spring-only |
|---|---:|---:|
| Executable recipes | 761 | 761 |
| Playable resource routes | 868 | 869 |
| Conservative exact resource witnesses | 634 | 646 |
| Playable resources with unresolved source chain | 234 | 223 |
| Executable recipes with unresolved input chain | 325 | 290 |

Exactly 35 previously incomplete executable recipe input chains now have a complete abstract witness, not guaranteed quantities or paid construction/research/labor readiness. Twelve newly witnessed resource identities: apple_cider_vinegar, barley_malt, canned_beans, coconut_vinegar, fermented_cassava_flour, flatbread, grain_porridge, pasta, rice_vinegar, rye_malt, spring_water, wheat_malt.

Original baseline compiler 17,237 checks/0 failures and manifest SHA256 `a06f2e1f25830d8965b803cb1dd7454603c25980142218e7d310b545eae3c11e`. First measured spring draft full report passed every unchanged runtime/evidence assertion and had only the two expected stale exact count/manifest assertions; proposed spring-only compiler digest `6d7425fedde787916d4a7c3d10d825a15a51b52f3b1134ffb2bcaa6894acfef1`. Combined catalog changes may have a different digest. The integration owner regenerates and reviews the exact fixture after all parallel admissions.

No actual access/production guarantee across all 35 chains or Android release claimed; further finite sources, citizen worksite reservation, full combined CI and physical device testing remain.
