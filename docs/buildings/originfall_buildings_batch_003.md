# OriginFall — Building Catalog Batch 003

**Planning specification only. No implementation authorization.**

IDs: BLD-000081–BLD-000120. Forty resource-processing buildings. All figures are **illustrative game-balancing estimates**, not engineering or biological guarantees. Construction material masses/volumes are not production inputs. Recipes must eventually resolve to canonical resource IDs and use a mass-balance ledger, with water and combustion gases explicitly tracked.

## Global design rules

- Building placement must evaluate soil bearing, slope, flood exposure, access, logistics, freshwater, waste, fire safety, and local zoning/technology.
- Operating recipes require valid inventories, labor, tools, utilities, storage, and output capacity.
- Output cannot exceed accounted input mass without additional sourced inputs; evaporation and emissions are tracked, not silently destroyed.
- Animal slaughter, carcass dressing, butchery, and tanning are distinct transformations; never duplicate the same hide, meat, or bone at multiple steps.
- Process time is elapsed game time at baseline tools, not an animation timer. Multiple lines may operate in parallel only where capacity permits.
- The world continues simulating offscreen; visible animations are presentation only.
- Wastewater, pathogens, odors, fires, and pests affect local health/ecology and require infrastructure or mitigation.
- Technologies may unlock improved recipes or alternative materials without invalidating earlier methods.
- Model families should be reused across structures; 4 visual LOD tiers and low-cost world-map representations.

## Building definitions

### BLD-000081 — Primitive Butcher’s Shelter

- **Era:** Stone Age.
- **Construction bill:** wood poles 180 kg; branches 80 kg; thatch 100 kg; cordage 12 kg; stone 250 kg.
- **Placement:** dry ground; clean water access; downstream from drinking-water intakes. Avoid floodplain unless engineered; slope typically ≤8° for basic buildings, ≤5° for large industrial structures unless terraced/founded.
- **Construction effort:** 90 baseline person-hours; site preparation and logistics add time.
- **Operations:** 1–3 butchers; sharp stone blades. Inputs require delivery and adequate storage.
- **Example processing recipe and cycle:** 100 kg dressed carcass → 65 kg meat, 15 kg bones, 8 kg fat, 7 kg edible offal, 5 kg trimmings; 3 h.
- **Maintenance:** tool sharpening/repair, structural wear, cleaning, pest control and replacement of worn equipment as applicable.
- **Asset specification:** reusable modular structure, operational props, construction/ruin variants, four LOD tiers; animate only when visible and near enough.

### BLD-000082 — Butcher’s Workshop

- **Era:** Neolithic.
- **Construction bill:** timber 1.5 m³; stone 1.5 t; clay 0.6 m³; thatch 200 kg.
- **Placement:** market access; washable work area; waste removal. Avoid floodplain unless engineered; slope typically ≤8° for basic buildings, ≤5° for large industrial structures unless terraced/founded.
- **Construction effort:** 210 baseline person-hours; site preparation and logistics add time.
- **Operations:** 2–5 butchers; cutting tools. Inputs require delivery and adequate storage.
- **Example processing recipe and cycle:** 100 kg dressed carcass → 66 kg meat, 14 kg bones, 9 kg fat, 7 kg offal, 4 kg trimmings; 2 h.
- **Maintenance:** tool sharpening/repair, structural wear, cleaning, pest control and replacement of worn equipment as applicable.
- **Asset specification:** reusable modular structure, operational props, construction/ruin variants, four LOD tiers; animate only when visible and near enough.

### BLD-000083 — Slaughter Yard

- **Era:** Neolithic.
- **Construction bill:** timber 2 m³; stone 2 t; fencing 120 m; cordage 20 kg.
- **Placement:** livestock routes; water; away from dense housing. Avoid floodplain unless engineered; slope typically ≤8° for basic buildings, ≤5° for large industrial structures unless terraced/founded.
- **Construction effort:** 270 baseline person-hours; site preparation and logistics add time.
- **Operations:** 3–8 handlers/butchers; restraint tools. Inputs require delivery and adequate storage.
- **Example processing recipe and cycle:** 500 kg live cattle-equivalent → 280 kg dressed carcass, 35 kg hide, 20 kg blood, 95 kg offal/head/feet, 70 kg other losses/byproducts; 5 h.
- **Maintenance:** tool sharpening/repair, structural wear, cleaning, pest control and replacement of worn equipment as applicable.
- **Asset specification:** reusable modular structure, operational props, construction/ruin variants, four LOD tiers; animate only when visible and near enough.

### BLD-000084 — Slaughterhouse

- **Era:** Industrial.
- **Construction bill:** concrete 120 m³; steel 18 t; masonry 25 t; pipes 600 m.
- **Placement:** industrial zone; clean water; cold chain; wastewater treatment. Avoid floodplain unless engineered; slope typically ≤8° for basic buildings, ≤5° for large industrial structures unless terraced/founded.
- **Construction effort:** 22,000 baseline person-hours; site preparation and logistics add time.
- **Operations:** 20–60 staff; powered machinery. Inputs require delivery and adequate storage.
- **Example processing recipe and cycle:** 500 kg live cattle-equivalent → 290 kg carcass, 35 kg hide, 20 kg blood, 100 kg offal/head/feet, 55 kg other losses/byproducts; 0.5 h/animal at capacity.
- **Maintenance:** tool sharpening/repair, structural wear, cleaning, pest control and replacement of worn equipment as applicable.
- **Asset specification:** reusable modular structure, operational props, construction/ruin variants, four LOD tiers; animate only when visible and near enough.

### BLD-000085 — Smoke-Curing Hut

- **Era:** Neolithic.
- **Construction bill:** timber 1.8 m³; stone 900 kg; clay 0.5 m³; thatch 160 kg.
- **Placement:** dry site; fire separation; nearby fuel supply. Avoid floodplain unless engineered; slope typically ≤8° for basic buildings, ≤5° for large industrial structures unless terraced/founded.
- **Construction effort:** 190 baseline person-hours; site preparation and logistics add time.
- **Operations:** 1–3 food preservers; racks; fire tools. Inputs require delivery and adequate storage.
- **Example processing recipe and cycle:** 100 kg prepared meat + 30 kg firewood → 65 kg smoked meat, 35 kg water/volatile loss, combustion residues/emissions; 24 h.
- **Maintenance:** tool sharpening/repair, structural wear, cleaning, pest control and replacement of worn equipment as applicable.
- **Asset specification:** reusable modular structure, operational props, construction/ruin variants, four LOD tiers; animate only when visible and near enough.

### BLD-000086 — Meat Drying Racks

- **Era:** Stone Age.
- **Construction bill:** poles 200 kg; cordage 16 kg; woven screens 25 kg.
- **Placement:** dry windy climate; protected from pests and rain. Avoid floodplain unless engineered; slope typically ≤8° for basic buildings, ≤5° for large industrial structures unless terraced/founded.
- **Construction effort:** 65 baseline person-hours; site preparation and logistics add time.
- **Operations:** 1–2 workers; knives; nets. Inputs require delivery and adequate storage.
- **Example processing recipe and cycle:** 100 kg sliced meat → 35 kg dried meat + 65 kg evaporated water; 48 h in favorable weather.
- **Maintenance:** tool sharpening/repair, structural wear, cleaning, pest control and replacement of worn equipment as applicable.
- **Asset specification:** reusable modular structure, operational props, construction/ruin variants, four LOD tiers; animate only when visible and near enough.

### BLD-000087 — Fat-Rendering Hut

- **Era:** Neolithic.
- **Construction bill:** stone 1.2 t; clay 0.8 m³; timber 1 m³; pottery vessels 6.
- **Placement:** fire-safe site; ventilation; water; waste handling. Avoid floodplain unless engineered; slope typically ≤8° for basic buildings, ≤5° for large industrial structures unless terraced/founded.
- **Construction effort:** 170 baseline person-hours; site preparation and logistics add time.
- **Operations:** 1–3 renderers; hearth and vessels. Inputs require delivery and adequate storage.
- **Example processing recipe and cycle:** 100 kg raw fatty tissue → 68 kg rendered fat, 22 kg cracklings, 10 kg water/waste; 6 h.
- **Maintenance:** tool sharpening/repair, structural wear, cleaning, pest control and replacement of worn equipment as applicable.
- **Asset specification:** reusable modular structure, operational props, construction/ruin variants, four LOD tiers; animate only when visible and near enough.

### BLD-000088 — Bone Workshop

- **Era:** Stone Age.
- **Construction bill:** poles 140 kg; thatch 90 kg; stone 400 kg; cordage 8 kg.
- **Placement:** dry workshop near butchery and tool users. Avoid floodplain unless engineered; slope typically ≤8° for basic buildings, ≤5° for large industrial structures unless terraced/founded.
- **Construction effort:** 95 baseline person-hours; site preparation and logistics add time.
- **Operations:** 1–3 artisans; stone drills and abrasives. Inputs require delivery and adequate storage.
- **Example processing recipe and cycle:** 20 kg selected bones → 12 kg finished bone implements, 5 kg usable offcuts, 3 kg dust/waste; 12 h.
- **Maintenance:** tool sharpening/repair, structural wear, cleaning, pest control and replacement of worn equipment as applicable.
- **Asset specification:** reusable modular structure, operational props, construction/ruin variants, four LOD tiers; animate only when visible and near enough.

### BLD-000089 — Horn Workshop

- **Era:** Neolithic.
- **Construction bill:** timber 0.8 m³; stone 600 kg; clay 0.3 m³; roofing 120 kg.
- **Placement:** near animal byproduct supply; ventilation. Avoid floodplain unless engineered; slope typically ≤8° for basic buildings, ≤5° for large industrial structures unless terraced/founded.
- **Construction effort:** 145 baseline person-hours; site preparation and logistics add time.
- **Operations:** 1–3 artisans; cutting and shaping tools. Inputs require delivery and adequate storage.
- **Example processing recipe and cycle:** 20 kg horns → 13 kg crafted goods, 5 kg offcuts, 2 kg dust/waste; 10 h.
- **Maintenance:** tool sharpening/repair, structural wear, cleaning, pest control and replacement of worn equipment as applicable.
- **Asset specification:** reusable modular structure, operational props, construction/ruin variants, four LOD tiers; animate only when visible and near enough.

### BLD-000090 — Glue-Making Workshop

- **Era:** Bronze Age.
- **Construction bill:** bricks 3000; mortar 1 t; timber 1 m³; metal cauldrons 3.
- **Placement:** water and fuel access; away from homes due to odor. Avoid floodplain unless engineered; slope typically ≤8° for basic buildings, ≤5° for large industrial structures unless terraced/founded.
- **Construction effort:** 310 baseline person-hours; site preparation and logistics add time.
- **Operations:** 2–4 workers; heating vessels. Inputs require delivery and adequate storage.
- **Example processing recipe and cycle:** 100 kg collagen-rich scraps + 150 kg water + 40 kg firewood → 15 kg dried animal glue, remaining water/solids/emissions; 24 h.
- **Maintenance:** tool sharpening/repair, structural wear, cleaning, pest control and replacement of worn equipment as applicable.
- **Asset specification:** reusable modular structure, operational props, construction/ruin variants, four LOD tiers; animate only when visible and near enough.

### BLD-000091 — Hide Scraping Shelter

- **Era:** Stone Age.
- **Construction bill:** poles 120 kg; hides for canopy 4; cordage 10 kg; stone 300 kg.
- **Placement:** near slaughter processing; water; drainage. Avoid floodplain unless engineered; slope typically ≤8° for basic buildings, ≤5° for large industrial structures unless terraced/founded.
- **Construction effort:** 90 baseline person-hours; site preparation and logistics add time.
- **Operations:** 1–3 hide workers; scrapers. Inputs require delivery and adequate storage.
- **Example processing recipe and cycle:** 40 kg raw hides → 34 kg scraped hides, 6 kg tissue/scrap; 5 h.
- **Maintenance:** tool sharpening/repair, structural wear, cleaning, pest control and replacement of worn equipment as applicable.
- **Asset specification:** reusable modular structure, operational props, construction/ruin variants, four LOD tiers; animate only when visible and near enough.

### BLD-000092 — Hide Curing Shed

- **Era:** Neolithic.
- **Construction bill:** timber 2 m³; thatch 250 kg; stone 1 t; storage bins 8.
- **Placement:** dry shaded ventilated site; salt access if salt curing. Avoid floodplain unless engineered; slope typically ≤8° for basic buildings, ≤5° for large industrial structures unless terraced/founded.
- **Construction effort:** 200 baseline person-hours; site preparation and logistics add time.
- **Operations:** 1–3 workers; scraping and salting tools. Inputs require delivery and adequate storage.
- **Example processing recipe and cycle:** 100 kg fresh hide + 30 kg salt → 110 kg salted hide + 20 kg drainage/loss; 12 h active + 48 h curing.
- **Maintenance:** tool sharpening/repair, structural wear, cleaning, pest control and replacement of worn equipment as applicable.
- **Asset specification:** reusable modular structure, operational props, construction/ruin variants, four LOD tiers; animate only when visible and near enough.

### BLD-000093 — Primitive Tannery

- **Era:** Neolithic.
- **Construction bill:** timber 2 m³; clay 2 m³; stone 1.5 t; bark vats 4.
- **Placement:** downstream from clean water; waste containment. Avoid floodplain unless engineered; slope typically ≤8° for basic buildings, ≤5° for large industrial structures unless terraced/founded.
- **Construction effort:** 400 baseline person-hours; site preparation and logistics add time.
- **Operations:** 2–5 tanners; vats and scrapers. Inputs require delivery and adequate storage.
- **Example processing recipe and cycle:** 100 kg prepared hide + 60 kg tanning bark + water → 55 kg crude leather; bark residues, wastewater, moisture loss; 20 days.
- **Maintenance:** tool sharpening/repair, structural wear, cleaning, pest control and replacement of worn equipment as applicable.
- **Asset specification:** reusable modular structure, operational props, construction/ruin variants, four LOD tiers; animate only when visible and near enough.

### BLD-000094 — Vegetable Tannery

- **Era:** Medieval.
- **Construction bill:** bricks 12000; mortar 3 t; timber 4 m³; vats 12.
- **Placement:** industrial fringe; reliable water; wastewater handling. Avoid floodplain unless engineered; slope typically ≤8° for basic buildings, ≤5° for large industrial structures unless terraced/founded.
- **Construction effort:** 1,400 baseline person-hours; site preparation and logistics add time.
- **Operations:** 5–15 tanners; vats and presses. Inputs require delivery and adequate storage.
- **Example processing recipe and cycle:** 100 kg prepared hides + 45 kg tannin extract + water → 65 kg finished leather; residual tannins/wastewater; 15 days.
- **Maintenance:** tool sharpening/repair, structural wear, cleaning, pest control and replacement of worn equipment as applicable.
- **Asset specification:** reusable modular structure, operational props, construction/ruin variants, four LOD tiers; animate only when visible and near enough.

### BLD-000095 — Leatherworking Workshop

- **Era:** Bronze Age.
- **Construction bill:** timber 2 m³; stone 1 t; clay 0.4 m³; roofing 220 kg.
- **Placement:** near leather supply and trade routes. Avoid floodplain unless engineered; slope typically ≤8° for basic buildings, ≤5° for large industrial structures unless terraced/founded.
- **Construction effort:** 260 baseline person-hours; site preparation and logistics add time.
- **Operations:** 2–6 leatherworkers; awls, knives, needles. Inputs require delivery and adequate storage.
- **Example processing recipe and cycle:** 40 kg finished leather + 2 kg thread → 34 kg leather goods, 6 kg offcuts, 2 kg process loss; 18 h.
- **Maintenance:** tool sharpening/repair, structural wear, cleaning, pest control and replacement of worn equipment as applicable.
- **Asset specification:** reusable modular structure, operational props, construction/ruin variants, four LOD tiers; animate only when visible and near enough.

### BLD-000096 — Fur-Processing Hut

- **Era:** Stone Age.
- **Construction bill:** poles 180 kg; thatch 120 kg; stone 350 kg; cordage 10 kg.
- **Placement:** dry site; near hunting routes; away from water contamination. Avoid floodplain unless engineered; slope typically ≤8° for basic buildings, ≤5° for large industrial structures unless terraced/founded.
- **Construction effort:** 120 baseline person-hours; site preparation and logistics add time.
- **Operations:** 1–3 furriers; scrapers. Inputs require delivery and adequate storage.
- **Example processing recipe and cycle:** 30 kg raw fur-bearing skins → 19 kg preserved pelts, 11 kg tissue/moisture loss; 18 h.
- **Maintenance:** tool sharpening/repair, structural wear, cleaning, pest control and replacement of worn equipment as applicable.
- **Asset specification:** reusable modular structure, operational props, construction/ruin variants, four LOD tiers; animate only when visible and near enough.

### BLD-000097 — Wool Washing Station

- **Era:** Neolithic.
- **Construction bill:** stone 1 t; timber 1.2 m³; clay 0.6 m³; water troughs 3.
- **Placement:** clean flowing water; wastewater capture. Avoid floodplain unless engineered; slope typically ≤8° for basic buildings, ≤5° for large industrial structures unless terraced/founded.
- **Construction effort:** 180 baseline person-hours; site preparation and logistics add time.
- **Operations:** 2–5 workers; washing vats. Inputs require delivery and adequate storage.
- **Example processing recipe and cycle:** 100 kg greasy wool + water → 58 kg clean dry wool, 12 kg recoverable lanolin-rich grease, 30 kg dirt/other solids/moisture loss; 8 h.
- **Maintenance:** tool sharpening/repair, structural wear, cleaning, pest control and replacement of worn equipment as applicable.
- **Asset specification:** reusable modular structure, operational props, construction/ruin variants, four LOD tiers; animate only when visible and near enough.

### BLD-000098 — Wool Carding Workshop

- **Era:** Iron Age.
- **Construction bill:** timber 1.5 m³; stone 650 kg; roofing 180 kg; carding tools 6.
- **Placement:** dry indoor environment near wool supply. Avoid floodplain unless engineered; slope typically ≤8° for basic buildings, ≤5° for large industrial structures unless terraced/founded.
- **Construction effort:** 190 baseline person-hours; site preparation and logistics add time.
- **Operations:** 2–6 carders; combs and cards. Inputs require delivery and adequate storage.
- **Example processing recipe and cycle:** 50 kg clean wool → 46 kg carded wool, 4 kg short-fiber waste; 8 h.
- **Maintenance:** tool sharpening/repair, structural wear, cleaning, pest control and replacement of worn equipment as applicable.
- **Asset specification:** reusable modular structure, operational props, construction/ruin variants, four LOD tiers; animate only when visible and near enough.

### BLD-000099 — Spinning Hut

- **Era:** Neolithic.
- **Construction bill:** poles 220 kg; thatch 170 kg; clay 0.5 m³; spindles 8.
- **Placement:** dry settlement location near fibers and labor. Avoid floodplain unless engineered; slope typically ≤8° for basic buildings, ≤5° for large industrial structures unless terraced/founded.
- **Construction effort:** 170 baseline person-hours; site preparation and logistics add time.
- **Operations:** 2–8 spinners; drop spindles. Inputs require delivery and adequate storage.
- **Example processing recipe and cycle:** 20 kg prepared fibers → 19 kg yarn, 1 kg fiber waste; 20 h.
- **Maintenance:** tool sharpening/repair, structural wear, cleaning, pest control and replacement of worn equipment as applicable.
- **Asset specification:** reusable modular structure, operational props, construction/ruin variants, four LOD tiers; animate only when visible and near enough.

### BLD-000100 — Felt-Making Workshop

- **Era:** Bronze Age.
- **Construction bill:** timber 1.6 m³; stone 800 kg; clay 0.4 m³; mats 6.
- **Placement:** water access; dry finishing/storage area. Avoid floodplain unless engineered; slope typically ≤8° for basic buildings, ≤5° for large industrial structures unless terraced/founded.
- **Construction effort:** 230 baseline person-hours; site preparation and logistics add time.
- **Operations:** 2–5 felt makers; rolling mats. Inputs require delivery and adequate storage.
- **Example processing recipe and cycle:** 30 kg carded wool + water/soap → 27 kg finished felt, 3 kg fiber waste; 14 h.
- **Maintenance:** tool sharpening/repair, structural wear, cleaning, pest control and replacement of worn equipment as applicable.
- **Asset specification:** reusable modular structure, operational props, construction/ruin variants, four LOD tiers; animate only when visible and near enough.

### BLD-000101 — Milking Shelter

- **Era:** Neolithic.
- **Construction bill:** timber 1.2 m³; thatch 200 kg; stone 700 kg; fencing 35 m.
- **Placement:** next to dairy herd; clean water; shaded. Avoid floodplain unless engineered; slope typically ≤8° for basic buildings, ≤5° for large industrial structures unless terraced/founded.
- **Construction effort:** 170 baseline person-hours; site preparation and logistics add time.
- **Operations:** 1–3 milkers; vessels; animal restraint. Inputs require delivery and adequate storage.
- **Example processing recipe and cycle:** 10 lactating goats at suitable yield → 15–30 L milk/day; variable by breed, feed, season.
- **Maintenance:** tool sharpening/repair, structural wear, cleaning, pest control and replacement of worn equipment as applicable.
- **Asset specification:** reusable modular structure, operational props, construction/ruin variants, four LOD tiers; animate only when visible and near enough.

### BLD-000102 — Milk Collection House

- **Era:** Medieval.
- **Construction bill:** bricks 4500; mortar 1 t; timber 1.5 m³; cooling vessels 12.
- **Placement:** near farms and transport; reliable cooling/water. Avoid floodplain unless engineered; slope typically ≤8° for basic buildings, ≤5° for large industrial structures unless terraced/founded.
- **Construction effort:** 350 baseline person-hours; site preparation and logistics add time.
- **Operations:** 2–4 handlers; strainers and containers. Inputs require delivery and adequate storage.
- **Example processing recipe and cycle:** 100 L raw milk → 98 L graded milk, 2 L rejected/lost; 2 h.
- **Maintenance:** tool sharpening/repair, structural wear, cleaning, pest control and replacement of worn equipment as applicable.
- **Asset specification:** reusable modular structure, operational props, construction/ruin variants, four LOD tiers; animate only when visible and near enough.

### BLD-000103 — Butter-Churning Hut

- **Era:** Neolithic.
- **Construction bill:** timber 1 m³; clay 0.4 m³; thatch 140 kg; churns 3.
- **Placement:** cool shaded location near milk/cream supply. Avoid floodplain unless engineered; slope typically ≤8° for basic buildings, ≤5° for large industrial structures unless terraced/founded.
- **Construction effort:** 165 baseline person-hours; site preparation and logistics add time.
- **Operations:** 1–3 dairy workers; churns. Inputs require delivery and adequate storage.
- **Example processing recipe and cycle:** 100 kg cream at ~40% fat → 45 kg butter, 55 kg buttermilk; 4 h.
- **Maintenance:** tool sharpening/repair, structural wear, cleaning, pest control and replacement of worn equipment as applicable.
- **Asset specification:** reusable modular structure, operational props, construction/ruin variants, four LOD tiers; animate only when visible and near enough.

### BLD-000104 — Cheesemaking Hut

- **Era:** Neolithic.
- **Construction bill:** timber 1.5 m³; stone 1 t; clay 0.5 m³; thatch 180 kg.
- **Placement:** clean water; cool curing area; dairy access. Avoid floodplain unless engineered; slope typically ≤8° for basic buildings, ≤5° for large industrial structures unless terraced/founded.
- **Construction effort:** 260 baseline person-hours; site preparation and logistics add time.
- **Operations:** 2–4 cheesemakers; vats and molds. Inputs require delivery and adequate storage.
- **Example processing recipe and cycle:** 100 L milk + culture/rennet → ~10 kg cheese, ~88 kg whey, ~2 kg losses; 1 day + aging.
- **Maintenance:** tool sharpening/repair, structural wear, cleaning, pest control and replacement of worn equipment as applicable.
- **Asset specification:** reusable modular structure, operational props, construction/ruin variants, four LOD tiers; animate only when visible and near enough.

### BLD-000105 — Creamery

- **Era:** Industrial.
- **Construction bill:** bricks 22000; concrete 35 m³; steel 5 t; pipes 180 m.
- **Placement:** dairy supply routes; reliable power; refrigeration. Avoid floodplain unless engineered; slope typically ≤8° for basic buildings, ≤5° for large industrial structures unless terraced/founded.
- **Construction effort:** 5,000 baseline person-hours; site preparation and logistics add time.
- **Operations:** 8–20 staff; separators and pasteurizers. Inputs require delivery and adequate storage.
- **Example processing recipe and cycle:** 1000 L whole milk → ~100 L cream + ~900 L skim milk (illustrative, depends on fat targets); 4 h.
- **Maintenance:** tool sharpening/repair, structural wear, cleaning, pest control and replacement of worn equipment as applicable.
- **Asset specification:** reusable modular structure, operational props, construction/ruin variants, four LOD tiers; animate only when visible and near enough.

### BLD-000106 — Dairy Processing House

- **Era:** Early modern.
- **Construction bill:** bricks 9000; timber 2 m³; mortar 2 t; cooling vessels 15.
- **Placement:** clean water; dairy supply; cool storage. Avoid floodplain unless engineered; slope typically ≤8° for basic buildings, ≤5° for large industrial structures unless terraced/founded.
- **Construction effort:** 700 baseline person-hours; site preparation and logistics add time.
- **Operations:** 4–10 dairy workers; presses, churns. Inputs require delivery and adequate storage.
- **Example processing recipe and cycle:** 100 L milk → select ONE recipe: cheese OR butter/cream OR preserved milk; no double counting.
- **Maintenance:** tool sharpening/repair, structural wear, cleaning, pest control and replacement of worn equipment as applicable.
- **Asset specification:** reusable modular structure, operational props, construction/ruin variants, four LOD tiers; animate only when visible and near enough.

### BLD-000107 — Honey Extraction Hut

- **Era:** Neolithic.
- **Construction bill:** timber 1.1 m³; thatch 160 kg; stone 500 kg; pots 8.
- **Placement:** near managed hives; away from busy paths; dry. Avoid floodplain unless engineered; slope typically ≤8° for basic buildings, ≤5° for large industrial structures unless terraced/founded.
- **Construction effort:** 170 baseline person-hours; site preparation and logistics add time.
- **Operations:** 1–3 beekeepers; strainers. Inputs require delivery and adequate storage.
- **Example processing recipe and cycle:** 30 kg capped honeycomb → 20 kg honey, 7 kg wax-rich comb, 3 kg debris/loss; 5 h.
- **Maintenance:** tool sharpening/repair, structural wear, cleaning, pest control and replacement of worn equipment as applicable.
- **Asset specification:** reusable modular structure, operational props, construction/ruin variants, four LOD tiers; animate only when visible and near enough.

### BLD-000108 — Beeswax Workshop

- **Era:** Bronze Age.
- **Construction bill:** stone 900 kg; clay 0.5 m³; timber 0.9 m³; melting vessels 3.
- **Placement:** near apiary; fire-safe site. Avoid floodplain unless engineered; slope typically ≤8° for basic buildings, ≤5° for large industrial structures unless terraced/founded.
- **Construction effort:** 170 baseline person-hours; site preparation and logistics add time.
- **Operations:** 1–3 wax workers; melt pots. Inputs require delivery and adequate storage.
- **Example processing recipe and cycle:** 20 kg wax-rich comb → 13 kg refined wax, 7 kg residues; 6 h.
- **Maintenance:** tool sharpening/repair, structural wear, cleaning, pest control and replacement of worn equipment as applicable.
- **Asset specification:** reusable modular structure, operational props, construction/ruin variants, four LOD tiers; animate only when visible and near enough.

### BLD-000109 — Fish Cleaning Station

- **Era:** Stone Age.
- **Construction bill:** poles 140 kg; stone 400 kg; thatch 100 kg; cordage 12 kg.
- **Placement:** landing site with clean water; waste kept away from intake. Avoid floodplain unless engineered; slope typically ≤8° for basic buildings, ≤5° for large industrial structures unless terraced/founded.
- **Construction effort:** 95 baseline person-hours; site preparation and logistics add time.
- **Operations:** 2–4 fish processors; knives. Inputs require delivery and adequate storage.
- **Example processing recipe and cycle:** 100 kg whole fish → 55 kg edible cuts, 25 kg heads/bones, 15 kg offal, 5 kg loss; 4 h.
- **Maintenance:** tool sharpening/repair, structural wear, cleaning, pest control and replacement of worn equipment as applicable.
- **Asset specification:** reusable modular structure, operational props, construction/ruin variants, four LOD tiers; animate only when visible and near enough.

### BLD-000110 — Fish Smoking House

- **Era:** Neolithic.
- **Construction bill:** timber 1.8 m³; stone 1.2 t; clay 0.6 m³; roofing 220 kg.
- **Placement:** near fish landing; fuel; fire clearance. Avoid floodplain unless engineered; slope typically ≤8° for basic buildings, ≤5° for large industrial structures unless terraced/founded.
- **Construction effort:** 240 baseline person-hours; site preparation and logistics add time.
- **Operations:** 2–5 processors; racks and smoke chamber. Inputs require delivery and adequate storage.
- **Example processing recipe and cycle:** 100 kg cleaned fish + 25 kg firewood → 68 kg smoked fish, 32 kg moisture loss, combustion emissions; 16 h.
- **Maintenance:** tool sharpening/repair, structural wear, cleaning, pest control and replacement of worn equipment as applicable.
- **Asset specification:** reusable modular structure, operational props, construction/ruin variants, four LOD tiers; animate only when visible and near enough.

### BLD-000111 — Fiber Retting Station

- **Era:** Neolithic.
- **Construction bill:** stone 900 kg; clay 1.2 m³; timber 1 m³; racks 4.
- **Placement:** controlled water supply; away from drinking water; containment. Avoid floodplain unless engineered; slope typically ≤8° for basic buildings, ≤5° for large industrial structures unless terraced/founded.
- **Construction effort:** 250 baseline person-hours; site preparation and logistics add time.
- **Operations:** 2–5 workers; tanks and racks. Inputs require delivery and adequate storage.
- **Example processing recipe and cycle:** 100 kg harvested flax stems + water → 65 kg retted stems, 35 kg soluble/organic loss; 5–14 days.
- **Maintenance:** tool sharpening/repair, structural wear, cleaning, pest control and replacement of worn equipment as applicable.
- **Asset specification:** reusable modular structure, operational props, construction/ruin variants, four LOD tiers; animate only when visible and near enough.

### BLD-000112 — Flax Breaking Workshop

- **Era:** Neolithic.
- **Construction bill:** timber 1.4 m³; stone 650 kg; thatch 150 kg; breaking tools 4.
- **Placement:** dry location near retting and spinning. Avoid floodplain unless engineered; slope typically ≤8° for basic buildings, ≤5° for large industrial structures unless terraced/founded.
- **Construction effort:** 190 baseline person-hours; site preparation and logistics add time.
- **Operations:** 2–5 workers; breakers and scutchers. Inputs require delivery and adequate storage.
- **Example processing recipe and cycle:** 100 kg dried retted flax stems → 25 kg long fiber, 15 kg tow, 60 kg woody shives/dust; 10 h.
- **Maintenance:** tool sharpening/repair, structural wear, cleaning, pest control and replacement of worn equipment as applicable.
- **Asset specification:** reusable modular structure, operational props, construction/ruin variants, four LOD tiers; animate only when visible and near enough.

### BLD-000113 — Hemp Fiber Workshop

- **Era:** Iron Age.
- **Construction bill:** timber 2 m³; stone 800 kg; thatch 180 kg; combs 5.
- **Placement:** near hemp cultivation and retting; dry storage. Avoid floodplain unless engineered; slope typically ≤8° for basic buildings, ≤5° for large industrial structures unless terraced/founded.
- **Construction effort:** 240 baseline person-hours; site preparation and logistics add time.
- **Operations:** 2–6 workers; breakers and combs. Inputs require delivery and adequate storage.
- **Example processing recipe and cycle:** 100 kg prepared hemp stalks → 30 kg long fiber, 20 kg short fiber, 50 kg hurds/waste; 12 h.
- **Maintenance:** tool sharpening/repair, structural wear, cleaning, pest control and replacement of worn equipment as applicable.
- **Asset specification:** reusable modular structure, operational props, construction/ruin variants, four LOD tiers; animate only when visible and near enough.

### BLD-000114 — Cotton Ginning Workshop

- **Era:** Early modern.
- **Construction bill:** bricks 5000; timber 2 m³; mortar 1 t; gins 4.
- **Placement:** dry cotton-growing region; transport access. Avoid floodplain unless engineered; slope typically ≤8° for basic buildings, ≤5° for large industrial structures unless terraced/founded.
- **Construction effort:** 550 baseline person-hours; site preparation and logistics add time.
- **Operations:** 3–8 workers; hand gins. Inputs require delivery and adequate storage.
- **Example processing recipe and cycle:** 100 kg seed cotton → 35 kg lint, 60 kg cottonseed, 5 kg trash; 6 h.
- **Maintenance:** tool sharpening/repair, structural wear, cleaning, pest control and replacement of worn equipment as applicable.
- **Asset specification:** reusable modular structure, operational props, construction/ruin variants, four LOD tiers; animate only when visible and near enough.

### BLD-000115 — Oilseed Pressing Hut

- **Era:** Bronze Age.
- **Construction bill:** timber 2 m³; stone 1 t; thatch 180 kg; stone/wood press 1.
- **Placement:** near oilseed farms; dry storage; fire-safe heating. Avoid floodplain unless engineered; slope typically ≤8° for basic buildings, ≤5° for large industrial structures unless terraced/founded.
- **Construction effort:** 320 baseline person-hours; site preparation and logistics add time.
- **Operations:** 2–5 workers; press and filter. Inputs require delivery and adequate storage.
- **Example processing recipe and cycle:** 100 kg oilseed (species-dependent) → 30 kg crude oil, 65 kg press cake, 5 kg loss; 8 h.
- **Maintenance:** tool sharpening/repair, structural wear, cleaning, pest control and replacement of worn equipment as applicable.
- **Asset specification:** reusable modular structure, operational props, construction/ruin variants, four LOD tiers; animate only when visible and near enough.

### BLD-000116 — Herbal Drying House

- **Era:** Stone Age.
- **Construction bill:** poles 200 kg; thatch 180 kg; woven trays 15; cordage 12 kg.
- **Placement:** shaded airy dry site near gathering routes. Avoid floodplain unless engineered; slope typically ≤8° for basic buildings, ≤5° for large industrial structures unless terraced/founded.
- **Construction effort:** 130 baseline person-hours; site preparation and logistics add time.
- **Operations:** 1–3 herbalists; trays. Inputs require delivery and adequate storage.
- **Example processing recipe and cycle:** 100 kg fresh herbs → 20 kg dried herbs + 80 kg evaporated water; 48 h.
- **Maintenance:** tool sharpening/repair, structural wear, cleaning, pest control and replacement of worn equipment as applicable.
- **Asset specification:** reusable modular structure, operational props, construction/ruin variants, four LOD tiers; animate only when visible and near enough.

### BLD-000117 — Dye Extraction Workshop

- **Era:** Bronze Age.
- **Construction bill:** timber 1.4 m³; stone 1 t; clay 0.5 m³; vats 4.
- **Placement:** water/fuel access; effluent management; plant supply. Avoid floodplain unless engineered; slope typically ≤8° for basic buildings, ≤5° for large industrial structures unless terraced/founded.
- **Construction effort:** 280 baseline person-hours; site preparation and logistics add time.
- **Operations:** 2–5 dyers; vats. Inputs require delivery and adequate storage.
- **Example processing recipe and cycle:** 100 kg dye-bearing plant + water → 8 kg concentrated dye solids, 92 kg plant residue/moisture loss (water tracked separately); 12 h.
- **Maintenance:** tool sharpening/repair, structural wear, cleaning, pest control and replacement of worn equipment as applicable.
- **Asset specification:** reusable modular structure, operational props, construction/ruin variants, four LOD tiers; animate only when visible and near enough.

### BLD-000118 — Basket Weaving Hut

- **Era:** Stone Age.
- **Construction bill:** poles 160 kg; thatch 120 kg; stone 350 kg; cordage 10 kg.
- **Placement:** near reeds, willow, bamboo, or fiber plants; dry. Avoid floodplain unless engineered; slope typically ≤8° for basic buildings, ≤5° for large industrial structures unless terraced/founded.
- **Construction effort:** 120 baseline person-hours; site preparation and logistics add time.
- **Operations:** 1–4 weavers; cutting tools. Inputs require delivery and adequate storage.
- **Example processing recipe and cycle:** 40 kg prepared reeds → 34 kg baskets, 6 kg trimmings; 12 h.
- **Maintenance:** tool sharpening/repair, structural wear, cleaning, pest control and replacement of worn equipment as applicable.
- **Asset specification:** reusable modular structure, operational props, construction/ruin variants, four LOD tiers; animate only when visible and near enough.

### BLD-000119 — Rope-Making Workshop

- **Era:** Neolithic.
- **Construction bill:** timber 1.3 m³; stone 500 kg; thatch 150 kg; spinning hooks 6.
- **Placement:** dry long workspace near fiber supply. Avoid floodplain unless engineered; slope typically ≤8° for basic buildings, ≤5° for large industrial structures unless terraced/founded.
- **Construction effort:** 190 baseline person-hours; site preparation and logistics add time.
- **Operations:** 2–5 rope makers; twisting devices. Inputs require delivery and adequate storage.
- **Example processing recipe and cycle:** 30 kg prepared fibers → 28 kg rope, 2 kg short-fiber waste; 10 h.
- **Maintenance:** tool sharpening/repair, structural wear, cleaning, pest control and replacement of worn equipment as applicable.
- **Asset specification:** reusable modular structure, operational props, construction/ruin variants, four LOD tiers; animate only when visible and near enough.

### BLD-000120 — Plant Starch Processing Hut

- **Era:** Neolithic.
- **Construction bill:** timber 1.5 m³; stone 1 t; clay 0.6 m³; settling vessels 6.
- **Placement:** clean water; near starch-rich crops; wastewater control. Avoid floodplain unless engineered; slope typically ≤8° for basic buildings, ≤5° for large industrial structures unless terraced/founded.
- **Construction effort:** 270 baseline person-hours; site preparation and logistics add time.
- **Operations:** 2–5 workers; grinders and sieves. Inputs require delivery and adequate storage.
- **Example processing recipe and cycle:** 100 kg fresh starchy roots → 20 kg dry starch, 15 kg dry-equivalent pulp/solids, 65 kg water/loss; 12 h.
- **Maintenance:** tool sharpening/repair, structural wear, cleaning, pest control and replacement of worn equipment as applicable.
- **Asset specification:** reusable modular structure, operational props, construction/ruin variants, four LOD tiers; animate only when visible and near enough.

## Recipe-validation requirements

For every production cycle record `recipe_id`, input quantities with units, output quantities, recoverable byproducts, waste, water added/removed, fuel, emissions, process duration, tool tier, labor, power, and batch size. Species-specific and crop-specific recipes override generic examples. Milk volume-to-mass conversions must use density where exact mass conservation is tested. For combustion, include oxygen input and exhaust/ash rather than treating fuel as disappearing. For drying, track water as vapor. Track inventories atomically so one input batch cannot be consumed by two workshops.

## Catalog continuity

Batch 001 BLD-000001–000040: shelters, housing, storage, infrastructure. Batch 002 BLD-000041–000080: agriculture, livestock, fishing, irrigation. This batch BLD-000081–000120: processing. Next proposed batch BLD-000121–000160: forestry, timber, charcoal, woodworking.
