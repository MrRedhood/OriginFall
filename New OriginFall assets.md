# New OriginFall assets

**Latest verified production checkpoint (27 December 2026): 3,432 unique checked primary assets; 949 newly created in this run.** All individually named priority requests have been addressed as checked primary art, visually appropriate reuse/variants, or the owner-approved exterior-only cave entrance replacement. See [run report](docs/assets/priority_production_run_20261227.md). Original category allocations below remain planning targets, not individually approved named designs.

**Repository:** `MrRedhood/OriginFall` (private)  
**Branch:** `main`  
**Status:** Approved category targets; asset-by-asset acceptance pending.  
**Policy:** Preserve all previously created assets. This is a prioritized requirements register, **not** an instruction to manufacture filler assets to meet numerical quotas.

## Approved scope

| Category | Target unique functional assets | Existing qualifying assets | Remaining |
|---|---:|---|---|
| Terrain & Landscapes | 80 | Audit required | Target minus verified reusable assets |
| Natural Formations & Caves | 70 | Audit required | Target minus verified reusable assets |
| Rocks & Mineral Deposits | 200 | Audit required | Target minus verified reusable assets |
| Clothing & Accessories | 170 | Audit required | Target minus verified reusable assets |
| Individual Tools & Equipment | 550 | Audit required | Target minus verified reusable assets |
| Weapons & Armour | 100 | Audit required | Target minus verified reusable assets |
| NPC characters | Deferred | Audit later | Not scheduled |
| **Approved active target** | **1,170** | **Not yet reconciled** | **Not yet calculated** |

The targets represent **unique functional primary assets**, not individual `.blend`/`.glb` files, LODs, textures, animation states, color swaps, duplicate meshes, map icons or scene instances. Existing assets are never discarded automatically. Counts are planning caps/targets subject to gameplay validation, not evidence that all items have been created.

## Production acceptance rules

1. Every proposed asset must have a named gameplay interaction, mechanic, biome requirement, technology dependency, NPC activity or world-system use. Record its user, action, input/output and where it appears in the game.
2. Check existing `assets/blender`, `assets/runtime`, manifests and `docs/assets` before creation. Reuse or extend existing meshes; never create duplicate primaries merely to satisfy a target.
3. For each accepted asset record `ID`, category/subcategory, name, gameplay use, existing match, creation status, Blender master, runtime export, LODs, material/texture budget, collision, scale/pivot, validation, and integration owner.
4. Split functional assets into individually addressable scene nodes/objects with stable IDs, even when bundled into a shared GLB/atlas. One GLB can contain many assets; count primary IDs rather than export files.
5. Distinct silhouettes are justified by distinct mechanics, climate, era, material, extraction output, equipment slot or meaningful interaction. Cosmetic recolors and minor size changes are variants, not additional primary assets.
6. Terrain and cave modules must support seamless placement, navigation/collision and biome blending. Ore deposits require resource type, yield, depletion/respawn policy, tool/tech requirements and extraction feedback.
7. Clothing must support NPC rig compatibility, slots, season/temperature effects, occupation requirements and equipment conflicts. Accessories must serve inventory, protection, status or another actual system.
8. Tools must have concrete work actions and tier/skill constraints; avoid counting a pickaxe with ten decorative finishes as ten tools. Weapons and armour must have defined gameplay role, equip slot, progression and balance; avoid counting skins as new assets.
9. Prefer Android-appropriate triangle counts, LODs, instancing, atlases, compressed textures and collision proxies. Verify import, naming, independent placement and performance before marking an asset `✅ Verified`. No unmeasured FPS claims.
10. Mark `Planned`, `Existing—needs audit`, `In progress`, `Verified art`, and `Integrated/usable` separately. A source model or catalog entry alone is not proof of in-game functionality.
11. If a proposed slot lacks a genuine distinct use, leave it unfilled and report the gap; **never invent filler**. Changes to targets require user approval.
12. Keep all files and this plan only in the **private OriginFall repository**; do not publish to the public asset repository.

## Functional allocation by category

### Terrain & Landscapes — 80

| Functional group | Allocation | In-game purpose |
|---|---:|---|
| Ground and biome surfaces | 18 | walkable biome tiles, buildability, fertility, movement costs |
| Elevation and slope modules | 16 | hills, ridges, slopes, traversal and sightlines |
| Erosion and landforms | 14 | dunes, gullies, terraces, floodplains and hazard zones |
| Shoreline and riverbank terrain | 12 | shore access, crossings, fisheries and flooding |
| Climate-specific terrain | 12 | snow, arid, tropical, alpine and volcanic traversal |
| Terraforming and foundation terrain | 8 | grading, embankments, cut/fill and settlement placement |

**Subtotal: 80.** Individual assets will be specified and approved by gameplay purpose before modeling.

### Natural Formations & Caves — 70

| Functional group | Allocation | In-game purpose |
|---|---:|---|
| Cave entrances and exits | 12 | discoverable shelter, resource sites and pathfinding |
| Modular cave interiors | 20 | chambers, junctions, passages, vertical shafts and navigation |
| Natural arches and shelters | 10 | shelter, traversal and landmarks |
| Cliffs, canyons and ravines | 12 | barriers, route planning and exploration |
| Karst, lava and ice formations | 10 | biome-specific exploration and extraction |
| Underground hazards and access | 6 | collapse, flooded passages and blocked routes |

**Subtotal: 70.** Individual assets will be specified and approved by gameplay purpose before modeling.

### Rocks & Mineral Deposits — 200

| Functional group | Allocation | In-game purpose |
|---|---:|---|
| Loose rocks and boulders | 25 | obstacles, salvage stone and terrain scattering |
| Construction stone and quarry faces | 25 | stone, limestone, marble, slate and aggregate extraction |
| Base-metal ore deposits | 35 | copper, tin, iron, lead, zinc and associated smelting |
| Precious and specialty mineral deposits | 25 | gold, silver, gemstones and rare mineral economy |
| Fuel and industrial deposits | 25 | coal, sulfur, salt, clay and industrial raw materials |
| Advanced-era strategic deposits | 25 | lithium, graphite, rare-earth-bearing rock and technological production |
| Geological outcrops and survey markers | 20 | prospecting, geological exploration and ore discovery |
| Depleted, fractured and worked deposit states | 20 | resource depletion, mining progress and reclamation |

**Subtotal: 200.** Individual assets will be specified and approved by gameplay purpose before modeling.

### Clothing & Accessories — 170

| Functional group | Allocation | In-game purpose |
|---|---:|---|
| Warm-weather everyday clothing | 25 | heat comfort, sun protection and daily wear |
| Cold-weather and winter clothing | 30 | insulation, snow exposure and survival |
| Wet-weather and outdoor clothing | 20 | rain protection, travel and field work |
| Occupational workwear and PPE | 30 | farming, mining, smithing, medicine and hazard protection |
| Footwear | 20 | movement, terrain protection and climate |
| Headwear, handwear and neckwear | 20 | sun, cold, dust and workplace safety |
| Cultural, formal and social clothing | 15 | ceremonies, status, identity and trade |
| Belts, bags and functional accessories | 10 | equipment carry, storage and utility |

**Subtotal: 170.** Individual assets will be specified and approved by gameplay purpose before modeling.

### Individual Tools & Equipment — 550

| Functional group | Allocation | In-game purpose |
|---|---:|---|
| Farming, planting and harvesting | 70 | soil preparation, sowing, tending, harvesting and irrigation |
| Mining, quarrying and prospecting | 70 | excavation, ore extraction, surveying and sorting |
| Forestry and wood processing | 50 | felling, splitting, sawing and carpentry |
| Stoneworking, masonry and construction | 60 | measuring, cutting, lifting, fastening and building |
| Metalworking and forging | 45 | smelting support, forging, shaping and repair |
| Food processing and cooking | 40 | milling, butchery, preservation and cooking |
| Fishing, hunting and animal husbandry | 40 | fishing, trapping, livestock care and animal handling |
| Textiles, leather and crafting | 35 | spinning, weaving, stitching and tanning |
| Water, sanitation and environmental work | 35 | water collection, irrigation, cleaning and treatment |
| Medical, scientific and surveying | 35 | diagnostics, research, cartography and measurement |
| Mechanical, electrical and maintenance | 45 | repair, installation, diagnostics and industrial upkeep |
| Transport, logistics and handling | 25 | loading, lifting, packing, carrying and inventory work |

**Subtotal: 550.** Individual assets will be specified and approved by gameplay purpose before modeling.

### Weapons & Armour — 100

| Functional group | Allocation | In-game purpose |
|---|---:|---|
| Civilian utility and defensive blades | 12 | utility, close defense and NPC equipment; distinct from general tools |
| Early melee weapons | 18 | spear, club, sword, axe and historical combat roles |
| Bows, crossbows and projectile weapons | 14 | ranged hunting, defense and warfare |
| Firearms across technology eras | 16 | distinct small-arms gameplay roles and technological progression |
| Shields and handheld protection | 10 | blocking, formations and defensive tactics |
| Body armour and helmets | 18 | protection tiers, climate and mobility tradeoffs |
| Siege and crew-served defensive equipment | 6 | settlement defense and technological progression |
| Training, nonlethal and safety equipment | 6 | militia training, policing and controlled encounters |

**Subtotal: 100.** Individual assets will be specified and approved by gameplay purpose before modeling.

## Deferred

### NPC Characters

The user explicitly deferred the NPC-character asset target. Do not create a new target or initiate NPC character production until the user decides the scope. Existing NPC-related files, if any, remain untouched.

## Existing-asset reconciliation

The previous conversation reported a historical total of **2,483 primary assets** in broader repository categories. This number has **not** been independently revalidated against each new category or geometry in this plan. It must **not** be subtracted from 1,170 wholesale. Crosswalk existing IDs to the new categories and mark genuine reusable matches, then calculate remaining quantities. No automatic deletion, renaming or mass migration.

## Next steps

1. Inventory existing primary asset IDs and manifests across the private repository.
2. Crosswalk existing assets to the six active categories without double counting.
3. Draft an individual gameplay-use-backed asset list for each allocation; remove redundant proposals before creation.
4. Prioritize foundational terrain, deposits, caves and common tools; phase climate clothing and military technology according to playable eras.
5. Build and verify only approved missing assets; record real progress against targets.

## Added requirements: education, research, industry and mining

**Scope status:** requested and documented; facility counts pending existing-asset audit and user approval. These additions do not change the existing approved target of 1,170 unique assets. Preserve all existing assets.

### Education facilities

- Primary schools: foundational education and literacy, with teacher and student capacity.
- Secondary schools: advanced general education and workforce readiness.
- Vocational schools and trade colleges: practical training in agriculture, mining, construction, manufacturing and maintenance.
- Colleges: specialized higher education and trained workforce output.
- Universities: advanced education, scientific research and technology progression.
- Libraries and archives: knowledge preservation and education access.

Each facility needs staffing, enrollment/capacity, access, operating costs, progression prerequisites and measurable skill or research output. Share building shells where distinct gameplay can be achieved with modular interiors; no cosmetic filler.

### Research laboratories

- Biology and ecology: organisms, crops, biodiversity and environmental research.
- Medical and pharmaceutical: public health, diagnostics and medicine research.
- Chemistry: chemical processes and materials.
- Physics and energy: power systems and applied physics.
- Materials science and metallurgy: metals, alloys, ceramics and composites.
- Electronics and computing: circuits, sensors, automation and software.
- Mechanical engineering and robotics: machinery, manufacturing and automation.
- Agriculture and soil science: seeds, crop yield, soil and irrigation.
- Geology and mineral assay: ore identification, surveys and deposit evaluation.
- Environmental and water science: water quality, pollution and remediation.
- Aerospace and advanced technology: late-era research and technology unlocks.
- General teaching laboratory: practical education and entry-level research.

Every lab must have a defined research domain, staff requirements, technology prerequisites, inputs, utility demand and unlocks. Specialized labs may share modular building geometry where appropriate.

### Mills and industrial production facilities

| Facility | Gameplay inputs and outputs |
|---|---|
| Sawmill / timber mill | Logs to lumber, beams and chips |
| Wood drying kiln | Green lumber to seasoned timber |
| Pulp and paper mill | Wood/fiber to pulp, paper and packaging |
| Wheat/flour mill | Wheat to flour and bran |
| Maize mill | Corn to meal and feed |
| Rice mill | Paddy to rice, husk and bran |
| Oilseed mill | Oilseeds to oil and meal |
| Sugar mill | Cane/beet to sugar and by-products |
| Textile mill | Fibers to yarn and cloth |
| Feed mill | Grain and by-products to animal feed |
| Stone crushing and cutting mill | Rock to blocks, gravel and aggregate |
| Ore crushing and grinding mill | Ore to sized mineral feed |
| Ore beneficiation plant | Ore feed to concentrate and tailings |
| Smelter | Concentrates to crude metal |
| Metal refinery | Crude metal to refined metal |
| Foundry | Metal to cast parts |
| Rolling and fabrication mill | Metal to sheet, wire, bar and structural stock |
| Glass factory | Silica sand, soda ash, limestone and heat to glass |
| Flat-glass plant | Glass melt to windows and panels |
| Container-glass plant | Glass melt to bottles and jars |
| Brickworks and ceramics plant | Clay to bricks, tiles, pipes and ceramics |
| Cement and lime works | Limestone and clay to cement/lime |
| Concrete batching plant | Cement, aggregate and water to concrete |
| Chemical processing plant | Industrial feedstocks to chemicals |
| Recycling plant | Scrap and waste to reusable materials |

Each plant must have recipes, workers, power, water, storage, transport, maintenance, emissions/waste and a technology tier. Reuse common shells, conveyors, furnaces and processing equipment instead of duplicating them solely to increase asset counts.

### Mining: deposits, extraction sites and downstream uses

| Resource family | Required examples | In-game uses |
|---|---|---|
| Precious metals | Gold, silver, platinum-group metals | Jewelry, currency, electronics, catalysts |
| Ferrous metals | Iron, manganese, chromium | Steel, stainless steel, machinery, construction |
| Base metals | Copper, zinc, lead, tin, nickel, aluminum from bauxite | Electrical wiring, alloys, coatings, batteries, packaging |
| Industrial/specialty metals | Titanium, tungsten, molybdenum, vanadium, magnesium, cobalt, lithium | Aerospace, tooling, batteries, machinery |
| Advanced electronic metals | Gallium, germanium, indium, tantalum, niobium, hafnium, zirconium | Semiconductors, electronics, advanced alloys |
| Additional commercial metals | Bismuth, antimony, cadmium, mercury and other economically meaningful metals | Specialized manufacturing with appropriate hazard rules |
| Rare-earth minerals | Neodymium, praseodymium, dysprosium, terbium, cerium, lanthanum and related deposits | Magnets, optics, catalysts and advanced industry |
| Gemstones | Diamond, ruby, sapphire, emerald and other economically relevant gems | Industrial cutting, optics, luxury trade |
| Fuels | Coal and other geologically appropriate fuel deposits | Energy, coke and industrial feedstock |
| Nuclear minerals | Uranium and thorium | Late-era regulated energy/research chains with abstract safety and waste systems |
| Industrial minerals | Silica/quartz sand, limestone, gypsum, clay, kaolin, salt, potash, phosphate, sulfur, graphite, talc, feldspar, fluorspar | Glass, cement, ceramics, fertilizers, chemicals |
| Construction rock | Granite, basalt, sandstone, marble, slate, sand, gravel | Buildings, roads, bridges and masonry |

Mining gameplay chain: prospecting, surveying, deposit discovery, claim/access, extraction, haulage, crushing, separation, refining, trade, depletion and rehabilitation. Include distinct surface mines, quarries, underground shafts and portals, galleries, pumps, ventilation, hoists, carts, conveyors, waste rock and tailings only when needed by the corresponding mechanics.

**Resource modeling rule:** represent all commercially relevant metals and mineral types in a data registry, but do not force one separate 3D model per element. Deposits with identical visual and extraction behavior can reuse meshes with distinct resource metadata. Every deposit records geology, grade, reserve, depth, tool/technology requirements, yield, by-products, safety, depletion and environmental effects.

### Target accounting and acceptance

- Keep the approved 200 Rocks & Mineral Deposits target; map these resource types into it without assuming every element needs a new mesh.
- Keep the approved 550 Tools & Equipment target; mining and industrial tools are allocated there, not counted twice.
- Education buildings, laboratories, mills, mines and factories are **additional facility requirements**. Their unique-model count is **not yet approved**. Audit the existing 1,830 previously reported building primaries before setting new targets; many facility types may already exist.
- Every proposed building needs a named in-game function, placement footprint, inputs/outputs, staff, operating cost and tech prerequisite. No filler, unnecessary duplicates or claims of completed integration without evidence.
- Preserve all previously created models and work only in the private OriginFall repository on main.

## Mandatory age-spanning asset and technology progression

**Applies to every relevant category:** terrain modifications, caves, resource extraction, clothing, tools, weapons and armour, schools, universities, laboratories, mills, mines, factories, power and infrastructure. **Do not create only a modern or futuristic version.** Each concept must appear at historically or fictionally appropriate technological stages where its gameplay function exists. Do not force anachronistic schools, laboratories, factories or firearms into the Stone Age.

| Age / progression band | Education and research | Extraction and materials | Production, tools and equipment | Clothing and defense |
|---|---|---|---|---|
| Stone Age / prehistoric | Oral knowledge, apprenticeships, observation, herbal experimentation | Surface collection, stone quarrying, clay, flint, pigments and native materials | Hand grinding stones, simple axes, scrapers, digging sticks, hand-built shelters and primitive kilns | Hide/fiber garments, weather protection, stone and wood hunting tools |
| Copper / Bronze Age | Scribes, specialist craft teaching, early mathematics and surveying | Copper and tin ores, gold, silver, early mines and quarries | Smelting furnaces, bronze casting, hand mills, timber and stone workshops | Woven textiles, bronze tools and era-appropriate shields/armour |
| Iron Age / classical | Formal schools, academies, libraries, empirical engineering | Iron ore, charcoal, salt, limestone, underground workings | Bloomeries, smithies, water-powered mills where supported, roads and masonry | Tailored garments, iron/steel tools and era-appropriate equipment |
| Medieval / early mechanical | Guilds, universities, workshops, practical science | Deepening mines, drainage, ore washing and quarrying | Water/wind mills, sawmills, forges, mechanical lifting and glass workshops | Regional climate wear, occupational gear, mail/plate and ranged equipment |
| Early modern / scientific | Colleges, universities, observatories, experimental laboratories | Improved surveying, pumping and mineral processing | Mechanized mills, improved glassworks, foundries, early industrial chemistry | Specialist workwear, protective gear and era-appropriate firearms |
| Industrial / steam | Mass schooling, technical institutes, chemistry and engineering labs | Coal, iron, large mines, mechanized haulage | Steam-powered mills, steelworks, railways, cement and glass factories | Factory workwear, mining protection and industrial-era equipment |
| Electrical / modern | Universal education, specialized university departments and research institutes | Electrified mining, oil/mineral processing and large-scale refining | Electric mills, assembly lines, chemical plants, electronics and modern glass production | Modern seasonal apparel, PPE, standardized protective equipment |
| Digital / contemporary | Computing, biotechnology, materials and interdisciplinary labs | Automated surveys, advanced beneficiation and monitored extraction | CNC, robotics, smart factories, precision agriculture and recycling | Technical protective clothing, modern equipment and defense |
| Advanced / futuristic | AI-assisted research, speculative science and advanced universities | Autonomous, deep or off-world extraction only if supported by world lore and gameplay | Advanced materials, closed-loop factories, robotic systems and speculative energy infrastructure | Smart climate-adaptive wear, advanced safety equipment and speculative defense |

### Era design and counting rules

1. Each primary asset must declare **earliest unlock age**, optional later-age upgrades, technology prerequisites and meaningful gameplay function. Each age must have usable solutions to core survival, construction, food, knowledge, extraction and production needs.
2. Use **distinct primary models** when construction method, mechanism, silhouette, equipment interaction or production capability changes materially between eras (e.g., hand quern vs water mill vs steam mill vs electric mill vs automated milling line). Minor reskins, recolors or superficial ornaments are variants, **not** new primaries.
3. Age transitions must be meaningful: productivity, labor, energy source, material quality, throughput, pollution, safety, maintenance, skill and logistics may change. Do not simply rename an identical building.
4. Education progresses from oral transmission and apprenticeship to schools, colleges, universities and specialized labs; an advanced laboratory must not be placed in a prehistoric technology tier.
5. Mining progresses from surface collection and simple pits through shafts, pumps, mechanical haulage, electrified extraction and automation. Deposits are geological resources independent of the age; **methods of discovering and extracting them** change.
6. Clothing must span hot, cold, wet and hazardous climates across appropriate eras; ensure NPC wearability, cultural context and material supply. Do not assume every climate needs every era's same garment silhouette.
7. Weapons and armour must follow technology unlocks and NPC/military gameplay roles; no firearms before appropriate manufacturing capabilities. Distinguish civilian utility tools from weapon equipment without duplicate primary meshes.
8. Advanced-age content must be consistent with OriginFall's technology tree and lore; speculative features require defined research prerequisites, materials and real gameplay uses.
9. Crosswalk already-created assets to age and role before planning any new model. **Preserve all existing assets.** Do not inflate the approved numerical targets with cosmetic era variants; propose target changes only after the user approves them.
10. The acceptance registry must include: `primary_asset_id`, `category`, `age_start`, `age_end` (if relevant), `tech_unlock`, `gameplay_action`, `input_resources`, `output_resources`, `NPC_role`, `visual_distinction`, `existing_asset_match`, `implementation_status`.

## Expanded canonical asset coverage — source-reconciled requirements

### Source crosswalk and scope constraints

Reviewed existing repository sources: `docs/production/START_HERE.md`, `docs/production/system_creation_and_dependencies.md`, `docs/production/asset_creation_and_diversity.md`, `docs/buildings/catalog_register.md`, `docs/research/originfall_technology_research_buildings.md`, `docs/resource.md`, `docs/resource_ecosystem.md`, and `docs/assets/{energy,lighting,vehicle,fauna,water}_status.md`. Also consult `docs/buildings/extended_catalog_manifest.md`, `docs/assets/asset_status.md`, and individual integration records before choosing new primary IDs.

**Existing constraints take precedence:** OriginFall's current authorized artwork is exterior-only, Android-focused, with no explorable building interiors, indoor furniture or decorative indoor-only props. Computers and machinery below may be represented as resource/equipment definitions, external visible equipment, technology unlocks, UI abstractions or future-scoped art rather than unjustified interior models. The user has authorized adding requirements to this plan, **not** gameplay implementation or bulk model generation.

Existing research plans already span prehistoric experimentation through far-future research; building catalogs contain 10,000 drafted IDs, not 10,000 implemented buildings. Resource lists contain planning candidates, not confirmed working recipes. Existing art-status files describe visual primaries and often explicitly **no operational simulation**. Do not count a planning row, inert visual, LOD or variant as an integrated functional asset.

### Construction materials and their full supply chains

| Product | Era-appropriate production chain | Necessary supporting assets / functions |

|---|---|---|

| Stone, rubble, aggregate | Surface collection → hand quarry → mechanized quarry/crusher | Quarry faces, wedges/hammer tools, carts, stockpiles, stone cutter, crusher, hauling |

| Timber, lumber, plywood and engineered wood | Hand axe/saw → pit saw/sawmill → mechanized/automated wood plant | Forest/logging area, felling tools, log transport, sawmill, drying kiln, timber storage, wood products |

| Mudbrick, adobe and fired brick | Hand-molded clay/sun drying → kiln-fired brick → mechanized brickworks | Clay pit, shovels, mixing yard, molds, kiln, drying racks, brick pallets, freight |

| Lime, mortar, plaster and gypsum | Limestone/gypsum extraction → lime kiln/mill → mixing → building supply | Limestone quarry, gypsum mine, fuel, kiln, slaking/mixing station, bags/silos |

| Cement and concrete | Limestone + clay → kiln/clinker → grinding → cement; cement + sand + gravel + water → concrete | Quarries, crushers, cement kiln, grinding mill, silo, mixer, batching plant, concrete delivery |

| Glass and glazing | Silica sand + fluxes → furnace → forming → flat/container/specialty glass | Sand quarry, soda ash/limestone inputs, furnace, glassworks, annealing, panes/bottles, glass transport |

| Iron and steel | Iron ore → extraction/beneficiation → charcoal/coke + furnace → iron → forge/steelworks → stock | Mine, pickaxes/drills, ore carts, crushing mill, smelter, forge, rolling mill, slag handling, steel beams |

| Copper, bronze, brass and other alloys | Copper/tin/zinc mining → smelting/refining → alloying/casting/fabrication | Mines, crucibles/furnaces, molds, foundry, rolling/wire drawing, storage |

| Ceramics, pottery and tiles | Clay → forming → kiln → fired goods | Clay extraction, hand wheel/industrial press, kiln, drying and transport |

| Asphalt and road binders | Stone/aggregate + appropriate bitumen → mixing and paving | Aggregate pit, mixing plant, paving equipment, road construction |

| Insulation, polymers, composites | Era-appropriate fibers/chemicals → processing → building/industrial parts | Fibers, chemicals, machinery, fabrication and waste handling |

| Advanced materials | Rare/strategic inputs → advanced refining and manufacturing → functional materials | Survey, specialty mine, refinery, clean production, recycling and tech unlocks |

Do not create concrete plants in eras lacking cement chemistry or modern glass factories before glass-making technologies. Distinguish building material **resource definitions** from visually distinct reusable **asset primaries**.

### Energy generation, storage and distribution across ages

| Technology | Earliest sensible stage / role | Required dependencies and connections |

|---|---|---|

| Biomass hearth and controlled fire | Stone Age heat, cooking, primitive work | Firewood, charcoal, hearth, fuel transport, smoke/ash management |

| Human/animal power | Early mechanical work | Treadwheel, capstan, harness, shafts and load equipment |

| Waterwheel / watermill | Appropriate early agricultural/mechanical era | Flowing water, millrace/flume, wheel, gearbox, milling/workshop load |

| Historic windmill | Preindustrial mechanical era | Wind exposure, rotor, gearing, grain pump or saw drive |

| Charcoal/coal heat and steam engine | Metallurgical/industrial eras | Fuel extraction, boiler/engine, water supply, chimney, mechanical loads |

| Thermal power station | Industrial/electrical age | Fuel delivery, boiler/turbine/generator, cooling, emissions control, grid connection |

| Hydroelectric turbine and plant | Electrical age | River/reservoir or run-of-river intake, penstock, turbine, generator, spillway, substation |

| Wind turbine / wind farm | Electrical to advanced age | Turbine, tower, controls, grid cable, service access, storage |

| Solar thermal / photovoltaic panels | Appropriate modern eras | Solar panels/collectors, mounts, inverters, battery, distribution network |

| Biogas digester and generator | Agricultural/industrial to modern eras | Manure/organic waste, digester, gas handling, generator, digestate management |

| Biomass and waste-to-energy plant | Industrial/modern eras | Sorted feedstock, furnace/digester, emissions treatment, ash/by-product handling, grid |

| Geothermal generation | Modern or suitable advanced era | Geothermal field, wells, heat exchange, turbine and grid |

| Gas/diesel generator | Appropriate engine age | Fuel source, generator set, exhaust and local distribution |

| Nuclear fission power plant | Advanced industrial/modern era only | Uranium supply chain, licensed-style abstract safety, reactor containment, cooling, grid, spent-fuel management |

| Tidal/wave power | Modern/advanced coastal era | Suitable coast, marine generator, subsea cabling and service |

| Hydrogen/fuel-cell systems | Modern/advanced age | Energy-intensive hydrogen production, storage, fuel cell and safety |

| Fusion or other speculative energy | Advanced/futuristic only if supported by lore | Research unlocks, specialist materials, abstract containment/safety and power distribution |

Grid components: power poles, transmission towers, underground cables, transformers, substations, switchgear, meters, battery banks, microgrids, charging stations, power-line connections to homes/shops/factories and outage/repair states. A solar panel or turbine **does not produce usable electricity** until connected to the relevant grid/storage and simulation rules.

Existing `docs/assets/energy_status.md` reports **26 unique exterior visual primaries** among reviewed profiles; they are not verified operational power systems. Audit and reuse these first.

### Water, sewage, solid waste and utility networks

| System | Required functional assets and network behavior |

|---|---|

| Water capture and supply | Wells, boreholes, rainwater harvesting, reservoirs, intakes, pumps, tanks, treatment, mains, branch pipes, meters, valves and hydrants |

| Potable water treatment | Sedimentation, filtration, disinfection (era-appropriate), treatment works, testing and safe distribution |

| Irrigation and industrial water | Canals, ditches, flumes, pumps, pipes, sprinklers, storage, industrial process water and reuse |

| Sewer and wastewater collection | Household/shop/factory drains, sewer pipes, inspection chambers, manholes, lift stations and outfalls |

| Wastewater treatment | Septic systems where appropriate, municipal sewage treatment, sludge processing, treated effluent reuse/discharge |

| Stormwater and flood management | Gutters, drains, culverts, channels, retention ponds, levees and pumping stations |

| Early sanitation | Composting, latrines, cesspits, ash pits and manually emptied waste collection appropriate to age |

| Solid-waste collection | Bins, carts, hand collectors, collection points, dumpsters, refuse trucks and transfer stations |

| Waste sorting and recovery | Recycling depot, sorting line, scrap yard, composting center and material recovery facility |

| Residual and hazardous waste | Landfill, leachate control, industrial treatment, medical/hazardous waste facilities and safe disposal rules |

| Organic waste and biogas | Composters, digesters, digestate handling and biogas-to-energy link |

| Smart utilities | Advanced sensors, leak detection, monitoring and automation only in appropriate eras |

Utility links must be **real network edges**: source → treatment → storage → distribution → consumer → sewer/wastewater collection → treatment/reuse or discharge. Track flow capacity, losses/leaks, contamination, pressure/grade or simplified equivalents, power dependencies, outages and maintenance. Model exposed pipes, aboveground conduits, pylons, poles, manholes and externally visible junctions; underground/invisible segments can be network data plus low-cost route markers rather than millions of individual meshes.

Era progression: buckets/ditches/latrines → aqueducts/cisterns/stone channels → pumps/pipeworks/sewers → modern treatment and automated networks. Existing `docs/assets/water_status.md` lists **39 original exterior primaries**, not a complete working water network.

### Lighting and signaling by era

| Stage | Assets and real gameplay purpose |

|---|---|

| Stone Age and early settlement | Campfires, branch torches, wall-mounted torches where appropriate, ember carriers, stone/fat lamps, signal fires for night activity and wayfinding |

| Bronze/classical/medieval | Oil lamps, lanterns, braziers, gate lanterns, courtyard lights, wall torches, street lantern posts and harbor beacons |

| Early modern/industrial | Lighthouse towers and lantern modules, gas street lamps, mine safety lamps, industrial task lamps |

| Electrical/modern | Bulbs, wall lights, street lights, floodlights, traffic signals, navigation lights and emergency lights |

| Digital/advanced | Efficient LED/smart street lights, adaptive exterior lighting, illuminated signage and low-cost advanced beacons |

Lights need fuel or electricity, an on/off state, placement, operating cost, maintenance and nighttime visibility/security effect. Lighthouse tower and lantern module may be distinct functional assets. Avoid expensive real-time light sources on baseline Android; use emissive atlases and tightly budget actual lights. `docs/assets/lighting_status.md` already reports **62 unique exterior visual primaries**, not proven electrical/fuel behavior.

### Computing, communications and modern-to-advanced devices

| Technology tier | Gameplay-relevant devices / infrastructure |

|---|---|

| Pre-electronic communications | Notice board, courier relay, semaphore, signal beacon and telegraph when unlocked |

| Electrical/early electronic | Telephone exchange, radio mast, transmitter, receiver and control panels |

| Modern computing | Desktop computer, workstation, laptop, server cabinet, printer, industrial controller, mobile phone, tablet, network switch and communication tower |

| Digital automation | Data center exterior, network cabinet, sensors, automated terminal, robotics control, industrial computing and satellite ground station |

| Advanced computing | High-performance compute facility, quantum computing research center, quantum computer as research-equipment definition, advanced communications and AI-assisted control infrastructure |

Computers and phones need supply chains (silica/glass, copper, metals, plastics, electronics, power), network access where relevant, skilled operators, research unlocks and uses such as research, logistics, communication, governance or automation. **No stone-age computer.** Because current authorized art is exterior-only, indoor desktop/phone/quantum machine meshes are **future-scoped or abstract UI/equipment definitions**, not permission to add indoor furniture or explorable interiors.

### Watercraft and transportation, including public services

| Era family | Gameplay-relevant assets |

|---|---|

| Primitive water travel | Rafts, dugout canoes, reed boats and paddles for fishing, crossing and small cargo |

| Early/classical maritime | Rowboats, sailing boats, river barges, fishing boats, ferries, coastal trade vessels |

| Mechanical/industrial maritime | Steamships, tugboats, cargo barges, dredgers, passenger vessels and harbor cranes |

| Modern maritime | Motorboats, fishing trawlers, ferries, container ships, tankers, rescue boats and port service vessels |

| Advanced maritime | Electric/hybrid ferries, automated cargo vessels and other lore-consistent craft |

| Early land logistics | Sledges, handcarts, wheelbarrows, pack animals, wagons and caravans |

| Industrial land transport | Rail carts, locomotives, freight wagons, early motor vehicles and road service vehicles |

| Modern road and public service | Cars, buses, freight trucks, dump trucks, **garbage collection trucks**, recycling trucks, sewage vacuum trucks, water tankers, ambulances, fire engines, maintenance vans and delivery vehicles |

| Advanced transport | Electric/autonomous public transit, freight vehicles, sanitation fleets and appropriate advanced logistics |

Every vehicle needs a transport role, capacity, route/terrain or waterway compatibility, loading/unloading, propulsion/fuel, maintenance and relevant era. Boat supporting assets include docks, piers, boat ramps, harbors, moorings, navigation beacons and shipyards. Garbage trucks require collection points, routes, crew, transfer/recycling/treatment destination and unloading. Existing `docs/assets/vehicle_status.md` reports **90 civilian exterior primaries**, including watercraft families; avoid duplicates.

### Residential, commercial, civic and industrial building progression

| Building family | Stone-to-advanced progression where sensible | Gameplay purpose |

|---|---|---|

| Housing | Shelter/hut → timber/adobe/stone house → townhouse/apartment → modern high-rise → advanced mega-skyscraper or arcology only with viable structural/utility/tech assumptions | Household capacity, comfort, climate, materials, maintenance, utilities |

| Food commerce | Barter stall/marketplace → bazaar/shop → grocery/restaurant → supermarket/food distribution → advanced automated food retail | Trade, food access, employment and supply chains |

| General commerce | Trade post, workshop storefront, market hall, shops, warehouses, shopping center and advanced commercial tower | Goods exchange, storage, demand and workforce |

| Offices and companies | Merchant guild/trading house → administrative office → industrial company office → corporate campus/headquarters → advanced commercial megastructure | Administration, business coordination, employment and services |

| Agriculture and food industry | Granary, farm shed, livestock pen, wind/water mill, flour mill, cold store, food-processing factory | Production, preservation, storage and distribution |

| Heavy industry | Forge, charcoal kiln, bloomery, blast furnace, foundry, steel mill, metal fabrication plant, advanced automated works | Metal production, machinery, construction materials |

| Building materials | Stone quarry, brickworks, lime kiln, cement works, concrete plant, glassworks, flat-glass plant, advanced materials factory | Construction input chain |

| Utilities and public services | Wells, water towers, pump houses, power stations, substations, treatment works, sanitation depots and waste-processing plants | Utility coverage, safety, reliability |

| Education and research | Apprenticeship shelter, academy, school, college, university, specialist lab, advanced research campus | Skills, discoveries and tech progression |

| Civic and health | Gathering place, council hall, clinic, hospital, public service center, emergency service station | Governance, health, public safety and wellbeing |

| Logistics and ports | Storehouse, caravanserai, stable, dock, harbor, rail depot, distribution center, automated logistics hub | Inventory, freight and route capacity |

| Advanced vertical city | Mixed-use skyscraper, mega-skyscraper, elevated service spine and arcology **only if** density, evacuation, power, water, waste and transport mechanics support them | High-density habitation/commerce with real operating costs |

Residential/commercial/industrial buildings must be distinct in function, occupancy, inputs, outputs, construction materials, utility connections, access and technology tier. Different eras need **meaningful progression**, not decorative skins. The 10,000-ID building manifest is a planning catalog and must be crosschecked against actually modeled primaries.

### Animals, ecology and agricultural support

Reuse existing wildlife and domestication plans from `docs/ecology/` and the animal/resource catalogs. Cover livestock (cattle, sheep, goats, pigs, poultry), pack and draft animals (horses, donkeys, camels, oxen), pets/working animals, wild herbivores/predators, pollinators, fish and aquatic animals **only where ecology, husbandry, food, labor, transport or environmental systems use them**.

Support chains: pasture and fodder → livestock shelter/fencing → water troughs → husbandry tools → milk/wool/eggs/manure → processing and transport; fishing boat → nets/gear → landing/drying/cold storage → market; draft animal → harness/cart → freight; bees/pollinators → orchards/crops → yields.

Age and biome appropriateness matters; no arbitrary universal domestication. Existing `docs/assets/fauna_status.md` reports **35 wildlife primary visual models**, with gameplay behavior and variants still to integrate. Do not mistake species catalog entries for implemented models.

### Dependency-first asset design cards and acceptance

**Example iron chain:** iron-bearing deposit → survey tools → mine/quarry and supports → extraction pick/drill (era-dependent) → haulage cart/truck → crusher/washer → bloomery/blast furnace (era-dependent) → forge/steelworks → metal stock → construction, tools and machinery → scrap collection/recycling. Every link records inputs, outputs, labor, tech unlock, power, transport, waste, hazards and existing-asset match.

**Example glass chain:** silica deposit → quarry/extraction tools → sand transport → soda ash/limestone supply → fuel/power → glass furnace → forming/annealing → windows/bottles → glazing or commercial packaging → glass recycling.

**Example modern home:** construction materials → house/apartment → electric distribution and meter → clean-water pipe and meter → sewer/wastewater or approved local treatment → solid-waste collection route → access road → lighting/communications → residents and operating costs.

**Example advanced mega-skyscraper:** high-strength materials → advanced construction logistics → multi-utility trunk connections → elevators/vertical freight as abstract systems → fire safety → water/waste/energy redundancy → high-density homes/offices → municipal services. Without the full gameplay support chain, keep it planned rather than claim integration.

**Each design card** must specify: canonical ID and source, age range, purpose, visible exterior silhouette, dependencies (assets and resource IDs), build recipe, inputs/outputs, workers/skills, utility and transport sockets, pollution/waste, maintenance, upgrade path, mobile LOD/texture/collision budgets, reusable family, current art status, and separate simulation integration status.

**Count policy:** No new total has been authorized for these additional building/utility/vehicle/electronic families. Retain the six approved category targets totaling 1,170; map ore types into 200 deposits and related tools into 550 equipment slots. Existing building/energy/lighting/water/vehicle/fauna art must be audited before new unique-model targets. Never count planned records, materials, recipes, cosmetic variants, LODs or host compositions as newly built primaries.

**Delivery boundary:** This document update does not build new assets, connect simulation systems or change gameplay code. Existing art and documents remain intact. Only private `MrRedhood/OriginFall` `main` is authorized.


## Curated additions from legacy OriginFall plans — gameplay-first asset candidates

**Status: planned candidate requirements, NOT created or completed.** The following individually named **101** high-value asset concepts were selected by reviewing the original environment, building, mobility, research, resource, ecology, health and production plans. They are not 101 new models, and do not change the 1,170 approved target. **Before any modeling, crosswalk each concept to the existing 2,483 checked primary visuals and 10,000 drafted building IDs**; reuse an existing asset or represent the function through game data where appropriate. An asset is eligible for a new primary ID only if its appearance and gameplay justify unique geometry.

**Legend:** `⬜` planned/review; only `completed assets.md` may receive `✅` after actual Blender+GLB visual QA. `Stone Age onward` means the core function can exist early, not that all later technologies or a modern building appear in that age. All visuals must respect exterior-only production and Android performance limits.

### Legacy documents reviewed

- [World and terrain](docs/production/environment_and_world_creation.md)
- [Buildings manifest](docs/buildings/extended_catalog_manifest.md) and [building register](docs/buildings/catalog_register.md)
- [Research facilities](docs/research/originfall_technology_research_buildings.md)
- [Mobility blueprint](docs/transport/mobility/originfall_mobility_final_integration_blueprint_5490_facility_variants.md)
- [Resource catalog](docs/resource_catalog.md) and [resource ecosystem](docs/resource_ecosystem.md)
- [Husbandry](docs/ecology/husbandry/originfall_domestic_animals_husbandry_master_plan_004.md)
- [Health, veterinary and crop protection](docs/health/originfall_health_veterinary_crop_protection_integration_007.md)
- [Asset creation rules](docs/production/asset_creation_and_diversity.md) and [production playbook](docs/production/START_HERE.md)

### All curated assets and exact gameplay value

| # | Status | Proposed asset | Earliest sensible era | Gameplay purpose / reason to include |
|---:|---|---|---|---|

### Review and production gate

1. Every proposed item above is **a concept**, not proof of a missing mesh. Match it to existing primary IDs, family modules and canonical building/resource records first; do not fabricate IDs.
2. When an item is a network segment, terrain feature or system abstraction, prefer procedural tiles, instancing, simulation data or shared geometry over individual complex models.
3. Every accepted model needs an exterior silhouette, actual game interaction, correct technology unlock, supporting production chain, input/output/utility/transport dependencies, Blender source, mobile GLB and evidence.
4. A proposed item that is already represented in the existing asset catalog should be marked as **reuse existing**, not produced twice. If a mechanic is unsupported, keep the candidate planned until the simulation dependency is defined.
5. These additions span multiple categories, including buildings, water, energy, lighting, mobility, flora, fauna, infrastructure and tools. **Do not add their count to the 1,170 target** without explicit user approval; do not modify `completed assets.md` merely for planning.
6. Source documents are planning references and may include superseded assumptions. Follow the latest canon, exterior-only and Android baseline requirements. No game implementation is authorized by this document edit.


## Cross-check against `completed assets.md` — 91 remaining curated concepts

**Audit:** 27 December 2026. Compared the 101 curated candidate names and functions against all **2,483 checked primary ID/name rows** in `completed assets.md`. Matches below indicate a **created visual** (not functional gameplay). A partial match may cover only one module or one step in the proposed asset's chain. An unconfirmed match means no sufficiently direct checked equivalent was identified in this name/function review; it does **not** prove no usable existing asset or shared module exists. Recheck canonical source records and geometry before producing duplicates.

**Result after cleanup:** 8 confirmed existing visuals removed from the active creation table and cross-check table; 9 partial/reusable concepts retained for missing-component review; 82 concepts without confirmed direct completed visuals retained. **91 active curated entries remain.**

| # | Candidate | Audit classification | Checked existing primary / next action |
|---:|---|---|---|
| 1 | Watershed outlet and stream junction | NOT CONFIRMED | Check existing building/utility catalogs, then create only if still missing |
| 3 | Floodplain embankment segment | PARTIAL / REUSE | WTR-000047 — Earth embankment segment |
| 4 | Coastal tidal inlet | NOT CONFIRMED | Check existing building/utility catalogs, then create only if still missing |
| 5 | Wetland reedbed habitat | NOT CONFIRMED | Check existing building/utility catalogs, then create only if still missing |
| 6 | Terraced hillside field | NOT CONFIRMED | Check existing building/utility catalogs, then create only if still missing |
| 7 | Rockfall and landslide scar | NOT CONFIRMED | Check existing building/utility catalogs, then create only if still missing |
| 8 | Geological survey outcrop | NOT CONFIRMED | Check existing building/utility catalogs, then create only if still missing |
| 10 | Granary with pest-proof exterior | PARTIAL / REUSE | BLD-000027 — Community Granary |
| 11 | Irrigation diversion gate | NOT CONFIRMED | Check existing building/utility catalogs, then create only if still missing |
| 12 | Threshing and winnowing yard | PARTIAL / REUSE | FOD-000018 — Winnowing station |
| 13 | Orchard nursery | NOT CONFIRMED | Check existing building/utility catalogs, then create only if still missing |
| 14 | Greenhouse exterior | NOT CONFIRMED | Check existing building/utility catalogs, then create only if still missing |
| 15 | Cold-chain distribution warehouse | NOT CONFIRMED | Check existing building/utility catalogs, then create only if still missing |
| 16 | Community food preservation house | NOT CONFIRMED | Check existing building/utility catalogs, then create only if still missing |
| 17 | Rotational grazing paddock | NOT CONFIRMED | Check existing building/utility catalogs, then create only if still missing |
| 18 | Livestock watering station | PARTIAL / REUSE | BLD-000059 — Animal Watering Trough |
| 20 | Shearing and wool sorting yard | NOT CONFIRMED | Check existing building/utility catalogs, then create only if still missing |
| 21 | Animal quarantine enclosure | NOT CONFIRMED | Check existing building/utility catalogs, then create only if still missing |
| 22 | Veterinary field clinic exterior | NOT CONFIRMED | Check existing building/utility catalogs, then create only if still missing |
| 23 | Beehive and apiary module | NOT CONFIRMED | Check existing building/utility catalogs, then create only if still missing |
| 24 | Fish hatchery or managed pond | PARTIAL / REUSE | BLD-000611 — River Fish Hatchery |
| 26 | Public bath and washing point | NOT CONFIRMED | Check existing building/utility catalogs, then create only if still missing |
| 27 | Village clinic exterior | NOT CONFIRMED | Check existing building/utility catalogs, then create only if still missing |
| 28 | General hospital exterior | NOT CONFIRMED | Check existing building/utility catalogs, then create only if still missing |
| 29 | Ambulance dispatch depot | NOT CONFIRMED | Check existing building/utility catalogs, then create only if still missing |
| 30 | Fire watch and response station | NOT CONFIRMED | Check existing building/utility catalogs, then create only if still missing |
| 31 | Firefighting water cistern | NOT CONFIRMED | Check existing building/utility catalogs, then create only if still missing |
| 32 | Public health laboratory exterior | NOT CONFIRMED | Check existing building/utility catalogs, then create only if still missing |
| 34 | Brick drying and kiln yard | NOT CONFIRMED | Check existing building/utility catalogs, then create only if still missing |
| 35 | Limestone quarry and lime kiln | PARTIAL / REUSE | BLD-000172 — Limestone Quarry (quarry only; lime kiln still needed) |
| 36 | Cement clinker works | NOT CONFIRMED | Check existing building/utility catalogs, then create only if still missing |
| 37 | Concrete batching yard | NOT CONFIRMED | Check existing building/utility catalogs, then create only if still missing |
| 38 | Silica sand quarry | NOT CONFIRMED | Check existing building/utility catalogs, then create only if still missing |
| 39 | Glass furnace and annealing house | NOT CONFIRMED | Check existing building/utility catalogs, then create only if still missing |
| 40 | Iron bloomery and charcoal yard | NOT CONFIRMED | Check existing building/utility catalogs, then create only if still missing |
| 41 | Blast furnace and steelworks exterior | NOT CONFIRMED | Check existing building/utility catalogs, then create only if still missing |
| 42 | Metal scrap sorting yard | NOT CONFIRMED | Check existing building/utility catalogs, then create only if still missing |
| 43 | Lumber seasoning yard | NOT CONFIRMED | Check existing building/utility catalogs, then create only if still missing |
| 44 | Industrial maintenance workshop | NOT CONFIRMED | Check existing building/utility catalogs, then create only if still missing |
| 45 | Village water pump and hand well | NOT CONFIRMED | Check existing building/utility catalogs, then create only if still missing |
| 46 | Water treatment and distribution works | PARTIAL / REUSE | BLD-000666 — Brackish Water Treatment Works (treatment only; distribution needs validation) |
| 47 | Sewer lift station | NOT CONFIRMED | Check existing building/utility catalogs, then create only if still missing |
| 48 | Wastewater treatment and sludge yard | NOT CONFIRMED | Check existing building/utility catalogs, then create only if still missing |
| 49 | Stormwater retention basin | NOT CONFIRMED | Check existing building/utility catalogs, then create only if still missing |
| 50 | Grid substation and transformer yard | NOT CONFIRMED | Check existing building/utility catalogs, then create only if still missing |
| 51 | Power-line pole and underground junction | NOT CONFIRMED | Check existing building/utility catalogs, then create only if still missing |
| 52 | District battery and microgrid cabinet | NOT CONFIRMED | Check existing building/utility catalogs, then create only if still missing |
| 53 | Biogas digester with generator | NOT CONFIRMED | Check existing building/utility catalogs, then create only if still missing |
| 54 | Solar farm inverter and maintenance kiosk | NOT CONFIRMED | Check existing building/utility catalogs, then create only if still missing |
| 55 | Hydropower intake and penstock | NOT CONFIRMED | Check existing building/utility catalogs, then create only if still missing |
| 56 | Nuclear cooling and spent-fuel service exterior | NOT CONFIRMED | Check existing building/utility catalogs, then create only if still missing |
| 57 | Household waste collection point | NOT CONFIRMED | Check existing building/utility catalogs, then create only if still missing |
| 58 | Refuse cart and sorting bay | NOT CONFIRMED | Check existing building/utility catalogs, then create only if still missing |
| 59 | Garbage truck loading and transfer depot | NOT CONFIRMED | Check existing building/utility catalogs, then create only if still missing |
| 60 | Recycling and material recovery yard | NOT CONFIRMED | Check existing building/utility catalogs, then create only if still missing |
| 61 | Composting and organics processing site | NOT CONFIRMED | Check existing building/utility catalogs, then create only if still missing |
| 62 | Engineered landfill and leachate treatment exterior | NOT CONFIRMED | Check existing building/utility catalogs, then create only if still missing |
| 63 | Industrial hazardous-waste holding area | NOT CONFIRMED | Check existing building/utility catalogs, then create only if still missing |
| 65 | River ferry landing and mooring | NOT CONFIRMED | Check existing building/utility catalogs, then create only if still missing |
| 66 | Fishing dock and catch landing | NOT CONFIRMED | Check existing building/utility catalogs, then create only if still missing |
| 68 | Roadside caravan rest station | NOT CONFIRMED | Check existing building/utility catalogs, then create only if still missing |
| 69 | Rail freight siding and loading platform | PARTIAL / REUSE | BLD-000756 — Rail Loading Depot |
| 70 | Bus stop and accessible shelter | NOT CONFIRMED | Check existing building/utility catalogs, then create only if still missing |
| 71 | Emergency service vehicle depot | NOT CONFIRMED | Check existing building/utility catalogs, then create only if still missing |
| 72 | Intermodal freight transfer terminal | NOT CONFIRMED | Check existing building/utility catalogs, then create only if still missing |
| 73 | Electric fleet charging depot | NOT CONFIRMED | Check existing building/utility catalogs, then create only if still missing |
| 74 | Council gathering shelter | NOT CONFIRMED | Check existing building/utility catalogs, then create only if still missing |
| 75 | Public market and barter stalls | NOT CONFIRMED | Check existing building/utility catalogs, then create only if still missing |
| 76 | Merchant warehouse and trading house | NOT CONFIRMED | Check existing building/utility catalogs, then create only if still missing |
| 77 | Public records and archive building | NOT CONFIRMED | Check existing building/utility catalogs, then create only if still missing |
| 79 | Schoolhouse with exterior yard | NOT CONFIRMED | Check existing building/utility catalogs, then create only if still missing |
| 80 | Technical college campus exterior | NOT CONFIRMED | Check existing building/utility catalogs, then create only if still missing |
| 81 | University research campus exterior | NOT CONFIRMED | Check existing building/utility catalogs, then create only if still missing |
| 83 | Public library exterior | NOT CONFIRMED | Check existing building/utility catalogs, then create only if still missing |
| 84 | Bank and trade-finance office exterior | NOT CONFIRMED | Check existing building/utility catalogs, then create only if still missing |
| 85 | Telecommunications exchange and tower | NOT CONFIRMED | Check existing building/utility catalogs, then create only if still missing |
| 86 | Seasonal nomadic shelter | PARTIAL / REUSE | BLD-001341 — Hot Sand Desert Nomadic Seasonal Residence |
| 87 | Multi-family courtyard dwelling | NOT CONFIRMED | Check existing building/utility catalogs, then create only if still missing |
| 88 | Worker housing row | PARTIAL / REUSE | BLD-000981 — Forest Worker Housing |
| 89 | Apartment block with service connections | NOT CONFIRMED | Check existing building/utility catalogs, then create only if still missing |
| 90 | Mixed-use commercial and residential tower | NOT CONFIRMED | Check existing building/utility catalogs, then create only if still missing |
| 91 | High-rise emergency access and utility core exterior | NOT CONFIRMED | Check existing building/utility catalogs, then create only if still missing |
| 92 | Advanced mega-skyscraper exterior | NOT CONFIRMED | Check existing building/utility catalogs, then create only if still missing |
| 93 | District heating/cooling utility plant | NOT CONFIRMED | Check existing building/utility catalogs, then create only if still missing |
| 94 | Astronomical observation platform | NOT CONFIRMED | Check existing building/utility catalogs, then create only if still missing |
| 95 | Experimental forge and materials testing yard | NOT CONFIRMED | Check existing building/utility catalogs, then create only if still missing |
| 96 | Electrical engineering test house | NOT CONFIRMED | Check existing building/utility catalogs, then create only if still missing |
| 97 | Electronics research building exterior | NOT CONFIRMED | Check existing building/utility catalogs, then create only if still missing |
| 98 | Data center exterior with cooling plant | NOT CONFIRMED | Check existing building/utility catalogs, then create only if still missing |
| 99 | Quantum research facility exterior | NOT CONFIRMED | Check existing building/utility catalogs, then create only if still missing |
| 100 | Robotics maintenance and automation depot | NOT CONFIRMED | Check existing building/utility catalogs, then create only if still missing |
| 101 | Advanced materials research plant exterior | NOT CONFIRMED | Check existing building/utility catalogs, then create only if still missing |

### Instructions for next asset creation batch

- **Prioritize the NOT CONFIRMED rows** as candidates for missing assets, but cross-check the complete building registry, original MD specifications, geometry and host modules before modeling. Some are terrain/procedural features or simulation-only data and do not warrant a unique mesh.
- **REUSE EXISTING**: do not create a second primary visual for the same purpose; add missing gameplay functionality separately when authorized.
- **PARTIAL / REUSE**: retain the existing checked asset and add only missing supporting components or distinct functionality when justified (for example, a quarry does not automatically include a lime kiln).
- Keep `completed assets.md` unchanged for planned items. Mark `✅` there only after Blender source, optimized GLB and visual/import QA verify a **new** unique primary.
- All 101 curated candidates and their gameplay uses are preserved in the preceding table. This audit is a cross-reference, not an instruction to delete or replace any prior assets.


## Missing-asset creation queue — legacy resource, commerce, animal and health audit

**Status: creation-review only.** Reviewed `completed assets.md` (2,483 checked primary visual IDs), `docs/resource_catalog.md`, resource batches 002–005, `docs/buildings/originfall_buildings_batch_005.md`, `docs/ecology/originfall_fauna_simulation_genetics_domestication_003_FAU_000001_000400.md`, `docs/ecology/husbandry/originfall_domestic_animals_husbandry_master_plan_004.md` and `docs/health/originfall_health_veterinary_crop_protection_integration_007.md`. This queue adds **82 named high-value creation-review concepts**, in addition to the prior 82 unconfirmed and 11 partially covered concepts. Do not count overlapping ideas twice.

**Crosscheck:** the specific concepts below were not confirmed as directly equivalent checked primary visuals in the completed tracker. A differently named shared mesh may still exist; validate exact canonical IDs and geometry before creating. Do not treat a mine building as proof of its mineral deposit or a cattle barn as proof of a cattle model.

| # | Status | Category | Creation-review candidate | Earliest sensible age | Why it matters / gameplay use |
|---:|---|---|---|---|---|

### Existing completed visuals identified in this audit — reuse, do not recreate

| Existing primary | Existing asset | Coverage |
|---|---|---|
| BLD-001068 | Copper Ore Extraction Face | Copper extraction exterior; copper ore deposit still needs separate data/visual assessment |
| VEH-000090 | Mine hand-pushed wagon | Mine ore haulage vehicle; mine rail and loading network may need separate assets |
| BLD-000831 | Herbal Care Diagnostic Laboratory | Specific diagnostic facility, not proof of every modern laboratory |
| BLD-000201 | Copper Smelting Furnace | Copper smelting exterior |
| BLD-000202 | Tin Smelting Furnace | Tin smelting exterior |
| BLD-000223 | Bronze Casting Foundry | Bronze casting exterior |

### Creation acceptance and dependency rules

- For coal, gold, silver, iron, tin, uranium, lithium, gemstones and other minerals, distinguish finite **deposit data**, visible outcrop, extraction facility, tools, processing, haulage, waste and reclamation. Multiple minerals may share a mesh but must have distinct resource definitions where gameplay warrants.
- Shops need staff, product supply, inventory, customer access and transport; not merely a sign or a decorative facade.
- Domestic dog, cat, cattle, sheep, goat, pig, chicken, horse, donkey, duck and goose require **actual animal meshes**; barns, saddles and livestock-management profiles do not satisfy that requirement.
- Medicines, herbs, kits and tiny equipment can be inventory icons/abstract equipment rather than detailed 3D interior props; only produce exterior meshes when visually meaningful and permitted by `docs/production/START_HERE.md`.
- Before creating, reconcile each queue row with 2,483 checked visuals and the canonical 10,000 drafted building IDs. Do not create duplicates. Every accepted unique primary needs Blender source, optimized Android GLB, QA evidence and an update to `completed assets.md` with `✅`.
- This is planning only; no model has been produced or gameplay integrated by this documentation update. The six-category 1,170 target remains unchanged pending approval of additional category totals.


## Draft-animal transport and additional essential support assets — checked against completed tracker

**Audit:** 27 December 2026. Reviewed `completed assets.md` (2,483 checked primary visuals), `docs/assets/vehicle_status.md`, `docs/ecology/husbandry/originfall_domestic_animals_husbandry_master_plan_004.md`, and the mobility integration blueprint. Existing carts are **created visual shells only**, not functioning physics/transport or attached animals. **No horse, ox, donkey, mule or camel standalone animal primary was confirmed in the completed tracker.** Animal housing and pack saddles do not count as an animal mesh.

### Already completed vehicle visuals — reuse; do not remodel

| Status | Existing ID | Completed asset |
|---|---|---|
| ✅ Existing | VEH-000005 | Wheelbarrow |
| ✅ Existing | VEH-000006 | Cargo handcart |
| ✅ Existing | VEH-000020 | Ox cart |
| ✅ Existing | VEH-000021 | Horse wagon |
| ✅ Existing | VEH-000023 | Mule mountain cart |
| ✅ Existing | VEH-000024 | Horse-drawn tram |
| ✅ Existing | VEH-000025 | Camel freight caravan cart |
| ✅ Existing | VEH-000090 | Mine hand-pushed wagon |

### Additional creation-review queue — animals, harnesses, carts and transport support

**28 explicit asset/support concepts** are listed below. Entries may map to existing components or earlier proposed concepts; only create a new primary when canonical and geometry audit proves it necessary. This list **does not** increase the completed count or approved category targets.

| # | Status | Family | Asset / supporting component | Earliest sensible era | Gameplay function / why needed | Existing relationship |
|---:|---|---|---|---|---|---|

### Required functional chain and design rules

1. **Cart is not an animal:** the completed ox cart (`VEH-000020`) and horse wagon (`VEH-000021`) must remain independent models. A horse, cattle/ox, donkey, mule or camel requires a separate rigged primary and species/management crosswalk. Ox is a trained working bovine, not an invented separate biological species.
2. **Assembly:** vehicle + appropriate animal + fitted yoke/harness + driver/handler + cargo/passenger assignment + route/road/ford + destination + stable/watering/rest/repair. Cart and animal remain independently placeable/selectable; do not fuse the animal permanently into the cart GLB.
3. **Gameplay:** calculate speed and capacity from animal health/strength, terrain, slope, load, weather, skills and fatigue. Track food, water, welfare, injuries, rest, repairs, traffic and loading/unloading. No teleportation or infinite stamina.
4. **History:** handcarts and simple sledges can predate wheeled animal carts; wheel/axle and domestication unlocks precede bullock/horse wagon. Horse-drawn tram needs rail infrastructure. Avoid modern trailers in Stone Age.
5. **Mobile art:** rigged animals and harness attachment sockets, simple cart wheel motion, low-cost LODs, shared atlases, collision and Android testing. Reuse completed exterior carts; no unsupported interior art.
6. **Tracker:** mark `✅` in `completed assets.md` only for new validated unique Blender+GLB primaries. The already-checked vehicles above must not be counted again. New animal visuals should be recorded with their real canonical FAU/DOM mapping, never invented FAU IDs.
7. **Additional sourcing:** inspect legacy resource, road, freight, public service and husbandry catalogs for useful transport support before modeling. Do not add fillers, redundant cosmetics or unneeded variants.


## Further useful creation-review assets — resilience, trade, ecology and maintenance

**Reviewed against:** `completed assets.md` (2,483 checked primary visual IDs), `docs/production/environment_and_world_creation.md`, `docs/transport/mobility/originfall_mobility_final_integration_blueprint_5490_facility_variants.md`, `docs/resource_catalog.md`, `docs/health/originfall_health_veterinary_crop_protection_integration_007.md` and the existing asset creation queue. **32 more candidate concepts** are added. These have no obvious exact checked primary by name, but an existing building, module or procedural system may satisfy them; verify geometry and source IDs before creation.

| # | Status | Category | Proposed asset | Era | Gameplay value |
|---:|---|---|---|---|---|

### Counts and no-duplication rules

- This document has **1,170 approved target slots** in six original categories, not 1,170 individually enumerated asset names. Do not add the approved allocation to candidate-row totals as if each slot were a separately listed model.
- The document currently contains **91 + 82 + 28 + 32 = 233 individually enumerated creation-review concept rows** from four curated batches. Some concepts overlap across batches or with existing assets; this is a raw planning-entry count, **not 243 verified missing unique models**.
- The original 101-row audit classified 8 directly reusable (now removed from the active queue), 11 partially reusable and 82 unconfirmed. The other queues also contain shared-module and duplicate possibilities; deduplicate before setting final creation counts.
- `completed assets.md` still contains **2,483 checked primary visual assets** at the time of this audit; no new artwork is created or completed by this planning update.
- Prioritize high-value missing dependency links, especially transport, medicine, minerals, shops, animal meshes, emergency services, water, energy and maintenance. No ornamental filler.


## Completed-asset removal log — 27 December 2026

The following **8 checked existing primary visuals** were removed from the **active curated creation queue** and its audit table. They remain safely recorded in `completed assets.md`; no existing artwork was deleted. This log is historical and **not a creation queue**.

| Removed candidate | Verified completed primary | Completed name |
|---|---|---|
| River ford crossing | INF-000021 | Stepping-stone ford — irregular natural stones in diagonal crossing strip, no river terrain |
| Communal seed store | BLD-000043 | Raised Seed Store |
| Milking and collection shelter | BLD-000101 | Milking Shelter |
| Herbal care shelter | BLD-000801 | Herbal Care Care Shelter |
| Clay extraction pit | BLD-000168 | Clay Hand-Digging Pit |
| Pack-animal loading yard | BLD-000752 | Pack Animal Loading Depot |
| Shipbuilding and repair slipway | INF-000063 | Shipbuilding slipway — broad inclined masonry shoreline ramp with twin external wooden-looking track strips |
| Mineral assay and geology lab exterior | BLD-000199 | Mineral Assay Laboratory |

**Active individually named creation-review entries after this cleanup: 233** (91 curated + 82 mineral/commerce/medicine/animal/manufacturing + 28 draft transport + 32 resilience/trade/ecology/maintenance). These are **not yet a deduplicated unique-mesh count**; 9 curated partial matches and other possible cross-batch overlaps still require asset-level review. Original **1,170 approved category slots** are allocations, not 1,170 individually named missing models.


### Second completed-asset cleanup — 27 December 2026

Removed from active curated creation queue after confirming completed functional-family equivalents:

| Removed generic candidate | Existing checked asset examples | Reason |
|---|---|---|
| Industrial maintenance workshop | `BLD-000771` Footpath Maintenance Workshop; `BLD-000772` Pack Animal Maintenance Workshop; `BLD-000773` Cart Maintenance Workshop | Existing maintenance-workshop family covers the generic visual need; a truly distinct specialized industrial workshop must be separately justified. |
| Apprenticeship workshop | `BLD-000861` Literacy Apprenticeship Workshop; `BLD-000862` Numeracy Apprenticeship Workshop | Existing apprenticeship-workshop family already provides distinct checked visual primaries. |

**Updated active named queue: 233 entries** = 91 curated + 82 minerals/commerce/animals/medicine/manufacturing + 28 draft-animal transportation + 32 resilience/trade/ecology/maintenance. Existing horse/cattle barns do **not** prove animal meshes exist; a sedan's passenger 'greenhouse' does **not** satisfy a crop greenhouse; a metal mine is not automatically a coal mine. Keep those candidates pending direct geometry checks.


## Food civilization expansion — 300 world dishes and complete farm-to-shop dependencies

**Planning status:** 300 **individually named food definitions**, retaining all 125 Indian foods and 175 foods from other regions, plus **180 supporting creation-review concepts** for crops/seeds, fields, mills/factories, machinery, livestock/barns and food retail. **These are not 500 mandatory unique 3D meshes**: each food needs a recipe/inventory definition and suitable icon or shared dish mesh; only distinctive visible food models should become separate Blender primaries. The same ingredient/field/machine/shop can serve many recipes. No asset is marked completed by this planning addition.

### 300 named foods — regional recipe and inventory catalog

| # | Region / cuisine | Dish / food definition | Production and game-system requirements |
|---:|---|---|---|

### Supporting creation-review queue — crops, seeds, farms, factories, machinery, barns and shops

**180 named supporting concepts**; check `completed assets.md` and existing creation queues before any new model. Seed/harvest items may be inventory data, field visuals may be procedural, and machines/buildings may reuse existing completed families. **Not a verified count of missing unique meshes.**

| # | Category | Candidate | Function and dependency | Status |
|---:|---|---|---|---|

### Sugarcane chain — complete example

Sugarcane setts/seed stock → field and irrigation → planting/harvesting tools or tractor/harvester → cane loading/cart/trailer → cane crushing mill → raw juice → jaggery or sugar refining → molasses/bagasse byproducts → bagasse power/ethanol/compost where appropriate → storage and transport → sugarcane juice stall, sweet shop, grocery and food factories. Record mass balance, energy/water, seasonal yield, waste and labor. **No factory may produce food from nothing.**

### Mandatory data and 3D acceptance

1. Each of 300 dishes receives stable food ID only after canonical recipe deduplication; record ingredient quantities, substitutes, allergen classes, nutritional gameplay effects, cooking steps, fuel/energy, equipment, spoilage, serving unit and appropriate cultural attribution. Some dishes are regional variants, not distinct meshes.
2. All ingredients must resolve to existing or new resource/crop/animal IDs. Seed stock, planted crop, harvested produce and cooked dish are different inventory entities, but may share 3D visuals or use icons.
3. Cross-check all 180 support candidates against the **2,483 checked completed primary visuals** in `completed assets.md`, original 1,170 category allocations and existing 233 active creation-review entries. Reuse already-completed sugar mills, granaries, barns, shops, carts, machinery and fields when equivalent. Do not inflate creation totals.
4. Animal visual ≠ barn. Livestock species require independent rigged models and husbandry simulation; housing, milking equipment, feed stores and processing facilities are separate where gameplay requires them.
5. Shops require delivery, staff, storage, refrigeration where appropriate, pricing, demand and market access. Machinery requires tool capability, inputs, fuel/electricity, wear, repair and operator skill.
6. Prioritize Android performance: low-poly food presentation props, shared plates/containers/material atlases, instanced crops, LOD for factories and barns. Keep exterior-only art policy unless later explicitly expanded.
7. Foods and crop/factory concepts are **additional planning definitions**, not automatically approved unique 3D model quotas. Mark `✅` in completed tracker only for individually validated Blender+GLB primary assets.

### Updated planning-entry accounting

- Original approved category allocation: **1,170 slots** (not 1,170 individually named meshes).
- Earlier named active creation-review concepts: **233**.
- Newly named foods: **300** recipe/inventory definitions.
- Newly named support concepts: **180** (subject to reuse and deduplication).
- Total active named planning entries, mixing asset concepts and recipe definitions: **713**. This is **not** a verified count of unique Blender assets to create.


## OriginFall original-fiction ecology, metals and engineering — gameplay-linked creation review

**New concepts:** 100 (24 original fictional animals, 20 fictional mineral/metal materials, 20 machines, 20 tools, 16 support structures). These are original speculative worldbuilding proposals, **not existing real-world species, elements or scientifically verified materials**. Every new fictional metal/mineral must have internally consistent properties, scarcity, processing costs, biome/geology, technology unlock and limitations. Fictional wildlife must have habitat, food web, reproduction, behavior, ecological impact and welfare rules. Do not duplicate completed visuals or add fake checked assets.

### Fictional animals — ecology, domestication and uses

| # | Status | Species concept | Habitat | Use and ecosystem role | Threat | Dependencies |
|---:|---|---|---|---|---|---|

### Fictional metals and minerals — material chains

| # | Status | Material | Geological source | Practical use | Environment | Processing chain |
|---:|---|---|---|---|---|---|

### Fictional machinery — functional equipment

| # | Status | Machine | Function | Inputs | Era | Constraint |
|---:|---|---|---|---|---|---|

### Fictional tools and equipment — player and NPC work

| # | Status | Tool | Work action | Materials | Gameplay skill |
|---:|---|---|---|---|---|

### Fictional support structures — extraction and husbandry

| # | Status | Structure | Purpose | Supports |
|---:|---|---|---|---|

### World consistency and asset production gates

1. Keep OriginFall's established lore and technology chronology authoritative. Introduce these only as optional fictional resources/species where the canon and biome rules allow them; do not imply supernatural infinite power, free energy or invulnerable materials.
2. Fictional materials are **resource/material definitions**, not automatically separate Blender meshes. Ore veins, refined ingots and products may need distinct visuals only if seen in world. Animals require separate rigged species meshes where visually distinct; support buildings are separate assets.
3. Species must have reproduction, predation, mortality, disease, welfare, feeding, domestication feasibility and population caps; not every species can be ridden, harvested or domesticated.
4. Machines must consume input stock and energy, produce output/waste, wear down and require maintenance. Tools must have work actions, durability, tier and material recipes. Prevent circular dependency unlocks.
5. Verify each proposed primary against `completed assets.md`, all older creation queues and source geometry before creating. Existing checked primary assets stay reusable; never mark this queue complete without Blender source, Android GLB, LOD, collision and QA.
6. Mobile art scope: exterior-only assets, independently addressable species/objects, reusable atlases, LODs and low-cost animation for Android 7 / 3 GB baseline. No invented gameplay integration claims.

### Planning counts after this addition

- Previously active named planning entries: **713** (233 other asset concepts + 300 foods + 180 food support concepts).
- New original-fiction creation-review concepts: **100**.
- **Current named planning entries: 813.** These mix recipes, material definitions and potential 3D asset concepts, and may overlap.
- Original approved category allocation: **1,170 slots**, separately tracked; **combined slots plus entries: 1983**. This is **not a unique missing Blender model count**.
- Checked completed primary visuals at review: **2,483**; no completion status changed.


### Food catalog reduction audit — 27 December 2026

Removed **200 non-Indian food definitions** from the active food catalog at user request; retained **all 125 Indian foods** and **175 other-world foods**, for exactly **300 food definitions**. The first 200 non-Indian entries in the prior 500-item regional ordering were removed; the remaining food rows were renumbered 1–300. No Indian dishes, supporting crops, seeds, shops, machinery or farms were deleted. The removed recipes were planning entries, not completed 3D models.

**Updated totals:** 233 earlier active concepts + 300 foods + 180 food-support concepts + 100 fictional concepts = **813 named planning entries**, plus 1,170 original approved category allocation slots = **1,983 combined slots and entries** (not a deduplicated missing-model count).


## Silk, natural fibres and textile economy — additional creation-review concepts

**Added 93 individually named material, crop, machine, product and shop concepts** to complete fibre-to-clothing and fibre-to-industry production chains. **Important completed-asset audit:** `completed assets.md` already checks silk/cotton/flax/hemp/jute/wool/ramie/nettle/bamboo/synthetic **preparation houses, spinning workshops, weaving halls, dyeing houses and finishing works** (e.g. `BLD-000405`, `BLD-000415`, `BLD-000425`, `BLD-000435`, `BLD-000445`). Reuse these existing buildings; do not recreate their exterior shells. Also reuse `BLD-000097` Wool Washing Station, `BLD-000098` Wool Carding Workshop, `BLD-000099` Spinning Hut, `BLD-000111` Fibre Retting Station, `BLD-000112` Flax Breaking Workshop, `BLD-000113` Hemp Fiber Workshop, `BLD-000114` Cotton Ginning Workshop and `BLD-000117` Dye Extraction Workshop. This queue focuses on **distinct missing inputs, livestock/crops, equipment, product definitions and retail interactions**. Not all entries require a unique Blender model.

| # | Status | Group | Proposed item | Gameplay function |
|---:|---|---|---|---|

### Required production chains

- **Mulberry silk:** mulberry nursery/plantation → leaves → silkworm eggs/larvae and rearing → cocoons → grading/reeling/degumming → silk yarn → **reuse existing silk spinning/weaving/dyeing/finishing buildings** → garments/sarees/scarves → tailor/textile merchant → trade and recycling.
- **Tussar/eri/muga silk:** suitable host plants and distinct silkworm lifecycle → cocoons → appropriate reeling or spinning → yarn → textiles. Respect different processing methods and host habitats.
- **Cotton:** seed → field → picking → ginning → lint → carding/spinning → fabric → garments and medical cotton. Cottonseed can feed oil production; track byproducts.
- **Flax/jute/hemp/ramie/nettle:** seed → field → harvest → retting/decortication → fibre → spinning → weaving/rope/sacks → shop/industry.
- **Coir/sisal/abaca/banana/pineapple:** plantation → husk/leaf/stem byproducts → fibre extraction → rope/mats/specialty textiles and packaging.
- **Wool/cashmere/mohair/alpaca/yak:** animal feeding, care and seasonal shearing/combing → cleaning/carding → spinning → weaving/knitting → clothing, blankets and trade.
- **Synthetic and recycled fibres:** petrochemical or recycled polymer stock → extrusion/spinning → textile production → repair/recycling, with energy, pollution and waste treatment.

### Acceptance and gameplay rules

1. A fibre resource, crop, tool, loom, animal, factory, fabric roll and clothing item are distinct *game entities*, but not necessarily distinct primary Blender meshes. Assign canonical IDs only after deduplication.
2. Reuse all checked textile processing buildings listed above. Do not count a silkworm rearing rack as a completed silk factory, or an existing silk preparation building as proof of silkworm/cocoon animal models.
3. Track season, climate, water, land, labor, feed, animal welfare, crop pests, production yield, machine maintenance, dyes, wastewater, quality grades, prices and trade demand.
4. Distinguish genuine silk, bast fibres, leaf fibres, animal hair, regenerated cellulosic fibres and petroleum-derived synthetics; do not treat every fibre as interchangeable.
5. Android 7 / 3GB baseline: exterior-first, low-poly standalone tools where needed, reusable inventory icons and product props, shared texture atlases and instanced crops. No interior art without separate authorization.

### Planning count update

- Previous active named planning entries: **813** (233 earlier concepts + 300 foods + 180 food support + 100 fictional).
- New fibre/textile concepts: **93**.
- **New active named planning entries: 906.** These are not all unique missing 3D models.
- Original approved category allocations: **1,170 slots**; combined slots and named planning entries: **2076** (not a verified unique mesh count).
- Completed checked primary visuals: **2,483** at audit; none newly marked complete.


## Poultry and farm birds — chickens, hens, turkeys, ducks, geese and related supply chains

**Added 94 named creation-review concepts** spanning species/life stages, eggs/feed/products, distinct housing, husbandry tools, food shops and distribution. **Audit first:** `completed assets.md` already checks `BLD-000056` Poultry Coop, `BLD-000555` Chicken Breeding Shelter, `BLD-000556` Duck Breeding Shelter, `BLD-000565` Chicken Feed Preparation House, `BLD-000566` Duck Feed Preparation House, `BLD-000575` Chicken Animal Housing Facility, `BLD-000576` Duck Animal Housing Facility, `BLD-000585/586` veterinary stations, `BLD-000595/596` product collection houses, `BLD-000356` Poultry Processing Shelter and `FOD-000053` Egg washing and grading station. **Reuse these, do not recreate them.** Chicken and duck primary species were already proposed in earlier new-asset sections: entries below add explicit hen/rooster/chick and female/drake/duckling *life-stage or appearance variants*; do not count variants as separate species unless unique meshes are required.

| # | Status | Category | Proposed item | Usage |
|---:|---|---|---|---|

### Poultry production and husbandry chains

- **Chicken:** breeding flock (hen + rooster) → fertile eggs → incubation → chicks → rearing → laying hens / meat birds → eggs, poultry meat, feathers and treated manure → packing, transport, food shops and recipes.
- **Turkey:** breeding turkeys → fertile eggs → poults → pasture/rearing → turkey eggs/meat/feathers → butcher, deli and retail. Turkey housing must allow larger body size and suitable welfare.
- **Duck and goose:** breeding and pond access → eggs/ducklings/goslings → rearing → eggs/meat/down → food shops, feather products and trade; water hygiene and seasonal feeding are required.
- **Quail, guinea fowl, pigeons, peafowl, ostrich and emu:** species-specific feed, egg production, enclosure size, disease, climate, breeding and ecology; not all species are suited to the same production method.
- **Crops and machinery dependencies:** grain/maize/soy crops → feed milling → poultry feeding → eggs/meat → cold-chain storage, sanitation, packing, transport and food retail. Poultry manure → compost → crop soil improvement.

### Implementation and art rules

1. Poultry models must distinguish species from sex, breed and age variants. Use rig/animation/material sharing where possible; never mark chicken and hen as two biological species.
2. For every bird, track lifespan, eggs, fertility, incubation, sex, juvenile growth, flock behavior, diet, stress, illness, mortality, manure, predator risk, welfare and local ecology.
3. Existing checked buildings and egg washing station are reusable; new egg grading *equipment* must be a distinct justified prop, not a duplicate facility. Do not double-count earlier `Domestic chicken primary animal model`, `Poultry coop with nesting boxes`, `Duck shelter and pond access`, `Goose shelter and grazing enclosure` or `Poultry egg collection and grading equipment` concepts.
4. Art assets remain exterior-first and Android optimized: one rigged primary per genuinely distinct species, low-cost LODs, instanced flock agents and shared animation cycles; juvenile/sex variants may reuse rigs.
5. Eggs, meat, feed, manure and feathers are resource/inventory entries; only create separate Blender meshes where visible world interaction needs them. No newly added entry is checked complete.

### Planning totals after poultry expansion

- Previously named planning entries: **906**.
- Added poultry creation-review concepts: **94** (includes potential overlaps/variants needing deduplication).
- **New named planning entries: 1000.**
- Original approved category allocation: **1,170 slots**; combined slots and entries: **2170**. Neither number is a verified unique missing 3D-model count.
- Checked completed primary visuals at audit: **2,483**; unchanged.


## Boots, shoes, clothing and wearable equipment — expanded creation-review catalog

**Added 125 individually named footwear, apparel, components, machinery and retail concepts.** The original approved `Footwear | 20` allocation is an earlier target category, **not proof that any of these 40 footwear entries are newly approved unique meshes**. Existing checked leather buildings (`BLD-000091` Hide Scraping Shelter, `BLD-000092` Hide Curing Shed, `BLD-000093` Primitive Tannery, `BLD-000094` Vegetable Tannery, `BLD-000095` Leatherworking Workshop) and `PLT-000165` Rubber tree must be reused. Earlier silk/cotton/wool textile facilities also remain reusable. No footwear model was confirmed checked in the completed tracker by this text-level audit.

| # | Status | Category | Proposed asset or resource | Usage |
|---:|---|---|---|---|

### Full production and repair chains

- **Leather boots:** animal husbandry → hides → checked curing/tannery/leatherworking buildings → leather cutting → upper stitching → sole shaping/attachment → boot fitting → cobbler/retail → wear and repair → recycling.
- **Rubber boots:** rubber tree plantation → latex tapping → rubber processing/vulcanization → waterproof sole/upper forming → assembly → retail and repair. Track water, energy and industrial byproducts.
- **Canvas/silk/wool footwear and clothing:** fibre crops or animal fibre → existing spinning/weaving/dyeing buildings → textile roll → cutting/stitching/knitting → products → shop → reuse and recycling.
- **Safety boots:** leather/textile/rubber + metal toe caps + protective materials → quality tests → workwear supply → reduced injury risk only where equipment is maintained and correctly worn.

### Gameplay and mobile-art rules

1. Wearables require clothing slots, fit/body size, weather protection, comfort, durability, repair, crafting ingredients, technology era and culturally appropriate availability. Avoid treating decorative clothing as invulnerable armor.
2. Footwear models should be attachable left/right paired meshes or modular wearable variants compatible with NPC rigs; use shared geometry, recolors and material atlases to avoid 40 unnecessarily separate high-poly models.
3. Resources, stores, tools and wearable designs are separate planning entities; not every row requires its own primary Blender asset. Preserve exterior-only building art and Android 7 / 3GB constraints.
4. Compare against the completed tracker, original clothing/footwear allocations and earlier textile/food/fictional queues before authorizing new mesh creation; no automatic `✅`.

### Planning counts after footwear expansion

- Previously named planning entries: **1,000**.
- Added footwear/apparel concepts: **125**.
- **New named planning entries: 1125.**
- Original category allocation: **1,170 slots**; combined slots and entries: **2295** (not unique missing 3D models).
- Completed checked primary visuals: **2,483**, unchanged.


## Verified and reconciled from the active queue — 27 December 2026

Each row below is removed from the pending queue and retained here as a checked record. Reuse does not increment the primary count. Terrain visual art only; game systems remain pending.

| Status | Original requested concept | Primary ID | Evidence |
|---|---|---|---|
| ✅ | Watershed outlet and stream junction | TRN-000001 | [Terrain visual QA](docs/assets/priority_terrain_status.md) |
| ✅ | Coastal tidal inlet | TRN-000002 | [Terrain visual QA](docs/assets/priority_terrain_status.md) |
| ✅ | Terraced hillside field | TRN-000003 | [Terrain visual QA](docs/assets/priority_terrain_status.md) |
| ✅ Reuse | Floodplain embankment segment | WTR-000047 | [Existing earth embankment art](docs/assets/water_status.md); flood protection simulation pending | 

Latest checked primary inventory after this batch: **2,486**; older planning counts above are historical.


## Verified active-queue batch — Priority transport equipment 001

| Status | Requested asset | Primary ID | Evidence |
|---|---|---|---|
| ✅ | Horse collar, bridle, reins and draft traces | PTE-000001 | [Priority transport equipment 001](docs/assets/priority_transport_status_001.md) |
| ✅ | Ox yoke, neck padding and hitch fittings | PTE-000002 | [Priority transport equipment 001](docs/assets/priority_transport_status_001.md) |
| ✅ | Donkey/mule cart harness and load straps | PTE-000003 | [Priority transport equipment 001](docs/assets/priority_transport_status_001.md) |
| ✅ | Camel draft harness and cargo lashings | PTE-000004 | [Priority transport equipment 001](docs/assets/priority_transport_status_001.md) |
| ✅ | Cart wheel repair kit and spare wheel | PTE-000005 | [Priority transport equipment 001](docs/assets/priority_transport_status_001.md) |
| ✅ | Cart brake and wheel chock set | PTE-000006 | [Priority transport equipment 001](docs/assets/priority_transport_status_001.md) |
| ✅ | Rural cart route milestone and road sign | PTE-000007 | [Priority transport equipment 001](docs/assets/priority_transport_status_001.md) |
| ✅ | Farm manure collection cart attachment | PTE-000008 | [Priority transport equipment 001](docs/assets/priority_transport_status_001.md) |
| ✅ | Timber logging cart attachment | PTE-000009 | [Priority transport equipment 001](docs/assets/priority_transport_status_001.md) |
| ✅ | Horse/mule animal trailer loading gate | PTE-000011 | [Priority transport equipment 001](docs/assets/priority_transport_status_001.md) |
| ✅ | Cart loading ramp and cargo scale | PTE-000012 | [Priority transport equipment 001](docs/assets/priority_transport_status_001.md) |
| ✅ Reuse | Animal-drawn plough hitch and beam | VEH-000075 | [Existing animal-drawn ard plow](docs/assets/vehicle_status.md); standalone rig fit pending. |
| ✅ Reuse | Animal-drawn passenger carriage | VEH-000022 | [Existing passenger carriage](docs/assets/vehicle_status.md). |
| ✅ Reuse | Wheelwright and cart axle workshop | BLD-000156 | [Existing Cart and Wagon Workshop](docs/assets/asset_status.md); production integration pending. |
| ✅ Reuse | Roadside cart repair and recovery station | BLD-000773 | [Existing Cart Maintenance Workshop](docs/assets/asset_status.md); roadside placement and recovery pending. |

Latest checked primary count: **2497**. These checked rows are no longer in the pending queue. Older planning counts above are historical.


## Verified active-queue batch — Priority commercial buildings 001

| Status | Requested asset | Primary ID | Evidence |
|---|---|---|---|
| ✅ | Indian thali restaurant exterior | PBL-000001 | [Priority commercial buildings 001](docs/assets/priority_commercial_status_001.md) |
| ✅ | South Indian tiffin shop | PBL-000002 | [Priority commercial buildings 001](docs/assets/priority_commercial_status_001.md) |
| ✅ | Samosa and kachori shop | PBL-000003 | [Priority commercial buildings 001](docs/assets/priority_commercial_status_001.md) |
| ✅ | Biryani kitchen and takeaway | PBL-000004 | [Priority commercial buildings 001](docs/assets/priority_commercial_status_001.md) |
| ✅ | Sweet and mithai shop | PBL-000005 | [Priority commercial buildings 001](docs/assets/priority_commercial_status_001.md) |
| ✅ | Tea and chai stall | PBL-000006 | [Priority commercial buildings 001](docs/assets/priority_commercial_status_001.md) |
| ✅ | Fresh sugarcane juice stall | PBL-000007 | [Priority commercial buildings 001](docs/assets/priority_commercial_status_001.md) |
| ✅ | Fruit and vegetable greengrocer | PBL-000008 | [Priority commercial buildings 001](docs/assets/priority_commercial_status_001.md) |
| ✅ | Rice and grain merchant shop | PBL-000009 | [Priority commercial buildings 001](docs/assets/priority_commercial_status_001.md) |
| ✅ | Spice and dry goods shop | PBL-000010 | [Priority commercial buildings 001](docs/assets/priority_commercial_status_001.md) |
| ✅ | Dairy and milk booth | PBL-000011 | [Priority commercial buildings 001](docs/assets/priority_commercial_status_001.md) |
| ✅ | Ice cream shop | PBL-000012 | [Priority commercial buildings 001](docs/assets/priority_commercial_status_001.md) |
| ✅ Reuse | Grain and flour merchant shop | PBL-000009 | grain warehouse shop with loading door and visible protected sack supply; same grain merchant use |
| ✅ Reuse | Street chaat stall | FOD-000094 | prior completed generic street-food stall primary can host distinct recipes; do not claim cuisine-specific visual |

Latest checked primary count: **2509**. These checked rows are no longer in the pending queue. Older planning counts above are historical.


## Verified active-queue batch — Priority geology and mineral resources 001

| Status | Requested asset | Primary ID | Evidence |
|---|---|---|---|
| ✅ | Geological survey outcrop | PRS-000001 | [Priority geology and mineral resources 001](docs/assets/priority_resources_status.md) |
| ✅ | Coal seam outcrop | PRS-000002 | [Priority geology and mineral resources 001](docs/assets/priority_resources_status.md) |
| ✅ | Gold-bearing quartz vein outcrop | PRS-000003 | [Priority geology and mineral resources 001](docs/assets/priority_resources_status.md) |
| ✅ | Diamond-bearing kimberlite outcrop | PRS-000004 | [Priority geology and mineral resources 001](docs/assets/priority_resources_status.md) |
| ✅ | Aetherite | PRS-000005 | [Priority geology and mineral resources 001](docs/assets/priority_resources_status.md) |
| ✅ | Lumicopper | PRS-000006 | [Priority geology and mineral resources 001](docs/assets/priority_resources_status.md) |
| ✅ | Cryosteel ore | PRS-000007 | [Priority geology and mineral resources 001](docs/assets/priority_resources_status.md) |
| ✅ | Verdantite | PRS-000008 | [Priority geology and mineral resources 001](docs/assets/priority_resources_status.md) |
| ✅ | Stormsilver | PRS-000009 | [Priority geology and mineral resources 001](docs/assets/priority_resources_status.md) |
| ✅ | Duskium | PRS-000010 | [Priority geology and mineral resources 001](docs/assets/priority_resources_status.md) |
| ✅ | Tidelith | PRS-000011 | [Priority geology and mineral resources 001](docs/assets/priority_resources_status.md) |
| ✅ | Mistquartz | PRS-000012 | [Priority geology and mineral resources 001](docs/assets/priority_resources_status.md) |
| ✅ | Embernickel | PRS-000013 | [Priority geology and mineral resources 001](docs/assets/priority_resources_status.md) |
| ✅ | Rootgold | PRS-000014 | [Priority geology and mineral resources 001](docs/assets/priority_resources_status.md) |
| ✅ | Echozinc | PRS-000015 | [Priority geology and mineral resources 001](docs/assets/priority_resources_status.md) |
| ✅ | Bastionium | PRS-000016 | [Priority geology and mineral resources 001](docs/assets/priority_resources_status.md) |
| ✅ | Fluxstone | PRS-000017 | [Priority geology and mineral resources 001](docs/assets/priority_resources_status.md) |
| ✅ | Glowphosphate | PRS-000018 | [Priority geology and mineral resources 001](docs/assets/priority_resources_status.md) |
| ✅ | Morrowite | PRS-000019 | [Priority geology and mineral resources 001](docs/assets/priority_resources_status.md) |

Latest checked primary count: **2528**. These checked rows are no longer in the pending queue. Older planning counts above are historical.


## Verified active-queue batch — Priority footwear 001

| Status | Requested asset | Primary ID | Evidence |
|---|---|---|---|
| ✅ | Barefoot wrap and footcloth | WEA-000001 | [Priority footwear 001](docs/assets/priority_wearables_status_001.md) |
| ✅ | Woven grass sandals | WEA-000002 | [Priority footwear 001](docs/assets/priority_wearables_status_001.md) |
| ✅ | Bark sandals | WEA-000003 | [Priority footwear 001](docs/assets/priority_wearables_status_001.md) |
| ✅ | Leather thong sandals | WEA-000004 | [Priority footwear 001](docs/assets/priority_wearables_status_001.md) |
| ✅ | Wooden clogs | WEA-000005 | [Priority footwear 001](docs/assets/priority_wearables_status_001.md) |
| ✅ | Leather moccasins | WEA-000006 | [Priority footwear 001](docs/assets/priority_wearables_status_001.md) |
| ✅ | Leather ankle boots | WEA-000007 | [Priority footwear 001](docs/assets/priority_wearables_status_001.md) |
| ✅ | Leather knee-high boots | WEA-000008 | [Priority footwear 001](docs/assets/priority_wearables_status_001.md) |
| ✅ | Fur-lined winter boots | WEA-000009 | [Priority footwear 001](docs/assets/priority_wearables_status_001.md) |
| ✅ | Sheepskin snow boots | WEA-000010 | [Priority footwear 001](docs/assets/priority_wearables_status_001.md) |

Latest checked primary count: **2538**. These checked rows are no longer in the pending queue. Older planning counts above are historical.


## Verified active-queue batch — Priority planting stocks 002

| Status | Requested asset | Primary ID | Evidence |
|---|---|---|---|
| ✅ | Sugarcane seed-sett planting material | PRS-000020 | [Priority planting stocks 002](docs/assets/priority_resources_status_002.md) |
| ✅ | Rice paddy seed stock | PRS-000021 | [Priority planting stocks 002](docs/assets/priority_resources_status_002.md) |
| ✅ | Wheat seed stock | PRS-000022 | [Priority planting stocks 002](docs/assets/priority_resources_status_002.md) |
| ✅ | Maize seed stock | PRS-000023 | [Priority planting stocks 002](docs/assets/priority_resources_status_002.md) |
| ✅ | Millet seed stock | PRS-000024 | [Priority planting stocks 002](docs/assets/priority_resources_status_002.md) |
| ✅ | Sorghum seed stock | PRS-000025 | [Priority planting stocks 002](docs/assets/priority_resources_status_002.md) |
| ✅ | Chickpea seed stock | PRS-000026 | [Priority planting stocks 002](docs/assets/priority_resources_status_002.md) |
| ✅ | Lentil seed stock | PRS-000027 | [Priority planting stocks 002](docs/assets/priority_resources_status_002.md) |
| ✅ | Soybean seed stock | PRS-000028 | [Priority planting stocks 002](docs/assets/priority_resources_status_002.md) |
| ✅ | Mustard seed stock | PRS-000029 | [Priority planting stocks 002](docs/assets/priority_resources_status_002.md) |
| ✅ | Sesame seed stock | PRS-000030 | [Priority planting stocks 002](docs/assets/priority_resources_status_002.md) |
| ✅ | Groundnut seed stock | PRS-000031 | [Priority planting stocks 002](docs/assets/priority_resources_status_002.md) |
| ✅ | Sunflower seed stock | PRS-000032 | [Priority planting stocks 002](docs/assets/priority_resources_status_002.md) |
| ✅ | Potato seed tubers | PRS-000033 | [Priority planting stocks 002](docs/assets/priority_resources_status_002.md) |
| ✅ | Sweet potato slips | PRS-000034 | [Priority planting stocks 002](docs/assets/priority_resources_status_002.md) |
| ✅ | Onion seed stock | PRS-000035 | [Priority planting stocks 002](docs/assets/priority_resources_status_002.md) |
| ✅ | Garlic cloves planting stock | PRS-000036 | [Priority planting stocks 002](docs/assets/priority_resources_status_002.md) |
| ✅ | Tomato seed stock | PRS-000037 | [Priority planting stocks 002](docs/assets/priority_resources_status_002.md) |
| ✅ | Okra seed stock | PRS-000038 | [Priority planting stocks 002](docs/assets/priority_resources_status_002.md) |
| ✅ | Carrot seed stock | PRS-000039 | [Priority planting stocks 002](docs/assets/priority_resources_status_002.md) |
| ✅ | Spinach seed stock | PRS-000040 | [Priority planting stocks 002](docs/assets/priority_resources_status_002.md) |
| ✅ | Coriander seed stock | PRS-000041 | [Priority planting stocks 002](docs/assets/priority_resources_status_002.md) |
| ✅ | Cumin seed stock | PRS-000042 | [Priority planting stocks 002](docs/assets/priority_resources_status_002.md) |
| ✅ | Turmeric rhizome stock | PRS-000043 | [Priority planting stocks 002](docs/assets/priority_resources_status_002.md) |
| ✅ | Ginger rhizome stock | PRS-000044 | [Priority planting stocks 002](docs/assets/priority_resources_status_002.md) |
| ✅ | Banana planting suckers | PRS-000045 | [Priority planting stocks 002](docs/assets/priority_resources_status_002.md) |
| ✅ | Grape cuttings | PRS-000046 | [Priority planting stocks 002](docs/assets/priority_resources_status_002.md) |
| ✅ | Sugar beet seed stock | PRS-000047 | [Priority planting stocks 002](docs/assets/priority_resources_status_002.md) |
| ✅ Reuse | Sugarcane field crop | PLT-000135 | Verified flora_status.md source species with seedling state; use named existing mesh in field/seedling role, not a new primary. |
| ✅ Reuse | Chili pepper seed stock | PRS-000037 | Shared visually equivalent planting seed stock representation at gameplay camera scale; distinct crop IDs/seed stats remain separate, no duplicate primary counted. |
| ✅ Reuse | Eggplant seed stock | PRS-000037 | Shared visually equivalent planting seed stock representation at gameplay camera scale; distinct crop IDs/seed stats remain separate, no duplicate primary counted. |
| ✅ Reuse | Cabbage seed stock | PRS-000029 | Shared visually equivalent planting seed stock representation at gameplay camera scale; distinct crop IDs/seed stats remain separate, no duplicate primary counted. |
| ✅ Reuse | Cauliflower seed stock | PRS-000029 | Shared visually equivalent planting seed stock representation at gameplay camera scale; distinct crop IDs/seed stats remain separate, no duplicate primary counted. |
| ✅ Reuse | Coconut seedlings | PLT-000035 | Verified flora_status.md source species with seedling state; use named existing mesh in field/seedling role, not a new primary. |
| ✅ Reuse | Mango saplings | PLT-000130 | Verified flora_status.md source species with seedling state; use named existing mesh in field/seedling role, not a new primary. |
| ✅ Reuse | Tea planting stock | PLT-000134 | Verified flora_status.md source species with seedling state; use named existing mesh in field/seedling role, not a new primary. |
| ✅ Reuse | Coffee seedlings | PLT-000133 | Verified flora_status.md source species with seedling state; use named existing mesh in field/seedling role, not a new primary. |
| ✅ Reuse | Cocoa seedlings | PLT-000132 | Verified flora_status.md source species with seedling state; use named existing mesh in field/seedling role, not a new primary. |
| ✅ Reuse | Olive seedlings | PLT-000122 | Verified flora_status.md source species with seedling state; use named existing mesh in field/seedling role, not a new primary. |

Latest checked primary count: **2566**. These checked rows are no longer in the pending queue. Older planning counts above are historical.


## Verified active-queue batch — Priority industrial buildings 002

| Status | Requested asset | Primary ID | Evidence |
|---|---|---|---|
| ✅ | Jaggery boiling and moulding workshop | PBL-000013 | [Priority industrial buildings 002](docs/assets/priority_commercial_status_002.md) |
| ✅ | Sugar mill factory exterior | PBL-000014 | [Priority industrial buildings 002](docs/assets/priority_commercial_status_002.md) |
| ✅ | Sugar refinery exterior | PBL-000015 | [Priority industrial buildings 002](docs/assets/priority_commercial_status_002.md) |
| ✅ | Ethanol distillery exterior | PBL-000016 | [Priority industrial buildings 002](docs/assets/priority_commercial_status_002.md) |
| ✅ | Sugarcane residue composting yard | PBL-000017 | [Priority industrial buildings 002](docs/assets/priority_commercial_status_002.md) |
| ✅ | Spice grinding and packing workshop | PBL-000018 | [Priority industrial buildings 002](docs/assets/priority_commercial_status_002.md) |
| ✅ | Fruit juice extraction and bottling plant | PBL-000019 | [Priority industrial buildings 002](docs/assets/priority_commercial_status_002.md) |
| ✅ | Fruit jam and preserves workshop | PBL-000020 | [Priority industrial buildings 002](docs/assets/priority_commercial_status_002.md) |
| ✅ | Vegetable dehydration plant | PBL-000021 | [Priority industrial buildings 002](docs/assets/priority_commercial_status_002.md) |
| ✅ | Potato chips processing factory | PBL-000022 | [Priority industrial buildings 002](docs/assets/priority_commercial_status_002.md) |
| ✅ | Noodle and pasta processing factory | PBL-000023 | [Priority industrial buildings 002](docs/assets/priority_commercial_status_002.md) |
| ✅ | Dairy pasteurization and bottling plant | PBL-000024 | [Priority industrial buildings 002](docs/assets/priority_commercial_status_002.md) |
| ✅ | Cheese and yogurt production house | PBL-000025 | [Priority industrial buildings 002](docs/assets/priority_commercial_status_002.md) |
| ✅ | Meat cold processing and packing plant | PBL-000026 | [Priority industrial buildings 002](docs/assets/priority_commercial_status_002.md) |
| ✅ | Fish cleaning and freezing plant | PBL-000027 | [Priority industrial buildings 002](docs/assets/priority_commercial_status_002.md) |
| ✅ | Tea leaf drying and grading factory | PBL-000028 | [Priority industrial buildings 002](docs/assets/priority_commercial_status_002.md) |
| ✅ | Coffee roasting and grinding plant | PBL-000029 | [Priority industrial buildings 002](docs/assets/priority_commercial_status_002.md) |
| ✅ | Cocoa bean roasting and chocolate factory | PBL-000030 | [Priority industrial buildings 002](docs/assets/priority_commercial_status_002.md) |
| ✅ | Fermentation and pickle production house | PBL-000031 | [Priority industrial buildings 002](docs/assets/priority_commercial_status_002.md) |
| ✅ | Food quality testing laboratory exterior | PBL-000032 | [Priority industrial buildings 002](docs/assets/priority_commercial_status_002.md) |
| ✅ | Food packaging and labelling factory | PBL-000033 | [Priority industrial buildings 002](docs/assets/priority_commercial_status_002.md) |
| ✅ | Cold-chain distribution warehouse | PBL-000034 | [Priority industrial buildings 002](docs/assets/priority_commercial_status_002.md) |
| ✅ | Seed bank exterior facility | PBL-000035 | [Priority industrial buildings 002](docs/assets/priority_commercial_status_002.md) |
| ✅ | Industrial footwear factory exterior | PBL-000036 | [Priority industrial buildings 002](docs/assets/priority_commercial_status_002.md) |
| ✅ | Rubber processing factory exterior | PBL-000037 | [Priority industrial buildings 002](docs/assets/priority_commercial_status_002.md) |
| ✅ | Textile and leather recycling depot | PBL-000038 | [Priority industrial buildings 002](docs/assets/priority_commercial_status_002.md) |
| ✅ Reuse | Rural maternity and birth care clinic exterior | BLD-000817 | existing completed Maternal Care Treatment Clinic same clinic exterior role; no new primary |
| ✅ Reuse | Public records and archive building | BLD-001111 | existing completed Village Records Hall covers records and archive building art; choose town/city hall if larger |
| ✅ Reuse | Experimental forge and materials testing yard | BLD-000915 | existing Metallurgy Experimental Workshop matches base art; outdoor testing equipment can be separate alts rather than duplicate exterior |

Latest checked primary count: **2592**. These checked rows are no longer in the pending queue. Older planning counts above are historical.


## Verified active-queue batch — Priority footwear 002–004

| Status | Requested asset | Primary ID | Evidence |
|---|---|---|---|
| ✅ | Rainproof rubber boots | WEA-000011 | [Priority footwear 002–004](docs/assets/priority_wearables_status_002_004.md) |
| ✅ | Farm work boots | WEA-000012 | [Priority footwear 002–004](docs/assets/priority_wearables_status_002_004.md) |
| ✅ | Steel-toe safety boots | WEA-000013 | [Priority footwear 002–004](docs/assets/priority_wearables_status_002_004.md) |
| ✅ | Mining safety boots | WEA-000014 | [Priority footwear 002–004](docs/assets/priority_wearables_status_002_004.md) |
| ✅ | Fire-resistant forge boots | WEA-000015 | [Priority footwear 002–004](docs/assets/priority_wearables_status_002_004.md) |
| ✅ | Non-slip kitchen shoes | WEA-000016 | [Priority footwear 002–004](docs/assets/priority_wearables_status_002_004.md) |
| ✅ | Medical work clogs | WEA-000017 | [Priority footwear 002–004](docs/assets/priority_wearables_status_002_004.md) |
| ✅ | Riding boots | WEA-000018 | [Priority footwear 002–004](docs/assets/priority_wearables_status_002_004.md) |
| ✅ | Desert travel boots | WEA-000019 | [Priority footwear 002–004](docs/assets/priority_wearables_status_002_004.md) |
| ✅ | Mountain hiking boots | WEA-000020 | [Priority footwear 002–004](docs/assets/priority_wearables_status_002_004.md) |
| ✅ | Climbing approach shoes | WEA-000021 | [Priority footwear 002–004](docs/assets/priority_wearables_status_002_004.md) |
| ✅ | Military marching boots | WEA-000022 | [Priority footwear 002–004](docs/assets/priority_wearables_status_002_004.md) |
| ✅ | Urban leather dress shoes | WEA-000024 | [Priority footwear 002–004](docs/assets/priority_wearables_status_002_004.md) |
| ✅ | Canvas sneakers | WEA-000025 | [Priority footwear 002–004](docs/assets/priority_wearables_status_002_004.md) |
| ✅ | Running shoes | WEA-000026 | [Priority footwear 002–004](docs/assets/priority_wearables_status_002_004.md) |
| ✅ | Sports cleats | WEA-000027 | [Priority footwear 002–004](docs/assets/priority_wearables_status_002_004.md) |
| ✅ | Dance slippers | WEA-000028 | [Priority footwear 002–004](docs/assets/priority_wearables_status_002_004.md) |
| ✅ | Children's shoes | WEA-000029 | [Priority footwear 002–004](docs/assets/priority_wearables_status_002_004.md) |
| ✅ | Infant soft booties | WEA-000030 | [Priority footwear 002–004](docs/assets/priority_wearables_status_002_004.md) |
| ✅ | Ceremonial embroidered jutti | WEA-000031 | [Priority footwear 002–004](docs/assets/priority_wearables_status_002_004.md) |
| ✅ | Kolhapuri leather chappals | WEA-000032 | [Priority footwear 002–004](docs/assets/priority_wearables_status_002_004.md) |
| ✅ | Peshawari sandals | WEA-000033 | [Priority footwear 002–004](docs/assets/priority_wearables_status_002_004.md) |
| ✅ | Rubber flip-flops | WEA-000034 | [Priority footwear 002–004](docs/assets/priority_wearables_status_002_004.md) |
| ✅ | Fishing wading boots | WEA-000035 | [Priority footwear 002–004](docs/assets/priority_wearables_status_002_004.md) |
| ✅ | Insulated electrician boots | WEA-000036 | [Priority footwear 002–004](docs/assets/priority_wearables_status_002_004.md) |
| ✅ | Hazardous-weather rescue boots | WEA-000038 | [Priority footwear 002–004](docs/assets/priority_wearables_status_002_004.md) |
| ✅ | Astronaut-style pressure boots | WEA-000039 | [Priority footwear 002–004](docs/assets/priority_wearables_status_002_004.md) |
| ✅ | Fictional Aetherite light-load boots | WEA-000040 | [Priority footwear 002–004](docs/assets/priority_wearables_status_002_004.md) |

Latest checked primary count: **2620**. These checked rows are no longer in the pending queue. Older planning counts above are historical.


## Verified active-queue batch — Priority machinery 001–004

| Status | Requested asset | Primary ID | Evidence |
|---|---|---|---|
| ✅ | Silk cocoon sorting tray | PMC-000031 | [Priority machinery 001–004](docs/assets/priority_machinery_status_001_004.md) |
| ✅ | Silk reeling basin and reel | PMC-000032 | [Priority machinery 001–004](docs/assets/priority_machinery_status_001_004.md) |
| ✅ | Silk degumming and washing line | PMC-000033 | [Priority machinery 001–004](docs/assets/priority_machinery_status_001_004.md) |
| ✅ | Wild silk hand-spinning spindle | PMC-000034 | [Priority machinery 001–004](docs/assets/priority_machinery_status_001_004.md) |
| ✅ | Mulberry leaf chopping tool | PMC-000035 | [Priority machinery 001–004](docs/assets/priority_machinery_status_001_004.md) |
| ✅ | Silkworm rearing rack and tray | PMC-000036 | [Priority machinery 001–004](docs/assets/priority_machinery_status_001_004.md) |
| ✅ | Handloom shuttle and reed set | PMC-000037 | [Priority machinery 001–004](docs/assets/priority_machinery_status_001_004.md) |
| ✅ | Foot-powered treadle loom | PMC-000038 | [Priority machinery 001–004](docs/assets/priority_machinery_status_001_004.md) |
| ✅ | Spinning wheel and bobbin set | PMC-000039 | [Priority machinery 001–004](docs/assets/priority_machinery_status_001_004.md) |
| ✅ | Mechanical fibre carding machine | PMC-000040 | [Priority machinery 001–004](docs/assets/priority_machinery_status_001_004.md) |
| ✅ | Textile combing machine | PMC-000041 | [Priority machinery 001–004](docs/assets/priority_machinery_status_001_004.md) |
| ✅ | Cotton gin roller machine | PMC-000042 | [Priority machinery 001–004](docs/assets/priority_machinery_status_001_004.md) |
| ✅ | Jute fibre stripping tool | PMC-000043 | [Priority machinery 001–004](docs/assets/priority_machinery_status_001_004.md) |
| ✅ | Coir decorticator | PMC-000044 | [Priority machinery 001–004](docs/assets/priority_machinery_status_001_004.md) |
| ✅ | Sisal leaf decorticator | PMC-000045 | [Priority machinery 001–004](docs/assets/priority_machinery_status_001_004.md) |
| ✅ | Fibre retting tank module | PMC-000046 | [Priority machinery 001–004](docs/assets/priority_machinery_status_001_004.md) |
| ✅ | Yarn winding and warping frame | PMC-000047 | [Priority machinery 001–004](docs/assets/priority_machinery_status_001_004.md) |
| ✅ | Industrial power loom machine | PMC-000048 | [Priority machinery 001–004](docs/assets/priority_machinery_status_001_004.md) |
| ✅ | Circular knitting machine | PMC-000049 | [Priority machinery 001–004](docs/assets/priority_machinery_status_001_004.md) |
| ✅ | Textile dye dosing and mixing unit | PMC-000050 | [Priority machinery 001–004](docs/assets/priority_machinery_status_001_004.md) |
| ✅ | Fabric printing roller machine | PMC-000051 | [Priority machinery 001–004](docs/assets/priority_machinery_status_001_004.md) |
| ✅ | Fabric cutting table and cutter | PMC-000052 | [Priority machinery 001–004](docs/assets/priority_machinery_status_001_004.md) |
| ✅ | Industrial sewing machine | PMC-000053 | [Priority machinery 001–004](docs/assets/priority_machinery_status_001_004.md) |
| ✅ | Rope twisting and braiding machine | PMC-000054 | [Priority machinery 001–004](docs/assets/priority_machinery_status_001_004.md) |
| ✅ | Textile tensile testing rig | PMC-000055 | [Priority machinery 001–004](docs/assets/priority_machinery_status_001_004.md) |
| ✅ | Cobbler's wooden shoe last | PMC-000076 | [Priority machinery 001–004](docs/assets/priority_machinery_status_001_004.md) |
| ✅ | Leather cutting knife | PMC-000077 | [Priority machinery 001–004](docs/assets/priority_machinery_status_001_004.md) |
| ✅ | Shoe awl and stitching needle | PMC-000078 | [Priority machinery 001–004](docs/assets/priority_machinery_status_001_004.md) |
| ✅ | Sole stitching bench machine | PMC-000079 | [Priority machinery 001–004](docs/assets/priority_machinery_status_001_004.md) |
| ✅ | Leather skiving machine | PMC-000080 | [Priority machinery 001–004](docs/assets/priority_machinery_status_001_004.md) |
| ✅ | Footwear pattern cutting press | PMC-000081 | [Priority machinery 001–004](docs/assets/priority_machinery_status_001_004.md) |
| ✅ | Shoe upper sewing machine | PMC-000082 | [Priority machinery 001–004](docs/assets/priority_machinery_status_001_004.md) |
| ✅ | Sole bonding and pressing machine | PMC-000083 | [Priority machinery 001–004](docs/assets/priority_machinery_status_001_004.md) |
| ✅ | Rubber sole vulcanizing press | PMC-000084 | [Priority machinery 001–004](docs/assets/priority_machinery_status_001_004.md) |
| ✅ | Boot waterproof seam sealer | PMC-000085 | [Priority machinery 001–004](docs/assets/priority_machinery_status_001_004.md) |
| ✅ | Leather dyeing and finishing station equipment | PMC-000086 | [Priority machinery 001–004](docs/assets/priority_machinery_status_001_004.md) |
| ✅ | Shoe size measuring gauge | PMC-000087 | [Priority machinery 001–004](docs/assets/priority_machinery_status_001_004.md) |
| ✅ | Cobbler repair bench | PMC-000088 | [Priority machinery 001–004](docs/assets/priority_machinery_status_001_004.md) |
| ✅ | Boot drying rack | PMC-000089 | [Priority machinery 001–004](docs/assets/priority_machinery_status_001_004.md) |
| ✅ | Shoe cleaning and polishing stand | PMC-000090 | [Priority machinery 001–004](docs/assets/priority_machinery_status_001_004.md) |
| ✅ | Footwear quality flex-test machine | PMC-000091 | [Priority machinery 001–004](docs/assets/priority_machinery_status_001_004.md) |
| ✅ | Orthopedic insole shaping machine | PMC-000092 | [Priority machinery 001–004](docs/assets/priority_machinery_status_001_004.md) |
| ✅ | Protective boot impact tester | PMC-000093 | [Priority machinery 001–004](docs/assets/priority_machinery_status_001_004.md) |
| ✅ | Textile shoe knitting machine | PMC-000094 | [Priority machinery 001–004](docs/assets/priority_machinery_status_001_004.md) |
| ✅ | Footwear recycling shredder | PMC-000095 | [Priority machinery 001–004](docs/assets/priority_machinery_status_001_004.md) |
| ✅ | Poultry egg incubator cabinet | PMC-000056 | [Priority machinery 001–004](docs/assets/priority_machinery_status_001_004.md) |
| ✅ | Automatic egg turner rack | PMC-000057 | [Priority machinery 001–004](docs/assets/priority_machinery_status_001_004.md) |
| ✅ | Chick brooder heat lamp and guard | PMC-000058 | [Priority machinery 001–004](docs/assets/priority_machinery_status_001_004.md) |
| ✅ | Egg candling inspection lamp | PMC-000059 | [Priority machinery 001–004](docs/assets/priority_machinery_status_001_004.md) |
| ✅ | Automatic poultry feed hopper | PMC-000060 | [Priority machinery 001–004](docs/assets/priority_machinery_status_001_004.md) |
| ✅ | Poultry feed grinder and mixer | PMC-000061 | [Priority machinery 001–004](docs/assets/priority_machinery_status_001_004.md) |
| ✅ | Poultry water-line filter and pump | PMC-000062 | [Priority machinery 001–004](docs/assets/priority_machinery_status_001_004.md) |
| ✅ | Egg collection conveyor module | PMC-000063 | [Priority machinery 001–004](docs/assets/priority_machinery_status_001_004.md) |
| ✅ | Egg tray and carton packing machine | PMC-000065 | [Priority machinery 001–004](docs/assets/priority_machinery_status_001_004.md) |
| ✅ | Poultry manure belt and scraper | PMC-000066 | [Priority machinery 001–004](docs/assets/priority_machinery_status_001_004.md) |
| ✅ | Poultry house ventilation fan | PMC-000067 | [Priority machinery 001–004](docs/assets/priority_machinery_status_001_004.md) |
| ✅ | Poultry barn environmental controller | PMC-000068 | [Priority machinery 001–004](docs/assets/priority_machinery_status_001_004.md) |
| ✅ | Portable poultry weighing scale | PMC-000069 | [Priority machinery 001–004](docs/assets/priority_machinery_status_001_004.md) |
| ✅ | Poultry vaccination and examination kit | PMC-000070 | [Priority machinery 001–004](docs/assets/priority_machinery_status_001_004.md) |
| ✅ | Humane bird transport crate | PMC-000071 | [Priority machinery 001–004](docs/assets/priority_machinery_status_001_004.md) |
| ✅ | Poultry fencing hand tool set | PMC-000072 | [Priority machinery 001–004](docs/assets/priority_machinery_status_001_004.md) |
| ✅ | Feed scoop and measuring bucket | PMC-000073 | [Priority machinery 001–004](docs/assets/priority_machinery_status_001_004.md) |
| ✅ | Poultry nest box module | PMC-000074 | [Priority machinery 001–004](docs/assets/priority_machinery_status_001_004.md) |
| ✅ | Hand sickle and harvest knife | PMC-000001 | [Priority machinery 001–004](docs/assets/priority_machinery_status_001_004.md) |
| ✅ | Hoe and hand cultivator | PMC-000002 | [Priority machinery 001–004](docs/assets/priority_machinery_status_001_004.md) |
| ✅ | Seed dibbler and planting stick | PMC-000003 | [Priority machinery 001–004](docs/assets/priority_machinery_status_001_004.md) |
| ✅ | Manual seed drill | PMC-000004 | [Priority machinery 001–004](docs/assets/priority_machinery_status_001_004.md) |
| ✅ | Animal-drawn seed drill | PMC-000006 | [Priority machinery 001–004](docs/assets/priority_machinery_status_001_004.md) |
| ✅ | Hand-pushed produce trolley | PMC-000008 | [Priority machinery 001–004](docs/assets/priority_machinery_status_001_004.md) |
| ✅ | Mechanical sugarcane planter | PMC-000011 | [Priority machinery 001–004](docs/assets/priority_machinery_status_001_004.md) |
| ✅ | Sugarcane harvester | PMC-000012 | [Priority machinery 001–004](docs/assets/priority_machinery_status_001_004.md) |
| ✅ | Sugarcane loader and cane trailer | PMC-000013 | [Priority machinery 001–004](docs/assets/priority_machinery_status_001_004.md) |
| ✅ | Rice threshing machine | PMC-000018 | [Priority machinery 001–004](docs/assets/priority_machinery_status_001_004.md) |
| ✅ | Grain moisture meter | PMC-000020 | [Priority machinery 001–004](docs/assets/priority_machinery_status_001_004.md) |
| ✅ | Mechanical grain dryer | PMC-000021 | [Priority machinery 001–004](docs/assets/priority_machinery_status_001_004.md) |
| ✅ | Vegetable washing and grading line | PMC-000022 | [Priority machinery 001–004](docs/assets/priority_machinery_status_001_004.md) |
| ✅ | Potato harvester | PMC-000023 | [Priority machinery 001–004](docs/assets/priority_machinery_status_001_004.md) |
| ✅ | Bale press and hay baler | PMC-000024 | [Priority machinery 001–004](docs/assets/priority_machinery_status_001_004.md) |
| ✅ | Irrigation diesel/electric pump | PMC-000025 | [Priority machinery 001–004](docs/assets/priority_machinery_status_001_004.md) |
| ✅ | Solar irrigation pump | PMC-000026 | [Priority machinery 001–004](docs/assets/priority_machinery_status_001_004.md) |
| ✅ | Farm sprayer and safety kit | PMC-000027 | [Priority machinery 001–004](docs/assets/priority_machinery_status_001_004.md) |
| ✅ | Cold-storage refrigeration unit | PMC-000028 | [Priority machinery 001–004](docs/assets/priority_machinery_status_001_004.md) |
| ✅ | Food-grade conveyor and sorting belt | PMC-000029 | [Priority machinery 001–004](docs/assets/priority_machinery_status_001_004.md) |
| ✅ Reuse | Egg washing and sanitation accessory | FOD-000053 | Egg washing and grading station existing original asset; queue explicitly reuses egg wash facility. |
| ✅ Reuse | Egg grading inspection table | FOD-000053 | Egg washing and grading station existing original visual; grade inspection table reuse rather than duplicate. |
| ✅ Reuse | Animal-drawn plough beam | VEH-000075 | Animal-drawn ard plow existing original static plow including simple timber beam. |
| ✅ Reuse | Tractor seed drill attachment | VEH-000084 | Seed drill existing original implement with wheels and hopper; future attachment semantics pending. |
| ✅ Reuse | Combine harvester | VEH-000081 | Combine harvester existing original static shell, exact name. |
| ✅ Reuse | Rice transplanter | VEH-000083 | Rice transplanter existing original static shell, exact name. |
| ✅ Reuse | Grain winnower and separator | FOD-000018 | Winnowing station existing visual; separator operational simulation pending. |

Latest checked primary count: **2703**. These checked rows are no longer in the pending queue. Older planning counts above are historical.


## Verified active-queue batch — Priority apparel and components 005–009

| Status | Requested asset | Primary ID | Evidence |
|---|---|---|---|
| ✅ | Cotton socks | WEA-000041 | [Priority apparel and components 005–009](docs/assets/priority_wearables_status_005_009.md) |
| ✅ | Wool thermal socks | WEA-000042 | [Priority apparel and components 005–009](docs/assets/priority_wearables_status_005_009.md) |
| ✅ | Silk stockings | WEA-000043 | [Priority apparel and components 005–009](docs/assets/priority_wearables_status_005_009.md) |
| ✅ | Leather belt | WEA-000045 | [Priority apparel and components 005–009](docs/assets/priority_wearables_status_005_009.md) |
| ✅ | Canvas utility belt | WEA-000046 | [Priority apparel and components 005–009](docs/assets/priority_wearables_status_005_009.md) |
| ✅ | Leather work gloves | WEA-000047 | [Priority apparel and components 005–009](docs/assets/priority_wearables_status_005_009.md) |
| ✅ | Heat-resistant forge gloves | WEA-000048 | [Priority apparel and components 005–009](docs/assets/priority_wearables_status_005_009.md) |
| ✅ | Cold-weather mittens | WEA-000049 | [Priority apparel and components 005–009](docs/assets/priority_wearables_status_005_009.md) |
| ✅ | Waterproof raincoat | WEA-000050 | [Priority apparel and components 005–009](docs/assets/priority_wearables_status_005_009.md) |
| ✅ | Wool winter coat | WEA-000051 | [Priority apparel and components 005–009](docs/assets/priority_wearables_status_005_009.md) |
| ✅ | Cotton tunic | WEA-000052 | [Priority apparel and components 005–009](docs/assets/priority_wearables_status_005_009.md) |
| ✅ | Linen shirt | WEA-000053 | [Priority apparel and components 005–009](docs/assets/priority_wearables_status_005_009.md) |
| ✅ | Silk kurta | WEA-000054 | [Priority apparel and components 005–009](docs/assets/priority_wearables_status_005_009.md) |
| ✅ | Cotton saree | WEA-000055 | [Priority apparel and components 005–009](docs/assets/priority_wearables_status_005_009.md) |
| ✅ | Dhoti garment | WEA-000057 | [Priority apparel and components 005–009](docs/assets/priority_wearables_status_005_009.md) |
| ✅ | Salwar kameez set | WEA-000058 | [Priority apparel and components 005–009](docs/assets/priority_wearables_status_005_009.md) |
| ✅ | Headscarf and shawl | WEA-000059 | [Priority apparel and components 005–009](docs/assets/priority_wearables_status_005_009.md) |
| ✅ | Turban wrap | WEA-000060 | [Priority apparel and components 005–009](docs/assets/priority_wearables_status_005_009.md) |
| ✅ | Straw sunhat | WEA-000061 | [Priority apparel and components 005–009](docs/assets/priority_wearables_status_005_009.md) |
| ✅ | Leather brimmed hat | WEA-000062 | [Priority apparel and components 005–009](docs/assets/priority_wearables_status_005_009.md) |
| ✅ | Rain poncho | WEA-000063 | [Priority apparel and components 005–009](docs/assets/priority_wearables_status_005_009.md) |
| ✅ | Apron and tool pockets | WEA-000064 | [Priority apparel and components 005–009](docs/assets/priority_wearables_status_005_009.md) |
| ✅ | High-visibility vest | WEA-000065 | [Priority apparel and components 005–009](docs/assets/priority_wearables_status_005_009.md) |
| ✅ | Protective hard hat | WEA-000066 | [Priority apparel and components 005–009](docs/assets/priority_wearables_status_005_009.md) |
| ✅ | Protective goggles | WEA-000067 | [Priority apparel and components 005–009](docs/assets/priority_wearables_status_005_009.md) |
| ✅ | Respirator face mask | WEA-000068 | [Priority apparel and components 005–009](docs/assets/priority_wearables_status_005_009.md) |
| ✅ | Backpack and shoulder straps | WEA-000069 | [Priority apparel and components 005–009](docs/assets/priority_wearables_status_005_009.md) |
| ✅ | Leather satchel | WEA-000070 | [Priority apparel and components 005–009](docs/assets/priority_wearables_status_005_009.md) |
| ✅ | Tanned leather sheet | WEA-000071 | [Priority apparel and components 005–009](docs/assets/priority_wearables_status_005_009.md) |
| ✅ | Rawhide strip bundle | WEA-000072 | [Priority apparel and components 005–009](docs/assets/priority_wearables_status_005_009.md) |
| ✅ | Wool felt roll | WEA-000074 | [Priority apparel and components 005–009](docs/assets/priority_wearables_status_005_009.md) |
| ✅ | Fur lining bundle | WEA-000075 | [Priority apparel and components 005–009](docs/assets/priority_wearables_status_005_009.md) |
| ✅ | Cotton canvas roll | WEA-000076 | [Priority apparel and components 005–009](docs/assets/priority_wearables_status_005_009.md) |
| ✅ | Jute woven sheet | WEA-000077 | [Priority apparel and components 005–009](docs/assets/priority_wearables_status_005_009.md) |
| ✅ | Natural rubber latex stock | WEA-000078 | [Priority apparel and components 005–009](docs/assets/priority_wearables_status_005_009.md) |
| ✅ | Vulcanized rubber sole blank | WEA-000079 | [Priority apparel and components 005–009](docs/assets/priority_wearables_status_005_009.md) |
| ✅ | Wooden sole blank | WEA-000080 | [Priority apparel and components 005–009](docs/assets/priority_wearables_status_005_009.md) |
| ✅ | Leather insole blank | WEA-000082 | [Priority apparel and components 005–009](docs/assets/priority_wearables_status_005_009.md) |
| ✅ | Shoe lace spool | WEA-000083 | [Priority apparel and components 005–009](docs/assets/priority_wearables_status_005_009.md) |
| ✅ | Metal eyelet and hook set | WEA-000084 | [Priority apparel and components 005–009](docs/assets/priority_wearables_status_005_009.md) |
| ✅ | Shoe buckle and strap set | WEA-000085 | [Priority apparel and components 005–009](docs/assets/priority_wearables_status_005_009.md) |
| ✅ | Sewing thread spool | WEA-000086 | [Priority apparel and components 005–009](docs/assets/priority_wearables_status_005_009.md) |
| ✅ | Protective toe-cap insert | WEA-000088 | [Priority apparel and components 005–009](docs/assets/priority_wearables_status_005_009.md) |
| ✅ | Tread outsole mould | WEA-000089 | [Priority apparel and components 005–009](docs/assets/priority_wearables_status_005_009.md) |
| ✅ | Shoe polish and wax tin | WEA-000090 | [Priority apparel and components 005–009](docs/assets/priority_wearables_status_005_009.md) |

Latest checked primary count: **2748**. These checked rows are no longer in the pending queue. Older planning counts above are historical.


## Verified active-queue batch — Priority civic and modern buildings 003

| Status | Requested asset | Primary ID | Evidence |
|---|---|---|---|
| ✅ | General hospital exterior | PBL-000039 | [Priority civic and modern buildings 003](docs/assets/priority_commercial_status_003.md) |
| ✅ | Ambulance dispatch depot | PBL-000040 | [Priority civic and modern buildings 003](docs/assets/priority_commercial_status_003.md) |
| ✅ | Garbage truck loading and transfer depot | PBL-000041 | [Priority civic and modern buildings 003](docs/assets/priority_commercial_status_003.md) |
| ✅ | Emergency service vehicle depot | PBL-000042 | [Priority civic and modern buildings 003](docs/assets/priority_commercial_status_003.md) |
| ✅ | Electric fleet charging depot | PBL-000043 | [Priority civic and modern buildings 003](docs/assets/priority_commercial_status_003.md) |
| ✅ | Council gathering shelter | PBL-000044 | [Priority civic and modern buildings 003](docs/assets/priority_commercial_status_003.md) |
| ✅ | Schoolhouse with exterior yard | PBL-000045 | [Priority civic and modern buildings 003](docs/assets/priority_commercial_status_003.md) |
| ✅ | Technical college campus exterior | PBL-000046 | [Priority civic and modern buildings 003](docs/assets/priority_commercial_status_003.md) |
| ✅ | University research campus exterior | PBL-000047 | [Priority civic and modern buildings 003](docs/assets/priority_commercial_status_003.md) |
| ✅ | Bank and trade-finance office exterior | PBL-000048 | [Priority civic and modern buildings 003](docs/assets/priority_commercial_status_003.md) |
| ✅ | Mixed-use commercial and residential tower | PBL-000049 | [Priority civic and modern buildings 003](docs/assets/priority_commercial_status_003.md) |
| ✅ | Advanced mega-skyscraper exterior | PBL-000050 | [Priority civic and modern buildings 003](docs/assets/priority_commercial_status_003.md) |
| ✅ | High-rise emergency access and utility core exterior | PBL-000051 | [Priority civic and modern buildings 003](docs/assets/priority_commercial_status_003.md) |
| ✅ | Astronomical observation platform | PBL-000052 | [Priority civic and modern buildings 003](docs/assets/priority_commercial_status_003.md) |
| ✅ | Data center exterior with cooling plant | PBL-000053 | [Priority civic and modern buildings 003](docs/assets/priority_commercial_status_003.md) |
| ✅ | Quantum research facility exterior | PBL-000054 | [Priority civic and modern buildings 003](docs/assets/priority_commercial_status_003.md) |
| ✅ | Robotics maintenance and automation depot | PBL-000055 | [Priority civic and modern buildings 003](docs/assets/priority_commercial_status_003.md) |
| ✅ | Advanced materials research plant exterior | PBL-000056 | [Priority civic and modern buildings 003](docs/assets/priority_commercial_status_003.md) |
| ✅ | Rural postal and courier sorting office | PBL-000057 | [Priority civic and modern buildings 003](docs/assets/priority_commercial_status_003.md) |
| ✅ | Bonded customs warehouse exterior | PBL-000058 | [Priority civic and modern buildings 003](docs/assets/priority_commercial_status_003.md) |
| ✅ | Municipal road maintenance yard | PBL-000059 | [Priority civic and modern buildings 003](docs/assets/priority_commercial_status_003.md) |
| ✅ | Industrial calibration and metrology laboratory exterior | PBL-000060 | [Priority civic and modern buildings 003](docs/assets/priority_commercial_status_003.md) |
| ✅ | Automated warehouse robot charging depot | PBL-000061 | [Priority civic and modern buildings 003](docs/assets/priority_commercial_status_003.md) |
| ✅ | Fictional veterinary and ecology research station | PBL-000062 | [Priority civic and modern buildings 003](docs/assets/priority_commercial_status_003.md) |
| ✅ Reuse | Village clinic exterior | BLD-000811 | existing Herbal Care Treatment Clinic represents early/classical clinic exterior, use as visual base rather than duplicate |
| ✅ Reuse | Public health laboratory exterior | BLD-000834 | existing Infection Control Diagnostic Laboratory exterior same public health diagnostic art base |
| ✅ Reuse | Public library exterior | BLD-000891 | existing Literacy Knowledge Archive exterior same knowledge/literacy storage visual function; no new primary until distinct architectural requirement |

Latest checked primary count: **2772**. These checked rows are no longer in the pending queue. Older planning counts above are historical.


## Verified active-queue batch — Priority raw fibres 003

| Status | Requested asset | Primary ID | Evidence |
|---|---|---|---|
| ✅ | Silkworm cocoon batch | PRS-000048 | [Priority raw fibres 003](docs/assets/priority_resources_status_003.md) |
| ✅ | Mulberry leaf fodder | PRS-000049 | [Priority raw fibres 003](docs/assets/priority_resources_status_003.md) |
| ✅ | Raw reeled silk filament | PRS-000050 | [Priority raw fibres 003](docs/assets/priority_resources_status_003.md) |
| ✅ | Tussar wild silk cocoon batch | PRS-000051 | [Priority raw fibres 003](docs/assets/priority_resources_status_003.md) |
| ✅ | Eri silk cocoon batch | PRS-000052 | [Priority raw fibres 003](docs/assets/priority_resources_status_003.md) |
| ✅ | Cotton lint bale | PRS-000053 | [Priority raw fibres 003](docs/assets/priority_resources_status_003.md) |
| ✅ | Cottonseed byproduct | PRS-000054 | [Priority raw fibres 003](docs/assets/priority_resources_status_003.md) |
| ✅ | Flax bast fibre bundle | PRS-000055 | [Priority raw fibres 003](docs/assets/priority_resources_status_003.md) |
| ✅ | Jute bast fibre bundle | PRS-000056 | [Priority raw fibres 003](docs/assets/priority_resources_status_003.md) |
| ✅ | Ramie fibre bundle | PRS-000057 | [Priority raw fibres 003](docs/assets/priority_resources_status_003.md) |
| ✅ | Coir fibre bale | PRS-000058 | [Priority raw fibres 003](docs/assets/priority_resources_status_003.md) |
| ✅ | Sisal leaf fibre bale | PRS-000059 | [Priority raw fibres 003](docs/assets/priority_resources_status_003.md) |
| ✅ | Kapok seed fibre | PRS-000060 | [Priority raw fibres 003](docs/assets/priority_resources_status_003.md) |
| ✅ | Banana pseudostem fibre | PRS-000061 | [Priority raw fibres 003](docs/assets/priority_resources_status_003.md) |
| ✅ | Wool fleece batch | PRS-000062 | [Priority raw fibres 003](docs/assets/priority_resources_status_003.md) |
| ✅ | Cashmere undercoat fibre | PRS-000063 | [Priority raw fibres 003](docs/assets/priority_resources_status_003.md) |
| ✅ | Mohair fleece | PRS-000064 | [Priority raw fibres 003](docs/assets/priority_resources_status_003.md) |
| ✅ | Synthetic polyester staple | PRS-000065 | [Priority raw fibres 003](docs/assets/priority_resources_status_003.md) |
| ✅ | Nylon filament spool | PRS-000066 | [Priority raw fibres 003](docs/assets/priority_resources_status_003.md) |
| ✅ | Aramid technical fibre | PRS-000067 | [Priority raw fibres 003](docs/assets/priority_resources_status_003.md) |
| ✅ | Recycled textile fibre bale | PRS-000068 | [Priority raw fibres 003](docs/assets/priority_resources_status_003.md) |
| ✅ Reuse | Muga silk cocoon batch | PRS-000051 | Visually equivalent stock form at gameplay scale; preserve resource identity and processing metadata separately. Shared non-duplicated primary. |
| ✅ Reuse | Hemp bast fibre bundle | PRS-000056 | Visually equivalent stock form at gameplay scale; preserve resource identity and processing metadata separately. Shared non-duplicated primary. |
| ✅ Reuse | Nettle bast fibre bundle | PRS-000055 | Visually equivalent stock form at gameplay scale; preserve resource identity and processing metadata separately. Shared non-duplicated primary. |
| ✅ Reuse | Abaca fibre bundle | PRS-000059 | Visually equivalent stock form at gameplay scale; preserve resource identity and processing metadata separately. Shared non-duplicated primary. |
| ✅ Reuse | Pineapple leaf fibre | PRS-000057 | Visually equivalent stock form at gameplay scale; preserve resource identity and processing metadata separately. Shared non-duplicated primary. |
| ✅ Reuse | Alpaca fleece | PRS-000062 | Visually equivalent stock form at gameplay scale; preserve resource identity and processing metadata separately. Shared non-duplicated primary. |
| ✅ Reuse | Yak down fibre | PRS-000063 | Visually equivalent stock form at gameplay scale; preserve resource identity and processing metadata separately. Shared non-duplicated primary. |

Latest checked primary count: **2793**. These checked rows are no longer in the pending queue. Older planning counts above are historical.


## Verified active-queue batch — Priority fictional machinery and tools 005–006

| Status | Requested asset | Primary ID | Evidence |
|---|---|---|---|
| ✅ | Aetherite gravity-balanced crane | PMC-000096 | [Priority fictional machinery and tools 005–006](docs/assets/priority_machinery_status_005_006.md) |
| ✅ | Ferracite magnetic ore sorter | PMC-000097 | [Priority fictional machinery and tools 005–006](docs/assets/priority_machinery_status_005_006.md) |
| ✅ | Lumicopper signal loom | PMC-000098 | [Priority fictional machinery and tools 005–006](docs/assets/priority_machinery_status_005_006.md) |
| ✅ | Cryosteel cold-forging press | PMC-000099 | [Priority fictional machinery and tools 005–006](docs/assets/priority_machinery_status_005_006.md) |
| ✅ | Verdantite nutrient blender | PMC-000100 | [Priority fictional machinery and tools 005–006](docs/assets/priority_machinery_status_005_006.md) |
| ✅ | Stormsilver surge shield assembler | PMC-000101 | [Priority fictional machinery and tools 005–006](docs/assets/priority_machinery_status_005_006.md) |
| ✅ | Duskium thermal coating furnace | PMC-000102 | [Priority fictional machinery and tools 005–006](docs/assets/priority_machinery_status_005_006.md) |
| ✅ | Tidelith corrosion-proof ship forge | PMC-000103 | [Priority fictional machinery and tools 005–006](docs/assets/priority_machinery_status_005_006.md) |
| ✅ | Gravemica vibration laminator | PMC-000104 | [Priority fictional machinery and tools 005–006](docs/assets/priority_machinery_status_005_006.md) |
| ✅ | Solarium concentrator mill | PMC-000105 | [Priority fictional machinery and tools 005–006](docs/assets/priority_machinery_status_005_006.md) |
| ✅ | Mistquartz humidity sensor printer | PMC-000106 | [Priority fictional machinery and tools 005–006](docs/assets/priority_machinery_status_005_006.md) |
| ✅ | Embernickel heat exchanger forge | PMC-000107 | [Priority fictional machinery and tools 005–006](docs/assets/priority_machinery_status_005_006.md) |
| ✅ | Frostopal cooling panel press | PMC-000108 | [Priority fictional machinery and tools 005–006](docs/assets/priority_machinery_status_005_006.md) |
| ✅ | Rootgold electroplating station | PMC-000109 | [Priority fictional machinery and tools 005–006](docs/assets/priority_machinery_status_005_006.md) |
| ✅ | Echozinc resonance lathe | PMC-000110 | [Priority fictional machinery and tools 005–006](docs/assets/priority_machinery_status_005_006.md) |
| ✅ | Bastionium structural rolling mill | PMC-000111 | [Priority fictional machinery and tools 005–006](docs/assets/priority_machinery_status_005_006.md) |
| ✅ | Fluxstone geothermal heat loop | PMC-000112 | [Priority fictional machinery and tools 005–006](docs/assets/priority_machinery_status_005_006.md) |
| ✅ | Starshard alloy vacuum furnace | PMC-000113 | [Priority fictional machinery and tools 005–006](docs/assets/priority_machinery_status_005_006.md) |
| ✅ | Glowphosphate lamp coater | PMC-000114 | [Priority fictional machinery and tools 005–006](docs/assets/priority_machinery_status_005_006.md) |
| ✅ | Aetherite survey hammer | PMC-000116 | [Priority fictional machinery and tools 005–006](docs/assets/priority_machinery_status_005_006.md) |
| ✅ | Ferracite compass | PMC-000117 | [Priority fictional machinery and tools 005–006](docs/assets/priority_machinery_status_005_006.md) |
| ✅ | Lumicopper cave lantern | PMC-000118 | [Priority fictional machinery and tools 005–006](docs/assets/priority_machinery_status_005_006.md) |
| ✅ | Cryosteel ice pick | PMC-000119 | [Priority fictional machinery and tools 005–006](docs/assets/priority_machinery_status_005_006.md) |
| ✅ | Verdantite soil test kit | PMC-000120 | [Priority fictional machinery and tools 005–006](docs/assets/priority_machinery_status_005_006.md) |
| ✅ | Stormsilver insulated line tester | PMC-000121 | [Priority fictional machinery and tools 005–006](docs/assets/priority_machinery_status_005_006.md) |
| ✅ | Duskium furnace tongs | PMC-000122 | [Priority fictional machinery and tools 005–006](docs/assets/priority_machinery_status_005_006.md) |
| ✅ | Tidelith marine wrench | PMC-000123 | [Priority fictional machinery and tools 005–006](docs/assets/priority_machinery_status_005_006.md) |
| ✅ | Gravemica damping mallet | PMC-000124 | [Priority fictional machinery and tools 005–006](docs/assets/priority_machinery_status_005_006.md) |
| ✅ | Solarium lens alignment gauge | PMC-000125 | [Priority fictional machinery and tools 005–006](docs/assets/priority_machinery_status_005_006.md) |
| ✅ | Mistquartz moisture probe | PMC-000126 | [Priority fictional machinery and tools 005–006](docs/assets/priority_machinery_status_005_006.md) |
| ✅ | Frostopal cold-chain thermometer | PMC-000127 | [Priority fictional machinery and tools 005–006](docs/assets/priority_machinery_status_005_006.md) |
| ✅ | Rootgold plating brush | PMC-000128 | [Priority fictional machinery and tools 005–006](docs/assets/priority_machinery_status_005_006.md) |
| ✅ | Echozinc acoustic probe | PMC-000129 | [Priority fictional machinery and tools 005–006](docs/assets/priority_machinery_status_005_006.md) |
| ✅ | Bastionium rivet driver | PMC-000130 | [Priority fictional machinery and tools 005–006](docs/assets/priority_machinery_status_005_006.md) |
| ✅ | Fluxstone thermal inspection wand | PMC-000131 | [Priority fictional machinery and tools 005–006](docs/assets/priority_machinery_status_005_006.md) |
| ✅ | Starshard precision cutter | PMC-000132 | [Priority fictional machinery and tools 005–006](docs/assets/priority_machinery_status_005_006.md) |
| ✅ | Glowphosphate rescue beacon | PMC-000133 | [Priority fictional machinery and tools 005–006](docs/assets/priority_machinery_status_005_006.md) |
| ✅ | Morrowite sterile scalpel | PMC-000134 | [Priority fictional machinery and tools 005–006](docs/assets/priority_machinery_status_005_006.md) |

Latest checked primary count: **2831**. These checked rows are no longer in the pending queue. Older planning counts above are historical.


## Verified active-queue batch — Priority food dishes 001–100

| Status | Requested asset | Primary ID | Evidence |
|---|---|---|---|
| ✅ | Chole bhature | PFD-000001 | [Priority food dishes 001–100](docs/assets/priority_food_status_001_100.md) |
| ✅ | Rajma chawal | PFD-000002 | [Priority food dishes 001–100](docs/assets/priority_food_status_001_100.md) |
| ✅ | Dal makhani | PFD-000003 | [Priority food dishes 001–100](docs/assets/priority_food_status_001_100.md) |
| ✅ | Butter chicken | PFD-000004 | [Priority food dishes 001–100](docs/assets/priority_food_status_001_100.md) |
| ✅ | Paneer butter masala | PFD-000005 | [Priority food dishes 001–100](docs/assets/priority_food_status_001_100.md) |
| ✅ | Palak paneer | PFD-000006 | [Priority food dishes 001–100](docs/assets/priority_food_status_001_100.md) |
| ✅ | Shahi paneer | PFD-000007 | [Priority food dishes 001–100](docs/assets/priority_food_status_001_100.md) |
| ✅ | Kadai paneer | PFD-000008 | [Priority food dishes 001–100](docs/assets/priority_food_status_001_100.md) |
| ✅ | Aloo paratha | PFD-000009 | [Priority food dishes 001–100](docs/assets/priority_food_status_001_100.md) |
| ✅ | Gobi paratha | PFD-000010 | [Priority food dishes 001–100](docs/assets/priority_food_status_001_100.md) |
| ✅ | Mooli paratha | PFD-000011 | [Priority food dishes 001–100](docs/assets/priority_food_status_001_100.md) |
| ✅ | Amritsari kulcha | PFD-000012 | [Priority food dishes 001–100](docs/assets/priority_food_status_001_100.md) |
| ✅ | Sarson ka saag | PFD-000013 | [Priority food dishes 001–100](docs/assets/priority_food_status_001_100.md) |
| ✅ | Makki di roti | PFD-000014 | [Priority food dishes 001–100](docs/assets/priority_food_status_001_100.md) |
| ✅ | Kadhi pakora | PFD-000015 | [Priority food dishes 001–100](docs/assets/priority_food_status_001_100.md) |
| ✅ | Jeera rice | PFD-000016 | [Priority food dishes 001–100](docs/assets/priority_food_status_001_100.md) |
| ✅ | Tandoori roti | PFD-000017 | [Priority food dishes 001–100](docs/assets/priority_food_status_001_100.md) |
| ✅ | Naan | PFD-000018 | [Priority food dishes 001–100](docs/assets/priority_food_status_001_100.md) |
| ✅ | Lachha paratha | PFD-000019 | [Priority food dishes 001–100](docs/assets/priority_food_status_001_100.md) |
| ✅ | Tandoori chicken | PFD-000020 | [Priority food dishes 001–100](docs/assets/priority_food_status_001_100.md) |
| ✅ | Chicken tikka | PFD-000021 | [Priority food dishes 001–100](docs/assets/priority_food_status_001_100.md) |
| ✅ | Seekh kebab | PFD-000022 | [Priority food dishes 001–100](docs/assets/priority_food_status_001_100.md) |
| ✅ | Baingan bharta | PFD-000023 | [Priority food dishes 001–100](docs/assets/priority_food_status_001_100.md) |
| ✅ | Aloo gobi | PFD-000024 | [Priority food dishes 001–100](docs/assets/priority_food_status_001_100.md) |
| ✅ | Gajar ka halwa | PFD-000025 | [Priority food dishes 001–100](docs/assets/priority_food_status_001_100.md) |
| ✅ | Masala dosa | PFD-000026 | [Priority food dishes 001–100](docs/assets/priority_food_status_001_100.md) |
| ✅ | Plain dosa | PFD-000027 | [Priority food dishes 001–100](docs/assets/priority_food_status_001_100.md) |
| ✅ | Rava dosa | PFD-000028 | [Priority food dishes 001–100](docs/assets/priority_food_status_001_100.md) |
| ✅ | Set dosa | PFD-000029 | [Priority food dishes 001–100](docs/assets/priority_food_status_001_100.md) |
| ✅ | Idli | PFD-000030 | [Priority food dishes 001–100](docs/assets/priority_food_status_001_100.md) |
| ✅ | Medu vada | PFD-000031 | [Priority food dishes 001–100](docs/assets/priority_food_status_001_100.md) |
| ✅ | Sambar | PFD-000032 | [Priority food dishes 001–100](docs/assets/priority_food_status_001_100.md) |
| ✅ | Rasam | PFD-000033 | [Priority food dishes 001–100](docs/assets/priority_food_status_001_100.md) |
| ✅ | Uttapam | PFD-000034 | [Priority food dishes 001–100](docs/assets/priority_food_status_001_100.md) |
| ✅ | Pongal | PFD-000035 | [Priority food dishes 001–100](docs/assets/priority_food_status_001_100.md) |
| ✅ | Ven pongal | PFD-000036 | [Priority food dishes 001–100](docs/assets/priority_food_status_001_100.md) |
| ✅ | Bisi bele bath | PFD-000037 | [Priority food dishes 001–100](docs/assets/priority_food_status_001_100.md) |
| ✅ | Lemon rice | PFD-000038 | [Priority food dishes 001–100](docs/assets/priority_food_status_001_100.md) |
| ✅ | Tamarind rice | PFD-000039 | [Priority food dishes 001–100](docs/assets/priority_food_status_001_100.md) |
| ✅ | Curd rice | PFD-000040 | [Priority food dishes 001–100](docs/assets/priority_food_status_001_100.md) |
| ✅ | Coconut rice | PFD-000041 | [Priority food dishes 001–100](docs/assets/priority_food_status_001_100.md) |
| ✅ | Upma | PFD-000042 | [Priority food dishes 001–100](docs/assets/priority_food_status_001_100.md) |
| ✅ | Puttu | PFD-000043 | [Priority food dishes 001–100](docs/assets/priority_food_status_001_100.md) |
| ✅ | Appam | PFD-000044 | [Priority food dishes 001–100](docs/assets/priority_food_status_001_100.md) |
| ✅ | Idiyappam | PFD-000045 | [Priority food dishes 001–100](docs/assets/priority_food_status_001_100.md) |
| ✅ | Kerala parotta | PFD-000046 | [Priority food dishes 001–100](docs/assets/priority_food_status_001_100.md) |
| ✅ | Avial | PFD-000047 | [Priority food dishes 001–100](docs/assets/priority_food_status_001_100.md) |
| ✅ | Thoran | PFD-000048 | [Priority food dishes 001–100](docs/assets/priority_food_status_001_100.md) |
| ✅ | Kootu | PFD-000049 | [Priority food dishes 001–100](docs/assets/priority_food_status_001_100.md) |
| ✅ | Payasam | PFD-000050 | [Priority food dishes 001–100](docs/assets/priority_food_status_001_100.md) |
| ✅ | Luchi | PFD-000051 | [Priority food dishes 001–100](docs/assets/priority_food_status_001_100.md) |
| ✅ | Alur dom | PFD-000052 | [Priority food dishes 001–100](docs/assets/priority_food_status_001_100.md) |
| ✅ | Shorshe ilish | PFD-000053 | [Priority food dishes 001–100](docs/assets/priority_food_status_001_100.md) |
| ✅ | Macher jhol | PFD-000054 | [Priority food dishes 001–100](docs/assets/priority_food_status_001_100.md) |
| ✅ | Chingri malai curry | PFD-000055 | [Priority food dishes 001–100](docs/assets/priority_food_status_001_100.md) |
| ✅ | Kosha mangsho | PFD-000056 | [Priority food dishes 001–100](docs/assets/priority_food_status_001_100.md) |
| ✅ | Shukto | PFD-000057 | [Priority food dishes 001–100](docs/assets/priority_food_status_001_100.md) |
| ✅ | Mochar ghonto | PFD-000058 | [Priority food dishes 001–100](docs/assets/priority_food_status_001_100.md) |
| ✅ | Begun bhaja | PFD-000059 | [Priority food dishes 001–100](docs/assets/priority_food_status_001_100.md) |
| ✅ | Panta bhat | PFD-000060 | [Priority food dishes 001–100](docs/assets/priority_food_status_001_100.md) |
| ✅ | Mishti doi | PFD-000061 | [Priority food dishes 001–100](docs/assets/priority_food_status_001_100.md) |
| ✅ | Rasgulla | PFD-000062 | [Priority food dishes 001–100](docs/assets/priority_food_status_001_100.md) |
| ✅ | Sandesh | PFD-000063 | [Priority food dishes 001–100](docs/assets/priority_food_status_001_100.md) |
| ✅ | Chhena poda | PFD-000064 | [Priority food dishes 001–100](docs/assets/priority_food_status_001_100.md) |
| ✅ | Dalma | PFD-000065 | [Priority food dishes 001–100](docs/assets/priority_food_status_001_100.md) |
| ✅ | Santula | PFD-000067 | [Priority food dishes 001–100](docs/assets/priority_food_status_001_100.md) |
| ✅ | Ghugni | PFD-000068 | [Priority food dishes 001–100](docs/assets/priority_food_status_001_100.md) |
| ✅ | Muri ghonto | PFD-000069 | [Priority food dishes 001–100](docs/assets/priority_food_status_001_100.md) |
| ✅ | Cholar dal | PFD-000070 | [Priority food dishes 001–100](docs/assets/priority_food_status_001_100.md) |
| ✅ | Patishapta | PFD-000071 | [Priority food dishes 001–100](docs/assets/priority_food_status_001_100.md) |
| ✅ | Pithe | PFD-000072 | [Priority food dishes 001–100](docs/assets/priority_food_status_001_100.md) |
| ✅ | Radhaballabhi | PFD-000073 | [Priority food dishes 001–100](docs/assets/priority_food_status_001_100.md) |
| ✅ | Dhokar dalna | PFD-000074 | [Priority food dishes 001–100](docs/assets/priority_food_status_001_100.md) |
| ✅ | Kheer kadam | PFD-000075 | [Priority food dishes 001–100](docs/assets/priority_food_status_001_100.md) |
| ✅ | Dhokla | PFD-000076 | [Priority food dishes 001–100](docs/assets/priority_food_status_001_100.md) |
| ✅ | Khandvi | PFD-000077 | [Priority food dishes 001–100](docs/assets/priority_food_status_001_100.md) |
| ✅ | Thepla | PFD-000078 | [Priority food dishes 001–100](docs/assets/priority_food_status_001_100.md) |
| ✅ | Undhiyu | PFD-000079 | [Priority food dishes 001–100](docs/assets/priority_food_status_001_100.md) |
| ✅ | Fafda | PFD-000080 | [Priority food dishes 001–100](docs/assets/priority_food_status_001_100.md) |
| ✅ | Jalebi | PFD-000081 | [Priority food dishes 001–100](docs/assets/priority_food_status_001_100.md) |
| ✅ | Handvo | PFD-000082 | [Priority food dishes 001–100](docs/assets/priority_food_status_001_100.md) |
| ✅ | Gujarati kadhi | PFD-000083 | [Priority food dishes 001–100](docs/assets/priority_food_status_001_100.md) |
| ✅ | Dal dhokli | PFD-000084 | [Priority food dishes 001–100](docs/assets/priority_food_status_001_100.md) |
| ✅ | Sev tameta | PFD-000085 | [Priority food dishes 001–100](docs/assets/priority_food_status_001_100.md) |
| ✅ | Pav bhaji | PFD-000086 | [Priority food dishes 001–100](docs/assets/priority_food_status_001_100.md) |
| ✅ | Vada pav | PFD-000087 | [Priority food dishes 001–100](docs/assets/priority_food_status_001_100.md) |
| ✅ | Misal pav | PFD-000088 | [Priority food dishes 001–100](docs/assets/priority_food_status_001_100.md) |
| ✅ | Sabudana khichdi | PFD-000089 | [Priority food dishes 001–100](docs/assets/priority_food_status_001_100.md) |
| ✅ | Puran poli | PFD-000090 | [Priority food dishes 001–100](docs/assets/priority_food_status_001_100.md) |
| ✅ | Bharli vangi | PFD-000091 | [Priority food dishes 001–100](docs/assets/priority_food_status_001_100.md) |
| ✅ | Sol kadhi | PFD-000092 | [Priority food dishes 001–100](docs/assets/priority_food_status_001_100.md) |
| ✅ | Kothimbir vadi | PFD-000093 | [Priority food dishes 001–100](docs/assets/priority_food_status_001_100.md) |
| ✅ | Modak | PFD-000094 | [Priority food dishes 001–100](docs/assets/priority_food_status_001_100.md) |
| ✅ | Thalipeeth | PFD-000095 | [Priority food dishes 001–100](docs/assets/priority_food_status_001_100.md) |
| ✅ | Bajra rotla | PFD-000096 | [Priority food dishes 001–100](docs/assets/priority_food_status_001_100.md) |
| ✅ | Goan fish curry | PFD-000097 | [Priority food dishes 001–100](docs/assets/priority_food_status_001_100.md) |
| ✅ | Chicken xacuti | PFD-000098 | [Priority food dishes 001–100](docs/assets/priority_food_status_001_100.md) |
| ✅ | Vindaloo | PFD-000099 | [Priority food dishes 001–100](docs/assets/priority_food_status_001_100.md) |
| ✅ | Bebinca | PFD-000100 | [Priority food dishes 001–100](docs/assets/priority_food_status_001_100.md) |
| ✅ Reuse | Pakhala bhata | PFD-000060 | Same fermented rice serving; recipes remain separate. |

Latest checked primary count: **2930**. These checked rows are no longer in the pending queue. Older planning counts above are historical.


## Verified active-queue batch — Priority retail buildings 004

| Status | Requested asset | Primary ID | Evidence |
|---|---|---|---|
| ✅ | Butcher and meat retailer | PBL-000063 | [Priority retail buildings 004](docs/assets/priority_commercial_status_004.md) |
| ✅ | Fish and seafood retailer | PBL-000064 | [Priority retail buildings 004](docs/assets/priority_commercial_status_004.md) |
| ✅ | Bakery and pastry shop | PBL-000065 | [Priority retail buildings 004](docs/assets/priority_commercial_status_004.md) |
| ✅ | Noodle and ramen shop | PBL-000066 | [Priority retail buildings 004](docs/assets/priority_commercial_status_004.md) |
| ✅ | Sushi takeaway | PBL-000067 | [Priority retail buildings 004](docs/assets/priority_commercial_status_004.md) |
| ✅ | Pizza and pasta restaurant | PBL-000068 | [Priority retail buildings 004](docs/assets/priority_commercial_status_004.md) |
| ✅ | Chinese dim sum shop | PBL-000069 | [Priority retail buildings 004](docs/assets/priority_commercial_status_004.md) |
| ✅ | Kebab and shawarma shop | PBL-000070 | [Priority retail buildings 004](docs/assets/priority_commercial_status_004.md) |
| ✅ | Modern supermarket food department | PBL-000071 | [Priority retail buildings 004](docs/assets/priority_commercial_status_004.md) |
| ✅ | Wholesale food distribution market | PBL-000072 | [Priority retail buildings 004](docs/assets/priority_commercial_status_004.md) |
| ✅ | Community canteen exterior | PBL-000073 | [Priority retail buildings 004](docs/assets/priority_commercial_status_004.md) |
| ✅ | Seed and farm-supply shop | PBL-000074 | [Priority retail buildings 004](docs/assets/priority_commercial_status_004.md) |
| ✅ | Village general store | PBL-000075 | [Priority retail buildings 004](docs/assets/priority_commercial_status_004.md) |
| ✅ | Pottery and ceramic market shop | PBL-000076 | [Priority retail buildings 004](docs/assets/priority_commercial_status_004.md) |
| ✅ | Modern pharmacy storefront | PBL-000077 | [Priority retail buildings 004](docs/assets/priority_commercial_status_004.md) |
| ✅ | Hardware and equipment shop | PBL-000078 | [Priority retail buildings 004](docs/assets/priority_commercial_status_004.md) |
| ✅ | Electronics and mobile phone store | PBL-000079 | [Priority retail buildings 004](docs/assets/priority_commercial_status_004.md) |
| ✅ | Village cobbler shop exterior | PBL-000080 | [Priority retail buildings 004](docs/assets/priority_commercial_status_004.md) |
| ✅ | Modern shoe retail storefront | PBL-000081 | [Priority retail buildings 004](docs/assets/priority_commercial_status_004.md) |
| ✅ | Rubber tapping and collection shed | PBL-000082 | [Priority retail buildings 004](docs/assets/priority_commercial_status_004.md) |
| ✅ | Leather goods merchant shop | PBL-000083 | [Priority retail buildings 004](docs/assets/priority_commercial_status_004.md) |
| ✅ | Clothing and footwear department store | PBL-000084 | [Priority retail buildings 004](docs/assets/priority_commercial_status_004.md) |
| ✅ | Protective workwear supply shop | PBL-000085 | [Priority retail buildings 004](docs/assets/priority_commercial_status_004.md) |
| ✅ | Winter clothing outfitter shop | PBL-000086 | [Priority retail buildings 004](docs/assets/priority_commercial_status_004.md) |
| ✅ | Travel and hiking equipment shop | PBL-000087 | [Priority retail buildings 004](docs/assets/priority_commercial_status_004.md) |
| ✅ | Tailor and alterations workshop | PBL-000088 | [Priority retail buildings 004](docs/assets/priority_commercial_status_004.md) |
| ✅ | Silk and fabric merchant stall | PBL-000089 | [Priority retail buildings 004](docs/assets/priority_commercial_status_004.md) |
| ✅ | Rope and net supply shop | PBL-000090 | [Priority retail buildings 004](docs/assets/priority_commercial_status_004.md) |
| ✅ | Carpet and rug workshop storefront | PBL-000091 | [Priority retail buildings 004](docs/assets/priority_commercial_status_004.md) |
| ✅ Reuse | Butcher and meat shop | PBL-000063 | Same named function as butcher and meat retailer; new storefront primary includes refrigerated-display representation. |
| ✅ Reuse | Fishmonger and seafood stall | PBL-000064 | Same fish and seafood retailer purpose; exterior storage bins and shelter. |
| ✅ Reuse | Bakery storefront | PBL-000065 | Same bakery/pastry exterior function; dedicated front display and chimney. |
| ✅ Reuse | Wholesale produce market | PBL-000072 | Wholesale market loading bays, bulk-handling art; no separate visual needed. |
| ✅ Reuse | Textile and clothing shop | PBL-000084 | Department shop glass front, broad clothing retail candidate; gameplay use separate. |
| ✅ Reuse | Tailor and garment shop | PBL-000088 | Same tailor/alterations storefront purpose. |
| ✅ Reuse | Shoe repair kiosk exterior | PBL-000080 | Cobbler shop with exterior service bench, same repair use; kiosk form variant could remain future. |

Latest checked primary count: **2959**. These checked rows are no longer in the pending queue. Older planning counts above are historical.


## Verified active-queue batch — Priority domestic poultry 001–002

| Status | Requested asset | Primary ID | Evidence |
|---|---|---|---|
| ✅ | Domestic chicken — adult hen | PAN-000001 | [Priority domestic poultry 001–002](docs/assets/priority_birds_status_001_002.md) |
| ✅ | Domestic chicken — rooster | PAN-000002 | [Priority domestic poultry 001–002](docs/assets/priority_birds_status_001_002.md) |
| ✅ | Domestic chicken — chick | PAN-000003 | [Priority domestic poultry 001–002](docs/assets/priority_birds_status_001_002.md) |
| ✅ | Domestic turkey — adult hen | PAN-000004 | [Priority domestic poultry 001–002](docs/assets/priority_birds_status_001_002.md) |
| ✅ | Domestic turkey — adult tom | PAN-000005 | [Priority domestic poultry 001–002](docs/assets/priority_birds_status_001_002.md) |
| ✅ | Domestic turkey — poult | PAN-000006 | [Priority domestic poultry 001–002](docs/assets/priority_birds_status_001_002.md) |
| ✅ | Domestic duck — female | PAN-000007 | [Priority domestic poultry 001–002](docs/assets/priority_birds_status_001_002.md) |
| ✅ | Domestic duck — duckling | PAN-000008 | [Priority domestic poultry 001–002](docs/assets/priority_birds_status_001_002.md) |
| ✅ | Domestic goose — female | PAN-000009 | [Priority domestic poultry 001–002](docs/assets/priority_birds_status_001_002.md) |
| ✅ | Domestic quail — adult | PAN-000010 | [Priority domestic poultry 001–002](docs/assets/priority_birds_status_001_002.md) |
| ✅ | Domestic guinea fowl — adult | PAN-000011 | [Priority domestic poultry 001–002](docs/assets/priority_birds_status_001_002.md) |
| ✅ | Domestic pigeon — adult | PAN-000012 | [Priority domestic poultry 001–002](docs/assets/priority_birds_status_001_002.md) |
| ✅ | Domestic duck — drake | PAN-000013 | [Priority domestic poultry 001–002](docs/assets/priority_birds_status_001_002.md) |
| ✅ | Domestic goose — gosling | PAN-000014 | [Priority domestic poultry 001–002](docs/assets/priority_birds_status_001_002.md) |
| ✅ | Domestic quail — chick | PAN-000015 | [Priority domestic poultry 001–002](docs/assets/priority_birds_status_001_002.md) |
| ✅ | Domestic guinea fowl — keet | PAN-000016 | [Priority domestic poultry 001–002](docs/assets/priority_birds_status_001_002.md) |
| ✅ | Domestic pigeon — squab | PAN-000017 | [Priority domestic poultry 001–002](docs/assets/priority_birds_status_001_002.md) |
| ✅ | Domestic peafowl — peahen | PAN-000018 | [Priority domestic poultry 001–002](docs/assets/priority_birds_status_001_002.md) |
| ✅ | Domestic peafowl — peacock | PAN-000019 | [Priority domestic poultry 001–002](docs/assets/priority_birds_status_001_002.md) |
| ✅ | Domestic ostrich — adult | PAN-000020 | [Priority domestic poultry 001–002](docs/assets/priority_birds_status_001_002.md) |
| ✅ | Domestic emu — adult | PAN-000021 | [Priority domestic poultry 001–002](docs/assets/priority_birds_status_001_002.md) |
| ✅ | Domestic Muscovy duck — adult | PAN-000022 | [Priority domestic poultry 001–002](docs/assets/priority_birds_status_001_002.md) |
| ✅ Reuse | Domestic chicken primary animal model | PAN-000001 | Shared checked adult species representation; biological profile remains pending. |
| ✅ Reuse | Domestic duck primary animal model | PAN-000007 | Shared checked adult species representation; biological profile remains pending. |
| ✅ Reuse | Domestic goose primary animal model | PAN-000009 | Shared checked adult species representation; biological profile remains pending. |
| ✅ Reuse | Domestic goose — gander | PAN-000009 | Visual shared adult goose species base; male biological profile not implemented; gander/hen lack necessary new primary silhouette in current plan. |
| ✅ Reuse | Domestic bantam chicken — adult | PAN-000001 | Existing hen as species representative variant; bantam smaller breed not new primary; breeding/scale profile remains pending. |

Latest checked primary count: **2981**. These checked rows are no longer in the pending queue. Older planning counts above are historical.


### Queue reconciliation safety audit — 27 December 2026
Restored eight unfinished dependency/facility entries that shared a completed material name in a *different* table column. Only match an asset's actual candidate/name column, not inputs/supporting materials; a completed mineral is not itself a completed mine or tool. No checked primary was removed or recounted.


## Verified active-queue batch — Priority natural terrain 002

| Status | Requested asset | Primary ID | Evidence |
|---|---|---|---|
| ✅ | Rockfall and landslide scar | TRN-000004 | [Priority natural terrain 002](docs/assets/priority_terrain_status_002.md) |
| ✅ | Wetland reedbed habitat | TRN-000005 | [Priority natural terrain 002](docs/assets/priority_terrain_status_002.md) |

Latest checked primary count: **2983**. These checked rows are no longer in the pending queue. Older planning counts above are historical.


## Verified active-queue batch — Complete previously underway American alligator

| Status | Requested asset | Primary ID | Evidence |
|---|---|---|---|
| ✅ | Adult American Alligator | FAU-000036 | [Complete previously underway American alligator](docs/assets/fauna_status.md) |

Latest checked primary count: **2984**. These checked rows are no longer in the pending queue. Older planning counts above are historical.


## Verified active-queue batch — Priority mining-site exterior modules 004

| Status | Requested asset | Primary ID | Evidence |
|---|---|---|---|
| ✅ | Open-pit coal mine | PRS-000069 | [Priority mining-site exterior modules 004](docs/assets/priority_resources_status_004.md) |
| ✅ | Bauxite mining site | PRS-000070 | [Priority mining-site exterior modules 004](docs/assets/priority_resources_status_004.md) |
| ✅ | Lithium mineral extraction site | PRS-000071 | [Priority mining-site exterior modules 004](docs/assets/priority_resources_status_004.md) |
| ✅ | Silica sand quarry | PRS-000072 | [Priority mining-site exterior modules 004](docs/assets/priority_resources_status_004.md) |
| ✅ | Mine tailings and rehabilitation yard | PRS-000073 | [Priority mining-site exterior modules 004](docs/assets/priority_resources_status_004.md) |
| ✅ | Aetherite impact quarry and assay outpost | PRS-000074 | [Priority mining-site exterior modules 004](docs/assets/priority_resources_status_004.md) |
| ✅ | Ferracite magnetic mountain mine | PRS-000075 | [Priority mining-site exterior modules 004](docs/assets/priority_resources_status_004.md) |
| ✅ | Lumicopper cave mining camp | PRS-000076 | [Priority mining-site exterior modules 004](docs/assets/priority_resources_status_004.md) |
| ✅ | Cryosteel polar mine and shelter | PRS-000077 | [Priority mining-site exterior modules 004](docs/assets/priority_resources_status_004.md) |
| ✅ | Verdantite forest mineral nursery | PRS-000078 | [Priority mining-site exterior modules 004](docs/assets/priority_resources_status_004.md) |
| ✅ | Stormsilver stormplain mining station | PRS-000079 | [Priority mining-site exterior modules 004](docs/assets/priority_resources_status_004.md) |
| ✅ | Duskium volcanic mining platform | PRS-000080 | [Priority mining-site exterior modules 004](docs/assets/priority_resources_status_004.md) |
| ✅ | Tidelith coastal nodule dock | PRS-000081 | [Priority mining-site exterior modules 004](docs/assets/priority_resources_status_004.md) |
| ✅ | Solarium salt-flat crystal farm | PRS-000082 | [Priority mining-site exterior modules 004](docs/assets/priority_resources_status_004.md) |
| ✅ Reuse | Underground coal mine shafthead | BLD-000187 | Existing verified BLD-000187; docs/assets/asset_status.md Mining Exteriors or Quarry Exteriors and original source script. Reuse matching generic exterior facility shape for resource-specific role; mineral/material identity, actual production and integration remain separate, no new primary counted. |
| ✅ Reuse | Placer gold washing station | BLD-000181 | Existing verified BLD-000181; docs/assets/asset_status.md Mining Exteriors or Quarry Exteriors and original source script. Reuse matching generic exterior facility shape for resource-specific role; mineral/material identity, actual production and integration remain separate, no new primary counted. |
| ✅ Reuse | Hard-rock gold mine shafthead | BLD-000187 | Existing verified BLD-000187; docs/assets/asset_status.md Mining Exteriors or Quarry Exteriors and original source script. Reuse matching generic exterior facility shape for resource-specific role; mineral/material identity, actual production and integration remain separate, no new primary counted. |
| ✅ Reuse | Silver ore extraction site | BLD-000187 | Existing verified BLD-000187; docs/assets/asset_status.md Mining Exteriors or Quarry Exteriors and original source script. Reuse matching generic exterior facility shape for resource-specific role; mineral/material identity, actual production and integration remain separate, no new primary counted. |
| ✅ Reuse | Tin ore extraction site | BLD-000183 | Existing verified BLD-000183; docs/assets/asset_status.md Mining Exteriors or Quarry Exteriors and original source script. Reuse matching generic exterior facility shape for resource-specific role; mineral/material identity, actual production and integration remain separate, no new primary counted. |
| ✅ Reuse | Iron ore mine and ore stockpile | BLD-000184 | Existing verified BLD-000184; docs/assets/asset_status.md Mining Exteriors or Quarry Exteriors and original source script. Reuse matching generic exterior facility shape for resource-specific role; mineral/material identity, actual production and integration remain separate, no new primary counted. |
| ✅ Reuse | Uranium ore mining exterior | BLD-000187 | Existing verified BLD-000187; docs/assets/asset_status.md Mining Exteriors or Quarry Exteriors and original source script. Reuse matching generic exterior facility shape for resource-specific role; mineral/material identity, actual production and integration remain separate, no new primary counted. |
| ✅ Reuse | Phosphate rock quarry | BLD-000180 | Existing verified BLD-000180; docs/assets/asset_status.md Mining Exteriors or Quarry Exteriors and original source script. Reuse matching generic exterior facility shape for resource-specific role; mineral/material identity, actual production and integration remain separate, no new primary counted. |
| ✅ Reuse | Salt extraction pans | FOD-000029 | Existing verified FOD-000029; docs/assets/food_status.md salt evaporation pans. Reuse matching generic exterior facility shape for resource-specific role; mineral/material identity, actual production and integration remain separate, no new primary counted. |
| ✅ Reuse | Sulfur extraction site | BLD-000190 | Existing verified BLD-000190; docs/assets/asset_status.md Mining Exteriors or Quarry Exteriors and original source script. Reuse matching generic exterior facility shape for resource-specific role; mineral/material identity, actual production and integration remain separate, no new primary counted. |
| ✅ Reuse | Graphite extraction site | BLD-000188 | Existing verified BLD-000188; docs/assets/asset_status.md Mining Exteriors or Quarry Exteriors and original source script. Reuse matching generic exterior facility shape for resource-specific role; mineral/material identity, actual production and integration remain separate, no new primary counted. |

Latest checked primary count: **2998**. These checked rows are no longer in the pending queue. Older planning counts above are historical.


## Verified active-queue batch — Priority machinery supplement 007

| Status | Requested asset | Primary ID | Evidence |
|---|---|---|---|
| ✅ | Embernickel welding clamp | PMC-000135 | [Priority machinery supplement 007](docs/assets/priority_machinery_status_007.md) |
| ✅ | Mineral exploration drill rig | PMC-000136 | [Priority machinery supplement 007](docs/assets/priority_machinery_status_007.md) |
| ✅ | Mine ventilation fan and duct exterior | PMC-000137 | [Priority machinery supplement 007](docs/assets/priority_machinery_status_007.md) |

Latest checked primary count: **3001**. These checked rows are no longer in the pending queue. Older planning counts above are historical.


## Verified active-queue batch — Priority food dishes 101–200

| Status | Requested asset | Primary ID | Evidence |
|---|---|---|---|
| ✅ | Poha | PFD-000101 | [Priority food dishes 101–200](docs/assets/priority_food_status_101_200.md) |
| ✅ | Bhutte ka kees | PFD-000102 | [Priority food dishes 101–200](docs/assets/priority_food_status_101_200.md) |
| ✅ | Dal bafla | PFD-000103 | [Priority food dishes 101–200](docs/assets/priority_food_status_101_200.md) |
| ✅ | Bafla | PFD-000104 | [Priority food dishes 101–200](docs/assets/priority_food_status_101_200.md) |
| ✅ | Mawa bati | PFD-000105 | [Priority food dishes 101–200](docs/assets/priority_food_status_101_200.md) |
| ✅ | Indori sev | PFD-000106 | [Priority food dishes 101–200](docs/assets/priority_food_status_101_200.md) |
| ✅ | Khopra patties | PFD-000107 | [Priority food dishes 101–200](docs/assets/priority_food_status_101_200.md) |
| ✅ | Chakki ki shaak | PFD-000108 | [Priority food dishes 101–200](docs/assets/priority_food_status_101_200.md) |
| ✅ | Litti chokha | PFD-000109 | [Priority food dishes 101–200](docs/assets/priority_food_status_101_200.md) |
| ✅ | Sattu paratha | PFD-000110 | [Priority food dishes 101–200](docs/assets/priority_food_status_101_200.md) |
| ✅ | Thekua | PFD-000111 | [Priority food dishes 101–200](docs/assets/priority_food_status_101_200.md) |
| ✅ | Dhuskha | PFD-000112 | [Priority food dishes 101–200](docs/assets/priority_food_status_101_200.md) |
| ✅ | Pitha Assamese | PFD-000113 | [Priority food dishes 101–200](docs/assets/priority_food_status_101_200.md) |
| ✅ | Khar | PFD-000114 | [Priority food dishes 101–200](docs/assets/priority_food_status_101_200.md) |
| ✅ | Masor tenga | PFD-000115 | [Priority food dishes 101–200](docs/assets/priority_food_status_101_200.md) |
| ✅ | Aloo pitika | PFD-000116 | [Priority food dishes 101–200](docs/assets/priority_food_status_101_200.md) |
| ✅ | Bamboo shoot pickle | PFD-000117 | [Priority food dishes 101–200](docs/assets/priority_food_status_101_200.md) |
| ✅ | Smoked pork with bamboo shoot | PFD-000118 | [Priority food dishes 101–200](docs/assets/priority_food_status_101_200.md) |
| ✅ | Eromba | PFD-000119 | [Priority food dishes 101–200](docs/assets/priority_food_status_101_200.md) |
| ✅ | Singju | PFD-000120 | [Priority food dishes 101–200](docs/assets/priority_food_status_101_200.md) |
| ✅ | Jadoh | PFD-000121 | [Priority food dishes 101–200](docs/assets/priority_food_status_101_200.md) |
| ✅ | Tungrymbai | PFD-000122 | [Priority food dishes 101–200](docs/assets/priority_food_status_101_200.md) |
| ✅ | Northeastern momos | PFD-000123 | [Priority food dishes 101–200](docs/assets/priority_food_status_101_200.md) |
| ✅ | Northeastern thukpa | PFD-000124 | [Priority food dishes 101–200](docs/assets/priority_food_status_101_200.md) |
| ✅ | Sel roti | PFD-000125 | [Priority food dishes 101–200](docs/assets/priority_food_status_101_200.md) |
| ✅ | Pizza margherita | PFD-000126 | [Priority food dishes 101–200](docs/assets/priority_food_status_101_200.md) |
| ✅ | Pizza marinara | PFD-000127 | [Priority food dishes 101–200](docs/assets/priority_food_status_101_200.md) |
| ✅ | Pizza quattro formaggi | PFD-000128 | [Priority food dishes 101–200](docs/assets/priority_food_status_101_200.md) |
| ✅ | Pizza diavola | PFD-000129 | [Priority food dishes 101–200](docs/assets/priority_food_status_101_200.md) |
| ✅ | Spaghetti carbonara | PFD-000130 | [Priority food dishes 101–200](docs/assets/priority_food_status_101_200.md) |
| ✅ | Spaghetti bolognese | PFD-000131 | [Priority food dishes 101–200](docs/assets/priority_food_status_101_200.md) |
| ✅ | Lasagna | PFD-000132 | [Priority food dishes 101–200](docs/assets/priority_food_status_101_200.md) |
| ✅ | Pasta arrabbiata | PFD-000133 | [Priority food dishes 101–200](docs/assets/priority_food_status_101_200.md) |
| ✅ | Pasta pesto | PFD-000134 | [Priority food dishes 101–200](docs/assets/priority_food_status_101_200.md) |
| ✅ | Pasta alla norma | PFD-000135 | [Priority food dishes 101–200](docs/assets/priority_food_status_101_200.md) |
| ✅ | Risotto alla milanese | PFD-000136 | [Priority food dishes 101–200](docs/assets/priority_food_status_101_200.md) |
| ✅ | Risotto ai funghi | PFD-000137 | [Priority food dishes 101–200](docs/assets/priority_food_status_101_200.md) |
| ✅ | Gnocchi | PFD-000138 | [Priority food dishes 101–200](docs/assets/priority_food_status_101_200.md) |
| ✅ | Spinach ricotta ravioli | PFD-000139 | [Priority food dishes 101–200](docs/assets/priority_food_status_101_200.md) |
| ✅ | Tortellini in brodo | PFD-000140 | [Priority food dishes 101–200](docs/assets/priority_food_status_101_200.md) |
| ✅ | Focaccia | PFD-000141 | [Priority food dishes 101–200](docs/assets/priority_food_status_101_200.md) |
| ✅ | Bruschetta | PFD-000142 | [Priority food dishes 101–200](docs/assets/priority_food_status_101_200.md) |
| ✅ | Caprese salad | PFD-000143 | [Priority food dishes 101–200](docs/assets/priority_food_status_101_200.md) |
| ✅ | Minestrone | PFD-000144 | [Priority food dishes 101–200](docs/assets/priority_food_status_101_200.md) |
| ✅ | Osso buco | PFD-000145 | [Priority food dishes 101–200](docs/assets/priority_food_status_101_200.md) |
| ✅ | Arancini | PFD-000146 | [Priority food dishes 101–200](docs/assets/priority_food_status_101_200.md) |
| ✅ | Parmigiana di melanzane | PFD-000147 | [Priority food dishes 101–200](docs/assets/priority_food_status_101_200.md) |
| ✅ | Tiramisu | PFD-000148 | [Priority food dishes 101–200](docs/assets/priority_food_status_101_200.md) |
| ✅ | Panna cotta | PFD-000149 | [Priority food dishes 101–200](docs/assets/priority_food_status_101_200.md) |
| ✅ | Gelato | PFD-000150 | [Priority food dishes 101–200](docs/assets/priority_food_status_101_200.md) |
| ✅ | Baguette | PFD-000151 | [Priority food dishes 101–200](docs/assets/priority_food_status_101_200.md) |
| ✅ | Croissant | PFD-000152 | [Priority food dishes 101–200](docs/assets/priority_food_status_101_200.md) |
| ✅ | Pain au chocolat | PFD-000153 | [Priority food dishes 101–200](docs/assets/priority_food_status_101_200.md) |
| ✅ | Quiche lorraine | PFD-000154 | [Priority food dishes 101–200](docs/assets/priority_food_status_101_200.md) |
| ✅ | Ratatouille | PFD-000155 | [Priority food dishes 101–200](docs/assets/priority_food_status_101_200.md) |
| ✅ | Bouillabaisse | PFD-000156 | [Priority food dishes 101–200](docs/assets/priority_food_status_101_200.md) |
| ✅ | Coq au vin | PFD-000157 | [Priority food dishes 101–200](docs/assets/priority_food_status_101_200.md) |
| ✅ | Boeuf bourguignon | PFD-000158 | [Priority food dishes 101–200](docs/assets/priority_food_status_101_200.md) |
| ✅ | Cassoulet | PFD-000159 | [Priority food dishes 101–200](docs/assets/priority_food_status_101_200.md) |
| ✅ | French onion soup | PFD-000160 | [Priority food dishes 101–200](docs/assets/priority_food_status_101_200.md) |
| ✅ | Nicoise salad | PFD-000161 | [Priority food dishes 101–200](docs/assets/priority_food_status_101_200.md) |
| ✅ | Steak frites | PFD-000162 | [Priority food dishes 101–200](docs/assets/priority_food_status_101_200.md) |
| ✅ | Croque monsieur | PFD-000163 | [Priority food dishes 101–200](docs/assets/priority_food_status_101_200.md) |
| ✅ | Croque madame | PFD-000164 | [Priority food dishes 101–200](docs/assets/priority_food_status_101_200.md) |
| ✅ | Crepes | PFD-000165 | [Priority food dishes 101–200](docs/assets/priority_food_status_101_200.md) |
| ✅ | Galette bretonne | PFD-000166 | [Priority food dishes 101–200](docs/assets/priority_food_status_101_200.md) |
| ✅ | Souffle | PFD-000167 | [Priority food dishes 101–200](docs/assets/priority_food_status_101_200.md) |
| ✅ | Gratin dauphinois | PFD-000168 | [Priority food dishes 101–200](docs/assets/priority_food_status_101_200.md) |
| ✅ | Confit de canard | PFD-000169 | [Priority food dishes 101–200](docs/assets/priority_food_status_101_200.md) |
| ✅ | Tarte tatin | PFD-000170 | [Priority food dishes 101–200](docs/assets/priority_food_status_101_200.md) |
| ✅ | Macaron | PFD-000171 | [Priority food dishes 101–200](docs/assets/priority_food_status_101_200.md) |
| ✅ | Eclair | PFD-000172 | [Priority food dishes 101–200](docs/assets/priority_food_status_101_200.md) |
| ✅ | Madeleine | PFD-000173 | [Priority food dishes 101–200](docs/assets/priority_food_status_101_200.md) |
| ✅ | Creme brulee | PFD-000174 | [Priority food dishes 101–200](docs/assets/priority_food_status_101_200.md) |
| ✅ | Profiteroles | PFD-000175 | [Priority food dishes 101–200](docs/assets/priority_food_status_101_200.md) |
| ✅ | Paella valenciana | PFD-000176 | [Priority food dishes 101–200](docs/assets/priority_food_status_101_200.md) |
| ✅ | Seafood paella | PFD-000177 | [Priority food dishes 101–200](docs/assets/priority_food_status_101_200.md) |
| ✅ | Tortilla espanola | PFD-000178 | [Priority food dishes 101–200](docs/assets/priority_food_status_101_200.md) |
| ✅ | Patatas bravas | PFD-000179 | [Priority food dishes 101–200](docs/assets/priority_food_status_101_200.md) |
| ✅ | Gazpacho | PFD-000180 | [Priority food dishes 101–200](docs/assets/priority_food_status_101_200.md) |
| ✅ | Salmorejo | PFD-000181 | [Priority food dishes 101–200](docs/assets/priority_food_status_101_200.md) |
| ✅ | Croquetas | PFD-000182 | [Priority food dishes 101–200](docs/assets/priority_food_status_101_200.md) |
| ✅ | Churros con chocolate | PFD-000183 | [Priority food dishes 101–200](docs/assets/priority_food_status_101_200.md) |
| ✅ | Pan con tomate | PFD-000184 | [Priority food dishes 101–200](docs/assets/priority_food_status_101_200.md) |
| ✅ | Pulpo a la gallega | PFD-000185 | [Priority food dishes 101–200](docs/assets/priority_food_status_101_200.md) |
| ✅ | Fabada asturiana | PFD-000186 | [Priority food dishes 101–200](docs/assets/priority_food_status_101_200.md) |
| ✅ | Pisto manchego | PFD-000187 | [Priority food dishes 101–200](docs/assets/priority_food_status_101_200.md) |
| ✅ | Gambas al ajillo | PFD-000188 | [Priority food dishes 101–200](docs/assets/priority_food_status_101_200.md) |
| ✅ | Bacalao al pil pil | PFD-000189 | [Priority food dishes 101–200](docs/assets/priority_food_status_101_200.md) |
| ✅ | Empanada gallega | PFD-000190 | [Priority food dishes 101–200](docs/assets/priority_food_status_101_200.md) |
| ✅ | Arroz negro | PFD-000191 | [Priority food dishes 101–200](docs/assets/priority_food_status_101_200.md) |
| ✅ | Bacalao a bras | PFD-000192 | [Priority food dishes 101–200](docs/assets/priority_food_status_101_200.md) |
| ✅ | Caldo verde | PFD-000193 | [Priority food dishes 101–200](docs/assets/priority_food_status_101_200.md) |
| ✅ | Francesinha | PFD-000194 | [Priority food dishes 101–200](docs/assets/priority_food_status_101_200.md) |
| ✅ | Pastel de nata | PFD-000195 | [Priority food dishes 101–200](docs/assets/priority_food_status_101_200.md) |
| ✅ | Arroz de pato | PFD-000196 | [Priority food dishes 101–200](docs/assets/priority_food_status_101_200.md) |
| ✅ | Cataplana de marisco | PFD-000197 | [Priority food dishes 101–200](docs/assets/priority_food_status_101_200.md) |
| ✅ | Bifana | PFD-000198 | [Priority food dishes 101–200](docs/assets/priority_food_status_101_200.md) |
| ✅ | Piri piri chicken | PFD-000199 | [Priority food dishes 101–200](docs/assets/priority_food_status_101_200.md) |
| ✅ | Queijadas | PFD-000200 | [Priority food dishes 101–200](docs/assets/priority_food_status_101_200.md) |

Latest checked primary count: **3101**. These checked rows are no longer in the pending queue. Older planning counts above are historical.


## Verified active-queue batch — Priority food dishes 201–300

| Status | Requested asset | Primary ID | Evidence |
|---|---|---|---|
| ✅ | Fish and chips | PFD-000201 | [Priority food dishes 201–300](docs/assets/priority_food_status_201_300.md) |
| ✅ | Shepherds pie | PFD-000202 | [Priority food dishes 201–300](docs/assets/priority_food_status_201_300.md) |
| ✅ | Full English breakfast | PFD-000204 | [Priority food dishes 201–300](docs/assets/priority_food_status_201_300.md) |
| ✅ | Bangers and mash | PFD-000205 | [Priority food dishes 201–300](docs/assets/priority_food_status_201_300.md) |
| ✅ | Yorkshire pudding | PFD-000206 | [Priority food dishes 201–300](docs/assets/priority_food_status_201_300.md) |
| ✅ | Beef Wellington | PFD-000207 | [Priority food dishes 201–300](docs/assets/priority_food_status_201_300.md) |
| ✅ | Cornish pasty | PFD-000208 | [Priority food dishes 201–300](docs/assets/priority_food_status_201_300.md) |
| ✅ | Scotch egg | PFD-000209 | [Priority food dishes 201–300](docs/assets/priority_food_status_201_300.md) |
| ✅ | Toad in the hole | PFD-000210 | [Priority food dishes 201–300](docs/assets/priority_food_status_201_300.md) |
| ✅ | Sunday roast | PFD-000211 | [Priority food dishes 201–300](docs/assets/priority_food_status_201_300.md) |
| ✅ | Welsh rarebit | PFD-000213 | [Priority food dishes 201–300](docs/assets/priority_food_status_201_300.md) |
| ✅ | Irish stew | PFD-000214 | [Priority food dishes 201–300](docs/assets/priority_food_status_201_300.md) |
| ✅ | Colcannon | PFD-000215 | [Priority food dishes 201–300](docs/assets/priority_food_status_201_300.md) |
| ✅ | Irish soda bread | PFD-000216 | [Priority food dishes 201–300](docs/assets/priority_food_status_201_300.md) |
| ✅ | Haggis | PFD-000217 | [Priority food dishes 201–300](docs/assets/priority_food_status_201_300.md) |
| ✅ | Cullen skink | PFD-000218 | [Priority food dishes 201–300](docs/assets/priority_food_status_201_300.md) |
| ✅ | Smorrebrod | PFD-000219 | [Priority food dishes 201–300](docs/assets/priority_food_status_201_300.md) |
| ✅ | Swedish meatballs | PFD-000220 | [Priority food dishes 201–300](docs/assets/priority_food_status_201_300.md) |
| ✅ | Gravlax | PFD-000221 | [Priority food dishes 201–300](docs/assets/priority_food_status_201_300.md) |
| ✅ | Karelian pasty | PFD-000222 | [Priority food dishes 201–300](docs/assets/priority_food_status_201_300.md) |
| ✅ | Nordic rye bread | PFD-000223 | [Priority food dishes 201–300](docs/assets/priority_food_status_201_300.md) |
| ✅ | Nordic cinnamon bun | PFD-000224 | [Priority food dishes 201–300](docs/assets/priority_food_status_201_300.md) |
| ✅ | Apple crumble | PFD-000225 | [Priority food dishes 201–300](docs/assets/priority_food_status_201_300.md) |
| ✅ | Cheeseburger | PFD-000226 | [Priority food dishes 201–300](docs/assets/priority_food_status_201_300.md) |
| ✅ | Hamburger | PFD-000227 | [Priority food dishes 201–300](docs/assets/priority_food_status_201_300.md) |
| ✅ | Hot dog | PFD-000228 | [Priority food dishes 201–300](docs/assets/priority_food_status_201_300.md) |
| ✅ | Barbecue brisket | PFD-000229 | [Priority food dishes 201–300](docs/assets/priority_food_status_201_300.md) |
| ✅ | Pulled pork sandwich | PFD-000230 | [Priority food dishes 201–300](docs/assets/priority_food_status_201_300.md) |
| ✅ | Buffalo wings | PFD-000231 | [Priority food dishes 201–300](docs/assets/priority_food_status_201_300.md) |
| ✅ | Mac and cheese | PFD-000232 | [Priority food dishes 201–300](docs/assets/priority_food_status_201_300.md) |
| ✅ | Clam chowder | PFD-000233 | [Priority food dishes 201–300](docs/assets/priority_food_status_201_300.md) |
| ✅ | New England lobster roll | PFD-000234 | [Priority food dishes 201–300](docs/assets/priority_food_status_201_300.md) |
| ✅ | Cajun jambalaya | PFD-000235 | [Priority food dishes 201–300](docs/assets/priority_food_status_201_300.md) |
| ✅ | Gumbo | PFD-000236 | [Priority food dishes 201–300](docs/assets/priority_food_status_201_300.md) |
| ✅ | Shrimp and grits | PFD-000237 | [Priority food dishes 201–300](docs/assets/priority_food_status_201_300.md) |
| ✅ | Cornbread | PFD-000238 | [Priority food dishes 201–300](docs/assets/priority_food_status_201_300.md) |
| ✅ | Biscuits and gravy | PFD-000239 | [Priority food dishes 201–300](docs/assets/priority_food_status_201_300.md) |
| ✅ | Chicken fried steak | PFD-000240 | [Priority food dishes 201–300](docs/assets/priority_food_status_201_300.md) |
| ✅ | Maple syrup pancakes | PFD-000241 | [Priority food dishes 201–300](docs/assets/priority_food_status_201_300.md) |
| ✅ | Waffles | PFD-000242 | [Priority food dishes 201–300](docs/assets/priority_food_status_201_300.md) |
| ✅ | American apple pie | PFD-000243 | [Priority food dishes 201–300](docs/assets/priority_food_status_201_300.md) |
| ✅ | Pecan pie | PFD-000244 | [Priority food dishes 201–300](docs/assets/priority_food_status_201_300.md) |
| ✅ | Pumpkin pie | PFD-000245 | [Priority food dishes 201–300](docs/assets/priority_food_status_201_300.md) |
| ✅ | Poutine | PFD-000246 | [Priority food dishes 201–300](docs/assets/priority_food_status_201_300.md) |
| ✅ | Montreal smoked meat sandwich | PFD-000247 | [Priority food dishes 201–300](docs/assets/priority_food_status_201_300.md) |
| ✅ | Butter tart | PFD-000248 | [Priority food dishes 201–300](docs/assets/priority_food_status_201_300.md) |
| ✅ | Nanaimo bar | PFD-000249 | [Priority food dishes 201–300](docs/assets/priority_food_status_201_300.md) |
| ✅ | Tourtiere | PFD-000250 | [Priority food dishes 201–300](docs/assets/priority_food_status_201_300.md) |
| ✅ | Tacos al pastor | PFD-000251 | [Priority food dishes 201–300](docs/assets/priority_food_status_201_300.md) |
| ✅ | Tacos de carnitas | PFD-000252 | [Priority food dishes 201–300](docs/assets/priority_food_status_201_300.md) |
| ✅ | Tacos de barbacoa | PFD-000253 | [Priority food dishes 201–300](docs/assets/priority_food_status_201_300.md) |
| ✅ | Tacos de pescado | PFD-000254 | [Priority food dishes 201–300](docs/assets/priority_food_status_201_300.md) |
| ✅ | Quesadilla | PFD-000255 | [Priority food dishes 201–300](docs/assets/priority_food_status_201_300.md) |
| ✅ | Enchiladas verdes | PFD-000256 | [Priority food dishes 201–300](docs/assets/priority_food_status_201_300.md) |
| ✅ | Chilaquiles | PFD-000258 | [Priority food dishes 201–300](docs/assets/priority_food_status_201_300.md) |
| ✅ | Tamales | PFD-000259 | [Priority food dishes 201–300](docs/assets/priority_food_status_201_300.md) |
| ✅ | Pozole | PFD-000260 | [Priority food dishes 201–300](docs/assets/priority_food_status_201_300.md) |
| ✅ | Menudo | PFD-000261 | [Priority food dishes 201–300](docs/assets/priority_food_status_201_300.md) |
| ✅ | Mole poblano | PFD-000262 | [Priority food dishes 201–300](docs/assets/priority_food_status_201_300.md) |
| ✅ | Chiles rellenos | PFD-000263 | [Priority food dishes 201–300](docs/assets/priority_food_status_201_300.md) |
| ✅ | Elote | PFD-000264 | [Priority food dishes 201–300](docs/assets/priority_food_status_201_300.md) |
| ✅ | Esquites | PFD-000265 | [Priority food dishes 201–300](docs/assets/priority_food_status_201_300.md) |
| ✅ | Tostadas | PFD-000266 | [Priority food dishes 201–300](docs/assets/priority_food_status_201_300.md) |
| ✅ | Sopes | PFD-000267 | [Priority food dishes 201–300](docs/assets/priority_food_status_201_300.md) |
| ✅ | Gorditas | PFD-000268 | [Priority food dishes 201–300](docs/assets/priority_food_status_201_300.md) |
| ✅ | Huaraches | PFD-000269 | [Priority food dishes 201–300](docs/assets/priority_food_status_201_300.md) |
| ✅ | Cochinita pibil | PFD-000270 | [Priority food dishes 201–300](docs/assets/priority_food_status_201_300.md) |
| ✅ | Birria | PFD-000271 | [Priority food dishes 201–300](docs/assets/priority_food_status_201_300.md) |
| ✅ | Arroz rojo | PFD-000272 | [Priority food dishes 201–300](docs/assets/priority_food_status_201_300.md) |
| ✅ | Frijoles refritos | PFD-000273 | [Priority food dishes 201–300](docs/assets/priority_food_status_201_300.md) |
| ✅ | Pupusas | PFD-000274 | [Priority food dishes 201–300](docs/assets/priority_food_status_201_300.md) |
| ✅ | Gallo pinto | PFD-000275 | [Priority food dishes 201–300](docs/assets/priority_food_status_201_300.md) |
| ✅ | Feijoada | PFD-000276 | [Priority food dishes 201–300](docs/assets/priority_food_status_201_300.md) |
| ✅ | Pao de queijo | PFD-000277 | [Priority food dishes 201–300](docs/assets/priority_food_status_201_300.md) |
| ✅ | Moqueca | PFD-000278 | [Priority food dishes 201–300](docs/assets/priority_food_status_201_300.md) |
| ✅ | Coxinha | PFD-000279 | [Priority food dishes 201–300](docs/assets/priority_food_status_201_300.md) |
| ✅ | Acaraje | PFD-000280 | [Priority food dishes 201–300](docs/assets/priority_food_status_201_300.md) |
| ✅ | Brigadeiro | PFD-000281 | [Priority food dishes 201–300](docs/assets/priority_food_status_201_300.md) |
| ✅ | Argentine asado | PFD-000282 | [Priority food dishes 201–300](docs/assets/priority_food_status_201_300.md) |
| ✅ | Argentine empanadas | PFD-000283 | [Priority food dishes 201–300](docs/assets/priority_food_status_201_300.md) |
| ✅ | Chimichurri steak | PFD-000284 | [Priority food dishes 201–300](docs/assets/priority_food_status_201_300.md) |
| ✅ | Locro | PFD-000285 | [Priority food dishes 201–300](docs/assets/priority_food_status_201_300.md) |
| ✅ | Peruvian ceviche | PFD-000286 | [Priority food dishes 201–300](docs/assets/priority_food_status_201_300.md) |
| ✅ | Lomo saltado | PFD-000287 | [Priority food dishes 201–300](docs/assets/priority_food_status_201_300.md) |
| ✅ | Aji de gallina | PFD-000288 | [Priority food dishes 201–300](docs/assets/priority_food_status_201_300.md) |
| ✅ | Arepas | PFD-000289 | [Priority food dishes 201–300](docs/assets/priority_food_status_201_300.md) |
| ✅ | Bandeja paisa | PFD-000290 | [Priority food dishes 201–300](docs/assets/priority_food_status_201_300.md) |
| ✅ | Jollof rice | PFD-000291 | [Priority food dishes 201–300](docs/assets/priority_food_status_201_300.md) |
| ✅ | Egusi soup | PFD-000292 | [Priority food dishes 201–300](docs/assets/priority_food_status_201_300.md) |
| ✅ | Fufu | PFD-000293 | [Priority food dishes 201–300](docs/assets/priority_food_status_201_300.md) |
| ✅ | Suya | PFD-000294 | [Priority food dishes 201–300](docs/assets/priority_food_status_201_300.md) |
| ✅ | Injera | PFD-000295 | [Priority food dishes 201–300](docs/assets/priority_food_status_201_300.md) |
| ✅ | Doro wat | PFD-000296 | [Priority food dishes 201–300](docs/assets/priority_food_status_201_300.md) |
| ✅ | Shiro wat | PFD-000297 | [Priority food dishes 201–300](docs/assets/priority_food_status_201_300.md) |
| ✅ | Chicken tagine | PFD-000298 | [Priority food dishes 201–300](docs/assets/priority_food_status_201_300.md) |
| ✅ | Moroccan couscous | PFD-000299 | [Priority food dishes 201–300](docs/assets/priority_food_status_201_300.md) |
| ✅ | Bobotie | PFD-000300 | [Priority food dishes 201–300](docs/assets/priority_food_status_201_300.md) |
| ✅ Reuse | Cottage pie | PFD-000202 | Same mashed potato crust serving; beef/lamb recipe difference invisible. |
| ✅ Reuse | British chicken tikka masala | PFD-000004 | Same visible chicken in orange/red sauce; separate recipe. |
| ✅ Reuse | Enchiladas rojas | PFD-000256 | Same rolled tortilla geometry, sauce color variant; separate recipe. |

Latest checked primary count: **3198**. These checked rows are no longer in the pending queue. Older planning counts above are historical.


## Verified active-queue batch — Priority husbandry and farm field modules 005–006

| Status | Requested asset | Primary ID | Evidence |
|---|---|---|---|
| ✅ | Turkey range shelter | PBL-000092 | [Priority husbandry and farm field modules 005–006](docs/assets/priority_commercial_status_005_006.md) |
| ✅ | Turkey breeding and nesting paddock | PBL-000093 | [Priority husbandry and farm field modules 005–006](docs/assets/priority_commercial_status_005_006.md) |
| ✅ | Quail multi-tier rearing enclosure | PBL-000094 | [Priority husbandry and farm field modules 005–006](docs/assets/priority_commercial_status_005_006.md) |
| ✅ | Guinea fowl roost and shelter | PBL-000095 | [Priority husbandry and farm field modules 005–006](docs/assets/priority_commercial_status_005_006.md) |
| ✅ | Pigeon loft and nesting tower | PBL-000096 | [Priority husbandry and farm field modules 005–006](docs/assets/priority_commercial_status_005_006.md) |
| ✅ | Peafowl aviary and display habitat | PBL-000097 | [Priority husbandry and farm field modules 005–006](docs/assets/priority_commercial_status_005_006.md) |
| ✅ | Ostrich fenced paddock and shade | PBL-000098 | [Priority husbandry and farm field modules 005–006](docs/assets/priority_commercial_status_005_006.md) |
| ✅ | Mobile pasture poultry tractor coop | PBL-000099 | [Priority husbandry and farm field modules 005–006](docs/assets/priority_commercial_status_005_006.md) |
| ✅ | Chick brooder heat shelter | PBL-000100 | [Priority husbandry and farm field modules 005–006](docs/assets/priority_commercial_status_005_006.md) |
| ✅ | Poultry quarantine isolation pen | PBL-000101 | [Priority husbandry and farm field modules 005–006](docs/assets/priority_commercial_status_005_006.md) |
| ✅ | Predator-resistant run and mesh fencing | PBL-000102 | [Priority husbandry and farm field modules 005–006](docs/assets/priority_commercial_status_005_006.md) |
| ✅ | Poultry dust-bath and enrichment station | PBL-000103 | [Priority husbandry and farm field modules 005–006](docs/assets/priority_commercial_status_005_006.md) |
| ✅ | Rotational grazing paddock | PBL-000104 | [Priority husbandry and farm field modules 005–006](docs/assets/priority_commercial_status_005_006.md) |
| ✅ | Shearing and wool sorting yard | PBL-000105 | [Priority husbandry and farm field modules 005–006](docs/assets/priority_commercial_status_005_006.md) |
| ✅ | Veterinary field clinic exterior | PBL-000106 | [Priority husbandry and farm field modules 005–006](docs/assets/priority_commercial_status_005_006.md) |
| ✅ | Livestock market pen and inspection gate | PBL-000107 | [Priority husbandry and farm field modules 005–006](docs/assets/priority_commercial_status_005_006.md) |
| ✅ | Greenhouse exterior | PBL-000108 | [Priority husbandry and farm field modules 005–006](docs/assets/priority_commercial_status_005_006.md) |
| ✅ | Protected vegetable polytunnel | PBL-000109 | [Priority husbandry and farm field modules 005–006](docs/assets/priority_commercial_status_005_006.md) |
| ✅ | Orchard nursery | PBL-000110 | [Priority husbandry and farm field modules 005–006](docs/assets/priority_commercial_status_005_006.md) |
| ✅ | Threshing and winnowing yard | PBL-000111 | [Priority husbandry and farm field modules 005–006](docs/assets/priority_commercial_status_005_006.md) |
| ✅ | Lumber seasoning yard | PBL-000112 | [Priority husbandry and farm field modules 005–006](docs/assets/priority_commercial_status_005_006.md) |
| ✅ | Sugarcane irrigated field module | PBL-000113 | [Priority husbandry and farm field modules 005–006](docs/assets/priority_commercial_status_005_006.md) |
| ✅ | Rice paddy field module | PBL-000114 | [Priority husbandry and farm field modules 005–006](docs/assets/priority_commercial_status_005_006.md) |
| ✅ | Wheat dryland field module | PBL-000115 | [Priority husbandry and farm field modules 005–006](docs/assets/priority_commercial_status_005_006.md) |
| ✅ | Maize row-crop field module | PBL-000116 | [Priority husbandry and farm field modules 005–006](docs/assets/priority_commercial_status_005_006.md) |
| ✅ | Millet and sorghum dryland field module | PBL-000117 | [Priority husbandry and farm field modules 005–006](docs/assets/priority_commercial_status_005_006.md) |
| ✅ | Pulse and legume rotation field | PBL-000118 | [Priority husbandry and farm field modules 005–006](docs/assets/priority_commercial_status_005_006.md) |
| ✅ | Mustard and oilseed field | PBL-000119 | [Priority husbandry and farm field modules 005–006](docs/assets/priority_commercial_status_005_006.md) |
| ✅ | Vegetable market-garden beds | PBL-000120 | [Priority husbandry and farm field modules 005–006](docs/assets/priority_commercial_status_005_006.md) |
| ✅ | Potato ridge field | PBL-000121 | [Priority husbandry and farm field modules 005–006](docs/assets/priority_commercial_status_005_006.md) |
| ✅ | Onion and garlic field | PBL-000122 | [Priority husbandry and farm field modules 005–006](docs/assets/priority_commercial_status_005_006.md) |
| ✅ | Spice and herb nursery | PBL-000123 | [Priority husbandry and farm field modules 005–006](docs/assets/priority_commercial_status_005_006.md) |
| ✅ | Banana plantation module | PBL-000124 | [Priority husbandry and farm field modules 005–006](docs/assets/priority_commercial_status_005_006.md) |
| ✅ | Coconut grove module | PBL-000125 | [Priority husbandry and farm field modules 005–006](docs/assets/priority_commercial_status_005_006.md) |
| ✅ | Mango orchard module | PBL-000126 | [Priority husbandry and farm field modules 005–006](docs/assets/priority_commercial_status_005_006.md) |
| ✅ | Tea estate field module | PBL-000127 | [Priority husbandry and farm field modules 005–006](docs/assets/priority_commercial_status_005_006.md) |
| ✅ | Coffee plantation module | PBL-000128 | [Priority husbandry and farm field modules 005–006](docs/assets/priority_commercial_status_005_006.md) |
| ✅ | Cocoa plantation module | PBL-000129 | [Priority husbandry and farm field modules 005–006](docs/assets/priority_commercial_status_005_006.md) |
| ✅ | Olive grove module | PBL-000130 | [Priority husbandry and farm field modules 005–006](docs/assets/priority_commercial_status_005_006.md) |
| ✅ | Grape vineyard module | PBL-000131 | [Priority husbandry and farm field modules 005–006](docs/assets/priority_commercial_status_005_006.md) |
| ✅ | Sugar beet field module | PBL-000132 | [Priority husbandry and farm field modules 005–006](docs/assets/priority_commercial_status_005_006.md) |
| ✅ Reuse | Emu fenced paddock and shade | PBL-000098 | same large-bird paddock and shade architecture; species-specific simulation separate; avoid duplicate form. |
| ✅ Reuse | Animal quarantine enclosure | PBL-000101 | same quarantine fenced enclosure exterior; broader animal species scale/conditions require validation. |
| ✅ Reuse | Fish hatchery or managed pond | BLD-000611 | existing River Fish Hatchery visual is one valid hatchery exterior; pond-specific terrain/module still separate. |
| ✅ Reuse | Livestock auction and inspection yard | PBL-000107 | same livestock inspection and market pens exterior; gameplay auction distinct. |

Latest checked primary count: **3239**. These checked rows are no longer in the pending queue. Older planning counts above are historical.


## Verified active-queue batch — Priority poultry products and materials 006

| Status | Requested asset | Primary ID | Evidence |
|---|---|---|---|
| ✅ | Fertile chicken egg | PRS-000083 | [Priority poultry products and materials 006](docs/assets/priority_resources_status_006.md) |
| ✅ | Goose egg | PRS-000084 | [Priority poultry products and materials 006](docs/assets/priority_resources_status_006.md) |
| ✅ | Turkey egg | PRS-000085 | [Priority poultry products and materials 006](docs/assets/priority_resources_status_006.md) |
| ✅ | Quail egg | PRS-000086 | [Priority poultry products and materials 006](docs/assets/priority_resources_status_006.md) |
| ✅ | Ostrich egg | PRS-000087 | [Priority poultry products and materials 006](docs/assets/priority_resources_status_006.md) |
| ✅ | Hatching egg tray | PRS-000088 | [Priority poultry products and materials 006](docs/assets/priority_resources_status_006.md) |
| ✅ | Day-old chick crate | PRS-000089 | [Priority poultry products and materials 006](docs/assets/priority_resources_status_006.md) |
| ✅ | Chicken feed grain mix | PRS-000090 | [Priority poultry products and materials 006](docs/assets/priority_resources_status_006.md) |
| ✅ | Turkey starter feed | PRS-000091 | [Priority poultry products and materials 006](docs/assets/priority_resources_status_006.md) |
| ✅ | Waterfowl feed pellet | PRS-000092 | [Priority poultry products and materials 006](docs/assets/priority_resources_status_006.md) |
| ✅ | Calcium oyster-shell grit | PRS-000093 | [Priority poultry products and materials 006](docs/assets/priority_resources_status_006.md) |
| ✅ | Poultry bedding straw | PRS-000094 | [Priority poultry products and materials 006](docs/assets/priority_resources_status_006.md) |
| ✅ | Chicken meat carcass product | PRS-000095 | [Priority poultry products and materials 006](docs/assets/priority_resources_status_006.md) |
| ✅ | Turkey meat product | PRS-000096 | [Priority poultry products and materials 006](docs/assets/priority_resources_status_006.md) |
| ✅ | Duck meat product | PRS-000097 | [Priority poultry products and materials 006](docs/assets/priority_resources_status_006.md) |
| ✅ | Poultry feather bundle | PRS-000098 | [Priority poultry products and materials 006](docs/assets/priority_resources_status_006.md) |
| ✅ | Down feather bundle | PRS-000099 | [Priority poultry products and materials 006](docs/assets/priority_resources_status_006.md) |
| ✅ | Poultry manure compost stock | PRS-000100 | [Priority poultry products and materials 006](docs/assets/priority_resources_status_006.md) |
| ✅ | Egg carton pack | PRS-000101 | [Priority poultry products and materials 006](docs/assets/priority_resources_status_006.md) |
| ✅ Reuse | Table chicken egg | PRS-000083 | Shared visually equivalent resource morphology at gameplay scale. Retain independent species/food, fertility, nutrition, supply metadata and possible material/scale variant without adding new primary. |
| ✅ Reuse | Duck egg | PRS-000083 | Shared visually equivalent resource morphology at gameplay scale. Retain independent species/food, fertility, nutrition, supply metadata and possible material/scale variant without adding new primary. |
| ✅ Reuse | Goose meat product | PRS-000097 | Shared visually equivalent resource morphology at gameplay scale. Retain independent species/food, fertility, nutrition, supply metadata and possible material/scale variant without adding new primary. |

Latest checked primary count: **3258**. These checked rows are no longer in the pending queue. Older planning counts above are historical.


## Verified active-queue batch — Priority draft equids 003

| Status | Requested asset | Primary ID | Evidence |
|---|---|---|---|
| ✅ | Domestic horse — rigged adult | PAN-000023 | [Priority draft equids 003](docs/assets/priority_draft_equids_003.md) |
| ✅ | Domestic donkey — rigged adult | PAN-000024 | [Priority draft equids 003](docs/assets/priority_draft_equids_003.md) |
| ✅ | Mule — rigged adult hybrid | PAN-000025 | [Priority draft equids 003](docs/assets/priority_draft_equids_003.md) |
| ✅ Reuse | Domestic horse primary animal model | PAN-000023 | Same verified adult species visual; species behavior and harness fit are separate. |
| ✅ Reuse | Domestic donkey primary animal model | PAN-000024 | Same verified adult species visual; species behavior and harness fit are separate. |

Latest checked primary count: **3261**. These checked rows are no longer in the pending queue. Older planning counts above are historical.


## Verified active-queue batch — Priority draft bovines and small ecology 004

| Status | Requested asset | Primary ID | Evidence |
|---|---|---|---|
| ✅ | Domestic cattle / draft ox — rigged adult | PAN-000026 | [Priority draft bovines and small ecology 004](docs/assets/priority_bovines_ecology_004.md) |
| ✅ | Draft buffalo — rigged adult where appropriate | PAN-000027 | [Priority draft bovines and small ecology 004](docs/assets/priority_bovines_ecology_004.md) |
| ✅ | Glimmerfin shoal | PAN-000028 | [Priority draft bovines and small ecology 004](docs/assets/priority_bovines_ecology_004.md) |
| ✅ | Reefglide ray | PAN-000029 | [Priority draft bovines and small ecology 004](docs/assets/priority_bovines_ecology_004.md) |
| ✅ | Tidehorn crustacean | PAN-000030 | [Priority draft bovines and small ecology 004](docs/assets/priority_bovines_ecology_004.md) |
| ✅ | Silkwing moth | PAN-000031 | [Priority draft bovines and small ecology 004](docs/assets/priority_bovines_ecology_004.md) |
| ✅ | Lanternback beetle | PAN-000032 | [Priority draft bovines and small ecology 004](docs/assets/priority_bovines_ecology_004.md) |
| ✅ | Sparkspine salamander | PAN-000033 | [Priority draft bovines and small ecology 004](docs/assets/priority_bovines_ecology_004.md) |
| ✅ | Pollinating butterfly primary animal model | PAN-000034 | [Priority draft bovines and small ecology 004](docs/assets/priority_bovines_ecology_004.md) |
| ✅ Reuse | Domestic cattle primary animal model | PAN-000026 | Same verified adult species visual; species behavior and harness fit are separate. |
| ✅ Reuse | Domestic camel — rigged adult | FAU-000021 | Existing verified adult Dromedary rig and 15 clips in docs/assets/fauna_status.md; domestic use and harness fit separate. |

Latest checked primary count: **3270**. These checked rows are no longer in the pending queue. Older planning counts above are historical.


## Verified active-queue batch — Priority fictional larger wildlife 005

| Status | Requested asset | Primary ID | Evidence |
|---|---|---|---|
| ✅ | Aetherhorn grazer | PAN-000035 | [Priority fictional larger wildlife 005](docs/assets/priority_fictional_fauna_005.md) |
| ✅ | Stonehoof bison | PAN-000036 | [Priority fictional larger wildlife 005](docs/assets/priority_fictional_fauna_005.md) |
| ✅ | Cloudstep antelope | PAN-000037 | [Priority fictional larger wildlife 005](docs/assets/priority_fictional_fauna_005.md) |
| ✅ | Thundermane elk | PAN-000038 | [Priority fictional larger wildlife 005](docs/assets/priority_fictional_fauna_005.md) |
| ✅ | Mistmane yak | PAN-000039 | [Priority fictional larger wildlife 005](docs/assets/priority_fictional_fauna_005.md) |
| ✅ | Rootsnout boar | PAN-000040 | [Priority fictional larger wildlife 005](docs/assets/priority_fictional_fauna_005.md) |
| ✅ | Bloomtail fox | PAN-000041 | [Priority fictional larger wildlife 005](docs/assets/priority_fictional_fauna_005.md) |
| ✅ | Frostwhisker hare | PAN-000042 | [Priority fictional larger wildlife 005](docs/assets/priority_fictional_fauna_005.md) |

Latest checked primary count: **3278**. These checked rows are no longer in the pending queue. Older planning counts above are historical.


## Verified active-queue batch — Priority medical and utility props 008

| Status | Requested asset | Primary ID | Evidence |
|---|---|---|---|
| ✅ | Medicinal herb drying rack | PMC-000138 | [Priority medical and utility props 008](docs/assets/priority_machinery_status_008.md) |
| ✅ | Bandage and splint supply kit | PMC-000139 | [Priority medical and utility props 008](docs/assets/priority_machinery_status_008.md) |
| ✅ | Caregiver field medical bag | PMC-000140 | [Priority medical and utility props 008](docs/assets/priority_machinery_status_008.md) |
| ✅ | Sterilization and boiling equipment | PMC-000141 | [Priority medical and utility props 008](docs/assets/priority_machinery_status_008.md) |
| ✅ | Surgical and treatment equipment kit | PMC-000142 | [Priority medical and utility props 008](docs/assets/priority_machinery_status_008.md) |
| ✅ | Vaccine cold-chain storage unit | PMC-000143 | [Priority medical and utility props 008](docs/assets/priority_machinery_status_008.md) |
| ✅ | Medical oxygen supply and storage exterior | PMC-000144 | [Priority medical and utility props 008](docs/assets/priority_machinery_status_008.md) |
| ✅ | Medical waste collection container and depot | PMC-000145 | [Priority medical and utility props 008](docs/assets/priority_machinery_status_008.md) |
| ✅ | Power-line pole and underground junction | PMC-000146 | [Priority medical and utility props 008](docs/assets/priority_machinery_status_008.md) |
| ✅ | District battery and microgrid cabinet | PMC-000147 | [Priority medical and utility props 008](docs/assets/priority_machinery_status_008.md) |
| ✅ | Household waste collection point | PMC-000148 | [Priority medical and utility props 008](docs/assets/priority_machinery_status_008.md) |
| ✅ Reuse | Mortar and pestle medicine preparation set | FOD-000016 | Existing checked mortar and pestle primary; static medical reuse, no new mesh needed. |
| ✅ Reuse | Ambulance and patient transfer vehicle | VEH-000070 | Existing checked ambulance patient-transport exterior; no new duplicate vehicle. |
| ✅ Reuse | Village water pump and hand well | BLD-000033 + HUT-000060 | Checked hand-dug well and manual water lift pump exterior components; composite only, no new mesh. |
| ✅ Reuse | Irrigation diversion gate | WTR-000085 | Checked sluice-panel visual acts as diversion gate exterior; hydrology and integration remain pending. |
| ✅ Reuse | Firefighting water cistern | BLD-000080 | Checked water distribution cistern visual; emergency water use is gameplay functionality, no need for new primary unless location-specific silhouette. |
| ✅ Reuse | Weighbridge and cargo inspection gate | INF-000109 | Checked truck weighbridge platform and adjacent booth; inspection-gate functionality/possible attachment pending. |
| ✅ Reuse | Hand-pushed market produce trolley | PMC-000008 | Exact checked hand-pushed produce trolley created in priority machinery farm batch. |
| ✅ Reuse | Poultry egg collection and grading equipment | PMC-000063 + FOD-000053 | Checked egg collection conveyor and egg washing/grading station cover separate exterior components; no duplicate new primary. |

Latest checked primary count: **3289**. These checked rows are no longer in the pending queue. Older planning counts above are historical.


## Verified active-queue batch — Priority wearable and packing supplements 010

| Status | Requested asset | Primary ID | Evidence |
|---|---|---|---|
| ✅ | Compression work socks | WEA-000044 | [Priority wearable and packing supplements 010](docs/assets/priority_wearables_status_010.md) |
| ✅ | Cork footbed sheet | WEA-000081 | [Priority wearable and packing supplements 010](docs/assets/priority_wearables_status_010.md) |
| ✅ | Industrial adhesive container | WEA-000087 | [Priority wearable and packing supplements 010](docs/assets/priority_wearables_status_010.md) |
| ✅ | Silk saree product display | WEA-000101 | [Priority wearable and packing supplements 010](docs/assets/priority_wearables_status_010.md) |
| ✅ | Silk scarf and shawl inventory | WEA-000102 | [Priority wearable and packing supplements 010](docs/assets/priority_wearables_status_010.md) |
| ✅ | Cotton garment bundle | WEA-000103 | [Priority wearable and packing supplements 010](docs/assets/priority_wearables_status_010.md) |
| ✅ | Wool blanket bundle | WEA-000104 | [Priority wearable and packing supplements 010](docs/assets/priority_wearables_status_010.md) |
| ✅ | Jute sack bundle | WEA-000105 | [Priority wearable and packing supplements 010](docs/assets/priority_wearables_status_010.md) |
| ✅ | Coir floor mat | WEA-000106 | [Priority wearable and packing supplements 010](docs/assets/priority_wearables_status_010.md) |
| ✅ | Medical gauze roll | WEA-000107 | [Priority wearable and packing supplements 010](docs/assets/priority_wearables_status_010.md) |
| ✅ Reuse | Combat boots | WEA-000022 | Existing rugged laced marching boot silhouette; no protective performance or combat simulation claim. |
| ✅ Reuse | Chemical-resistant industrial boots | WEA-000011 | Existing sealed tall rubber boot silhouette; material-specific protection and safety unverified. |

Latest checked primary count: **3299**. These checked rows are no longer in the pending queue. Older planning counts above are historical.


## Verified active-queue batch — Priority resources and habitat supplements 007–009

| Status | Requested asset | Primary ID | Evidence |
|---|---|---|---|
| ✅ | Ferracite | PRS-000102 | [Priority resources and habitat supplements 007–009](docs/assets/priority_resources_status_007_009.md) |
| ✅ | Gravemica | PRS-000103 | [Priority resources and habitat supplements 007–009](docs/assets/priority_resources_status_007_009.md) |
| ✅ | Solarium crystal | PRS-000104 | [Priority resources and habitat supplements 007–009](docs/assets/priority_resources_status_007_009.md) |
| ✅ | Frostopal | PRS-000105 | [Priority resources and habitat supplements 007–009](docs/assets/priority_resources_status_007_009.md) |
| ✅ | Starshard titanium | PRS-000106 | [Priority resources and habitat supplements 007–009](docs/assets/priority_resources_status_007_009.md) |
| ✅ | Sisal rope coil | PRS-000107 | [Priority resources and habitat supplements 007–009](docs/assets/priority_resources_status_007_009.md) |
| ✅ | Protective aramid vest textile panel | PRS-000108 | [Priority resources and habitat supplements 007–009](docs/assets/priority_resources_status_007_009.md) |
| ✅ | Geotextile erosion-control roll | PRS-000109 | [Priority resources and habitat supplements 007–009](docs/assets/priority_resources_status_007_009.md) |
| ✅ | Wildlife migration corridor crossing | PRS-000110 | [Priority resources and habitat supplements 007–009](docs/assets/priority_resources_status_007_009.md) |
| ✅ | Soil erosion monitoring plot | PRS-000111 | [Priority resources and habitat supplements 007–009](docs/assets/priority_resources_status_007_009.md) |
| ✅ | Pollinator nesting habitat module | PRS-000112 | [Priority resources and habitat supplements 007–009](docs/assets/priority_resources_status_007_009.md) |
| ✅ | Coastal mangrove restoration nursery | PRS-000113 | [Priority resources and habitat supplements 007–009](docs/assets/priority_resources_status_007_009.md) |
| ✅ | Fish ladder and river passage module | PRS-000114 | [Priority resources and habitat supplements 007–009](docs/assets/priority_resources_status_007_009.md) |
| ✅ | Water-quality sampling station | PRS-000115 | [Priority resources and habitat supplements 007–009](docs/assets/priority_resources_status_007_009.md) |
| ✅ | Beehive and apiary module | PRS-000116 | [Priority resources and habitat supplements 007–009](docs/assets/priority_resources_status_007_009.md) |
| ✅ Reuse | Linen fabric roll | WEA-000076 | WEA-000076 Cotton canvas roll checked in completed assets.md and docs/assets/priority_wearables_status_005_009.md; same fabric roll silhouette can represent linen, canvas tent and sailcloth stock with material metadata or optional color variant, no extra unique primary. |
| ✅ Reuse | Canvas tent fabric roll | WEA-000076 | WEA-000076 Cotton canvas roll checked in completed assets.md and docs/assets/priority_wearables_status_005_009.md; same fabric roll silhouette can represent linen, canvas tent and sailcloth stock with material metadata or optional color variant, no extra unique primary. |
| ✅ Reuse | Sailcloth fabric roll | WEA-000076 | WEA-000076 Cotton canvas roll checked in completed assets.md and docs/assets/priority_wearables_status_005_009.md; same fabric roll silhouette can represent linen, canvas tent and sailcloth stock with material metadata or optional color variant, no extra unique primary. |

Latest checked primary count: **3314**. These checked rows are no longer in the pending queue. Older planning counts above are historical.


## Verified visual reuse reconciliation — priority exterior audit

No new primary counts are added here. Existing checked exterior visual models satisfy the art requirement or provide compatible modular components. Actual facility operation, inventory, climate, seating, resource activity, and composite placement await gameplay integration.

| Status | Requested asset | Existing primary ID | Evidence / visual reuse |
|---|---|---|---|
| ✅ Reuse | Granary with pest-proof exterior | BLD-000024 | Actual status explicitly says raised legs with rodent baffles. |
| ✅ Reuse | Community food preservation house | BLD-000025 | Verified smoke-drying hut has exterior drying rack and chimney. Fermentation variations can use PBL-000031; no new building primary. |
| ✅ Reuse | Livestock watering station | BLD-000059 | Animal watering trough is verified existing visual; use source-specific water equipment as companion. |
| ✅ Reuse | Public bath and washing point | HUT-000020 | Verified communal bathing pool, companion HUT-000018 stone wash basin; exterior composition, no building interior. |
| ✅ Reuse | Stormwater retention basin | BLD-000680 | Verified stormwater storage reservoir exterior; no new visual basin primary. |
| ✅ Reuse | Composting and organics processing site | PBL-000017 | Verified residue composting yard already has bins and piles; general-organics use visually equivalent. |
| ✅ Reuse | River ferry landing and mooring | INF-000059 | Verified stepped stone quay with bollard-like silhouettes; ferry landing external art use. |
| ✅ Reuse | Fishing dock and catch landing | INF-000059 | Same verified waterfront quay exterior; BLD-000109 fish cleaning station companion. |
| ✅ Reuse | Rail freight siding and loading platform | BLD-000766 | Verified rail transfer terminal exterior, optional track INF-000036 stylistic reuse and loading platforms. |
| ✅ Reuse | Bus stop and accessible shelter | INF-000049 | Verified glazed tram shelter/bench/route sign is suitable stop shelter visual; accessibility validation separate. |
| ✅ Reuse | Public market and barter stalls | PBL-000008 | Existing produce market/greengrocer stall exterior, combine existing FOD-000094 street-food stall and village store as appropriate. |
| ✅ Reuse | Merchant warehouse and trading house | BLD-000030 | Verified early trade warehouse, exact building role; trade house alternatives existing BLD-001441. |
| ✅ Reuse | Worker housing row | BLD-000987 | Verified plains worker housing; place independently in row, other verified biome-specific nodes. |
| ✅ Reuse | Electrical engineering test house | BLD-000928 | Verified electricity applied research lab exterior; equivalent test-building art. |
| ✅ Reuse | Electronics research building exterior | BLD-000929 | Verified computing applied research lab exterior; separate electronics research gameplay. |
| ✅ Reuse | Coal washing and grading plant | BLD-000193 | Existing ore washing station and BLD-000194 mineral separation mill art; process-specific machinery simulation separate. |
| ✅ Reuse | Gemstone cutting and grading workshop | BLD-000196 | Verified stone polishing workshop exterior; gemstone sorting abstract and modular equipment. |
| ✅ Reuse | Barter trading stall | FOD-000094 | Verified generic street-food stall art, swap inventory use; existing PBL-000008 stalls also applicable. |
| ✅ Reuse | Carpenter and timber merchant | BLD-000152 | Verified carpenter's workshop primary exterior, separate timber trade role. |
| ✅ Reuse | Medicine and herbal apothecary | BLD-000841 | Verified herbal care medical supply facility exterior; remedies supply/store use abstract. |
| ✅ Reuse | Logistics parcel pickup depot | PBL-000057 | Verified rural postal/courier sorting office exterior, same parcel-distribution function. |
| ✅ Reuse | Iron forge and anvil station | BLD-000234 | Verified Iron Forging Workshop exterior; exact primary art role. |
| ✅ Reuse | Draft ox resting shelter | BLD-000571 | Verified cattle animal housing; draft use requires separate gameplay. |
| ✅ Reuse | Horse stable and tack storage | BLD-000577 | Verified horse animal housing facility exterior; tack props separately registered. |
| ✅ Reuse | Donkey and mule stable | BLD-000577 | Same equine enclosure visual; different animal needs simulated. |
| ✅ Reuse | Sheep barn and shearing pen | BLD-000572 | Verified sheep housing and PBL-000105 shearing sorting yard; no new primary. |
| ✅ Reuse | Pig shelter and farrowing pen | BLD-000554 | Verified pig breeding shelter with BLD-000574 housing alternative. |
| ✅ Reuse | Poultry coop with nesting boxes | BLD-000056 | Verified poultry coop, plus PMC-000074 actual nest box module; compose. |
| ✅ Reuse | Duck shelter and pond access | BLD-000576 | Verified duck housing facility, pond module may use water terrain art. |
| ✅ Reuse | Goose shelter and grazing enclosure | BLD-000576 | Equivalent waterfowl shelter art plus existing PBL-000104 paddock; no new species-specific building primary. |
| ✅ Reuse | Camel shelter and desert watering yard | BLD-000578 | Verified camel housing facility with existing BLD-000059 animal trough; no duplicate. |
| ✅ Reuse | Calf rearing pen | BLD-000551 | Verified cattle breeding shelter, calf rearing use separate. |
| ✅ Reuse | Animal quarantine and isolation pen | PBL-000101 | Verified quarantine fenced facility art; species scale/welfare separate. |
| ✅ Reuse | Veterinary medicine storage exterior | BLD-000841 | Verified medical supply exterior; vet-specific use separate. |
| ✅ Reuse | Milk cooling tank and collection point | FOD-000048 | Verified milk cooling station visual; companion BLD-000591 cattle product collection house. |
| ✅ Reuse | Hay storage barn | BLD-000058 | Verified hay barn; literal same primary asset. |
| ✅ Reuse | Animal manure composting pit | PBL-000017 | Verified composting site with piles/yard, manure input variation requires no new base exterior. |
| ✅ Reuse | Livestock watering trough extension | BLD-000059 | Existing animal watering trough modular visual repeated, not a new asset. |
| ✅ Reuse | Animal identification and handling gate | PBL-000107 | Verified inspection gate and market pens; identification logic separate. |
| ✅ Reuse | Apiary honey extraction room exterior | BLD-000107 | Verified honey extraction hut exterior; no interior requested. |
| ✅ Reuse | Fictional aquatic species conservation hatchery | BLD-000611 | Existing river fish hatchery exterior; fictional species management separate. |
| ✅ Reuse | Fictional highland herd shelter | BLD-000579 | Verified yak animal housing facility suitable alpine herd base. |
| ✅ Reuse | Banana fibre plantation | PBL-000124 | Verified banana plantation field primary; food/fibre use changes don't require new art. |
| ✅ Reuse | Sheep shearing paddock | PBL-000105 | Verified shearing/wool sorting yard. |
| ✅ Reuse | Cashmere goat husbandry pen | BLD-000573 | Verified goat housing facility; cashmere breed product use separate. |
| ✅ Reuse | Angora goat husbandry pen | BLD-000573 | Same goat housing primary; mohair specialisation is gameplay. |
| ✅ Reuse | Alpaca husbandry paddock | PBL-000104 | Verified rotational grazing paddock, use livestock welfare rules distinct. |
| ✅ Reuse | Textile wholesale warehouse | PBL-000072 | Verified wholesale distribution market warehouse exterior can be used as generic bulk trade building. |
| ✅ Reuse | Clothing repair and mending kiosk | PBL-000088 | Verified tailor and alterations workshop, same repair exterior use. |
| ✅ Reuse | Textile recycling collection point | PBL-000038 | Verified textile/leather recycling depot, exterior collection-use visual. |
| ✅ Reuse | Poultry hatchery exterior | BLD-000555 | Verified chicken breeding shelter; companion actual PMC-000056 incubation cabinet. |
| ✅ Reuse | Turkey farm market stall | PBL-000063 | Verified meat retailer storefront, generic poultry ownership/product data separate. |
| ✅ Reuse | Fresh egg market stall | PBL-000008 | Verified greengrocer stall with packaged stock display; egg-specific stock can use existing graded egg asset. |
| ✅ Reuse | Poultry butcher counter and storefront | PBL-000063 | Verified butcher retailer storefront, poultry stock as resource. |
| ✅ Reuse | Roast chicken takeaway shop | PBL-000004 | Verified takeaway kitchen exterior; menu-specific stock separate. |
| ✅ Reuse | Turkey roast and deli shop | PBL-000004 | Existing takeaway kitchen exterior/menu role, do not create duplicate cuisine frontage. |
| ✅ Reuse | Duck and goose specialty food shop | PBL-000063 | Existing meat retailer storefront supports specialty meat stock; no new skin-only variant. |
| ✅ Reuse | Egg-based bakery retail stall | PBL-000065 | Verified bakery/pastry shop; recipes separate. |
| ✅ Reuse | Poultry feed and supply shop | PBL-000074 | Verified seed/farm supply shop exterior handles farm inputs. |
| ✅ Reuse | Footwear merchant stall | PBL-000080 | Existing village cobbler shop art and PBL-000081 footwear retailer; shoe sales separate. |
| ✅ Reuse | Bootmaker's workshop exterior | PBL-000080 | Verified cobbler service shop with exterior bench; repair/production simulation separate. |
| ✅ Reuse | Ore crushing and screening mill | BLD-000192 | Verified ore crushing yard plus BLD-000197 gravel screening yard; compose exterior. |
| ✅ Reuse | Open-air produce market stall module | PBL-000008 | Existing greengrocer exterior stall with produce bins is exact visual archetype. |
| ✅ Reuse | Corn milling and grits plant | BLD-000316 | Verified maize grinding mill exterior, corn processing use. |
| ✅ Reuse | Farm compost and manure mixing yard | PBL-000017 | Verified residue composting yard with piles/processing site exterior. |
| ✅ Reuse | Field irrigation pump and pipe | HUT-000060 | Verified manual water lift pump with WTR-000093 manifold/pipe visuals; exact visual components. |
| ✅ Reuse | Drip irrigation manifold | WTR-000093 | Verified valve manifold visual. |
| ✅ Reuse | Dosa and idli stall | PBL-000002 | South Indian tiffin stall food-serving facade, recipe use separate. |
| ✅ Reuse | Mexican taco stand | FOD-000094 | Verified generic street-food stall exterior; menu data distinct. |
| ✅ Reuse | Cold-chain grocery pickup depot | PBL-000034 | Verified cold-chain distribution warehouse + pickup function; storefront-scale variant not required if composed. |
| ✅ Reuse | Farm seed storage and treatment shed | PBL-000074 | Verified farm-supply shop art; storage dedicated building BLD-000024 can compose. |
| ✅ Reuse | Sugarcane nursery and setts storage | PBL-000110 | Verified nursery art and existing grain/storage shed; sugarcane species linked by PLT-000135. |
| ✅ Reuse | Poultry water trough and nipple line | BLD-000059 | Verified trough and PMC-000062 poultry water-line filter/pump; compose. |



## Verified active-queue batch — Priority utilities, industry and community exteriors 007–008

| Status | Requested asset | Primary ID | Evidence |
|---|---|---|---|
| ✅ | Fire watch and response station | PBL-000134 | [Priority utilities, industry and community exteriors 007–008](docs/assets/priority_commercial_status_007_008.md) |
| ✅ | Cement clinker works | PBL-000135 | [Priority utilities, industry and community exteriors 007–008](docs/assets/priority_commercial_status_007_008.md) |
| ✅ | Concrete batching yard | PBL-000136 | [Priority utilities, industry and community exteriors 007–008](docs/assets/priority_commercial_status_007_008.md) |
| ✅ | Glass furnace and annealing house | PBL-000137 | [Priority utilities, industry and community exteriors 007–008](docs/assets/priority_commercial_status_007_008.md) |
| ✅ | Blast furnace and steelworks exterior | PBL-000138 | [Priority utilities, industry and community exteriors 007–008](docs/assets/priority_commercial_status_007_008.md) |
| ✅ | Metal scrap sorting yard | PBL-000139 | [Priority utilities, industry and community exteriors 007–008](docs/assets/priority_commercial_status_007_008.md) |
| ✅ | Biogas digester with generator | PBL-000140 | [Priority utilities, industry and community exteriors 007–008](docs/assets/priority_commercial_status_007_008.md) |
| ✅ | Recycling and material recovery yard | PBL-000141 | [Priority utilities, industry and community exteriors 007–008](docs/assets/priority_commercial_status_007_008.md) |
| ✅ | Engineered landfill and leachate treatment exterior | PBL-000142 | [Priority utilities, industry and community exteriors 007–008](docs/assets/priority_commercial_status_007_008.md) |
| ✅ | Industrial hazardous-waste holding area | PBL-000143 | [Priority utilities, industry and community exteriors 007–008](docs/assets/priority_commercial_status_007_008.md) |
| ✅ | Roadside caravan rest station | PBL-000144 | [Priority utilities, industry and community exteriors 007–008](docs/assets/priority_commercial_status_007_008.md) |
| ✅ | Telecommunications exchange and tower | PBL-000145 | [Priority utilities, industry and community exteriors 007–008](docs/assets/priority_commercial_status_007_008.md) |
| ✅ | Apartment block with service connections | PBL-000146 | [Priority utilities, industry and community exteriors 007–008](docs/assets/priority_commercial_status_007_008.md) |
| ✅ | District heating/cooling utility plant | PBL-000147 | [Priority utilities, industry and community exteriors 007–008](docs/assets/priority_commercial_status_007_008.md) |
| ✅ | Building materials supply yard | PBL-000148 | [Priority utilities, industry and community exteriors 007–008](docs/assets/priority_commercial_status_007_008.md) |
| ✅ | Steel rolling and fabrication works | PBL-000151 | [Priority utilities, industry and community exteriors 007–008](docs/assets/priority_commercial_status_007_008.md) |
| ✅ | Copper wire drawing works | PBL-000152 | [Priority utilities, industry and community exteriors 007–008](docs/assets/priority_commercial_status_007_008.md) |
| ✅ | Fertilizer blending plant | PBL-000153 | [Priority utilities, industry and community exteriors 007–008](docs/assets/priority_commercial_status_007_008.md) |
| ✅ | Glass bottle and container factory | PBL-000154 | [Priority utilities, industry and community exteriors 007–008](docs/assets/priority_commercial_status_007_008.md) |
| ✅ | Flat glass sheet factory | PBL-000155 | [Priority utilities, industry and community exteriors 007–008](docs/assets/priority_commercial_status_007_008.md) |
| ✅ | Reinforced concrete component yard | PBL-000156 | [Priority utilities, industry and community exteriors 007–008](docs/assets/priority_commercial_status_007_008.md) |
| ✅ | Electronic circuit board assembly factory | PBL-000157 | [Priority utilities, industry and community exteriors 007–008](docs/assets/priority_commercial_status_007_008.md) |
| ✅ | Battery cell manufacturing plant | PBL-000158 | [Priority utilities, industry and community exteriors 007–008](docs/assets/priority_commercial_status_007_008.md) |
| ✅ | Emergency food and water distribution depot | PBL-000159 | [Priority utilities, industry and community exteriors 007–008](docs/assets/priority_commercial_status_007_008.md) |
| ✅ | Earthquake-resistant emergency shelter exterior | PBL-000160 | [Priority utilities, industry and community exteriors 007–008](docs/assets/priority_commercial_status_007_008.md) |
| ✅ | Community public notice board | PBL-000161 | [Priority utilities, industry and community exteriors 007–008](docs/assets/priority_commercial_status_007_008.md) |
| ✅ | Fishing harbor ice house | PBL-000162 | [Priority utilities, industry and community exteriors 007–008](docs/assets/priority_commercial_status_007_008.md) |
| ✅ | Construction equipment rental yard | PBL-000163 | [Priority utilities, industry and community exteriors 007–008](docs/assets/priority_commercial_status_007_008.md) |
| ✅ | Forest ranger patrol outpost | PBL-000164 | [Priority utilities, industry and community exteriors 007–008](docs/assets/priority_commercial_status_007_008.md) |
| ✅ | Public charging and device repair kiosk | PBL-000168 | [Priority utilities, industry and community exteriors 007–008](docs/assets/priority_commercial_status_007_008.md) |
| ✅ | Advanced disaster-resistant microgrid shelter | PBL-000169 | [Priority utilities, industry and community exteriors 007–008](docs/assets/priority_commercial_status_007_008.md) |
| ✅ | Animal fodder silo and mixing station | PBL-000170 | [Priority utilities, industry and community exteriors 007–008](docs/assets/priority_commercial_status_007_008.md) |
| ✅ | Fictional silkwing moth rearing house | PBL-000171 | [Priority utilities, industry and community exteriors 007–008](docs/assets/priority_commercial_status_007_008.md) |
| ✅ | Fictional luminous beetle habitat enclosure | PBL-000172 | [Priority utilities, industry and community exteriors 007–008](docs/assets/priority_commercial_status_007_008.md) |
| ✅ | Coconut coir collection yard | PBL-000173 | [Priority utilities, industry and community exteriors 007–008](docs/assets/priority_commercial_status_007_008.md) |
| ✅ | Waterfowl pond filtration module | PBL-000174 | [Priority utilities, industry and community exteriors 007–008](docs/assets/priority_commercial_status_007_008.md) |

Latest checked primary count: **3350**. These checked rows are no longer in the pending queue. Older planning counts above are historical.


## Verified active-queue batch — Priority vehicles and transport modules 002

| Status | Requested asset | Primary ID | Evidence |
|---|---|---|---|
| ✅ | Two-person hand-pulled heavy freight cart | PVT-000001 | [Priority vehicles and transport modules 002](docs/assets/priority_transport_status_002.md) |
| ✅ | Early town refuse collection handcart | PVT-000002 | [Priority vehicles and transport modules 002](docs/assets/priority_transport_status_002.md) |
| ✅ | Animal hitching post and watering stop | PVT-000003 | [Priority vehicles and transport modules 002](docs/assets/priority_transport_status_002.md) |
| ✅ | Pack-animal bridge / narrow ford module | PVT-000004 | [Priority vehicles and transport modules 002](docs/assets/priority_transport_status_002.md) |
| ✅ | Cold storage refrigerated truck | PVT-000005 | [Priority vehicles and transport modules 002](docs/assets/priority_transport_status_002.md) |
| ✅ | Food delivery refrigerated van | PVT-000006 | [Priority vehicles and transport modules 002](docs/assets/priority_transport_status_002.md) |
| ✅ | Food truck mobile kitchen | PVT-000007 | [Priority vehicles and transport modules 002](docs/assets/priority_transport_status_002.md) |
| ✅ | Electric utility line repair truck | PVT-000008 | [Priority vehicles and transport modules 002](docs/assets/priority_transport_status_002.md) |
| ✅ | Telecom maintenance van | PVT-000009 | [Priority vehicles and transport modules 002](docs/assets/priority_transport_status_002.md) |
| ✅ | Animal-drawn crop cart coupling | PVT-000010 | [Priority vehicles and transport modules 002](docs/assets/priority_transport_status_002.md) |
| ✅ | Ox-drawn crop wagon loading attachment | PVT-000011 | [Priority vehicles and transport modules 002](docs/assets/priority_transport_status_002.md) |
| ✅ | Horse-drawn field freight hitch | PVT-000012 | [Priority vehicles and transport modules 002](docs/assets/priority_transport_status_002.md) |

Latest checked primary count: **3362**. These checked rows are no longer in the pending queue. Older planning counts above are historical.


## Verified active-queue batch — Priority fictional wetland and forest fauna 006

| Status | Requested asset | Primary ID | Evidence |
|---|---|---|---|
| ✅ | Mossback terrapin | PAN-000043 | [Priority fictional wetland and forest fauna 006](docs/assets/priority_fictional_fauna_006.md) |
| ✅ | Barkshield tortoise | PAN-000044 | [Priority fictional wetland and forest fauna 006](docs/assets/priority_fictional_fauna_006.md) |
| ✅ | Sunsail lizard | PAN-000045 | [Priority fictional wetland and forest fauna 006](docs/assets/priority_fictional_fauna_006.md) |
| ✅ | Ironhide pangolin | PAN-000046 | [Priority fictional wetland and forest fauna 006](docs/assets/priority_fictional_fauna_006.md) |
| ✅ | Ashburrow mole | PAN-000047 | [Priority fictional wetland and forest fauna 006](docs/assets/priority_fictional_fauna_006.md) |
| ✅ | Echoowl | PAN-000048 | [Priority fictional wetland and forest fauna 006](docs/assets/priority_fictional_fauna_006.md) |

Latest checked primary count: **3368**. These checked rows are no longer in the pending queue. Older planning counts above are historical.


## Verified active-queue batch — Priority livestock and food equipment 009

| Status | Requested asset | Primary ID | Evidence |
|---|---|---|---|
| ✅ | Livestock fodder feeder | PMC-000149 | [Priority livestock and food equipment 009](docs/assets/priority_machinery_status_009.md) |
| ✅ | Veterinary treatment crate and handling gate | PMC-000150 | [Priority livestock and food equipment 009](docs/assets/priority_machinery_status_009.md) |
| ✅ | Milking parlour equipment | PMC-000151 | [Priority livestock and food equipment 009](docs/assets/priority_machinery_status_009.md) |
| ✅ | Mobile livestock transport ramp | PMC-000153 | [Priority livestock and food equipment 009](docs/assets/priority_machinery_status_009.md) |
| ✅ | Turkey handling and veterinary chute | PMC-000154 | [Priority livestock and food equipment 009](docs/assets/priority_machinery_status_009.md) |
| ✅ | Poultry byproduct feather cleaning line | PMC-000155 | [Priority livestock and food equipment 009](docs/assets/priority_machinery_status_009.md) |
| ✅ | Egg powder dehydration equipment | PMC-000156 | [Priority livestock and food equipment 009](docs/assets/priority_machinery_status_009.md) |
| ✅ | Rice hulling and polishing mill | PMC-000157 | [Priority livestock and food equipment 009](docs/assets/priority_machinery_status_009.md) |
| ✅ | Wheat flour roller mill | PMC-000158 | [Priority livestock and food equipment 009](docs/assets/priority_machinery_status_009.md) |
| ✅ | Pulse cleaning and dal mill | PMC-000159 | [Priority livestock and food equipment 009](docs/assets/priority_machinery_status_009.md) |
| ✅ | Oilseed crushing and edible oil mill | PMC-000160 | [Priority livestock and food equipment 009](docs/assets/priority_machinery_status_009.md) |
| ✅ | Bread bakery and dough mixing line | PMC-000161 | [Priority livestock and food equipment 009](docs/assets/priority_machinery_status_009.md) |
| ✅ Reuse | Sugarcane crushing roller mill | FOD-000027 | Existing checked sugarcane crusher explicitly has paired exposed grooved rollers, timber support, side crank and catch trough; visual mill reuse. |
| ✅ Reuse | Poultry cold-chain delivery crate | FOD-000082 | Existing refrigerated transport container has closed corrugated insulated cargo box, cold-unit grille, door and corner hardware; use for cold-chain poultry cargo without new primary. |
| ✅ Reuse | Molasses storage tank | WTR-000027 | Checked generic low segmented closed tank; visual-only reuse candidate, no food-grade storage or gameplay claims. |

Latest checked primary count: **3380**. These checked rows are no longer in the pending queue. Older planning counts above are historical.


## Verified active-queue batch — Priority civilian support components 003

| Status | Requested asset | Primary ID | Evidence |
|---|---|---|---|
| ✅ | Tractor with agricultural hitch | PST-000001 | [Priority civilian support components 003](docs/assets/priority_transport_status_003.md) |
| ✅ | Flood early-warning siren and gauge post | PST-000002 | [Priority civilian support components 003](docs/assets/priority_transport_status_003.md) |
| ✅ | Water pipe repair trench and valve access module | PST-000003 | [Priority civilian support components 003](docs/assets/priority_transport_status_003.md) |
| ✅ Reuse | Animal harness and pack saddle kit | PTE-000003 + VEH-000019 | Checked pack animal harness and independent donkey pack saddle art; compose visuals, no actual animal fit verified. |
| ✅ Reuse | Stable and fodder storage service module | BLD-000577 + PBL-000170 | Existing horse housing exterior and separate fodder silo/mixing station visual; compose service site without duplicate primary. |

Latest checked primary count: **3383**. These checked rows are no longer in the pending queue. Older planning counts above are historical.


## Verified active-queue batch — Priority domestic pig and juvenile boar 007

| Status | Requested asset | Primary ID | Evidence |
|---|---|---|---|
| ✅ | Domestic pig primary animal model | PAN-000053 | [Priority domestic pig and juvenile boar 007](docs/assets/priority_domestic_pig_007.md) |
| ✅ | Wild boar juvenile variant | PAN-000054 | [Priority domestic pig and juvenile boar 007](docs/assets/priority_domestic_pig_007.md) |

Latest checked primary count: **3385**. These checked rows are no longer in the pending queue. Older planning counts above are historical.


## Verified active-queue batch — Priority domestic dog, cat, sheep and goat 008

| Status | Requested asset | Primary ID | Evidence |
|---|---|---|---|
| ✅ | Domestic dog primary animal model | PAN-000049 | [Priority domestic dog, cat, sheep and goat 008](docs/assets/priority_domestic_animals_008.md) |
| ✅ | Domestic cat primary animal model | PAN-000050 | [Priority domestic dog, cat, sheep and goat 008](docs/assets/priority_domestic_animals_008.md) |
| ✅ | Domestic sheep primary animal model | PAN-000051 | [Priority domestic dog, cat, sheep and goat 008](docs/assets/priority_domestic_animals_008.md) |
| ✅ | Domestic goat primary animal model | PAN-000052 | [Priority domestic dog, cat, sheep and goat 008](docs/assets/priority_domestic_animals_008.md) |

Latest checked primary count: **3389**. These checked rows are no longer in the pending queue. Older planning counts above are historical.


## Verified active-queue batch — Priority final fictional, river and honeybee fauna 009

| Status | Requested asset | Primary ID | Evidence |
|---|---|---|---|
| ✅ | Embercrest fowl | PAN-000055 | [Priority final fictional, river and honeybee fauna 009](docs/assets/priority_final_fauna_009.md) |
| ✅ | Nectarcrest drake | PAN-000056 | [Priority final fictional, river and honeybee fauna 009](docs/assets/priority_final_fauna_009.md) |
| ✅ | Crystalhorn ibex | PAN-000057 | [Priority final fictional, river and honeybee fauna 009](docs/assets/priority_final_fauna_009.md) |
| ✅ | Dunewalker strider | PAN-000058 | [Priority final fictional, river and honeybee fauna 009](docs/assets/priority_final_fauna_009.md) |
| ✅ | Wild river fish school visual | PAN-000059 | [Priority final fictional, river and honeybee fauna 009](docs/assets/priority_final_fauna_009.md) |
| ✅ | Honeybee colony and hive visual | PAN-000060 | [Priority final fictional, river and honeybee fauna 009](docs/assets/priority_final_fauna_009.md) |

Latest checked primary count: **3395**. These checked rows are no longer in the pending queue. Older planning counts above are historical.


## Verified active-queue batch — Priority final exterior and fibre field modules 009–010

| Status | Requested asset | Primary ID | Evidence |
|---|---|---|---|
| ✅ | Brick drying and kiln yard | PBL-000175 | [Priority final exterior and fibre field modules 009–010](docs/assets/priority_commercial_status_009_010.md) |
| ✅ | Limestone quarry and lime kiln | PBL-000176 | [Priority final exterior and fibre field modules 009–010](docs/assets/priority_commercial_status_009_010.md) |
| ✅ | Iron bloomery and charcoal yard | PBL-000177 | [Priority final exterior and fibre field modules 009–010](docs/assets/priority_commercial_status_009_010.md) |
| ✅ | Water treatment and distribution works | PBL-000178 | [Priority final exterior and fibre field modules 009–010](docs/assets/priority_commercial_status_009_010.md) |
| ✅ | Sewer lift station | PBL-000179 | [Priority final exterior and fibre field modules 009–010](docs/assets/priority_commercial_status_009_010.md) |
| ✅ | Wastewater treatment and sludge yard | PBL-000180 | [Priority final exterior and fibre field modules 009–010](docs/assets/priority_commercial_status_009_010.md) |
| ✅ | Grid substation and transformer yard | PBL-000181 | [Priority final exterior and fibre field modules 009–010](docs/assets/priority_commercial_status_009_010.md) |
| ✅ | Solar farm inverter and maintenance kiosk | PBL-000182 | [Priority final exterior and fibre field modules 009–010](docs/assets/priority_commercial_status_009_010.md) |
| ✅ | Hydropower intake and penstock | PBL-000183 | [Priority final exterior and fibre field modules 009–010](docs/assets/priority_commercial_status_009_010.md) |
| ✅ | Nuclear cooling and spent-fuel service exterior | PBL-000184 | [Priority final exterior and fibre field modules 009–010](docs/assets/priority_commercial_status_009_010.md) |
| ✅ | Refuse cart and sorting bay | PBL-000185 | [Priority final exterior and fibre field modules 009–010](docs/assets/priority_commercial_status_009_010.md) |
| ✅ | Intermodal freight transfer terminal | PBL-000186 | [Priority final exterior and fibre field modules 009–010](docs/assets/priority_commercial_status_009_010.md) |
| ✅ | Multi-family courtyard dwelling | PBL-000187 | [Priority final exterior and fibre field modules 009–010](docs/assets/priority_commercial_status_009_010.md) |
| ✅ | Rare-earth mineral separation plant | PBL-000188 | [Priority final exterior and fibre field modules 009–010](docs/assets/priority_commercial_status_009_010.md) |
| ✅ | Blacksmith tool shop | PBL-000189 | [Priority final exterior and fibre field modules 009–010](docs/assets/priority_commercial_status_009_010.md) |
| ✅ | Medicine manufacturing workshop exterior | PBL-000190 | [Priority final exterior and fibre field modules 009–010](docs/assets/priority_commercial_status_009_010.md) |
| ✅ | Industrial chemical storage tank farm | PBL-000191 | [Priority final exterior and fibre field modules 009–010](docs/assets/priority_commercial_status_009_010.md) |
| ✅ | Brick kiln and clay mixer | PBL-000192 | [Priority final exterior and fibre field modules 009–010](docs/assets/priority_commercial_status_009_010.md) |
| ✅ | Civic election and public assembly plaza | PBL-000194 | [Priority final exterior and fibre field modules 009–010](docs/assets/priority_commercial_status_009_010.md) |
| ✅ | Disaster evacuation assembly point | PBL-000195 | [Priority final exterior and fibre field modules 009–010](docs/assets/priority_commercial_status_009_010.md) |
| ✅ | Wildfire lookout and firebreak access gate | PBL-000197 | [Priority final exterior and fibre field modules 009–010](docs/assets/priority_commercial_status_009_010.md) |
| ✅ | Cemetery and memorial ground module | PBL-000198 | [Priority final exterior and fibre field modules 009–010](docs/assets/priority_commercial_status_009_010.md) |
| ✅ | African and regional food restaurant | PBL-000200 | [Priority final exterior and fibre field modules 009–010](docs/assets/priority_commercial_status_009_010.md) |
| ✅ | Cattle barn with feed lane | PBL-000201 | [Priority final exterior and fibre field modules 009–010](docs/assets/priority_commercial_status_009_010.md) |
| ✅ | Goat shed and climbing enrichment | PBL-000202 | [Priority final exterior and fibre field modules 009–010](docs/assets/priority_commercial_status_009_010.md) |
| ✅ | Buffalo shade and bathing pond | PBL-000203 | [Priority final exterior and fibre field modules 009–010](docs/assets/priority_commercial_status_009_010.md) |
| ✅ | Fictional draft-animal care and breeding barn | PBL-000204 | [Priority final exterior and fibre field modules 009–010](docs/assets/priority_commercial_status_009_010.md) |
| ✅ | Mulberry plantation field | PBL-000205 | [Priority final exterior and fibre field modules 009–010](docs/assets/priority_commercial_status_009_010.md) |
| ✅ | Tussar host tree grove | PBL-000206 | [Priority final exterior and fibre field modules 009–010](docs/assets/priority_commercial_status_009_010.md) |
| ✅ | Eri castor host plantation | PBL-000207 | [Priority final exterior and fibre field modules 009–010](docs/assets/priority_commercial_status_009_010.md) |
| ✅ | Cotton crop field module | PBL-000208 | [Priority final exterior and fibre field modules 009–010](docs/assets/priority_commercial_status_009_010.md) |
| ✅ | Flax fibre field module | PBL-000209 | [Priority final exterior and fibre field modules 009–010](docs/assets/priority_commercial_status_009_010.md) |
| ✅ | Jute waterlogged field module | PBL-000210 | [Priority final exterior and fibre field modules 009–010](docs/assets/priority_commercial_status_009_010.md) |
| ✅ | Industrial hemp fibre field module | PBL-000211 | [Priority final exterior and fibre field modules 009–010](docs/assets/priority_commercial_status_009_010.md) |
| ✅ | Sisal plantation module | PBL-000212 | [Priority final exterior and fibre field modules 009–010](docs/assets/priority_commercial_status_009_010.md) |
| ✅ | Pineapple fibre plantation | PBL-000213 | [Priority final exterior and fibre field modules 009–010](docs/assets/priority_commercial_status_009_010.md) |

Latest checked primary count: **3431**. These checked rows are no longer in the pending queue. Older planning counts above are historical.


## Verified active-queue batch — Priority wearable material variants

| Status | Requested asset | Primary ID | Evidence |
|---|---|---|---|

| ✅ Reuse | Silk saree wearable | WEA-000055 | Verified distinct material rendering on exact same checked geometry; zero additional primary count. [Material proof](docs/assets/priority_wearable_material_variants_status.md) |
| ✅ Reuse | Suede leather sheet | WEA-000071 | Verified distinct material rendering on exact same checked geometry; zero additional primary count. [Material proof](docs/assets/priority_wearable_material_variants_status.md) |

Latest checked primary count: **3431**. These checked rows are no longer in the pending queue. Older planning counts above are historical.


## Verified active-queue batch — Final named priority visual reuse reconciliation

| Status | Requested asset | Primary ID | Evidence |
|---|---|---|---|

| ✅ Reuse | Seasonal nomadic shelter | BLD-001345 | Exact existing seasonal nomadic residence exterior; same biome family BLD-001341..50, no new duplicate. |
| ✅ Reuse | Sugarcane bagasse fuel and power plant | BLD-000500 + PBL-000017 | Compose existing biomass conversion plant exterior and sugarcane residue composting yard exterior; bagasse-specific feedstock/power behavior not implemented. |
| ✅ Reuse | Morrowite surgical alloy workshop | PBL-000190 + PRS-000019 + PMC-000134 | Generic enclosed medicine-manufacturing workshop exterior with separately verified fictional Morrowite material and sterile scalpel visual. PBL-000190 only valid after parent publishes batch009; no manufacturing claim. |
| ✅ Reuse | Silkworm breeding and cocoon rearing house | PBL-000171 + PMC-000036 + PRS-000048 | Existing screened moth rearing house exterior plus rearing rack and cocoon batch art; species-specific biology pending. |
| ✅ Reuse | Muga host tree grove | PBL-000206 | Reuse newly staged generic irregular broadleaf host grove layout. Host-species definitions absent; no exact biological host claim. Only after batch010 publish. |
| ✅ Reuse | Ramie cultivation plot | PBL-000120 + PLT-000142 | Existing leafy garden-bed field layout plus checked ramie botanical primary; use distinct resource identity, no duplicated ground mesh. |
| ✅ Reuse | Nettle fibre cultivation plot | PBL-000120 + PLT-000042 | Existing leafy garden-bed layout plus checked nettle primary. |
| ✅ Reuse | Abaca plantation module | PBL-000124 + PLT-000144 | Existing banana-family plantation layout plus checked abaca primary. Plot geometry composition only; species-specific close-up replacement later. |

Latest checked primary count: **3431**. These checked rows are no longer in the pending queue. Older planning counts above are historical.


## Verified active-queue batch — Priority Gravemica cave exterior replacement

| Status | Requested asset | Primary ID | Evidence |
|---|---|---|---|
| ✅ | Gravemica cavern extraction chamber — exterior entrance | PRS-000117 | [Priority Gravemica cave exterior replacement](docs/assets/priority_gravemica_cave_exterior.md) |

Latest checked primary count: **3432**. These checked rows are no longer in the pending queue. Older planning counts above are historical.

**Owner clarification:** caves also remain exterior-only. No explorable internal chamber or indoor geometry is authorized. The prior Gravemica chamber request is fulfilled solely as an exterior mouth and exposed formation.


## Legacy-catalog priority selection — production wave 2 (27 December 2026)

Owner authorized selecting valuable missing art from actual older Markdown catalogs, adding the named candidates here before production, then creating them. Reviewed old source IDs and completed visual registry, prioritize distinct visible roles rather than cosmetic regional variants; use existing stock/geometry whenever equivalent. Private main only, exterior-only including caves, no game code. The listed concepts are planning until actual source/LOD/visual/import QA and checked reconciliation. No military weapon or operational engineering.

### Transport & route infrastructure

| # | Status | Category | Proposed asset | Old source ID | Source record | Gameplay value | Missing-visual reason |
|---:|---|---|---|---|---|---|---|
| 1 | ⬜ Review/create | Transport & route infrastructure | Metro subway train | VEH-000095 | docs/transport/vehicles/originfall_vehicles_shot_01_of_03_VEH_000001_000144.md.gz — Metro subway train | Urban mass transit underground network, separate short metro carriage profile. | Existing checked primaries do not include this distinct transport silhouette or functional route module; audited current vehicle/infrastructure and priority visuals. Existing component geometry can be reused without duplicating a finished primary. |
| 2 | ⬜ Review/create | Transport & route infrastructure | High-speed electric train | VEH-000096 | docs/transport/vehicles/originfall_vehicles_shot_01_of_03_VEH_000001_000144.md.gz — High-speed electric train | High-speed intercity passenger service with long streamlined profile. | Existing checked primaries do not include this distinct transport silhouette or functional route module; audited current vehicle/infrastructure and priority visuals. Existing component geometry can be reused without duplicating a finished primary. |
| 3 | ⬜ Review/create | Transport & route infrastructure | Maglev express | VEH-000098 | docs/transport/vehicles/originfall_vehicles_shot_01_of_03_VEH_000001_000144.md.gz — Maglev express | Future high-speed transit, visibly different maglev shell. | Existing checked primaries do not include this distinct transport silhouette or functional route module; audited current vehicle/infrastructure and priority visuals. Existing component geometry can be reused without duplicating a finished primary. |
| 4 | ⬜ Review/create | Transport & route infrastructure | Hot-air balloon | VEH-000099 | docs/transport/vehicles/originfall_vehicles_shot_01_of_03_VEH_000001_000144.md.gz — Hot-air balloon | Early aerial travel and observation, balloon envelope and basket silhouette. | Existing checked primaries do not include this distinct transport silhouette or functional route module; audited current vehicle/infrastructure and priority visuals. Existing component geometry can be reused without duplicating a finished primary. |
| 5 | ⬜ Review/create | Transport & route infrastructure | Hydrogen airship | VEH-000100 | docs/transport/vehicles/originfall_vehicles_shot_01_of_03_VEH_000001_000144.md.gz — Hydrogen airship | Historic long-distance aerial transport, buoyant airship silhouette. | Existing checked primaries do not include this distinct transport silhouette or functional route module; audited current vehicle/infrastructure and priority visuals. Existing component geometry can be reused without duplicating a finished primary. |
| 6 | ⬜ Review/create | Transport & route infrastructure | Early biplane | VEH-000101 | docs/transport/vehicles/originfall_vehicles_shot_01_of_03_VEH_000001_000144.md.gz — Early biplane | Early aviation progress and transport, historic two-wing silhouette. | Existing checked primaries do not include this distinct transport silhouette or functional route module; audited current vehicle/infrastructure and priority visuals. Existing component geometry can be reused without duplicating a finished primary. |
| 7 | ⬜ Review/create | Transport & route infrastructure | Single-engine bush plane | VEH-000102 | docs/transport/vehicles/originfall_vehicles_shot_01_of_03_VEH_000001_000144.md.gz — Single-engine bush plane | Remote civilian cargo and passenger access, narrow propeller aircraft exterior. | Existing checked primaries do not include this distinct transport silhouette or functional route module; audited current vehicle/infrastructure and priority visuals. Existing component geometry can be reused without duplicating a finished primary. |
| 8 | ⬜ Review/create | Transport & route infrastructure | Passenger turboprop aircraft | VEH-000103 | docs/transport/vehicles/originfall_vehicles_shot_01_of_03_VEH_000001_000144.md.gz — Passenger turboprop aircraft | Regional passenger connections, multi-prop cabin and tail profile. | Existing checked primaries do not include this distinct transport silhouette or functional route module; audited current vehicle/infrastructure and priority visuals. Existing component geometry can be reused without duplicating a finished primary. |
| 9 | ⬜ Review/create | Transport & route infrastructure | Jet passenger airliner | VEH-000104 | docs/transport/vehicles/originfall_vehicles_shot_01_of_03_VEH_000001_000144.md.gz — Jet passenger airliner | Long-distance civilian passenger transport, broad jet body and swept wings. | Existing checked primaries do not include this distinct transport silhouette or functional route module; audited current vehicle/infrastructure and priority visuals. Existing component geometry can be reused without duplicating a finished primary. |
| 10 | ⬜ Review/create | Transport & route infrastructure | Heavy cargo airplane | VEH-000105 | docs/transport/vehicles/originfall_vehicles_shot_01_of_03_VEH_000001_000144.md.gz — Heavy cargo airplane | Large freight deliveries, broad cargo fuselage unlike passenger airline. | Existing checked primaries do not include this distinct transport silhouette or functional route module; audited current vehicle/infrastructure and priority visuals. Existing component geometry can be reused without duplicating a finished primary. |
| 11 | ⬜ Review/create | Transport & route infrastructure | Civilian helicopter | VEH-000106 | docs/transport/vehicles/originfall_vehicles_shot_01_of_03_VEH_000001_000144.md.gz — Civilian helicopter | Civilian rescue and short-range transit, distinct rotorcraft exterior. | Existing checked primaries do not include this distinct transport silhouette or functional route module; audited current vehicle/infrastructure and priority visuals. Existing component geometry can be reused without duplicating a finished primary. |
| 12 | ⬜ Review/create | Transport & route infrastructure | Electric vertical-lift air taxi | VEH-000110 | docs/transport/vehicles/originfall_vehicles_shot_01_of_03_VEH_000001_000144.md.gz — Electric vertical-lift air taxi | Late-era civilian urban air transport, speculative electric passenger pod art only. | Existing checked primaries do not include this distinct transport silhouette or functional route module; audited current vehicle/infrastructure and priority visuals. Existing component geometry can be reused without duplicating a finished primary. |
| 13 | ⬜ Review/create | Transport & route infrastructure | Recumbent touring tricycle | VEH-000146 | docs/transport/vehicles/originfall_vehicles_shot_02_of_03_VEH_000145_000226.md.gz — Recumbent touring tricycle | Accessible stable touring transport, recumbent tricycle silhouette. | Existing checked primaries do not include this distinct transport silhouette or functional route module; audited current vehicle/infrastructure and priority visuals. Existing component geometry can be reused without duplicating a finished primary. |
| 14 | ⬜ Review/create | Transport & route infrastructure | Three-wheeled passenger taxi | VEH-000153 | docs/transport/vehicles/originfall_vehicles_shot_02_of_03_VEH_000145_000226.md.gz — Three-wheeled passenger taxi | Three-wheel passenger taxi for narrow city routes. | Existing checked primaries do not include this distinct transport silhouette or functional route module; audited current vehicle/infrastructure and priority visuals. Existing component geometry can be reused without duplicating a finished primary. |
| 15 | ⬜ Review/create | Transport & route infrastructure | Accessible low-floor van | VEH-000156 | docs/transport/vehicles/originfall_vehicles_shot_02_of_03_VEH_000145_000226.md.gz — Accessible low-floor van | Accessible low-floor passenger van, distinct boarding exterior. | Existing checked primaries do not include this distinct transport silhouette or functional route module; audited current vehicle/infrastructure and priority visuals. Existing component geometry can be reused without duplicating a finished primary. |
| 16 | ⬜ Review/create | Transport & route infrastructure | Livestock transport truck | VEH-000158 | docs/transport/vehicles/originfall_vehicles_shot_02_of_03_VEH_000145_000226.md.gz — Livestock transport truck | Animal transportation vehicle, ventilated cargo exterior only. | Existing checked primaries do not include this distinct transport silhouette or functional route module; audited current vehicle/infrastructure and priority visuals. Existing component geometry can be reused without duplicating a finished primary. |
| 17 | ⬜ Review/create | Transport & route infrastructure | Cement mixer truck | VEH-000159 | docs/transport/vehicles/originfall_vehicles_shot_02_of_03_VEH_000145_000226.md.gz — Cement mixer truck | Construction supply transport, visually distinctive mixing drum truck. | Existing checked primaries do not include this distinct transport silhouette or functional route module; audited current vehicle/infrastructure and priority visuals. Existing component geometry can be reused without duplicating a finished primary. |
| 18 | ⬜ Review/create | Transport & route infrastructure | Waste collection truck | VEH-000160 | docs/transport/vehicles/originfall_vehicles_shot_02_of_03_VEH_000145_000226.md.gz — Waste collection truck | Urban waste collection transport, enclosed municipal waste vehicle exterior. | Existing checked primaries do not include this distinct transport silhouette or functional route module; audited current vehicle/infrastructure and priority visuals. Existing component geometry can be reused without duplicating a finished primary. |
| 19 | ⬜ Review/create | Transport & route infrastructure | Mobile crane truck | VEH-000161 | docs/transport/vehicles/originfall_vehicles_shot_02_of_03_VEH_000145_000226.md.gz — Mobile crane truck | Construction service transport, distinct inert telescopic crane silhouette only. | Existing checked primaries do not include this distinct transport silhouette or functional route module; audited current vehicle/infrastructure and priority visuals. Existing component geometry can be reused without duplicating a finished primary. |
| 20 | ⬜ Review/create | Transport & route infrastructure | Road grader | VEH-000162 | docs/transport/vehicles/originfall_vehicles_shot_02_of_03_VEH_000145_000226.md.gz — Road grader | Terrain/road maintenance grading vehicle art. | Existing checked primaries do not include this distinct transport silhouette or functional route module; audited current vehicle/infrastructure and priority visuals. Existing component geometry can be reused without duplicating a finished primary. |
| 21 | ⬜ Review/create | Transport & route infrastructure | Tracked bulldozer | VEH-000163 | docs/transport/vehicles/originfall_vehicles_shot_02_of_03_VEH_000145_000226.md.gz — Tracked bulldozer | Earthmoving, tracked bulldozer exterior only. | Existing checked primaries do not include this distinct transport silhouette or functional route module; audited current vehicle/infrastructure and priority visuals. Existing component geometry can be reused without duplicating a finished primary. |
| 22 | ⬜ Review/create | Transport & route infrastructure | Hydraulic excavator | VEH-000164 | docs/transport/vehicles/originfall_vehicles_shot_02_of_03_VEH_000145_000226.md.gz — Hydraulic excavator | Civilian excavation, articulated excavator silhouette only. | Existing checked primaries do not include this distinct transport silhouette or functional route module; audited current vehicle/infrastructure and priority visuals. Existing component geometry can be reused without duplicating a finished primary. |
| 23 | ⬜ Review/create | Transport & route infrastructure | Forklift loader | VEH-000165 | docs/transport/vehicles/originfall_vehicles_shot_02_of_03_VEH_000145_000226.md.gz — Forklift loader | Warehouse cargo movement, forklift exterior. | Existing checked primaries do not include this distinct transport silhouette or functional route module; audited current vehicle/infrastructure and priority visuals. Existing component geometry can be reused without duplicating a finished primary. |
| 24 | ⬜ Review/create | Transport & route infrastructure | Electric warehouse tug | VEH-000166 | docs/transport/vehicles/originfall_vehicles_shot_02_of_03_VEH_000145_000226.md.gz — Electric warehouse tug | Warehouse material transport, compact electric tug exterior. | Existing checked primaries do not include this distinct transport silhouette or functional route module; audited current vehicle/infrastructure and priority visuals. Existing component geometry can be reused without duplicating a finished primary. |
| 25 | ⬜ Review/create | Transport & route infrastructure | Rotary tiller attachment | VEH-000167 | docs/transport/vehicles/originfall_vehicles_shot_02_of_03_VEH_000145_000226.md.gz — Rotary tiller attachment | Agricultural field work, rotary tiller attachment exterior. | Existing checked primaries do not include this distinct transport silhouette or functional route module; audited current vehicle/infrastructure and priority visuals. Existing component geometry can be reused without duplicating a finished primary. |
| 26 | ⬜ Review/create | Transport & route infrastructure | Disc harrow attachment | VEH-000169 | docs/transport/vehicles/originfall_vehicles_shot_02_of_03_VEH_000145_000226.md.gz — Disc harrow attachment | Agricultural field preparation, disc-harrow attachment exterior. | Existing checked primaries do not include this distinct transport silhouette or functional route module; audited current vehicle/infrastructure and priority visuals. Existing component geometry can be reused without duplicating a finished primary. |
| 27 | ⬜ Review/create | Transport & route infrastructure | Cotton picker | VEH-000172 | docs/transport/vehicles/originfall_vehicles_shot_02_of_03_VEH_000145_000226.md.gz — Cotton picker | Cotton harvesting, high-clearance civilian harvester silhouette. | Existing checked primaries do not include this distinct transport silhouette or functional route module; audited current vehicle/infrastructure and priority visuals. Existing component geometry can be reused without duplicating a finished primary. |
| 28 | ⬜ Review/create | Transport & route infrastructure | Olive shaker harvester | VEH-000173 | docs/transport/vehicles/originfall_vehicles_shot_02_of_03_VEH_000145_000226.md.gz — Olive shaker harvester | Orchards harvest support, visually distinct agricultural machine only. | Existing checked primaries do not include this distinct transport silhouette or functional route module; audited current vehicle/infrastructure and priority visuals. Existing component geometry can be reused without duplicating a finished primary. |
| 29 | ⬜ Review/create | Transport & route infrastructure | Irrigation reel trailer | VEH-000176 | docs/transport/vehicles/originfall_vehicles_shot_02_of_03_VEH_000145_000226.md.gz — Irrigation reel trailer | Water transport to fields, coiled irrigation reel trailer. | Existing checked primaries do not include this distinct transport silhouette or functional route module; audited current vehicle/infrastructure and priority visuals. Existing component geometry can be reused without duplicating a finished primary. |
| 30 | ⬜ Review/create | Transport & route infrastructure | Coracle river skiff | VEH-000177 | docs/transport/vehicles/originfall_vehicles_shot_02_of_03_VEH_000145_000226.md.gz — Coracle river skiff | Ancient small single-person water transport, rounded woven coracle. | Existing checked primaries do not include this distinct transport silhouette or functional route module; audited current vehicle/infrastructure and priority visuals. Existing component geometry can be reused without duplicating a finished primary. |
| 31 | ⬜ Review/create | Transport & route infrastructure | Fishing catamaran | VEH-000178 | docs/transport/vehicles/originfall_vehicles_shot_02_of_03_VEH_000145_000226.md.gz — Fishing catamaran | Fishing and coastal livelihoods, twin-hull fishing catamaran. | Existing checked primaries do not include this distinct transport silhouette or functional route module; audited current vehicle/infrastructure and priority visuals. Existing component geometry can be reused without duplicating a finished primary. |
| 32 | ⬜ Review/create | Transport & route infrastructure | Car ferry | VEH-000179 | docs/transport/vehicles/originfall_vehicles_shot_02_of_03_VEH_000145_000226.md.gz — Car ferry | Vehicle crossing waterways, broad open-deck car ferry. | Existing checked primaries do not include this distinct transport silhouette or functional route module; audited current vehicle/infrastructure and priority visuals. Existing component geometry can be reused without duplicating a finished primary. |
| 33 | ⬜ Review/create | Transport & route infrastructure | Harbor tugboat | VEH-000180 | docs/transport/vehicles/originfall_vehicles_shot_02_of_03_VEH_000145_000226.md.gz — Harbor tugboat | Harbor towing and docking service, compact working tug. | Existing checked primaries do not include this distinct transport silhouette or functional route module; audited current vehicle/infrastructure and priority visuals. Existing component geometry can be reused without duplicating a finished primary. |
| 34 | ⬜ Review/create | Transport & route infrastructure | Dredging vessel | VEH-000181 | docs/transport/vehicles/originfall_vehicles_shot_02_of_03_VEH_000145_000226.md.gz — Dredging vessel | Port maintenance, civilian dredging vessel exterior only. | Existing checked primaries do not include this distinct transport silhouette or functional route module; audited current vehicle/infrastructure and priority visuals. Existing component geometry can be reused without duplicating a finished primary. |
| 35 | ⬜ Review/create | Transport & route infrastructure | Firefighting vessel | VEH-000182 | docs/transport/vehicles/originfall_vehicles_shot_02_of_03_VEH_000145_000226.md.gz — Firefighting vessel | Fire response from waterways, civilian fireboat exterior. | Existing checked primaries do not include this distinct transport silhouette or functional route module; audited current vehicle/infrastructure and priority visuals. Existing component geometry can be reused without duplicating a finished primary. |
| 36 | ⬜ Review/create | Transport & route infrastructure | Icebreaker ship | VEH-000183 | docs/transport/vehicles/originfall_vehicles_shot_02_of_03_VEH_000145_000226.md.gz — Icebreaker ship | Winter shipping access, distinctive bow and high deck icebreaker. | Existing checked primaries do not include this distinct transport silhouette or functional route module; audited current vehicle/infrastructure and priority visuals. Existing component geometry can be reused without duplicating a finished primary. |
| 37 | ⬜ Review/create | Transport & route infrastructure | Research oceanographic ship | VEH-000184 | docs/transport/vehicles/originfall_vehicles_shot_02_of_03_VEH_000145_000226.md.gz — Research oceanographic ship | Scientific and ecological marine research ship. | Existing checked primaries do not include this distinct transport silhouette or functional route module; audited current vehicle/infrastructure and priority visuals. Existing component geometry can be reused without duplicating a finished primary. |
| 38 | ⬜ Review/create | Transport & route infrastructure | Sail-powered cargo clipper | VEH-000185 | docs/transport/vehicles/originfall_vehicles_shot_02_of_03_VEH_000145_000226.md.gz — Sail-powered cargo clipper | Historical intercontinental cargo, multi-mast clipper exterior. | Existing checked primaries do not include this distinct transport silhouette or functional route module; audited current vehicle/infrastructure and priority visuals. Existing component geometry can be reused without duplicating a finished primary. |
| 39 | ⬜ Review/create | Transport & route infrastructure | Floating river ambulance | VEH-000186 | docs/transport/vehicles/originfall_vehicles_shot_02_of_03_VEH_000145_000226.md.gz — Floating river ambulance | River emergency access, medical transport boat exterior. | Existing checked primaries do not include this distinct transport silhouette or functional route module; audited current vehicle/infrastructure and priority visuals. Existing component geometry can be reused without duplicating a finished primary. |
| 40 | ⬜ Review/create | Transport & route infrastructure | Tourist observation submarine | VEH-000187 | docs/transport/vehicles/originfall_vehicles_shot_02_of_03_VEH_000145_000226.md.gz — Tourist observation submarine | Marine tourism and observation, civilian view-port pod submarine exterior only. | Existing checked primaries do not include this distinct transport silhouette or functional route module; audited current vehicle/infrastructure and priority visuals. Existing component geometry can be reused without duplicating a finished primary. |
| 41 | ⬜ Review/create | Transport & route infrastructure | Rail maintenance trolley | VEH-000192 | docs/transport/vehicles/originfall_vehicles_shot_02_of_03_VEH_000145_000226.md.gz — Rail maintenance trolley | Rail maintenance work, compact track trolley. | Existing checked primaries do not include this distinct transport silhouette or functional route module; audited current vehicle/infrastructure and priority visuals. Existing component geometry can be reused without duplicating a finished primary. |
| 42 | ⬜ Review/create | Transport & route infrastructure | Double-deck commuter train | VEH-000193 | docs/transport/vehicles/originfall_vehicles_shot_02_of_03_VEH_000145_000226.md.gz — Double-deck commuter train | Urban mass transit, double-storey rail passenger carriage. | Existing checked primaries do not include this distinct transport silhouette or functional route module; audited current vehicle/infrastructure and priority visuals. Existing component geometry can be reused without duplicating a finished primary. |
| 43 | ⬜ Review/create | Transport & route infrastructure | Intermodal freight train | VEH-000194 | docs/transport/vehicles/originfall_vehicles_shot_02_of_03_VEH_000145_000226.md.gz — Intermodal freight train | Rail logistics for standard containers, distinct intermodal freight wagon. | Existing checked primaries do not include this distinct transport silhouette or functional route module; audited current vehicle/infrastructure and priority visuals. Existing component geometry can be reused without duplicating a finished primary. |
| 44 | ⬜ Review/create | Transport & route infrastructure | Automated airport people mover | VEH-000195 | docs/transport/vehicles/originfall_vehicles_shot_02_of_03_VEH_000145_000226.md.gz — Automated airport people mover | Airport passenger transfers, compact rail people mover. | Existing checked primaries do not include this distinct transport silhouette or functional route module; audited current vehicle/infrastructure and priority visuals. Existing component geometry can be reused without duplicating a finished primary. |
| 45 | ⬜ Review/create | Transport & route infrastructure | Training glider | VEH-000197 | docs/transport/vehicles/originfall_vehicles_shot_02_of_03_VEH_000145_000226.md.gz — Training glider | Civilian aviation training, long wing glider exterior. | Existing checked primaries do not include this distinct transport silhouette or functional route module; audited current vehicle/infrastructure and priority visuals. Existing component geometry can be reused without duplicating a finished primary. |
| 46 | ⬜ Review/create | Transport & route infrastructure | Firefighting water bomber | VEH-000198 | docs/transport/vehicles/originfall_vehicles_shot_02_of_03_VEH_000145_000226.md.gz — Firefighting water bomber | Wildfire response, civilian firefighting aircraft visual only. | Existing checked primaries do not include this distinct transport silhouette or functional route module; audited current vehicle/infrastructure and priority visuals. Existing component geometry can be reused without duplicating a finished primary. |
| 47 | ⬜ Review/create | Transport & route infrastructure | Air ambulance plane | VEH-000199 | docs/transport/vehicles/originfall_vehicles_shot_02_of_03_VEH_000145_000226.md.gz — Air ambulance plane | Medical air transport, small civilian air ambulance plane. | Existing checked primaries do not include this distinct transport silhouette or functional route module; audited current vehicle/infrastructure and priority visuals. Existing component geometry can be reused without duplicating a finished primary. |
| 48 | ⬜ Review/create | Transport & route infrastructure | Self-driving municipal snowplow | VEH-000218 | docs/transport/vehicles/originfall_vehicles_shot_02_of_03_VEH_000145_000226.md.gz — Self-driving municipal snowplow | Winter urban road maintenance, snowplow vehicle exterior. | Existing checked primaries do not include this distinct transport silhouette or functional route module; audited current vehicle/infrastructure and priority visuals. Existing component geometry can be reused without duplicating a finished primary. |
| 49 | ⬜ Review/create | Transport & route infrastructure | Modular mountain cable pod | VEH-000222 | docs/transport/vehicles/originfall_vehicles_shot_02_of_03_VEH_000145_000226.md.gz — Modular mountain cable pod | Mountain settlement access, cable passenger pod. | Existing checked primaries do not include this distinct transport silhouette or functional route module; audited current vehicle/infrastructure and priority visuals. Existing component geometry can be reused without duplicating a finished primary. |
| 50 | ⬜ Review/create | Transport & route infrastructure | Packed-earth cart road | INF-000005 | docs/transport/originfall_transport_infrastructure_networks_batch_001_INF_000001_000128.md.gz — Packed-earth cart road | A practical early cart road tile; distinct packed dirt and visible wheel ruts. | Existing checked primaries do not include this distinct transport silhouette or functional route module; audited current vehicle/infrastructure and priority visuals. Existing component geometry can be reused without duplicating a finished primary. |
| 51 | ⬜ Review/create | Transport & route infrastructure | Gravel farm lane | INF-000006 | docs/transport/originfall_transport_infrastructure_networks_batch_001_INF_000001_000128.md.gz — Gravel farm lane | Rural farm road tile; gravel road surface and shoulders distinct from paved stone. | Existing checked primaries do not include this distinct transport silhouette or functional route module; audited current vehicle/infrastructure and priority visuals. Existing component geometry can be reused without duplicating a finished primary. |
| 52 | ⬜ Review/create | Transport & route infrastructure | Cobblestone town road | INF-000007 | docs/transport/originfall_transport_infrastructure_networks_batch_001_INF_000001_000128.md.gz — Cobblestone town road | Historical town roads; fitted cobbles different from uneven village paving. | Existing checked primaries do not include this distinct transport silhouette or functional route module; audited current vehicle/infrastructure and priority visuals. Existing component geometry can be reused without duplicating a finished primary. |
| 53 | ⬜ Review/create | Transport & route infrastructure | Mountain switchback road | INF-000008 | docs/transport/originfall_transport_infrastructure_networks_batch_001_INF_000001_000128.md.gz — Mountain switchback road | Mountain transport, separately placeable switchback surface module. | Existing checked primaries do not include this distinct transport silhouette or functional route module; audited current vehicle/infrastructure and priority visuals. Existing component geometry can be reused without duplicating a finished primary. |
| 54 | ⬜ Review/create | Transport & route infrastructure | Desert caravan track | INF-000009 | docs/transport/originfall_transport_infrastructure_networks_batch_001_INF_000001_000128.md.gz — Desert caravan track | Arid overland routes; sand track with ruts and landmark stones. | Existing checked primaries do not include this distinct transport silhouette or functional route module; audited current vehicle/infrastructure and priority visuals. Existing component geometry can be reused without duplicating a finished primary. |
| 55 | ⬜ Review/create | Transport & route infrastructure | Brick urban street | INF-000012 | docs/transport/originfall_transport_infrastructure_networks_batch_001_INF_000001_000128.md.gz — Brick urban street | Urban masonry street material in organized brick pattern. | Existing checked primaries do not include this distinct transport silhouette or functional route module; audited current vehicle/infrastructure and priority visuals. Existing component geometry can be reused without duplicating a finished primary. |
| 56 | ⬜ Review/create | Transport & route infrastructure | Macadam regional road | INF-000013 | docs/transport/originfall_transport_infrastructure_networks_batch_001_INF_000001_000128.md.gz — Macadam regional road | Regional historical compacted crushed stone road surface. | Existing checked primaries do not include this distinct transport silhouette or functional route module; audited current vehicle/infrastructure and priority visuals. Existing component geometry can be reused without duplicating a finished primary. |
| 57 | ⬜ Review/create | Transport & route infrastructure | Concrete arterial road | INF-000015 | docs/transport/originfall_transport_infrastructure_networks_batch_001_INF_000001_000128.md.gz — Concrete arterial road | Modern concrete road with repeating seams distinct from dark asphalt. | Existing checked primaries do not include this distinct transport silhouette or functional route module; audited current vehicle/infrastructure and priority visuals. Existing component geometry can be reused without duplicating a finished primary. |
| 58 | ⬜ Review/create | Transport & route infrastructure | Steam railway line | INF-000038 | docs/transport/originfall_transport_infrastructure_networks_batch_001_INF_000001_000128.md.gz — Steam railway line | Rail transport base module, sleeper bed and paired rail geometry. | Existing checked primaries do not include this distinct transport silhouette or functional route module; audited current vehicle/infrastructure and priority visuals. Existing component geometry can be reused without duplicating a finished primary. |
| 59 | ⬜ Review/create | Transport & route infrastructure | Rail passing loop | INF-000039 | docs/transport/originfall_transport_infrastructure_networks_batch_001_INF_000001_000128.md.gz — Rail passing loop | Rail siding fork/pass loop visual, individual modular tracks. | Existing checked primaries do not include this distinct transport silhouette or functional route module; audited current vehicle/infrastructure and priority visuals. Existing component geometry can be reused without duplicating a finished primary. |
| 60 | ⬜ Review/create | Transport & route infrastructure | Canoe beach | INF-000055 | docs/transport/originfall_transport_infrastructure_networks_batch_001_INF_000001_000128.md.gz — Canoe beach | Shallow canoe landing exterior shoreline module. | Existing checked primaries do not include this distinct transport silhouette or functional route module; audited current vehicle/infrastructure and priority visuals. Existing component geometry can be reused without duplicating a finished primary. |
| 61 | ⬜ Review/create | Transport & route infrastructure | Canal lock | INF-000064 | docs/transport/originfall_transport_infrastructure_networks_batch_001_INF_000001_000128.md.gz — Canal lock | Water transport lock, closed exterior gates and basin art only. | Existing checked primaries do not include this distinct transport silhouette or functional route module; audited current vehicle/infrastructure and priority visuals. Existing component geometry can be reused without duplicating a finished primary. |
| 62 | ⬜ Review/create | Transport & route infrastructure | Taxiway | INF-000078 | docs/transport/originfall_transport_infrastructure_networks_batch_001_INF_000001_000128.md.gz — Taxiway | Airport connecting taxiway visual tile distinct from runway. | Existing checked primaries do not include this distinct transport silhouette or functional route module; audited current vehicle/infrastructure and priority visuals. Existing component geometry can be reused without duplicating a finished primary. |

### Living wildlife

| # | Status | Category | Proposed asset | Old source ID | Source record | Gameplay value | Missing-visual reason |
|---:|---|---|---|---|---|---|---|
| 1 | ⬜ Review/create | Living wildlife | Komodo dragon — real adult wildlife visual | FAU-00037 | docs/ecology/originfall_fauna_wildlife_master_plan_001.md.gz — Komodo dragon | Island apex predator and carrion control | Absent from living-fauna checked FAU-000001–36 and PAN-000001–60. Distinct large monitor lizard, forked tongue. |
| 2 | ⬜ Review/create | Living wildlife | Python — real adult wildlife visual | FAU-00038 | docs/ecology/originfall_fauna_wildlife_master_plan_001.md.gz — Python | Rodent/rabbit predator | Absent from living-fauna checked FAU-000001–36 and PAN-000001–60. Distinct large patterned coils. |
| 3 | ⬜ Review/create | Living wildlife | Cobra — real adult wildlife visual | FAU-00039 | docs/ecology/originfall_fauna_wildlife_master_plan_001.md.gz — Cobra | Rodent control and distinct defensive silhouette | Absent from living-fauna checked FAU-000001–36 and PAN-000001–60. Distinct expanded hood, scale sheen. |
| 4 | ⬜ Review/create | Living wildlife | Tortoise — real adult wildlife visual | FAU-00041 | docs/ecology/originfall_fauna_wildlife_master_plan_001.md.gz — Tortoise | Dryland herbivore and seed dispersal | Absent from living-fauna checked FAU-000001–36 and PAN-000001–60. Distinct domed shell, sturdy legs. Fictional Barkshield tortoise is not a real tortoise. |
| 5 | ⬜ Review/create | Living wildlife | Frog — real adult wildlife visual | FAU-00042 | docs/ecology/originfall_fauna_wildlife_master_plan_001.md.gz — Frog | Wetland insect control and food-web prey | Absent from living-fauna checked FAU-000001–36 and PAN-000001–60. Distinct moist skin, spring legs. |
| 6 | ⬜ Review/create | Living wildlife | Salamander — real adult wildlife visual | FAU-00043 | docs/ecology/originfall_fauna_wildlife_master_plan_001.md.gz — Salamander | Stream/forest invertebrate predator and moisture indicator | Absent from living-fauna checked FAU-000001–36 and PAN-000001–60. Distinct elongated body, moist skin. Fictional Sparkspine salamander is not real species visual. |
| 7 | ⬜ Review/create | Living wildlife | Hedgehog — real adult wildlife visual | FAU-00044 | docs/ecology/originfall_fauna_wildlife_master_plan_001.md.gz — Hedgehog | Insect pest control | Absent from living-fauna checked FAU-000001–36 and PAN-000001–60. Distinct spiny back. |
| 8 | ⬜ Review/create | Living wildlife | Porcupine — real adult wildlife visual | FAU-00045 | docs/ecology/originfall_fauna_wildlife_master_plan_001.md.gz — Porcupine | Woodland bark and vegetation browser | Absent from living-fauna checked FAU-000001–36 and PAN-000001–60. Distinct long quills. |
| 9 | ⬜ Review/create | Living wildlife | Mole — real adult wildlife visual | FAU-00046 | docs/ecology/originfall_fauna_wildlife_master_plan_001.md.gz — Mole | Soil engineering and insect/larva consumption | Absent from living-fauna checked FAU-000001–36 and PAN-000001–60. Distinct spade forefeet, tiny eyes. Fictional Ashburrow mole is not a real mole. |
| 10 | ⬜ Review/create | Living wildlife | Squirrel — real adult wildlife visual | FAU-00047 | docs/ecology/originfall_fauna_wildlife_master_plan_001.md.gz — Squirrel | Forest seed dispersal and prey for raptors | Absent from living-fauna checked FAU-000001–36 and PAN-000001–60. Distinct bushy tail. |
| 11 | ⬜ Review/create | Living wildlife | Rat — real adult wildlife visual | FAU-00048 | docs/ecology/originfall_fauna_wildlife_master_plan_001.md.gz — Rat | Settlement pest and food consumption | Absent from living-fauna checked FAU-000001–36 and PAN-000001–60. Distinct whiskers, long tail. |
| 12 | ⬜ Review/create | Living wildlife | Bat — real adult wildlife visual | FAU-00050 | docs/ecology/originfall_fauna_wildlife_master_plan_001.md.gz — Bat | Nocturnal insect control and cave ecology | Absent from living-fauna checked FAU-000001–36 and PAN-000001–60. Distinct membranous wings. |
| 13 | ⬜ Review/create | Living wildlife | Ant — real adult wildlife visual | FAU-00052 | docs/ecology/originfall_fauna_wildlife_master_plan_001.md.gz — Ant | Colony soil engineering and decomposition | Absent from living-fauna checked FAU-000001–36 and PAN-000001–60. Distinct segmented body, mandibles. |
| 14 | ⬜ Review/create | Living wildlife | Termite — real adult wildlife visual | FAU-00053 | docs/ecology/originfall_fauna_wildlife_master_plan_001.md.gz — Termite | Wood decomposition and settlement pest ecology | Absent from living-fauna checked FAU-000001–36 and PAN-000001–60. Distinct pale workers, winged alates. |
| 15 | ⬜ Review/create | Living wildlife | Dragonfly — real adult wildlife visual | FAU-00055 | docs/ecology/originfall_fauna_wildlife_master_plan_001.md.gz — Dragonfly | Freshwater insect control and aquatic larval ecology | Absent from living-fauna checked FAU-000001–36 and PAN-000001–60. Distinct four translucent wings. |
| 16 | ⬜ Review/create | Living wildlife | Earthworm — real adult wildlife visual | FAU-00056 | docs/ecology/originfall_fauna_wildlife_master_plan_001.md.gz — Earthworm | Soil fertility and decomposition | Absent from living-fauna checked FAU-000001–36 and PAN-000001–60. Distinct segmented moist body. |
| 17 | ⬜ Review/create | Living wildlife | Vulture — real adult wildlife visual | FAU-00057 | docs/ecology/originfall_fauna_wildlife_master_plan_001.md.gz — Vulture | Carrion removal and disease/ecology signal | Absent from living-fauna checked FAU-000001–36 and PAN-000001–60. Distinct broad wings, bare head. Different bill, body and wing silhouettes. |
| 18 | ⬜ Review/create | Living wildlife | Eagle — real adult wildlife visual | FAU-00058 | docs/ecology/originfall_fauna_wildlife_master_plan_001.md.gz — Eagle | Large raptor predator for terrestrial/river ecosystems | Absent from living-fauna checked FAU-000001–36 and PAN-000001–60. Distinct hooked beak, broad wings. Different bill, body and wing silhouettes. |
| 19 | ⬜ Review/create | Living wildlife | Falcon — real adult wildlife visual | FAU-00059 | docs/ecology/originfall_fauna_wildlife_master_plan_001.md.gz — Falcon | Small rapid aerial predator | Absent from living-fauna checked FAU-000001–36 and PAN-000001–60. Distinct pointed wings. Different bill, body and wing silhouettes. |
| 20 | ⬜ Review/create | Living wildlife | Owl — real adult wildlife visual | FAU-00060 | docs/ecology/originfall_fauna_wildlife_master_plan_001.md.gz — Owl | Nocturnal rodent control | Absent from living-fauna checked FAU-000001–36 and PAN-000001–60. Distinct facial disk, soft feathers. |
| 21 | ⬜ Review/create | Living wildlife | Raven — real adult wildlife visual | FAU-00061 | docs/ecology/originfall_fauna_wildlife_master_plan_001.md.gz — Raven | Intelligent scavenger and forest/city ecology | Absent from living-fauna checked FAU-000001–36 and PAN-000001–60. Distinct glossy black plumage. |
| 22 | ⬜ Review/create | Living wildlife | Parrot — real adult wildlife visual | FAU-00063 | docs/ecology/originfall_fauna_wildlife_master_plan_001.md.gz — Parrot | Tropical forest seed dispersal | Absent from living-fauna checked FAU-000001–36 and PAN-000001–60. Distinct bright plumage, curved bill. |
| 23 | ⬜ Review/create | Living wildlife | Toucan — real adult wildlife visual | FAU-00064 | docs/ecology/originfall_fauna_wildlife_master_plan_001.md.gz — Toucan | Tropical fruit/seed dispersal with distinct large bill | Absent from living-fauna checked FAU-000001–36 and PAN-000001–60. Distinct large colorful bill. |
| 24 | ⬜ Review/create | Living wildlife | Hummingbird — real adult wildlife visual | FAU-00065 | docs/ecology/originfall_fauna_wildlife_master_plan_001.md.gz — Hummingbird | Nectar feeding and pollination | Absent from living-fauna checked FAU-000001–36 and PAN-000001–60. Distinct iridescent throat, tiny wings. |
| 25 | ⬜ Review/create | Living wildlife | Woodpecker — real adult wildlife visual | FAU-00066 | docs/ecology/originfall_fauna_wildlife_master_plan_001.md.gz — Woodpecker | Tree cavity creation and insect control | Absent from living-fauna checked FAU-000001–36 and PAN-000001–60. Distinct chisel bill, stiff tail. |
| 26 | ⬜ Review/create | Living wildlife | Swan — real adult wildlife visual | FAU-00067 | docs/ecology/originfall_fauna_wildlife_master_plan_001.md.gz — Swan | Wetland aquatic grazer | Absent from living-fauna checked FAU-000001–36 and PAN-000001–60. Distinct long curved neck. |
| 27 | ⬜ Review/create | Living wildlife | Flamingo — real adult wildlife visual | FAU-00070 | docs/ecology/originfall_fauna_wildlife_master_plan_001.md.gz — Flamingo | Shallow-water filter feeder | Absent from living-fauna checked FAU-000001–36 and PAN-000001–60. Distinct pink plumage, bent bill. |
| 28 | ⬜ Review/create | Living wildlife | Pelican — real adult wildlife visual | FAU-00071 | docs/ecology/originfall_fauna_wildlife_master_plan_001.md.gz — Pelican | Coastal/wetland fishery interaction | Absent from living-fauna checked FAU-000001–36 and PAN-000001–60. Distinct large throat pouch. |
| 29 | ⬜ Review/create | Living wildlife | Seagull — real adult wildlife visual | FAU-00072 | docs/ecology/originfall_fauna_wildlife_master_plan_001.md.gz — Seagull | Coastal fish and carrion scavenger | Absent from living-fauna checked FAU-000001–36 and PAN-000001–60. Distinct white-grey wings. |
| 30 | ⬜ Review/create | Living wildlife | Penguin — real adult wildlife visual | FAU-00074 | docs/ecology/originfall_fauna_wildlife_master_plan_001.md.gz — Penguin | Cold-ocean food-web seabird | Absent from living-fauna checked FAU-000001–36 and PAN-000001–60. Distinct black-white body, flipper wings. |
| 31 | ⬜ Review/create | Living wildlife | Dolphin — real adult wildlife visual | FAU-00081 | docs/ecology/originfall_fauna_wildlife_master_plan_001.md.gz — Dolphin | Social marine predator | Absent from living-fauna checked FAU-000001–36 and PAN-000001–60. Distinct streamlined body, dorsal fin. |
| 32 | ⬜ Review/create | Living wildlife | Orca — real adult wildlife visual | FAU-00082 | docs/ecology/originfall_fauna_wildlife_master_plan_001.md.gz — Orca | Marine apex predator | Absent from living-fauna checked FAU-000001–36 and PAN-000001–60. Distinct black-white markings. |
| 33 | ⬜ Review/create | Living wildlife | Blue whale — real adult wildlife visual | FAU-00083 | docs/ecology/originfall_fauna_wildlife_master_plan_001.md.gz — Blue whale | Open-ocean filter feeder | Absent from living-fauna checked FAU-000001–36 and PAN-000001–60. Distinct immense blue-grey body. |
| 34 | ⬜ Review/create | Living wildlife | Humpback whale — real adult wildlife visual | FAU-00084 | docs/ecology/originfall_fauna_wildlife_master_plan_001.md.gz — Humpback whale | Migrating marine filter feeder | Absent from living-fauna checked FAU-000001–36 and PAN-000001–60. Distinct long flippers, knobby head. |
| 35 | ⬜ Review/create | Living wildlife | Sperm whale — real adult wildlife visual | FAU-00085 | docs/ecology/originfall_fauna_wildlife_master_plan_001.md.gz — Sperm whale | Deep-ocean predator and squid food-web relationship | Absent from living-fauna checked FAU-000001–36 and PAN-000001–60. Distinct blocky head. |
| 36 | ⬜ Review/create | Living wildlife | Great white shark — real adult wildlife visual | FAU-00086 | docs/ecology/originfall_fauna_wildlife_master_plan_001.md.gz — Great white shark | Ocean apex predator | Absent from living-fauna checked FAU-000001–36 and PAN-000001–60. Distinct countershaded body, serrated teeth. |
| 37 | ⬜ Review/create | Living wildlife | Hammerhead shark — real adult wildlife visual | FAU-00088 | docs/ecology/originfall_fauna_wildlife_master_plan_001.md.gz — Hammerhead shark | Schooling coastal predator with unique cephalofoil | Absent from living-fauna checked FAU-000001–36 and PAN-000001–60. Distinct hammer-shaped head. |
| 38 | ⬜ Review/create | Living wildlife | Whale shark — real adult wildlife visual | FAU-00089 | docs/ecology/originfall_fauna_wildlife_master_plan_001.md.gz — Whale shark | Large pelagic filter feeder and marine biodiversity | Absent from living-fauna checked FAU-000001–36 and PAN-000001–60. Distinct spotted giant body. |
| 39 | ⬜ Review/create | Living wildlife | Manta ray — real adult wildlife visual | FAU-00090 | docs/ecology/originfall_fauna_wildlife_master_plan_001.md.gz — Manta ray | Pelagic filter-feeding ray distinct from fictional reef ray | Absent from living-fauna checked FAU-000001–36 and PAN-000001–60. Distinct broad winglike fins. Fictional Reefglide ray is not this real species. |
| 40 | ⬜ Review/create | Living wildlife | Stingray — real adult wildlife visual | FAU-00091 | docs/ecology/originfall_fauna_wildlife_master_plan_001.md.gz — Stingray | Benthic invertebrate predator | Absent from living-fauna checked FAU-000001–36 and PAN-000001–60. Distinct flat disk, tail spine. |
| 41 | ⬜ Review/create | Living wildlife | Tuna — real adult wildlife visual | FAU-00092 | docs/ecology/originfall_fauna_wildlife_master_plan_001.md.gz — Tuna | Open-ocean migratory fishery | Absent from living-fauna checked FAU-000001–36 and PAN-000001–60. Distinct torpedo body. Generic school proxy is not this identifiable fish. |
| 42 | ⬜ Review/create | Living wildlife | Salmon — real adult wildlife visual | FAU-00093 | docs/ecology/originfall_fauna_wildlife_master_plan_001.md.gz — Salmon | Migrating river/ocean food chain and fishery | Absent from living-fauna checked FAU-000001–36 and PAN-000001–60. Distinct silver body, seasonal red hue. Generic school proxy is not this identifiable fish. |
| 43 | ⬜ Review/create | Living wildlife | Carp — real adult wildlife visual | FAU-00095 | docs/ecology/originfall_fauna_wildlife_master_plan_001.md.gz — Carp | Freshwater pond/river fishery distinct carp body | Absent from living-fauna checked FAU-000001–36 and PAN-000001–60. Distinct barbels, deep body. Generic school proxy is not this identifiable fish. |
| 44 | ⬜ Review/create | Living wildlife | Catfish — real adult wildlife visual | FAU-00096 | docs/ecology/originfall_fauna_wildlife_master_plan_001.md.gz — Catfish | Freshwater fishery and bottom feeding | Absent from living-fauna checked FAU-000001–36 and PAN-000001–60. Distinct whisker barbels. Generic school proxy is not this identifiable fish. |
| 45 | ⬜ Review/create | Living wildlife | Electric eel — real adult wildlife visual | FAU-00098 | docs/ecology/originfall_fauna_wildlife_master_plan_001.md.gz — Electric eel | Tropical freshwater predator with eel body | Absent from living-fauna checked FAU-000001–36 and PAN-000001–60. Distinct elongated dark body. |
| 46 | ⬜ Review/create | Living wildlife | Seahorse — real adult wildlife visual | FAU-00099 | docs/ecology/originfall_fauna_wildlife_master_plan_001.md.gz — Seahorse | Shallow habitat indicator with unique grasping-tail anatomy | Absent from living-fauna checked FAU-000001–36 and PAN-000001–60. Distinct horse-shaped head. |
| 47 | ⬜ Review/create | Living wildlife | Clownfish — real adult wildlife visual | FAU-00100 | docs/ecology/originfall_fauna_wildlife_master_plan_001.md.gz — Clownfish | Reef fish and anemone mutualism | Absent from living-fauna checked FAU-000001–36 and PAN-000001–60. Distinct orange-white bands. |
| 48 | ⬜ Review/create | Living wildlife | Octopus — real adult wildlife visual | FAU-00104 | docs/ecology/originfall_fauna_wildlife_master_plan_001.md.gz — Octopus | Benthic mollusk predator | Absent from living-fauna checked FAU-000001–36 and PAN-000001–60. Distinct eight arms, shifting skin. |
| 49 | ⬜ Review/create | Living wildlife | Squid — real adult wildlife visual | FAU-00105 | docs/ecology/originfall_fauna_wildlife_master_plan_001.md.gz — Squid | Pelagic mollusk and fishery | Absent from living-fauna checked FAU-000001–36 and PAN-000001–60. Distinct mantle, tentacles. |
| 50 | ⬜ Review/create | Living wildlife | Jellyfish — real adult wildlife visual | FAU-00107 | docs/ecology/originfall_fauna_wildlife_master_plan_001.md.gz — Jellyfish | Marine plankton predator | Absent from living-fauna checked FAU-000001–36 and PAN-000001–60. Distinct translucent bell, tentacles. |
| 51 | ⬜ Review/create | Living wildlife | Sea turtle — real adult wildlife visual | FAU-00108 | docs/ecology/originfall_fauna_wildlife_master_plan_001.md.gz — Sea turtle | Ocean migration and nesting ecology | Absent from living-fauna checked FAU-000001–36 and PAN-000001–60. Distinct streamlined shell, flippers. |
| 52 | ⬜ Review/create | Living wildlife | Seal — real adult wildlife visual | FAU-00109 | docs/ecology/originfall_fauna_wildlife_master_plan_001.md.gz — Seal | Cold coastal marine predator | Absent from living-fauna checked FAU-000001–36 and PAN-000001–60. Distinct sleek body, flippers. |
| 53 | ⬜ Review/create | Living wildlife | Walrus — real adult wildlife visual | FAU-00111 | docs/ecology/originfall_fauna_wildlife_master_plan_001.md.gz — Walrus | Arctic shellfish feeder with distinct tusks | Absent from living-fauna checked FAU-000001–36 and PAN-000001–60. Distinct long tusks, whiskered muzzle. |
| 54 | ⬜ Review/create | Living wildlife | Crab — real adult wildlife visual | FAU-00112 | docs/ecology/originfall_fauna_wildlife_master_plan_001.md.gz — Crab | Coastal and freshwater benthic scavenging | Absent from living-fauna checked FAU-000001–36 and PAN-000001–60. Distinct hard carapace, pincers. Fictional Tidehorn crustacean does not represent real crab. |
| 55 | ⬜ Review/create | Living wildlife | Lobster — real adult wildlife visual | FAU-00113 | docs/ecology/originfall_fauna_wildlife_master_plan_001.md.gz — Lobster | Benthic crustacean fishery | Absent from living-fauna checked FAU-000001–36 and PAN-000001–60. Distinct large claws, segmented tail. |
| 56 | ⬜ Review/create | Living wildlife | Shrimp — real adult wildlife visual | FAU-00114 | docs/ecology/originfall_fauna_wildlife_master_plan_001.md.gz — Shrimp | Freshwater/marine crustacean fishery | Absent from living-fauna checked FAU-000001–36 and PAN-000001–60. Distinct small translucent body. |
| 57 | ⬜ Review/create | Living wildlife | Starfish — real adult wildlife visual | FAU-00116 | docs/ecology/originfall_fauna_wildlife_master_plan_001.md.gz — Starfish | Benthic predator/scavenger | Absent from living-fauna checked FAU-000001–36 and PAN-000001–60. Distinct five radial arms. |
| 58 | ⬜ Review/create | Living wildlife | Axolotl — real adult wildlife visual | FAU-00123 | docs/ecology/originfall_fauna_wildlife_master_plan_001.md.gz — Axolotl | Aquatic salamander and external gill anatomy | Absent from living-fauna checked FAU-000001–36 and PAN-000001–60. Distinct external feathery gills. |
| 59 | ⬜ Review/create | Living wildlife | Manatee — real adult wildlife visual | FAU-00124 | docs/ecology/originfall_fauna_wildlife_master_plan_001.md.gz — Manatee | Marine/river vegetative grazer | Absent from living-fauna checked FAU-000001–36 and PAN-000001–60. Distinct rounded body, paddle tail. |
| 60 | ⬜ Review/create | Living wildlife | Platypus — real adult wildlife visual | FAU-00125 | docs/ecology/originfall_fauna_wildlife_master_plan_001.md.gz — Platypus | River invertebrate predator with distinct monotreme anatomy | Absent from living-fauna checked FAU-000001–36 and PAN-000001–60. Distinct ducklike bill, webbed feet. |

### Building exteriors

| # | Status | Category | Proposed asset | Old source ID | Source record | Gameplay value | Missing-visual reason |
|---:|---|---|---|---|---|---|---|
| 1 | ⬜ Review/create | Building exteriors | Aluminium smelter hall | BLD-005616 | docs/buildings/originfall_buildings_mega_batch_141_180.md.gz#L180-L189 (decompressed Markdown) — Aluminium Smelter — Low-Resource | Aluminium production supply chain | BLD-000230 is a casting foundry, not a primary reduction hall; PBL-000138 is steel. Long sealed hall, external covered bulk handling, no technical process depicted. |
| 2 | ⬜ Review/create | Building exteriors | Titanium refining works exterior | BLD-005621 | docs/buildings/originfall_buildings_mega_batch_141_180.md.gz#L230-L239 (decompressed Markdown) — Titanium Refinery — Low-Resource | Specialty construction and transport materials | PBL-000188 is rare-earth art not titanium; closed pale industrial receiving slabs and low clean hall, no technical process. |
| 3 | ⬜ Review/create | Building exteriors | Precision lathe workshop exterior | BLD-005641 | docs/buildings/originfall_buildings_mega_batch_141_180.md.gz#L434-L443 (decompressed Markdown) — Precision Lathe Shop — Low-Resource | Precision replacement and repair components | PMC-000110 is a fictional bench-scale lathe prop; PBL-000189 blacksmith. Long sawtooth daylight workshop with stock racks. |
| 4 | ⬜ Review/create | Building exteriors | Bearing and rotating-part factory | BLD-005651 | docs/buildings/originfall_buildings_mega_batch_141_180.md.gz#L534-L543 (decompressed Markdown) — Bearing Factory — Low-Resource | Supports rotating machinery maintenance | PBL-000151 steel fabrication is not a bearing assembly plant; compact multi-bay shop with exterior crate pallets. |
| 5 | ⬜ Review/create | Building exteriors | Fastener factory exterior | BLD-005656 | docs/buildings/originfall_buildings_mega_batch_141_180.md.gz#L584-L593 (decompressed Markdown) — Fastener Factory — Low-Resource | Mass-produced bolts and fittings | PBL-000151 is heavy structural steel; dedicated small-component loading hall with multiple light dispatch bays. |
| 6 | ⬜ Review/create | Building exteriors | Hydraulic component workshop exterior | BLD-005661 | docs/buildings/originfall_buildings_mega_batch_141_180.md.gz#L634-L643 (decompressed Markdown) — Hydraulic Component Shop — Low-Resource | Construction and agricultural equipment repair | PBL-000189 a blacksmith; dedicated workshop with clean enclosed service hall and hose crate racks, no functional systems. |
| 7 | ⬜ Review/create | Building exteriors | CNC machining center exterior | BLD-005671 | docs/buildings/originfall_buildings_mega_batch_141_180.md.gz#L734-L743 (decompressed Markdown) — CNC Machining Center — Low-Resource | Modern precision manufacture | BLD-000235 steel forging and PBL-000151 heavy steelwork are not clean enclosed machine halls; taller segmented service block. |
| 8 | ⬜ Review/create | Building exteriors | Ceramic pipe works | BLD-005701 | docs/buildings/originfall_buildings_mega_batch_141_180.md.gz#L1038-L1047 (decompressed Markdown) — Ceramic Pipe Works — Low-Resource | Water and sanitation ceramic supply | BLD-000274 stoneware brickworks; distinct pipe stacking and round short open-ended cargo products. |
| 9 | ⬜ Review/create | Building exteriors | Optical lens workshop | BLD-005736 | docs/buildings/originfall_buildings_mega_batch_141_180.md.gz#L1392-L1401 (decompressed Markdown) — Optical Lens Shop — Low-Resource | Optical component manufacture | PBL-000155 flat glass sheets rather than precision lens-making; small glazed clerestory and controlled receiving annex. |
| 10 | ⬜ Review/create | Building exteriors | Glass fibre plant exterior | BLD-005741 | docs/buildings/originfall_buildings_mega_batch_141_180.md.gz#L1442-L1451 (decompressed Markdown) — Glass Fiber Plant — Low-Resource | Insulation and composite feedstock | PBL-000154 bottle and PBL-000155 sheet factories not fibre; lined exterior bale pallets and closed tall hall. |
| 11 | ⬜ Review/create | Building exteriors | Mirror coating works exterior | BLD-005751 | docs/buildings/originfall_buildings_mega_batch_141_180.md.gz#L1542-L1551 (decompressed Markdown) — Mirror Coating Factory — Low-Resource | Reflective panel supply | PBL-000155 glass sheet factory lacks reflective upright finished-product rack yard; coating process not represented. |
| 12 | ⬜ Review/create | Building exteriors | Cement grinding mill exterior | BLD-005771 | docs/buildings/originfall_buildings_mega_batch_141_180.md.gz#L1746-L1755 (decompressed Markdown) — Cement Grinding Mill — Low-Resource | Binder refinement and dispatch | PBL-000135 clinker works precedes fine grinding; distinctive tall covered silos and roofed dispatch, no functional internals. |
| 13 | ⬜ Review/create | Building exteriors | Concrete pipe factory | BLD-005786 | docs/buildings/originfall_buildings_mega_batch_141_180.md.gz#L1896-L1905 (decompressed Markdown) — Concrete Pipe Factory — Low-Resource | Drainage and utility conduit supply | PBL-000156 beam/component yard does not offer large round pipe stocks; use dedicated pipe-ring rows. |
| 14 | ⬜ Review/create | Building exteriors | Concrete recycling plant | BLD-005796 | docs/buildings/originfall_buildings_mega_batch_141_180.md.gz#L1996-L2005 (decompressed Markdown) — Concrete Recycling Plant — Low-Resource | Recovered construction aggregates | PBL-000141 generic sorting yard; distinct aggregate rubble pile terraces and recovered aggregate storage bays. |
| 15 | ⬜ Review/create | Building exteriors | Industrial cotton spinning mill | BLD-005806 | docs/buildings/originfall_buildings_mega_batch_141_180.md.gz#L2100-L2109 (decompressed Markdown) — Cotton Spinning Mill — Low-Resource | Mechanized fibre-to-yarn conversion | BLD-000413 cotton spinning workshop early scale; long multi-floor mill with industrial clerestory and bale dock is distinct. |
| 16 | ⬜ Review/create | Building exteriors | Silk reeling workshop exterior | BLD-005821 | docs/buildings/originfall_buildings_mega_batch_141_180.md.gz#L2250-L2259 (decompressed Markdown) — Silk Reeling Workshop — Low-Resource | Cocoon-to-silk processing | PBL-000171 rearing house and PMC-000032 reeling tool not a workshop exterior, separate screened veranda and cocoon basket area. |
| 17 | ⬜ Review/create | Building exteriors | Industrial textile dye house | BLD-005826 | docs/buildings/originfall_buildings_mega_batch_141_180.md.gz#L2300-L2309 (decompressed Markdown) — Industrial Dye House — Low-Resource | Cloth finishing | BLD-000433 cotton dyeing house early cloth craft; industrial enclosed hall with exterior coloured cloth bundles and closed tanks. |
| 18 | ⬜ Review/create | Building exteriors | Canning factory exterior | BLD-005861 | docs/buildings/originfall_buildings_mega_batch_141_180.md.gz#L2654-L2663 (decompressed Markdown) — Canning Factory — Low-Resource | Shelf-stable food production | PBL-000033 labels/packages not canning; distinct tin crate loading and sterilized-production facade art only. |
| 19 | ⬜ Review/create | Building exteriors | Freeze-drying food facility | BLD-005871 | docs/buildings/originfall_buildings_mega_batch_141_180.md.gz#L2754-L2763 (decompressed Markdown) — Freeze Drying Plant — Low-Resource | Advanced food preservation | PBL-000021 vegetable dehydration and PBL-000034 cold warehouse; distinct insulated loading vestibules and generic roof cooling. |
| 20 | ⬜ Review/create | Building exteriors | Animal-powered grain mill shelter | BLD-005886 | docs/buildings/originfall_buildings_mega_batch_141_180.md.gz#L2908-L2917 (decompressed Markdown) — Animal Powered Mill — Low-Resource | Preindustrial grain processing | BLD-000075 grinding hut and WTR-000006 water wheel; dedicated open circular animal walking canopy lacking visible machinery mechanism. |
| 21 | ⬜ Review/create | Building exteriors | Water-powered grain mill | BLD-005891 | docs/buildings/originfall_buildings_mega_batch_141_180.md.gz#L2958-L2967 (decompressed Markdown) — Water Grain Mill — Low-Resource | Preindustrial flour economy | BLD-000136 water-powered sawmill is timber handling; grain mill masonry multistorey tower, flour sack porch. |
| 22 | ⬜ Review/create | Building exteriors | Wind-powered grain mill | BLD-005896 | docs/buildings/originfall_buildings_mega_batch_141_180.md.gz#L3008-L3017 (decompressed Markdown) — Wind Grain Mill — Low-Resource | Wind-driven historical food processing | BLD-000137 wind-powered sawmill and energy wind turbines; characteristic windmill tower with decorative sails and grain dock. |
| 23 | ⬜ Review/create | Building exteriors | Steam flour mill | BLD-005901 | docs/buildings/originfall_buildings_mega_batch_141_180.md.gz#L3058-L3067 (decompressed Markdown) — Steam Flour Mill — Low-Resource | Industrial transition in milling | BLD-000138 steam sawmill; compact tall masonry grain mill with sack loading and decorative chimney. |
| 24 | ⬜ Review/create | Building exteriors | Industrial bread factory | BLD-005916 | docs/buildings/originfall_buildings_mega_batch_141_180.md.gz#L3208-L3217 (decompressed Markdown) — Industrial Bread Plant — Low-Resource | High-volume urban food supply | PBL-000065 bakery retail and BLD-000078 community bread oven; distinct long food factory with loading bays. |
| 25 | ⬜ Review/create | Building exteriors | Cheese aging cellars exterior | BLD-005966 | docs/buildings/originfall_buildings_mega_batch_141_180.md.gz#L3716-L3725 (decompressed Markdown) — Cheese Aging Cellar — Low-Resource | Cold-resilient regional food storage | PBL-000025 cheese/yogurt production and BLD-000026 root cellar; masonry earth-bank maturation entrance and dairy dispatch shed. |
| 26 | ⬜ Review/create | Building exteriors | Bone meal processing exterior | BLD-005981 | docs/buildings/originfall_buildings_mega_batch_141_180.md.gz#L3866-L3875 (decompressed Markdown) — Bone Meal Factory — Low-Resource | Recovered agricultural nutrients | BLD-000088 bone workshop and PBL-000153 fertilizer blending; dedicated closed byproduct receiving and bag dispatch. |
| 27 | ⬜ Review/create | Building exteriors | Feather processing plant exterior | BLD-005991 | docs/buildings/originfall_buildings_mega_batch_141_180.md.gz#L3966-L3975 (decompressed Markdown) — Feather Processing Plant — Low-Resource | Poultry byproducts and textile stocks | PBL-000026 meat packing and PRS poultry material props; lightweight bale yard and sealed hall, no actual operation. |
| 28 | ⬜ Review/create | Building exteriors | Seaweed cultivation field | BLD-006016 | docs/buildings/originfall_buildings_mega_batch_141_180.md.gz#L4220-L4229 (decompressed Markdown) — Seaweed Farm — Low-Resource | Marine agriculture | BLD-000619 seaweed hatchery is a station, not offshore rows of floating cultivation markers; distinct aquatic tile. |
| 29 | ⬜ Review/create | Building exteriors | Shellfish nursery rafts | BLD-006021 | docs/buildings/originfall_buildings_mega_batch_141_180.md.gz#L4270-L4279 (decompressed Markdown) — Shellfish Nursery — Low-Resource | Marine aquaculture | BLD-000617 oyster hatchery; offshore nursery visual with floating rectangle clusters, distinct from building. |
| 30 | ⬜ Review/create | Building exteriors | Pulp mill exterior | BLD-006061 | docs/buildings/originfall_buildings_mega_batch_141_180.md.gz#L4674-L4683 (decompressed Markdown) — Pulp Mill — Low-Resource | Paper production raw stock | PBL-000112 lumber seasoning and BLD-000159 veneer factory; cylindrical closed decorative pulp storage and timber dock. |
| 31 | ⬜ Review/create | Building exteriors | Paper mill exterior | BLD-006066 | docs/buildings/originfall_buildings_mega_batch_141_180.md.gz#L4724-L4733 (decompressed Markdown) — Paper Factory — Low-Resource | Writing, packaging and culture | BLD-000159 wood veneer factory not paper production; long light industrial silhouette and cylindrical paper rolls. |
| 32 | ⬜ Review/create | Building exteriors | Mountain ropeway station | BLD-006136 | docs/buildings/originfall_buildings_mega_batch_141_180.md.gz#L5432-L5441 (decompressed Markdown) — Mountain Ropeway Station — Low-Resource | Steep terrain logistics | BLD-001353 alpine stone cottage; dedicated station deck with short decorative overhead pulley motif, no engineered mechanism. |
| 33 | ⬜ Review/create | Building exteriors | Avalanche refuge exterior | BLD-006141 | docs/buildings/originfall_buildings_mega_batch_141_180.md.gz#L5482-L5491 (decompressed Markdown) — Avalanche Refuge — Low-Resource | Mountain rescue shelter | BLD-001561 snow emergency shelter is residential; wedge-back semi-recessed compact mountain refuge exterior. |
| 34 | ⬜ Review/create | Building exteriors | Coastal desalination house | BLD-006196 | docs/buildings/originfall_buildings_mega_batch_141_180.md.gz#L6036-L6045 (decompressed Markdown) — Coastal Desalination House — Low-Resource | Water scarcity and coastal development | PBL-000178 general water treatment has open basins; separate closed shoreline treatment hall with sea-side inlet art. |
| 35 | ⬜ Review/create | Building exteriors | Floating service pontoon | BLD-006211 | docs/buildings/originfall_buildings_mega_batch_141_180.md.gz#L6190-L6199 (decompressed Markdown) — Floating Service Pontoon — Low-Resource | Waterborne settlement services | WTR-000063 floating solar raft and BLD-000067 canoe landing; buoyant dock service hut and tie platforms. |
| 36 | ⬜ Review/create | Building exteriors | Flood refuge elevated hall | BLD-006221 | docs/buildings/originfall_buildings_mega_batch_141_180.md.gz#L6290-L6299 (decompressed Markdown) — Flood Refuge House — Low-Resource | Extreme seasonal flooding | PBL-000160 earthquake shelter is ground-supported; distinct tall open clearance and ramped refuge deck. |
| 37 | ⬜ Review/create | Building exteriors | Permafrost research station | BLD-006296 | docs/buildings/originfall_buildings_mega_batch_141_180.md.gz#L7048-L7057 (decompressed Markdown) — Permafrost Research Station — Low-Resource | Cold-climate monitoring | BLD-001571 pile home is housing; elevated research outpost with paired observation mast and equipment porch. |
| 38 | ⬜ Review/create | Building exteriors | Rainforest biodiversity station | BLD-006356 | docs/buildings/originfall_buildings_mega_batch_141_180.md.gz#L7652-L7661 (decompressed Markdown) — Rainforest Biodiversity Station — Low-Resource | Local ecosystem studies | PBL-000062 fictional veterinary/ecology research generic lab; distinctive high canopy observation deck, forest field office. |
| 39 | ⬜ Review/create | Building exteriors | Volcanic hazard observatory | BLD-006396 | docs/buildings/originfall_buildings_mega_batch_141_180.md.gz#L8056-L8065 (decompressed Markdown) — Volcanic Hazard Observatory — Low-Resource | Hazard monitoring for settlements | BLD-001604 geothermal house and PBL-000197 wildfire tower; low observatory with exterior decorative sensors, remote observation. |
| 40 | ⬜ Review/create | Building exteriors | Sand filtration waterworks | BLD-006411 | docs/buildings/originfall_buildings_mega_batch_141_180.md.gz#L8210-L8219 (decompressed Markdown) — Sand Filter Station — Low-Resource | Preindustrial water clarification | PBL-000178 modern general water plant; open stone gravel beds with small service hut and channels as art. |
| 41 | ⬜ Review/create | Building exteriors | Reed-bed water treatment wetland | BLD-006451 | docs/buildings/originfall_buildings_mega_batch_141_180.md.gz#L8614-L8623 (decompressed Markdown) — Reed Bed Treatment Plant — Low-Resource | Nature-based municipal sanitation | PBL-000180 compact industrial sewage; reed bed terraces and boardwalk with open wetland basin. |
| 42 | ⬜ Review/create | Building exteriors | Nutrient recovery facility exterior | BLD-006471 | docs/buildings/originfall_buildings_mega_batch_141_180.md.gz#L8814-L8823 (decompressed Markdown) — Nutrient Recovery Facility — Low-Resource | Recycling sanitation outputs | PBL-000180 wastewater yard and PBL-000153 fertilizer blending; closed transfer hall with bagged output yard. |
| 43 | ⬜ Review/create | Building exteriors | Closed-loop water reclamation plant exterior | BLD-006476 | docs/buildings/originfall_buildings_mega_batch_141_180.md.gz#L8864-L8873 (decompressed Markdown) — Advanced Water Reclamation Plant — Low-Resource | Advanced reuse water supply | PBL-000178 general open basins; distinct fully roofed modular clean utility campus, no treatment mechanism. |
| 44 | ⬜ Review/create | Building exteriors | Glass recycling yard exterior | BLD-006496 | docs/buildings/originfall_buildings_mega_batch_141_180.md.gz#L9068-L9077 (decompressed Markdown) — Glass Recycling Plant — Low-Resource | Cullet reuse | PBL-000141 generic sorting yard and PBL-000155 flat glass plant; segregated colorful glass pile bays. |
| 45 | ⬜ Review/create | Building exteriors | Paper recycling mill exterior | BLD-006501 | docs/buildings/originfall_buildings_mega_batch_141_180.md.gz#L9118-L9127 (decompressed Markdown) — Paper Recycling Mill — Low-Resource | Paper consumption recovery | PBL-000141 generic sorting; mixed paper bale yard with closed pulping hall distinct from fresh wood pulp. |
| 46 | ⬜ Review/create | Building exteriors | Plastic reprocessing plant exterior | BLD-006506 | docs/buildings/originfall_buildings_mega_batch_141_180.md.gz#L9168-L9177 (decompressed Markdown) — Plastic Reprocessing Plant — Low-Resource | Polymer material recovery | PBL-000141 generic mixed sorting; dedicated coloured plastic bundles, loading cage and extruded product storage as art. |
| 47 | ⬜ Review/create | Building exteriors | Battery recycling center exterior | BLD-006511 | docs/buildings/originfall_buildings_mega_batch_141_180.md.gz#L9218-L9227 (decompressed Markdown) — Battery Recycling Center — Low-Resource | Responsible exhausted battery recovery | PBL-000158 new battery manufacture and PBL-000143 hazardous holding; fenced receiving and closed recycling hall distinct, no processing details. |
| 48 | ⬜ Review/create | Building exteriors | Electronic scrap recovery depot | BLD-006516 | docs/buildings/originfall_buildings_mega_batch_141_180.md.gz#L9268-L9277 (decompressed Markdown) — Electronic Waste Recovery Plant — Low-Resource | E-waste reuse | PBL-000141 general sorting and PBL-000157 circuit assembly; electronics-crate bins, covered dispatch canopy, no chemical recovery. |
| 49 | ⬜ Review/create | Building exteriors | Flywheel energy storage hall exterior | BLD-006586 | docs/buildings/originfall_buildings_mega_batch_141_180.md.gz#L9976-L9985 (decompressed Markdown) — Flywheel Storage Plant — Low-Resource | Future energy buffering | PBL-000181 substation and PBL-000169 microgrid shelter; enclosed low dome annex, no flywheel internals. |
| 50 | ⬜ Review/create | Building exteriors | Thermal energy storage exterior | BLD-006591 | docs/buildings/originfall_buildings_mega_batch_141_180.md.gz#L10026-L10035 (decompressed Markdown) — Thermal Storage Facility — Low-Resource | Regional heat buffering | PBL-000147 district heating utility; independent warm-toned closed storage towers and pump house silhouettes, no functional details. |
| 51 | ⬜ Review/create | Building exteriors | AI research institute exterior | BLD-006831 | docs/buildings/originfall_buildings_mega_batch_141_180.md.gz#L12450-L12459 (decompressed Markdown) — AI Research Institute — Low-Resource | Advanced research and autonomy | PBL-000053 data center is industrial compute and PBL-000047 university broad campus; distinctive research pavilion with shaded glass atrium exterior. |
| 52 | ⬜ Review/create | Building exteriors | Census and civil registry exterior | BLD-006851 | docs/buildings/originfall_buildings_mega_batch_141_180.md.gz#L12654-L12663 (decompressed Markdown) — Census Registry — Low-Resource | Population and civil records | BLD-001111 village records hall is small generic; distinctive accessible public office with archive wing and covered registration porch. |
| 53 | ⬜ Review/create | Building exteriors | Civic courthouse exterior | BLD-006861 | docs/buildings/originfall_buildings_mega_batch_141_180.md.gz#L12754-L12763 (decompressed Markdown) — Court House — Low-Resource | Justice and dispute resolution | BLD-001143 civic hub and PBL-000044 open council shelter; formal courthouse colonnade and public steps. |
| 54 | ⬜ Review/create | Building exteriors | Disaster coordination center exterior | BLD-006871 | docs/buildings/originfall_buildings_mega_batch_141_180.md.gz#L12854-L12863 (decompressed Markdown) — Disaster Coordination Center — Low-Resource | Regional rescue coordination | PBL-000042 vehicle depot and PBL-000159 food/water distribution; communications-led operations center with external staging. |
| 55 | ⬜ Review/create | Building exteriors | Mountain search-rescue post | BLD-006901 | docs/buildings/originfall_buildings_mega_batch_141_180.md.gz#L13158-L13167 (decompressed Markdown) — Mountain Rescue Post — Low-Resource | Remote rescue access | PBL-000040 ambulance depot and PBL-000197 wildfire lookout; compact alpine rescue chalet with covered gear yard. |
| 56 | ⬜ Review/create | Building exteriors | Open-air barter square | BLD-006921 | docs/buildings/originfall_buildings_mega_batch_141_180.md.gz#L13362-L13371 (decompressed Markdown) — Barter Square — Low-Resource | Early local commerce | PBL-000072 wholesale market and PBL-000194 civic plaza; permanent low trade booths surrounding central open area. |
| 57 | ⬜ Review/create | Building exteriors | Covered historical bazaar | BLD-006931 | docs/buildings/originfall_buildings_mega_batch_141_180.md.gz#L13462-L13471 (decompressed Markdown) — Covered Bazaar — Low-Resource | Urban historical trade | PBL-000075 village store and PBL-000072 food warehouse; distinct arched arcade and shaded traversal, exterior frontage only. |
| 58 | ⬜ Review/create | Building exteriors | Commodity exchange hall | BLD-006941 | docs/buildings/originfall_buildings_mega_batch_141_180.md.gz#L13562-L13571 (decompressed Markdown) — Commodity Exchange Hall — Low-Resource | Regional wholesale transactions | PBL-000048 bank office and PBL-000072 market depot; public ceremonial market exchange exterior distinct from both. |
| 59 | ⬜ Review/create | Building exteriors | Messenger relay house | BLD-006966 | docs/buildings/originfall_buildings_mega_batch_141_180.md.gz#L13816-L13825 (decompressed Markdown) — Messenger Relay House — Low-Resource | Historical long-distance communication | PBL-000057 rural postal sorting modern; small roadside stone relay and horse rest-side shelter, outside only. |
| 60 | ⬜ Review/create | Building exteriors | Historical printworks exterior | BLD-006971 | docs/buildings/originfall_buildings_mega_batch_141_180.md.gz#L13866-L13875 (decompressed Markdown) — Printing Press — Low-Resource | Print publishing and knowledge spread | BLD-000891 literacy archive and PMC-000051 textile printing not publishing; narrow daylight workshop with newspaper bundles. |
| 61 | ⬜ Review/create | Building exteriors | Telegraph office exterior | BLD-006976 | docs/buildings/originfall_buildings_mega_batch_141_180.md.gz#L13916-L13925 (decompressed Markdown) — Telegraph Office — Low-Resource | Early electrical communication | PBL-000145 modern telecom exchange not early wire office; compact historic station with decorative pole line. |
| 62 | ⬜ Review/create | Building exteriors | Radio broadcast station exterior | BLD-006981 | docs/buildings/originfall_buildings_mega_batch_141_180.md.gz#L13966-L13975 (decompressed Markdown) — Radio Transmission Station — Low-Resource | Broadcast communication | PBL-000145 telecom base uses generic tower; distinctive broadcast mast with separate studio wing. |
| 63 | ⬜ Review/create | Building exteriors | Satellite ground station | BLD-006991 | docs/buildings/originfall_buildings_mega_batch_141_180.md.gz#L14066-L14075 (decompressed Markdown) — Satellite Ground Station — Low-Resource | Civil satellite communication | PBL-000145 telecom tower and PBL-000052 astronomical observatory platform; large dish landmark and closed receiver building. |
| 64 | ⬜ Review/create | Building exteriors | Deep-space communications array | BLD-006996 | docs/buildings/originfall_buildings_mega_batch_141_180.md.gz#L14116-L14125 (decompressed Markdown) — Deep Space Communications Array — Low-Resource | Hypothetical far-future communications | BLD-001175 deep space research module is sealed habitat; array of dish silhouettes with remote control hut, no engineering. |
| 65 | ⬜ Review/create | Building exteriors | Craft exhibition pavilion | BLD-007006 | docs/buildings/originfall_buildings_mega_batch_141_180.md.gz#L14220-L14229 (decompressed Markdown) — Craft Exhibition House — Low-Resource | Cultural trade and craft heritage | PBL-000076 pottery retail; covered exhibition court with display plinths not retail. |
| 66 | ⬜ Review/create | Building exteriors | Village open-air theatre | BLD-007011 | docs/buildings/originfall_buildings_mega_batch_141_180.md.gz#L14270-L14279 (decompressed Markdown) — Village Theatre — Low-Resource | Performing arts and culture | BLD-000037 meeting shelter; tiered seating outside with roofed stage distinct from council plaza. |
| 67 | ⬜ Review/create | Building exteriors | Public bathhouse exterior | BLD-007016 | docs/buildings/originfall_buildings_mega_batch_141_180.md.gz#L14320-L14329 (decompressed Markdown) — Public Bath House — Low-Resource | Historical hygiene | BLD-000034 latrine and PBL-000178 water utility; domed ventilation roofs, courtyards exterior only. |
| 68 | ⬜ Review/create | Building exteriors | Museum exterior | BLD-007021 | docs/buildings/originfall_buildings_mega_batch_141_180.md.gz#L14370-L14379 (decompressed Markdown) — Museum — Low-Resource | Cultural preservation | BLD-000891 archive stores records and PBL-000047 university education; formal museum frontage and wing blocks around display plaza. |
| 69 | ⬜ Review/create | Building exteriors | Open civic sports arena | BLD-007026 | docs/buildings/originfall_buildings_mega_batch_141_180.md.gz#L14420-L14429 (decompressed Markdown) — Sports Arena — Low-Resource | Recreation public services | PBL-000194 civic plaza not stadium; explicit outdoor stepped seating bowl and playing surface. |
| 70 | ⬜ Review/create | Building exteriors | Digital media studio exterior | BLD-007031 | docs/buildings/originfall_buildings_mega_batch_141_180.md.gz#L14470-L14479 (decompressed Markdown) — Digital Media Studio — Low-Resource | Cultural and information production | PBL-000145 telecom exchange or PBL-000053 data center; soundstage exterior and public media storefront. |
| 71 | ⬜ Review/create | Building exteriors | Immersive culture pavilion | BLD-007036 | docs/buildings/originfall_buildings_mega_batch_141_180.md.gz#L14520-L14529 (decompressed Markdown) — Immersive Culture Center — Low-Resource | Future recreation and education | PBL-000047 university and PBL-000054 research not public exhibition; sculpted hall with external gathering deck. |
| 72 | ⬜ Review/create | Building exteriors | Riverbank restoration depot | BLD-007051 | docs/buildings/originfall_buildings_mega_batch_141_180.md.gz#L14674-L14683 (decompressed Markdown) — Riverbank Restoration Depot — Low-Resource | Riparian rehabilitation | PBL-000164 forest ranger and PBL-000110 orchard nursery; distinct bundle holding/riparian planting terraces adjacent bank. |
| 73 | ⬜ Review/create | Building exteriors | Wetland rehabilitation station | BLD-007056 | docs/buildings/originfall_buildings_mega_batch_141_180.md.gz#L14724-L14733 (decompressed Markdown) — Wetland Rehabilitation Station — Low-Resource | Habitat restoration | PRS wetland terrain and PBL-000174 waterfowl filter; raised conservation station and ecological propagation ponds. |
| 74 | ⬜ Review/create | Building exteriors | Soil remediation facility exterior | BLD-007066 | docs/buildings/originfall_buildings_mega_batch_141_180.md.gz#L14824-L14833 (decompressed Markdown) — Soil Remediation Facility — Low-Resource | Land rehabilitation | PBL-000017 compost and PBL-000141 material sorting; segregated soil patch cells adjacent closed sorting shed. |
| 75 | ⬜ Review/create | Building exteriors | Coral restoration shore station | BLD-007071 | docs/buildings/originfall_buildings_mega_batch_141_180.md.gz#L14874-L14883 (decompressed Markdown) — Coral Restoration Lab — Low-Resource | Marine ecology | PBL-000062 generic ecology station; distinct shore aquarium-like closed building with external shaded water nursery. |
| 76 | ⬜ Review/create | Building exteriors | Electromechanical computing hall exterior | BLD-007086 | docs/buildings/originfall_buildings_mega_batch_141_180.md.gz#L15028-L15037 (decompressed Markdown) — Electromechanical Computing Hall — Low-Resource | Historical computing infrastructure | PBL-000053 modern data center; masonry historical campus style with decorative cooling louvers. |
| 77 | ⬜ Review/create | Building exteriors | Edge computing station exterior | BLD-007106 | docs/buildings/originfall_buildings_mega_batch_141_180.md.gz#L15228-L15237 (decompressed Markdown) — Edge Computing Station — Low-Resource | Distributed services | PBL-000053 full data campus; compact neighborhood micro-server kiosk silhouette, independent siting. |
| 78 | ⬜ Review/create | Building exteriors | Space greenhouse exterior | BLD-007126 | docs/buildings/originfall_buildings_mega_batch_141_180.md.gz#L15432-L15441 (decompressed Markdown) — Space Greenhouse — Low-Resource | Future offworld cultivation | PBL-000108 earth greenhouse and BLD-001171 orbital research module; fictional closed segmented greenhouse shell and external docking collar only. |
| 79 | ⬜ Review/create | Building exteriors | Regolith-shielded habitat exterior | BLD-007131 | docs/buildings/originfall_buildings_mega_batch_141_180.md.gz#L15482-L15491 (decompressed Markdown) — Regolith Shielded Habitat — Low-Resource | Offworld housing | BLD-001188 radiation shielded life support module; distinct mound-covered housing entrances and grouped shielded residential shell. |
| 80 | ⬜ Review/create | Building exteriors | Rotating space settlement exterior | BLD-007151 | docs/buildings/originfall_buildings_mega_batch_141_180.md.gz#L15682-L15691 (decompressed Markdown) — Rotating Space Settlement — Low-Resource | Fictional orbital urbanism | BLD-001181 orbital life-support module; independently distinctive toroidal inhabited-city silhouette, decorative concept only. |

### Edible resource stocks

| # | Status | Category | Proposed asset | Old source ID | Source record | Gameplay value | Missing-visual reason |
|---:|---|---|---|---|---|---|---|
| 1 | ⬜ Review/create | Edible resource stocks | Apple harvest stock | 1 | docs/resource_catalog.md — Wild apple | round stalked apples with concave blossom ends in a loose pile; inventory, trade, storage and food-production input visual. | PLT-000001 represents living flora/wildlife or existing source form, not detached harvested inventory stock; new product is a standalone harvest/stock composition. No identical primary or active queue item in checked register. |
| 2 | ⬜ Review/create | Edible resource stocks | Pear harvest stock | 2 | docs/resource_catalog.md — Wild pear | tapered neck, broad fruit base and stem; inventory, trade, storage and food-production input visual. | PLT-000002 represents living flora/wildlife or existing source form, not detached harvested inventory stock; new product is a standalone harvest/stock composition. No identical primary or active queue item in checked register. |
| 3 | ⬜ Review/create | Edible resource stocks | Blackberry harvest stock | 4 | docs/resource_catalog.md — Blackberry | clustered drupelet berry surface and sharply lobed berries; inventory, trade, storage and food-production input visual. | PLT-000004 represents living flora/wildlife or existing source form, not detached harvested inventory stock; new product is a standalone harvest/stock composition. No identical primary or active queue item in checked register. |
| 4 | ⬜ Review/create | Edible resource stocks | Blueberry harvest stock | 6 | docs/resource_catalog.md — Blueberry | small round berries with crown-shaped calyx; inventory, trade, storage and food-production input visual. | PLT-000006 represents living flora/wildlife or existing source form, not detached harvested inventory stock; new product is a standalone harvest/stock composition. No identical primary or active queue item in checked register. |
| 5 | ⬜ Review/create | Edible resource stocks | Strawberry harvest stock | 8 | docs/resource_catalog.md — Wild strawberry | conical seeded berries with leafy caps; inventory, trade, storage and food-production input visual. | PLT-000008 represents living flora/wildlife or existing source form, not detached harvested inventory stock; new product is a standalone harvest/stock composition. No identical primary or active queue item in checked register. |
| 6 | ⬜ Review/create | Edible resource stocks | Fig harvest stock | 16 | docs/resource_catalog.md — Wild fig | pear-shaped fig with cut seed-filled cross section; inventory, trade, storage and food-production input visual. | PLT-000016 represents living flora/wildlife or existing source form, not detached harvested inventory stock; new product is a standalone harvest/stock composition. No identical primary or active queue item in checked register. |
| 7 | ⬜ Review/create | Edible resource stocks | Baobab pod harvest | 17 | docs/resource_catalog.md — Baobab fruit | elongated rough woody pod with exposed pale sections; inventory, trade, storage and food-production input visual. | PLT-000017 represents living flora/wildlife or existing source form, not detached harvested inventory stock; new product is a standalone harvest/stock composition. No identical primary or active queue item in checked register. |
| 8 | ⬜ Review/create | Edible resource stocks | Tamarind pod harvest | 19 | docs/resource_catalog.md — Tamarind pod | curved segmented pods; inventory, trade, storage and food-production input visual. | PLT-000019 represents living flora/wildlife or existing source form, not detached harvested inventory stock; new product is a standalone harvest/stock composition. No identical primary or active queue item in checked register. |
| 9 | ⬜ Review/create | Edible resource stocks | Mango harvest stock | 20 | docs/resource_catalog.md — Wild mango | asymmetric oval fruit with a cut cheek; inventory, trade, storage and food-production input visual. | PLT-000020 represents living flora/wildlife or existing source form, not detached harvested inventory stock; new product is a standalone harvest/stock composition. No identical primary or active queue item in checked register. |
| 10 | ⬜ Review/create | Edible resource stocks | Breadfruit harvest stock | 21 | docs/resource_catalog.md — Breadfruit | rounded knobbly green fruit; inventory, trade, storage and food-production input visual. | PLT-000021 represents living flora/wildlife or existing source form, not detached harvested inventory stock; new product is a standalone harvest/stock composition. No identical primary or active queue item in checked register. |
| 11 | ⬜ Review/create | Edible resource stocks | Jackfruit harvest stock | 22 | docs/resource_catalog.md — Jackfruit | large elongated spiked fruit and exposed pods; inventory, trade, storage and food-production input visual. | PLT-000022 represents living flora/wildlife or existing source form, not detached harvested inventory stock; new product is a standalone harvest/stock composition. No identical primary or active queue item in checked register. |
| 12 | ⬜ Review/create | Edible resource stocks | Guava harvest stock | 23 | docs/resource_catalog.md — Guava | small rough fruit and seed-speckled sliced fruit; inventory, trade, storage and food-production input visual. | PLT-000023 represents living flora/wildlife or existing source form, not detached harvested inventory stock; new product is a standalone harvest/stock composition. No identical primary or active queue item in checked register. |
| 13 | ⬜ Review/create | Edible resource stocks | Passion fruit harvest stock | 24 | docs/resource_catalog.md — Passion fruit | round rind split to show pulp seeds; inventory, trade, storage and food-production input visual. | PLT-000024 represents living flora/wildlife or existing source form, not detached harvested inventory stock; new product is a standalone harvest/stock composition. No identical primary or active queue item in checked register. |
| 14 | ⬜ Review/create | Edible resource stocks | Prickly pear harvest stock | 25 | docs/resource_catalog.md — Prickly pear fruit | elongated red fruit with dotted areoles; inventory, trade, storage and food-production input visual. | PLT-000025 represents living flora/wildlife or existing source form, not detached harvested inventory stock; new product is a standalone harvest/stock composition. No identical primary or active queue item in checked register. |
| 15 | ⬜ Review/create | Edible resource stocks | Peach harvest stock | 128 | docs/resource_catalog.md — Peach | fuzzy round fruit with pronounced seam and cut stone; inventory, trade, storage and food-production input visual. | PLT-000118 represents living flora/wildlife or existing source form, not detached harvested inventory stock; new product is a standalone harvest/stock composition. No identical primary or active queue item in checked register. |
| 16 | ⬜ Review/create | Edible resource stocks | Cherry harvest stock | 131 | docs/resource_catalog.md — Cherry | paired small fruit with curved stems; inventory, trade, storage and food-production input visual. | PLT-000121 represents living flora/wildlife or existing source form, not detached harvested inventory stock; new product is a standalone harvest/stock composition. No identical primary or active queue item in checked register. |
| 17 | ⬜ Review/create | Edible resource stocks | Olive harvest stock | 132 | docs/resource_catalog.md — Olive | small ovoid fruit and loose stones; inventory, trade, storage and food-production input visual. | No exact standalone harvested/processed stock in 3,432 checked primary register or active queue. Prepared dishes and equipment are separate visual roles. |
| 18 | ⬜ Review/create | Edible resource stocks | Date fruit harvest stock | 133 | docs/resource_catalog.md — Date | elongated wrinkled fruit; inventory, trade, storage and food-production input visual. | No exact standalone harvested/processed stock in 3,432 checked primary register or active queue. Prepared dishes and equipment are separate visual roles. |
| 19 | ⬜ Review/create | Edible resource stocks | Banana fruit bunch | 134 | docs/resource_catalog.md — Banana | curved hand of attached fruits; unlike planting suckers; inventory, trade, storage and food-production input visual. | No exact standalone harvested/processed stock in 3,432 checked primary register or active queue. Prepared dishes and equipment are separate visual roles. |
| 20 | ⬜ Review/create | Edible resource stocks | Orange harvest stock | 135 | docs/resource_catalog.md — Orange | dimpled round citrus, visible segments in cut half; inventory, trade, storage and food-production input visual. | PLT-000125 represents living flora/wildlife or existing source form, not detached harvested inventory stock; new product is a standalone harvest/stock composition. No identical primary or active queue item in checked register. |
| 21 | ⬜ Review/create | Edible resource stocks | Lemon harvest stock | 136 | docs/resource_catalog.md — Lemon | tapered yellow citrus and cut wedges; inventory, trade, storage and food-production input visual. | PLT-000126 represents living flora/wildlife or existing source form, not detached harvested inventory stock; new product is a standalone harvest/stock composition. No identical primary or active queue item in checked register. |
| 22 | ⬜ Review/create | Edible resource stocks | Grape bunch harvest | 138 | docs/resource_catalog.md — Grape | branched compact clustered berries; unlike cuttings; inventory, trade, storage and food-production input visual. | No exact standalone harvested/processed stock in 3,432 checked primary register or active queue. Prepared dishes and equipment are separate visual roles. |
| 23 | ⬜ Review/create | Edible resource stocks | Pomegranate harvest stock | 139 | docs/resource_catalog.md — Pomegranate | crowned rind and cut seed chambers; inventory, trade, storage and food-production input visual. | PLT-000129 represents living flora/wildlife or existing source form, not detached harvested inventory stock; new product is a standalone harvest/stock composition. No identical primary or active queue item in checked register. |
| 24 | ⬜ Review/create | Edible resource stocks | Pineapple harvest stock | 141 | docs/resource_catalog.md — Pineapple | diamond-patterned fruit and blade crown; inventory, trade, storage and food-production input visual. | PLT-000131 represents living flora/wildlife or existing source form, not detached harvested inventory stock; new product is a standalone harvest/stock composition. No identical primary or active queue item in checked register. |
| 25 | ⬜ Review/create | Edible resource stocks | Cocoa bean stock | 142 | docs/resource_catalog.md — Cocoa bean | oval flat edible commodity beans; inventory, trade, storage and food-production input visual. | No exact standalone harvested/processed stock in 3,432 checked primary register or active queue. Prepared dishes and equipment are separate visual roles. |
| 26 | ⬜ Review/create | Edible resource stocks | Coffee cherry harvest stock | 143 | docs/resource_catalog.md — Coffee cherry | paired cherry fruit around green beans; inventory, trade, storage and food-production input visual. | No exact standalone harvested/processed stock in 3,432 checked primary register or active queue. Prepared dishes and equipment are separate visual roles. |
| 27 | ⬜ Review/create | Edible resource stocks | Tea leaf harvested stock | 144 | docs/resource_catalog.md — Tea leaf | loose plucked leaf tips with curled leaves; inventory, trade, storage and food-production input visual. | No exact standalone harvested/processed stock in 3,432 checked primary register or active queue. Prepared dishes and equipment are separate visual roles. |
| 28 | ⬜ Review/create | Edible resource stocks | Coconut harvest stock | 35 | docs/resource_catalog.md — Coconut | fibrous shell half with white edible flesh; inventory, trade, storage and food-production input visual. | PLT-000035 represents living flora/wildlife or existing source form, not detached harvested inventory stock; new product is a standalone harvest/stock composition. No identical primary or active queue item in checked register. |
| 29 | ⬜ Review/create | Edible resource stocks | Hazelnut stock | 27 | docs/resource_catalog.md — Hazelnut | rounded brown hard shells and pale kernels; inventory, trade, storage and food-production input visual. | PLT-000027 represents living flora/wildlife or existing source form, not detached harvested inventory stock; new product is a standalone harvest/stock composition. No identical primary or active queue item in checked register. |
| 30 | ⬜ Review/create | Edible resource stocks | Chestnut stock | 29 | docs/resource_catalog.md — Chestnut | flattened glossy triangular nuts with pointed ends; inventory, trade, storage and food-production input visual. | PLT-000029 represents living flora/wildlife or existing source form, not detached harvested inventory stock; new product is a standalone harvest/stock composition. No identical primary or active queue item in checked register. |
| 31 | ⬜ Review/create | Edible resource stocks | Walnut stock | 30 | docs/resource_catalog.md — Walnut | corrugated shells and deeply lobed exposed kernels; inventory, trade, storage and food-production input visual. | PLT-000030 represents living flora/wildlife or existing source form, not detached harvested inventory stock; new product is a standalone harvest/stock composition. No identical primary or active queue item in checked register. |
| 32 | ⬜ Review/create | Edible resource stocks | Pine nut stock | 31 | docs/resource_catalog.md — Pine nut | slender pale teardrop kernels; inventory, trade, storage and food-production input visual. | PLT-000031 represents living flora/wildlife or existing source form, not detached harvested inventory stock; new product is a standalone harvest/stock composition. No identical primary or active queue item in checked register. |
| 33 | ⬜ Review/create | Edible resource stocks | Pecan stock | 33 | docs/resource_catalog.md — Pecan | long grooved elongated shells and kernels; inventory, trade, storage and food-production input visual. | PLT-000033 represents living flora/wildlife or existing source form, not detached harvested inventory stock; new product is a standalone harvest/stock composition. No identical primary or active queue item in checked register. |
| 34 | ⬜ Review/create | Edible resource stocks | Cashew nut stock | 37 | docs/resource_catalog.md — Cashew nut | distinctive curved kidney-shaped kernels; inventory, trade, storage and food-production input visual. | PLT-000037 represents living flora/wildlife or existing source form, not detached harvested inventory stock; new product is a standalone harvest/stock composition. No identical primary or active queue item in checked register. |
| 35 | ⬜ Review/create | Edible resource stocks | Brazil nut stock | 36 | docs/resource_catalog.md — Brazil nut | wedge-shaped angular pale kernels with skin; inventory, trade, storage and food-production input visual. | PLT-000036 represents living flora/wildlife or existing source form, not detached harvested inventory stock; new product is a standalone harvest/stock composition. No identical primary or active queue item in checked register. |
| 36 | ⬜ Review/create | Edible resource stocks | Harvested chanterelle mushrooms | 68 | docs/resource_catalog.md — Chanterelle | funnel-shaped irregular orange caps and stem; inventory, trade, storage and food-production input visual. | No exact standalone harvested/processed stock in 3,432 checked primary register or active queue. Prepared dishes and equipment are separate visual roles. |
| 37 | ⬜ Review/create | Edible resource stocks | Harvested porcini mushrooms | 69 | docs/resource_catalog.md — Porcini | brown rounded cap and thick pale stem; inventory, trade, storage and food-production input visual. | No exact standalone harvested/processed stock in 3,432 checked primary register or active queue. Prepared dishes and equipment are separate visual roles. |
| 38 | ⬜ Review/create | Edible resource stocks | Harvested morel mushrooms | 70 | docs/resource_catalog.md — Morel | honeycombed elongated cap; inventory, trade, storage and food-production input visual. | No exact standalone harvested/processed stock in 3,432 checked primary register or active queue. Prepared dishes and equipment are separate visual roles. |
| 39 | ⬜ Review/create | Edible resource stocks | Harvested oyster mushrooms | 71 | docs/resource_catalog.md — Oyster mushroom | overlapping side-stem fan caps; inventory, trade, storage and food-production input visual. | No exact standalone harvested/processed stock in 3,432 checked primary register or active queue. Prepared dishes and equipment are separate visual roles. |
| 40 | ⬜ Review/create | Edible resource stocks | Harvested shiitake mushrooms | 72 | docs/resource_catalog.md — Shiitake | flat convex cap, underside gills; inventory, trade, storage and food-production input visual. | No exact standalone harvested/processed stock in 3,432 checked primary register or active queue. Prepared dishes and equipment are separate visual roles. |
| 41 | ⬜ Review/create | Edible resource stocks | Harvested lion’s mane mushrooms | 74 | docs/resource_catalog.md — Lion’s mane mushroom | shaggy clustered ivory fungus; inventory, trade, storage and food-production input visual. | No exact standalone harvested/processed stock in 3,432 checked primary register or active queue. Prepared dishes and equipment are separate visual roles. |
| 42 | ⬜ Review/create | Edible resource stocks | Sweet potato root harvest | 105 | docs/resource_catalog.md — Sweet potato | tapered red roots with a distinct cut orange interior; unlike planting slips; inventory, trade, storage and food-production input visual. | PLT-000095 represents living flora/wildlife or existing source form, not detached harvested inventory stock; new product is a standalone harvest/stock composition. No identical primary or active queue item in checked register. |
| 43 | ⬜ Review/create | Edible resource stocks | Cassava root harvest | 106 | docs/resource_catalog.md — Cassava | elongate rough brown roots with chalky white cut faces; inventory, trade, storage and food-production input visual. | PLT-000096 represents living flora/wildlife or existing source form, not detached harvested inventory stock; new product is a standalone harvest/stock composition. No identical primary or active queue item in checked register. |
| 44 | ⬜ Review/create | Edible resource stocks | Yam tuber harvest | 107 | docs/resource_catalog.md — Yam | thick irregular rough skinned tuber; inventory, trade, storage and food-production input visual. | PLT-000097 represents living flora/wildlife or existing source form, not detached harvested inventory stock; new product is a standalone harvest/stock composition. No identical primary or active queue item in checked register. |
| 45 | ⬜ Review/create | Edible resource stocks | Carrot root harvest | 108 | docs/resource_catalog.md — Carrot | tapered roots and clipped greens; unlike seed stock; inventory, trade, storage and food-production input visual. | PLT-000098 represents living flora/wildlife or existing source form, not detached harvested inventory stock; new product is a standalone harvest/stock composition. No identical primary or active queue item in checked register. |
| 46 | ⬜ Review/create | Edible resource stocks | Turnip root harvest | 109 | docs/resource_catalog.md — Turnip | rounded globe root with purple shoulder and thin root tail; inventory, trade, storage and food-production input visual. | PLT-000099 represents living flora/wildlife or existing source form, not detached harvested inventory stock; new product is a standalone harvest/stock composition. No identical primary or active queue item in checked register. |
| 47 | ⬜ Review/create | Edible resource stocks | Beetroot harvest | 110 | docs/resource_catalog.md — Beetroot | deep-red bulb roots with concentric cut face; inventory, trade, storage and food-production input visual. | PLT-000100 represents living flora/wildlife or existing source form, not detached harvested inventory stock; new product is a standalone harvest/stock composition. No identical primary or active queue item in checked register. |
| 48 | ⬜ Review/create | Edible resource stocks | Parsnip root harvest | 111 | docs/resource_catalog.md — Parsnip | pale tapered thick roots with narrower root tip; inventory, trade, storage and food-production input visual. | PLT-000101 represents living flora/wildlife or existing source form, not detached harvested inventory stock; new product is a standalone harvest/stock composition. No identical primary or active queue item in checked register. |
| 49 | ⬜ Review/create | Edible resource stocks | Radish harvest stock | 112 | docs/resource_catalog.md — Radish | small red elongated roots and leaves; inventory, trade, storage and food-production input visual. | PLT-000102 represents living flora/wildlife or existing source form, not detached harvested inventory stock; new product is a standalone harvest/stock composition. No identical primary or active queue item in checked register. |
| 50 | ⬜ Review/create | Edible resource stocks | Onion bulb harvest | 113 | docs/resource_catalog.md — Onion | layered onion bulbs with dry skins; unlike seed stock; inventory, trade, storage and food-production input visual. | PLT-000103 represents living flora/wildlife or existing source form, not detached harvested inventory stock; new product is a standalone harvest/stock composition. No identical primary or active queue item in checked register. |
| 51 | ⬜ Review/create | Edible resource stocks | Leek harvest stock | 115 | docs/resource_catalog.md — Leek | white cylindrical shaft with overlapping dark leaves; inventory, trade, storage and food-production input visual. | PLT-000105 represents living flora/wildlife or existing source form, not detached harvested inventory stock; new product is a standalone harvest/stock composition. No identical primary or active queue item in checked register. |
| 52 | ⬜ Review/create | Edible resource stocks | Cabbage head harvest | 116 | docs/resource_catalog.md — Cabbage | compact layered leaf head and cut section; inventory, trade, storage and food-production input visual. | PLT-000106 represents living flora/wildlife or existing source form, not detached harvested inventory stock; new product is a standalone harvest/stock composition. No identical primary or active queue item in checked register. |
| 53 | ⬜ Review/create | Edible resource stocks | Lettuce head harvest | 118 | docs/resource_catalog.md — Lettuce | ruffled loose leaf rosette; inventory, trade, storage and food-production input visual. | PLT-000108 represents living flora/wildlife or existing source form, not detached harvested inventory stock; new product is a standalone harvest/stock composition. No identical primary or active queue item in checked register. |
| 54 | ⬜ Review/create | Edible resource stocks | Cucumber fruit harvest | 119 | docs/resource_catalog.md — Cucumber | elongated green fruit with pale sliced core; inventory, trade, storage and food-production input visual. | PLT-000109 represents living flora/wildlife or existing source form, not detached harvested inventory stock; new product is a standalone harvest/stock composition. No identical primary or active queue item in checked register. |
| 55 | ⬜ Review/create | Edible resource stocks | Pumpkin harvest stock | 120 | docs/resource_catalog.md — Pumpkin | deep ribbing and stem, cut orange section; inventory, trade, storage and food-production input visual. | PLT-000110 represents living flora/wildlife or existing source form, not detached harvested inventory stock; new product is a standalone harvest/stock composition. No identical primary or active queue item in checked register. |
| 56 | ⬜ Review/create | Edible resource stocks | Squash harvest stock | 121 | docs/resource_catalog.md — Squash | long neck and bulb end, distinct from ribbed pumpkin; inventory, trade, storage and food-production input visual. | PLT-000111 represents living flora/wildlife or existing source form, not detached harvested inventory stock; new product is a standalone harvest/stock composition. No identical primary or active queue item in checked register. |
| 57 | ⬜ Review/create | Edible resource stocks | Tomato fruit harvest | 122 | docs/resource_catalog.md — Tomato | ribbed red fruit with five-point calyx; unlike seed stock; inventory, trade, storage and food-production input visual. | PLT-000112 represents living flora/wildlife or existing source form, not detached harvested inventory stock; new product is a standalone harvest/stock composition. No identical primary or active queue item in checked register. |
| 58 | ⬜ Review/create | Edible resource stocks | Eggplant harvest stock | 123 | docs/resource_catalog.md — Eggplant | purple teardrop with green spiny calyx; inventory, trade, storage and food-production input visual. | PLT-000113 represents living flora/wildlife or existing source form, not detached harvested inventory stock; new product is a standalone harvest/stock composition. No identical primary or active queue item in checked register. |
| 59 | ⬜ Review/create | Edible resource stocks | Okra pod harvest | 124 | docs/resource_catalog.md — Okra | ribbed tapered pods and star cross-sections; unlike seed stock; inventory, trade, storage and food-production input visual. | PLT-000114 represents living flora/wildlife or existing source form, not detached harvested inventory stock; new product is a standalone harvest/stock composition. No identical primary or active queue item in checked register. |
| 60 | ⬜ Review/create | Edible resource stocks | Spinach leaf harvest | 125 | docs/resource_catalog.md — Spinach | bundled broad leaves with stems; unlike seeds; inventory, trade, storage and food-production input visual. | PLT-000115 represents living flora/wildlife or existing source form, not detached harvested inventory stock; new product is a standalone harvest/stock composition. No identical primary or active queue item in checked register. |
| 61 | ⬜ Review/create | Edible resource stocks | Sugarcane harvested cane bundle | 145 | docs/resource_catalog.md — Sugarcane | cut long canes presented as edible processing input, not seed setts; inventory, trade, storage and food-production input visual. | PLT-000135 represents living flora/wildlife or existing source form, not detached harvested inventory stock; new product is a standalone harvest/stock composition. No identical primary or active queue item in checked register. |
| 62 | ⬜ Review/create | Edible resource stocks | Sugar beet root harvest | 146 | docs/resource_catalog.md — Sugar beet | tapered white roots with crown; unlike seeds; inventory, trade, storage and food-production input visual. | PLT-000136 represents living flora/wildlife or existing source form, not detached harvested inventory stock; new product is a standalone harvest/stock composition. No identical primary or active queue item in checked register. |
| 63 | ⬜ Review/create | Edible resource stocks | Wheat flour stock | 480 | docs/resource_catalog.md — Wheat flour | open sack plus pale powder heap; inventory, trade, storage and food-production input visual. | No exact standalone harvested/processed stock in 3,432 checked primary register or active queue. Prepared dishes and equipment are separate visual roles. |
| 64 | ⬜ Review/create | Edible resource stocks | Wheat bran stock | 3059 | docs/resource.md — Wheat bran | coarse irregular thin flakes contrasted with flour; inventory, trade, storage and food-production input visual. | No exact standalone harvested/processed stock in 3,432 checked primary register or active queue. Prepared dishes and equipment are separate visual roles. |
| 65 | ⬜ Review/create | Edible resource stocks | Grain flake stock | 3070 | docs/resource.md — Wheat grain flakes | flattened oval flakes mound, not seed pile; inventory, trade, storage and food-production input visual. | No exact standalone harvested/processed stock in 3,432 checked primary register or active queue. Prepared dishes and equipment are separate visual roles. |
| 66 | ⬜ Review/create | Edible resource stocks | Puffed grain stock | 3071 | docs/resource.md — Wheat puffed grain | irregular expanded airy pieces; inventory, trade, storage and food-production input visual. | No exact standalone harvested/processed stock in 3,432 checked primary register or active queue. Prepared dishes and equipment are separate visual roles. |
| 67 | ⬜ Review/create | Edible resource stocks | Sprouted grain food stock | 3069 | docs/resource.md — Wheat sprouted grain | small emerging edible sprouts mixed with grain, separate from dry seeds; inventory, trade, storage and food-production input visual. | No exact standalone harvested/processed stock in 3,432 checked primary register or active queue. Prepared dishes and equipment are separate visual roles. |
| 68 | ⬜ Review/create | Edible resource stocks | Dry noodle bundle | 3075 | docs/resource.md — Wheat dry noodles | long straight parallel dry strands tied together; inventory, trade, storage and food-production input visual. | No exact standalone harvested/processed stock in 3,432 checked primary register or active queue. Prepared dishes and equipment are separate visual roles. |
| 69 | ⬜ Review/create | Edible resource stocks | Fresh noodle nests | 3076 | docs/resource.md — Wheat fresh noodles | curled fresh strands forming soft irregular nest, distinct from dry bundles; inventory, trade, storage and food-production input visual. | No exact standalone harvested/processed stock in 3,432 checked primary register or active queue. Prepared dishes and equipment are separate visual roles. |
| 70 | ⬜ Review/create | Edible resource stocks | Refined sugar crystals | 494 | docs/resource_catalog.md — Refined sugar | faceted sugar crystals in open sack; inventory, trade, storage and food-production input visual. | No exact standalone harvested/processed stock in 3,432 checked primary register or active queue. Prepared dishes and equipment are separate visual roles. |
| 71 | ⬜ Review/create | Edible resource stocks | Molasses stock | 495 | docs/resource_catalog.md — Molasses | opaque dark syrup pooled in lidded jar and ladle; inventory, trade, storage and food-production input visual. | No exact standalone harvested/processed stock in 3,432 checked primary register or active queue. Prepared dishes and equipment are separate visual roles. |
| 72 | ⬜ Review/create | Edible resource stocks | Dried fruit stock | 490 | docs/resource_catalog.md — Dried fruit | mixed flat wrinkled fruit slices; inventory, trade, storage and food-production input visual. | No exact standalone harvested/processed stock in 3,432 checked primary register or active queue. Prepared dishes and equipment are separate visual roles. |
| 73 | ⬜ Review/create | Edible resource stocks | Fruit jam stock | 491 | docs/resource_catalog.md — Fruit jam | open preserving jar of thick fruit pulp with berry pieces; inventory, trade, storage and food-production input visual. | No exact standalone harvested/processed stock in 3,432 checked primary register or active queue. Prepared dishes and equipment are separate visual roles. |
| 74 | ⬜ Review/create | Edible resource stocks | Pickled vegetable stock | 492 | docs/resource_catalog.md — Pickled vegetables | open storage jar showing submerged cucumber/vegetable pieces; inventory, trade, storage and food-production input visual. | No exact standalone harvested/processed stock in 3,432 checked primary register or active queue. Prepared dishes and equipment are separate visual roles. |
| 75 | ⬜ Review/create | Edible resource stocks | Canned bean stock | 496 | docs/resource_catalog.md — Canned beans | open metal can with exposed round legumes; inventory, trade, storage and food-production input visual. | No exact standalone harvested/processed stock in 3,432 checked primary register or active queue. Prepared dishes and equipment are separate visual roles. |
| 76 | ⬜ Review/create | Edible resource stocks | Canned fish stock | 497 | docs/resource_catalog.md — Canned fish | flat rectangular sardine-type tin with exposed fish sections; inventory, trade, storage and food-production input visual. | No exact standalone harvested/processed stock in 3,432 checked primary register or active queue. Prepared dishes and equipment are separate visual roles. |
| 77 | ⬜ Review/create | Edible resource stocks | Edible oil bottle | 498 | docs/resource_catalog.md — Vegetable oil | thin-neck sealed oil bottle and pourable stock; inventory, trade, storage and food-production input visual. | No exact standalone harvested/processed stock in 3,432 checked primary register or active queue. Prepared dishes and equipment are separate visual roles. |
| 78 | ⬜ Review/create | Edible resource stocks | Milk powder stock | 500 | docs/resource_catalog.md — Milk powder | Cylindrical sealed dairy-product tin with detached powder sample beside it; inventory, transport and dairy processing product, not a second flour sack. | No exact standalone harvested/processed stock in 3,432 checked primary register or active queue. Prepared dishes and equipment are separate visual roles. |
| 79 | ⬜ Review/create | Edible resource stocks | Chocolate bar stock | 502 | docs/resource_catalog.md — Chocolate | rectangular scored segmented bars; inventory, trade, storage and food-production input visual. | No exact standalone harvested/processed stock in 3,432 checked primary register or active queue. Prepared dishes and equipment are separate visual roles. |
| 80 | ⬜ Review/create | Edible resource stocks | Roasted coffee bean stock | 503 | docs/resource_catalog.md — Roasted coffee | grooved dark curved roasted beans; inventory, trade, storage and food-production input visual. | No exact standalone harvested/processed stock in 3,432 checked primary register or active queue. Prepared dishes and equipment are separate visual roles. |
| 81 | ⬜ Review/create | Edible resource stocks | Cheese wheel and wedge | 486 | docs/resource_catalog.md — Cheese | wheel with cut wedge and visible open interior; inventory, trade, storage and food-production input visual. | No exact standalone harvested/processed stock in 3,432 checked primary register or active queue. Prepared dishes and equipment are separate visual roles. |
| 82 | ⬜ Review/create | Edible resource stocks | Butter block stock | 488 | docs/resource_catalog.md — Butter | rectangular butter block partly wrapped, unlike cheese wheel; inventory, trade, storage and food-production input visual. | No exact standalone harvested/processed stock in 3,432 checked primary register or active queue. Prepared dishes and equipment are separate visual roles. |
| 83 | ⬜ Review/create | Edible resource stocks | Honeycomb honey stock | 253 | docs/resource_catalog.md — Honey | open honey jar with hexagonal comb stock; inventory, trade, storage and food-production input visual. | No exact standalone harvested/processed stock in 3,432 checked primary register or active queue. Prepared dishes and equipment are separate visual roles. |
| 84 | ⬜ Review/create | Edible resource stocks | Cow milk stock | 229 | docs/resource_catalog.md — Cow milk | stoppered milk churn with visible white milk surface; inventory, trade, storage and food-production input visual. | No exact standalone harvested/processed stock in 3,432 checked primary register or active queue. Prepared dishes and equipment are separate visual roles. |
| 85 | ⬜ Review/create | Edible resource stocks | Beef raw cut stock | 5086 | docs/resource.md — Cattle raw meat | simple non-graphic marbled primal cuts, not animal model; inventory, trade, storage and food-production input visual. | No exact standalone harvested/processed stock in 3,432 checked primary register or active queue. Prepared dishes and equipment are separate visual roles. |
| 86 | ⬜ Review/create | Edible resource stocks | Smoked beef stock | 5087 | docs/resource.md — Cattle smoked meat | dark cured hanging loaf-shaped portions, no anatomy; inventory, trade, storage and food-production input visual. | No exact standalone harvested/processed stock in 3,432 checked primary register or active queue. Prepared dishes and equipment are separate visual roles. |
| 87 | ⬜ Review/create | Edible resource stocks | Meat jerky stock | 5092 | docs/resource.md — Cattle meat jerky | dry thin wrinkled strips, separate from whole smoked cut; inventory, trade, storage and food-production input visual. | No exact standalone harvested/processed stock in 3,432 checked primary register or active queue. Prepared dishes and equipment are separate visual roles. |
| 88 | ⬜ Review/create | Edible resource stocks | Gelatin stock | 5082 | docs/resource.md — Cattle gelatin | translucent-looking opaque molded sheets/granules, not meat cut; inventory, trade, storage and food-production input visual. | No exact standalone harvested/processed stock in 3,432 checked primary register or active queue. Prepared dishes and equipment are separate visual roles. |
| 89 | ⬜ Review/create | Edible resource stocks | Meat broth stock | 5091 | docs/resource.md — Cattle meat stock | lidded broth crock with dark liquid and ladle; inventory, trade, storage and food-production input visual. | No exact standalone harvested/processed stock in 3,432 checked primary register or active queue. Prepared dishes and equipment are separate visual roles. |
| 90 | ⬜ Review/create | Edible resource stocks | Cod fillet stock | 5737 | docs/resource.md — Atlantic cod fillet | white skinless flattened tapered fillet with textured cut striations; inventory, trade, storage and food-production input visual. | No exact standalone harvested/processed stock in 3,432 checked primary register or active queue. Prepared dishes and equipment are separate visual roles. |
| 91 | ⬜ Review/create | Edible resource stocks | Salmon fillet stock | 6127 | docs/resource.md — Atlantic salmon fillet | orange fillet cut with pale fat lines, different thicker profile; inventory, trade, storage and food-production input visual. | No exact standalone harvested/processed stock in 3,432 checked primary register or active queue. Prepared dishes and equipment are separate visual roles. |
| 92 | ⬜ Review/create | Edible resource stocks | Dried split cod stock | 5738 | docs/resource.md — Atlantic cod dried flesh | thin stiff split fish dried stock, no living fauna; inventory, trade, storage and food-production input visual. | No exact standalone harvested/processed stock in 3,432 checked primary register or active queue. Prepared dishes and equipment are separate visual roles. |
| 93 | ⬜ Review/create | Edible resource stocks | Fish roe stock | 5755 | docs/resource.md — Atlantic cod fish roe | small translucent-looking opaque bead clusters in storage vessel; inventory, trade, storage and food-production input visual. | No exact standalone harvested/processed stock in 3,432 checked primary register or active queue. Prepared dishes and equipment are separate visual roles. |
| 94 | ⬜ Review/create | Edible resource stocks | Dried nori sheet stock | 290 | docs/resource_catalog.md — Nori seaweed | flat stacked irregular seaweed sheets; inventory, trade, storage and food-production input visual. | PLT-000179 represents living flora/wildlife or existing source form, not detached harvested inventory stock; new product is a standalone harvest/stock composition. No identical primary or active queue item in checked register. |
| 95 | ⬜ Review/create | Edible resource stocks | Harvested kelp bundle | 289 | docs/resource_catalog.md — Kelp | long broad ribbon seaweed cut stock; inventory, trade, storage and food-production input visual. | PLT-000178 represents living flora/wildlife or existing source form, not detached harvested inventory stock; new product is a standalone harvest/stock composition. No identical primary or active queue item in checked register. |
| 96 | ⬜ Review/create | Edible resource stocks | Scallop food stock | 287 | docs/resource_catalog.md — Scallop | open ridged fan shells exposing pale scallop food; inventory, trade, storage and food-production input visual. | No exact standalone harvested/processed stock in 3,432 checked primary register or active queue. Prepared dishes and equipment are separate visual roles. |
| 97 | ⬜ Review/create | Edible resource stocks | Oyster food stock | 284 | docs/resource_catalog.md — Oyster | rough irregular half shells containing food; inventory, trade, storage and food-production input visual. | No exact standalone harvested/processed stock in 3,432 checked primary register or active queue. Prepared dishes and equipment are separate visual roles. |
| 98 | ⬜ Review/create | Edible resource stocks | Mussel food stock | 286 | docs/resource_catalog.md — Mussel | long tapered dark shells with opened edible interior; inventory, trade, storage and food-production input visual. | No exact standalone harvested/processed stock in 3,432 checked primary register or active queue. Prepared dishes and equipment are separate visual roles. |
| 99 | ⬜ Review/create | Edible resource stocks | Shrimp food stock | 283 | docs/resource_catalog.md — Shrimp | curved segmented shell-on catch stock (separate from living fauna); inventory, trade, storage and food-production input visual. | No exact standalone harvested/processed stock in 3,432 checked primary register or active queue. Prepared dishes and equipment are separate visual roles. |
| 100 | ⬜ Review/create | Edible resource stocks | Lobster tail stock | 282 | docs/resource_catalog.md — Lobster | segmented tapered tail cut, no living animal; inventory, trade, storage and food-production input visual. | No exact standalone harvested/processed stock in 3,432 checked primary register or active queue. Prepared dishes and equipment are separate visual roles. |
| 101 | ⬜ Review/create | Edible resource stocks | Squid ring food stock | 280 | docs/resource_catalog.md — Squid | stacked clean pale rings, not living squid; inventory, trade, storage and food-production input visual. | No exact standalone harvested/processed stock in 3,432 checked primary register or active queue. Prepared dishes and equipment are separate visual roles. |
| 102 | ⬜ Review/create | Edible resource stocks | Crab meat food stock | 281 | docs/resource_catalog.md — Crab | non-graphic processed shell segments and white picked food stock; inventory, trade, storage and food-production input visual. | No exact standalone harvested/processed stock in 3,432 checked primary register or active queue. Prepared dishes and equipment are separate visual roles. |
| 103 | ⬜ Review/create | Edible resource stocks | Clam food stock | 285 | docs/resource_catalog.md — Clam | rounded paired ribbed half-shells holding edible meat; inventory, trade, storage and food-production input visual. | No exact standalone harvested/processed stock in 3,432 checked primary register or active queue. Prepared dishes and equipment are separate visual roles. |

### Geology, raw materials & terrain

| # | Status | Category | Proposed asset | Old source ID | Source record | Gameplay value | Missing-visual reason |
|---:|---|---|---|---|---|---|---|
| 1 | ⬜ Review/create | Geology, raw materials & terrain | River pebble collection pile | river_pebble | docs/resource_catalog.md — River pebble | Stone tools, building; visible resource pickup/stockpile, extraction site or construction allocation follows this original resource definition. | rounded smooth water-worn hand-size pebbles; standalone independently addressable stock or rough specimen, not the fused model of a quarry, manufacturing building or earlier fictional material. Existing completed register has no checked primary for this named stock form. |
| 2 | ⬜ Review/create | Geology, raw materials & terrain | River gravel bulk stockpile | river_gravel | docs/resource_catalog.md — River gravel | Stone tools, building; visible resource pickup/stockpile, extraction site or construction allocation follows this original resource definition. | mixed fine rounded gravel heap; standalone independently addressable stock or rough specimen, not the fused model of a quarry, manufacturing building or earlier fictional material. Existing completed register has no checked primary for this named stock form. |
| 3 | ⬜ Review/create | Geology, raw materials & terrain | River sand bulk stockpile | river_sand | docs/resource_catalog.md — River sand | Stone tools, building; visible resource pickup/stockpile, extraction site or construction allocation follows this original resource definition. | fine low-profile loose granular sand pile; standalone independently addressable stock or rough specimen, not the fused model of a quarry, manufacturing building or earlier fictional material. Existing completed register has no checked primary for this named stock form. |
| 4 | ⬜ Review/create | Geology, raw materials & terrain | Alluvial clay clod stock | alluvial_clay | docs/resource_catalog.md — Alluvial clay | Stone tools, building; visible resource pickup/stockpile, extraction site or construction allocation follows this original resource definition. | moist sculpted clay clumps; standalone independently addressable stock or rough specimen, not the fused model of a quarry, manufacturing building or earlier fictional material. Existing completed register has no checked primary for this named stock form. |
| 5 | ⬜ Review/create | Geology, raw materials & terrain | Limestone rubble stock | limestone | docs/resource_catalog.md — Limestone | Construction, ceramics; visible resource pickup/stockpile, extraction site or construction allocation follows this original resource definition. | pale rough carbonate blocks; standalone independently addressable stock or rough specimen, not the fused model of a quarry, manufacturing building or earlier fictional material. Existing completed register has no checked primary for this named stock form. |
| 6 | ⬜ Review/create | Geology, raw materials & terrain | Sandstone rubble stock | sandstone | docs/resource_catalog.md — Sandstone | Construction, ceramics; visible resource pickup/stockpile, extraction site or construction allocation follows this original resource definition. | stratified angular sandstone blocks; standalone independently addressable stock or rough specimen, not the fused model of a quarry, manufacturing building or earlier fictional material. Existing completed register has no checked primary for this named stock form. |
| 7 | ⬜ Review/create | Geology, raw materials & terrain | Shale flake stock | shale | docs/resource_catalog.md — Shale | Construction, ceramics; visible resource pickup/stockpile, extraction site or construction allocation follows this original resource definition. | thin layered dark fissile plates; standalone independently addressable stock or rough specimen, not the fused model of a quarry, manufacturing building or earlier fictional material. Existing completed register has no checked primary for this named stock form. |
| 8 | ⬜ Review/create | Geology, raw materials & terrain | Chalk lump stock | chalk | docs/resource_catalog.md — Chalk | Construction, ceramics; visible resource pickup/stockpile, extraction site or construction allocation follows this original resource definition. | soft whitish irregular crumbly blocks; standalone independently addressable stock or rough specimen, not the fused model of a quarry, manufacturing building or earlier fictional material. Existing completed register has no checked primary for this named stock form. |
| 9 | ⬜ Review/create | Geology, raw materials & terrain | Gypsum rock stock | gypsum_rock | docs/resource_catalog.md — Gypsum rock | Construction, ceramics; visible resource pickup/stockpile, extraction site or construction allocation follows this original resource definition. | pale soft translucent layered chunks; standalone independently addressable stock or rough specimen, not the fused model of a quarry, manufacturing building or earlier fictional material. Existing completed register has no checked primary for this named stock form. |
| 10 | ⬜ Review/create | Geology, raw materials & terrain | Flint nodule stock | flint | docs/resource_catalog.md — Flint | Construction, ceramics; visible resource pickup/stockpile, extraction site or construction allocation follows this original resource definition. | rounded weathered cortex and dark conchoidal fracture; standalone independently addressable stock or rough specimen, not the fused model of a quarry, manufacturing building or earlier fictional material. Existing completed register has no checked primary for this named stock form. |
| 11 | ⬜ Review/create | Geology, raw materials & terrain | Conglomerate rock specimen | conglomerate | docs/resource_catalog.md — Conglomerate | Construction, ceramics; visible resource pickup/stockpile, extraction site or construction allocation follows this original resource definition. | cemented rounded pebbles forming exposed matrix; standalone independently addressable stock or rough specimen, not the fused model of a quarry, manufacturing building or earlier fictional material. Existing completed register has no checked primary for this named stock form. |
| 12 | ⬜ Review/create | Geology, raw materials & terrain | Granite boulder stock | granite | docs/resource_catalog.md — Granite | Construction, tools; visible resource pickup/stockpile, extraction site or construction allocation follows this original resource definition. | coarse speckled irregular crystalline rubble; standalone independently addressable stock or rough specimen, not the fused model of a quarry, manufacturing building or earlier fictional material. Existing completed register has no checked primary for this named stock form. |
| 13 | ⬜ Review/create | Geology, raw materials & terrain | Basalt column fragment stock | basalt | docs/resource_catalog.md — Basalt | Construction, tools; visible resource pickup/stockpile, extraction site or construction allocation follows this original resource definition. | angular columnar broken basalt geometry; standalone independently addressable stock or rough specimen, not the fused model of a quarry, manufacturing building or earlier fictional material. Existing completed register has no checked primary for this named stock form. |
| 14 | ⬜ Review/create | Geology, raw materials & terrain | Obsidian glass fragment stock | obsidian | docs/resource_catalog.md — Obsidian | Construction, tools; visible resource pickup/stockpile, extraction site or construction allocation follows this original resource definition. | dark broad shiny conchoidal fractured plates, purely mineral not weapon; standalone independently addressable stock or rough specimen, not the fused model of a quarry, manufacturing building or earlier fictional material. Existing completed register has no checked primary for this named stock form. |
| 15 | ⬜ Review/create | Geology, raw materials & terrain | Pumice porous volcanic rock stock | pumice | docs/resource_catalog.md — Pumice | Construction, tools; visible resource pickup/stockpile, extraction site or construction allocation follows this original resource definition. | light frothy vesicular fragments; standalone independently addressable stock or rough specimen, not the fused model of a quarry, manufacturing building or earlier fictional material. Existing completed register has no checked primary for this named stock form. |
| 16 | ⬜ Review/create | Geology, raw materials & terrain | Scoria vesicular rock stock | scoria | docs/resource_catalog.md — Scoria | Construction, tools; visible resource pickup/stockpile, extraction site or construction allocation follows this original resource definition. | coarser dark porous irregular volcanic fragments; standalone independently addressable stock or rough specimen, not the fused model of a quarry, manufacturing building or earlier fictional material. Existing completed register has no checked primary for this named stock form. |
| 17 | ⬜ Review/create | Geology, raw materials & terrain | Marble quarry rubble stock | marble | docs/resource_catalog.md — Marble | Construction, carving; visible resource pickup/stockpile, extraction site or construction allocation follows this original resource definition. | veined crystalline rock chunk before sawing; standalone independently addressable stock or rough specimen, not the fused model of a quarry, manufacturing building or earlier fictional material. Existing completed register has no checked primary for this named stock form. |
| 18 | ⬜ Review/create | Geology, raw materials & terrain | Slate slab fragment stock | slate | docs/resource_catalog.md — Slate | Construction, carving; visible resource pickup/stockpile, extraction site or construction allocation follows this original resource definition. | flat cleaved narrow stacked shale-like metamorphic plates; standalone independently addressable stock or rough specimen, not the fused model of a quarry, manufacturing building or earlier fictional material. Existing completed register has no checked primary for this named stock form. |
| 19 | ⬜ Review/create | Geology, raw materials & terrain | Schist layered rock stock | schist | docs/resource_catalog.md — Schist | Construction, carving; visible resource pickup/stockpile, extraction site or construction allocation follows this original resource definition. | wavy crystalline foliation, narrower than slate; standalone independently addressable stock or rough specimen, not the fused model of a quarry, manufacturing building or earlier fictional material. Existing completed register has no checked primary for this named stock form. |
| 20 | ⬜ Review/create | Geology, raw materials & terrain | Gneiss banded boulder | gneiss | docs/resource_catalog.md — Gneiss | Construction, carving; visible resource pickup/stockpile, extraction site or construction allocation follows this original resource definition. | alternating light and dark mineral banded strata; standalone independently addressable stock or rough specimen, not the fused model of a quarry, manufacturing building or earlier fictional material. Existing completed register has no checked primary for this named stock form. |
| 21 | ⬜ Review/create | Geology, raw materials & terrain | Peat soil stock | peat | docs/resource_catalog.md — Peat | Pottery, construction, farming; visible resource pickup/stockpile, extraction site or construction allocation follows this original resource definition. | fibrous wet black-brown rough clumps; standalone independently addressable stock or rough specimen, not the fused model of a quarry, manufacturing building or earlier fictional material. Existing completed register has no checked primary for this named stock form. |
| 22 | ⬜ Review/create | Geology, raw materials & terrain | Native copper specimen | native_copper | docs/resource_catalog.md — Native copper | Metallurgy; visible resource pickup/stockpile, extraction site or construction allocation follows this original resource definition. | irregular branching metallic red dendritic stock; standalone independently addressable stock or rough specimen, not the fused model of a quarry, manufacturing building or earlier fictional material. Existing completed register has no checked primary for this named stock form. |
| 23 | ⬜ Review/create | Geology, raw materials & terrain | Malachite banded ore stock | malachite | docs/resource_catalog.md — Malachite | Metallurgy; visible resource pickup/stockpile, extraction site or construction allocation follows this original resource definition. | banded rounded green mineral masses; standalone independently addressable stock or rough specimen, not the fused model of a quarry, manufacturing building or earlier fictional material. Existing completed register has no checked primary for this named stock form. |
| 24 | ⬜ Review/create | Geology, raw materials & terrain | Azurite crystal ore specimen | azurite | docs/resource_catalog.md — Azurite | Metallurgy; visible resource pickup/stockpile, extraction site or construction allocation follows this original resource definition. | clustered short blue tabular ore crystals; standalone independently addressable stock or rough specimen, not the fused model of a quarry, manufacturing building or earlier fictional material. Existing completed register has no checked primary for this named stock form. |
| 25 | ⬜ Review/create | Geology, raw materials & terrain | Chalcopyrite ore stock | chalcopyrite | docs/resource_catalog.md — Chalcopyrite | Metallurgy; visible resource pickup/stockpile, extraction site or construction allocation follows this original resource definition. | brassy rough sulfide matrix fragments; standalone independently addressable stock or rough specimen, not the fused model of a quarry, manufacturing building or earlier fictional material. Existing completed register has no checked primary for this named stock form. |
| 26 | ⬜ Review/create | Geology, raw materials & terrain | Cassiterite ore specimen | cassiterite | docs/resource_catalog.md — Cassiterite | Bronze production; visible resource pickup/stockpile, extraction site or construction allocation follows this original resource definition. | stubby dark elongated prismatic tin mineral habit; standalone independently addressable stock or rough specimen, not the fused model of a quarry, manufacturing building or earlier fictional material. Existing completed register has no checked primary for this named stock form. |
| 27 | ⬜ Review/create | Geology, raw materials & terrain | Hematite ore stock | hematite | docs/resource_catalog.md — Hematite | Iron and steel; visible resource pickup/stockpile, extraction site or construction allocation follows this original resource definition. | dark red streaked compact iron ore fragments; standalone independently addressable stock or rough specimen, not the fused model of a quarry, manufacturing building or earlier fictional material. Existing completed register has no checked primary for this named stock form. |
| 28 | ⬜ Review/create | Geology, raw materials & terrain | Magnetite ore stock | magnetite | docs/resource_catalog.md — Magnetite | Iron and steel; visible resource pickup/stockpile, extraction site or construction allocation follows this original resource definition. | dark octahedral crystal grains on host matrix; standalone independently addressable stock or rough specimen, not the fused model of a quarry, manufacturing building or earlier fictional material. Existing completed register has no checked primary for this named stock form. |
| 29 | ⬜ Review/create | Geology, raw materials & terrain | Goethite ore stock | goethite | docs/resource_catalog.md — Goethite | Iron and steel; visible resource pickup/stockpile, extraction site or construction allocation follows this original resource definition. | earthy rounded botryoidal iron oxide mass; standalone independently addressable stock or rough specimen, not the fused model of a quarry, manufacturing building or earlier fictional material. Existing completed register has no checked primary for this named stock form. |
| 30 | ⬜ Review/create | Geology, raw materials & terrain | Siderite ore specimen | siderite | docs/resource_catalog.md — Siderite | Iron and steel; visible resource pickup/stockpile, extraction site or construction allocation follows this original resource definition. | distinct rhombohedral carbonate crystal cleavage; standalone independently addressable stock or rough specimen, not the fused model of a quarry, manufacturing building or earlier fictional material. Existing completed register has no checked primary for this named stock form. |
| 31 | ⬜ Review/create | Geology, raw materials & terrain | Galena cubic ore specimen | galena | docs/resource_catalog.md — Galena | Alloys, industry; visible resource pickup/stockpile, extraction site or construction allocation follows this original resource definition. | blocky metallic cubic crystal habit; standalone independently addressable stock or rough specimen, not the fused model of a quarry, manufacturing building or earlier fictional material. Existing completed register has no checked primary for this named stock form. |
| 32 | ⬜ Review/create | Geology, raw materials & terrain | Sphalerite ore specimen | sphalerite | docs/resource_catalog.md — Sphalerite | Alloys, industry; visible resource pickup/stockpile, extraction site or construction allocation follows this original resource definition. | dark resinous tetrahedral facets; standalone independently addressable stock or rough specimen, not the fused model of a quarry, manufacturing building or earlier fictional material. Existing completed register has no checked primary for this named stock form. |
| 33 | ⬜ Review/create | Geology, raw materials & terrain | Native gold nugget stock | native_gold | docs/resource_catalog.md — Native gold | Jewelry, trade; visible resource pickup/stockpile, extraction site or construction allocation follows this original resource definition. | loose irregular compact gold nuggets, not attached quartz outcrop; standalone independently addressable stock or rough specimen, not the fused model of a quarry, manufacturing building or earlier fictional material. Existing completed register has no checked primary for this named stock form. |
| 34 | ⬜ Review/create | Geology, raw materials & terrain | Native silver specimen | native_silver | docs/resource_catalog.md — Native silver | Jewelry, trade; visible resource pickup/stockpile, extraction site or construction allocation follows this original resource definition. | branched wire-silver-looking natural mineral specimen; standalone independently addressable stock or rough specimen, not the fused model of a quarry, manufacturing building or earlier fictional material. Existing completed register has no checked primary for this named stock form. |
| 35 | ⬜ Review/create | Geology, raw materials & terrain | Bauxite ore stock | bauxite | docs/resource_catalog.md — Bauxite | Alloys, industry; visible resource pickup/stockpile, extraction site or construction allocation follows this original resource definition. | rounded rough nodular lateritic raw ore distinct from mine exterior; standalone independently addressable stock or rough specimen, not the fused model of a quarry, manufacturing building or earlier fictional material. Existing completed register has no checked primary for this named stock form. |
| 36 | ⬜ Review/create | Geology, raw materials & terrain | Scheelite ore specimen | scheelite | docs/resource_catalog.md — Scheelite | Alloys, industry; visible resource pickup/stockpile, extraction site or construction allocation follows this original resource definition. | short dipyramidal mineral crystal cluster on host; standalone independently addressable stock or rough specimen, not the fused model of a quarry, manufacturing building or earlier fictional material. Existing completed register has no checked primary for this named stock form. |
| 37 | ⬜ Review/create | Geology, raw materials & terrain | Molybdenite flake ore stock | molybdenite | docs/resource_catalog.md — Molybdenite | Alloys, industry; visible resource pickup/stockpile, extraction site or construction allocation follows this original resource definition. | thin smoky shiny lamellar stacks; standalone independently addressable stock or rough specimen, not the fused model of a quarry, manufacturing building or earlier fictional material. Existing completed register has no checked primary for this named stock form. |
| 38 | ⬜ Review/create | Geology, raw materials & terrain | Rutile needle-crystal specimen | rutile | docs/resource_catalog.md — Rutile | Alloys, industry; visible resource pickup/stockpile, extraction site or construction allocation follows this original resource definition. | fine elongated needle crystals forming sprays; standalone independently addressable stock or rough specimen, not the fused model of a quarry, manufacturing building or earlier fictional material. Existing completed register has no checked primary for this named stock form. |
| 39 | ⬜ Review/create | Geology, raw materials & terrain | Spodumene mineral stock | spodumene | docs/resource_catalog.md — Spodumene | Alloys, industry; visible resource pickup/stockpile, extraction site or construction allocation follows this original resource definition. | thick broad blade-shaped pegmatite crystals; standalone independently addressable stock or rough specimen, not the fused model of a quarry, manufacturing building or earlier fictional material. Existing completed register has no checked primary for this named stock form. |
| 40 | ⬜ Review/create | Geology, raw materials & terrain | Lepidolite layered mineral stock | lepidolite | docs/resource_catalog.md — Lepidolite | Alloys, industry; visible resource pickup/stockpile, extraction site or construction allocation follows this original resource definition. | stacked foliated flaky pegmatite mineral cluster; standalone independently addressable stock or rough specimen, not the fused model of a quarry, manufacturing building or earlier fictional material. Existing completed register has no checked primary for this named stock form. |
| 41 | ⬜ Review/create | Geology, raw materials & terrain | Natural quartz crystal specimen | quartz_crystal | docs/resource_catalog.md — Quartz crystal | Crafts, jewelry, industry; visible resource pickup/stockpile, extraction site or construction allocation follows this original resource definition. | real-world clear milky prismatic points, not fictional crystal; standalone independently addressable stock or rough specimen, not the fused model of a quarry, manufacturing building or earlier fictional material. Existing completed register has no checked primary for this named stock form. |
| 42 | ⬜ Review/create | Geology, raw materials & terrain | Calcite crystal specimen | calcite | docs/resource_catalog.md — Calcite | Crafts, jewelry, industry; visible resource pickup/stockpile, extraction site or construction allocation follows this original resource definition. | short layered rhombic crystal cluster; standalone independently addressable stock or rough specimen, not the fused model of a quarry, manufacturing building or earlier fictional material. Existing completed register has no checked primary for this named stock form. |
| 43 | ⬜ Review/create | Geology, raw materials & terrain | Fluorite cubic specimen | fluorite | docs/resource_catalog.md — Fluorite | Crafts, jewelry, industry; visible resource pickup/stockpile, extraction site or construction allocation follows this original resource definition. | translucent blocky cluster distinct from metallic galena; standalone independently addressable stock or rough specimen, not the fused model of a quarry, manufacturing building or earlier fictional material. Existing completed register has no checked primary for this named stock form. |
| 44 | ⬜ Review/create | Geology, raw materials & terrain | Feldspar mineral stock | feldspar | docs/resource_catalog.md — Feldspar | Crafts, jewelry, industry; visible resource pickup/stockpile, extraction site or construction allocation follows this original resource definition. | blocky platy cleavage fragments; standalone independently addressable stock or rough specimen, not the fused model of a quarry, manufacturing building or earlier fictional material. Existing completed register has no checked primary for this named stock form. |
| 45 | ⬜ Review/create | Geology, raw materials & terrain | Mica sheet mineral stock | mica | docs/resource_catalog.md — Mica | Crafts, jewelry, industry; visible resource pickup/stockpile, extraction site or construction allocation follows this original resource definition. | very thin split reflective sheets; standalone independently addressable stock or rough specimen, not the fused model of a quarry, manufacturing building or earlier fictional material. Existing completed register has no checked primary for this named stock form. |
| 46 | ⬜ Review/create | Geology, raw materials & terrain | Halite salt crystal stock | halite | docs/resource_catalog.md — Halite | Crafts, jewelry, industry; visible resource pickup/stockpile, extraction site or construction allocation follows this original resource definition. | evaporite cube crust and grains; not artificial salt pan; standalone independently addressable stock or rough specimen, not the fused model of a quarry, manufacturing building or earlier fictional material. Existing completed register has no checked primary for this named stock form. |
| 47 | ⬜ Review/create | Geology, raw materials & terrain | Native sulfur specimen | sulfur | docs/resource_catalog.md — Sulfur | Crafts, jewelry, industry; visible resource pickup/stockpile, extraction site or construction allocation follows this original resource definition. | compact yellow globular crystalline mineral cluster, art only; standalone independently addressable stock or rough specimen, not the fused model of a quarry, manufacturing building or earlier fictional material. Existing completed register has no checked primary for this named stock form. |
| 48 | ⬜ Review/create | Geology, raw materials & terrain | Graphite raw mineral stock | graphite | docs/resource_catalog.md — Graphite | Crafts, jewelry, industry; visible resource pickup/stockpile, extraction site or construction allocation follows this original resource definition. | dark platy flaky chunks, not processing; standalone independently addressable stock or rough specimen, not the fused model of a quarry, manufacturing building or earlier fictional material. Existing completed register has no checked primary for this named stock form. |
| 49 | ⬜ Review/create | Geology, raw materials & terrain | Garnet rough crystal specimen | garnet | docs/resource_catalog.md — Garnet | Crafts, jewelry, industry; visible resource pickup/stockpile, extraction site or construction allocation follows this original resource definition. | distinct near-dodecahedral rough crystal cluster; standalone independently addressable stock or rough specimen, not the fused model of a quarry, manufacturing building or earlier fictional material. Existing completed register has no checked primary for this named stock form. |
| 50 | ⬜ Review/create | Geology, raw materials & terrain | Rough diamond specimen | diamond | docs/resource_catalog.md — Diamond | Luxury goods, optics; visible resource pickup/stockpile, extraction site or construction allocation follows this original resource definition. | loose faceted octahedral rough gem independent from kimberlite outcrop; standalone independently addressable stock or rough specimen, not the fused model of a quarry, manufacturing building or earlier fictional material. Existing completed register has no checked primary for this named stock form. |
| 51 | ⬜ Review/create | Geology, raw materials & terrain | Rough ruby crystal specimen | ruby | docs/resource_catalog.md — Ruby | Luxury goods, optics; visible resource pickup/stockpile, extraction site or construction allocation follows this original resource definition. | stubby hexagonal corundum in host matrix; standalone independently addressable stock or rough specimen, not the fused model of a quarry, manufacturing building or earlier fictional material. Existing completed register has no checked primary for this named stock form. |
| 52 | ⬜ Review/create | Geology, raw materials & terrain | Rough emerald crystal specimen | emerald | docs/resource_catalog.md — Emerald | Luxury goods, optics; visible resource pickup/stockpile, extraction site or construction allocation follows this original resource definition. | long hexagonal beryl crystal in matrix; standalone independently addressable stock or rough specimen, not the fused model of a quarry, manufacturing building or earlier fictional material. Existing completed register has no checked primary for this named stock form. |
| 53 | ⬜ Review/create | Geology, raw materials & terrain | Rough opal mineral specimen | opal | docs/resource_catalog.md — Opal | Luxury goods, optics; visible resource pickup/stockpile, extraction site or construction allocation follows this original resource definition. | rounded opalescent nodule and fractured host; standalone independently addressable stock or rough specimen, not the fused model of a quarry, manufacturing building or earlier fictional material. Existing completed register has no checked primary for this named stock form. |
| 54 | ⬜ Review/create | Geology, raw materials & terrain | Rough turquoise nodule | turquoise | docs/resource_catalog.md — Turquoise | Luxury goods, optics; visible resource pickup/stockpile, extraction site or construction allocation follows this original resource definition. | organic nodular blue-green rough stone with veins; standalone independently addressable stock or rough specimen, not the fused model of a quarry, manufacturing building or earlier fictional material. Existing completed register has no checked primary for this named stock form. |
| 55 | ⬜ Review/create | Geology, raw materials & terrain | Rough tourmaline crystal specimen | tourmaline | docs/resource_catalog.md — Tourmaline | Luxury goods, optics; visible resource pickup/stockpile, extraction site or construction allocation follows this original resource definition. | striated long triangular-prism habit; standalone independently addressable stock or rough specimen, not the fused model of a quarry, manufacturing building or earlier fictional material. Existing completed register has no checked primary for this named stock form. |
| 56 | ⬜ Review/create | Geology, raw materials & terrain | Lapis lazuli rough block | lapis_lazuli | docs/resource_catalog.md — Lapis lazuli | Luxury goods, optics; visible resource pickup/stockpile, extraction site or construction allocation follows this original resource definition. | massive speckled metamorphic rough ornamental stone; standalone independently addressable stock or rough specimen, not the fused model of a quarry, manufacturing building or earlier fictional material. Existing completed register has no checked primary for this named stock form. |
| 57 | ⬜ Review/create | Geology, raw materials & terrain | Jadeite rough mineral stock | jadeite | docs/resource_catalog.md — Jadeite | Luxury goods, optics; visible resource pickup/stockpile, extraction site or construction allocation follows this original resource definition. | compact smooth waxy-looking nodules; standalone independently addressable stock or rough specimen, not the fused model of a quarry, manufacturing building or earlier fictional material. Existing completed register has no checked primary for this named stock form. |
| 58 | ⬜ Review/create | Geology, raw materials & terrain | Barite bladed cluster | barite | docs/resource_catalog_batch_002.md — Barite | Drilling mud and fillers; visible resource pickup/stockpile, extraction site or construction allocation follows this original resource definition. | tabular broad bladed sulfate crystal stock; standalone transferable mineral specimen/aggregate stock; facility and fictional crystal shapes do not supply this unique primary. Existing completed register has no checked primary for this named stock form. |
| 59 | ⬜ Review/create | Geology, raw materials & terrain | Perlite expanded aggregate stock | perlite | docs/resource_catalog_batch_002.md — Perlite | Lightweight aggregate; visible resource pickup/stockpile, extraction site or construction allocation follows this original resource definition. | tiny rounded glassy porous granules heap; standalone transferable mineral specimen/aggregate stock; facility and fictional crystal shapes do not supply this unique primary. Existing completed register has no checked primary for this named stock form. |
| 60 | ⬜ Review/create | Geology, raw materials & terrain | Vermiculite flaky aggregate stock | vermiculite | docs/resource_catalog_batch_002.md — Vermiculite | Insulation and horticulture; visible resource pickup/stockpile, extraction site or construction allocation follows this original resource definition. | expanded lamellar lightweight flake stock; standalone transferable mineral specimen/aggregate stock; facility and fictional crystal shapes do not supply this unique primary. Existing completed register has no checked primary for this named stock form. |
| 61 | ⬜ Review/create | Geology, raw materials & terrain | Pyrite crystal specimen | pyrite_crystal | docs/resource_catalog_batch_002.md — Pyrite crystal | Sulfur feedstock and ornament; visible resource pickup/stockpile, extraction site or construction allocation follows this original resource definition. | brassy angular clustered cubic pyrite facets; standalone transferable mineral specimen/aggregate stock; facility and fictional crystal shapes do not supply this unique primary. Existing completed register has no checked primary for this named stock form. |
| 62 | ⬜ Review/create | Geology, raw materials & terrain | Peat fuel block stack | peat_block | docs/resource_catalog.md — Peat block | Heating, cooking; visible resource pickup/stockpile, extraction site or construction allocation follows this original resource definition. | compact rectangular fibrous turf blocks as fuel stock; standalone independently addressable stock or rough specimen, not the fused model of a quarry, manufacturing building or earlier fictional material. Existing completed register has no checked primary for this named stock form. |
| 63 | ⬜ Review/create | Geology, raw materials & terrain | Lignite brown coal stock | lignite | docs/resource_catalog.md — Lignite | Heat, power, transport; visible resource pickup/stockpile, extraction site or construction allocation follows this original resource definition. | fissured dull brown compact coal fragments; standalone independently addressable stock or rough specimen, not the fused model of a quarry, manufacturing building or earlier fictional material. Existing completed register has no checked primary for this named stock form. |
| 64 | ⬜ Review/create | Geology, raw materials & terrain | Bituminous coal fuel stock | bituminous_coal | docs/resource_catalog.md — Bituminous coal | Heat, power, transport; visible resource pickup/stockpile, extraction site or construction allocation follows this original resource definition. | irregular black lustrous coal chunks, portable stock distinct from mine and outcrop; standalone independently addressable stock or rough specimen, not the fused model of a quarry, manufacturing building or earlier fictional material. Existing completed register has no checked primary for this named stock form. |
| 65 | ⬜ Review/create | Geology, raw materials & terrain | Cast metal ingot stock (copper exemplar) | copper_ingot | docs/resource_catalog.md — Copper ingot | Tools, structures; visible resource pickup/stockpile, extraction site or construction allocation follows this original resource definition. | stack of cast ingot trapezoids shared with other metal variants; standalone independently addressable stock or rough specimen, not the fused model of a quarry, manufacturing building or earlier fictional material. Existing completed register has no checked primary for this named stock form. |
| 66 | ⬜ Review/create | Geology, raw materials & terrain | Wrought iron bar stock | wrought_iron | docs/resource_catalog.md — Wrought iron | Tools, construction; visible resource pickup/stockpile, extraction site or construction allocation follows this original resource definition. | plain irregular worked bars bundle distinct from ingots; standalone independently addressable stock or rough specimen, not the fused model of a quarry, manufacturing building or earlier fictional material. Existing completed register has no checked primary for this named stock form. |
| 67 | ⬜ Review/create | Geology, raw materials & terrain | Titanium sponge stock | titanium_sponge | docs/resource_catalog.md — Titanium sponge | Construction, machinery; visible resource pickup/stockpile, extraction site or construction allocation follows this original resource definition. | irregular porous metallic feedstock granules; standalone independently addressable stock or rough specimen, not the fused model of a quarry, manufacturing building or earlier fictional material. Existing completed register has no checked primary for this named stock form. |
| 68 | ⬜ Review/create | Geology, raw materials & terrain | Fired brick stock stack | fired_brick | docs/resource_catalog.md — Fired brick | Housing, storage; visible resource pickup/stockpile, extraction site or construction allocation follows this original resource definition. | stacked separate bricks for construction reservations; standalone independently addressable stock or rough specimen, not the fused model of a quarry, manufacturing building or earlier fictional material. Existing completed register has no checked primary for this named stock form. |
| 69 | ⬜ Review/create | Geology, raw materials & terrain | Roof tile stock stack | roof_tile | docs/resource_catalog.md — Roof tile | Housing, storage; visible resource pickup/stockpile, extraction site or construction allocation follows this original resource definition. | curved interlocking tile stack, not generic bricks; standalone independently addressable stock or rough specimen, not the fused model of a quarry, manufacturing building or earlier fictional material. Existing completed register has no checked primary for this named stock form. |
| 70 | ⬜ Review/create | Geology, raw materials & terrain | Ceramic pipe stock | ceramic_pipe | docs/resource_catalog.md — Ceramic pipe | Housing, storage; visible resource pickup/stockpile, extraction site or construction allocation follows this original resource definition. | loose pipe segments with hollow ends; standalone independently addressable stock or rough specimen, not the fused model of a quarry, manufacturing building or earlier fictional material. Existing completed register has no checked primary for this named stock form. |
| 71 | ⬜ Review/create | Geology, raw materials & terrain | Cut limestone block stock | cut_limestone_block | docs/resource_catalog.md — Cut limestone block | Buildings; visible resource pickup/stockpile, extraction site or construction allocation follows this original resource definition. | rough squared masonry block stack; standalone independently addressable stock or rough specimen, not the fused model of a quarry, manufacturing building or earlier fictional material. Existing completed register has no checked primary for this named stock form. |
| 72 | ⬜ Review/create | Geology, raw materials & terrain | Marble slab stock | marble_slab | docs/resource_catalog.md — Marble slab | Buildings; visible resource pickup/stockpile, extraction site or construction allocation follows this original resource definition. | flat veined slabs on transport supports; standalone independently addressable stock or rough specimen, not the fused model of a quarry, manufacturing building or earlier fictional material. Existing completed register has no checked primary for this named stock form. |
| 73 | ⬜ Review/create | Geology, raw materials & terrain | Glass pane stock | glass_pane | docs/resource_catalog.md — Glass pane | Buildings; visible resource pickup/stockpile, extraction site or construction allocation follows this original resource definition. | thin framed glass panels stacked upright; standalone independently addressable stock or rough specimen, not the fused model of a quarry, manufacturing building or earlier fictional material. Existing completed register has no checked primary for this named stock form. |
| 74 | ⬜ Review/create | Geology, raw materials & terrain | Sawn plank stock (oak exemplar) | oak_plank | docs/resource_catalog.md — Oak plank | Buildings, roads; visible resource pickup/stockpile, extraction site or construction allocation follows this original resource definition. | bundle of planar sawn planks; pine can reuse material variant; standalone independently addressable stock or rough specimen, not the fused model of a quarry, manufacturing building or earlier fictional material. Existing completed register has no checked primary for this named stock form. |
| 75 | ⬜ Review/create | Geology, raw materials & terrain | Timber beam stock | timber_beam | docs/resource_catalog.md — Timber beam | Buildings, roads; visible resource pickup/stockpile, extraction site or construction allocation follows this original resource definition. | thick squared timber beams, independent of plank boards; standalone independently addressable stock or rough specimen, not the fused model of a quarry, manufacturing building or earlier fictional material. Existing completed register has no checked primary for this named stock form. |
| 76 | ⬜ Review/create | Geology, raw materials & terrain | Cement bag stock | portland_cement | docs/resource_catalog.md — Portland cement | Buildings, roads; visible resource pickup/stockpile, extraction site or construction allocation follows this original resource definition. | folded closed paper bag stack of powdered binder; standalone independently addressable stock or rough specimen, not the fused model of a quarry, manufacturing building or earlier fictional material. Existing completed register has no checked primary for this named stock form. |
| 77 | ⬜ Review/create | Geology, raw materials & terrain | Concrete mix stock tub | concrete_mix | docs/resource_catalog.md — Concrete mix | Buildings, roads; visible resource pickup/stockpile, extraction site or construction allocation follows this original resource definition. | Shallow portable tub with visibly heterogeneous wet aggregate, distinct from dry sand or gravel pile; no mix proportions or engineering guidance. Existing storage/production structures do not provide an independent stock item. |
| 78 | ⬜ Review/create | Geology, raw materials & terrain | Reinforced concrete beam stock | reinforced_concrete_beam | docs/resource_catalog.md — Reinforced concrete beam | Buildings, roads; visible resource pickup/stockpile, extraction site or construction allocation follows this original resource definition. | generic prefabricated concrete beam art; no structural design claims; standalone independently addressable stock or rough specimen, not the fused model of a quarry, manufacturing building or earlier fictional material. Existing completed register has no checked primary for this named stock form. |
| 79 | ⬜ Review/create | Geology, raw materials & terrain | Steel rebar stock bundle | steel_rebar | docs/resource_catalog.md — Steel rebar | Buildings, roads; visible resource pickup/stockpile, extraction site or construction allocation follows this original resource definition. | bundle of ribbed construction rods, visual only; standalone independently addressable stock or rough specimen, not the fused model of a quarry, manufacturing building or earlier fictional material. Existing completed register has no checked primary for this named stock form. |
| 80 | ⬜ Review/create | Geology, raw materials & terrain | Structural steel beam stock | structural_steel_beam | docs/resource_catalog.md — Structural steel beam | Buildings, roads; visible resource pickup/stockpile, extraction site or construction allocation follows this original resource definition. | stacked visible I-section beam stock, art only; standalone independently addressable stock or rough specimen, not the fused model of a quarry, manufacturing building or earlier fictional material. Existing completed register has no checked primary for this named stock form. |
| 81 | ⬜ Review/create | Geology, raw materials & terrain | Asphalt mix stock | asphalt_mix | docs/resource_catalog.md — Asphalt mix | Buildings, roads; visible resource pickup/stockpile, extraction site or construction allocation follows this original resource definition. | rough coarse dark paving aggregate heap; standalone independently addressable stock or rough specimen, not the fused model of a quarry, manufacturing building or earlier fictional material. Existing completed register has no checked primary for this named stock form. |
| 82 | ⬜ Review/create | Geology, raw materials & terrain | Plywood sheet stock | plywood | docs/resource_catalog.md — Plywood | Buildings, roads; visible resource pickup/stockpile, extraction site or construction allocation follows this original resource definition. | stacked layered sheet edges and flat panels; standalone independently addressable stock or rough specimen, not the fused model of a quarry, manufacturing building or earlier fictional material. Existing completed register has no checked primary for this named stock form. |
| 83 | ⬜ Review/create | Geology, raw materials & terrain | Mineral wool insulation batt stock | mineral_wool | docs/resource_catalog.md — Mineral wool | Buildings, roads; visible resource pickup/stockpile, extraction site or construction allocation follows this original resource definition. | soft layered bundled mineral fibre batt; standalone independently addressable stock or rough specimen, not the fused model of a quarry, manufacturing building or earlier fictional material. Existing completed register has no checked primary for this named stock form. |
| 84 | ⬜ Review/create | Geology, raw materials & terrain | Alluvial floodplain delta terrain | alluvial_silt | docs/resource_catalog_batch_003.md — Alluvial silt | Irrigation embankments and soil amendment; named natural ground/terrain visual for extraction and settlement siting follows this original resource definition. | branching sediment bars and low silt floodplain distinct from stream junction; terrain surface module rather than existing generic terrain or terrain-associated building models. Existing completed register has no checked primary for this named stock form. |
| 85 | ⬜ Review/create | Geology, raw materials & terrain | Loess erosion bluff terrain | loess_sediment | docs/resource_catalog_batch_003.md — Loess sediment | Earth construction and soil; named natural ground/terrain visual for extraction and settlement siting follows this original resource definition. | windblown sediment bluff with characteristic rounded erosion channels; terrain surface module rather than existing generic terrain or terrain-associated building models. Existing completed register has no checked primary for this named stock form. |
| 86 | ⬜ Review/create | Geology, raw materials & terrain | Glacial moraine terrain | glacial_till | docs/resource_catalog_batch_003.md — Glacial till | Aggregate and earthworks; named natural ground/terrain visual for extraction and settlement siting follows this original resource definition. | undulating glacial debris ridge and boulder moraine; terrain surface module rather than existing generic terrain or terrain-associated building models. Existing completed register has no checked primary for this named stock form. |
| 87 | ⬜ Review/create | Geology, raw materials & terrain | River placer sandbar terrain | quartz_river_sand | docs/resource_catalog_batch_003.md — Quartz river sand | Glass and mortar; named natural ground/terrain visual for extraction and settlement siting follows this original resource definition. | exposed depositional river point bar and heavy mineral sediment stripe; terrain surface module rather than existing generic terrain or terrain-associated building models. Existing completed register has no checked primary for this named stock form. |
| 88 | ⬜ Review/create | Geology, raw materials & terrain | Volcanic black-sand coast terrain | basaltic_sand | docs/resource_catalog_batch_003.md — Basaltic sand | Aggregate; named natural ground/terrain visual for extraction and settlement siting follows this original resource definition. | dark coarse volcanic shoreline wave-cut art; terrain surface module rather than existing generic terrain or terrain-associated building models. Existing completed register has no checked primary for this named stock form. |
| 89 | ⬜ Review/create | Geology, raw materials & terrain | Carbonate coral-sand shoreline terrain | coral_sand | docs/resource_catalog_batch_003.md — Coral sand | Lime-rich aggregate; habitat-sensitive; named natural ground/terrain visual for extraction and settlement siting follows this original resource definition. | pale carbonate sand shore reefs as terrain only; terrain surface module rather than existing generic terrain or terrain-associated building models. Existing completed register has no checked primary for this named stock form. |
| 90 | ⬜ Review/create | Geology, raw materials & terrain | Desert dune field terrain | dune_sand | docs/resource_catalog_batch_003.md — Dune sand | Aggregate where grain shape permits; named natural ground/terrain visual for extraction and settlement siting follows this original resource definition. | wind-shaped crescent sand ridges and traversability; terrain surface module rather than existing generic terrain or terrain-associated building models. Existing completed register has no checked primary for this named stock form. |
| 91 | ⬜ Review/create | Geology, raw materials & terrain | Volcanic ash and lava field terrain | volcanic_ash | docs/resource_catalog_batch_003.md — Volcanic ash | Pozzolanic binder; named natural ground/terrain visual for extraction and settlement siting follows this original resource definition. | dark volcanic flow relief and ash deposits; terrain surface module rather than existing generic terrain or terrain-associated building models. Existing completed register has no checked primary for this named stock form. |
| 92 | ⬜ Review/create | Geology, raw materials & terrain | Limestone cave karst entrance exterior | Limestone cave | docs/resource_ecosystem.md — Limestone cave | Natural exploration, geology and settlement-siting visual terrain module for the specific source formation. | Karst sinkhole entrance, sealed dark recess, no interior. Not a checked standalone terrain primary in the 3432 inventory; existing related assets are buildings, excavation sites or specialized modules. |
| 93 | ⬜ Review/create | Geology, raw materials & terrain | Volcanic lava-tube entrance exterior | Volcanic cave | docs/resource_ecosystem.md — Volcanic cave | Natural exploration, geology and settlement-siting visual terrain module for the specific source formation. | Basaltic exterior portal and lava flow texture; no indoor tunnel. Not a checked standalone terrain primary in the 3432 inventory; existing related assets are buildings, excavation sites or specialized modules. |
| 94 | ⬜ Review/create | Geology, raw materials & terrain | Granite mountain ridge terrain | Granite mountain | docs/resource_ecosystem.md — Granite mountain | Natural exploration, geology and settlement-siting visual terrain module for the specific source formation. | Broad rock ridge with weathered granitic outcrops. Not a checked standalone terrain primary in the 3432 inventory; existing related assets are buildings, excavation sites or specialized modules. |
| 95 | ⬜ Review/create | Geology, raw materials & terrain | Layered sedimentary basin terrain | Sedimentary basin | docs/resource_ecosystem.md — Sedimentary basin | Natural exploration, geology and settlement-siting visual terrain module for the specific source formation. | Layered exposed sediment escarpment and basin distinct from mining site. Not a checked standalone terrain primary in the 3432 inventory; existing related assets are buildings, excavation sites or specialized modules. |
| 96 | ⬜ Review/create | Geology, raw materials & terrain | Natural salt-flat terrain | Salt flat | docs/resource_ecosystem.md — Salt flat | Natural exploration, geology and settlement-siting visual terrain module for the specific source formation. | Natural patterned salt crust, not constructed ponds. Not a checked standalone terrain primary in the 3432 inventory; existing related assets are buildings, excavation sites or specialized modules. |
| 97 | ⬜ Review/create | Geology, raw materials & terrain | Natural meteorite impact crater terrain | Meteorite crater | docs/resource_ecosystem.md — Meteorite crater | Natural exploration, geology and settlement-siting visual terrain module for the specific source formation. | Unmodified crater bowl and ejecta ring, distinct from Aetherite mine. Not a checked standalone terrain primary in the 3432 inventory; existing related assets are buildings, excavation sites or specialized modules. |
| 98 | ⬜ Review/create | Geology, raw materials & terrain | Desert oasis terrain | Desert | plan.md — Desert | Natural exploration, geology and settlement-siting visual terrain module for the specific source formation. | Distinct natural wet oasis depression and arid surrounding ground, no residential buildings. Not a checked standalone terrain primary in the 3432 inventory; existing related assets are buildings, excavation sites or specialized modules. |

**Named wave-2 entries added so far: 403.** Existing checked count remains unchanged until actual art passes QA; this is not a completion claim.

### Historical garments, wearable equipment and handcraft props

| # | Status | Category | Proposed asset | Old source ID | Source record | Gameplay value | Missing-visual reason |
|---:|---|---|---|---|---|---|---|
| 1 | ⬜ Review/create | Historical garments, wearable equipment and handcraft props | Raw hide shoulder wrap | CLT-000001 | docs/economy/textiles/originfall_clothing_textiles_personal_equipment_master_plan_001_CLT_000001_000138.md.gz — Raw hide shoulder wrap | Prehistoric warmth and shoulder protection | Short asymmetric irregular hide shoulder drape with visible tie; no prehistoric shoulder-wrap visual in checked cloth list. |
| 2 | ⬜ Review/create | Historical garments, wearable equipment and handcraft props | Scraped fur winter cloak | CLT-000002 | docs/economy/textiles/originfall_clothing_textiles_personal_equipment_master_plan_001_CLT_000001_000138.md.gz — Scraped fur winter cloak | Cold survival cloak for early settlers | Long fur-edged cloak with open neck and gathered fastener; distinct from short hide shoulder wrap, tailored winter coat and rolled blanket. |
| 3 | ⬜ Review/create | Historical garments, wearable equipment and handcraft props | Hide waist covering | CLT-000003 | docs/economy/textiles/originfall_clothing_textiles_personal_equipment_master_plan_001_CLT_000001_000138.md.gz — Hide waist covering | Prehistoric waist garment | Broad irregular wrap skirt with primitive cord closure; unlike checked sari/dhoti garments. |
| 4 | ⬜ Review/create | Historical garments, wearable equipment and handcraft props | Woven grass rain cape | CLT-000005 | docs/economy/textiles/originfall_clothing_textiles_personal_equipment_master_plan_001_CLT_000001_000138.md.gz — Woven grass rain cape | Early rain cape | Layered woven grass/reed cape with overlapping tapered strands, distinct from modern waterproof rain poncho. |
| 5 | ⬜ Review/create | Historical garments, wearable equipment and handcraft props | Bark fiber cord belt | CLT-000006 | docs/economy/textiles/originfall_clothing_textiles_personal_equipment_master_plan_001_CLT_000001_000138.md.gz — Bark fiber cord belt | Early cord-fastened clothing | Knotted narrow twisted cord belt unlike rigid leather or canvas utility belts WEA-000045/46. |
| 6 | ⬜ Review/create | Historical garments, wearable equipment and handcraft props | Bone needle sewing kit | CLT-000007 | docs/economy/textiles/originfall_clothing_textiles_personal_equipment_master_plan_001_CLT_000001_000138.md.gz — Bone needle sewing kit | Early repair and sewing toolkit | Bone needle accessories housed in rolled hide sewing wallet; checked PMC-000078 is cobbler-specific modern awl/needle set, different prehistoric form. |
| 7 | ⬜ Review/create | Historical garments, wearable equipment and handcraft props | Hide scraping frame | CLT-000008 | docs/economy/textiles/originfall_clothing_textiles_personal_equipment_master_plan_001_CLT_000001_000138.md.gz — Hide scraping frame | Outdoor hide processing by hand | Freestanding hand-lashed timber stretcher and visibly stretched hide. Existing tanning buildings are exterior facilities, not an individually addressable outdoor processing frame. No powered machinery. |
| 8 | ⬜ Review/create | Historical garments, wearable equipment and handcraft props | Stone awl and punch | CLT-000009 | docs/economy/textiles/originfall_clothing_textiles_personal_equipment_master_plan_001_CLT_000001_000138.md.gz — Stone awl and punch | Prehistoric piercing and garment repair hand tools | Stone/bone-headed piercing hand-tool and punch kit with short shafts; differs from cobbler-specific checked metal tool set. No weapon or instructions. |
| 9 | ⬜ Review/create | Historical garments, wearable equipment and handcraft props | Fur-lined sleeping mantle | CLT-000013 | docs/economy/textiles/originfall_clothing_textiles_personal_equipment_master_plan_001_CLT_000001_000138.md.gz — Fur-lined sleeping mantle | Camp sleeping insulation and covering | Open unfurled thick fur-lined bedroll/mantle for outdoor camp rest; checked WEA-000104 is a tied rolled wool blanket stock prop, not laid-out mantle. |
| 10 | ⬜ Review/create | Historical garments, wearable equipment and handcraft props | Leather water-resistant pouch | CLT-000015 | docs/economy/textiles/originfall_clothing_textiles_personal_equipment_master_plan_001_CLT_000001_000138.md.gz — Leather water-resistant pouch | Small personal carry pouch | Compact cinched belt pouch with short attachment loops rather than checked long shoulder satchel WEA-000070. |
| 11 | ⬜ Review/create | Historical garments, wearable equipment and handcraft props | Early woven loincloth | CLT-000016 | docs/economy/textiles/originfall_clothing_textiles_personal_equipment_master_plan_001_CLT_000001_000138.md.gz — Early woven loincloth | Prehistoric early woven waist garment | Narrow tied woven cloth garment with long hanging panel, distinct from broad irregular hide waist covering; standalone garment only. |
| 12 | ⬜ Review/create | Historical garments, wearable equipment and handcraft props | Hemp fiber comb | CLT-000019 | docs/economy/textiles/originfall_clothing_textiles_personal_equipment_master_plan_001_CLT_000001_000138.md.gz — Hemp fiber comb | Manual textile fibre preparation | Simple manual comb with broad tooth row and handle; existing PMC-000041 is a mechanized textile combing machine, not a handheld implement. |
| 13 | ⬜ Review/create | Historical garments, wearable equipment and handcraft props | Wool shearing shears | CLT-000022 | docs/economy/textiles/originfall_clothing_textiles_personal_equipment_master_plan_001_CLT_000001_000138.md.gz — Wool shearing shears | Wool collection hand tool | Closed/part-open traditional sprung wool shears silhouette; checked shearing yard PBL-000105 is a facility, not handheld shears prop. |
| 14 | ⬜ Review/create | Historical garments, wearable equipment and handcraft props | Carding comb pair | CLT-000024 | docs/economy/textiles/originfall_clothing_textiles_personal_equipment_master_plan_001_CLT_000001_000138.md.gz — Carding comb pair | Manual wool fibre alignment | Paired flat handled paddles with textured combing faces; not powered carding machine or single hemp comb. |
| 15 | ⬜ Review/create | Historical garments, wearable equipment and handcraft props | Hand knitting needles | CLT-000038 | docs/economy/textiles/originfall_clothing_textiles_personal_equipment_master_plan_001_CLT_000001_000138.md.gz — Hand knitting needles | Handcrafting knitted garments | Pair of long capped tapered knitting implements with small partly knitted swatch; not the checked cobbler needle set. |
| 16 | ⬜ Review/create | Historical garments, wearable equipment and handcraft props | Crochet hook | CLT-000039 | docs/economy/textiles/originfall_clothing_textiles_personal_equipment_master_plan_001_CLT_000001_000138.md.gz — Crochet hook | Hand crochet textile craft | Single curved crochet hook and loose looped craft swatch, visibly distinct from paired knitting needles. |
| 17 | ⬜ Review/create | Historical garments, wearable equipment and handcraft props | Wrapped skirt | CLT-000050 | docs/economy/textiles/originfall_clothing_textiles_personal_equipment_master_plan_001_CLT_000001_000138.md.gz — Wrapped skirt | Wrapped everyday skirt | Waist-tied draped woven skirt with asymmetric overlapping hem, standalone garment; checked cotton saree includes full bodice/shoulder drape. |
| 18 | ⬜ Review/create | Historical garments, wearable equipment and handcraft props | Wool trousers | CLT-000052 | docs/economy/textiles/originfall_clothing_textiles_personal_equipment_master_plan_001_CLT_000001_000138.md.gz — Wool trousers | Cold-weather lower-body clothing | Full-length two-leg loose wool trousers with waistband and cuffs; existing dhoti/salwar silhouettes are different. |
| 19 | ⬜ Review/create | Historical garments, wearable equipment and handcraft props | Cotton dress | CLT-000053 | docs/economy/textiles/originfall_clothing_textiles_personal_equipment_master_plan_001_CLT_000001_000138.md.gz — Cotton dress | Everyday one-piece dress | Standalone shaped short-sleeve dress with fitted bodice and flared knee skirt; distinct from saree and plain long tunic. |
| 20 | ⬜ Review/create | Historical garments, wearable equipment and handcraft props | Leather vest | CLT-000054 | docs/economy/textiles/originfall_clothing_textiles_personal_equipment_master_plan_001_CLT_000001_000138.md.gz — Leather vest | Practical sleeveless leather garment | Open-front sleeveless leather vest with seam and fastener geometry; WEA65 is reflective modern safety vest, not historical vest. |
| 21 | ⬜ Review/create | Historical garments, wearable equipment and handcraft props | Work overalls | CLT-000058 | docs/economy/textiles/originfall_clothing_textiles_personal_equipment_master_plan_001_CLT_000001_000138.md.gz — Work overalls | Manual trades and work clothing | Bib overalls with suspenders and work pocket/leg shape; no checked standalone overalls. |
| 22 | ⬜ Review/create | Historical garments, wearable equipment and handcraft props | Formal robe | CLT-000059 | docs/economy/textiles/originfall_clothing_textiles_personal_equipment_master_plan_001_CLT_000001_000138.md.gz — Formal robe | Formal clothing for social and ceremonial activity | Long formal open-front robe with wide hanging sleeves and tied belt rather than checked shirt/kurta. |
| 23 | ⬜ Review/create | Historical garments, wearable equipment and handcraft props | Tailored jacket | CLT-000060 | docs/economy/textiles/originfall_clothing_textiles_personal_equipment_master_plan_001_CLT_000001_000138.md.gz — Tailored jacket | Tailored everyday or formal clothing | Short structured lapelled single-breasted jacket distinct from longer cold-weather coat WEA51. |
| 24 | ⬜ Review/create | Historical garments, wearable equipment and handcraft props | Children’s growth-adjustable outfit | CLT-000061 | docs/economy/textiles/originfall_clothing_textiles_personal_equipment_master_plan_001_CLT_000001_000138.md.gz — Children’s growth-adjustable outfit | Child wardrobe with adjustable sizing | Standalone smaller two-piece garment with visibly adjustable straps and folded cuffs; no child model, no body. |
| 25 | ⬜ Review/create | Historical garments, wearable equipment and handcraft props | Maternity-adjustable garment | CLT-000062 | docs/economy/textiles/originfall_clothing_textiles_personal_equipment_master_plan_001_CLT_000001_000138.md.gz — Maternity-adjustable garment | Maternity wardrobe adaptation | Standalone loose rounded front garment with side adjustable waist/bodice ties; no character or body model. |
| 26 | ⬜ Review/create | Historical garments, wearable equipment and handcraft props | Warm knitted sweater | CLT-000063 | docs/economy/textiles/originfall_clothing_textiles_personal_equipment_master_plan_001_CLT_000001_000138.md.gz — Warm knitted sweater | Warm everyday knitted top | Pullover sweater silhouette with ribbed neck, long sleeves, hem and cuffs—not jacket, coat or tunic. |
| 27 | ⬜ Review/create | Historical garments, wearable equipment and handcraft props | Breathable summer outfit | CLT-000064 | docs/economy/textiles/originfall_clothing_textiles_personal_equipment_master_plan_001_CLT_000001_000138.md.gz — Breathable summer outfit | Hot-weather clothing set | Lightweight short-sleeve top and short-length bottom set; distinct from full-length tunic and salwar. |
| 28 | ⬜ Review/create | Historical garments, wearable equipment and handcraft props | Insulated parka | CLT-000065 | docs/economy/textiles/originfall_clothing_textiles_personal_equipment_master_plan_001_CLT_000001_000138.md.gz — Insulated parka | Insulated hooded cold-weather travel | Hip-length bulky parka with wide hood, insulated collar and short zip flap; differs from long wool coat and raincoat. |
| 29 | ⬜ Review/create | Historical garments, wearable equipment and handcraft props | Modern casual shirt | CLT-000066 | docs/economy/textiles/originfall_clothing_textiles_personal_equipment_master_plan_001_CLT_000001_000138.md.gz — Modern casual shirt | Modern everyday casual clothing | Collarless short-sleeve casual shirt with modern hem silhouette, unlike checked tailored linen button-up. |
| 30 | ⬜ Review/create | Historical garments, wearable equipment and handcraft props | Modern denim-style trousers | CLT-000067 | docs/economy/textiles/originfall_clothing_textiles_personal_equipment_master_plan_001_CLT_000001_000138.md.gz — Modern denim-style trousers | Durable modern lower-body garment | Slim denim-style full trousers with stitched five-pocket and waistband form; not merely recolored loose wool trousers. |
| 31 | ⬜ Review/create | Historical garments, wearable equipment and handcraft props | Modular future dailywear | CLT-000068 | docs/economy/textiles/originfall_clothing_textiles_personal_equipment_master_plan_001_CLT_000001_000138.md.gz — Modular future dailywear | Fictional advanced personal wardrobing | Modular segmented outer garment with visible attachment panels, distinct silhouette from standard cloth sets; speculative art only. |
| 32 | ⬜ Review/create | Historical garments, wearable equipment and handcraft props | Orthopedic support shoe | CLT-000078 | docs/economy/textiles/originfall_clothing_textiles_personal_equipment_master_plan_001_CLT_000001_000138.md.gz — Orthopedic support shoe | Supportive footwear for accessible mobility | Broad low-profile support shoe with extra-wide adjustable closure and contoured sole silhouette; separate from checked standard moccasin, hiking and medical clog shapes. No medical performance claim. |
| 33 | ⬜ Review/create | Historical garments, wearable equipment and handcraft props | Wool cap | CLT-000081 | docs/economy/textiles/originfall_clothing_textiles_personal_equipment_master_plan_001_CLT_000001_000138.md.gz — Wool cap | Warm head cover | Knitted close-fitting wool cap with folded ribbed band; different from wide brim hat, turban or headscarf. |
| 34 | ⬜ Review/create | Historical garments, wearable equipment and handcraft props | Miner hard helmet | CLT-000088 | docs/economy/textiles/originfall_clothing_textiles_personal_equipment_master_plan_001_CLT_000001_000138.md.gz — Miner hard helmet | Visible mining work equipment | Protective helmet with decorative front lamp shell and head strap; WEA66 is generic hard hat without lamp. Art only. |
| 35 | ⬜ Review/create | Historical garments, wearable equipment and handcraft props | Firefighter protective coat | CLT-000094 | docs/economy/textiles/originfall_clothing_textiles_personal_equipment_master_plan_001_CLT_000001_000138.md.gz — Firefighter protective coat | Fire emergency worker outfit | Long high-collar turnout-style exterior coat with wide contrasting bands and prominent flap, not raincoat or generic utility vest. No protective performance claim. |
| 36 | ⬜ Review/create | Historical garments, wearable equipment and handcraft props | Firefighter breathing apparatus | CLT-000095 | docs/economy/textiles/originfall_clothing_textiles_personal_equipment_master_plan_001_CLT_000001_000138.md.gz — Firefighter breathing apparatus | Fire emergency worker carrying gear | Decorative self-contained back-mounted breathing kit silhouette with mask and visible straps, no technical operating/mechanical/pressure details; distinct from ordinary backpack and simple respirator. |
| 37 | ⬜ Review/create | Historical garments, wearable equipment and handcraft props | Medical protective gown | CLT-000096 | docs/economy/textiles/originfall_clothing_textiles_personal_equipment_master_plan_001_CLT_000001_000138.md.gz — Medical protective gown | Healthcare protective clothing | Standalone long wrap gown with tied closure and cuff form; not a conventional coat or dress. No protection or sterility claim. |
| 38 | ⬜ Review/create | Historical garments, wearable equipment and handcraft props | Medical glove | CLT-000097 | docs/economy/textiles/originfall_clothing_textiles_personal_equipment_master_plan_001_CLT_000001_000138.md.gz — Medical glove | Healthcare hand covering | Thin fitted glove pair with simple rolled low cuffs, distinct silhouette from thick leather, forge glove and mitten assets; no barrier claim. |
| 39 | ⬜ Review/create | Historical garments, wearable equipment and handcraft props | Laboratory coat | CLT-000098 | docs/economy/textiles/originfall_clothing_textiles_personal_equipment_master_plan_001_CLT_000001_000138.md.gz — Laboratory coat | Laboratory occupational clothing | Standalone knee-length white laboratory coat with distinct lapels, front closure and patch pockets; longer than casual jacket. No performance claim. |
| 40 | ⬜ Review/create | Historical garments, wearable equipment and handcraft props | Chemical splash suit | CLT-000099 | docs/economy/textiles/originfall_clothing_textiles_personal_equipment_master_plan_001_CLT_000001_000138.md.gz — Chemical splash suit | Industrial splash-work exterior outfit | Closed full-body hooded overgarment with single-piece sleeves and legs; not checked raincoat/poncho or footwear. Appearance only, no resistance claim. |
| 41 | ⬜ Review/create | Historical garments, wearable equipment and handcraft props | Waterproof fishing suit | CLT-000101 | docs/economy/textiles/originfall_clothing_textiles_personal_equipment_master_plan_001_CLT_000001_000138.md.gz — Waterproof fishing suit | Fishing/flood work apparel | Waterproof bib-style fishing wader outfit with suspenders and integrated leg coverings; existing WEA35 is boots only. No safety claim. |
| 42 | ⬜ Review/create | Historical garments, wearable equipment and handcraft props | Cold-weather expedition suit | CLT-000102 | docs/economy/textiles/originfall_clothing_textiles_personal_equipment_master_plan_001_CLT_000001_000138.md.gz — Cold-weather expedition suit | Cold expedition full-body wear | Insulated one-piece expedition outerwear with padded hood, torso and legs; parka serves separate upper-body silhouette. No thermal-rating claims. |
| 43 | ⬜ Review/create | Historical garments, wearable equipment and handcraft props | Industrial hearing protector | CLT-000104 | docs/economy/textiles/originfall_clothing_textiles_personal_equipment_master_plan_001_CLT_000001_000138.md.gz — Industrial hearing protector | Hearing-work exterior accessory | Over-ear protective cup pair and headband; no checked equivalent, no sound reduction claim. |
| 44 | ⬜ Review/create | Historical garments, wearable equipment and handcraft props | Welding face shield | CLT-000105 | docs/economy/textiles/originfall_clothing_textiles_personal_equipment_master_plan_001_CLT_000001_000138.md.gz — Welding face shield | Workshop eye-and-face covering | Full-face opaque flip-style shield silhouette with headband, distinct from checked protective goggles. Art-only, no safety certification. |
| 45 | ⬜ Review/create | Historical garments, wearable equipment and handcraft props | Space-rated pressure suit | CLT-000106 | docs/economy/textiles/originfall_clothing_textiles_personal_equipment_master_plan_001_CLT_000001_000138.md.gz — Space-rated pressure suit | Speculative space exploration clothing | Full-body pressure-suit-inspired shell with opaque helmet, broad joint cuffs and visible backpack silhouette, different from ordinary clothing. No pressure or life support engineering or claims. |
| 46 | ⬜ Review/create | Historical garments, wearable equipment and handcraft props | Tailor measurement tape | CLT-000107 | docs/economy/textiles/originfall_clothing_textiles_personal_equipment_master_plan_001_CLT_000001_000138.md.gz — Tailor measurement tape | Tailoring measurement inventory | Coiled flexible tape and unfolded short measurement strip; checked shoe size gauge is a different rigid instrument. No metrology claim. |
| 47 | ⬜ Review/create | Historical garments, wearable equipment and handcraft props | Hand sewing needle set | CLT-000109 | docs/economy/textiles/originfall_clothing_textiles_personal_equipment_master_plan_001_CLT_000001_000138.md.gz — Hand sewing needle set | Tailor sewing and repair inventory | Flat needle case containing several slender hand-sewing needles and thread loop; distinct from prehistoric bone wallet and cobbler awl. |
| 48 | ⬜ Review/create | Historical garments, wearable equipment and handcraft props | Clothing pattern archive | CLT-000112 | docs/economy/textiles/originfall_clothing_textiles_personal_equipment_master_plan_001_CLT_000001_000138.md.gz — Clothing pattern archive | Tailoring pattern inventory and archival trade | Rolled pattern drawings and tied stack of flat garment-pattern sheets, distinct from garment bundle or raw textile roll. Outdoor artisan/market stock. |
| 49 | ⬜ Review/create | Historical garments, wearable equipment and handcraft props | Embroidery frame | CLT-000113 | docs/economy/textiles/originfall_clothing_textiles_personal_equipment_master_plan_001_CLT_000001_000138.md.gz — Embroidery frame | Artisan embroidery work | Handheld circular hoop framing embroidered textile swatch, separate from cloth rolls and powered loom. |
| 50 | ⬜ Review/create | Historical garments, wearable equipment and handcraft props | Garment pressing iron | CLT-000114 | docs/economy/textiles/originfall_clothing_textiles_personal_equipment_master_plan_001_CLT_000001_000138.md.gz — Garment pressing iron | Historical garment pressing hand tool | Traditional closed hand-held pressing iron silhouette with curved handle, separate from checked cookware and production machines; no heating instructions. |
| 51 | ⬜ Review/create | Historical garments, wearable equipment and handcraft props | Clothing display rack | CLT-000118 | docs/economy/textiles/originfall_clothing_textiles_personal_equipment_master_plan_001_CLT_000001_000138.md.gz — Clothing display rack | Outdoor market display prop | Freestanding clothing rack with several represented folded/hanging garment silhouettes, exterior-only; unlike apparel inventory stacks and shop building shells. |
| 52 | ⬜ Review/create | Historical garments, wearable equipment and handcraft props | Wearable medical sensor shirt | CLT-000127 | docs/economy/textiles/originfall_clothing_textiles_personal_equipment_master_plan_001_CLT_000001_000138.md.gz — Wearable medical sensor shirt | Advanced fictional healthcare wardrobe | Short sleeve sensor garment with decorative chest and shoulder signal patch motifs; distinct visible equipment role, no monitoring or medical claims. |
| 53 | ⬜ Review/create | Historical garments, wearable equipment and handcraft props | Modular spacesuit repair kit | CLT-000133 | docs/economy/textiles/originfall_clothing_textiles_personal_equipment_master_plan_001_CLT_000001_000138.md.gz — Modular spacesuit repair kit | Speculative equipment maintenance inventory | Small closed textile repair-kit case with fabric patches and generic closed tools, space-themed visual only; no operational pressure-system repair procedure. |

**Named wave-2 entries: 456** (403 earlier +53 garment/handcraft concepts; art validation still pending).

### Historical hand tools and productive worksite equipment

| # | Status | Category | Proposed asset | Old source ID | Source record | Gameplay value | Missing-visual reason |
|---:|---|---|---|---|---|---|---|
| 1 | ⬜ Review/create | Historical hand tools and productive worksite equipment | Stone hand axe (unhafted) | tool.stone.hand_axe | plan.md — Crafting example: Stone hand axe | Early gathering and general craft inventory; selected worker prop | Core stable item blueprint has no checked standalone tool; distinct unhafted stone from hafted axe. |
| 2 | ⬜ Review/create | Historical hand tools and productive worksite equipment | Hafted stone axe | tool.stone.axe | plan.md — Crafting example: Stone axe | Early wood gathering visual | No checked standalone axe; ordinary agricultural/woodworking art only. |
| 3 | ⬜ Review/create | Historical hand tools and productive worksite equipment | Stone pickaxe | tool.stone.pickaxe | plan.md — Crafting example: Stone pickaxe | Early mineral or soft-rock worker prop | No checked standalone pickaxe; existing exploration drill rig is later machine. |
| 4 | ⬜ Review/create | Historical hand tools and productive worksite equipment | Bronze woodworking axe | unnumbered plan progression, Bronze/Iron | plan.md — Tool and machinery progression: Bronze axe | Bronze woodworking technology visual | No checked historic bronze tool; different metal socket/shape from stone axe; no weapon function. |
| 5 | ⬜ Review/create | Historical hand tools and productive worksite equipment | Iron mining pickaxe | unnumbered plan progression, Bronze/Iron | plan.md — Tool and machinery progression: Iron pickaxe | Iron Age quarry/mining tool | Meaningful iron-era upgrade to stone tool, not merely recolor; no weapon function. |
| 6 | ⬜ Review/create | Historical hand tools and productive worksite equipment | Stone hide scraper | unnumbered plan progression, Primitive | plan.md — Tool and machinery progression: scraper | Exterior hide/wood craft prop | Existing BLD-000091 Hide Scraping Shelter is facility, not standalone tool. |
| 7 | ⬜ Review/create | Historical hand tools and productive worksite equipment | Stone craft chisel | provisional extraction row 7104 | docs/originfall_extraction_instructions.md — Granite stone chisels | Visible stone shaping tool family | Material variants share one model; no checked standalone chisel. |
| 8 | ⬜ Review/create | Historical hand tools and productive worksite equipment | Stone craft hammer | provisional extraction row 7105 | docs/originfall_extraction_instructions.md — Granite stone hammerheads | Visible early knapping/craft impact tool | No generic early hammer; fictional Aetherite survey hammer is specialized advanced art. |
| 9 | ⬜ Review/create | Historical hand tools and productive worksite equipment | Tool-honing stone grindstone | provisional extraction row 7101 | docs/originfall_extraction_instructions.md — Granite stone grindstones | Visible craft-maintenance grinding stone | Distinct purpose and mounted round profile vs food grinding slab FOD-000006. |
| 10 | ⬜ Review/create | Historical hand tools and productive worksite equipment | Stone drill-bit/tool-head set | provisional extraction row 7110 | docs/originfall_extraction_instructions.md — Granite stone drill bits | Visible toolmaking prototype/tool stock | No standalone early drilling tool-head; generic material group, no sharp/functional details. |
| 11 | ⬜ Review/create | Historical hand tools and productive worksite equipment | Miner shovel | unnumbered plan worker visual roles, Industrial | plan.md — Industrial worker visual equipment: lantern, shovel, wrench, cart | Visible ordinary excavation tool | No shovel primary; no vehicle or mine shell duplication. |
| 12 | ⬜ Review/create | Historical hand tools and productive worksite equipment | Industrial maintenance wrench | unnumbered plan worker visual roles, Industrial | plan.md — Industrial worker visual equipment: lantern, shovel, wrench, cart | Ordinary maintenance prop | PMC-000123 Tidelith marine wrench is fictional/specialty; common mechanic wrench serves normal era. |
| 13 | ⬜ Review/create | Historical hand tools and productive worksite equipment | Industrial mechanical saw | unnumbered plan progression, Industrial | plan.md — Tool and machinery progression: mechanical saw | Stationary exterior timber-processing prop | Checked sawmill buildings are host shells; standalone modern machine supports multiple yard types. |
| 14 | ⬜ Review/create | Historical hand tools and productive worksite equipment | Forestry chainsaw | unnumbered plan progression, Modern | plan.md — Tool and machinery progression: chainsaw | Forestry worker inventory/visual prop | No chainsaw primary; inert rounded tool silhouette only. |
| 15 | ⬜ Review/create | Historical hand tools and productive worksite equipment | Historic blacksmith anvil | unnumbered plan progression, Bronze/Iron | plan.md — Tool and machinery progression: anvil | Outdoor forge/tool-maintenance prop | Forge shells exist; independent reusable anvil not checked. |
| 16 | ⬜ Review/create | Historical hand tools and productive worksite equipment | Medieval timber lifting crane | unnumbered plan progression, Medieval | plan.md — Tool and machinery progression: crane | Early construction/loading yard prop | Fictional PMC-000096 gravity crane is futuristic, not medieval timber design. |
| 17 | ⬜ Review/create | Historical hand tools and productive worksite equipment | Stationary steam engine exterior | unnumbered plan progression, Industrial | plan.md — Tool and machinery progression: steam engine | Historic industrial yard engine silhouette | Existing steam engine houses are checked/composite building visuals; distinct closed external stationary machine. |
| 18 | ⬜ Review/create | Historical hand tools and productive worksite equipment | Industrial workshop drill press | unnumbered plan progression, Industrial | plan.md — Tool and machinery progression: drill | Bench/site tool research and manufacturing visual | PMC-000136 is mineral exploration drill rig, distinct outdoor field equipment. |
| 19 | ⬜ Review/create | Historical hand tools and productive worksite equipment | Historic market balance scales | unnumbered plan worker visual roles, Bronze/Iron | plan.md — Bronze/Iron worker props: furnace tools, shield, cart, scales | Market/vendor trade-measuring prop | PTE-000012 cargo scale and PMC-000069 poultry weighing scale are larger and different design. |
| 20 | ⬜ Review/create | Historical hand tools and productive worksite equipment | Orchard pruning hand-tool set | provisional extraction row 3722 | docs/originfall_extraction_instructions.md — Apple fresh fruit — Tools: Basket; pruning and food-processing tools | Orchard maintenance worker prop | No generic pruning prop; old extraction explicit pruning tools, avoid cosmetic variants. |
| 21 | ⬜ Review/create | Historical hand tools and productive worksite equipment | Hand sediment sieve | provisional extraction row 2278 | docs/originfall_extraction_instructions.md — Cave silica sand — Method: Sieve cave sediments | Manual sorting/prospecting tool | No checked portable sieve; distinct hand prop from industrial screening. |
| 22 | ⬜ Review/create | Historical hand tools and productive worksite equipment | Folded fishing net | provisional extraction row 7952 | docs/originfall_extraction_instructions.md — Hemp fishing net | Carryable fishing gear prop; one shared material family | Prior net-drying building frame not a separate usable net; consolidate cotton/hemp/flax variants. |
| 23 | ⬜ Review/create | Historical hand tools and productive worksite equipment | Fishing line spool kit | provisional extraction row 5735 | docs/originfall_extraction_instructions.md — Atlantic cod whole catch — Tools: Net, trap, line, boat, processing tools | Compact fishery gear visual | No line-specific fishing kit; no functional hook or trapping instructions. |
| 24 | ⬜ Review/create | Historical hand tools and productive worksite equipment | Metalworking crucible vessel | provisional extraction row 6406 | docs/originfall_extraction_instructions.md — Iron ore concentrate — Tools: Mining tools, furnace, crucible, rolling equipment | Symbolic refractory craft vessel | No checked portable industrial crucible; do not specify actual furnace operation. |
| 25 | ⬜ Review/create | Historical hand tools and productive worksite equipment | Conventional metal rolling equipment | provisional extraction row 6406 | docs/originfall_extraction_instructions.md — Iron ore concentrate — Tools: Mining tools, furnace, crucible, rolling equipment | Ordinary industrial metalworks exterior module | PMC-000111 is fictional Bastionium roll mill; this ordinary mill is a standard industrial silhouette, no functional engineering. |
| 26 | ⬜ Review/create | Historical hand tools and productive worksite equipment | Primitive weaving frame | CLT-000012 | docs/economy/textiles/originfall_clothing_textiles_personal_equipment_master_plan_001_CLT_000001_000138.md.gz — Primitive weaving frame | Early upright portable textile worksite prop | No primitive weaving frame; treadle/powered looms are later machines. |
| 27 | ⬜ Review/create | Historical hand tools and productive worksite equipment | Flax breaking tool | CLT-000018 | docs/economy/textiles/originfall_clothing_textiles_personal_equipment_master_plan_001_CLT_000001_000138.md.gz — Flax breaking tool | Fiber cultivation processing worksite prop | Prior jute stripper/decorticators do different operations; no flax breaker. |
| 28 | ⬜ Review/create | Historical hand tools and productive worksite equipment | Cotton gin hand tool | CLT-000021 | docs/economy/textiles/originfall_clothing_textiles_personal_equipment_master_plan_001_CLT_000001_000138.md.gz — Cotton gin hand tool | Early manual seed/lint tool | Prior PMC-000042 is powered roller machine, not old manual tool. |
| 29 | ⬜ Review/create | Historical hand tools and productive worksite equipment | Wool washing vat | CLT-000023 | docs/economy/textiles/originfall_clothing_textiles_personal_equipment_master_plan_001_CLT_000001_000138.md.gz — Wool washing vat | Outdoor textile preparation vessel visual | BLD-000097 is washing station shell; standalone vat supports outdoor processing. |
| 30 | ⬜ Review/create | Historical hand tools and productive worksite equipment | Fiber bale press | CLT-000030 | docs/economy/textiles/originfall_clothing_textiles_personal_equipment_master_plan_001_CLT_000001_000138.md.gz — Fiber bale press | Stationary textile stock pressing worksite prop | PMC-000024 is wheeled hay baler; fixed fiber bale press is distinct and nonvehicle. |
| 31 | ⬜ Review/create | Historical hand tools and productive worksite equipment | Industrial spinning frame | CLT-000032 | docs/economy/textiles/originfall_clothing_textiles_personal_equipment_master_plan_001_CLT_000001_000138.md.gz — Industrial spinning frame | Large-scale yarn production exterior module | PMC-000047 winding/warping frame handles already produced yarn; spinning frame distinct. |
| 32 | ⬜ Review/create | Historical hand tools and productive worksite equipment | Ground loom | CLT-000033 | docs/economy/textiles/originfall_clothing_textiles_personal_equipment_master_plan_001_CLT_000001_000138.md.gz — Ground loom | Horizontal ground-level weaving worksite prop | Distinct low profile vs primitive upright frame, treadle and industrial looms. |
| 33 | ⬜ Review/create | Historical hand tools and productive worksite equipment | Backstrap loom | CLT-000034 | docs/economy/textiles/originfall_clothing_textiles_personal_equipment_master_plan_001_CLT_000001_000138.md.gz — Backstrap loom | Portable/backstrap weaving kit visual | Distinct portable strap and short warp layout vs fixed ground/treadle frame. |
| 34 | ⬜ Review/create | Historical hand tools and productive worksite equipment | Vertical warp-weighted loom | CLT-000035 | docs/economy/textiles/originfall_clothing_textiles_personal_equipment_master_plan_001_CLT_000001_000138.md.gz — Vertical warp-weighted loom | Standing weighted textile craft prop | Exposed hanging weights identify unique historical geometry and technology. |
| 35 | ⬜ Review/create | Historical hand tools and productive worksite equipment | Felt fulling mat | CLT-000040 | docs/economy/textiles/originfall_clothing_textiles_personal_equipment_master_plan_001_CLT_000001_000138.md.gz — Felt fulling mat | Outdoor fiber fulling work mat prop | No standalone fulling mat; existing textile material rolls are products. |
| 36 | ⬜ Review/create | Historical hand tools and productive worksite equipment | Historic fulling mill equipment | CLT-000041 | docs/economy/textiles/originfall_clothing_textiles_personal_equipment_master_plan_001_CLT_000001_000138.md.gz — Fulling mill | Historic fulling equipment visual (not mill building) | Distinct reciprocating-looking closed wooden fulling worksite artifact; no mechanical operation. |
| 37 | ⬜ Review/create | Historical hand tools and productive worksite equipment | Cloth drying tenter frame | CLT-000044 | docs/economy/textiles/originfall_clothing_textiles_personal_equipment_master_plan_001_CLT_000001_000138.md.gz — Cloth drying tenter frame | Outdoor stretched cloth drying/finishing prop | Distinct stretched panel frame from HUT-000033 clothesline and herb racks. |
| 38 | ⬜ Review/create | Historical hand tools and productive worksite equipment | Jacquard-style programmable loom | CLT-000045 | docs/economy/textiles/originfall_clothing_textiles_personal_equipment_master_plan_001_CLT_000001_000138.md.gz — Jacquard-style programmable loom | Historical programmable textile production prop | Distinct overhead pattern-card silhouette vs ordinary power loom; no actual mechanism. |
| 39 | ⬜ Review/create | Historical hand tools and productive worksite equipment | Digital textile printer | CLT-000048 | docs/economy/textiles/originfall_clothing_textiles_personal_equipment_master_plan_001_CLT_000001_000138.md.gz — Digital textile printer | Modern textile printing exterior module | PMC-000051 is roller printing machine; digital enclosed print carriage different. |
| 40 | ⬜ Review/create | Historical hand tools and productive worksite equipment | Manual sewing machine | CLT-000110 | docs/economy/textiles/originfall_clothing_textiles_personal_equipment_master_plan_001_CLT_000001_000138.md.gz — Manual sewing machine | Historic hand-operated garment repair machine | Existing sewing machines are industrial electric or purpose-specific shoe sewing, not manual historical silhouette. |
| 41 | ⬜ Review/create | Historical hand tools and productive worksite equipment | Steam pressing station | CLT-000115 | docs/economy/textiles/originfall_clothing_textiles_personal_equipment_master_plan_001_CLT_000001_000138.md.gz — Steam pressing station | Garment finishing exterior worksite cabinet | Different from footwear bonding/press assets; no steam or engineering specification. |
| 42 | ⬜ Review/create | Historical hand tools and productive worksite equipment | Recycled fiber extruder | CLT-000123 | docs/economy/textiles/originfall_clothing_textiles_personal_equipment_master_plan_001_CLT_000001_000138.md.gz — Recycled fiber extruder | Visible modern recycling equipment shell | PMC-000095 footwear shredder cuts stock whereas fiber extruder is distinct; no hazardous process details. |
| 43 | ⬜ Review/create | Historical hand tools and productive worksite equipment | Timber hand saw | BLD-000134 | docs/buildings/originfall_buildings_batch_004.md — Hand-Sawing Workshop; Hand sawing | Hand-operated forestry/carpentry tool | Checked BLD-000134 workshop, no separately addressable hand saw. |
| 44 | ⬜ Review/create | Historical hand tools and productive worksite equipment | Wood chipper exterior | BLD-000147 | docs/buildings/originfall_buildings_batch_004.md — Woodchip Production Workshop; chipper | Visible wood-processing yard shell | Existing workshop building does not supply separate portable static chipper art; no exposed blades. |
| 45 | ⬜ Review/create | Historical hand tools and productive worksite equipment | Wood-pellet press exterior | BLD-000148 | docs/buildings/originfall_buildings_batch_004.md — Wood Pellet Factory; dryers and presses | Visible industrial timber/biomass press shell | No wood pellet machinery primary; separate from hay/textile/footwear pressing. |
| 46 | ⬜ Review/create | Historical hand tools and productive worksite equipment | Wood-fiber dryer exterior | BLD-000148 | docs/buildings/originfall_buildings_batch_004.md — Wood Pellet Factory; dryers and presses | Outdoor industrial wood preparation dryer cabinet | No wood-fiber dryer; grain dryer PMC-000021 is different process and recognizable tower. |
| 47 | ⬜ Review/create | Historical hand tools and productive worksite equipment | Plywood and veneer press exterior | BLD-000159 | docs/buildings/originfall_buildings_batch_004.md — Plywood and Veneer Factory; presses/dryers | Visible wide timber-sheet manufacturing equipment | Distinct broad sheet press with timber panels, not small textile press. |
| 48 | ⬜ Review/create | Historical hand tools and productive worksite equipment | Gold panning basin | BLD-000181 | docs/buildings/originfall_buildings_batch_005.md — Alluvial Gold Panning Camp; pans/baskets | Portable exterior prospecting pan | BLD-000181 site shell, no independent prospecting pan. |
| 49 | ⬜ Review/create | Historical hand tools and productive worksite equipment | Mineral washing trough | BLD-000183 | docs/buildings/originfall_buildings_batch_005.md — Tin Ore Streamworks; washing troughs | Outdoor gravity-washing visual prop | Existing water trough FOD/WTR is domestic/animal, this symbolic ore worksite prop carries mineral-looking material. |
| 50 | ⬜ Review/create | Historical hand tools and productive worksite equipment | Mine exterior hoist unit | BLD-000187 | docs/buildings/originfall_buildings_batch_005.md — Deep Underground Ore Mine; hoist/ventilation | Standalone enclosed mine loading/hoist machine silhouette | PMC-000137 fan is different; mine building shells include towers but not independent machinery unit. |
| 51 | ⬜ Review/create | Historical hand tools and productive worksite equipment | Mineral sorting table | BLD-000189 | docs/buildings/originfall_buildings_batch_005.md — Gemstone Prospecting Station; sorting tables | Portable sorting workbench at prospecting site | No specifically mineral sorting table; generic carpentry bench can be reused for other tasks. |
| 52 | ⬜ Review/create | Historical hand tools and productive worksite equipment | Standalone ore crusher exterior | BLD-000192 | docs/buildings/originfall_buildings_batch_005.md — Ore Crushing Yard; crushers | Outdoor material crusher/static closed machine | Existing BLD/PBL industrial buildings may host crushing; standalone machine reusable, not another workshop. |
| 53 | ⬜ Review/create | Historical hand tools and productive worksite equipment | Gravel screening equipment | BLD-000197 | docs/buildings/originfall_buildings_batch_005.md — Gravel Screening Yard; screens | Exterior screening equipment module | No independent gravel screen; BLD-000197 is yard building. |
| 54 | ⬜ Review/create | Historical hand tools and productive worksite equipment | Mineral assay glassware kit | BLD-000199 | docs/buildings/originfall_buildings_batch_005.md — Mineral Assay Laboratory; glassware/equipment | Symbolic field assay kit exterior display at prospecting worksite | No generic assay kit; inert sealed glassware with no chemistry procedure. |
| 55 | ⬜ Review/create | Historical hand tools and productive worksite equipment | Butter churn | BLD-000103 | docs/buildings/originfall_buildings_batch_003.md — Butter-Churning Hut; churns | Traditional dairy processing worksite prop | Old FOD butter churn house is host; standalone churn absent. |
| 56 | ⬜ Review/create | Historical hand tools and productive worksite equipment | Milk collection can and strainer set | BLD-000102 | docs/buildings/originfall_buildings_batch_003.md — Milk Collection House; strainers and containers | Traditional milk collection exterior props | Existing milking parlour has collection canisters as fused equipment; independently addressable transport/strainer kit is distinct. |
| 57 | ⬜ Review/create | Historical hand tools and productive worksite equipment | Cheesemaking vat and molds | BLD-000104 | docs/buildings/originfall_buildings_batch_003.md — Cheesemaking Hut; vats and molds | Exterior dairy craft set | No checked standalone dairy cheese molds; not food stock or factory shell. |
| 58 | ⬜ Review/create | Historical hand tools and productive worksite equipment | Cream separator exterior | BLD-000105 | docs/buildings/originfall_buildings_batch_003.md — Creamery; separators and pasteurizers | Distinct industrial dairy separator exterior | Existing Creamery building shell, no separate closed cream separator asset; no mechanism or process specification. |
| 59 | ⬜ Review/create | Historical hand tools and productive worksite equipment | Honey strainer worksite kit | BLD-000107 | docs/buildings/originfall_buildings_batch_003.md — Honey Extraction Hut; strainers | Traditional apiary product-processing exterior prop | Hive and apiary module already checked but not honey strainer; generic sediment sieve has different frame and role. |

**Named wave-2 entries: 515** (456 earlier +59 hand/worksite equipment concepts; check only after actual validation).
