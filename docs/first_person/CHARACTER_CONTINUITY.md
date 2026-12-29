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

## Scope correction 2026-12-29 23:36 IST (latest)

Initial selective interior upgrades: **hospitals, universities, schools, farms and comparable functional facilities**. Ordinary residences remain exterior-only. Story-specific buildings are explicitly deferred until story development; do not create them now. This supersedes the earlier story-location wording.

## Source and CI checkpoint 23:38 IST

- Nine packed, clothed first-person Blender master candidates generated. Each uses 53 bones, five facial morph channels, four body clips and five facial performance clips after the face pass. Source-only fiber groom on each candidate; close-up quality still under visual review.
- Source pipeline: `first_person/authoring/`, commit `e30dd09d007f5604c189166c3cfcd9a8018c137f`. Pinned independent official Blender 4.3.2 smoke regenerated Om adult R0 byte-identically (`29deb17967e1bfad47221ebd2aae55ad1dff149e90c5538da1e0b23a51cf9d22`) with 50,754 triangles, 53 joints, zero bad weights/degenerates, 9 motion/face clips and 5 morphs. Local Godot 4.8 three-tier preliminary checks: 122/122, actual skeleton and face movement. Later source revisions of lower tiers are being rechecked.
- Fixed actual visual defects from candidate renders: floating/clipped goggles, Om colors and shoes, hair appearance, hands intersecting trousers, socks clipping calves, source shirt logo. Final adult renders inspected; quality is realistic-style but not yet reference-level photorealism. Six younger age models remain age-appropriate clothed and remove covered body mesh/unused skin texture areas.
- Dedicated [candidate CI](https://github.com/MrRedhood/OriginFall/actions/runs/52582163041) started on `1441b5191a435b439f6ca5faae85e7121751ee79`. Build uses exact Blender/Godot and CC0 pack checksums. On successful binary and Godot validation it will publish only the isolated candidate assets to `first_person/candidates/`, keeping all original city-builder and OriginAI files untouched. CI status currently running; no remote asset publication claimed.
- Next: finish visual review of all nine and actual 27-GLB validation; record exact receipts, then begin functional facility interior pilot. Never conflate candidate approval with final production/physical Android verification.

## First 30-minute checkpoint — 2026-12-29 23:48 IST

- Nine actual packed Blender masters generated and reopened; master evaluated geometry 479,456–512,960 triangles each, 4,268–5,500 master-only hair fibers, 53-bone rigs. Total packed masters 124,586,141 bytes. Actual age-stage rendered lineup inspected. Five expression morphs, five face performance clips and four movement clips at R0; fully clothed and exposed-skin-only validation for minors. Fine cinematic photorealism/IK/physical Android FPS still not production-approved.
- 27 real runtime GLBs: R0 38,108–50,754 tris, R1 17,082–17,095 tris, R2 4,269–4,274 tris; texture limits 2048/1024/512. Total GLB bytes 244,092,056. Actual binary QA 27/27, zero degenerate triangles, joint or skin weight errors. Godot 4.8 actual import and animation checks **978/978** including facial morph motion; machine-readable [receipts](verification/CHARACTER_QA_20261229.json).
- Younger collar coverage and more rounded child facial proportions fixed and revalidated; source commit `062ba9c7a90f6719546be45db4a20a959a4774b9`. Older candidate CI explicitly superseded/cancelled after correction. Current [CI run 52582524292](https://github.com/MrRedhood/OriginFall/actions/runs/52582524292) building isolated candidate art; remote publication pending. Original city-builder and OriginAI unchanged.
- Actual Blender master pilot for hospital PBL-000039 began after local character checks. 6 functional ground-floor rooms, 7 doorway portals, 95 candidate static collision boxes, 515 source objects. All 6 target cells reachable on pilot grid. No hospital runtime export or visual acceptance yet; upper levels locked and future work. See [functional facility queue](FUNCTIONAL_FACILITY_UPGRADE_QUEUE.md): hospital, school, university, farm barn and greenhouse; story-specific buildings deferred.
- Next: inspect hospital exterior/interior/cutaway and ground collision/GLB, refine physical first-person materials and room placement, package separately, then proceed with education/farm facilities. No 4,243-asset completion claim; existing source remains preserved.

## Character publication checkpoint — 2026-12-29 23:52 IST

GitHub [run 52582524292](https://github.com/MrRedhood/OriginFall/actions/runs/52582524292) build and publish jobs **both passed**. Exact remote main publication commit `e370985fc9894f9d6372d34c1e58c93a6212f4d8` contains nine packed editable .blend masters, 27 real GLBs, 18 source renders and QA receipts at `first_person/candidates/`. Remote binary validation: 27/27, no failures; remote Godot 4.8 test 978/978. Remote GLB byte total 244,093,384; all 27 triangle totals exactly match local; remote SHA hashes are independently verified and differ from local export hashes, so no CI byte-identical claim. Candidate art is not connected to OriginFall city-builder or OriginAI; cinematic photorealism and real Android device acceptance still outstanding.

Hospital ground-floor pilot generated actual runtime GLB after removing 208 collapsed font/bevel triangles in the derivative: 39,912 triangles, zero remaining degenerate triangles, 56 zone/material batches, 4,600,988 bytes, 109/109 actual Godot checks including physics queries with 95 AABB colliders and six reachable room centers. Actual exterior pilot render inspected and exposed upper façade corner gaps; correcting them before final visual acceptance, plus inspecting ground interior. No upper-level playable geometry claimed.

## Second 30-minute checkpoint — 2026-12-30 00:18 IST

- Published character batch remains verified: GitHub run 52582524292 both jobs successful; remote commit e370985fc9894f9d6372d34c1e58c93a6212f4d8, nine Blender masters, 27 GLBs, 978/978 Godot checks. No production close-up or physical-device approval.
- Functional interior batch (hospital, school, university, cattle barn, greenhouse) completed locally: 22 ground-floor functional rooms/areas, 396 candidate colliders, 205,864 triangles across five GLBs, 30,628,920 GLB bytes, 181 zone/material batches, zero binary degenerate triangles. Seven verified CC0 photographic PBR source sets (21 pinned 1k maps), 20 applied material slots and 512px runtime map caps. Godot 503/503 actual checks including capsule entrance/reachability; reviewable renders. Source commit 3bfa72e9ceba1f4296750b8f09ba15f01be65384, local receipts in verification/FACILITY_QA_20261230.json. Remote run 52587388172 build and publish both passed; actual five facility assets saved on main at 5bd0a0bae7c198b2ff3b635d206e9a961b4e8e2c.
- Sixth functional facility candidate, PBL-000106 veterinary field clinic: actual packed Blender master, 14,278 runtime triangles, 5,067,664 GLB bytes, 29 mesh batches, six CC0 PBR applied materials, 53 collision boxes, three reachable rooms (waiting, exam, supply), zero degenerate triangles and 73/73 Godot checks. Visual exterior/waiting preview inspected. Source staged under next_batch; copy build_vet_clinic.py beside the existing facility authoring scripts to run. Actual runtime not yet published remotely. No ordinary or story-related building interiors.
- Three verified original-ID close-detail photogrammetry prop variants: apple harvest stock PFS-000001, modern covered rain barrel HUT-000039 and unlit hurricane lantern LGT-000040. Three editable masters (2,848,274 bytes), nine GLBs (5,675,568 bytes), 0 degenerate triangles, ground pivot within 1 mm, normal/roughness maps and texture caps 1024/512/256. 37/37 actual Godot import checks. All rendered master previews inspected. Source and exact CC0 manifest committed 26be87a3fc60937776b6826ece7c63084fec9db5. GitHub build 52588628158 passed binary 9/9 and Godot 37/37; publication failed before execution due to invalid download-artifact commit pin. Pin corrected 3ad63dbf9d39b2d6a591593fb775296eab328fe5; retry 52589051300 running. Facility workflow successfully used the correct pin, so no change needed.
- Canonical upgrade ledger covers all 4,243 primary IDs with no duplicate; five candidate_verified_published and four candidate_verified_local (one functional building, three props), 4,234 remaining. This ledger does not count the separate nine protagonist life-stage candidates as nine existing archive primaries. Neither variants nor LODs inflate the inventory count. Existing main city-builder and OriginAI remain unchanged.
- Next: confirm prop remote publication result and publish vet clinic separately; continue only functional facilities and original-ID close-detail art. Update ledger with actual remote evidence and retain all source. Physical Android, playable first-person integration, cinematic visual approval and remaining catalogue work are not complete.

### Publication result before 00:18 IST report

Corrected prop [run 52589051300](https://github.com/MrRedhood/OriginFall/actions/runs/52589051300) both build and publish passed; actual 3 packed masters, nine GLBs, renders, binary and Godot receipts saved at main commit `94d9cd3e93fca6098792f50f1b64dc91fc48cf88`. Ledger now 8 candidate_verified_published, 1 candidate_verified_local (vet clinic), 4,234 not started; 4,243 total. Next: publish veterinary facility and continue priority functional facilities/close-detail prop upgrading. No physical Android performance claim.
