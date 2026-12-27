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
