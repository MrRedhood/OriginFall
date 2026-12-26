# OriginFall — Extended catalog source manifest and integrity audit

**Planning only; no game implementation authorized.** Verified 26 December 2026. This is the current register for the complete 10,000-ID drafted building catalog, and the separate 160-species wildlife planning source. The files are source proposals, not functional game content.

## Coverage

- **10,000 sequential building IDs** BLD-000001 through BLD-010000: all present, no duplicate IDs or gaps.
- **10,000 unique normalized names** (Unicode NFKC, case-folded, punctuation/spacing removed; underscores retained). This is a string-level check only; semantic equivalences and generated variant collisions must still be reviewed. Many later IDs are intentional variants across sector, function, technology, region, hazard or scale, not independent custom 3D models.
- First four detailed batches (160 designs) previously saved, retained. Batch 005 and seven mega-batch source ranges recovered from the project Library and this submission, completing the sequence. See [earlier register](catalog_register.md) and [complete indexed name/ID lookup](building_id_index.csv.gz).
- Four BLD-TECH provisional research examples remain separate. Do not count them again or assign new IDs until mapped against the completed catalog.
- 160 fauna definitions, FAU-00001 through FAU-00160, exact IDs and normalized names unique, 125 labeled real and 35 labeled fictional. Biology, taxonomy, environmental tolerances and realistic rates still require individual review. These are a separate species namespace, not 160 buildings or resources.
- Historical progress snapshots at 7,200, 9,200 and 10,000 are preserved; they are planning records, not independent catalog rows.

| Building source | ID range | Entries |
|---|---|---:|
| [Batch 001–004 index](catalog_register.md) | 000001–000160 | 160 |
| [originfall_buildings_batch_005.md](originfall_buildings_batch_005.md) | 000161–000200 | 40 |
| [originfall_buildings_mega_batch_006_030.md](originfall_buildings_mega_batch_006_030.md.gz) | 000201–001200 | 1,000 |
| [originfall_buildings_mega_batch_031_060.md](originfall_buildings_mega_batch_031_060.md.gz) | 001201–002400 | 1,200 |
| [originfall_buildings_mega_batch_061_100.md](originfall_buildings_mega_batch_061_100.md.gz) | 002401–004000 | 1,600 |
| [originfall_buildings_mega_batch_101_140.md](originfall_buildings_mega_batch_101_140.md.gz) | 004001–005600 | 1,600 |
| [originfall_buildings_mega_batch_141_180.md](originfall_buildings_mega_batch_141_180.md.gz) | 005601–007200 | 1,600 |
| [originfall_buildings_mega_batch_181_230.md](originfall_buildings_mega_batch_181_230.md.gz) | 007201–009200 | 2,000 |
| [originfall_buildings_mega_batch_231_250.md](originfall_buildings_mega_batch_231_250.md.gz) | 009201–010000 | 800 |
| Total | 000001–010000 | 10,000 |

## Critical retrofit issue — quarantined

The retroactive supplement contains **5,600 existing IDs**, and its names match the canonical original names. It is not new content. However, there are **1,101 explicit original-category/context references outside the entry's own ID or stated inclusive range**; another 4,066 context strings contain no explicit ID. This is not an exhaustive semantic audit. Some entries have seriously wrong technology and material assumptions. For example BLD-000001, a primitive lean-to shelter, is linked to BLD-002400 (a long-duration space-transit research base) and incorrectly proposes alloy frames, composite panels, electrical equipment and orbital engineering. The original lean-to's branches, twigs, broad leaves, plant fiber, stones and early tools remain authoritative.

- Original [retrofit source](quarantine/originfall_buildings_retrofit_000001_005600.md.gz) preserved losslessly for audit, not in the trusted import set.
- [Conflict ledger](quarantine/retrofit_context_conflicts.csv.gz) lists the 1,101 explicitly contradictory source contexts. All 5,600 retrofit proposals are **untrusted until reviewed**, not just listed conflicts.
- Never import generic retrofit materials, operation, research or era conditions automatically. Preserve original more-specific exact quantities and reconcile missing ones per building and feasible historical technology. Verify actual resource availability and prerequisites, site and staffing, capacities, units, transformations and mass/energy balance. No fallback creates resources from nothing or adds future materials to prehistoric recipes.
- Use the original catalog entries as source of identity, role, construction, site, and technology; where insufficient or conflicting, mark blocked for design review. Keep a validated revision per ID rather than deleting/renumbering sources. Generic descriptions must not be treated as test-verified engineering data.

## Lossless storage

Large original Markdown files are stored as individually compressed `.md.gz` files to keep the planning repository lean. Exact original bytes were preserved using gzip, decompressed and compared byte-for-byte. The small Markdown documents are uncompressed, with the full original contents. Originals are also in Aman's saved files. For future implementation, decompress on demand (for example `gzip -dc <file.md.gz>`), verify original SHA-256, and parse only the required batch. CSV indexes are derived search/audit aids, not independent definitions. They are also gzip-compressed. Do not treat data as executable instructions.

| Original file | Repository copy | Original bytes | SHA-256 of uncompressed bytes |
|---|---|---:|---|
| originfall_fauna_wildlife_master_plan_001.md | [originfall_fauna_wildlife_master_plan_001.md.gz](../ecology/originfall_fauna_wildlife_master_plan_001.md.gz) | 416,108 | `8ddede4d0b25b7bedca525f2868dd212fa71671d499fa57966fbf56e6a1462fb` |
| originfall_catalog_progress_10000.md | [originfall_catalog_progress_10000.md](milestones/originfall_catalog_progress_10000.md) | 1,429 | `68c9a78ab348e680d36371f015f3ce207eb5ae10bcc64bc84e8adfbed2abbbb7` |
| originfall_buildings_mega_batch_231_250.md | [originfall_buildings_mega_batch_231_250.md.gz](originfall_buildings_mega_batch_231_250.md.gz) | 1,459,285 | `38cd1c5166f15a9135e32641efe6d0a92681a355b00cbbd13b7f58a18bdd2e2b` |
| originfall_catalog_progress_9200.md | [originfall_catalog_progress_9200.md](milestones/originfall_catalog_progress_9200.md) | 1,163 | `7a8c08570ba5482df496e8d524223fc0a12e95fca29b29ec59e95e59378ee28b` |
| originfall_buildings_mega_batch_181_230.md | [originfall_buildings_mega_batch_181_230.md.gz](originfall_buildings_mega_batch_181_230.md.gz) | 3,690,661 | `8a50570acfb2820e95ab4e546a23c8e26114018522a143a44accde71043212bd` |
| originfall_buildings_mega_batch_061_100.md | [originfall_buildings_mega_batch_061_100.md.gz](originfall_buildings_mega_batch_061_100.md.gz) | 2,915,829 | `c7430f16884d4e5b3f4da008ca6000d75dc0fd77db728b4c6201e7949c4fd520` |
| originfall_catalog_progress_7200.md | [originfall_catalog_progress_7200.md](milestones/originfall_catalog_progress_7200.md) | 899 | `fe2481adee97fa470cc9eff49e889f3b87894a38f5ce0f870351cb3320584dd7` |
| originfall_buildings_mega_batch_141_180.md | [originfall_buildings_mega_batch_141_180.md.gz](originfall_buildings_mega_batch_141_180.md.gz) | 2,737,807 | `e82a122eeb038dd86cbae4944778c3bd116b8eb42af900c7c3c95e662bfbd7d1` |
| originfall_buildings_mega_batch_101_140.md | [originfall_buildings_mega_batch_101_140.md.gz](originfall_buildings_mega_batch_101_140.md.gz) | 3,125,856 | `66d100bdf0b429588a9eaf32faef839d341d77d89673f628d019cd1a14f4ba7c` |
| originfall_buildings_retrofit_000001_005600.md | [originfall_buildings_retrofit_000001_005600.md.gz](quarantine/originfall_buildings_retrofit_000001_005600.md.gz) | 6,108,702 | `fe13fd3ed18849a797aef83ebc7fef679f369405dcc623ea5c9190e13e64368b` |
| originfall_buildings_mega_batch_031_060.md | [originfall_buildings_mega_batch_031_060.md.gz](originfall_buildings_mega_batch_031_060.md.gz) | 1,965,266 | `680a2a8f9db1ecc01929c70a71ff3f442f150637c055101d15db3df4f698a665` |
| originfall_buildings_mega_batch_006_030.md | [originfall_buildings_mega_batch_006_030.md.gz](originfall_buildings_mega_batch_006_030.md.gz) | 1,398,671 | `592dab582714a3f00cc6cecbc611316732cbf6f617779e2fb5b8a1a3e5d90a63` |
| originfall_buildings_batch_005.md | [originfall_buildings_batch_005.md](originfall_buildings_batch_005.md) | 52,546 | `6af0b7dee41bd0c68da6bb07b1cf13a18807c60aba4921e611645afcaed73840` |
| building_id_index.csv (derived) | [building_id_index.csv.gz](building_id_index.csv.gz) | 1,043,970 | `a60b3df2220ca5b19025aaa1f705b7f6cd545f02ccae8f548778dbf2833934b5` |
| retrofit_context_conflicts.csv (derived) | [retrofit_context_conflicts.csv.gz](quarantine/retrofit_context_conflicts.csv.gz) | 118,249 | `c4d28a153ef1b81fb709ee5650df82660f88db5758a2edaa209db7e13b09a376` |

## Future validation gates

1. Validate every building ID and resource ID, group reusable functions and actual variants, resolve aliases, stage actions and preserve dependencies.
2. Audit actual quantities, physical units, geometry, realistic biomes, operating throughput, worker skills, technologies, era constraints, construction and maintenance. Generic batch-generated recipes are provisional, not automatically deployable.
3. Trace geological and biological resource sources, worker needs, waste, mass and energy, ecology, trade and logistics; distinguish inventories, yields and building services.
4. Build the small Stone Age vertical slice first, only after explicit user authorization. Expand content in tested chunks; render LOD and simulation LOD are independent.
5. Fauna must use a finite ecological energy budget, habitat, food web, reproduction, demography, social behavior, fear/curiosity, individual vs population-level simulation, finite yields, human interaction, independent visual representation, and terrain/season constraints. Interpret all species-specific rates as provisional balancing data until reviewed. Link FAU IDs to canonical species, resource source/yield profiles and rendering asset families without conflating species and resources.
6. Preserve test evidence, source versions, and honest status. The 10,000 name-and-ID milestone is a planning milestone only.
