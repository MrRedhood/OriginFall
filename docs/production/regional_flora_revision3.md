# Regional Flora Revision 3 — independent world habitat expansion

This revision connects three existing original exterior models and six existing canonical finite gathering resources to actual procedural terrestrial habitat generation. It is not new artwork, a new recipe, a full agricultural system, an OriginAI ecology integration, or a botanical prediction of a real planet.

## Source identities and playable pathways

| Exact visual | Food stock (mature collection) | Whole-tree timber | Suitable game days to maturity | Verified existing R1 pack |
| --- | --- | --- | ---: | --- |
| PLT-000022 Jackfruit | `jackfruit` | `jackfruit_tree_log` | 2,920 | `Wild_Fruits_Flora_003.glb` |
| PLT-000029 Chestnut | `chestnut` | `chestnut_log` | 10,950 | `Wild_Fruits_Flora_003.glb` |
| PLT-000031 Pine nut (stone pine tree) | `pine_nut` | `stone_pine_log` | 10,950 | `Nut_Trees_Flora_004.glb` |

Existing `plant_ecology_profiles.json` defines 36 edible units per mature tree, 2 edible units regenerated per suitable active simulated day (capped at 36), 240 game wood units on whole-tree felling, a 30-day seed-bank delay and 28 suitable germination days. Initial mature trees represent pre-existing wild ecology, not player inventory. All stocks require a genuine reachable individual and the existing authoritative gather transaction. Felling clears food stock, only a local seed bank can regenerate the tree, and occupation can defer growth. Winter dormancy, temperature and drought constraints affect progress. A game year is 365 simulated days, not real waiting time. No player planting of these three is connected; harvesting a resource with "planting" in its catalog potential does not unlock cultivation.

## Generation and compatibility

- `FLORA_CURRENT=3` for explicitly newly generated independent-world menu selections. The default source constructor, historical reference world, and fixed native coordinate source remain legacy revision 0.
- Revision 3 is additive: **the complete historical rev2 decision is evaluated first** on the existing globally stable 16m latitude/longitude grid. Only slots without any historical primary or supplemental tree may take a new regional tree. Salt 435 gates at 0.09; independent salt 436 chooses among allowed species.
- Regional admission uses existing annual temperature, stable base soil moisture, soil type, fertility, altitude, nonmarine/nonsaline land and a latitude-adjusted winter proxy. New species are restricted to actual suitable landform and biome IDs. No global dense flora allocation or speculative land area is added.
- Existing automatically admitted primary and rev2 plants retain priority before rev3 sources. Bounded prior per-patch limits persist. Explicit reach/provenance checks are still required to use a source outside the active automatic shortlist.
- Source identity, physical atlas, environment, geography-schema, and save schema are not silently rewritten. Revision3 rows carry `supplemental_revision: 3`; historical rows retain exact old dictionaries.
- Existing rev0 (including reference), revision1 and revision2 saves are loaded in their original revision. Cross-revision loading and unknown/malformed contracts are rejected. Saved metadata uses existing geography/session schema with an additional explicitly validated revision. No native/OriginAI owner changes or new production resources or recipes.
- Pinned contracts: rev1 `d0916f62162b8569b3926e49deb82ee3ecf298a7995ca25dc5b3f578d7f8232f`; rev2 `931dfb888c6d7466ed6c114751201e2b57aac51d9ecaa82c779964054543fc4a`; rev3 `623651316c4f68d158528c11a920b69566c989a9c67a949e32d1026b1ef5986d`.

## Habitat source and assumptions

These are game-balanced approximations, not scientific ranges or horticultural planting advice. Jackfruit is tropical, preferring frost-free warm, humid, well-drained habitat; chestnut prefers suitable warmer-temperate climates and drained moist soils; stone pine commonly occupies relatively mild, drier Mediterranean climates and can tolerate suitable sandy soils. The currently available OriginFall terrain categories and seasonal proxies cannot model precise soil chemistry/pH, yearly rainfall histograms, orchard management, genetic provenance, pollination, fruit season timing, or exact real-world yields.

- USDA Forest Service, *Tropical Agroforestry* (jackfruit species and habitat): https://www.fs.usda.gov/psw/publications/ipif/psw_1999_friday001.pdf#page=144
- USDA GRIN taxonomy, *Artocarpus heterophyllus*: https://npgsweb.ars-grin.gov/gringlobal/taxon/taxonomydetail?id=70095
- Chestnut climatic suitability/landscape study: https://pmc.ncbi.nlm.nih.gov/articles/PMC4364824/
- Sweet chestnut environmental suitability study: https://pmc.ncbi.nlm.nih.gov/articles/PMC8761792/
- FAO EcoCrop, *Pinus pinea*: https://ecocrop.apps.fao.org/ecocrop/srv/en/dataSheet?id=8647
- FAO, *State of Mediterranean Forests 2013*: https://www.fao.org/4/i3226e/i3226e.pdf#page=95

## Verification evidence (actual host Godot 4.8)

- `verify_regional_flora_revision3.gd`: **11,647 checks, 0 failures**. Compared 2,814 prior rows exactly and 48 new eligible rows across 6 anchors in 2 independently generated signed seed worlds. All 1,152 prior automatic-admission source IDs retained. Exact physical hashes remained unchanged. Genuine resource receipts conserved 10 food + 240 timber units each, denied remote/spoofed identity and repeat harvesting, persisted selected felling state through actual session save/load, rejected revision mismatch. Simulated multiyear suitable-day timing was tested using an explicitly detached continuation of the actual saved felled biological source records under held home conditions; it is not decades of actual weather. All three genuine exterior R1, seedling, harvested and dead meshes imported and existing wind shader accepted 17m/s.
- `verify_flora_profile_truth.gd`: **2,510 checks, 0 failures**. 32 actionable plants, 41 actual conditional action mappings, 2 later-era actions; 204 rather than 207 catalog-only entries. Exact existing resources and profile categories remain intact.
- `verify_woodland_flora_ui.gd`: **11 checks, 0 failures**. New rev3 menu world still exposes exact old rev2 streamed poplar and finite 240 log felling; actual source selection/action dispatch, not a physical device or guaranteed screen ray pick.
- `verify_regional_flora_ui.gd`: **12 checks, 0 failures**. Actual newly generated revision3 scene, exact streamed Jackfruit, truthful profile, real 10-fruit and 240-timber dispatch, conserved inventory and retained felling feedback; headless mesh ray did not resolve, so the test used the actual streamed source selection route.
- `verify_woodland_flora_revision2.gd`: **4,224 checks, 0 failures**. Exact existing revision1 progressed fixture and revision2 resource, recipe, save/restore and checksum behavior.
- `verify_supplemental_flora.gd`: **8,477 checks, 0 failures**. Exact old reference rows/revision0 previously published progressed fixture, revision1 additive identity, habitat, finite gathering, prior save recovery.
- Source IDs observed: positive seed 1234567: chestnut `51000071:25399277`, stone pine `55906279:272998955`, jackfruit `65965827:305023667`. Negative seed -987654321: chestnut `50434970:22996546`, stone pine `55906297:272998999`, jackfruit `67165100:140486801`.
- Real R1 source extents: jackfruit height 12.15m / radius 5.17m; chestnut 13.55m / 8.10m; stone pine 19.67m / 13.61m. Shared existing GLB source hashes and stumps are unchanged; no additional geometry or texture duplicates.

Limitations: the independent manual resource owner is not equivalent to NPC-operated agriculture; fruit/nut regeneration is a game-day stock abstraction. New plants are not globally guaranteed in an arbitrary local area and old saves intentionally do not acquire new seed distributions. Native OriginAI geography source remains unchanged. Android physical-device performance and botanical realism are not established by headless host tests. No new primary asset count is claimed.
