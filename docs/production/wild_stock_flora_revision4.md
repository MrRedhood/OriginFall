# Wild-stock flora revision 4 — independent world habitat and gather expansion

Revision 4 adds a new regional plant pass for the existing botanical catalog and original exterior art. It adds no original artwork, recipe, or resource definition. The 271 existing flora profiles and 22 crop profiles retain their IDs, biological profiles and source pack mappings. Ten formerly catalog-only species now have actual reachable wild sources in newly generated independent worlds. Crop cultivars remain distinct from wild ecology; no planting or agricultural management system is claimed.

| Exact exterior | Finite Stone Age resource | Eligible world habitat | Existing capacity | Suitable simulated days to maturity |
| --- | --- | --- | ---: | ---: |
| PLT-000006 Blueberry | `blueberry` | Moist woodland/peat margins | 18 | 730 |
| PLT-000012 Bilberry | `bilberry` | Cool boreal/alpine/peat ground | 18 | 730 |
| PLT-000013 Lingonberry | `lingonberry` | Boreal woodland or suitable tundra/peat | 18 | 730 |
| PLT-000014 Cloudberry | `cloudberry` | Wet cool boreal/tundra/peat ground | 12 | 100 |
| PLT-000015 Mulberry | `mulberry` | Moist temperate woodland/loam | 36 | 2,920 |
| PLT-000030 Walnut | `walnut` | Fertile drained temperate woodland/terrace | 36 | 12,775 |
| PLT-000032 Hickory nut | `hickory_nut` | Fertile well-drained temperate woodland/upland | 36 | 16,425 |
| PLT-000033 Pecan | `pecan` | Warm drained alluvial river valleys/terraces | 36 | 9,125 |
| PLT-000161 Teak | `teak_log` | Warm seasonal/humid tropical woodland and loam | 240 | 10,950 |
| PLT-000162 Mahogany | `mahogany_log` | Warm moist tropical woodland/drained loam | 240 | 18,250 |

The food-only existing mappings do not permit wood collection, even where biological geometry/wood capacity exists. Timber mappings fell the existing mature source once, consuming its finite wood. No player inventory exists until successful reach, deterministic identity, source stock, era, calendar and transaction checks. Edible stock uses existing game-balanced regeneration (one unit per suitable day for berries, two for food trees; capacity bounds). Actual felling uses the local seed bank and existing 30-day delay, 28 suitable germination days and existing multiyear growth requirements. Cold hardy berries use explicit revision4 weather thresholds/dormancy, and tropical trees experience freezing stress. No calendar uses real-life waiting. Fruit stock is an abstraction: detailed species-specific fruiting seasons, quantity in physical units, pollination/pH, species subspecies or food safety are not simulated.

## Generation and persistence

- Newly generated independent-world menu worlds now explicitly use `FLORA_CURRENT=4`. The default constructor and historical reference/native geographic source still use revision0. Native OriginAI APIs and fixed or generated native coordinate contract remain unmodified.
- Evaluate **all existing rev0–3 source rules first**, preserving old primary and supplemental row dictionaries, salts, stable IDs and admission order. Only an empty 16m grid slot may evaluate the rev4 sparse 0.08 gate, salt437, then exact eligible species with independent salt438. This is deterministic/local/lazy with existing per-patch and global ecological owner bounds; no dense global plants/tree instances.
- Eligible rules require actual nonwater, nonsaline, nonfictional land and valid climate, soil type, annual temperature, base moisture, elevation, winter proxy and fertility. Existing landform/biome taxonomy is respected. Pecan was not broadened to arbitrary woodland: actual drained alluvial sites were found via river-adjacent sample geometry rather than atlas-center shortcuts.
- Existing explicit revisions are immutable. Pinned rev1, rev2 and rev3 contract digests remain unchanged. Rev4 digest `e67b4846bc36ef6b31e4f5174d090155dc258585df90cbca769cf98dc53e757d`. Earlier worlds do not acquire new species when loaded. New rows have `supplemental_revision:4`. Exact rev3 rows retain previous marker, priority and climate behavior under rev4.
- Genuine prior progressed rev3 save fixture `world_generation/tests/fixtures/flora_revision3_progressed.json` is copied byte-for-byte from the prior rev3 verification session (SHA-256 `b8ddffaaa5bdb1af253be5356751a2b51e27b5f7a8495c367feb94715fc836c9`). At day1 it holds exact genuine 10 fruit and 240 wood units each for jackfruit, chestnut and stone pine, all three felled. It is a compatibility test only, not new-world starter inventory.

## Ecological reference basis

Game habitat envelopes approximate representative taxa and use existing terrain/season proxies, not a detailed species field guide or exact optimization of Earth's distributions. Existing fictional planet climate, extreme scale and game-time profiles constrain the simulation.
- USDA Forest Service, *Blueberries*: https://www.nrs.fs.usda.gov/pubs/gtr/gtr_nrs68.pdf#page=29
- USDA FEIS, *Vaccinium myrtillus*, *Vaccinium vitis-idaea*, *Rubus chamaemorus*: https://research.fs.usda.gov/feis/species-reviews/vacmyr ; https://research.fs.usda.gov/feis/species-reviews/vacvit ; https://research.fs.usda.gov/feis/species-reviews/rubcha
- USDA Silvics, Red Mulberry, Black Walnut, Shagbark Hickory, Pecan: https://research.fs.usda.gov/silvics/red-mulberry ; https://research.fs.usda.gov/silvics/black-walnut ; https://research.fs.usda.gov/silvics/shagbark-hickory ; https://research.fs.usda.gov/silvics/pecan
- FAO forestry overview (teak natural monsoon forest habitat): https://www.fao.org/4/i0627e/i0627e11.htm
- FAO EcoCrop (mahogany habitat): https://ecocrop.apps.fao.org/ecocrop/srv/en/cropView?id=2022 and https://www.fao.org/4/Y4586E/y4586e07.htm

## Observed independent generated geography

All ten species found in both positive `1234567` and negative `-987654321` generated seeds. Actual tested environments include tundra permafrost ground (cloudberry/lingonberry), peat bog (bilberry), acidic boreal forest (blueberry), forest loam temperate woodland (mulberry/walnut/hickory), savanna seasonal loam (teak), rainforest humid weathered soil (mahogany), and drained river-valley alluvial loam (pecan). Actual two pecan sites had no surface water and were 36.9m and 208.8m from freshwater channels, respectively. Detailed stable source IDs and test coordinates are pinned in `verify_wild_stock_flora_revision4.gd`.

## Verification (host Godot 4.8)

- New full `verify_wild_stock_flora_revision4.gd`: **29,193/29,193**. Two signed generated seeds and 20 real named source locations: 6,782 exact unchanged old rows, including 50 actual rev3 rows; 355 new eligible rows met the previously-empty-cell and density rules; 1,152 prior automatic admission identities retained. All ten canonical resource capacities fully acquired via genuine transactions without remote or spoofed sources, repeat stock or unmapped timber. Actual new and prior progressed saves restored, their revision mismatches rejected. Climate response tests covered hardy berry dormancy, drought and tropical freezing. Detached exact real saved plant states under held suitable climate reached cloudberry senescence and 100 suitable maturation days, and teak/mahogany timber returned only after mature 10,950/18,250 suitable game days. All 40 existing imported R1 and lifecycle meshes validated against original GLB file checksums and existing wind shader. Long-term lifecycle QA is not decades of generated real climate.
- Actual new generated-world profile UI: **16/16**, genuine reachable streamed blueberry and teak source actions produced exact 10 berry units and 240 log units; live inline success and conservation. Headless mesh ray did not resolve, so the actual streamed source selection route was used.
- Rev3 generated-world source UI: **12/12** under rev4 default, genuine existing Jackfruit source still collects identical 10 fruit +240 timber.
- Actual flora profile truth: **2,510/2,510**. 42 actionable plants, 51 enabled actions, 2 later-era actions, 194 catalog-only flora. No fabricated medicinal or cultivated crop harvest.
- Actual previous regional rev3 biological/ownership/save suite: **11,647/11,647** with exact physical hashes, 2,814 prior rows and finite receipts, under current code.

- Prior rev2 full published rev1 progressed fixture and rev2 resource/recipe/save recovery: **4,224/4,224**.
- Prior rev0/1 full progressed fixture, deterministic terrain/identity, conservation and recovery suite: **8,477/8,477**.
- Exploratory bounded host natural-source projection timing, alternating old/new nine-chunk windows with warmup excluded (five samples each, concurrent shared test load; not FPS): tundra rows 119→143 and median 82.116→82.583 ms; temperate 509→517, 104.816→96.983 ms; rainforest 511→513, 84.882→84.756 ms. No consistent large median regression observed in these three samples; individual outliers reached 325.6 ms under shared load. This timing does not establish Android physical performance or end-to-end rendering.

No new mesh generation, Android physical benchmark, medical treatment system or OriginAI integration is claimed.
