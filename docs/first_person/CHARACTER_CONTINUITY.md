# OriginFall — First-person character continuity

Status: In progress. Started 2026-12-29 23:18 IST. The existing city-builder and OriginAI repositories remain unchanged by this experimental art lane. Main branch only; keep all old assets. New source and runtime art belong under separate first-person directories and must not be referenced by the city-builder by default.

## Approved character roster

| Stable art ID | Identity | Stage | Age (provisional for flashbacks) | Wardrobe/features |
|---|---|---|---:|---|
| OFST-OM-C | Om | child | 8 | white shirt, black trousers, goggles, blue/red eyes |
| OFST-OM-T | Om | teenager | 15 | white shirt, black trousers, goggles, blue/red eyes |
| OFST-OM-A | Om | adult | 18 | slim athletic, white shirt, black trousers, goggles, blue/red eyes |
| OFST-F24-C | Female A | child | 8 | age-appropriate everyday clothes, brown hair, dark eyes |
| OFST-F24-T | Female A | teenager | 15 | age-appropriate everyday clothes, brown hair, dark eyes |
| OFST-F24-A | Female A | adult | 24 | distinct adult silhouette, slightly brown hair, dark eyes |
| OFST-F28-C | Female B | child | 8 | age-appropriate everyday clothes, black hair, dark eyes |
| OFST-F28-T | Female B | teenager | 15 | age-appropriate everyday clothes, black hair, dark eyes |
| OFST-F28-A | Female B | adult | 28 | distinct adult silhouette, black hair, dark eyes |

Female names and exact childhood ages not specified; these are provisional IDs and design ages, not new city-builder canon. Maintain recognizable facial lineage across each life stage. All minors clothed and age appropriate. Use original faces and reference images for quality only.

## Acceptance gates

- Real editable Blender model per stage, distinct morphology, realistic proportional anatomy, layered clothing, detailed hair, eyes, UV/skin/materials, high-detail master and separate runtime tiers. Do not mark done based on a concept render or unverified geometry.
- Rig and test actual deformations; expressions neutral, happiness/smile, anger and sadness; walking, running, idle, emotional/interaction clips. Non-graphic adult romance only.
- First-person close-detail assets need real mobile performance validation; preserve optimized strategy LODs and explicitly distinguish source, preview, and runtime.
- Reuse only commercially distributable, verified-license external source models, not non-commercial, editorial or unlicensed content. Document provenance, original source version and modifications. No public distribution of supplied reference images.
- After verified nine character models, prioritize upgrades of existing art using a durable asset ledger, preserving source IDs and adding interiors only where appropriate to first-person gameplay. Do not regenerate unrelated duplicate assets.

## Checkpoint 2026-12-29 23:20 IST

- Verified existing main baseline `966962b8f1f6a8fc4e31cf37f6e1ef001e354a20`.
- Verified Blender 4.3.2 available in cloud environment.
- Official MakeHuman/MPFB core assets use CC0; code has a separate license. Source checkout MPFB2 `33c2ef9af463d4e3c245026dfb5e27902584102c` examined. Sources: https://github.com/makehumancommunity/mpfb2/blob/master/LICENSE.md and https://static.makehumancommunity.org/mpfb/faq/can_i_sell_models.html.
- Actual models completed and verified: **0/9**. Currently preparing commercially reusable core human rig, clothing and skin workflow. No art or game implementation has been published.
- Next: test generic clothed adult generation in Blender (age/face morphs, rig, licensed clothes and skin), then make distinct reusable presets and age variants. Render and inspect actual models before acceptance.
- 30-minute status checkpoint cadence while active. Each entry must append verified results, exact source/derivative paths, test receipts, unresolved problems, and next action. Do not claim continuous operation if tools or quota prevent it.

## Scope correction 2026-12-29 23:35 IST

Interiors are selective: hospitals, schools, universities and important story/gameplay buildings first. Most ordinary houses and buildings remain exterior-only. Character work remains first; no global interior rebuild or city-builder changes.

Checkpoint: actual nine first-pass packed Blender candidates exist locally (not yet final visual approval). Licensed official MPFB2 source and system CC0 pack verified; nine authoring/QA files committed in e30dd09d007f5604c189166c3cfcd9a8018c137f. Om adult prototype exported and actual prior Godot checks passed; final source revisions and all-tier batch validation are actively running. Model acceptance remains pending until all final revisions pass and actual render problems are corrected.
