# Common settlement and advanced exterior reference profiles

250 previously generic, individually checked BLD visual profiles are improved. No additional art, resource/recipe definitions, construction grants, production rights, NPC behavior, research, civic operation, life support, or OriginAI integration is introduced.

## Selection and exact source

| Source family | Exact IDs | Count |
|---|---|---:|
| Education | BLD-000851–BLD-000900 | 50 |
| Civilian research | BLD-000901–BLD-000950 | 50 |
| Biome-adapted household / residence exteriors | BLD-000951–BLD-001000 | 50 |
| Common and modern civic services | BLD-001101–BLD-001150 | 50 |
| Speculative advanced environmental modules | BLD-001151–BLD-001200 | 50 |

Private main fixed at `ff96f3b9b150e96b4cb6b46a0c6dd6dde308ac37`. The exact 250 checked register rows (blob `46c8b8636fb17214ad1cf7ab567b98b719d09062`) match original profile and manifest names. The original compressed planning source `docs/buildings/originfall_buildings_mega_batch_006_030.md.gz` has exact Git blob `a795e02402f0109983d16be901ce701018cc1dab`. The 25 corresponding exact original QA manifests, fixed runtime path/blob metadata and other input hashes are recorded in [validation JSON](common_advanced_building_profile_enrichment_validation.json). Local manifest bytes match remote Git blobs upon removing trailing fetch-transport newline, without altering any content. This pass uses the original published QA manifests' geometry signatures, exact primary LOD node evidence and R0 mesh extents (not a new audit of every current full GLB binary). No current binary rendering or Android performance claim is made.

Each record now presents its individually authored exterior geometry signature and measured R0 visual-envelope width/depth on the horizontal plane. The latter includes decorative geometry and is not an exact construction lot, collision or site-authority measurement. The same canonical source ID and specialization, planned role/context, and actual profile scope are retained. The previous source text often described education and civic services as generic “feedstock”; these now use the original actual intended educational, research, household and civic contexts instead. Planned housing adaptation is never portrayed as validated hazard protection.

## Actual current availability

| Scope | Count | Verified meaning |
|---|---:|---|
| Art-only exterior | 244 | No exact current construction definition or station recipe; proposed uses and locations are planning context only. |
| Terrestrial construction, explicitly blocked operation | 2 | BLD-000928 Electricity Applied Research Laboratory and BLD-000929 Computing Applied Research Laboratory have existing exact construction definitions and 7 recipe records. Their current electricity/research equipment and environment blockers are unchanged; no operation or research is claimed. |
| Future unplaceable referenced station | 4 | BLD-001161 Orbital Fabrication Module, BLD-001167 Vacuum Fabrication Module, BLD-001170 Closed Loop Fabrication Module and BLD-001181 Orbital Life Support Module have 4 catalog recipe references and explicitly recorded missing engineered environments; no current placeable construction definition. |

The 11 existing recipe records are described only by their exact abstract stock output names and current blockers. This update creates no links from building profiles into stock inventory or actual commands. Technical research, radiation-shielded and space-environment appearances remain inert opaque architectural shells; no operating diagrams, scientific/industrial procedures, engineering or fabrication specifications are supplied.

Only the selected 250 records in BLD_6/7/8/9 change. The other 262 records across these four shards are byte-value equivalent at individual record level (including source, names, category and existing links). Stable names, IDs, categories and era/search values are unchanged for every record. Index and search files are untouched, and the existing three-shard cache is preserved.

## Verification

Actual isolated Godot 4.8 headless execution: dedicated 2,034 checks with zero failures, including all 250 read-only profiles, named source roles/visual envelope, actual construction availability, existing exact recipe output association and blockers, missing/future station placement rejection, no stock mutation and bounded cache. Additional profile and construction regressions are in [test log](common_advanced_building_profile_enrichment_tests.log).

Physical Android device testing/FPS are not claimed. No generated model or asset count change.
