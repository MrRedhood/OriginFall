# Forest-stock flora revision 5 — tropical foods and montane timber

This independent-world ecology change connects seven existing original botanical exteriors and their existing canonical wild-stock mappings. No new primary art, resource definitions, biological profile values, recipes, or OriginAI code. Existing cultivated crop catalogs remain non-wild; world generation does not invent farming. All player resource transfers still require a verified reachable procedural identity, authoritative calendar and exact finite stock.

| Existing visual | Existing Stone Age stock | Habitat | Existing finite capacity | Suitable simulated days to maturity |
| --- | --- | --- | ---: | ---: |
| PLT-000016 Wild fig | `wild_fig` | Warm woodland, rainforest or nonsaline alluvial ground | 36 | 2,555 |
| PLT-000019 Tamarind pod | `tamarind_pod` | Warm seasonal savanna and drained drier loam | 36 | 5,475 |
| PLT-000024 Passion fruit | `passion_fruit` | Warm humid named forest habitat, no open water | 12 | 730 |
| PLT-000036 Brazil nut | `brazil_nut` | Hot humid named lowland rainforest, nonflooded | 36 | 10,950 |
| PLT-000038 Macadamia nut | `macadamia_nut` | Warm humid named subtropical/tropical forest | 36 | 4,380 |
| PLT-000169 Ebony | `ebony_log` | Warm seasonal or humid named tropical woodland | 240 | 21,900 |
| PLT-000193 Sequoia | `sequoia_log` | Named montane woodland, 1,100–2,600m suitable game elevation | 240 | 36,500 |

Food resource lanes do not grant unmapped timber even when the existing visual has a woody form and biological wood capacity. Food source capacity and natural recovery are existing game-balanced stock values, not kilograms, exact seasons or claims about food safety. Fruit/nut trees regenerate two units per suitable day up to 36; the passion vine one up to 12. Timber felling is one finite event, followed by the existing local seed-bank delay, germination, 60/100 years of suitable simulated growth (not real-world waiting). Existing mature plants represent prior natural history, not player inventory. Passion vine forest membership is an ecological proxy; no explicit climbing-host mechanics, pollination, sex-specific botanical reproduction or orchard creation. Tropical forms are subjected to freezing stress; montane sequoia has bounded winter dormancy. Real greenhouse/agricultural plant lifecycles remain separate.

## Preserved geographic and save identity

- Newly generated independent-world menu uses `FLORA_CURRENT=5`. Historical reference, source constructor default and native fixed/generated origin geography remain revision0. Native OriginAI behavior/API/ownership is unmodified.
- Evaluate complete prior revision0–4 choices before sparse new regional pass on the same stable 16m grid. New gate probability 0.07 (salt439) and distinct deterministic pick (salt440); only unused old source slots may produce a new rev5 row. Earlier row dictionaries, identities, weather behavior and priority remain unchanged. New supplemental rows carry revision5 and rank after all prior sources in bounded ecological admission.
- Validate nonwater/nonsaline/nonfictional land, actual biome, landform, soil, annual temperature, moisture, winter proxy and fertility. Additional named-forest membership and minimum altitude constrain specific new species. No dense full-world allocations, arbitrary territory expansion or new planetary feature counts.
- Existing saved metadata uses immutable old contracts and existing schemas. Pin rev5 `ffbb97147479ccd5cdc313fa9626885c231bd5cb46871cddfd4c11a7eb6327be`; rev4 `e67b4846bc36ef6b31e4f5174d090155dc258585df90cbca769cf98dc53e757d` and rev0–3 unchanged. Cross-revision accidental upgrades remain rejected.
- Prior genuine progressed rev4 source fixture copied from the prior verification session, not created as new fixture inventory: `world_generation/tests/fixtures/flora_revision4_progressed.json`, SHA-256 `1ddbbac18ea6d60cc792db57be47cf76ba8f83ae5b9011be162ffb5b2784ae29`. Ten real finite prior stocks and the actual day-1 lifecycle state are preserved.

## Botanical basis and explicit scope limits

Game envelopes approximate representative wild taxa; existing original models and biological profiles are not exact species or engineering measurements. Ecological provenance:
- Kew POWO wild figs on seasonally dry woodland/alluvial margins: https://powo.science.kew.org/taxon/853797-1
- FAO/Feedipedia tamarind natural seasonally dry savanna: https://feedipedia.review.fao.org/node/249
- Kew POWO `Passiflora edulis` and FAO EcoCrop perennial climbing form: https://powo.science.kew.org/taxon/321964-2 ; https://ecocrop.apps.fao.org/ecocrop/srv/en/cropView?id=1633
- FAO Brazil nut native unflooded rainforest: https://www.fao.org/4/ap459e/ap459e00.pdf#page=164 ; https://www.fao.org/4/x5043e/x5043E05.htm
- Australian government wild macadamia recovery plan: https://www.dcceew.gov.au/environment/biodiversity/threatened/publications/recovery/macadamia-species-2023
- Kew POWO ebony seasonal tropical biome: https://powo.science.kew.org/taxon/urn%3Alsid%3Aipni.org%3Anames%3A322347-1
- USDA silvics/FEIS giant sequoia montane forest moisture: https://research.fs.usda.gov/silvics/giant-sequoia ; https://research.fs.usda.gov/feis/species-reviews/seqgig

**Intentionally deferred:** Coast redwood (PLT-000194). A targeted actual positive-seed survey found **891 existing named coastal forest cells adjoining ocean**, but the current local terrain resolver describes the qualifying coastline samples as rolling plains/savanna/alluvial soil in grassland/savanna biomes instead of appropriate coastal forest-loam habitat. Strict redwood admission found zero valid sites, so no permissive fake placement was added. Actual diagnostic examples and logs retained. Coast redwood needs a separate authoritative coastal forest landscape/climate revision consistent with old world saves. USDA natural moisture/fog forest reference: https://research.fs.usda.gov/silvics/redwood.
Other deferred catalog-only entries: guava (generic catalog cannot disambiguate wild guava from cultigen `Psidium guajava`, Kew https://powo.science.kew.org/taxon/urn%3Alsid%3Aipni.org%3Anames%3A600841-1); rubber tree (current mapping specifies plantation habitat); sandalwood (root host relationship not modeled); watercress (semiaquatic source requirements not supported by current terrestrial provenance); purslane (wild annual nature conflicts with existing nonannual profile, requires explicit lifecycle migration rather than silently changing global profile digest). No cultivated grains, oil crops or orchard cultivars are scattered as wild.

## Verified actual geography

All seven retained species were observed in both independent signed seed worlds (1234567 and -987654321). The new tests pin actual individual source IDs, geography and relevant old-source identities. Positive/negative giant sequoia sites occur in genuine named boreal/montane forest at 2,165.8m and 1,227.8m respectively. Brazil nut appears in named humid rainforests at 25.4m and 20.4m; passion vine and macadamia appear in named warm forests; fig/tamarind actual seasonal savanna sources; ebony named tropical forest. Existing giant sequoia R1 exterior height measured at 55.216m and original imported mesh 414 vertices, retained exact source geometry. Brazil nut R1 27.089m / 362 vertices. No new model assets or duplicate art.

## Verification evidence (actual host Godot 4.8)

- `verify_forest_stock_flora_revision5.gd`: **24,192/24,192**. Two signed generated seed worlds and 14 actual pinned identity sites; 5,792 prior-source rows identical, including 112 actual rev4 rows, 138 new eligible rows satisfy prior-empty-slot and density gates; 1,152 prior automatically admitted source identities retained. All 7 genuine finite stocks acquired once: 36 wild figs, 36 tamarind, 12 passionfruit, 36 Brazil nuts, 36 macadamia, 240 ebony and 240 sequoia stock units. Remote and spoofed identities, repeat consumption/felling and unmapped food-only timber denied. Actual prior rev4 progressed fixture and current rev5 save/restore/contract mismatch verified. Tropical freezing/drought/active weather and sequoia dormant cold queries verified. Detached continuation of actual saved biological records under held suitable home conditions demonstrated natural passion vine senescence, seed delay, exact 730-day suitable maturity and bounded regeneration; no premature timber before the 21,900/36,500 suitable-day growth periods. This is not decades of complete generated variable weather. Genuine original 28 imported R1/lifecycle meshes checked with actual pack checksums and existing wind material.
- `verify_flora_profile_truth.gd`: **2,510/2,510**. 49 actionable plant profiles, 58 enabled actions, 2 later-era actions, 187 catalog-only PLT records, 22 crop records. No new resource definitions.
- `verify_forest_stock_flora_ui.gd`: **16/16**; actual new generated scene, streamed wild fig 10 units and giant sequoia 240 logs from source-specific live profile actions, conservation and inline feedback. Headless mesh ray did not resolve; actual streamed-instance selection route was used.
- `verify_wild_stock_flora_ui.gd`: **16/16**, old rev4 sources still collectible under new current revision5.
- `verify_wild_stock_flora_revision4.gd`: **29,193/29,193** under rev5 implementation; 6,782 old rows, 355 previous rev4 new rows and all precise ownership/geometry/biological/persistence checks continue passing.

- Earlier revision3 regression **11,647/11,647**, revision2 progressed history **4,224/4,224**, revision0/1 original reference and progressed fixture recovery **8,477/8,477** under rev5 implementation.

Verification is host Godot 4.8 only. Physical Android FPS remains unverified.
