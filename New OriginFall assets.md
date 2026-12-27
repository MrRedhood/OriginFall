# New OriginFall assets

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
| 1 | ⬜ | Watershed outlet and stream junction | Stone Age onward | Defines water flow, settlement siting and irrigation routing |
| 3 | ⬜ | Floodplain embankment segment | Agricultural onward | Protects farmland and settlements with overtopping risk |
| 4 | ⬜ | Coastal tidal inlet | Stone Age onward | Controls fishing access, ports and flood exposure |
| 5 | ⬜ | Wetland reedbed habitat | Stone Age onward | Supports reeds, wildlife, water filtration and flood buffering |
| 6 | ⬜ | Terraced hillside field | Agricultural onward | Converts slopes into cultivable land with erosion constraints |
| 7 | ⬜ | Rockfall and landslide scar | Stone Age onward | Creates traversability hazards and repair/clearance jobs |
| 8 | ⬜ | Geological survey outcrop | Stone Age onward | Provides visible clues to discover deposits before mining |
| 10 | ⬜ | Granary with pest-proof exterior | Agricultural onward | Stores grain and reduces spoilage and pest losses |
| 11 | ⬜ | Irrigation diversion gate | Agricultural onward | Allocates river flow among fields and settlements |
| 12 | ⬜ | Threshing and winnowing yard | Agricultural onward | Separates harvested grain from straw and chaff |
| 13 | ⬜ | Orchard nursery | Agricultural onward | Produces saplings and supports perennial crop expansion |
| 14 | ⬜ | Greenhouse exterior | Early modern onward | Extends crop seasons using controlled temperature and water |
| 15 | ⬜ | Cold-chain distribution warehouse | Electrical onward | Keeps perishables usable during food transport |
| 16 | ⬜ | Community food preservation house | Agricultural onward | Dries, smokes or ferments surplus food to prevent waste |
| 17 | ⬜ | Rotational grazing paddock | Agricultural onward | Controls herd access to pasture and soil recovery |
| 18 | ⬜ | Livestock watering station | Agricultural onward | Supplies animals without consuming fictitious water |
| 20 | ⬜ | Shearing and wool sorting yard | Agricultural onward | Harvests and sorts wool for textiles |
| 21 | ⬜ | Animal quarantine enclosure | Agricultural onward | Reduces contact between sick and healthy herds |
| 22 | ⬜ | Veterinary field clinic exterior | Early modern onward | Provides species-appropriate treatment and recovery capacity |
| 23 | ⬜ | Beehive and apiary module | Agricultural onward | Supports pollination and honey/wax production |
| 24 | ⬜ | Fish hatchery or managed pond | Industrial onward | Raises fish stock with water-quality and feed constraints |
| 26 | ⬜ | Public bath and washing point | Classical onward | Improves hygiene where clean water and fuel exist |
| 27 | ⬜ | Village clinic exterior | Classical onward | Provides basic triage and staffed treatment |
| 28 | ⬜ | General hospital exterior | Industrial onward | Provides beds, skilled care and medical supply demand |
| 29 | ⬜ | Ambulance dispatch depot | Modern onward | Coordinates emergency transport and coverage |
| 30 | ⬜ | Fire watch and response station | Classical onward | Detects fires and dispatches available responders |
| 31 | ⬜ | Firefighting water cistern | Agricultural onward | Provides local extinguishing water independent of grid |
| 32 | ⬜ | Public health laboratory exterior | Modern onward | Supports diagnostics and outbreak surveillance |
| 34 | ⬜ | Brick drying and kiln yard | Bronze onward | Turns clay into durable masonry products using fuel |
| 35 | ⬜ | Limestone quarry and lime kiln | Classical onward | Supplies lime mortar, plaster and later cement feedstock |
| 36 | ⬜ | Cement clinker works | Industrial onward | Produces clinker from limestone and clay for cement |
| 37 | ⬜ | Concrete batching yard | Industrial onward | Combines cement, aggregate and water into construction concrete |
| 38 | ⬜ | Silica sand quarry | Classical onward | Provides glass-grade sand for glass production |
| 39 | ⬜ | Glass furnace and annealing house | Classical onward | Turns suitable sand/fluxes into usable glass products |
| 40 | ⬜ | Iron bloomery and charcoal yard | Iron Age onward | Smelts iron ore with charcoal into workable iron |
| 41 | ⬜ | Blast furnace and steelworks exterior | Industrial onward | Produces high-volume iron and steel from ore and fuel |
| 42 | ⬜ | Metal scrap sorting yard | Industrial onward | Routes recovered metal back into foundries and steelworks |
| 43 | ⬜ | Lumber seasoning yard | Agricultural onward | Dries sawmill output before construction and carpentry |
| 45 | ⬜ | Village water pump and hand well | Agricultural onward | Lifts accessible groundwater for drinking and farming |
| 46 | ⬜ | Water treatment and distribution works | Industrial onward | Makes water safe to distribute and tracks throughput |
| 47 | ⬜ | Sewer lift station | Industrial onward | Moves wastewater where gravity drainage is insufficient |
| 48 | ⬜ | Wastewater treatment and sludge yard | Industrial onward | Processes sewage before discharge or reuse |
| 49 | ⬜ | Stormwater retention basin | Agricultural onward | Stores peak runoff and reduces local flooding |
| 50 | ⬜ | Grid substation and transformer yard | Electrical onward | Steps voltage and routes electricity to consumers |
| 51 | ⬜ | Power-line pole and underground junction | Electrical onward | Connects consumers and supports repair/outage gameplay |
| 52 | ⬜ | District battery and microgrid cabinet | Modern onward | Balances intermittent generation and local demand |
| 53 | ⬜ | Biogas digester with generator | Industrial onward | Converts organic waste into fuel and electricity |
| 54 | ⬜ | Solar farm inverter and maintenance kiosk | Modern onward | Connects photovoltaic panels to usable electrical supply |
| 55 | ⬜ | Hydropower intake and penstock | Electrical onward | Delivers water head to turbines and manages flow |
| 56 | ⬜ | Nuclear cooling and spent-fuel service exterior | Modern onward | Adds essential cooling and waste-management dependencies to nuclear power |
| 57 | ⬜ | Household waste collection point | Agricultural onward | Aggregates household refuse for collection |
| 58 | ⬜ | Refuse cart and sorting bay | Classical onward | Enables pre-motorized waste removal and separation |
| 59 | ⬜ | Garbage truck loading and transfer depot | Modern onward | Connects road collection routes to treatment capacity |
| 60 | ⬜ | Recycling and material recovery yard | Industrial onward | Sorts metal, glass, paper and plastics for reuse |
| 61 | ⬜ | Composting and organics processing site | Agricultural onward | Converts organic waste into soil amendments |
| 62 | ⬜ | Engineered landfill and leachate treatment exterior | Modern onward | Safely contains residual waste with monitored impacts |
| 63 | ⬜ | Industrial hazardous-waste holding area | Industrial onward | Separates hazardous streams from ordinary municipal waste |
| 65 | ⬜ | River ferry landing and mooring | Agricultural onward | Connects settlements across navigable water |
| 66 | ⬜ | Fishing dock and catch landing | Agricultural onward | Unloads fish into processing and trade |
| 68 | ⬜ | Roadside caravan rest station | Classical onward | Provides shelter, water and cargo security for trade |
| 69 | ⬜ | Rail freight siding and loading platform | Industrial onward | Transfers bulk materials between factories and rail |
| 70 | ⬜ | Bus stop and accessible shelter | Modern onward | Creates public transit access and service coverage |
| 71 | ⬜ | Emergency service vehicle depot | Modern onward | Dispatches ambulances, fire engines and utility repair vehicles |
| 72 | ⬜ | Intermodal freight transfer terminal | Modern onward | Transfers cargo between road, rail and waterways |
| 73 | ⬜ | Electric fleet charging depot | Modern onward | Charges buses, delivery vehicles and sanitation fleets |
| 74 | ⬜ | Council gathering shelter | Stone Age onward | Supports communal decisions and social organization |
| 75 | ⬜ | Public market and barter stalls | Agricultural onward | Enables exchange, prices and local commerce |
| 76 | ⬜ | Merchant warehouse and trading house | Classical onward | Stores traded goods and supports long-distance trade |
| 77 | ⬜ | Public records and archive building | Classical onward | Preserves governance, property and research records |
| 79 | ⬜ | Schoolhouse with exterior yard | Classical onward | Provides foundational education to eligible citizens |
| 80 | ⬜ | Technical college campus exterior | Industrial onward | Trains specialist industrial and engineering workers |
| 81 | ⬜ | University research campus exterior | Medieval onward | Hosts advanced learning and organized research |
| 83 | ⬜ | Public library exterior | Classical onward | Makes accumulated knowledge available to citizens |
| 84 | ⬜ | Bank and trade-finance office exterior | Early modern onward | Supports lending, deposits and investment in commerce |
| 85 | ⬜ | Telecommunications exchange and tower | Electrical onward | Supports long-distance communication and modern services |
| 86 | ⬜ | Seasonal nomadic shelter | Stone Age onward | Supports mobile populations and temporary habitation |
| 87 | ⬜ | Multi-family courtyard dwelling | Classical onward | Provides higher-density housing with shared services |
| 88 | ⬜ | Worker housing row | Industrial onward | Houses industrial workforce near jobs |
| 89 | ⬜ | Apartment block with service connections | Modern onward | Provides dense housing that consumes utilities |
| 90 | ⬜ | Mixed-use commercial and residential tower | Modern onward | Combines jobs, shops and households with shared infrastructure |
| 91 | ⬜ | High-rise emergency access and utility core exterior | Modern onward | Represents high-density fire, water and power requirements |
| 92 | ⬜ | Advanced mega-skyscraper exterior | Advanced only | Houses large populations subject to capacity, transit and utility constraints |
| 93 | ⬜ | District heating/cooling utility plant | Modern onward | Supplies climate control to dense districts |
| 94 | ⬜ | Astronomical observation platform | Bronze onward | Supports calendars, navigation and observation |
| 95 | ⬜ | Experimental forge and materials testing yard | Bronze onward | Supports alloy trials and metallurgical research |
| 96 | ⬜ | Electrical engineering test house | Industrial onward | Supports electrical technology development |
| 97 | ⬜ | Electronics research building exterior | Modern onward | Unlocks electronics and computing research |
| 98 | ⬜ | Data center exterior with cooling plant | Digital onward | Provides compute capacity with power and cooling demand |
| 99 | ⬜ | Quantum research facility exterior | Advanced only | Supports late-game quantum research after specialized prerequisites |
| 100 | ⬜ | Robotics maintenance and automation depot | Digital onward | Supports automated fleets and industrial robots |
| 101 | ⬜ | Advanced materials research plant exterior | Advanced only | Enables new alloys/composites through research and rare inputs |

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
| 1 | ⬜ Missing visual not confirmed — check then create | Mineral deposits and mining | Coal seam outcrop | Geology always; extraction by technology | Finite geological stock, prospecting, extraction or processing; supplies named mineral/metal resource chain and transport. |
| 2 | ⬜ Missing visual not confirmed — check then create | Mineral deposits and mining | Underground coal mine shafthead | Industrial onward | Finite geological stock, prospecting, extraction or processing; supplies named mineral/metal resource chain and transport. |
| 3 | ⬜ Missing visual not confirmed — check then create | Mineral deposits and mining | Open-pit coal mine | Industrial onward | Finite geological stock, prospecting, extraction or processing; supplies named mineral/metal resource chain and transport. |
| 4 | ⬜ Missing visual not confirmed — check then create | Mineral deposits and mining | Coal washing and grading plant | Stone / agricultural age onward (where suitable) | Finite geological stock, prospecting, extraction or processing; supplies named mineral/metal resource chain and transport. |
| 5 | ⬜ Missing visual not confirmed — check then create | Mineral deposits and mining | Gold-bearing quartz vein outcrop | Bronze / classical onward | Finite geological stock, prospecting, extraction or processing; supplies named mineral/metal resource chain and transport. |
| 6 | ⬜ Missing visual not confirmed — check then create | Mineral deposits and mining | Placer gold washing station | Bronze / classical onward | Finite geological stock, prospecting, extraction or processing; supplies named mineral/metal resource chain and transport. |
| 7 | ⬜ Missing visual not confirmed — check then create | Mineral deposits and mining | Hard-rock gold mine shafthead | Industrial onward | Finite geological stock, prospecting, extraction or processing; supplies named mineral/metal resource chain and transport. |
| 8 | ⬜ Missing visual not confirmed — check then create | Mineral deposits and mining | Silver ore extraction site | Bronze / classical onward | Finite geological stock, prospecting, extraction or processing; supplies named mineral/metal resource chain and transport. |
| 9 | ⬜ Missing visual not confirmed — check then create | Mineral deposits and mining | Tin ore extraction site | Bronze / classical onward | Finite geological stock, prospecting, extraction or processing; supplies named mineral/metal resource chain and transport. |
| 10 | ⬜ Missing visual not confirmed — check then create | Mineral deposits and mining | Iron ore mine and ore stockpile | Geology always; extraction by technology | Finite geological stock, prospecting, extraction or processing; supplies named mineral/metal resource chain and transport. |
| 11 | ⬜ Missing visual not confirmed — check then create | Mineral deposits and mining | Bauxite mining site | Geology always; extraction by technology | Finite geological stock, prospecting, extraction or processing; supplies named mineral/metal resource chain and transport. |
| 12 | ⬜ Missing visual not confirmed — check then create | Mineral deposits and mining | Uranium ore mining exterior | Modern / digital onward | Finite geological stock, prospecting, extraction or processing; supplies named mineral/metal resource chain and transport. |
| 13 | ⬜ Missing visual not confirmed — check then create | Mineral deposits and mining | Lithium mineral extraction site | Modern / digital onward | Finite geological stock, prospecting, extraction or processing; supplies named mineral/metal resource chain and transport. |
| 14 | ⬜ Missing visual not confirmed — check then create | Mineral deposits and mining | Rare-earth mineral separation plant | Modern / digital onward | Finite geological stock, prospecting, extraction or processing; supplies named mineral/metal resource chain and transport. |
| 15 | ⬜ Missing visual not confirmed — check then create | Mineral deposits and mining | Diamond-bearing kimberlite outcrop | Geology always; extraction by technology | Finite geological stock, prospecting, extraction or processing; supplies named mineral/metal resource chain and transport. |
| 16 | ⬜ Missing visual not confirmed — check then create | Mineral deposits and mining | Gemstone cutting and grading workshop | Bronze / classical onward | Finite geological stock, prospecting, extraction or processing; supplies named mineral/metal resource chain and transport. |
| 17 | ⬜ Missing visual not confirmed — check then create | Mineral deposits and mining | Phosphate rock quarry | Industrial onward | Finite geological stock, prospecting, extraction or processing; supplies named mineral/metal resource chain and transport. |
| 18 | ⬜ Missing visual not confirmed — check then create | Mineral deposits and mining | Salt extraction pans | Bronze / classical onward | Finite geological stock, prospecting, extraction or processing; supplies named mineral/metal resource chain and transport. |
| 19 | ⬜ Missing visual not confirmed — check then create | Mineral deposits and mining | Sulfur extraction site | Geology always; extraction by technology | Finite geological stock, prospecting, extraction or processing; supplies named mineral/metal resource chain and transport. |
| 20 | ⬜ Missing visual not confirmed — check then create | Mineral deposits and mining | Graphite extraction site | Industrial onward | Finite geological stock, prospecting, extraction or processing; supplies named mineral/metal resource chain and transport. |
| 21 | ⬜ Missing visual not confirmed — check then create | Mineral deposits and mining | Mineral exploration drill rig | Industrial onward | Finite geological stock, prospecting, extraction or processing; supplies named mineral/metal resource chain and transport. |
| 22 | ⬜ Missing visual not confirmed — check then create | Mineral deposits and mining | Mine ventilation fan and duct exterior | Industrial onward | Finite geological stock, prospecting, extraction or processing; supplies named mineral/metal resource chain and transport. |
| 23 | ⬜ Missing visual not confirmed — check then create | Mineral deposits and mining | Mine tailings and rehabilitation yard | Industrial onward | Finite geological stock, prospecting, extraction or processing; supplies named mineral/metal resource chain and transport. |
| 24 | ⬜ Missing visual not confirmed — check then create | Shops and commerce | Barter trading stall | Stone / agricultural age onward (where suitable) | Employs traders; receives inventory from farms/workshops/factories and sells goods to households and businesses. |
| 25 | ⬜ Missing visual not confirmed — check then create | Shops and commerce | Village general store | Geology always; extraction by technology | Employs traders; receives inventory from farms/workshops/factories and sells goods to households and businesses. |
| 26 | ⬜ Missing visual not confirmed — check then create | Shops and commerce | Grain and flour merchant shop | Classical onward | Employs traders; receives inventory from farms/workshops/factories and sells goods to households and businesses. |
| 27 | ⬜ Missing visual not confirmed — check then create | Shops and commerce | Butcher and meat shop | Classical onward | Employs traders; receives inventory from farms/workshops/factories and sells goods to households and businesses. |
| 28 | ⬜ Missing visual not confirmed — check then create | Shops and commerce | Fishmonger and seafood stall | Classical onward | Employs traders; receives inventory from farms/workshops/factories and sells goods to households and businesses. |
| 29 | ⬜ Missing visual not confirmed — check then create | Shops and commerce | Bakery storefront | Classical onward | Employs traders; receives inventory from farms/workshops/factories and sells goods to households and businesses. |
| 30 | ⬜ Missing visual not confirmed — check then create | Shops and commerce | Blacksmith tool shop | Classical onward | Employs traders; receives inventory from farms/workshops/factories and sells goods to households and businesses. |
| 31 | ⬜ Missing visual not confirmed — check then create | Shops and commerce | Carpenter and timber merchant | Classical onward | Employs traders; receives inventory from farms/workshops/factories and sells goods to households and businesses. |
| 32 | ⬜ Missing visual not confirmed — check then create | Shops and commerce | Pottery and ceramic market shop | Bronze / classical onward | Employs traders; receives inventory from farms/workshops/factories and sells goods to households and businesses. |
| 33 | ⬜ Missing visual not confirmed — check then create | Shops and commerce | Textile and clothing shop | Classical onward | Employs traders; receives inventory from farms/workshops/factories and sells goods to households and businesses. |
| 34 | ⬜ Missing visual not confirmed — check then create | Shops and commerce | Medicine and herbal apothecary | Classical onward | Employs traders; receives inventory from farms/workshops/factories and sells goods to households and businesses. |
| 35 | ⬜ Missing visual not confirmed — check then create | Shops and commerce | Modern pharmacy storefront | Industrial onward | Employs traders; receives inventory from farms/workshops/factories and sells goods to households and businesses. |
| 36 | ⬜ Missing visual not confirmed — check then create | Shops and commerce | Building materials supply yard | Stone / agricultural age onward (where suitable) | Employs traders; receives inventory from farms/workshops/factories and sells goods to households and businesses. |
| 37 | ⬜ Missing visual not confirmed — check then create | Shops and commerce | Hardware and equipment shop | Classical onward | Employs traders; receives inventory from farms/workshops/factories and sells goods to households and businesses. |
| 38 | ⬜ Missing visual not confirmed — check then create | Shops and commerce | Electronics and mobile phone store | Modern / digital onward | Employs traders; receives inventory from farms/workshops/factories and sells goods to households and businesses. |
| 39 | ⬜ Missing visual not confirmed — check then create | Shops and commerce | Wholesale produce market | Industrial onward | Employs traders; receives inventory from farms/workshops/factories and sells goods to households and businesses. |
| 40 | ⬜ Missing visual not confirmed — check then create | Shops and commerce | Logistics parcel pickup depot | Industrial onward | Employs traders; receives inventory from farms/workshops/factories and sells goods to households and businesses. |
| 41 | ⬜ Missing visual not confirmed — check then create | Medicine and healthcare | Medicinal herb drying rack | Stone / agricultural age onward (where suitable) | Supports treatment, medicine supply, diagnostics or clinical logistics with era-appropriate skills and consumables. |
| 42 | ⬜ Missing visual not confirmed — check then create | Medicine and healthcare | Mortar and pestle medicine preparation set | Classical onward | Supports treatment, medicine supply, diagnostics or clinical logistics with era-appropriate skills and consumables. |
| 43 | ⬜ Missing visual not confirmed — check then create | Medicine and healthcare | Bandage and splint supply kit | Stone / agricultural age onward (where suitable) | Supports treatment, medicine supply, diagnostics or clinical logistics with era-appropriate skills and consumables. |
| 44 | ⬜ Missing visual not confirmed — check then create | Medicine and healthcare | Caregiver field medical bag | Classical onward | Supports treatment, medicine supply, diagnostics or clinical logistics with era-appropriate skills and consumables. |
| 45 | ⬜ Missing visual not confirmed — check then create | Medicine and healthcare | Sterilization and boiling equipment | Stone / agricultural age onward (where suitable) | Supports treatment, medicine supply, diagnostics or clinical logistics with era-appropriate skills and consumables. |
| 46 | ⬜ Missing visual not confirmed — check then create | Medicine and healthcare | Surgical and treatment equipment kit | Industrial onward | Supports treatment, medicine supply, diagnostics or clinical logistics with era-appropriate skills and consumables. |
| 47 | ⬜ Missing visual not confirmed — check then create | Medicine and healthcare | Medicine manufacturing workshop exterior | Classical onward | Supports treatment, medicine supply, diagnostics or clinical logistics with era-appropriate skills and consumables. |
| 48 | ⬜ Missing visual not confirmed — check then create | Medicine and healthcare | Vaccine cold-chain storage unit | Modern / digital onward | Supports treatment, medicine supply, diagnostics or clinical logistics with era-appropriate skills and consumables. |
| 49 | ⬜ Missing visual not confirmed — check then create | Medicine and healthcare | Medical oxygen supply and storage exterior | Modern / digital onward | Supports treatment, medicine supply, diagnostics or clinical logistics with era-appropriate skills and consumables. |
| 50 | ⬜ Missing visual not confirmed — check then create | Medicine and healthcare | Medical waste collection container and depot | Stone / agricultural age onward (where suitable) | Supports treatment, medicine supply, diagnostics or clinical logistics with era-appropriate skills and consumables. |
| 51 | ⬜ Missing visual not confirmed — check then create | Medicine and healthcare | Rural maternity and birth care clinic exterior | Stone / agricultural age onward (where suitable) | Supports treatment, medicine supply, diagnostics or clinical logistics with era-appropriate skills and consumables. |
| 52 | ⬜ Missing visual not confirmed — check then create | Medicine and healthcare | Ambulance and patient transfer vehicle | Industrial onward | Supports treatment, medicine supply, diagnostics or clinical logistics with era-appropriate skills and consumables. |
| 53 | ⬜ Missing visual not confirmed — check then create | Animals and husbandry | Domestic dog primary animal model | Stone / agricultural age onward (where suitable) | Supports species ecology, food/transport/pollination or welfare; animal models require rigged species visuals and husbandry support. |
| 54 | ⬜ Missing visual not confirmed — check then create | Animals and husbandry | Domestic cat primary animal model | Stone / agricultural age onward (where suitable) | Supports species ecology, food/transport/pollination or welfare; animal models require rigged species visuals and husbandry support. |
| 55 | ⬜ Missing visual not confirmed — check then create | Animals and husbandry | Domestic cattle primary animal model | Stone / agricultural age onward (where suitable) | Supports species ecology, food/transport/pollination or welfare; animal models require rigged species visuals and husbandry support. |
| 56 | ⬜ Missing visual not confirmed — check then create | Animals and husbandry | Domestic sheep primary animal model | Stone / agricultural age onward (where suitable) | Supports species ecology, food/transport/pollination or welfare; animal models require rigged species visuals and husbandry support. |
| 57 | ⬜ Missing visual not confirmed — check then create | Animals and husbandry | Domestic goat primary animal model | Stone / agricultural age onward (where suitable) | Supports species ecology, food/transport/pollination or welfare; animal models require rigged species visuals and husbandry support. |
| 58 | ⬜ Missing visual not confirmed — check then create | Animals and husbandry | Domestic pig primary animal model | Stone / agricultural age onward (where suitable) | Supports species ecology, food/transport/pollination or welfare; animal models require rigged species visuals and husbandry support. |
| 59 | ⬜ Missing visual not confirmed — check then create | Animals and husbandry | Domestic chicken primary animal model | Stone / agricultural age onward (where suitable) | Supports species ecology, food/transport/pollination or welfare; animal models require rigged species visuals and husbandry support. |
| 60 | ⬜ Missing visual not confirmed — check then create | Animals and husbandry | Domestic horse primary animal model | Stone / agricultural age onward (where suitable) | Supports species ecology, food/transport/pollination or welfare; animal models require rigged species visuals and husbandry support. |
| 61 | ⬜ Missing visual not confirmed — check then create | Animals and husbandry | Domestic donkey primary animal model | Stone / agricultural age onward (where suitable) | Supports species ecology, food/transport/pollination or welfare; animal models require rigged species visuals and husbandry support. |
| 62 | ⬜ Missing visual not confirmed — check then create | Animals and husbandry | Domestic duck primary animal model | Stone / agricultural age onward (where suitable) | Supports species ecology, food/transport/pollination or welfare; animal models require rigged species visuals and husbandry support. |
| 63 | ⬜ Missing visual not confirmed — check then create | Animals and husbandry | Domestic goose primary animal model | Stone / agricultural age onward (where suitable) | Supports species ecology, food/transport/pollination or welfare; animal models require rigged species visuals and husbandry support. |
| 64 | ⬜ Missing visual not confirmed — check then create | Animals and husbandry | Honeybee colony and hive visual | Stone / agricultural age onward (where suitable) | Supports species ecology, food/transport/pollination or welfare; animal models require rigged species visuals and husbandry support. |
| 65 | ⬜ Missing visual not confirmed — check then create | Animals and husbandry | Wild river fish school visual | Stone / agricultural age onward (where suitable) | Supports species ecology, food/transport/pollination or welfare; animal models require rigged species visuals and husbandry support. |
| 66 | ⬜ Missing visual not confirmed — check then create | Animals and husbandry | Pollinating butterfly primary animal model | Bronze / classical onward | Supports species ecology, food/transport/pollination or welfare; animal models require rigged species visuals and husbandry support. |
| 67 | ⬜ Missing visual not confirmed — check then create | Animals and husbandry | Wild boar juvenile variant | Stone / agricultural age onward (where suitable) | Supports species ecology, food/transport/pollination or welfare; animal models require rigged species visuals and husbandry support. |
| 68 | ⬜ Missing visual not confirmed — check then create | Animals and husbandry | Livestock fodder feeder | Stone / agricultural age onward (where suitable) | Supports species ecology, food/transport/pollination or welfare; animal models require rigged species visuals and husbandry support. |
| 69 | ⬜ Missing visual not confirmed — check then create | Animals and husbandry | Animal harness and pack saddle kit | Stone / agricultural age onward (where suitable) | Supports species ecology, food/transport/pollination or welfare; animal models require rigged species visuals and husbandry support. |
| 70 | ⬜ Missing visual not confirmed — check then create | Animals and husbandry | Veterinary treatment crate and handling gate | Classical onward | Supports species ecology, food/transport/pollination or welfare; animal models require rigged species visuals and husbandry support. |
| 71 | ⬜ Missing visual not confirmed — check then create | Materials and manufacturing | Ore crushing and screening mill | Geology always; extraction by technology | Converts extracted or farm inputs into construction, electrical or industrial goods with labor, energy, transport and waste. |
| 72 | ⬜ Missing visual not confirmed — check then create | Materials and manufacturing | Iron forge and anvil station | Stone / agricultural age onward (where suitable) | Converts extracted or farm inputs into construction, electrical or industrial goods with labor, energy, transport and waste. |
| 73 | ⬜ Missing visual not confirmed — check then create | Materials and manufacturing | Steel rolling and fabrication works | Industrial onward | Converts extracted or farm inputs into construction, electrical or industrial goods with labor, energy, transport and waste. |
| 74 | ⬜ Missing visual not confirmed — check then create | Materials and manufacturing | Copper wire drawing works | Bronze / classical onward | Converts extracted or farm inputs into construction, electrical or industrial goods with labor, energy, transport and waste. |
| 75 | ⬜ Missing visual not confirmed — check then create | Materials and manufacturing | Fertilizer blending plant | Industrial onward | Converts extracted or farm inputs into construction, electrical or industrial goods with labor, energy, transport and waste. |
| 76 | ⬜ Missing visual not confirmed — check then create | Materials and manufacturing | Industrial chemical storage tank farm | Industrial onward | Converts extracted or farm inputs into construction, electrical or industrial goods with labor, energy, transport and waste. |
| 77 | ⬜ Missing visual not confirmed — check then create | Materials and manufacturing | Glass bottle and container factory | Industrial onward | Converts extracted or farm inputs into construction, electrical or industrial goods with labor, energy, transport and waste. |
| 78 | ⬜ Missing visual not confirmed — check then create | Materials and manufacturing | Flat glass sheet factory | Industrial onward | Converts extracted or farm inputs into construction, electrical or industrial goods with labor, energy, transport and waste. |
| 79 | ⬜ Missing visual not confirmed — check then create | Materials and manufacturing | Brick kiln and clay mixer | Bronze / classical onward | Converts extracted or farm inputs into construction, electrical or industrial goods with labor, energy, transport and waste. |
| 80 | ⬜ Missing visual not confirmed — check then create | Materials and manufacturing | Reinforced concrete component yard | Industrial onward | Converts extracted or farm inputs into construction, electrical or industrial goods with labor, energy, transport and waste. |
| 81 | ⬜ Missing visual not confirmed — check then create | Materials and manufacturing | Electronic circuit board assembly factory | Modern / digital onward | Converts extracted or farm inputs into construction, electrical or industrial goods with labor, energy, transport and waste. |
| 82 | ⬜ Missing visual not confirmed — check then create | Materials and manufacturing | Battery cell manufacturing plant | Modern / digital onward | Converts extracted or farm inputs into construction, electrical or industrial goods with labor, energy, transport and waste. |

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
| 1 | ⬜ Review → create if missing | Draft animals | Domestic horse — rigged adult | Agricultural onward | Pull horse wagon and tram; riding and freight; requires harness, food, water, rest and welfare | DOM-000009; VEH-000021 / VEH-000024 |
| 2 | ⬜ Review → create if missing | Draft animals | Domestic cattle / draft ox — rigged adult | Agricultural onward | Pull ox cart and plough; distinguish trained ox from cattle species/breed; manure and farming | DOM cattle source; VEH-000020 |
| 3 | ⬜ Review → create if missing | Draft animals | Domestic donkey — rigged adult | Agricultural onward | Pack freight and pull light carts; distinct from donkey saddle | DOM-000010; VEH-000019 |
| 4 | ⬜ Review → create if missing | Draft animals | Mule — rigged adult hybrid | Agricultural onward | Pull mountain cart and carry goods; requires compatible horse/donkey ancestry | DOM mule profile; VEH-000023 |
| 5 | ⬜ Review → create if missing | Draft animals | Domestic camel — rigged adult | Agricultural onward in suitable arid regions | Desert freight caravan cart, water/forage constraints | VEH-000025 |
| 6 | ⬜ Review → create if missing | Draft animals | Draft buffalo — rigged adult where appropriate | Agricultural onward in suitable regions | Pull agricultural and freight carts; water/heat needs | Domestic species review |
| 7 | ⬜ Review → create if missing | Harness and equipment | Horse collar, bridle, reins and draft traces | Agricultural onward | Attach horse to wagon, distribute traction and control movement | VEH-000021 |
| 8 | ⬜ Review → create if missing | Harness and equipment | Ox yoke, neck padding and hitch fittings | Agricultural onward | Connect ox to ox cart; avoid duplicating decorative fixed drawbar | VEH-000020 |
| 9 | ⬜ Review → create if missing | Harness and equipment | Donkey/mule cart harness and load straps | Agricultural onward | Attach pack animals to light carts with capacity limits | VEH-000019 / VEH-000023 |
| 10 | ⬜ Review → create if missing | Harness and equipment | Camel draft harness and cargo lashings | Agricultural onward | Attach camel to desert freight cart and secure loads | VEH-000025 |
| 11 | ⬜ Review → create if missing | Harness and equipment | Cart wheel repair kit and spare wheel | Agricultural onward | Repair wheel failures; consumes timber/iron/parts and labor | BLD-000773 |
| 12 | ⬜ Review → create if missing | Harness and equipment | Cart brake and wheel chock set | Agricultural onward | Secure parked carts on slopes and during loading | VEH-000020 / VEH-000021 |
| 13 | ⬜ Review → create if missing | Logistics and transport | Animal-drawn passenger carriage | Classical onward | Passenger mobility between villages/towns with comfort and capacity | Check VEH family |
| 14 | ⬜ Review → create if missing | Logistics and transport | Hand-pushed market produce trolley | Agricultural onward | Small-scale farm-to-market deliveries; use VEH-000006 if equivalent | VEH-000006 reuse candidate |
| 15 | ⬜ Review → create if missing | Logistics and transport | Two-person hand-pulled heavy freight cart | Agricultural onward | Moves loads too large for wheelbarrow without draft animals | VEH-000006 reuse review |
| 16 | ⬜ Review → create if missing | Logistics and transport | Animal hitching post and watering stop | Agricultural onward | Safe parking, rest and hydration for draft animals | WTR / BLD existing match review |
| 17 | ⬜ Review → create if missing | Logistics and transport | Cart loading ramp and cargo scale | Agricultural onward | Transfers bulk goods, checks load capacity and trading quantities | BLD-000753 |
| 18 | ⬜ Review → create if missing | Logistics and transport | Pack-animal bridge / narrow ford module | Agricultural onward | Allows animals and carts to traverse suitable streams | INF-000021 partial reuse |
| 19 | ⬜ Review → create if missing | Logistics and transport | Stable and fodder storage service module | Agricultural onward | Maintains draft animal health, rest, food and vehicle availability | BLD-000577 partial reuse |
| 20 | ⬜ Review → create if missing | Logistics and transport | Rural cart route milestone and road sign | Classical onward | Improves navigation, logistics planning and road connectivity | INF catalog review |
| 21 | ⬜ Review → create if missing | Logistics and transport | Wheelwright and cart axle workshop | Agricultural onward | Manufactures and repairs cart wheels and axles | BLD-000156 partial reuse |
| 22 | ⬜ Review → create if missing | Logistics and transport | Farm manure collection cart attachment | Agricultural onward | Transfers manure from livestock to compost and fields | VEH-000006 modular reuse |
| 23 | ⬜ Review → create if missing | Logistics and transport | Timber logging cart attachment | Agricultural onward | Transports felled logs from forests to sawmills | VEH-000020 / 000021 modular reuse |
| 24 | ⬜ Review → create if missing | Logistics and transport | Animal-drawn plough hitch and beam | Agricultural onward | Connects draft animals to soil preparation tools | DOM cattle/horse |
| 25 | ⬜ Review → create if missing | Logistics and transport | Horse/mule animal trailer loading gate | Industrial onward | Loads animals into vehicles without treating them as cargo props | Animal welfare / VEH |
| 26 | ⬜ Review → create if missing | Logistics and transport | Early town refuse collection handcart | Classical onward | Collects waste before motorized sanitation trucks | VEH-000006 modular reuse |
| 27 | ⬜ Review → create if missing | Logistics and transport | Livestock market pen and inspection gate | Agricultural onward | Allows welfare checks, animal trade and transport assignment | DOM / BLD review |
| 28 | ⬜ Review → create if missing | Logistics and transport | Roadside cart repair and recovery station | Classical onward | Restores stranded freight transport and maintains roads | BLD-000773 review |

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
| 1 | ⬜ Review → create only if genuinely missing | Governance and emergency resilience | Civic election and public assembly plaza | Classical onward | Supports public gatherings, political participation and civic events |
| 2 | ⬜ Review → create only if genuinely missing | Governance and emergency resilience | Disaster evacuation assembly point | Agricultural onward | Provides destination and capacity for flood, fire and earthquake evacuations |
| 3 | ⬜ Review → create only if genuinely missing | Governance and emergency resilience | Emergency food and water distribution depot | Agricultural onward | Distributes stored essentials during drought, siege and disasters |
| 4 | ⬜ Review → create only if genuinely missing | Governance and emergency resilience | Flood early-warning siren and gauge post | Industrial onward | Warns downstream settlements when water thresholds are exceeded |
| 5 | ⬜ Review → create only if genuinely missing | Governance and emergency resilience | Wildfire lookout and firebreak access gate | Agricultural onward | Detects fire and connects crews to forest firebreaks |
| 6 | ⬜ Review → create only if genuinely missing | Governance and emergency resilience | Earthquake-resistant emergency shelter exterior | Modern onward | Provides temporary shelter after structural damage |
| 7 | ⬜ Review → create only if genuinely missing | Governance and emergency resilience | Community public notice board | Agricultural onward | Communicates trade, laws, job openings and local events |
| 8 | ⬜ Review → create only if genuinely missing | Governance and emergency resilience | Cemetery and memorial ground module | Agricultural onward | Supports culturally appropriate burial, remembrance and land use |
| 9 | ⬜ Review → create only if genuinely missing | Trade and economic logistics | Open-air produce market stall module | Agricultural onward | Enables direct sale of farm output with distinct seller inventories |
| 10 | ⬜ Review → create only if genuinely missing | Trade and economic logistics | Livestock auction and inspection yard | Agricultural onward | Trades animals with welfare and health checks |
| 11 | ⬜ Review → create only if genuinely missing | Trade and economic logistics | Weighbridge and cargo inspection gate | Industrial onward | Verifies freight mass for taxes, capacity and safe routing |
| 12 | ⬜ Review → create only if genuinely missing | Trade and economic logistics | Bonded customs warehouse exterior | Early modern onward | Stores imported goods pending duties and inspections |
| 13 | ⬜ Review → create only if genuinely missing | Trade and economic logistics | Fishing harbor ice house | Industrial onward | Preserves catch between unloading and sale |
| 14 | ⬜ Review → create only if genuinely missing | Trade and economic logistics | Cold storage refrigerated truck | Modern onward | Moves perishable food and medicines while consuming fuel/power |
| 15 | ⬜ Review → create only if genuinely missing | Trade and economic logistics | Rural postal and courier sorting office | Early modern onward | Routes messages, packages and administrative notices |
| 16 | ⬜ Review → create only if genuinely missing | Trade and economic logistics | Construction equipment rental yard | Industrial onward | Lets builders share expensive tools and machines |
| 17 | ⬜ Review → create only if genuinely missing | Ecology and conservation | Wildlife migration corridor crossing | Modern onward | Preserves animal movement across transport routes |
| 18 | ⬜ Review → create only if genuinely missing | Ecology and conservation | Forest ranger patrol outpost | Industrial onward | Supports fire prevention, habitat protection and anti-poaching patrols |
| 19 | ⬜ Review → create only if genuinely missing | Ecology and conservation | Soil erosion monitoring plot | Modern onward | Measures land degradation after farming and logging |
| 20 | ⬜ Review → create only if genuinely missing | Ecology and conservation | Seed bank exterior facility | Modern onward | Preserves crop biodiversity and supports recovery after losses |
| 21 | ⬜ Review → create only if genuinely missing | Ecology and conservation | Pollinator nesting habitat module | Agricultural onward | Supports wild pollinators without inventing unlimited bee stocks |
| 22 | ⬜ Review → create only if genuinely missing | Ecology and conservation | Coastal mangrove restoration nursery | Modern onward | Restores coastal habitat and mitigates storm damage |
| 23 | ⬜ Review → create only if genuinely missing | Ecology and conservation | Fish ladder and river passage module | Industrial onward | Allows migrating fish to bypass water-control barriers |
| 24 | ⬜ Review → create only if genuinely missing | Ecology and conservation | Water-quality sampling station | Modern onward | Monitors contamination affecting people, farms and aquatic ecology |
| 25 | ⬜ Review → create only if genuinely missing | Technology and maintenance | Municipal road maintenance yard | Industrial onward | Stores materials and dispatches road repair crews |
| 26 | ⬜ Review → create only if genuinely missing | Technology and maintenance | Water pipe repair trench and valve access module | Industrial onward | Allows isolation and repair of damaged distribution lines |
| 27 | ⬜ Review → create only if genuinely missing | Technology and maintenance | Electric utility line repair truck | Modern onward | Restores power networks after storms and faults |
| 28 | ⬜ Review → create only if genuinely missing | Technology and maintenance | Telecom maintenance van | Digital onward | Repairs communication infrastructure and outages |
| 29 | ⬜ Review → create only if genuinely missing | Technology and maintenance | Public charging and device repair kiosk | Digital onward | Supports portable electronics and citizen access |
| 30 | ⬜ Review → create only if genuinely missing | Technology and maintenance | Industrial calibration and metrology laboratory exterior | Industrial onward | Improves reliability of machinery, measurement and quality control |
| 31 | ⬜ Review → create only if genuinely missing | Technology and maintenance | Automated warehouse robot charging depot | Digital onward | Supports automated freight handling with energy and repair demand |
| 32 | ⬜ Review → create only if genuinely missing | Technology and maintenance | Advanced disaster-resistant microgrid shelter | Advanced onward | Maintains essential services during major grid failures |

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
