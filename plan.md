# OriginFall — Master Game Development Plan

**Status:** Planning only; no features or assets described here are asserted to be implemented.  
**Platform:** Android only  
**Engine:** Godot 4  
**Asset pipeline:** Blender → glTF 2.0 (`.glb`) → Godot  
**Source control:** GitHub, `main` branch  
**Genre:** Persistent 3D civilization, survival, city-building and autonomous-world simulation  
**Player role:** Immortal observer and homeland steward; influence does not guarantee obedience.

## 1. Core vision and rules

- Procedurally generated, enormous, persistent world with biomes, ecosystems, history and independent civilizations.
- Continuous progression from the Stone Age through agriculture, classical, medieval, industrial, modern, advanced and futuristic eras; no automatic upgrades when an era changes.
- The player manages the ancestral homeland's survival and construction while citizens, factions and rival civilizations retain agency.
- Founding settlement: **30 adults (10 male, 20 female)**; population develops according to food, water, housing, sanitation, healthcare, safety, environment, relationships, births, deaths and migration. Two-person founding alone is not genetically sustainable; migration and gene flow matter.
- Resource gathering by selecting areas and assigning tasks; output depends on skills, tools, terrain, stamina, distance, transport and available stocks.
- Citizens can migrate and establish daughter settlements, which have their own inventories, technologies, institutions and diplomatic relationships.
- Main homeland remains fixed for the first **150 simulated years**. Afterward, the player may optionally designate an eligible descendant settlement as the new main camp.
- Loss of the main camp can lead to an escape-and-rebuild scenario if eligible survivors remain. Irrecoverable loss of the protected lineage/settlement continuity is game over. Lost infrastructure and stores are not magically recovered; knowledge survives only through people and records.
- Simulation must continue when the player takes no actions. Events should have inspectable causes, not only scripted outcomes.

## 2. Main menu and first-run flow

### Visual direction
- Cinematic, realistic 3D world backdrop transitioning subtly between prehistoric wilderness, growing cities and distant future; keep animation inexpensive on Android.
- Legible typography, accessible contrast, scalable UI, landscape-oriented touch controls, optional reduced-motion mode.
- The menu should never require loading the full world simulation.

### Main menu: exactly three visible buttons
The top-level main menu must show **only** these three interactive choices, in order: **Play**, **Settings**, **Exit**. A non-interactive OriginFall title/logo and background are permitted. Do not add Continue, New World, Load World, Credits, Encyclopedia, or World Settings as top-level buttons.

| Button | Destination / behavior |
|---|---|
| **Play** | Opens a dedicated Play screen displaying all saved worlds/progress and a **Start New** option. |
| **Settings** | Opens game-wide audio, graphics/resolution, performance, controls, accessibility, gameplay and storage settings. |
| **Exit** | Opens a confirmation dialog before closing: **Exit Game?** with **Cancel** and **Exit**. Do not close until confirmed. |

### Play screen
- **Start New** opens world creation (name, seed, world size, biome, difficulty and advanced world rules); confirm creation before overwriting anything.
- Show all available saved worlds in a scrollable list with world name, thumbnail if available, in-game year, era, main settlement, population, last-played timestamp and compatibility status.
- Selecting a valid save shows **Load**, plus secondary **Rename**, **Delete** (confirmation required), and **Details** actions. Keep autosaves/manual saves distinguishable; never silently delete or overwrite a save.
- Provide **Back** to the three-button main menu. If there are no saves, show an empty-state explanation and **Start New**.
- Corrupted or incompatible saves remain visible with a clear warning and recovery/backup options where available; do not pretend they loaded successfully.

### Settings screen
- **Audio:** master, music, sound effects, ambient/environment and UI volume sliders (0–100%), mute toggles.
- **Graphics and resolution:** rendering quality preset (Low/Balanced/High/Ultra if supported), internal resolution scale, texture quality, shadows, foliage density, view distance, anti-aliasing and effects. On Android, use internal render scaling rather than assuming the physical screen resolution can be changed.
- **Performance:** FPS cap (30/60/device-supported), battery saver, adaptive quality and optional performance diagnostics.
- **Controls:** camera sensitivity, gesture preferences, haptics and left-handed layout.
- **Accessibility:** UI scale, text readability, color-independent indicators and reduced motion.
- **Gameplay/storage:** autosave frequency, save storage usage, notifications and relevant gameplay preferences.
- Show **Apply** and **Back** where needed; persist validated settings locally and restore defaults through a separate confirmed action. Provide a safe revert timer for potentially disruptive display changes.

### Exit confirmation
- Dialog title: **Exit OriginFall?**; message: **Are you sure you want to exit the game?**
- Actions: **Cancel** (return to menu) and **Exit** (quit the application).
- On Android, hardware/system Back dismisses the confirmation dialog; it must not bypass confirmation from the main menu.

### In-game HUD
- Time/date and speed (pause, 1×, 2×, 4× subject to performance); population, food, water, shelter, health, safety, resources.
- Build, gather, zones, jobs, technology, trade, diplomacy, history, maps, and notifications.
- Tap-to-inspect entities, drag-to-select resource zones, touch camera pan/pinch zoom/rotate, construction previews and undo where feasible.
- Explain why a task is delayed or an autonomous decision was made.

## 3. Asset production standards

Every asset definition should include: `id`, `display_name`, `category`, `era_min`, `biomes`, `mesh_path`, `lods`, `materials`, `collision`, `footprint`, `scale_meters`, `animations`, `audio`, `build_cost`, `upkeep`, `inputs`, `outputs`, `required_technology`, `tags`, `source_license`, and `status` as applicable.

- Use original Blender models and procedural generators; document third-party source and licenses.
- Prefer reusable modular kits, texture atlases, instancing, low draw-call materials, baked details and multiple LODs.
- Use GLB for runtime art; retain `.blend` source files separately; avoid committing massive transient render caches.
- Character rigs should support animation reuse; buildings need staged construction and damage variants where appropriate.
- Define collision and interaction bounds independently from visual meshes.
- Use stable IDs so save files and technologies do not depend on filenames.
- Set Android memory, triangle and draw-call budgets from measurements on target devices, not assumptions.

## 4. Character and society asset catalog

### Character archetypes
- **Prehistoric:** gatherers, hunters, fishers, herders, toolmakers, healers, elders, children.
- **Agricultural and classical:** farmers, builders, traders, miners, scribes, guards, priests, administrators.
- **Medieval:** blacksmiths, carpenters, merchants, knights, commanders, nobles, monarchs, diplomats.
- **Industrial and modern:** factory workers, engineers, cleaners, gardeners, police, doctors, teachers, politicians, journalists, scientists, drivers, pilots.
- **Advanced/future:** robotics technicians, researchers, orbital engineers, astronauts, autonomous-system supervisors.
- **Cross-era roles:** citizens, migrants, refugees, rulers, ministers, generals, captains, spies, informants, bandits, thieves, gang members and faction leaders.

### Character simulation metadata
Identity, species, age, family and lineage, sex/reproductive biology where applicable, health, stamina, strength, cognition, personality, emotions, skills, profession, experience, wealth, social standing, affiliations, loyalty, relationships, needs and memories. Partnerships and reproduction depend on individual agency, biological eligibility and society-specific customs. No fixed trait guarantees leadership, obedience or relationships.

### Animation sets
Idle, walk, run, carry, gather, chop, mine, plant, harvest, craft, construct, converse, trade, rest, eat, drink, tend animals, heal, defend, flee, swim (when supported), and age/era-appropriate variants.

## 5. Building catalog by function and era

| Category | Stone/early | Historical | Industrial/modern | Advanced/future |
|---|---|---|---|---|
| Residential | Lean-to, hut, communal shelter | Cottage, townhouse, manor | Apartments, suburb, tower | Arcology, adaptive habitat |
| Food/agriculture | Hearth, granary, pasture fence | Farmstead, mill, barn, irrigation | Greenhouse, silo, food plant | Vertical farm, automated agrocomplex |
| Water/sanitation | Well, pit latrine, waste pit | Aqueduct, bathhouse, drainage | Waterworks, sewer, treatment plant | Smart recycling and purification |
| Commercial | Barter area | Market, caravanserai, guild hall | Store, bank, logistics depot | Automated exchange and distribution |
| Industrial | Stone workshop, kiln | Forge, foundry, sawmill | Factory, refinery, power station | Robotics plant, fusion facility |
| Civic/medical | Council fire, healer hut | Town hall, clinic, academy | Hospital, school, courthouse | Research hospital, learning complex |
| Security/military | Watchfire, palisade | Barracks, fort, castle | Police station, airbase | Advanced defense installation |
| Parks/environment | Sacred grove, planted clearing | Garden, orchard, public square | Park, botanical garden, reserve | Restored biome, climate park |
| Special/monuments | Ritual stones | Palace, temple, observatory | Museum, landmark, stadium | Megastructure, planetary archive |
| Transport | Footpath, ford | Road, bridge, port | Rail station, airport, highway | High-speed hub, advanced transit |
| Space | — | — | Launch complex | Spaceport, orbital station, colony habitat |

Each building needs a footprint, construction stages, materials, workers, prerequisites, operating requirements, service radius or network links, maintenance, pollution and potential failure states. Building styles vary by biome, culture and era; historical buildings can persist into later ages.

## 6. Blueprint and technology catalog

Blueprints describe **craftable or constructible things**; technologies unlock knowledge and processes, not magically spawned items.

### Tool and machinery progression
| Era | Example blueprints | Core ingredients and requirements |
|---|---|---|
| Primitive | Stone axe, stone pick, scraper, spear, basket, rope | Stone, wood, fiber; basic toolmaking |
| Agricultural | Hoe, plow, sickle, pottery, cart, loom | Wood, fiber, clay, animal labor |
| Bronze/Iron | Bronze axe, iron pickaxe, forge, anvil, waterwheel | Ore, charcoal, furnace, metallurgical skill |
| Medieval | Windmill, crane, improved plow, wagon | Timber, iron, mechanisms |
| Industrial | Steam engine, drill, locomotive, mechanical saw | Steel, fuel, machining, workshops |
| Modern | Excavator, chainsaw, tractor, truck, turbine | Refined metals, engines, electricity, fuel |
| Advanced | Autonomous harvester, robotic miner, smart grid | Electronics, robotics, computing, power |
| Futuristic | Advanced fabricator, orbital machinery, closed-loop habitat equipment | High-tech materials, complex supply chains |

### Technology families
Fire and preservation; toolmaking; agriculture and domestication; writing and education; metallurgy; construction and sanitation; medicine; navigation and trade; government and law; logistics; chemistry; mechanization; electricity; telecommunications; computing; automation; advanced materials; biotechnology; energy; aerospace; orbital habitation.

### Blueprint data
`blueprint_id`, recipe ingredients and quantities, work time, workstation, skill requirements, tool requirements, technology prerequisite, output item, durability, quality bands, repair and salvage paths.

## 7. Natural world resource catalog

All yields below are **potential** and depend on biome, species, abundance, season, technology, law, conservation and local conditions. Never make deposits infinite by default.

| Source | Real-world examples | Potential yields | Hazards and ecological effects |
|---|---|---|---|
| Animals | Deer, boar, rabbit, bison, cattle, sheep, goats, chickens, fish | Meat, milk, eggs, hides, wool, bones, fat, manure, transport/labor | Predation, disease, overhunting, population collapse |
| Plants | Oak, pine, bamboo, wheat, rice, berries, flax, cotton, medicinal herbs | Timber, fuelwood, food, fiber, seeds, resin, oils, medicinal ingredients | Deforestation, crop failure, toxicity, soil depletion |
| Caves | Limestone caverns, lava tubes, mineral caves | Stone, flint, clay, guano, some mineral deposits, shelter | Collapse, flooding, darkness, poor air quality |
| Rivers | Streams, large rivers, deltas | Freshwater, fish, reeds, sediment, irrigation, transport, hydropower potential | Flooding, pollution, drought, erosion |
| Mountains | Rocky ranges, volcanic uplands | Stone, ores, snowmelt water, timber on slopes, grazing, geothermal potential | Avalanches, landslides, exposure, difficult logistics |
| Lakes | Freshwater lakes, saline lakes | Water where potable, fish, reeds, salts/minerals where present, transport | Algal blooms, salinity, flooding, depletion |
| Forests | Temperate, boreal, tropical | Wood, fruit, nuts, mushrooms, fibers, wildlife, medicinal plants | Wildfire, disease, overharvest, habitat loss |
| Grasslands/pastures | Prairie, savanna, meadow | Grazing forage, grasses, seeds, herbs, livestock support | Overgrazing, drought, erosion |
| Wetlands/coasts | Marshes, mangroves, beaches | Fish, shellfish, reeds, salt, coastal transport | Storm surge, habitat damage, salinity |
| Underground deposits | Coal seams, iron/copper ore, clay beds, aquifers | Fuels, metals, clay, groundwater | Depletion, contamination, subsidence |

### Original fictional content — optional, clearly tagged
- **Glowfern:** Bioluminescent cave plant; yields low-intensity luminous fibers; requires humid cave biome.
- **Ironbark Elk:** Fictional large forest herbivore; yields hide, meat and unusually durable antler material; low reproductive rate.
- **Skyroot Tree:** Fictional highland tree; yields lightweight structural fiber; slow growth and fragile ecosystem.
- **Embermoss:** Fictional volcanic-region moss; yields heat-resistant binding material; difficult harvesting conditions.

Fictional species and materials must be balanced and visually distinguishable from real species; do not imply they are scientifically real.

### Resource model
For each resource node track: quantity, quality, renewability, regeneration rate, seasonal availability, access difficulty, extraction method, required tool, labor time, carrying weight, transport mode, depletion effects, and pollution/waste.

## 8. Survival, population and settlement mechanics

- Resource stocks: food types, potable/nonpotable water, clothing, fuel, timber, stone, medicine, tools, construction supplies.
- Storage capacity, temperature, spoilage, contamination, inventory ownership and transport constraints.
- Sanitation: waste generation, cleaning jobs, drainage, water contamination, disease risk and road maintenance.
- Shelter and thermal protection: insulation, heating/cooling, weather exposure, overcrowding.
- Healthcare: healers, medicines, clinics, treatment capacity, disease spread and injuries.
- Wildlife protection: watch posts, barriers, patrols, animal behavior, habitat pressure.
- Demography: households, partnerships, births, deaths, childhood, aging, migration and genetic diversity.
- Area orders: select polygon/region, choose task, priority, worker eligibility, sustainable yield and stop conditions.
- Settlement autonomy: inhabitants may decline unsafe/impossible tasks; migration and political change can happen independently.

## 9. Government, factions, relationships and conflict

- Leadership forms: councils, chiefdoms, monarchies, empires, republics, democracies and future institutions.
- Roles: chiefs, rulers, ministers, governors, commanders, captains, soldiers, police, diplomats and civilian officials.
- Factions and social networks: families, guilds, parties, gangs, insurgents, trade blocs, criminal organizations.
- Individual motives: loyalty, ambition, fear, grievances, wealth, ideology, trust, corruption, empathy and reputation.
- Relationship events: partnership, separation, infidelity, reconciliation, inheritance, dynasty disputes, kinship alliances.
- Diplomacy: trade, technology exchange, treaties, alliances, espionage, border disputes, warfare and peace negotiations.
- Warfare outcomes depend on supplies, training, morale, command, terrain, equipment, intelligence, technology and luck—not troop count alone.
- Record causality for important events: why a ruler was overthrown, why a war began, why a settlement was abandoned.

## 10. World simulation architecture

- Separate simulation state from Godot scene/render nodes.
- World partitioning into streamed chunks; generated from reproducible seeds.
- Simulation LOD: detailed local agents, aggregated regional systems, coarse global diplomacy/climate/demography.
- Persistent named/important characters, family trees and major settlement histories across LOD transitions.
- Fixed simulation ticks; deterministic random streams where feasible; reproducible tests.
- Data-driven registries for species, buildings, resources, recipes, professions, technologies and policies.
- Versioned save format with migration and corruption recovery; explicit serialization IDs.
- Android-friendly instancing, batching, occlusion, LODs, texture compression, quality presets, frame pacing and memory monitoring.

## 11. Suggested project directories

```text
OriginFall/
├── .github/workflows/           # CI tests and Android debug/release builds
├── game/                        # Godot project.godot and gameplay
│   ├── scenes/menu/
│   ├── scenes/world/
│   ├── scenes/ui/
│   ├── scripts/
│   ├── simulation/
│   ├── data/                    # resource/species/building/technology definitions
│   ├── assets/                  # exported GLB, textures, audio, UI
│   │   ├── characters/
│   │   ├── buildings/{residential,commercial,industrial,civic,parks,special,space}/
│   │   ├── blueprints/
│   │   ├── tools/
│   │   ├── animals/
│   │   ├── plants/
│   │   └── terrain/{caves,rivers,mountains,lakes,forests}/
│   └── tests/
├── blender/                     # editable original models and generators
├── docs/                        # design, architecture, roadmap, licenses
├── plan.md
└── README.md
```

## 12. Development milestones and acceptance criteria

### M0 — Foundation and menu
- [ ] Godot project launches, main menu works on Android touch screen.
- [ ] Play screen lists saves and Start New; Settings opens and persists preferences; Exit requires confirmation.
- [ ] Reproducible debug APK build in GitHub Actions; APK installs and launches on a real Android device.
- [ ] Versioned save-file scaffold, test harness and profiling overlay.

### M1 — Playable Stone Age homeland
- [ ] Procedural terrain, forest, water, resource deposits and camera.
- [ ] Founding 30 adults (10 male, 20 female), basic needs and occupations.
- [ ] Area selection and gathering; stone axe and pickaxe with measurable tool benefits.
- [ ] Shelter, food/water storage, sanitation and wildlife protection.
- [ ] One autonomous neighboring tribe; both survive/act without player orders.
- [ ] Save/load round trip and Android performance measurements.

### M2 — Population, ecology and migration
- [ ] Families, births, deaths, health, weather and seasonal production.
- [ ] Renewable resources, overharvesting, migration and daughter settlements.
- [ ] Independent technology inventories and inter-settlement trade.
- [ ] 150-year optional homeland transfer and survivor recovery rules.

### M3 — Society and conflict
- [ ] Leadership, factions, governments, relationships and inheritance.
- [ ] Diplomacy, military logistics, espionage and emergent conflict.
- [ ] Historical timeline with inspectable event causes.

### M4+ — Historical expansion
- [ ] Additional building families and production chains by era.
- [ ] Modern city infrastructure and transportation.
- [ ] Advanced/futuristic industry, energy and space systems.
- [ ] Large-world scaling and performance tuning based on device tests.

**Completion rule:** A checkbox can be marked complete only after code/assets exist, automated checks pass where applicable, and the relevant gameplay is manually verified. Record device model, FPS, memory, loading time and simulation throughput for performance claims.

## 13. GitHub and delivery

- Keep the repository private initially; use `main` as the working branch unless project governance changes.
- Commit source assets and documentation; ignore Godot caches, temporary exports, secrets and build outputs.
- GitHub Actions: import assets, run headless simulation tests, export debug APK on changes; signed release APK on version tags/manual release trigger.
- Store signing material only in encrypted repository secrets and maintain an offline backup of the permanent signing key.
- Publish APKs as workflow artifacts or GitHub Releases; never commit signing keys or large APK binaries to source control.

## 14. Open design decisions

- Exact map scale and whether the initial game has one planet or multiple worlds.
- Initial difficulty presets, catastrophe frequency and speed of in-game time.
- Which starting biome(s) are permitted and whether the player chooses the starting site.
- How much direct construction authority the immortal player has versus citizen autonomy.
- Which fictional species fit the intended realism and whether they appear from the beginning or in later eras.
- Final commercial branding, trademark clearance and Android package identifier.


---
# PART II — Production-Ready Content Specifications (Expansion v2)

> **Implementation contract:** Everything in this part is **planned**, not implemented. Dot must translate each definition into data files, scenes, tests, and verified Android builds. Where values are given, they are initial balancing defaults subject to playtesting. Never claim asset completion based on a catalog entry.

## 15. Player experience and screen-by-screen UX specification

### 15.1 Launch sequence
1. Show lightweight studio/logo splash; do not block on remote services.
2. Load local configuration and scan save manifests asynchronously.
3. Display the main menu with an inexpensive self-contained 3D diorama, **not** a running planet simulation.
4. Show exactly three top-level buttons: **Play**, **Settings**, **Exit**. Do not conditionally add Continue or New World to the main menu.
5. Save-scan errors must be recoverable and must never silently delete saves.

### 15.2 Screen-by-screen navigation and acceptance contract
- **Main Menu:** noninteractive game title/logo, optional animated background, and exactly three buttons in order: Play, Settings, Exit. No other top-level navigation actions.
- **Play:** list every saved world/progress slot; show world name, timestamp, era, in-game year, main settlement, population, thumbnail, and load compatibility. Include **Start New** on this screen. If empty, explain that no worlds exist and offer Start New. Select a save to load or access Details/Rename/Delete (confirm destructive actions); distinguish autosaves. Provide Back.
- **Start New (inside Play):** world name, reproducible seed, biome, world size, terrain, climate, resource abundance, rival tribe count, wildlife danger, difficulty and tutorial toggle; advanced settings collapsed by default. Creating a world must never overwrite an existing save without explicit confirmation.
- **Settings:** master/music/effects/ambient/UI volume and mute; graphics preset, internal render resolution scale, texture quality, shadows, foliage, view distance, FPS cap, adaptive quality; touch sensitivity, haptics, UI scale, accessibility, autosave interval and storage controls. Save settings persistently; invalid/unsupported settings must gracefully fall back. Offer Apply, Back, and confirmed Restore Defaults.
- **Exit:** show **Exit OriginFall?** with **Are you sure you want to exit the game?**, **Cancel**, **Exit**. The application only closes after confirmation. Android Back dismisses the dialog first.
- **Credits, Encyclopedia, World Settings:** not main-menu entries. Credits/license notices may be placed in a non-prominent Settings/About subpage if legally required; encyclopedia belongs in-game; world creation settings belong under Play → Start New.
- **Automated acceptance tests:** verify exactly three main-menu buttons; Play opens saved-world listing and Start New; saves are loadable; settings persist after restart; Cancel does not exit; Exit confirms before closing; Android Back navigates safely.

### 15.3 Gameplay HUD and interaction states
- Top: in-game date, weather, time scale, FPS/performance indicator (optional), pause, alert count.
- Resource strip: food-days remaining, clean water-days, firewood-days, population, shelter occupancy, sanitation risk, security, workforce available.
- Bottom build/actions: Inspect, Gather, Build, Assign, Roads, Trade, Technology, Diplomacy, History, World Map.
- Selection: Tap entity for inspector; long-press terrain to start a contextual radial menu; drag polygon/rectangle for work zone; pinch zoom; two-finger rotate; drag pan. Provide alternate buttons for gestures that are difficult on small screens.
- Gather zone flow: Select resource type → draw area → choose labor cap and priority → preview expected travel and output → confirm → jobs queued → workers claim jobs → outputs delivered to accessible storage → status and blockers visible.
- Construction flow: Pick blueprint → ghost placement (green valid, amber blocked) → rotate → show cost/terrain/technology requirements → place foundation → reserve materials → haul → build → commission → operate/maintain.
- Every command has **Pending / Assigned / In Progress / Blocked / Completed / Cancelled** states and a readable cause when blocked.

### 15.4 Accessibility and small-screen behavior
- Touch targets should normally be at least 48dp; avoid hover-only controls; readable text at user-adjustable scale.
- Pause simulation while browsing long encyclopedic screens if the user chooses; support a global pause shortcut.
- Distinguish shortages with text and icons, not color alone; provide reduced animation and reduced effects modes.
- Android Back behavior: close modal → close panel → pause menu → confirm exit.

## 16. Asset library: IDs, variants, geometry and production workflow

### 16.1 Naming and file layout
- Stable IDs: `animal.deer.red`, `plant.oak.common`, `building.stone.hut_round`, `tool.stone.axe`, `resource.wood.log`, `tech.stone.knapping`.
- Suggested scene path: `game/assets/<category>/<id_slug>/<id_slug>.tscn` and imported model `.glb`; source Blender files in `blender/<category>/`.
- Every entry includes `id`, `display_name`, `description`, `era`, `biome_tags`, `tags`, `model`, `collision`, `animations`, `audio`, `variants`, `resource_io`, `interaction_points`, `requirements`, `quality_tier`, `license`, `author`, `source_file`, `version`, `review_status`.
- Production stages: **Concept → Blockout → Low-poly → UV/materials → Rig/animate (if needed) → Export → Import → In-game test → Android profiling → Approved**.
- Each asset needs thumbnail, consistent real-world meter scale, origin/pivot convention, collision proxy, performance classification and at least one gameplay test.

### 16.2 Characters and costumes by era
| Group | Required visual variants | Core props/animation hooks | Simulation usage |
|---|---|---|---|
| Stone Age adults | body proportions, hair, skin, clothing layers, age variants | stone axe, basket, spear, water vessel; walk/gather/carry/rest | hunting, collecting, building, parenting |
| Stone Age children/elders | age silhouettes, simplified costumes | play/learn/slow walk/sit | demographics, knowledge transfer, dependency |
| Farming communities | seasonal garments, mud/dirt variants | hoe, sickle, grain basket, livestock lead | agriculture, herding, milling |
| Bronze/Iron settlements | craftspeople, traders, guards, leaders | furnace tools, shield, cart, scales | metallurgy, commerce, defense |
| Classical/medieval | citizens, nobles, soldiers, officials, healers | writing kit, armor, market goods, medical kit | institutions, conflict, medicine |
| Industrial | factory workers, miners, cleaners, engineers | lantern, shovel, wrench, cart | production, sanitation, infrastructure |
| Modern | civilian clothing, uniforms, emergency services | phone, tools, vehicle interaction | services, transport, government |
| Future | adaptive suits, technicians, astronauts | drones, interfaces, exoskeletons | automation, research, space |

**Character authoring:** Modular heads/hair/clothing, reusable humanoid rig, skeleton LOD, shared animation library, facial expression presets (neutral, fear, joy, anger, fatigue, pain), optional simplified facial rigs on low quality. Do not make every citizen a unique high-poly model. Biological sex and reproductive compatibility are separate from profession, leadership, or worth.

### 16.3 Buildings: detailed functional requirements
| Asset | Inputs | Outputs/services | Failure/maintenance | Prerequisites |
|---|---|---|---|---|
| Lean-to | branches, fiber, labor | 2–4 shelter places | weather damage, cold leakage | basic shelter |
| Round hut | timber, fiber, clay | 4–6 shelter places, warmth | roof decay, fire | timber framing |
| Hearth | wood, tinder | cooked food, warmth | smoke/fire risk | controlled fire |
| Drying rack | food, labor | preserved food | pests, rain spoilage | food preservation |
| Granary | timber, stone, labor | protected food storage | rodents, moisture | storage methods |
| Well | stone, digging labor | groundwater access | contamination, depletion | digging |
| Latrine | timber, labor | waste containment | overflow, contamination | sanitation |
| Healer shelter | herbs, water, healer labor | basic care | insufficient medicine | herbal knowledge |
| Tool workshop | stone, wood, fiber | tools and repairs | tool wear, worker injury | knapping |
| Palisade | timber, labor | raid deterrence | rot, fire, breach | defensive building |
| Watchtower | timber/stone, guards | detection coverage | maintenance, staffing | lookout techniques |
| Pasture fence | wood, labor, grassland | livestock containment | broken fence, overgrazing | animal husbandry |
| Market | traders, goods, routes | exchange and distribution | theft, shortage | barter/trade |
| Sawmill | logs, energy, labor | planks, sawdust | breakdown, accident | saw technology |
| Forge | ore/metal, charcoal, labor | tools, fittings, weapons | fire, fuel shortage | metallurgy |
| Clinic/hospital | staff, water, medicine, power (era-specific) | treatment capacity | disease spread, supply failure | medicine |
| Water treatment | raw water, energy, chemicals (era-specific) | potable water | contamination, equipment failure | sanitation engineering |
| Power station | fuel/renewables, operators | electricity | outage, pollution, damage | power engineering |
| Spaceport | advanced materials, power, trained staff | launch capacity | launch failure, high upkeep | aerospace |

For **every** building, Dot must add: footprint grid/meters; terrain slope tolerance; construction phases; worker slots; material inventory; throughput per simulation tick; access network requirement; operating radius; upgrade path; abandonment/damage states; demolition salvage; cultural/biome visual skins.

### 16.4 Parks, monuments, commercial, industrial, space: catalog depth
- **Parks:** village grove, orchard, flower garden, commons, public square, botanical garden, wildlife preserve, urban green belt, climate restoration park. Mechanics: recreation, local temperature, biodiversity, water use, upkeep, land competition.
- **Commercial:** barter stall, seasonal market, warehouse, caravan depot, port market, guild hall, general store, shopping street, bank, freight exchange, autonomous logistics hub. Mechanics: prices, inventory, delivery, jobs, taxes, theft risk.
- **Industry:** charcoal pit, kiln, pottery workshop, mine, smelter, foundry, textile mill, sawmill, machine shop, refinery, assembly plant, semiconductor fab, robotics plant. Mechanics: inputs, outputs, byproducts, energy, waste, safety.
- **Special:** ancestral shrine, megalith, palace, fortress, amphitheater, university, observatory, museum, world archive, space elevator (future concept). Mechanics: culture, legitimacy, knowledge, tourism, upkeep, strategic importance.
- **Space:** launchpad, mission control, rocket assembly, orbital depot, habitat, lunar base, asteroid refinery, interplanetary port. These are **future roadmap** assets, not Stone Age scope.

## 17. Natural world: species, resources, harvesting and ecology

**Resource categories:** `food.meat`, `food.fish`, `food.fruit`, `food.grain`, `food.vegetable`, `food.milk`, `water.raw`, `water.potable`, `wood.log`, `wood.fuel`, `fiber.plant`, `fiber.animal`, `hide.raw`, `leather`, `bone`, `stone.flint`, `stone.granite`, `stone.limestone`, `clay`, `sand`, `ore.copper`, `ore.tin`, `ore.iron`, `ore.gold`, `coal`, `salt`, `herb.medicinal`, `fertilizer.manure`.

### 17.1 Animals: real and fictional
| Animal | Biome | Harvestable/renewable products | Required interaction | Ecological effect |
|---|---|---|---|---|
| Red deer | temperate forest | meat, hide, bone, antler | tracking/hunting | grazing, predator prey |
| Wild boar | woodland | meat, hide, bone | hunting; injury risk | soil disturbance |
| Bison | grassland | meat, hide, bone | group hunting | grassland grazing |
| Rabbit | meadow | meat, hide, fur | trapping | prey population |
| Goat | hills | milk (domestic), meat, hide, fiber | herding/domestication | overgrazing risk |
| Sheep | grassland | wool, milk, meat, hide | domestication/shearing | pasture pressure |
| Cow/aurochs | plains | milk (domestic), meat, hide, manure | domestication | high feed/water demand |
| Chicken/wild fowl | woodland/farm | eggs, meat, feathers | gathering/domestication | pest consumption |
| Fish (trout/carp) | rivers/lakes | fish meat, bones | fishing | aquatic food web |
| Salmon | cold rivers | fish meat | seasonal fishing | seasonal migration |
| Wolf | forests | hide (if hunted); usually no economic yield | avoidance/defense | predation, livestock risk |
| Bear | mountains/forests | hide, meat (region-dependent) | dangerous hunting | predator/scavenger |
| Bee colony | forest/meadow | honey, wax, pollination | safe harvesting/beekeeping | pollination |
| **Fictional: Mossback Grazer** | wet temperate woodland | meat, dense fiber, manure | domestication research | heavy grazing, seed dispersal |
| **Fictional: Emberhorn** | volcanic upland | tough hide, horn, meat | dangerous tracking | heat-adapted browser |
| **Fictional: Glimmerfin** | deep lake | fish meat, luminescent pigment | specialized fishing | nocturnal aquatic prey |

Fictional species must have a clearly tagged lore status, habitat, trophic role, reproduction, population cap, movement, predation, and resource yields. Avoid treating all animals as inexhaustible loot containers.

### 17.2 Plants, crops and trees
| Plant | Habitat | Yields | Harvest and regeneration | Uses |
|---|---|---|---|---|
| Oak | temperate forest | hardwood logs, acorns, leaf litter | fell for timber; regrows over decades | construction, fuel, wildlife food |
| Pine | boreal/montane | softwood logs, resin, needles | timber harvest, sap collection | structures, pitch, fuel |
| Birch | cool woodland | timber, bark, sap | coppicing/tapping | containers, fuel, crafts |
| Willow | riverbank | flexible branches, bark | pollarding | baskets, simple tools |
| Bamboo | warm wetland | poles, shoots, fiber | cut mature culms | scaffolding, food |
| Reeds | marsh | fiber, thatch, bedding | seasonal cutting | roofs, mats |
| Wild wheat | grassland | grain, straw, seed | seasonal harvest | food, cultivation |
| Barley | semi-arid farmland | grain, straw | farming | staple food, fodder |
| Berry bush | woodland edge | fruit, seeds | seasonal picking | food, preserves |
| Apple tree | temperate orchard | fruit, wood | seasonal fruiting | food, cider (optional) |
| Flax | farmland | fiber, seed, oil | annual crop | clothing, rope |
| Cotton | warm farmland | fiber, seed | cultivated harvest | textiles |
| Medicinal herbs | meadow/forest | herbal materials | careful collection | early healing |
| **Fictional: Starroot** | high plateau | edible tuber, rare pigment | slow regrowth | food, dyes |
| **Fictional: Ironbark Fern** | humid ravine | resilient fiber | limited cutting | advanced natural composites |
| **Fictional: Dawnfruit Vine** | tropical canopy | nutrient-rich fruit | seasonal harvest | food and trade |

Plant simulation must track growth stage, season, soil fertility, moisture, sunlight, temperature tolerance, harvest damage, and seed dispersal. Real species must respect plausible geographic/climatic distributions unless world-generation settings intentionally alter them.

### 17.3 Geological and hydrological resource locations
| Feature | Possible resources | Collection method | Risks and constraints |
|---|---|---|---|
| Limestone cave | limestone, calcite, bat guano, water | mining, gathering | collapse, darkness, wildlife |
| Flint cave/deposit | flint, chert | quarrying | tool wear, access |
| Ore-bearing cave | copper/tin/iron ore (deposit-dependent) | mining | collapse, ventilation, flooding |
| River | freshwater, fish, reeds, clay, alluvial sand, transport | water collection, fishing, dredging | flooding, contamination, current |
| Lake | freshwater, fish, reeds, salt (saline lakes) | fishing, pumping, gathering | seasonal level, eutrophication |
| Mountain | stone, ore veins, alpine herbs, snowmelt | quarrying, mining, foraging | slope, cold, landslides |
| Forest | timber, firewood, mushrooms, berries, herbs, game, resin | logging, foraging, hunting | wildfire, depletion, predator exposure |
| Grassland | wild grain, pasture, small game, clay in suitable soils | harvest, grazing | drought, overgrazing |
| Coast | fish, shellfish, salt, seaweed, sand | fishing, evaporation, gathering | storms, tides, erosion |
| Wetland | reeds, fish, peat (where present), waterfowl | harvesting, trapping | flooding, disease vectors |
| Desert | stone, salt, isolated mineral deposits, oasis water | quarrying, mining, oasis gathering | heat, dehydration |
| Volcanic region | basalt, obsidian, sulfur, geothermal heat | quarrying, mining | eruptions, toxic gas |

**Geology rule:** A biome or feature does not guarantee every resource. Generate geological deposits from regional geology and hydrology; rivers transport sediment; ore veins have finite stocks. Caves are spatial locations, not universal resource generators.

### 17.4 Resource lifecycle and depletion
- Stocks have quantity, quality, accessibility, ownership, contamination and replenishment rules.
- Trees regrow over time; wild animal populations reproduce and migrate; fish stocks respond to overfishing; mines deplete; groundwater replenishes according to recharge.
- Food and hides can spoil; logs can decay; metal tools wear; water can be contaminated.
- Extraction may generate byproducts, waste, noise, habitat loss, or erosion.
- Collection yield example: `min(available_stock, base_rate × skill_factor × tool_factor × health_factor × terrain_factor × weather_factor × travel_efficiency × work_hours)`; exact factors are balance data, not hard-coded assumptions.

## 18. Blueprints: concrete recipe and dependency specifications

### 18.1 Stone Age recipe starter pack (illustrative balancing units)
| Blueprint ID | Materials | Workstation / skill | Output | Use |
|---|---|---|---|---|
| `tool.stone.hand_axe` | 2 flint, 1 labor unit | knapping | 1 hand axe | general cutting |
| `tool.stone.axe` | 1 stone head, 1 branch, 1 fiber binding | tool workshop | 1 stone axe | wood harvesting |
| `tool.stone.pickaxe` | 1 stone head, 1 hardwood shaft, 2 fiber | workshop | 1 pickaxe | soft-rock extraction |
| `tool.stone.spear` | 1 branch, 1 flint point, 1 fiber | workshop | 1 spear | hunting/defense |
| `tool.fiber.rope` | 3 plant fiber | handcraft | 1 rope | construction/tools |
| `tool.fiber.basket` | 4 reeds/fiber | weaving | 1 basket | hauling |
| `tool.clay.pot` | 3 clay, 1 fuel | kiln | 1 vessel | water/food storage |
| `building.lean_to` | 8 branches, 5 fiber, 6 labor | open ground | 1 shelter | warmth/sleep |
| `building.hearth` | 5 stone, 2 fuel, 2 labor | open ground | 1 hearth | cooking/heating |
| `building.drying_rack` | 5 branches, 3 fiber, 4 labor | open ground | 1 rack | food preservation |
| `building.storage_pit` | 4 labor, 2 wood | suitable soil | 1 store | basic storage |
| `building.palisade_segment` | 8 logs, 4 fiber, 5 labor | construction zone | 1 segment | defense |

Recipes must declare crafting duration, consumed vs reusable inputs, tool durability, outputs/byproducts, skill progression, worker safety, transport and storage volume. The game must explain missing ingredients and blocked prerequisites.

### 18.2 Technology progression: prerequisites and effects
| Technology | Prerequisites | Unlocks | Simulation impact |
|---|---|---|---|
| Controlled fire | fire discovery | hearth, cooking | calories, warmth, fire risk |
| Stone knapping | access to suitable stone | cutting tools, spear tips | gathering productivity |
| Cordage | fiber collection | rope, traps, bindings | construction/hunting |
| Food preservation | controlled fire, storage | drying rack, smoking | reduced spoilage |
| Pottery | clay, controlled firing | pots, sealed storage | water/food storage |
| Animal husbandry | animal familiarity, pasture | pens, herding | renewable animal products |
| Cultivation | seed knowledge, fertile soil | plots, crop storage | settled food production |
| Irrigation | agriculture, water management | canals, pumps (later) | yield stability |
| Copper metallurgy | ore discovery, high-temperature firing | copper tools | advanced craft |
| Bronze metallurgy | copper, tin, alloying | bronze tools/arms | durability and output |
| Iron smelting | iron ore, furnace technology | iron tools | stronger tools |
| Sanitation engineering | water/waste understanding | drains, treatment | lower disease exposure |
| Steam power | metallurgy, pressure engineering | steam machinery | industrial production |
| Electricity | scientific/industrial prerequisites | power grid, motors | urban services |
| Computing | electronics, mathematics | automation systems | productivity and control |
| Advanced robotics | computing, precision manufacturing | robotic production | automated labor |
| Orbital engineering | rocketry, materials science | stations, orbital logistics | space expansion |

**Knowledge diffusion:** Discovery belongs to people/institutions and can be shared, taught, stolen, forgotten or rediscovered. Possessing a blueprint does not guarantee local materials, equipment or qualified labor.

## 19. Simulation design: citizens, households, jobs, factions and consequences

### 19.1 Citizen state machine
States: **Sleep → Satisfy urgent needs → Work/learn/travel → Socialize/rest → Sleep** with interruptions for danger, illness, childbirth, combat and evacuation. Every decision must be constrained by available information and physical reachability. Character attributes: stable identity, age, kinship, health, nutrition, hydration, temperature exposure, fatigue, morale, occupation, inventory, residence, current goal, relationships and recent memory.

### 19.2 Needs and demographic model
- Food/water demand depends on age, activity, temperature and health; consumption draws from accessible stocks.
- Housing capacity affects exposure, comfort, privacy and family formation; it does not instantaneously spawn citizens.
- Sanitation depends on waste generation, disposal, potable water access, crowding and medical capacity.
- Reproduction uses adult eligibility, partner choice, biological fertility and gestation; children require years of care before entering the workforce.
- The initial 30-person founding population has limited genetic diversity; external migration/gene flow is important for long-term realism.
- Mortality and injury result from multiple risks; no single trait guarantees survival.

### 19.3 Jobs and task allocation
`JobDefinition`: ID, eligible skills, minimum tools, workplace, resource inputs, expected output, hazards, wage/obligation model, priority, travel constraints. Assignments are **requests**, not absolute mind control. Citizens may refuse or fail due to illness, danger, loyalty, personal goals or missing prerequisites. Workers reserve resource claims and destination storage to avoid duplicate harvesting.

### 19.4 Relationship and political systems
- Track trust, affection, attraction, jealousy, friendship, rivalry, obligations, family ties and partnership agreements among **adult** characters.
- Infidelity, discovery, reconciliation, separation, inheritance and scandals have culturally contingent consequences.
- Tribal chief selection can consider competence, reputation, strength, persuasion, family support and political institutions; no trait guarantees partners or obedience.
- Rulers, ministers, soldiers, officers, spies, merchants and criminals have goals and loyalties. Orders may be disobeyed; information may leak; investigations may fail.
- Outcomes such as rebellion, war, execution, exile, or reconciliation must follow causal systems, legal institutions and agent decisions, not scripted inevitabilities.

### 19.5 Homeland continuity rules and edge cases
- Original homeland `founding_year = 0`, `main_homeland = true` until at least year 150.
- At year ≥150, player may voluntarily designate a descendant settlement that meets eligibility criteria; migration alone does not auto-transfer control.
- Main camp captured: attempt escape/evacuation with available people, routes, transport and portable goods; resources left behind are lost to player control.
- If survivors successfully establish a successor camp, the game continues in recovery mode; knowledge persists only where surviving agents/records retain it.
- If no viable protected survivors or recoverable successor remain, game over. Save a world-history epilogue and allow restart/load.
- Define tests for: population zero; main camp captured with survivors; camp liberated; successor transfer at year 149 vs 150; remote colony independent; homeland abandoned voluntarily; all surviving citizens incapacitated.

## 20. Android-scale technical architecture and performance targets

### 20.1 Runtime layers
1. **Simulation core** (headless testable): seeded RNG, fixed ticks, world state, resources, citizens, settlements, factions, diplomacy.
2. **Spatial world**: hierarchical tiles/chunks, biomes, navigation, resource deposits, water, weather.
3. **Persistence**: schema-versioned snapshots + compact event history; migrations between schema versions; atomic save and recovery.
4. **Presentation**: Godot scene streaming, LODs, GPU instancing, animation simplification, UI and audio.
5. **Build/release**: reproducible import/export scripts, unit/integration tests, Android packaging, CI artifact retention.

### 20.2 Simulation levels of detail
| Level | Active area | Frequency/detail | Examples |
|---|---|---|---|
| L0 | camera vicinity | frequent individual movement/animation | gathering, carrying, construction |
| L1 | same settlement/region | scheduled citizen jobs and needs | households, stocks, patrols |
| L2 | distant settlements | aggregated daily/weekly economics | production, migration, trade |
| L3 | distant continents | strategic periodic updates | diplomacy, population, research |

State promotion/demotion must conserve people, goods, money, and historical events. No duplicate entities or free resources when a region is loaded/unloaded.

### 20.3 Initial **provisional** performance acceptance targets
- Target baseline: test on a real mid-range Android device and at least one lower-end Android device.
- Prototype goal: stable 30 FPS on baseline device with Balanced graphics in a small populated region; track 1% low FPS and frame-time spikes.
- Define device-specific memory budgets after profiling; never promise planet-scale full-detail simulation on a phone.
- Avoid loading all `.glb` models or high-resolution textures at startup; use streaming and material sharing.
- Record: average/1% low FPS, CPU/GPU frame time, RAM peak, load time, save time, battery/thermal observations, APK size.

### 20.4 Data schema example (illustrative JSON)
```json
{
  "id": "animal.deer.red",
  "type": "animal",
  "display_name": "Red Deer",
  "biomes": ["temperate_forest", "meadow"],
  "needs": {"water_per_day": 2, "food_per_day": 3},
  "yields": [
    {"resource": "food.meat", "min": 8, "max": 16},
    {"resource": "hide.raw", "min": 1, "max": 1},
    {"resource": "bone", "min": 2, "max": 5}
  ],
  "harvest": {"requires": ["tool.stone.spear"], "skill": "hunting"},
  "renewal": "population_reproduction",
  "asset": "res://assets/animals/red_deer/red_deer.glb",
  "status": "planned"
}
```
Units and balance values above are placeholders and must be standardized in a units specification before implementation.

### 20.5 Save-file minimum manifest
`schema_version`, `game_version`, `world_seed`, `world_generation_version`, `simulation_tick`, `calendar_year`, `active_homeland_id`, `founding_homeland_id`, `settlements`, `population`, `resources`, `knowledge`, `factions`, `relationships`, `diplomacy`, `world_chunks`, `historical_events`, `checksum`. Use temp-write + validation + atomic replace, keep backups, and test loading old saves.

## 21. Godot and Blender deliverables and automated QA

### 21.1 Dot's per-asset deliverable checklist
- Original `.blend` or documented licensed source.
- Exported `.glb`, Godot scene, thumbnail, material setup, collider, metadata JSON, LOD variants where necessary.
- One visual test in Godot and one tested placement/interact scenario.
- Measured memory and rendering impact on Android, with screenshot and build ID.

### 21.2 Automated tests
- Same seed + same inputs produces the same deterministic simulation results for a defined tick count.
- Gathering consumes deposit stocks, produces correct inventory, respects tool durability and capacity.
- Workers cannot deliver more resources than they harvested; no double booking of materials.
- Housing and sanitation affect needs/disease risk, with no immediate magical population creation.
- Children age and adults die; genealogical links remain consistent; no invalid self-parenting.
- Migration transfers citizens and carried goods exactly once; settlement counts remain conserved.
- Research unlocks blueprints but does not create free buildings or materials.
- Factions can reject orders and autonomous tribes advance without player input.
- Main homeland succession cannot occur before year 150; escape and game-over paths are tested.
- Save/load round-trip and crash recovery preserve the state and versioned schema.
- Android build must install, launch, display main menu, create a world, save, load and exit without a crash.

### 21.3 CI and release gates
- **On push to `main`:** validate project files and data schemas, run headless simulation tests, import Godot assets, build debug APK, upload artifacts.
- **On version tag:** run full tests, export signed release APK with GitHub Secrets, verify signature and package ID, publish release artifact only after success.
- Store signing credentials in GitHub Secrets, never in the repository. Preserve an offline backup of the permanent signing key.
- Record Godot version, export template version, Android SDK/build-tools versions, build commit SHA and APK checksum in release notes.
- Keep **main** as the development branch unless user explicitly changes the policy.

## 22. Prioritized production backlog and definition of done

| ID | Priority | Deliverable | Completion proof |
|---|---|---|---|
| OF-001 | P0 | Godot project boots on Android | installable APK and launch test |
| OF-002 | P0 | Main menu and new-world flow | navigation tests, seed persisted |
| OF-003 | P0 | Terrain chunk generator | repeatable seed and chunk load tests |
| OF-004 | P0 | Touch camera and selection | device gesture verification |
| OF-005 | P0 | 30 founding adults | demographics and identity tests |
| OF-006 | P0 | Food/water/shelter needs | simulated survival tests |
| OF-007 | P0 | Timber/stone/food collection zones | end-to-end worker and inventory test |
| OF-008 | P0 | Stone axe/pickaxe/tool wear | yield and durability tests |
| OF-009 | P0 | Huts, hearth, storage, latrine | construction and maintenance tests |
| OF-010 | P0 | One autonomous neighboring tribe | hands-off simulation test |
| OF-011 | P0 | Save/load and backup | round-trip and corruption recovery |
| OF-012 | P0 | Debug APK via GitHub Actions | downloadable passing CI artifact |
| OF-013 | P1 | Wildlife and vegetation ecology | replenishment/depletion tests |
| OF-014 | P1 | Births, aging, families | multi-generation simulation tests |
| OF-015 | P1 | Migration and daughter settlement | population/resource conservation |
| OF-016 | P1 | Technology exchange and trade | knowledge transfer test |
| OF-017 | P1 | Homeland 150-year transfer | eligibility boundary tests |
| OF-018 | P1 | Conquest, escape, rebuild, game over | scenario integration tests |
| OF-019 | P2 | Government, factions, dynasties | autonomous political scenarios |
| OF-020 | P2 | Espionage and warfare | strategic simulation tests |
| OF-021 | P3 | Industrial, modern, future content | separate milestone acceptance |

### Definition of done for any feature
A feature is **done** only if its data definition, runtime implementation, UI integration (where relevant), automated tests, Android smoke test, save compatibility, documentation and measurable performance impact are reviewed. Status labels: `planned`, `in_progress`, `implemented_unverified`, `tested`, `blocked`.

## 23. Required companion documents Dot should derive from this plan
1. `docs/GAME_DESIGN.md` — player experience, world rules, balancing and progression.
2. `docs/ARCHITECTURE.md` — scene graph, simulation APIs, threading, persistence and LOD boundaries.
3. `docs/CONTENT_SCHEMA.md` — authoritative resource/asset/blueprint JSON schemas and units.
4. `docs/ASSET_MANIFEST.md` — asset-by-asset source, export, status and license.
5. `docs/TECH_TREE.md` — dependency graph, discovery/diffusion and unlock conditions.
6. `docs/TEST_PLAN.md` — deterministic scenarios, performance device matrix and smoke tests.
7. `docs/ROADMAP.md` — backlog IDs, dependencies, ownership and acceptance criteria.
8. `docs/CONTINUITY.md` — what exists, what was tested, what remains, known defects and next action.
9. `docs/BUILDING_CATALOG.md` — detailed costs, capacities, IO and placement rules.
10. `docs/ECOLOGY_CATALOG.md` — animals, plants, geological deposits, biomes, replenishment.

## 24. Decisions to confirm before production locking
- The **30-person start (10 male, 20 female)** is confirmed; whether all 30 are adults is currently assumed for the prototype.
- Define the initial map size and number of rival tribes from actual Android performance testing.
- Define exact calendar scale (days per tick, seasons, year length) before demographic tuning.
- Confirm whether the game should simulate time while the app is closed; default proposal: **no offline progression**, to prevent surprise game over.
- Confirm how much godlike intervention is allowed; default: no magical forced loyalty, peace or reproduction.
- Confirm whether fictional species are present at game start or appear in special biomes/later eras.
- Confirm official brand assets, package ID and signing identity before first public release.

## 25. Resource ecosystem expansion (planning)

See [OriginFall — 10,000+ Resource Ecosystem](docs/resource_ecosystem.md) for the separate approved resource planning document. The 30-category allocation totals **11,350** target resource types; all content counts are proposed, not implemented. The existing vision, milestones and definition of done remain unchanged.
