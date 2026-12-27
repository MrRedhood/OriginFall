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
| 5 | ⬜ | Wetland reedbed habitat | Stone Age onward | Supports reeds, wildlife, water filtration and flood buffering |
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


## Food civilization expansion — 300 world dishes and complete farm-to-shop dependencies

**Planning status:** 300 **individually named food definitions**, retaining all 125 Indian foods and 175 foods from other regions, plus **180 supporting creation-review concepts** for crops/seeds, fields, mills/factories, machinery, livestock/barns and food retail. **These are not 500 mandatory unique 3D meshes**: each food needs a recipe/inventory definition and suitable icon or shared dish mesh; only distinctive visible food models should become separate Blender primaries. The same ingredient/field/machine/shop can serve many recipes. No asset is marked completed by this planning addition.

### 300 named foods — regional recipe and inventory catalog

| # | Region / cuisine | Dish / food definition | Production and game-system requirements |
|---:|---|---|---|
| 1 | North India | Chole bhature | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 2 | North India | Rajma chawal | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 3 | North India | Dal makhani | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 4 | North India | Butter chicken | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 5 | North India | Paneer butter masala | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 6 | North India | Palak paneer | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 7 | North India | Shahi paneer | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 8 | North India | Kadai paneer | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 9 | North India | Aloo paratha | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 10 | North India | Gobi paratha | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 11 | North India | Mooli paratha | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 12 | North India | Amritsari kulcha | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 13 | North India | Sarson ka saag | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 14 | North India | Makki di roti | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 15 | North India | Kadhi pakora | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 16 | North India | Jeera rice | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 17 | North India | Tandoori roti | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 18 | North India | Naan | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 19 | North India | Lachha paratha | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 20 | North India | Tandoori chicken | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 21 | North India | Chicken tikka | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 22 | North India | Seekh kebab | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 23 | North India | Baingan bharta | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 24 | North India | Aloo gobi | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 25 | North India | Gajar ka halwa | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 26 | South India | Masala dosa | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 27 | South India | Plain dosa | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 28 | South India | Rava dosa | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 29 | South India | Set dosa | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 30 | South India | Idli | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 31 | South India | Medu vada | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 32 | South India | Sambar | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 33 | South India | Rasam | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 34 | South India | Uttapam | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 35 | South India | Pongal | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 36 | South India | Ven pongal | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 37 | South India | Bisi bele bath | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 38 | South India | Lemon rice | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 39 | South India | Tamarind rice | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 40 | South India | Curd rice | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 41 | South India | Coconut rice | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 42 | South India | Upma | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 43 | South India | Puttu | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 44 | South India | Appam | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 45 | South India | Idiyappam | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 46 | South India | Kerala parotta | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 47 | South India | Avial | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 48 | South India | Thoran | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 49 | South India | Kootu | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 50 | South India | Payasam | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 51 | East India | Luchi | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 52 | East India | Alur dom | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 53 | East India | Shorshe ilish | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 54 | East India | Macher jhol | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 55 | East India | Chingri malai curry | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 56 | East India | Kosha mangsho | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 57 | East India | Shukto | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 58 | East India | Mochar ghonto | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 59 | East India | Begun bhaja | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 60 | East India | Panta bhat | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 61 | East India | Mishti doi | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 62 | East India | Rasgulla | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 63 | East India | Sandesh | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 64 | East India | Chhena poda | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 65 | East India | Dalma | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 66 | East India | Pakhala bhata | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 67 | East India | Santula | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 68 | East India | Ghugni | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 69 | East India | Muri ghonto | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 70 | East India | Cholar dal | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 71 | East India | Patishapta | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 72 | East India | Pithe | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 73 | East India | Radhaballabhi | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 74 | East India | Dhokar dalna | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 75 | East India | Kheer kadam | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 76 | West India | Dhokla | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 77 | West India | Khandvi | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 78 | West India | Thepla | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 79 | West India | Undhiyu | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 80 | West India | Fafda | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 81 | West India | Jalebi | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 82 | West India | Handvo | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 83 | West India | Gujarati kadhi | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 84 | West India | Dal dhokli | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 85 | West India | Sev tameta | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 86 | West India | Pav bhaji | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 87 | West India | Vada pav | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 88 | West India | Misal pav | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 89 | West India | Sabudana khichdi | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 90 | West India | Puran poli | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 91 | West India | Bharli vangi | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 92 | West India | Sol kadhi | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 93 | West India | Kothimbir vadi | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 94 | West India | Modak | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 95 | West India | Thalipeeth | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 96 | West India | Bajra rotla | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 97 | West India | Goan fish curry | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 98 | West India | Chicken xacuti | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 99 | West India | Vindaloo | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 100 | West India | Bebinca | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 101 | Central & Northeast India | Poha | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 102 | Central & Northeast India | Bhutte ka kees | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 103 | Central & Northeast India | Dal bafla | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 104 | Central & Northeast India | Bafla | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 105 | Central & Northeast India | Mawa bati | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 106 | Central & Northeast India | Indori sev | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 107 | Central & Northeast India | Khopra patties | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 108 | Central & Northeast India | Chakki ki shaak | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 109 | Central & Northeast India | Litti chokha | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 110 | Central & Northeast India | Sattu paratha | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 111 | Central & Northeast India | Thekua | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 112 | Central & Northeast India | Dhuskha | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 113 | Central & Northeast India | Pitha Assamese | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 114 | Central & Northeast India | Khar | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 115 | Central & Northeast India | Masor tenga | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 116 | Central & Northeast India | Aloo pitika | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 117 | Central & Northeast India | Bamboo shoot pickle | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 118 | Central & Northeast India | Smoked pork with bamboo shoot | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 119 | Central & Northeast India | Eromba | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 120 | Central & Northeast India | Singju | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 121 | Central & Northeast India | Jadoh | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 122 | Central & Northeast India | Tungrymbai | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 123 | Central & Northeast India | Northeastern momos | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 124 | Central & Northeast India | Northeastern thukpa | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 125 | Central & Northeast India | Sel roti | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 126 | Italy | Pizza margherita | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 127 | Italy | Pizza marinara | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 128 | Italy | Pizza quattro formaggi | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 129 | Italy | Pizza diavola | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 130 | Italy | Spaghetti carbonara | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 131 | Italy | Spaghetti bolognese | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 132 | Italy | Lasagna | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 133 | Italy | Pasta arrabbiata | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 134 | Italy | Pasta pesto | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 135 | Italy | Pasta alla norma | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 136 | Italy | Risotto alla milanese | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 137 | Italy | Risotto ai funghi | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 138 | Italy | Gnocchi | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 139 | Italy | Spinach ricotta ravioli | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 140 | Italy | Tortellini in brodo | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 141 | Italy | Focaccia | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 142 | Italy | Bruschetta | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 143 | Italy | Caprese salad | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 144 | Italy | Minestrone | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 145 | Italy | Osso buco | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 146 | Italy | Arancini | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 147 | Italy | Parmigiana di melanzane | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 148 | Italy | Tiramisu | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 149 | Italy | Panna cotta | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 150 | Italy | Gelato | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 151 | France | Baguette | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 152 | France | Croissant | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 153 | France | Pain au chocolat | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 154 | France | Quiche lorraine | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 155 | France | Ratatouille | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 156 | France | Bouillabaisse | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 157 | France | Coq au vin | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 158 | France | Boeuf bourguignon | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 159 | France | Cassoulet | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 160 | France | French onion soup | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 161 | France | Nicoise salad | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 162 | France | Steak frites | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 163 | France | Croque monsieur | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 164 | France | Croque madame | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 165 | France | Crepes | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 166 | France | Galette bretonne | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 167 | France | Souffle | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 168 | France | Gratin dauphinois | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 169 | France | Confit de canard | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 170 | France | Tarte tatin | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 171 | France | Macaron | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 172 | France | Eclair | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 173 | France | Madeleine | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 174 | France | Creme brulee | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 175 | France | Profiteroles | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 176 | Spain & Portugal | Paella valenciana | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 177 | Spain & Portugal | Seafood paella | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 178 | Spain & Portugal | Tortilla espanola | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 179 | Spain & Portugal | Patatas bravas | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 180 | Spain & Portugal | Gazpacho | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 181 | Spain & Portugal | Salmorejo | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 182 | Spain & Portugal | Croquetas | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 183 | Spain & Portugal | Churros con chocolate | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 184 | Spain & Portugal | Pan con tomate | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 185 | Spain & Portugal | Pulpo a la gallega | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 186 | Spain & Portugal | Fabada asturiana | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 187 | Spain & Portugal | Pisto manchego | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 188 | Spain & Portugal | Gambas al ajillo | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 189 | Spain & Portugal | Bacalao al pil pil | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 190 | Spain & Portugal | Empanada gallega | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 191 | Spain & Portugal | Arroz negro | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 192 | Spain & Portugal | Bacalao a bras | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 193 | Spain & Portugal | Caldo verde | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 194 | Spain & Portugal | Francesinha | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 195 | Spain & Portugal | Pastel de nata | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 196 | Spain & Portugal | Arroz de pato | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 197 | Spain & Portugal | Cataplana de marisco | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 198 | Spain & Portugal | Bifana | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 199 | Spain & Portugal | Piri piri chicken | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 200 | Spain & Portugal | Queijadas | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 201 | Britain & Northern Europe | Fish and chips | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 202 | Britain & Northern Europe | Shepherds pie | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 203 | Britain & Northern Europe | Cottage pie | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 204 | Britain & Northern Europe | Full English breakfast | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 205 | Britain & Northern Europe | Bangers and mash | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 206 | Britain & Northern Europe | Yorkshire pudding | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 207 | Britain & Northern Europe | Beef Wellington | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 208 | Britain & Northern Europe | Cornish pasty | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 209 | Britain & Northern Europe | Scotch egg | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 210 | Britain & Northern Europe | Toad in the hole | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 211 | Britain & Northern Europe | Sunday roast | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 212 | Britain & Northern Europe | British chicken tikka masala | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 213 | Britain & Northern Europe | Welsh rarebit | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 214 | Britain & Northern Europe | Irish stew | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 215 | Britain & Northern Europe | Colcannon | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 216 | Britain & Northern Europe | Irish soda bread | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 217 | Britain & Northern Europe | Haggis | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 218 | Britain & Northern Europe | Cullen skink | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 219 | Britain & Northern Europe | Smorrebrod | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 220 | Britain & Northern Europe | Swedish meatballs | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 221 | Britain & Northern Europe | Gravlax | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 222 | Britain & Northern Europe | Karelian pasty | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 223 | Britain & Northern Europe | Nordic rye bread | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 224 | Britain & Northern Europe | Nordic cinnamon bun | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 225 | Britain & Northern Europe | Apple crumble | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 226 | United States & Canada | Cheeseburger | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 227 | United States & Canada | Hamburger | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 228 | United States & Canada | Hot dog | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 229 | United States & Canada | Barbecue brisket | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 230 | United States & Canada | Pulled pork sandwich | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 231 | United States & Canada | Buffalo wings | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 232 | United States & Canada | Mac and cheese | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 233 | United States & Canada | Clam chowder | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 234 | United States & Canada | New England lobster roll | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 235 | United States & Canada | Cajun jambalaya | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 236 | United States & Canada | Gumbo | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 237 | United States & Canada | Shrimp and grits | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 238 | United States & Canada | Cornbread | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 239 | United States & Canada | Biscuits and gravy | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 240 | United States & Canada | Chicken fried steak | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 241 | United States & Canada | Maple syrup pancakes | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 242 | United States & Canada | Waffles | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 243 | United States & Canada | American apple pie | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 244 | United States & Canada | Pecan pie | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 245 | United States & Canada | Pumpkin pie | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 246 | United States & Canada | Poutine | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 247 | United States & Canada | Montreal smoked meat sandwich | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 248 | United States & Canada | Butter tart | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 249 | United States & Canada | Nanaimo bar | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 250 | United States & Canada | Tourtiere | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 251 | Mexico & Central America | Tacos al pastor | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 252 | Mexico & Central America | Tacos de carnitas | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 253 | Mexico & Central America | Tacos de barbacoa | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 254 | Mexico & Central America | Tacos de pescado | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 255 | Mexico & Central America | Quesadilla | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 256 | Mexico & Central America | Enchiladas verdes | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 257 | Mexico & Central America | Enchiladas rojas | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 258 | Mexico & Central America | Chilaquiles | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 259 | Mexico & Central America | Tamales | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 260 | Mexico & Central America | Pozole | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 261 | Mexico & Central America | Menudo | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 262 | Mexico & Central America | Mole poblano | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 263 | Mexico & Central America | Chiles rellenos | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 264 | Mexico & Central America | Elote | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 265 | Mexico & Central America | Esquites | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 266 | Mexico & Central America | Tostadas | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 267 | Mexico & Central America | Sopes | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 268 | Mexico & Central America | Gorditas | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 269 | Mexico & Central America | Huaraches | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 270 | Mexico & Central America | Cochinita pibil | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 271 | Mexico & Central America | Birria | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 272 | Mexico & Central America | Arroz rojo | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 273 | Mexico & Central America | Frijoles refritos | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 274 | Mexico & Central America | Pupusas | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 275 | Mexico & Central America | Gallo pinto | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 276 | South America & Africa | Feijoada | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 277 | South America & Africa | Pao de queijo | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 278 | South America & Africa | Moqueca | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 279 | South America & Africa | Coxinha | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 280 | South America & Africa | Acaraje | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 281 | South America & Africa | Brigadeiro | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 282 | South America & Africa | Argentine asado | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 283 | South America & Africa | Argentine empanadas | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 284 | South America & Africa | Chimichurri steak | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 285 | South America & Africa | Locro | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 286 | South America & Africa | Peruvian ceviche | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 287 | South America & Africa | Lomo saltado | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 288 | South America & Africa | Aji de gallina | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 289 | South America & Africa | Arepas | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 290 | South America & Africa | Bandeja paisa | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 291 | South America & Africa | Jollof rice | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 292 | South America & Africa | Egusi soup | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 293 | South America & Africa | Fufu | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 294 | South America & Africa | Suya | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 295 | South America & Africa | Injera | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 296 | South America & Africa | Doro wat | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 297 | South America & Africa | Shiro wat | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 298 | South America & Africa | Chicken tagine | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 299 | South America & Africa | Moroccan couscous | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |
| 300 | South America & Africa | Bobotie | Recipe ingredients, culture/era availability, cooking fuel/equipment, labor, nutrition, storage/spoilage, sale at suitable food shop |

### Supporting creation-review queue — crops, seeds, farms, factories, machinery, barns and shops

**180 named supporting concepts**; check `completed assets.md` and existing creation queues before any new model. Seed/harvest items may be inventory data, field visuals may be procedural, and machines/buildings may reuse existing completed families. **Not a verified count of missing unique meshes.**

| # | Category | Candidate | Function and dependency | Status |
|---:|---|---|---|---|
| 1 | Crops and seed stocks | Sugarcane seed-sett planting material | Planting stock and resource definition; suitable biome, seasons, yield and seed renewal | ⬜ Check existing → create only if missing |
| 2 | Crops and seed stocks | Sugarcane field crop | Planting stock and resource definition; suitable biome, seasons, yield and seed renewal | ⬜ Check existing → create only if missing |
| 3 | Crops and seed stocks | Sugarcane nursery and setts storage | Planting stock and resource definition; suitable biome, seasons, yield and seed renewal | ⬜ Check existing → create only if missing |
| 4 | Crops and seed stocks | Rice paddy seed stock | Planting stock and resource definition; suitable biome, seasons, yield and seed renewal | ⬜ Check existing → create only if missing |
| 5 | Crops and seed stocks | Wheat seed stock | Planting stock and resource definition; suitable biome, seasons, yield and seed renewal | ⬜ Check existing → create only if missing |
| 6 | Crops and seed stocks | Maize seed stock | Planting stock and resource definition; suitable biome, seasons, yield and seed renewal | ⬜ Check existing → create only if missing |
| 7 | Crops and seed stocks | Millet seed stock | Planting stock and resource definition; suitable biome, seasons, yield and seed renewal | ⬜ Check existing → create only if missing |
| 8 | Crops and seed stocks | Sorghum seed stock | Planting stock and resource definition; suitable biome, seasons, yield and seed renewal | ⬜ Check existing → create only if missing |
| 9 | Crops and seed stocks | Chickpea seed stock | Planting stock and resource definition; suitable biome, seasons, yield and seed renewal | ⬜ Check existing → create only if missing |
| 10 | Crops and seed stocks | Lentil seed stock | Planting stock and resource definition; suitable biome, seasons, yield and seed renewal | ⬜ Check existing → create only if missing |
| 11 | Crops and seed stocks | Soybean seed stock | Planting stock and resource definition; suitable biome, seasons, yield and seed renewal | ⬜ Check existing → create only if missing |
| 12 | Crops and seed stocks | Mustard seed stock | Planting stock and resource definition; suitable biome, seasons, yield and seed renewal | ⬜ Check existing → create only if missing |
| 13 | Crops and seed stocks | Sesame seed stock | Planting stock and resource definition; suitable biome, seasons, yield and seed renewal | ⬜ Check existing → create only if missing |
| 14 | Crops and seed stocks | Groundnut seed stock | Planting stock and resource definition; suitable biome, seasons, yield and seed renewal | ⬜ Check existing → create only if missing |
| 15 | Crops and seed stocks | Sunflower seed stock | Planting stock and resource definition; suitable biome, seasons, yield and seed renewal | ⬜ Check existing → create only if missing |
| 16 | Crops and seed stocks | Potato seed tubers | Planting stock and resource definition; suitable biome, seasons, yield and seed renewal | ⬜ Check existing → create only if missing |
| 17 | Crops and seed stocks | Sweet potato slips | Planting stock and resource definition; suitable biome, seasons, yield and seed renewal | ⬜ Check existing → create only if missing |
| 18 | Crops and seed stocks | Onion seed stock | Planting stock and resource definition; suitable biome, seasons, yield and seed renewal | ⬜ Check existing → create only if missing |
| 19 | Crops and seed stocks | Garlic cloves planting stock | Planting stock and resource definition; suitable biome, seasons, yield and seed renewal | ⬜ Check existing → create only if missing |
| 20 | Crops and seed stocks | Tomato seed stock | Planting stock and resource definition; suitable biome, seasons, yield and seed renewal | ⬜ Check existing → create only if missing |
| 21 | Crops and seed stocks | Chili pepper seed stock | Planting stock and resource definition; suitable biome, seasons, yield and seed renewal | ⬜ Check existing → create only if missing |
| 22 | Crops and seed stocks | Eggplant seed stock | Planting stock and resource definition; suitable biome, seasons, yield and seed renewal | ⬜ Check existing → create only if missing |
| 23 | Crops and seed stocks | Okra seed stock | Planting stock and resource definition; suitable biome, seasons, yield and seed renewal | ⬜ Check existing → create only if missing |
| 24 | Crops and seed stocks | Cabbage seed stock | Planting stock and resource definition; suitable biome, seasons, yield and seed renewal | ⬜ Check existing → create only if missing |
| 25 | Crops and seed stocks | Cauliflower seed stock | Planting stock and resource definition; suitable biome, seasons, yield and seed renewal | ⬜ Check existing → create only if missing |
| 26 | Crops and seed stocks | Carrot seed stock | Planting stock and resource definition; suitable biome, seasons, yield and seed renewal | ⬜ Check existing → create only if missing |
| 27 | Crops and seed stocks | Spinach seed stock | Planting stock and resource definition; suitable biome, seasons, yield and seed renewal | ⬜ Check existing → create only if missing |
| 28 | Crops and seed stocks | Coriander seed stock | Planting stock and resource definition; suitable biome, seasons, yield and seed renewal | ⬜ Check existing → create only if missing |
| 29 | Crops and seed stocks | Cumin seed stock | Planting stock and resource definition; suitable biome, seasons, yield and seed renewal | ⬜ Check existing → create only if missing |
| 30 | Crops and seed stocks | Turmeric rhizome stock | Planting stock and resource definition; suitable biome, seasons, yield and seed renewal | ⬜ Check existing → create only if missing |
| 31 | Crops and seed stocks | Ginger rhizome stock | Planting stock and resource definition; suitable biome, seasons, yield and seed renewal | ⬜ Check existing → create only if missing |
| 32 | Crops and seed stocks | Banana planting suckers | Planting stock and resource definition; suitable biome, seasons, yield and seed renewal | ⬜ Check existing → create only if missing |
| 33 | Crops and seed stocks | Coconut seedlings | Planting stock and resource definition; suitable biome, seasons, yield and seed renewal | ⬜ Check existing → create only if missing |
| 34 | Crops and seed stocks | Mango saplings | Planting stock and resource definition; suitable biome, seasons, yield and seed renewal | ⬜ Check existing → create only if missing |
| 35 | Crops and seed stocks | Tea planting stock | Planting stock and resource definition; suitable biome, seasons, yield and seed renewal | ⬜ Check existing → create only if missing |
| 36 | Crops and seed stocks | Coffee seedlings | Planting stock and resource definition; suitable biome, seasons, yield and seed renewal | ⬜ Check existing → create only if missing |
| 37 | Crops and seed stocks | Cocoa seedlings | Planting stock and resource definition; suitable biome, seasons, yield and seed renewal | ⬜ Check existing → create only if missing |
| 38 | Crops and seed stocks | Olive seedlings | Planting stock and resource definition; suitable biome, seasons, yield and seed renewal | ⬜ Check existing → create only if missing |
| 39 | Crops and seed stocks | Grape cuttings | Planting stock and resource definition; suitable biome, seasons, yield and seed renewal | ⬜ Check existing → create only if missing |
| 40 | Crops and seed stocks | Sugar beet seed stock | Planting stock and resource definition; suitable biome, seasons, yield and seed renewal | ⬜ Check existing → create only if missing |
| 41 | Farm plots and field facilities | Sugarcane irrigated field module | Grows suitable crops; soil, irrigation, fertility, tools, workers and transport | ⬜ Check existing → create only if missing |
| 42 | Farm plots and field facilities | Rice paddy field module | Grows suitable crops; soil, irrigation, fertility, tools, workers and transport | ⬜ Check existing → create only if missing |
| 43 | Farm plots and field facilities | Wheat dryland field module | Grows suitable crops; soil, irrigation, fertility, tools, workers and transport | ⬜ Check existing → create only if missing |
| 44 | Farm plots and field facilities | Maize row-crop field module | Grows suitable crops; soil, irrigation, fertility, tools, workers and transport | ⬜ Check existing → create only if missing |
| 45 | Farm plots and field facilities | Millet and sorghum dryland field module | Grows suitable crops; soil, irrigation, fertility, tools, workers and transport | ⬜ Check existing → create only if missing |
| 46 | Farm plots and field facilities | Pulse and legume rotation field | Grows suitable crops; soil, irrigation, fertility, tools, workers and transport | ⬜ Check existing → create only if missing |
| 47 | Farm plots and field facilities | Mustard and oilseed field | Grows suitable crops; soil, irrigation, fertility, tools, workers and transport | ⬜ Check existing → create only if missing |
| 48 | Farm plots and field facilities | Vegetable market-garden beds | Grows suitable crops; soil, irrigation, fertility, tools, workers and transport | ⬜ Check existing → create only if missing |
| 49 | Farm plots and field facilities | Potato ridge field | Grows suitable crops; soil, irrigation, fertility, tools, workers and transport | ⬜ Check existing → create only if missing |
| 50 | Farm plots and field facilities | Onion and garlic field | Grows suitable crops; soil, irrigation, fertility, tools, workers and transport | ⬜ Check existing → create only if missing |
| 51 | Farm plots and field facilities | Spice and herb nursery | Grows suitable crops; soil, irrigation, fertility, tools, workers and transport | ⬜ Check existing → create only if missing |
| 52 | Farm plots and field facilities | Banana plantation module | Grows suitable crops; soil, irrigation, fertility, tools, workers and transport | ⬜ Check existing → create only if missing |
| 53 | Farm plots and field facilities | Coconut grove module | Grows suitable crops; soil, irrigation, fertility, tools, workers and transport | ⬜ Check existing → create only if missing |
| 54 | Farm plots and field facilities | Mango orchard module | Grows suitable crops; soil, irrigation, fertility, tools, workers and transport | ⬜ Check existing → create only if missing |
| 55 | Farm plots and field facilities | Tea estate field module | Grows suitable crops; soil, irrigation, fertility, tools, workers and transport | ⬜ Check existing → create only if missing |
| 56 | Farm plots and field facilities | Coffee plantation module | Grows suitable crops; soil, irrigation, fertility, tools, workers and transport | ⬜ Check existing → create only if missing |
| 57 | Farm plots and field facilities | Cocoa plantation module | Grows suitable crops; soil, irrigation, fertility, tools, workers and transport | ⬜ Check existing → create only if missing |
| 58 | Farm plots and field facilities | Olive grove module | Grows suitable crops; soil, irrigation, fertility, tools, workers and transport | ⬜ Check existing → create only if missing |
| 59 | Farm plots and field facilities | Grape vineyard module | Grows suitable crops; soil, irrigation, fertility, tools, workers and transport | ⬜ Check existing → create only if missing |
| 60 | Farm plots and field facilities | Sugar beet field module | Grows suitable crops; soil, irrigation, fertility, tools, workers and transport | ⬜ Check existing → create only if missing |
| 61 | Farm plots and field facilities | Farm seed storage and treatment shed | Grows suitable crops; soil, irrigation, fertility, tools, workers and transport | ⬜ Check existing → create only if missing |
| 62 | Farm plots and field facilities | Field irrigation pump and pipe | Grows suitable crops; soil, irrigation, fertility, tools, workers and transport | ⬜ Check existing → create only if missing |
| 63 | Farm plots and field facilities | Drip irrigation manifold | Grows suitable crops; soil, irrigation, fertility, tools, workers and transport | ⬜ Check existing → create only if missing |
| 64 | Farm plots and field facilities | Farm compost and manure mixing yard | Grows suitable crops; soil, irrigation, fertility, tools, workers and transport | ⬜ Check existing → create only if missing |
| 65 | Farm plots and field facilities | Protected vegetable polytunnel | Grows suitable crops; soil, irrigation, fertility, tools, workers and transport | ⬜ Check existing → create only if missing |
| 66 | Food processing and factories | Sugarcane crushing roller mill | Converts crop/animal inputs into edible products or ingredients; power, water, labor, packaging and waste | ⬜ Check existing → create only if missing |
| 67 | Food processing and factories | Jaggery boiling and moulding workshop | Converts crop/animal inputs into edible products or ingredients; power, water, labor, packaging and waste | ⬜ Check existing → create only if missing |
| 68 | Food processing and factories | Sugar mill factory exterior | Converts crop/animal inputs into edible products or ingredients; power, water, labor, packaging and waste | ⬜ Check existing → create only if missing |
| 69 | Food processing and factories | Sugar refinery exterior | Converts crop/animal inputs into edible products or ingredients; power, water, labor, packaging and waste | ⬜ Check existing → create only if missing |
| 70 | Food processing and factories | Molasses storage tank | Converts crop/animal inputs into edible products or ingredients; power, water, labor, packaging and waste | ⬜ Check existing → create only if missing |
| 71 | Food processing and factories | Sugarcane bagasse fuel and power plant | Converts crop/animal inputs into edible products or ingredients; power, water, labor, packaging and waste | ⬜ Check existing → create only if missing |
| 72 | Food processing and factories | Ethanol distillery exterior | Converts crop/animal inputs into edible products or ingredients; power, water, labor, packaging and waste | ⬜ Check existing → create only if missing |
| 73 | Food processing and factories | Sugarcane residue composting yard | Converts crop/animal inputs into edible products or ingredients; power, water, labor, packaging and waste | ⬜ Check existing → create only if missing |
| 74 | Food processing and factories | Rice hulling and polishing mill | Converts crop/animal inputs into edible products or ingredients; power, water, labor, packaging and waste | ⬜ Check existing → create only if missing |
| 75 | Food processing and factories | Wheat flour roller mill | Converts crop/animal inputs into edible products or ingredients; power, water, labor, packaging and waste | ⬜ Check existing → create only if missing |
| 76 | Food processing and factories | Corn milling and grits plant | Converts crop/animal inputs into edible products or ingredients; power, water, labor, packaging and waste | ⬜ Check existing → create only if missing |
| 77 | Food processing and factories | Pulse cleaning and dal mill | Converts crop/animal inputs into edible products or ingredients; power, water, labor, packaging and waste | ⬜ Check existing → create only if missing |
| 78 | Food processing and factories | Oilseed crushing and edible oil mill | Converts crop/animal inputs into edible products or ingredients; power, water, labor, packaging and waste | ⬜ Check existing → create only if missing |
| 79 | Food processing and factories | Spice grinding and packing workshop | Converts crop/animal inputs into edible products or ingredients; power, water, labor, packaging and waste | ⬜ Check existing → create only if missing |
| 80 | Food processing and factories | Fruit juice extraction and bottling plant | Converts crop/animal inputs into edible products or ingredients; power, water, labor, packaging and waste | ⬜ Check existing → create only if missing |
| 81 | Food processing and factories | Fruit jam and preserves workshop | Converts crop/animal inputs into edible products or ingredients; power, water, labor, packaging and waste | ⬜ Check existing → create only if missing |
| 82 | Food processing and factories | Vegetable dehydration plant | Converts crop/animal inputs into edible products or ingredients; power, water, labor, packaging and waste | ⬜ Check existing → create only if missing |
| 83 | Food processing and factories | Potato chips processing factory | Converts crop/animal inputs into edible products or ingredients; power, water, labor, packaging and waste | ⬜ Check existing → create only if missing |
| 84 | Food processing and factories | Bread bakery and dough mixing line | Converts crop/animal inputs into edible products or ingredients; power, water, labor, packaging and waste | ⬜ Check existing → create only if missing |
| 85 | Food processing and factories | Noodle and pasta processing factory | Converts crop/animal inputs into edible products or ingredients; power, water, labor, packaging and waste | ⬜ Check existing → create only if missing |
| 86 | Food processing and factories | Dairy pasteurization and bottling plant | Converts crop/animal inputs into edible products or ingredients; power, water, labor, packaging and waste | ⬜ Check existing → create only if missing |
| 87 | Food processing and factories | Cheese and yogurt production house | Converts crop/animal inputs into edible products or ingredients; power, water, labor, packaging and waste | ⬜ Check existing → create only if missing |
| 88 | Food processing and factories | Meat cold processing and packing plant | Converts crop/animal inputs into edible products or ingredients; power, water, labor, packaging and waste | ⬜ Check existing → create only if missing |
| 89 | Food processing and factories | Fish cleaning and freezing plant | Converts crop/animal inputs into edible products or ingredients; power, water, labor, packaging and waste | ⬜ Check existing → create only if missing |
| 90 | Food processing and factories | Tea leaf drying and grading factory | Converts crop/animal inputs into edible products or ingredients; power, water, labor, packaging and waste | ⬜ Check existing → create only if missing |
| 91 | Food processing and factories | Coffee roasting and grinding plant | Converts crop/animal inputs into edible products or ingredients; power, water, labor, packaging and waste | ⬜ Check existing → create only if missing |
| 92 | Food processing and factories | Cocoa bean roasting and chocolate factory | Converts crop/animal inputs into edible products or ingredients; power, water, labor, packaging and waste | ⬜ Check existing → create only if missing |
| 93 | Food processing and factories | Fermentation and pickle production house | Converts crop/animal inputs into edible products or ingredients; power, water, labor, packaging and waste | ⬜ Check existing → create only if missing |
| 94 | Food processing and factories | Food quality testing laboratory exterior | Converts crop/animal inputs into edible products or ingredients; power, water, labor, packaging and waste | ⬜ Check existing → create only if missing |
| 95 | Food processing and factories | Food packaging and labelling factory | Converts crop/animal inputs into edible products or ingredients; power, water, labor, packaging and waste | ⬜ Check existing → create only if missing |
| 96 | Food shops and food service | Indian thali restaurant exterior | Stocks, prepares or sells foods with recipes, inventory, staffing and deliveries | ⬜ Check existing → create only if missing |
| 97 | Food shops and food service | South Indian tiffin shop | Stocks, prepares or sells foods with recipes, inventory, staffing and deliveries | ⬜ Check existing → create only if missing |
| 98 | Food shops and food service | Street chaat stall | Stocks, prepares or sells foods with recipes, inventory, staffing and deliveries | ⬜ Check existing → create only if missing |
| 99 | Food shops and food service | Dosa and idli stall | Stocks, prepares or sells foods with recipes, inventory, staffing and deliveries | ⬜ Check existing → create only if missing |
| 100 | Food shops and food service | Samosa and kachori shop | Stocks, prepares or sells foods with recipes, inventory, staffing and deliveries | ⬜ Check existing → create only if missing |
| 101 | Food shops and food service | Biryani kitchen and takeaway | Stocks, prepares or sells foods with recipes, inventory, staffing and deliveries | ⬜ Check existing → create only if missing |
| 102 | Food shops and food service | Sweet and mithai shop | Stocks, prepares or sells foods with recipes, inventory, staffing and deliveries | ⬜ Check existing → create only if missing |
| 103 | Food shops and food service | Tea and chai stall | Stocks, prepares or sells foods with recipes, inventory, staffing and deliveries | ⬜ Check existing → create only if missing |
| 104 | Food shops and food service | Fresh sugarcane juice stall | Stocks, prepares or sells foods with recipes, inventory, staffing and deliveries | ⬜ Check existing → create only if missing |
| 105 | Food shops and food service | Fruit and vegetable greengrocer | Stocks, prepares or sells foods with recipes, inventory, staffing and deliveries | ⬜ Check existing → create only if missing |
| 106 | Food shops and food service | Rice and grain merchant shop | Stocks, prepares or sells foods with recipes, inventory, staffing and deliveries | ⬜ Check existing → create only if missing |
| 107 | Food shops and food service | Spice and dry goods shop | Stocks, prepares or sells foods with recipes, inventory, staffing and deliveries | ⬜ Check existing → create only if missing |
| 108 | Food shops and food service | Butcher and meat retailer | Stocks, prepares or sells foods with recipes, inventory, staffing and deliveries | ⬜ Check existing → create only if missing |
| 109 | Food shops and food service | Fish and seafood retailer | Stocks, prepares or sells foods with recipes, inventory, staffing and deliveries | ⬜ Check existing → create only if missing |
| 110 | Food shops and food service | Bakery and pastry shop | Stocks, prepares or sells foods with recipes, inventory, staffing and deliveries | ⬜ Check existing → create only if missing |
| 111 | Food shops and food service | Dairy and milk booth | Stocks, prepares or sells foods with recipes, inventory, staffing and deliveries | ⬜ Check existing → create only if missing |
| 112 | Food shops and food service | Ice cream shop | Stocks, prepares or sells foods with recipes, inventory, staffing and deliveries | ⬜ Check existing → create only if missing |
| 113 | Food shops and food service | Noodle and ramen shop | Stocks, prepares or sells foods with recipes, inventory, staffing and deliveries | ⬜ Check existing → create only if missing |
| 114 | Food shops and food service | Sushi takeaway | Stocks, prepares or sells foods with recipes, inventory, staffing and deliveries | ⬜ Check existing → create only if missing |
| 115 | Food shops and food service | Pizza and pasta restaurant | Stocks, prepares or sells foods with recipes, inventory, staffing and deliveries | ⬜ Check existing → create only if missing |
| 116 | Food shops and food service | Chinese dim sum shop | Stocks, prepares or sells foods with recipes, inventory, staffing and deliveries | ⬜ Check existing → create only if missing |
| 117 | Food shops and food service | Kebab and shawarma shop | Stocks, prepares or sells foods with recipes, inventory, staffing and deliveries | ⬜ Check existing → create only if missing |
| 118 | Food shops and food service | Mexican taco stand | Stocks, prepares or sells foods with recipes, inventory, staffing and deliveries | ⬜ Check existing → create only if missing |
| 119 | Food shops and food service | African and regional food restaurant | Stocks, prepares or sells foods with recipes, inventory, staffing and deliveries | ⬜ Check existing → create only if missing |
| 120 | Food shops and food service | Modern supermarket food department | Stocks, prepares or sells foods with recipes, inventory, staffing and deliveries | ⬜ Check existing → create only if missing |
| 121 | Food shops and food service | Wholesale food distribution market | Stocks, prepares or sells foods with recipes, inventory, staffing and deliveries | ⬜ Check existing → create only if missing |
| 122 | Food shops and food service | Food truck mobile kitchen | Stocks, prepares or sells foods with recipes, inventory, staffing and deliveries | ⬜ Check existing → create only if missing |
| 123 | Food shops and food service | Community canteen exterior | Stocks, prepares or sells foods with recipes, inventory, staffing and deliveries | ⬜ Check existing → create only if missing |
| 124 | Food shops and food service | Cold-chain grocery pickup depot | Stocks, prepares or sells foods with recipes, inventory, staffing and deliveries | ⬜ Check existing → create only if missing |
| 125 | Food shops and food service | Seed and farm-supply shop | Stocks, prepares or sells foods with recipes, inventory, staffing and deliveries | ⬜ Check existing → create only if missing |
| 126 | Farm and processing machinery | Hand sickle and harvest knife | Performs planting, harvesting, irrigation, transport or processing work with maintenance and technology unlock | ⬜ Check existing → create only if missing |
| 127 | Farm and processing machinery | Hoe and hand cultivator | Performs planting, harvesting, irrigation, transport or processing work with maintenance and technology unlock | ⬜ Check existing → create only if missing |
| 128 | Farm and processing machinery | Seed dibbler and planting stick | Performs planting, harvesting, irrigation, transport or processing work with maintenance and technology unlock | ⬜ Check existing → create only if missing |
| 129 | Farm and processing machinery | Manual seed drill | Performs planting, harvesting, irrigation, transport or processing work with maintenance and technology unlock | ⬜ Check existing → create only if missing |
| 130 | Farm and processing machinery | Animal-drawn plough beam | Performs planting, harvesting, irrigation, transport or processing work with maintenance and technology unlock | ⬜ Check existing → create only if missing |
| 131 | Farm and processing machinery | Animal-drawn seed drill | Performs planting, harvesting, irrigation, transport or processing work with maintenance and technology unlock | ⬜ Check existing → create only if missing |
| 132 | Farm and processing machinery | Animal-drawn crop cart coupling | Performs planting, harvesting, irrigation, transport or processing work with maintenance and technology unlock | ⬜ Check existing → create only if missing |
| 133 | Farm and processing machinery | Hand-pushed produce trolley | Performs planting, harvesting, irrigation, transport or processing work with maintenance and technology unlock | ⬜ Check existing → create only if missing |
| 134 | Farm and processing machinery | Ox-drawn crop wagon loading attachment | Performs planting, harvesting, irrigation, transport or processing work with maintenance and technology unlock | ⬜ Check existing → create only if missing |
| 135 | Farm and processing machinery | Horse-drawn field freight hitch | Performs planting, harvesting, irrigation, transport or processing work with maintenance and technology unlock | ⬜ Check existing → create only if missing |
| 136 | Farm and processing machinery | Mechanical sugarcane planter | Performs planting, harvesting, irrigation, transport or processing work with maintenance and technology unlock | ⬜ Check existing → create only if missing |
| 137 | Farm and processing machinery | Sugarcane harvester | Performs planting, harvesting, irrigation, transport or processing work with maintenance and technology unlock | ⬜ Check existing → create only if missing |
| 138 | Farm and processing machinery | Sugarcane loader and cane trailer | Performs planting, harvesting, irrigation, transport or processing work with maintenance and technology unlock | ⬜ Check existing → create only if missing |
| 139 | Farm and processing machinery | Tractor with agricultural hitch | Performs planting, harvesting, irrigation, transport or processing work with maintenance and technology unlock | ⬜ Check existing → create only if missing |
| 140 | Farm and processing machinery | Tractor seed drill attachment | Performs planting, harvesting, irrigation, transport or processing work with maintenance and technology unlock | ⬜ Check existing → create only if missing |
| 141 | Farm and processing machinery | Combine harvester | Performs planting, harvesting, irrigation, transport or processing work with maintenance and technology unlock | ⬜ Check existing → create only if missing |
| 142 | Farm and processing machinery | Rice transplanter | Performs planting, harvesting, irrigation, transport or processing work with maintenance and technology unlock | ⬜ Check existing → create only if missing |
| 143 | Farm and processing machinery | Rice threshing machine | Performs planting, harvesting, irrigation, transport or processing work with maintenance and technology unlock | ⬜ Check existing → create only if missing |
| 144 | Farm and processing machinery | Grain winnower and separator | Performs planting, harvesting, irrigation, transport or processing work with maintenance and technology unlock | ⬜ Check existing → create only if missing |
| 145 | Farm and processing machinery | Grain moisture meter | Performs planting, harvesting, irrigation, transport or processing work with maintenance and technology unlock | ⬜ Check existing → create only if missing |
| 146 | Farm and processing machinery | Mechanical grain dryer | Performs planting, harvesting, irrigation, transport or processing work with maintenance and technology unlock | ⬜ Check existing → create only if missing |
| 147 | Farm and processing machinery | Vegetable washing and grading line | Performs planting, harvesting, irrigation, transport or processing work with maintenance and technology unlock | ⬜ Check existing → create only if missing |
| 148 | Farm and processing machinery | Potato harvester | Performs planting, harvesting, irrigation, transport or processing work with maintenance and technology unlock | ⬜ Check existing → create only if missing |
| 149 | Farm and processing machinery | Bale press and hay baler | Performs planting, harvesting, irrigation, transport or processing work with maintenance and technology unlock | ⬜ Check existing → create only if missing |
| 150 | Farm and processing machinery | Irrigation diesel/electric pump | Performs planting, harvesting, irrigation, transport or processing work with maintenance and technology unlock | ⬜ Check existing → create only if missing |
| 151 | Farm and processing machinery | Solar irrigation pump | Performs planting, harvesting, irrigation, transport or processing work with maintenance and technology unlock | ⬜ Check existing → create only if missing |
| 152 | Farm and processing machinery | Farm sprayer and safety kit | Performs planting, harvesting, irrigation, transport or processing work with maintenance and technology unlock | ⬜ Check existing → create only if missing |
| 153 | Farm and processing machinery | Cold-storage refrigeration unit | Performs planting, harvesting, irrigation, transport or processing work with maintenance and technology unlock | ⬜ Check existing → create only if missing |
| 154 | Farm and processing machinery | Food-grade conveyor and sorting belt | Performs planting, harvesting, irrigation, transport or processing work with maintenance and technology unlock | ⬜ Check existing → create only if missing |
| 155 | Farm and processing machinery | Food delivery refrigerated van | Performs planting, harvesting, irrigation, transport or processing work with maintenance and technology unlock | ⬜ Check existing → create only if missing |
| 156 | Livestock and barn support | Cattle barn with feed lane | Houses or handles animals with food, water, space, health and welfare requirements | ⬜ Check existing → create only if missing |
| 157 | Livestock and barn support | Draft ox resting shelter | Houses or handles animals with food, water, space, health and welfare requirements | ⬜ Check existing → create only if missing |
| 158 | Livestock and barn support | Horse stable and tack storage | Houses or handles animals with food, water, space, health and welfare requirements | ⬜ Check existing → create only if missing |
| 159 | Livestock and barn support | Donkey and mule stable | Houses or handles animals with food, water, space, health and welfare requirements | ⬜ Check existing → create only if missing |
| 160 | Livestock and barn support | Goat shed and climbing enrichment | Houses or handles animals with food, water, space, health and welfare requirements | ⬜ Check existing → create only if missing |
| 161 | Livestock and barn support | Sheep barn and shearing pen | Houses or handles animals with food, water, space, health and welfare requirements | ⬜ Check existing → create only if missing |
| 162 | Livestock and barn support | Pig shelter and farrowing pen | Houses or handles animals with food, water, space, health and welfare requirements | ⬜ Check existing → create only if missing |
| 163 | Livestock and barn support | Poultry coop with nesting boxes | Houses or handles animals with food, water, space, health and welfare requirements | ⬜ Check existing → create only if missing |
| 164 | Livestock and barn support | Duck shelter and pond access | Houses or handles animals with food, water, space, health and welfare requirements | ⬜ Check existing → create only if missing |
| 165 | Livestock and barn support | Goose shelter and grazing enclosure | Houses or handles animals with food, water, space, health and welfare requirements | ⬜ Check existing → create only if missing |
| 166 | Livestock and barn support | Buffalo shade and bathing pond | Houses or handles animals with food, water, space, health and welfare requirements | ⬜ Check existing → create only if missing |
| 167 | Livestock and barn support | Camel shelter and desert watering yard | Houses or handles animals with food, water, space, health and welfare requirements | ⬜ Check existing → create only if missing |
| 168 | Livestock and barn support | Calf rearing pen | Houses or handles animals with food, water, space, health and welfare requirements | ⬜ Check existing → create only if missing |
| 169 | Livestock and barn support | Animal quarantine and isolation pen | Houses or handles animals with food, water, space, health and welfare requirements | ⬜ Check existing → create only if missing |
| 170 | Livestock and barn support | Veterinary medicine storage exterior | Houses or handles animals with food, water, space, health and welfare requirements | ⬜ Check existing → create only if missing |
| 171 | Livestock and barn support | Milking parlour equipment | Houses or handles animals with food, water, space, health and welfare requirements | ⬜ Check existing → create only if missing |
| 172 | Livestock and barn support | Milk cooling tank and collection point | Houses or handles animals with food, water, space, health and welfare requirements | ⬜ Check existing → create only if missing |
| 173 | Livestock and barn support | Animal fodder silo and mixing station | Houses or handles animals with food, water, space, health and welfare requirements | ⬜ Check existing → create only if missing |
| 174 | Livestock and barn support | Hay storage barn | Houses or handles animals with food, water, space, health and welfare requirements | ⬜ Check existing → create only if missing |
| 175 | Livestock and barn support | Animal manure composting pit | Houses or handles animals with food, water, space, health and welfare requirements | ⬜ Check existing → create only if missing |
| 176 | Livestock and barn support | Mobile livestock transport ramp | Houses or handles animals with food, water, space, health and welfare requirements | ⬜ Check existing → create only if missing |
| 177 | Livestock and barn support | Livestock watering trough extension | Houses or handles animals with food, water, space, health and welfare requirements | ⬜ Check existing → create only if missing |
| 178 | Livestock and barn support | Animal identification and handling gate | Houses or handles animals with food, water, space, health and welfare requirements | ⬜ Check existing → create only if missing |
| 179 | Livestock and barn support | Poultry egg collection and grading equipment | Houses or handles animals with food, water, space, health and welfare requirements | ⬜ Check existing → create only if missing |
| 180 | Livestock and barn support | Apiary honey extraction room exterior | Houses or handles animals with food, water, space, health and welfare requirements | ⬜ Check existing → create only if missing |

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
| 1 | ⬜ Review/create | Aetherhorn grazer | Temperate uplands | Draft hauling and wool-like insulation fiber | Grass and mineral salt | Low | Domestication, pasture, yoke, shearer |
| 2 | ⬜ Review/create | Mossback terrapin | Wetland | Slow freight and reed seed dispersal | Aquatic plants | Low | Wetland husbandry and conservation |
| 3 | ⬜ Review/create | Embercrest fowl | Volcanic scrub | Heat-resistant eggs and insect control | Seeds and insects | Low | Coop and safe volcanic-range husbandry |
| 4 | ⬜ Review/create | Glimmerfin shoal | Cave rivers | Bioluminescent fishery and water-quality indicator | Algae and microfauna | Low | Fish hatchery and protected spawning |
| 5 | ⬜ Review/create | Thundermane elk | Storm plains | Migratory ecosystem keystone and rare shed antler craft | Grasses and browse | Medium | Wildlife corridor and ranger monitoring |
| 6 | ⬜ Review/create | Silkwing moth | Cloud forest | Silk thread and nocturnal pollination | Host leaves and nectar | Low | Silkworm-like rearing and forest habitat |
| 7 | ⬜ Review/create | Stonehoof bison | Rocky steppe | Heavy draft power and soil disturbance | Grasses | Medium | Reinforced yoke and open grazing |
| 8 | ⬜ Review/create | Frostwhisker hare | Tundra | Cold-adapted fur and predator-prey ecology | Lichen and shoots | Low | Ethical breeding or wildlife reserve |
| 9 | ⬜ Review/create | Lanternback beetle | Marsh | Low-intensity bio-light reagent and detritus recycling | Rotting vegetation | Low | Controlled insect rearing |
| 10 | ⬜ Review/create | Sunsail lizard | Desert | Pest control and thermal adaptation research | Insects | Low | Dry terrarium and ecology study |
| 11 | ⬜ Review/create | Rootsnout boar | Deep forest | Truffle discovery and soil turnover | Roots and fungi | Medium | Tracking and non-destructive foraging |
| 12 | ⬜ Review/create | Cloudstep antelope | High plateau | Fast courier mount where domesticated | Alpine grasses | Medium | Selective breeding and veterinary care |
| 13 | ⬜ Review/create | Tidehorn crustacean | Coast | Shell composite feedstock and coastal food chain | Detritus and algae | Medium | Sustainable aquaculture |
| 14 | ⬜ Review/create | Ironhide pangolin | Savanna | Termite regulation and protective shed scale craft | Termites | Low | Protected habitat; no forced harvesting |
| 15 | ⬜ Review/create | Nectarcrest drake | Tropical river | Seed dispersal and ceremonial plumage from natural molt | Fruit and aquatic insects | Low | Conservation breeding |
| 16 | ⬜ Review/create | Ashburrow mole | Volcanic soils | Aerates soil and reveals mineral seams | Invertebrates | Low | Survey monitoring; not a mining machine |
| 17 | ⬜ Review/create | Crystalhorn ibex | Mountain | Mineral-rich shed horns for artisan crafts | Shrubs and grasses | Medium | Cliff habitat and ranger care |
| 18 | ⬜ Review/create | Dunewalker strider | Arid dunes | Light caravan freight and desert scouting | Hardy desert plants | Medium | Saddle, harness and water logistics |
| 19 | ⬜ Review/create | Reefglide ray | Coral shelf | Reef biodiversity and environmental warning | Plankton and shellfish | Medium | Marine protected area |
| 20 | ⬜ Review/create | Barkshield tortoise | Old forest | Seed distribution and slow terrain rehabilitation | Fruit and foliage | Low | Habitat corridors |
| 21 | ⬜ Review/create | Echoowl | Night forest | Rodent control and acoustic surveying | Small rodents | Low | Perch habitat and acoustic monitoring |
| 22 | ⬜ Review/create | Mistmane yak | Cold mountains | Pack transport and high-altitude milk/fiber | Alpine grasses | Medium | Mountain stables and dairy |
| 23 | ⬜ Review/create | Sparkspine salamander | Cave springs | Electrochemical research catalyst secretion | Aquatic invertebrates | Low | Non-harmful secretion collection |
| 24 | ⬜ Review/create | Bloomtail fox | Flowering woodland | Seed dispersal and ecosystem indicator | Fruit and small prey | Low | Protected wildlife management |

### Fictional metals and minerals — material chains

| # | Status | Material | Geological source | Practical use | Environment | Processing chain |
|---:|---|---|---|---|---|---|
| 1 | ⬜ Review/create | Aetherite | Skyfall impactite | Light structural alloy additive | Rare impact crater | Aetherite ore → purifier → alloy foundry |
| 2 | ⬜ Review/create | Ferracite | Magnetic basalt seams | High-efficiency magnetic bearings | Iron-rich mountains | Ferracite seam → magnetic separator → rotor forge |
| 3 | ⬜ Review/create | Lumicopper | Copper sulfide caverns | Low-power luminous signaling conductor | Subterranean | Lumicopper ore → refining → beacon wire |
| 4 | ⬜ Review/create | Cryosteel ore | Polar iron deposits | Cold-toughened steel and refrigeration frames | Polar mountains | Cryosteel ore → furnace → quench line |
| 5 | ⬜ Review/create | Verdantite | Ancient forest geodes | Slow-release soil mineral conditioner | Deep forests | Verdantite geode → mill → fertilizer blend |
| 6 | ⬜ Review/create | Stormsilver | Thunderplain placer veins | Surge-resistant conductive contacts | Storm plains | Stormsilver ore → electrolytic refinery → contacts |
| 7 | ⬜ Review/create | Duskium | Volcanic shadow glass ore | Heat-shield coating and furnace liners | Volcanic | Duskium ore → ceramic smelter → coating |
| 8 | ⬜ Review/create | Tidelith | Coastal mineral nodules | Corrosion-resistant hull fittings | Coastal shelves | Tidelith nodules → desalination wash → casting |
| 9 | ⬜ Review/create | Gravemica | Deep cave layered crystal | Vibration-damping composite | Deep caves | Gravemica → cleaver → damping laminate |
| 10 | ⬜ Review/create | Solarium crystal | Sun-baked salt flats | Solar thermal concentrator components | Hot deserts | Solarium crystal → optical grinder → concentrator |
| 11 | ⬜ Review/create | Mistquartz | Cloud forest quartz | Humidity-sensing ceramic | Cloud forests | Mistquartz → cut → sensor ceramic |
| 12 | ⬜ Review/create | Embernickel | Lava tube ore | High-temperature machine parts | Volcanic | Embernickel → furnace → heat-treat |
| 13 | ⬜ Review/create | Frostopal | Glacial geode | Passive cooling panel filler | Glaciers | Frostopal → cutter → cold panel |
| 14 | ⬜ Review/create | Rootgold | Biogenic gold-like nodules | Decorative conductive plating | Ancient forests | Rootgold nodule → recovery → plating |
| 15 | ⬜ Review/create | Echozinc | Resonant karst ore | Acoustic sensors and musical instruments | Karst caves | Echozinc → refinery → resonator |
| 16 | ⬜ Review/create | Bastionium | High-pressure deep ore | Armor and bridge reinforcement | Deep mountain | Bastionium → pressure smelter → structural forge |
| 17 | ⬜ Review/create | Fluxstone | Geothermal mineral | Industrial heat-transfer ceramic | Geothermal fields | Fluxstone → kiln → heat exchanger |
| 18 | ⬜ Review/create | Starshard titanium | Meteoric titanium analog | Light aerospace framing | Impact sites | Starshard → extraction → titanium alloy |
| 19 | ⬜ Review/create | Glowphosphate | Bioluminescent phosphate mineral | Non-toxic phosphor lamps | Cave deposits | Glowphosphate → separator → phosphor mill |
| 20 | ⬜ Review/create | Morrowite | Rare metamorphic ore | Durable medical tool alloy | Metamorphic ranges | Morrowite → purification → sterile alloy forge |

### Fictional machinery — functional equipment

| # | Status | Machine | Function | Inputs | Era | Constraint |
|---:|---|---|---|---|---|---|
| 1 | ⬜ Review/create | Aetherite gravity-balanced crane | Lifts heavy construction pieces with reduced power draw | Aetherite, steel, electricity | Industrial / advanced | Requires maintenance and stable foundations |
| 2 | ⬜ Review/create | Ferracite magnetic ore sorter | Separates iron-rich ores from waste | Ferracite, motors, electricity | Industrial | Tailings and calibration |
| 3 | ⬜ Review/create | Lumicopper signal loom | Produces luminous conductor and beacon lines | Lumicopper, insulation, electricity | Electrical | Wire breaks and repair |
| 4 | ⬜ Review/create | Cryosteel cold-forging press | Forms cold-resistant machine frames | Cryosteel, hydraulic fluid, electricity | Advanced industrial | Heat treatment and cooling |
| 5 | ⬜ Review/create | Verdantite nutrient blender | Makes controlled-release soil amendments | Verdantite, compost, water | Agricultural industrial | Soil toxicity if overdosed |
| 6 | ⬜ Review/create | Stormsilver surge shield assembler | Manufactures grid protection modules | Stormsilver, copper, ceramics | Electrical | Wear and storm faults |
| 7 | ⬜ Review/create | Duskium thermal coating furnace | Applies heat-resistant coatings | Duskium, fuel, binders | Industrial | Exhaust filtering |
| 8 | ⬜ Review/create | Tidelith corrosion-proof ship forge | Makes saltwater-safe fittings | Tidelith, power, water | Maritime industrial | Saltwater washing |
| 9 | ⬜ Review/create | Gravemica vibration laminator | Builds low-vibration machine mounts | Gravemica, resin, power | Industrial | Delamination checks |
| 10 | ⬜ Review/create | Solarium concentrator mill | Shapes solar heat-focusing components | Solarium crystal, abrasives, power | Solar industrial | Fragile optical alignment |
| 11 | ⬜ Review/create | Mistquartz humidity sensor printer | Makes agricultural humidity probes | Mistquartz, electronics, power | Digital | Calibration and replacement |
| 12 | ⬜ Review/create | Embernickel heat exchanger forge | Builds high-temperature piping | Embernickel, power, coolant | Industrial | Thermal fatigue |
| 13 | ⬜ Review/create | Frostopal cooling panel press | Produces low-energy cold storage panels | Frostopal, casing, power | Advanced | Finite cooling capacity |
| 14 | ⬜ Review/create | Rootgold electroplating station | Plates corrosion-resistant connectors | Rootgold, electrolyte, power | Electrical | Chemical waste treatment |
| 15 | ⬜ Review/create | Echozinc resonance lathe | Produces acoustic survey transducers | Echozinc, power, tooling | Industrial | Noise and vibration |
| 16 | ⬜ Review/create | Bastionium structural rolling mill | Makes reinforced beams and plates | Bastionium, heat, power | Advanced industrial | High energy cost |
| 17 | ⬜ Review/create | Fluxstone geothermal heat loop | Transfers heat to industry and settlements | Fluxstone, pumps, water | Industrial | Scaling and leaks |
| 18 | ⬜ Review/create | Starshard alloy vacuum furnace | Processes rare aerospace-grade alloy | Starshard titanium, power, inert gas | Advanced | High precision and rare inputs |
| 19 | ⬜ Review/create | Glowphosphate lamp coater | Manufactures safe low-power signal lights | Glowphosphate, glass, power | Electrical | Lamp replacement |
| 20 | ⬜ Review/create | Morrowite surgical alloy workshop | Manufactures durable medical tools | Morrowite, power, sterile workspace | Advanced medicine | Sterilization and inspection |

### Fictional tools and equipment — player and NPC work

| # | Status | Tool | Work action | Materials | Gameplay skill |
|---:|---|---|---|---|---|
| 1 | ⬜ Review/create | Aetherite survey hammer | Tests impactite seams and structural resonance | Aetherite tip, wooden/metal handle | Surveying |
| 2 | ⬜ Review/create | Ferracite compass | Detects magnetic ore seams | Ferracite, copper | Prospecting |
| 3 | ⬜ Review/create | Lumicopper cave lantern | Low-power cave illumination | Lumicopper, battery | Exploration |
| 4 | ⬜ Review/create | Cryosteel ice pick | Cold-resistant alpine mining | Cryosteel, grip | Mountain mining |
| 5 | ⬜ Review/create | Verdantite soil test kit | Tests mineral amendment suitability | Verdantite reference sample, reagents | Agriculture |
| 6 | ⬜ Review/create | Stormsilver insulated line tester | Checks electrical surge protection | Stormsilver contacts, battery | Grid maintenance |
| 7 | ⬜ Review/create | Duskium furnace tongs | Handles high-temperature components | Duskium coated steel | Metallurgy |
| 8 | ⬜ Review/create | Tidelith marine wrench | Resists corrosion in ship repairs | Tidelith alloy | Marine repair |
| 9 | ⬜ Review/create | Gravemica damping mallet | Reduces vibration during fine assembly | Gravemica laminate, handle | Precision assembly |
| 10 | ⬜ Review/create | Solarium lens alignment gauge | Aligns solar thermal arrays | Solarium crystal, frame | Solar energy |
| 11 | ⬜ Review/create | Mistquartz moisture probe | Measures soil and air humidity | Mistquartz sensor, electronics | Farming |
| 12 | ⬜ Review/create | Embernickel welding clamp | Holds hot metal components | Embernickel | Industrial repair |
| 13 | ⬜ Review/create | Frostopal cold-chain thermometer | Monitors temperature-sensitive freight | Frostopal sensor, electronics | Food and medicine |
| 14 | ⬜ Review/create | Rootgold plating brush | Applies conductive surface coating | Rootgold, conductive brush | Electronics |
| 15 | ⬜ Review/create | Echozinc acoustic probe | Finds cracks and cave voids | Echozinc transducer, power | Mining safety |
| 16 | ⬜ Review/create | Bastionium rivet driver | Assembles reinforced structures | Bastionium tip, power | Construction |
| 17 | ⬜ Review/create | Fluxstone thermal inspection wand | Measures geothermal piping losses | Fluxstone ceramic, electronics | Energy maintenance |
| 18 | ⬜ Review/create | Starshard precision cutter | Cuts aerospace alloy sheet | Starshard edge, power | Advanced manufacturing |
| 19 | ⬜ Review/create | Glowphosphate rescue beacon | Marks safe routes in darkness | Glowphosphate, casing | Emergency response |
| 20 | ⬜ Review/create | Morrowite sterile scalpel | Durable surgical cutting tool | Morrowite alloy | Healthcare |

### Fictional support structures — extraction and husbandry

| # | Status | Structure | Purpose | Supports |
|---:|---|---|---|---|
| 1 | ⬜ Review/create | Aetherite impact quarry and assay outpost | Extracts and grades impactite | Aetherite |
| 2 | ⬜ Review/create | Ferracite magnetic mountain mine | Mines magnetic seam deposits | Ferracite |
| 3 | ⬜ Review/create | Lumicopper cave mining camp | Extracts conductive cave ore | Lumicopper |
| 4 | ⬜ Review/create | Cryosteel polar mine and shelter | Supports safe cold-region mining | Cryosteel ore |
| 5 | ⬜ Review/create | Verdantite forest mineral nursery | Recovers soil mineral without forest destruction | Verdantite |
| 6 | ⬜ Review/create | Stormsilver stormplain mining station | Mines safely under storm conditions | Stormsilver |
| 7 | ⬜ Review/create | Duskium volcanic mining platform | Mines hot ash ore with safety controls | Duskium |
| 8 | ⬜ Review/create | Tidelith coastal nodule dock | Collects nodules under marine limits | Tidelith |
| 9 | ⬜ Review/create | Gravemica cavern extraction chamber | Extracts layered dampening mineral | Gravemica |
| 10 | ⬜ Review/create | Solarium salt-flat crystal farm | Grows/collects solar optical crystals | Solarium crystal |
| 11 | ⬜ Review/create | Fictional draft-animal care and breeding barn | Supports fictional draft species with welfare and food | Aetherhorn / Stonehoof / Dunewalker |
| 12 | ⬜ Review/create | Fictional aquatic species conservation hatchery | Breeds native aquatic species without overharvest | Glimmerfin / Reefglide |
| 13 | ⬜ Review/create | Fictional silkwing moth rearing house | Produces silk and supports moth lifecycle | Silkwing |
| 14 | ⬜ Review/create | Fictional luminous beetle habitat enclosure | Sustainably gathers glow reagents | Lanternback |
| 15 | ⬜ Review/create | Fictional highland herd shelter | Houses cold/altitude livestock | Mistmane / Crystalhorn |
| 16 | ⬜ Review/create | Fictional veterinary and ecology research station | Studies new species, health and habitat | Multiple species |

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
| 1 | ⬜ Check completed mesh/ID; create only if missing | Fibres and raw material stocks | Silkworm cocoon batch | Sericulture output for silk reeling |
| 2 | ⬜ Check completed mesh/ID; create only if missing | Fibres and raw material stocks | Mulberry leaf fodder | Silkworm feed resource |
| 3 | ⬜ Check completed mesh/ID; create only if missing | Fibres and raw material stocks | Raw reeled silk filament | Fine thread and textile input |
| 4 | ⬜ Check completed mesh/ID; create only if missing | Fibres and raw material stocks | Tussar wild silk cocoon batch | Regional non-mulberry silk input |
| 5 | ⬜ Check completed mesh/ID; create only if missing | Fibres and raw material stocks | Eri silk cocoon batch | Spun silk textile input |
| 6 | ⬜ Check completed mesh/ID; create only if missing | Fibres and raw material stocks | Muga silk cocoon batch | Specialty silk textile input |
| 7 | ⬜ Check completed mesh/ID; create only if missing | Fibres and raw material stocks | Cotton lint bale | Spinning and medical cotton input |
| 8 | ⬜ Check completed mesh/ID; create only if missing | Fibres and raw material stocks | Cottonseed byproduct | Seed oil and animal feed processing |
| 9 | ⬜ Check completed mesh/ID; create only if missing | Fibres and raw material stocks | Flax bast fibre bundle | Linen spinning |
| 10 | ⬜ Check completed mesh/ID; create only if missing | Fibres and raw material stocks | Jute bast fibre bundle | Sacks, rope and geotextiles |
| 11 | ⬜ Check completed mesh/ID; create only if missing | Fibres and raw material stocks | Hemp bast fibre bundle | Rope, fabric and composites |
| 12 | ⬜ Check completed mesh/ID; create only if missing | Fibres and raw material stocks | Ramie fibre bundle | Fine plant fibre textiles |
| 13 | ⬜ Check completed mesh/ID; create only if missing | Fibres and raw material stocks | Nettle bast fibre bundle | Wild fibre textiles |
| 14 | ⬜ Check completed mesh/ID; create only if missing | Fibres and raw material stocks | Coir fibre bale | Mats, rope and erosion control |
| 15 | ⬜ Check completed mesh/ID; create only if missing | Fibres and raw material stocks | Sisal leaf fibre bale | Twine and durable rope |
| 16 | ⬜ Check completed mesh/ID; create only if missing | Fibres and raw material stocks | Abaca fibre bundle | Marine rope and specialty paper |
| 17 | ⬜ Check completed mesh/ID; create only if missing | Fibres and raw material stocks | Kapok seed fibre | Stuffing and insulation |
| 18 | ⬜ Check completed mesh/ID; create only if missing | Fibres and raw material stocks | Banana pseudostem fibre | Cordage and craft textiles |
| 19 | ⬜ Check completed mesh/ID; create only if missing | Fibres and raw material stocks | Pineapple leaf fibre | Specialty woven fabric |
| 20 | ⬜ Check completed mesh/ID; create only if missing | Fibres and raw material stocks | Wool fleece batch | Spun yarn and insulation |
| 21 | ⬜ Check completed mesh/ID; create only if missing | Fibres and raw material stocks | Cashmere undercoat fibre | Fine warm clothing |
| 22 | ⬜ Check completed mesh/ID; create only if missing | Fibres and raw material stocks | Mohair fleece | Specialty yarn |
| 23 | ⬜ Check completed mesh/ID; create only if missing | Fibres and raw material stocks | Alpaca fleece | Warm textiles |
| 24 | ⬜ Check completed mesh/ID; create only if missing | Fibres and raw material stocks | Yak down fibre | Mountain insulation garments |
| 25 | ⬜ Check completed mesh/ID; create only if missing | Fibres and raw material stocks | Synthetic polyester staple | Modern textile feedstock |
| 26 | ⬜ Check completed mesh/ID; create only if missing | Fibres and raw material stocks | Nylon filament spool | Modern rope and garments |
| 27 | ⬜ Check completed mesh/ID; create only if missing | Fibres and raw material stocks | Aramid technical fibre | High-strength protective fabrics |
| 28 | ⬜ Check completed mesh/ID; create only if missing | Fibres and raw material stocks | Recycled textile fibre bale | Circular yarn and insulation |
| 29 | ⬜ Check completed mesh/ID; create only if missing | Fibre crops and animal habitats | Mulberry plantation field | Feeds silk moth larvae |
| 30 | ⬜ Check completed mesh/ID; create only if missing | Fibre crops and animal habitats | Tussar host tree grove | Wild silk habitat and forestry |
| 31 | ⬜ Check completed mesh/ID; create only if missing | Fibre crops and animal habitats | Eri castor host plantation | Eri silkworm feed |
| 32 | ⬜ Check completed mesh/ID; create only if missing | Fibre crops and animal habitats | Muga host tree grove | Muga silk production habitat |
| 33 | ⬜ Check completed mesh/ID; create only if missing | Fibre crops and animal habitats | Cotton crop field module | Cotton harvest |
| 34 | ⬜ Check completed mesh/ID; create only if missing | Fibre crops and animal habitats | Flax fibre field module | Flax harvest |
| 35 | ⬜ Check completed mesh/ID; create only if missing | Fibre crops and animal habitats | Jute waterlogged field module | Jute harvest |
| 36 | ⬜ Check completed mesh/ID; create only if missing | Fibre crops and animal habitats | Industrial hemp fibre field module | Hemp harvest under applicable world rules |
| 37 | ⬜ Check completed mesh/ID; create only if missing | Fibre crops and animal habitats | Ramie cultivation plot | Ramie fibre harvest |
| 38 | ⬜ Check completed mesh/ID; create only if missing | Fibre crops and animal habitats | Nettle fibre cultivation plot | Nettle fibre harvest |
| 39 | ⬜ Check completed mesh/ID; create only if missing | Fibre crops and animal habitats | Coconut coir collection yard | Collects coconut husks |
| 40 | ⬜ Check completed mesh/ID; create only if missing | Fibre crops and animal habitats | Sisal plantation module | Sisal harvest |
| 41 | ⬜ Check completed mesh/ID; create only if missing | Fibre crops and animal habitats | Abaca plantation module | Abaca harvest |
| 42 | ⬜ Check completed mesh/ID; create only if missing | Fibre crops and animal habitats | Banana fibre plantation | Banana food and fibre outputs |
| 43 | ⬜ Check completed mesh/ID; create only if missing | Fibre crops and animal habitats | Pineapple fibre plantation | Pineapple food and leaf fibre |
| 44 | ⬜ Check completed mesh/ID; create only if missing | Fibre crops and animal habitats | Sheep shearing paddock | Wool collection with animal welfare |
| 45 | ⬜ Check completed mesh/ID; create only if missing | Fibre crops and animal habitats | Cashmere goat husbandry pen | Collects seasonal undercoat |
| 46 | ⬜ Check completed mesh/ID; create only if missing | Fibre crops and animal habitats | Angora goat husbandry pen | Mohair collection |
| 47 | ⬜ Check completed mesh/ID; create only if missing | Fibre crops and animal habitats | Alpaca husbandry paddock | Alpaca fibre collection |
| 48 | ⬜ Check completed mesh/ID; create only if missing | Fibre crops and animal habitats | Silkworm breeding and cocoon rearing house | Cocoon production with feed and disease management |
| 49 | ⬜ Check completed mesh/ID; create only if missing | Processing machinery and tools | Silk cocoon sorting tray | Grades cocoons before processing |
| 50 | ⬜ Check completed mesh/ID; create only if missing | Processing machinery and tools | Silk reeling basin and reel | Unwinds silk filament |
| 51 | ⬜ Check completed mesh/ID; create only if missing | Processing machinery and tools | Silk degumming and washing line | Removes sericin from silk |
| 52 | ⬜ Check completed mesh/ID; create only if missing | Processing machinery and tools | Wild silk hand-spinning spindle | Processes non-reeled silk |
| 53 | ⬜ Check completed mesh/ID; create only if missing | Processing machinery and tools | Mulberry leaf chopping tool | Prepares silkworm feed |
| 54 | ⬜ Check completed mesh/ID; create only if missing | Processing machinery and tools | Silkworm rearing rack and tray | Maintains silkworm life stages |
| 55 | ⬜ Check completed mesh/ID; create only if missing | Processing machinery and tools | Handloom shuttle and reed set | Handwoven textile production |
| 56 | ⬜ Check completed mesh/ID; create only if missing | Processing machinery and tools | Foot-powered treadle loom | Early mechanized weaving |
| 57 | ⬜ Check completed mesh/ID; create only if missing | Processing machinery and tools | Spinning wheel and bobbin set | Yarn production |
| 58 | ⬜ Check completed mesh/ID; create only if missing | Processing machinery and tools | Mechanical fibre carding machine | Aligns wool and staple fibre |
| 59 | ⬜ Check completed mesh/ID; create only if missing | Processing machinery and tools | Textile combing machine | Fine fibre alignment |
| 60 | ⬜ Check completed mesh/ID; create only if missing | Processing machinery and tools | Cotton gin roller machine | Separates cotton seed and lint |
| 61 | ⬜ Check completed mesh/ID; create only if missing | Processing machinery and tools | Jute fibre stripping tool | Separates retted bast fibre |
| 62 | ⬜ Check completed mesh/ID; create only if missing | Processing machinery and tools | Coir decorticator | Separates husk fibre |
| 63 | ⬜ Check completed mesh/ID; create only if missing | Processing machinery and tools | Sisal leaf decorticator | Extracts leaf fibre |
| 64 | ⬜ Check completed mesh/ID; create only if missing | Processing machinery and tools | Fibre retting tank module | Biological fibre separation |
| 65 | ⬜ Check completed mesh/ID; create only if missing | Processing machinery and tools | Yarn winding and warping frame | Prepares loom yarn |
| 66 | ⬜ Check completed mesh/ID; create only if missing | Processing machinery and tools | Industrial power loom machine | Large-scale fabric weaving |
| 67 | ⬜ Check completed mesh/ID; create only if missing | Processing machinery and tools | Circular knitting machine | Produces knitted fabrics |
| 68 | ⬜ Check completed mesh/ID; create only if missing | Processing machinery and tools | Textile dye dosing and mixing unit | Controlled fabric coloration |
| 69 | ⬜ Check completed mesh/ID; create only if missing | Processing machinery and tools | Fabric printing roller machine | Prints repeat fabric patterns |
| 70 | ⬜ Check completed mesh/ID; create only if missing | Processing machinery and tools | Fabric cutting table and cutter | Garment manufacturing |
| 71 | ⬜ Check completed mesh/ID; create only if missing | Processing machinery and tools | Industrial sewing machine | Assembles garments |
| 72 | ⬜ Check completed mesh/ID; create only if missing | Processing machinery and tools | Rope twisting and braiding machine | Makes cordage |
| 73 | ⬜ Check completed mesh/ID; create only if missing | Processing machinery and tools | Textile tensile testing rig | Quality control for cloth and rope |
| 74 | ⬜ Check completed mesh/ID; create only if missing | Textile products and markets | Silk saree product display | Luxury clothing and trade |
| 75 | ⬜ Check completed mesh/ID; create only if missing | Textile products and markets | Silk scarf and shawl inventory | Apparel and gifting |
| 76 | ⬜ Check completed mesh/ID; create only if missing | Textile products and markets | Cotton garment bundle | Everyday clothing stock |
| 77 | ⬜ Check completed mesh/ID; create only if missing | Textile products and markets | Linen fabric roll | Lightweight textile input |
| 78 | ⬜ Check completed mesh/ID; create only if missing | Textile products and markets | Wool blanket bundle | Cold climate shelter |
| 79 | ⬜ Check completed mesh/ID; create only if missing | Textile products and markets | Jute sack bundle | Grain and commodity packaging |
| 80 | ⬜ Check completed mesh/ID; create only if missing | Textile products and markets | Coir floor mat | Household use |
| 81 | ⬜ Check completed mesh/ID; create only if missing | Textile products and markets | Sisal rope coil | Transport and construction |
| 82 | ⬜ Check completed mesh/ID; create only if missing | Textile products and markets | Canvas tent fabric roll | Shelters and caravans |
| 83 | ⬜ Check completed mesh/ID; create only if missing | Textile products and markets | Sailcloth fabric roll | Watercraft rigging |
| 84 | ⬜ Check completed mesh/ID; create only if missing | Textile products and markets | Medical gauze roll | Healthcare consumable |
| 85 | ⬜ Check completed mesh/ID; create only if missing | Textile products and markets | Protective aramid vest textile panel | Advanced safety gear |
| 86 | ⬜ Check completed mesh/ID; create only if missing | Textile products and markets | Geotextile erosion-control roll | Road and embankment engineering |
| 87 | ⬜ Check completed mesh/ID; create only if missing | Textile products and markets | Silk and fabric merchant stall | Sells textile materials |
| 88 | ⬜ Check completed mesh/ID; create only if missing | Textile products and markets | Tailor and garment shop | Fits and sells clothing |
| 89 | ⬜ Check completed mesh/ID; create only if missing | Textile products and markets | Rope and net supply shop | Fishing, ships and transport |
| 90 | ⬜ Check completed mesh/ID; create only if missing | Textile products and markets | Carpet and rug workshop storefront | Home furnishing trade |
| 91 | ⬜ Check completed mesh/ID; create only if missing | Textile products and markets | Textile wholesale warehouse | Bulk storage and shipping |
| 92 | ⬜ Check completed mesh/ID; create only if missing | Textile products and markets | Clothing repair and mending kiosk | Repairs used garments |
| 93 | ⬜ Check completed mesh/ID; create only if missing | Textile products and markets | Textile recycling collection point | Collects used fabric for reuse |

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
| 1 | ⬜ Check existing and earlier queue → create only if missing | Bird species and life stages | Domestic chicken — adult hen | Egg laying, brooding, meat, pest control |
| 2 | ⬜ Check existing and earlier queue → create only if missing | Bird species and life stages | Domestic chicken — rooster | Breeding and flock social behavior |
| 3 | ⬜ Check existing and earlier queue → create only if missing | Bird species and life stages | Domestic chicken — chick | Hatching and juvenile growth |
| 4 | ⬜ Check existing and earlier queue → create only if missing | Bird species and life stages | Domestic turkey — adult hen | Eggs, breeding and meat |
| 5 | ⬜ Check existing and earlier queue → create only if missing | Bird species and life stages | Domestic turkey — adult tom | Breeding display and meat |
| 6 | ⬜ Check existing and earlier queue → create only if missing | Bird species and life stages | Domestic turkey — poult | Turkey juvenile growth |
| 7 | ⬜ Check existing and earlier queue → create only if missing | Bird species and life stages | Domestic duck — female | Eggs, meat and aquatic pest control |
| 8 | ⬜ Check existing and earlier queue → create only if missing | Bird species and life stages | Domestic duck — drake | Breeding and aquatic foraging |
| 9 | ⬜ Check existing and earlier queue → create only if missing | Bird species and life stages | Domestic duck — duckling | Juvenile duck lifecycle |
| 10 | ⬜ Check existing and earlier queue → create only if missing | Bird species and life stages | Domestic goose — female | Eggs, grazing and flock alert |
| 11 | ⬜ Check existing and earlier queue → create only if missing | Bird species and life stages | Domestic goose — gander | Breeding and flock defense |
| 12 | ⬜ Check existing and earlier queue → create only if missing | Bird species and life stages | Domestic goose — gosling | Goose juvenile lifecycle |
| 13 | ⬜ Check existing and earlier queue → create only if missing | Bird species and life stages | Domestic quail — adult | Small-space egg and meat production |
| 14 | ⬜ Check existing and earlier queue → create only if missing | Bird species and life stages | Domestic quail — chick | Quail juvenile lifecycle |
| 15 | ⬜ Check existing and earlier queue → create only if missing | Bird species and life stages | Domestic guinea fowl — adult | Tick/insect control, eggs and meat |
| 16 | ⬜ Check existing and earlier queue → create only if missing | Bird species and life stages | Domestic guinea fowl — keet | Guinea fowl juvenile lifecycle |
| 17 | ⬜ Check existing and earlier queue → create only if missing | Bird species and life stages | Domestic pigeon — adult | Messaging where trained, manure and breeding |
| 18 | ⬜ Check existing and earlier queue → create only if missing | Bird species and life stages | Domestic pigeon — squab | Pigeon juvenile lifecycle |
| 19 | ⬜ Check existing and earlier queue → create only if missing | Bird species and life stages | Domestic peafowl — peahen | Breeding and ornamental ecology |
| 20 | ⬜ Check existing and earlier queue → create only if missing | Bird species and life stages | Domestic peafowl — peacock | Courtship display and ornamental ecology |
| 21 | ⬜ Check existing and earlier queue → create only if missing | Bird species and life stages | Domestic ostrich — adult | Large bird farming, eggs and feathers |
| 22 | ⬜ Check existing and earlier queue → create only if missing | Bird species and life stages | Domestic emu — adult | Large bird farming and husbandry |
| 23 | ⬜ Check existing and earlier queue → create only if missing | Bird species and life stages | Domestic Muscovy duck — adult | Waterfowl farming and insect control |
| 24 | ⬜ Check existing and earlier queue → create only if missing | Bird species and life stages | Domestic bantam chicken — adult | Small breed egg production and ornamental breeding |
| 25 | ⬜ Check existing and earlier queue → create only if missing | Poultry inputs, products and materials | Fertile chicken egg | Incubation input |
| 26 | ⬜ Check existing and earlier queue → create only if missing | Poultry inputs, products and materials | Table chicken egg | Household and shop food |
| 27 | ⬜ Check existing and earlier queue → create only if missing | Poultry inputs, products and materials | Duck egg | Cooking and preservation |
| 28 | ⬜ Check existing and earlier queue → create only if missing | Poultry inputs, products and materials | Goose egg | Cooking and preservation |
| 29 | ⬜ Check existing and earlier queue → create only if missing | Poultry inputs, products and materials | Turkey egg | Breeding and food |
| 30 | ⬜ Check existing and earlier queue → create only if missing | Poultry inputs, products and materials | Quail egg | Small egg food and market |
| 31 | ⬜ Check existing and earlier queue → create only if missing | Poultry inputs, products and materials | Ostrich egg | Large specialty food and craft shell |
| 32 | ⬜ Check existing and earlier queue → create only if missing | Poultry inputs, products and materials | Hatching egg tray | Transport and incubator feed |
| 33 | ⬜ Check existing and earlier queue → create only if missing | Poultry inputs, products and materials | Day-old chick crate | Safe hatchery transport |
| 34 | ⬜ Check existing and earlier queue → create only if missing | Poultry inputs, products and materials | Chicken feed grain mix | Poultry nutrition |
| 35 | ⬜ Check existing and earlier queue → create only if missing | Poultry inputs, products and materials | Turkey starter feed | Turkey juvenile nutrition |
| 36 | ⬜ Check existing and earlier queue → create only if missing | Poultry inputs, products and materials | Waterfowl feed pellet | Duck and goose nutrition |
| 37 | ⬜ Check existing and earlier queue → create only if missing | Poultry inputs, products and materials | Calcium oyster-shell grit | Eggshell health |
| 38 | ⬜ Check existing and earlier queue → create only if missing | Poultry inputs, products and materials | Poultry bedding straw | Hygiene and compost |
| 39 | ⬜ Check existing and earlier queue → create only if missing | Poultry inputs, products and materials | Chicken meat carcass product | Butcher and kitchen ingredient |
| 40 | ⬜ Check existing and earlier queue → create only if missing | Poultry inputs, products and materials | Turkey meat product | Butcher and kitchen ingredient |
| 41 | ⬜ Check existing and earlier queue → create only if missing | Poultry inputs, products and materials | Duck meat product | Butcher and kitchen ingredient |
| 42 | ⬜ Check existing and earlier queue → create only if missing | Poultry inputs, products and materials | Goose meat product | Butcher and kitchen ingredient |
| 43 | ⬜ Check existing and earlier queue → create only if missing | Poultry inputs, products and materials | Poultry feather bundle | Insulation and craft input |
| 44 | ⬜ Check existing and earlier queue → create only if missing | Poultry inputs, products and materials | Down feather bundle | Warm clothing and bedding |
| 45 | ⬜ Check existing and earlier queue → create only if missing | Poultry inputs, products and materials | Poultry manure compost stock | Soil fertility with safe treatment |
| 46 | ⬜ Check existing and earlier queue → create only if missing | Poultry inputs, products and materials | Egg carton pack | Retail and transport packaging |
| 47 | ⬜ Check existing and earlier queue → create only if missing | Distinct housing and welfare facilities | Turkey range shelter | Turkey-specific spacious housing |
| 48 | ⬜ Check existing and earlier queue → create only if missing | Distinct housing and welfare facilities | Turkey breeding and nesting paddock | Turkey egg and breeding cycle |
| 49 | ⬜ Check existing and earlier queue → create only if missing | Distinct housing and welfare facilities | Quail multi-tier rearing enclosure | Quail housing and egg collection |
| 50 | ⬜ Check existing and earlier queue → create only if missing | Distinct housing and welfare facilities | Guinea fowl roost and shelter | Flock roost and insect foraging |
| 51 | ⬜ Check existing and earlier queue → create only if missing | Distinct housing and welfare facilities | Pigeon loft and nesting tower | Pigeon breeding and navigation |
| 52 | ⬜ Check existing and earlier queue → create only if missing | Distinct housing and welfare facilities | Peafowl aviary and display habitat | Ornamental bird welfare |
| 53 | ⬜ Check existing and earlier queue → create only if missing | Distinct housing and welfare facilities | Ostrich fenced paddock and shade | Large-bird safe housing |
| 54 | ⬜ Check existing and earlier queue → create only if missing | Distinct housing and welfare facilities | Emu fenced paddock and shade | Large-bird safe housing |
| 55 | ⬜ Check existing and earlier queue → create only if missing | Distinct housing and welfare facilities | Waterfowl pond filtration module | Duck and goose water quality |
| 56 | ⬜ Check existing and earlier queue → create only if missing | Distinct housing and welfare facilities | Mobile pasture poultry tractor coop | Rotational chicken grazing |
| 57 | ⬜ Check existing and earlier queue → create only if missing | Distinct housing and welfare facilities | Chick brooder heat shelter | Young bird temperature management |
| 58 | ⬜ Check existing and earlier queue → create only if missing | Distinct housing and welfare facilities | Poultry quarantine isolation pen | Disease containment |
| 59 | ⬜ Check existing and earlier queue → create only if missing | Distinct housing and welfare facilities | Predator-resistant run and mesh fencing | Protects poultry from predators |
| 60 | ⬜ Check existing and earlier queue → create only if missing | Distinct housing and welfare facilities | Poultry dust-bath and enrichment station | Natural chicken behavior |
| 61 | ⬜ Check existing and earlier queue → create only if missing | Distinct housing and welfare facilities | Poultry water trough and nipple line | Safe drinking water |
| 62 | ⬜ Check existing and earlier queue → create only if missing | Distinct housing and welfare facilities | Turkey handling and veterinary chute | Humane bird handling |
| 63 | ⬜ Check existing and earlier queue → create only if missing | Machinery and farming tools | Poultry egg incubator cabinet | Temperature-controlled hatching |
| 64 | ⬜ Check existing and earlier queue → create only if missing | Machinery and farming tools | Automatic egg turner rack | Incubation egg rotation |
| 65 | ⬜ Check existing and earlier queue → create only if missing | Machinery and farming tools | Chick brooder heat lamp and guard | Chick thermal care |
| 66 | ⬜ Check existing and earlier queue → create only if missing | Machinery and farming tools | Egg candling inspection lamp | Checks egg development |
| 67 | ⬜ Check existing and earlier queue → create only if missing | Machinery and farming tools | Automatic poultry feed hopper | Measured feed delivery |
| 68 | ⬜ Check existing and earlier queue → create only if missing | Machinery and farming tools | Poultry feed grinder and mixer | Processes grain into balanced feed |
| 69 | ⬜ Check existing and earlier queue → create only if missing | Machinery and farming tools | Poultry water-line filter and pump | Clean water supply |
| 70 | ⬜ Check existing and earlier queue → create only if missing | Machinery and farming tools | Egg collection conveyor module | Transfers eggs safely |
| 71 | ⬜ Check existing and earlier queue → create only if missing | Machinery and farming tools | Egg washing and sanitation accessory | Reuses existing egg wash facility |
| 72 | ⬜ Check existing and earlier queue → create only if missing | Machinery and farming tools | Egg tray and carton packing machine | Retail packaging |
| 73 | ⬜ Check existing and earlier queue → create only if missing | Machinery and farming tools | Poultry manure belt and scraper | Hygienic waste collection |
| 74 | ⬜ Check existing and earlier queue → create only if missing | Machinery and farming tools | Poultry house ventilation fan | Air quality and thermal comfort |
| 75 | ⬜ Check existing and earlier queue → create only if missing | Machinery and farming tools | Poultry barn environmental controller | Temperature/humidity monitoring |
| 76 | ⬜ Check existing and earlier queue → create only if missing | Machinery and farming tools | Portable poultry weighing scale | Growth and welfare monitoring |
| 77 | ⬜ Check existing and earlier queue → create only if missing | Machinery and farming tools | Poultry vaccination and examination kit | Veterinary prevention and diagnosis |
| 78 | ⬜ Check existing and earlier queue → create only if missing | Machinery and farming tools | Humane bird transport crate | Safe flock transport |
| 79 | ⬜ Check existing and earlier queue → create only if missing | Machinery and farming tools | Poultry fencing hand tool set | Fence and run maintenance |
| 80 | ⬜ Check existing and earlier queue → create only if missing | Machinery and farming tools | Feed scoop and measuring bucket | Manual husbandry work |
| 81 | ⬜ Check existing and earlier queue → create only if missing | Machinery and farming tools | Poultry nest box module | Egg-laying space |
| 82 | ⬜ Check existing and earlier queue → create only if missing | Machinery and farming tools | Egg grading inspection table | Egg sorting and quality control |
| 83 | ⬜ Check existing and earlier queue → create only if missing | Food processing, shops and trade | Poultry hatchery exterior | Breeding service with incubation equipment |
| 84 | ⬜ Check existing and earlier queue → create only if missing | Food processing, shops and trade | Turkey farm market stall | Turkey and turkey egg retail |
| 85 | ⬜ Check existing and earlier queue → create only if missing | Food processing, shops and trade | Fresh egg market stall | Chicken/duck/quail egg retail |
| 86 | ⬜ Check existing and earlier queue → create only if missing | Food processing, shops and trade | Poultry butcher counter and storefront | Prepared poultry meat sales |
| 87 | ⬜ Check existing and earlier queue → create only if missing | Food processing, shops and trade | Roast chicken takeaway shop | Cooked chicken sales |
| 88 | ⬜ Check existing and earlier queue → create only if missing | Food processing, shops and trade | Turkey roast and deli shop | Cooked turkey sales |
| 89 | ⬜ Check existing and earlier queue → create only if missing | Food processing, shops and trade | Duck and goose specialty food shop | Regional waterfowl food trade |
| 90 | ⬜ Check existing and earlier queue → create only if missing | Food processing, shops and trade | Egg-based bakery retail stall | Pastries and egg-based foods |
| 91 | ⬜ Check existing and earlier queue → create only if missing | Food processing, shops and trade | Poultry cold-chain delivery crate | Refrigerated poultry distribution |
| 92 | ⬜ Check existing and earlier queue → create only if missing | Food processing, shops and trade | Poultry byproduct feather cleaning line | Cleans feathers for insulation |
| 93 | ⬜ Check existing and earlier queue → create only if missing | Food processing, shops and trade | Egg powder dehydration equipment | Shelf-stable food processing |
| 94 | ⬜ Check existing and earlier queue → create only if missing | Food processing, shops and trade | Poultry feed and supply shop | Sells feed, grit and equipment |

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
| 1 | ⬜ Check earlier queue and completed primary before creation | Footwear and boots | Barefoot wrap and footcloth | Early foot protection |
| 2 | ⬜ Check earlier queue and completed primary before creation | Footwear and boots | Woven grass sandals | Warm climate basic footwear |
| 3 | ⬜ Check earlier queue and completed primary before creation | Footwear and boots | Bark sandals | Forest survival footwear |
| 4 | ⬜ Check earlier queue and completed primary before creation | Footwear and boots | Leather thong sandals | Early durable sandals |
| 5 | ⬜ Check earlier queue and completed primary before creation | Footwear and boots | Wooden clogs | Mud and workshop protection |
| 6 | ⬜ Check earlier queue and completed primary before creation | Footwear and boots | Leather moccasins | Flexible travel shoes |
| 7 | ⬜ Check earlier queue and completed primary before creation | Footwear and boots | Leather ankle boots | Everyday travel |
| 8 | ⬜ Check earlier queue and completed primary before creation | Footwear and boots | Leather knee-high boots | Cold and wet travel |
| 9 | ⬜ Check earlier queue and completed primary before creation | Footwear and boots | Fur-lined winter boots | Cold-climate insulation |
| 10 | ⬜ Check earlier queue and completed primary before creation | Footwear and boots | Sheepskin snow boots | Extreme winter protection |
| 11 | ⬜ Check earlier queue and completed primary before creation | Footwear and boots | Rainproof rubber boots | Mud and flooded terrain |
| 12 | ⬜ Check earlier queue and completed primary before creation | Footwear and boots | Farm work boots | Field work and manure protection |
| 13 | ⬜ Check earlier queue and completed primary before creation | Footwear and boots | Steel-toe safety boots | Industrial foot protection |
| 14 | ⬜ Check earlier queue and completed primary before creation | Footwear and boots | Mining safety boots | Rock and underground work |
| 15 | ⬜ Check earlier queue and completed primary before creation | Footwear and boots | Fire-resistant forge boots | Foundry and furnace work |
| 16 | ⬜ Check earlier queue and completed primary before creation | Footwear and boots | Non-slip kitchen shoes | Food preparation safety |
| 17 | ⬜ Check earlier queue and completed primary before creation | Footwear and boots | Medical work clogs | Hospital hygiene |
| 18 | ⬜ Check earlier queue and completed primary before creation | Footwear and boots | Riding boots | Horse and draft animal riding |
| 19 | ⬜ Check earlier queue and completed primary before creation | Footwear and boots | Desert travel boots | Sand and heat protection |
| 20 | ⬜ Check earlier queue and completed primary before creation | Footwear and boots | Mountain hiking boots | Rock and elevation travel |
| 21 | ⬜ Check earlier queue and completed primary before creation | Footwear and boots | Climbing approach shoes | Technical climbing |
| 22 | ⬜ Check earlier queue and completed primary before creation | Footwear and boots | Military marching boots | Long-distance load carriage |
| 23 | ⬜ Check earlier queue and completed primary before creation | Footwear and boots | Combat boots | Combat and rough terrain |
| 24 | ⬜ Check earlier queue and completed primary before creation | Footwear and boots | Urban leather dress shoes | Formal social clothing |
| 25 | ⬜ Check earlier queue and completed primary before creation | Footwear and boots | Canvas sneakers | Everyday mobility |
| 26 | ⬜ Check earlier queue and completed primary before creation | Footwear and boots | Running shoes | Athletic movement |
| 27 | ⬜ Check earlier queue and completed primary before creation | Footwear and boots | Sports cleats | Field sport traction |
| 28 | ⬜ Check earlier queue and completed primary before creation | Footwear and boots | Dance slippers | Performance and festivals |
| 29 | ⬜ Check earlier queue and completed primary before creation | Footwear and boots | Children's shoes | Juvenile clothing |
| 30 | ⬜ Check earlier queue and completed primary before creation | Footwear and boots | Infant soft booties | Infant foot protection |
| 31 | ⬜ Check earlier queue and completed primary before creation | Footwear and boots | Ceremonial embroidered jutti | Indian ceremonial and everyday wear |
| 32 | ⬜ Check earlier queue and completed primary before creation | Footwear and boots | Kolhapuri leather chappals | Indian warm-climate footwear |
| 33 | ⬜ Check earlier queue and completed primary before creation | Footwear and boots | Peshawari sandals | Regional open footwear |
| 34 | ⬜ Check earlier queue and completed primary before creation | Footwear and boots | Rubber flip-flops | Affordable warm-climate footwear |
| 35 | ⬜ Check earlier queue and completed primary before creation | Footwear and boots | Fishing wading boots | Shallow-water fishing |
| 36 | ⬜ Check earlier queue and completed primary before creation | Footwear and boots | Insulated electrician boots | Electrical workplace safety |
| 37 | ⬜ Check earlier queue and completed primary before creation | Footwear and boots | Chemical-resistant industrial boots | Industrial spill protection |
| 38 | ⬜ Check earlier queue and completed primary before creation | Footwear and boots | Hazardous-weather rescue boots | Disaster response |
| 39 | ⬜ Check earlier queue and completed primary before creation | Footwear and boots | Astronaut-style pressure boots | Futuristic environment suit component |
| 40 | ⬜ Check earlier queue and completed primary before creation | Footwear and boots | Fictional Aetherite light-load boots | Late-era low-mass protective footwear; finite material performance |
| 41 | ⬜ Check earlier queue and completed primary before creation | Other wearable clothing and accessories | Cotton socks | Comfort and hygiene |
| 42 | ⬜ Check earlier queue and completed primary before creation | Other wearable clothing and accessories | Wool thermal socks | Cold protection |
| 43 | ⬜ Check earlier queue and completed primary before creation | Other wearable clothing and accessories | Silk stockings | Luxury clothing |
| 44 | ⬜ Check earlier queue and completed primary before creation | Other wearable clothing and accessories | Compression work socks | Long-shift comfort |
| 45 | ⬜ Check earlier queue and completed primary before creation | Other wearable clothing and accessories | Leather belt | Clothing fastening |
| 46 | ⬜ Check earlier queue and completed primary before creation | Other wearable clothing and accessories | Canvas utility belt | Tool carrying |
| 47 | ⬜ Check earlier queue and completed primary before creation | Other wearable clothing and accessories | Leather work gloves | Hand protection |
| 48 | ⬜ Check earlier queue and completed primary before creation | Other wearable clothing and accessories | Heat-resistant forge gloves | Industrial safety |
| 49 | ⬜ Check earlier queue and completed primary before creation | Other wearable clothing and accessories | Cold-weather mittens | Winter protection |
| 50 | ⬜ Check earlier queue and completed primary before creation | Other wearable clothing and accessories | Waterproof raincoat | Rain protection |
| 51 | ⬜ Check earlier queue and completed primary before creation | Other wearable clothing and accessories | Wool winter coat | Cold protection |
| 52 | ⬜ Check earlier queue and completed primary before creation | Other wearable clothing and accessories | Cotton tunic | Everyday clothing |
| 53 | ⬜ Check earlier queue and completed primary before creation | Other wearable clothing and accessories | Linen shirt | Warm-climate clothing |
| 54 | ⬜ Check earlier queue and completed primary before creation | Other wearable clothing and accessories | Silk kurta | Indian dress and trade |
| 55 | ⬜ Check earlier queue and completed primary before creation | Other wearable clothing and accessories | Cotton saree | Indian dress and trade |
| 56 | ⬜ Check earlier queue and completed primary before creation | Other wearable clothing and accessories | Silk saree wearable | Indian luxury dress |
| 57 | ⬜ Check earlier queue and completed primary before creation | Other wearable clothing and accessories | Dhoti garment | Indian traditional clothing |
| 58 | ⬜ Check earlier queue and completed primary before creation | Other wearable clothing and accessories | Salwar kameez set | Regional clothing |
| 59 | ⬜ Check earlier queue and completed primary before creation | Other wearable clothing and accessories | Headscarf and shawl | Sun/cold protection |
| 60 | ⬜ Check earlier queue and completed primary before creation | Other wearable clothing and accessories | Turban wrap | Head protection and culture |
| 61 | ⬜ Check earlier queue and completed primary before creation | Other wearable clothing and accessories | Straw sunhat | Fieldwork shade |
| 62 | ⬜ Check earlier queue and completed primary before creation | Other wearable clothing and accessories | Leather brimmed hat | Outdoor travel |
| 63 | ⬜ Check earlier queue and completed primary before creation | Other wearable clothing and accessories | Rain poncho | Wet-weather protection |
| 64 | ⬜ Check earlier queue and completed primary before creation | Other wearable clothing and accessories | Apron and tool pockets | Workshop safety |
| 65 | ⬜ Check earlier queue and completed primary before creation | Other wearable clothing and accessories | High-visibility vest | Roadwork safety |
| 66 | ⬜ Check earlier queue and completed primary before creation | Other wearable clothing and accessories | Protective hard hat | Construction safety |
| 67 | ⬜ Check earlier queue and completed primary before creation | Other wearable clothing and accessories | Protective goggles | Eye safety |
| 68 | ⬜ Check earlier queue and completed primary before creation | Other wearable clothing and accessories | Respirator face mask | Dust protection |
| 69 | ⬜ Check earlier queue and completed primary before creation | Other wearable clothing and accessories | Backpack and shoulder straps | Personal carrying |
| 70 | ⬜ Check earlier queue and completed primary before creation | Other wearable clothing and accessories | Leather satchel | Merchant and courier carrying |
| 71 | ⬜ Check earlier queue and completed primary before creation | Materials and components | Tanned leather sheet | Boot uppers and belts |
| 72 | ⬜ Check earlier queue and completed primary before creation | Materials and components | Rawhide strip bundle | Early straps and ties |
| 73 | ⬜ Check earlier queue and completed primary before creation | Materials and components | Suede leather sheet | Soft footwear uppers |
| 74 | ⬜ Check earlier queue and completed primary before creation | Materials and components | Wool felt roll | Liners and slippers |
| 75 | ⬜ Check earlier queue and completed primary before creation | Materials and components | Fur lining bundle | Insulated boots |
| 76 | ⬜ Check earlier queue and completed primary before creation | Materials and components | Cotton canvas roll | Sneakers and work shoes |
| 77 | ⬜ Check earlier queue and completed primary before creation | Materials and components | Jute woven sheet | Footwear lining and packaging |
| 78 | ⬜ Check earlier queue and completed primary before creation | Materials and components | Natural rubber latex stock | Waterproof soles |
| 79 | ⬜ Check earlier queue and completed primary before creation | Materials and components | Vulcanized rubber sole blank | Durable soles |
| 80 | ⬜ Check earlier queue and completed primary before creation | Materials and components | Wooden sole blank | Clogs |
| 81 | ⬜ Check earlier queue and completed primary before creation | Materials and components | Cork footbed sheet | Light cushioning |
| 82 | ⬜ Check earlier queue and completed primary before creation | Materials and components | Leather insole blank | Comfort and repair |
| 83 | ⬜ Check earlier queue and completed primary before creation | Materials and components | Shoe lace spool | Fastening |
| 84 | ⬜ Check earlier queue and completed primary before creation | Materials and components | Metal eyelet and hook set | Boot fastening |
| 85 | ⬜ Check earlier queue and completed primary before creation | Materials and components | Shoe buckle and strap set | Closure and decoration |
| 86 | ⬜ Check earlier queue and completed primary before creation | Materials and components | Sewing thread spool | Garment and shoe assembly |
| 87 | ⬜ Check earlier queue and completed primary before creation | Materials and components | Industrial adhesive container | Bonding and repair |
| 88 | ⬜ Check earlier queue and completed primary before creation | Materials and components | Protective toe-cap insert | Safety boots |
| 89 | ⬜ Check earlier queue and completed primary before creation | Materials and components | Tread outsole mould | Traction patterns |
| 90 | ⬜ Check earlier queue and completed primary before creation | Materials and components | Shoe polish and wax tin | Care and waterproofing |
| 91 | ⬜ Check earlier queue and completed primary before creation | Workshops machinery and tools | Cobbler's wooden shoe last | Shapes footwear |
| 92 | ⬜ Check earlier queue and completed primary before creation | Workshops machinery and tools | Leather cutting knife | Cuts uppers |
| 93 | ⬜ Check earlier queue and completed primary before creation | Workshops machinery and tools | Shoe awl and stitching needle | Hand-stitched assembly |
| 94 | ⬜ Check earlier queue and completed primary before creation | Workshops machinery and tools | Sole stitching bench machine | Shoe construction |
| 95 | ⬜ Check earlier queue and completed primary before creation | Workshops machinery and tools | Leather skiving machine | Thins leather edges |
| 96 | ⬜ Check earlier queue and completed primary before creation | Workshops machinery and tools | Footwear pattern cutting press | Mass production |
| 97 | ⬜ Check earlier queue and completed primary before creation | Workshops machinery and tools | Shoe upper sewing machine | Stitches uppers |
| 98 | ⬜ Check earlier queue and completed primary before creation | Workshops machinery and tools | Sole bonding and pressing machine | Attaches soles |
| 99 | ⬜ Check earlier queue and completed primary before creation | Workshops machinery and tools | Rubber sole vulcanizing press | Cures rubber soles |
| 100 | ⬜ Check earlier queue and completed primary before creation | Workshops machinery and tools | Boot waterproof seam sealer | Waterproofing |
| 101 | ⬜ Check earlier queue and completed primary before creation | Workshops machinery and tools | Leather dyeing and finishing station equipment | Colors and finishes leather |
| 102 | ⬜ Check earlier queue and completed primary before creation | Workshops machinery and tools | Shoe size measuring gauge | Fit and sizing |
| 103 | ⬜ Check earlier queue and completed primary before creation | Workshops machinery and tools | Cobbler repair bench | Footwear repair |
| 104 | ⬜ Check earlier queue and completed primary before creation | Workshops machinery and tools | Boot drying rack | Wet-weather care |
| 105 | ⬜ Check earlier queue and completed primary before creation | Workshops machinery and tools | Shoe cleaning and polishing stand | Maintenance |
| 106 | ⬜ Check earlier queue and completed primary before creation | Workshops machinery and tools | Footwear quality flex-test machine | Durability testing |
| 107 | ⬜ Check earlier queue and completed primary before creation | Workshops machinery and tools | Orthopedic insole shaping machine | Specialized fit |
| 108 | ⬜ Check earlier queue and completed primary before creation | Workshops machinery and tools | Protective boot impact tester | Safety certification |
| 109 | ⬜ Check earlier queue and completed primary before creation | Workshops machinery and tools | Textile shoe knitting machine | Knitted uppers |
| 110 | ⬜ Check earlier queue and completed primary before creation | Workshops machinery and tools | Footwear recycling shredder | Material recovery |
| 111 | ⬜ Check earlier queue and completed primary before creation | Shops services and production sites | Village cobbler shop exterior | Makes and repairs shoes |
| 112 | ⬜ Check earlier queue and completed primary before creation | Shops services and production sites | Footwear merchant stall | Sells sandals and shoes |
| 113 | ⬜ Check earlier queue and completed primary before creation | Shops services and production sites | Modern shoe retail storefront | Sells modern footwear |
| 114 | ⬜ Check earlier queue and completed primary before creation | Shops services and production sites | Bootmaker's workshop exterior | Makes specialized boots |
| 115 | ⬜ Check earlier queue and completed primary before creation | Shops services and production sites | Industrial footwear factory exterior | Mass shoe production |
| 116 | ⬜ Check earlier queue and completed primary before creation | Shops services and production sites | Rubber tapping and collection shed | Latex collection |
| 117 | ⬜ Check earlier queue and completed primary before creation | Shops services and production sites | Rubber processing factory exterior | Rubber feedstock |
| 118 | ⬜ Check earlier queue and completed primary before creation | Shops services and production sites | Leather goods merchant shop | Sells leather products |
| 119 | ⬜ Check earlier queue and completed primary before creation | Shops services and production sites | Clothing and footwear department store | Broad retail |
| 120 | ⬜ Check earlier queue and completed primary before creation | Shops services and production sites | Shoe repair kiosk exterior | Repairs worn shoes |
| 121 | ⬜ Check earlier queue and completed primary before creation | Shops services and production sites | Protective workwear supply shop | Industrial safety retail |
| 122 | ⬜ Check earlier queue and completed primary before creation | Shops services and production sites | Winter clothing outfitter shop | Cold-weather retail |
| 123 | ⬜ Check earlier queue and completed primary before creation | Shops services and production sites | Travel and hiking equipment shop | Adventure retail |
| 124 | ⬜ Check earlier queue and completed primary before creation | Shops services and production sites | Tailor and alterations workshop | Fits and repairs clothing |
| 125 | ⬜ Check earlier queue and completed primary before creation | Shops services and production sites | Textile and leather recycling depot | Collects used apparel |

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
