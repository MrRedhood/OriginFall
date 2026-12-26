# OriginFall — Building Construction & Location System

**Status: planning specification, 26 December 2026.** Based on Aman's submitted design. All numeric examples are provisional game-balancing estimates, not validated real-world engineering specifications. No game code, scenes, assets or APKs are authorized at this stage.

## 1. Functional structures and placement

Every building must specify construction materials (canonical resource IDs), location constraints (terrain, soil, water, elevation, climate, infrastructure and resources), labor (skills, tools and technology), construction stages, operating requirements (employees, energy, water, raw materials, maintenance and transport), and environmental effects (pollution, noise, waste, deforestation, soil degradation and ecological changes).

A building's function is distinct from its architectural design and construction recipe. A house can serve the same function in a Stone Age mud-and-timber design, ancient fired-brick design or modern concrete design. Earlier architectural methods remain available where knowledge, materials and conditions permit.

| Site factor | Effect |
|---|---|
| Terrain slope | Leveling, retaining works or specialized foundations may be needed. |
| Soil bearing capacity | Weak soil may need deeper or reinforced foundations. |
| Groundwater | High groundwater complicates excavation and waterproofing. |
| Flood risk | Floodplain construction may require elevation or protection. |
| Earthquake risk | Requires suitable structural engineering. |
| Climate | Snow, wind, humidity and temperature affect materials and design. |
| Resource proximity | Affects material transport cost and availability. |
| Road access | Affects delivery and access by workers. |
| Water access | Supports agriculture, industry, sanitation and settlement growth. |
| Electricity | Required by many industrial and modern facilities. |
| Land ownership | May need purchase, permission or government authority. |
| Zoning | May restrict residential, industrial or hazardous construction. |
| Environmental restrictions | Protected ecosystems may prohibit or limit development. |

Factors can affect cost, construction time, safety and long-term productivity rather than acting as universal prohibitions. Modern engineering may permit a marshland structure that an earlier civilization cannot build.

## 2. Material families across eras

| Era | Representative materials |
|---|---|
| Stone Age | Branches, logs, reeds, grasses, hides, clay, mud, stone, bone, natural fibers |
| Neolithic | Timber, wattle, daub, adobe, thatch, fieldstone, lime |
| Bronze Age | Mud and fired bricks, dressed stone, timber, gypsum plaster, bronze fittings |
| Iron Age | Fired bricks, stone, iron nails, timber beams, lime mortar, ceramic tiles |
| Classical | Lime-based concrete-like materials, masonry, marble, timber, glass, lead, iron |
| Medieval | Timber framing, stone blocks, fired bricks, lime mortar, slate, roof tiles |
| Early modern | Bricks, cut stone, timber, iron hardware, glass, lime plaster |
| Industrial | Structural iron, steel, mass-produced bricks, Portland cement, concrete, glass |
| Modern | Reinforced concrete, structural steel, engineered timber, insulation, polymers, electrical wiring |
| Advanced modern | High-performance concrete, composites, smart glass, advanced alloys |
| Space Age | Lightweight alloys, composites, radiation shielding and pressure-resistant structures |
| Far future | Advanced engineered materials, automated fabrication and speculative materials |

Historical availability concerns technology and knowledge, not arbitrary removal of older methods. These families are examples; individual recipes must refer to verified canonical catalog entries and suitable resource grades.

## 3. Initial building catalog

Sixty illustrative building examples, not production-ready definitions. Quantities express representative sizes and remain provisional; each future recipe needs dimensions, system, units, grades, substitutes, waste and exact resource IDs. Use kilograms (kg), cubic meters (m³), square meters (m²), liters (L), tonnes or pieces, validating conversions against resource properties.

### A. Primitive and early settlement buildings

| Building | Example materials | Suitable location |
|---|---|---|
| Leaf shelter | 20–50 kg branches, 10–25 kg leaves | Dry woodland, sheltered ground |
| Grass hut | 100–250 kg poles, 80–180 kg grass | Grassland, well-drained ground |
| Hide tent | 30–80 kg poles, 6–15 prepared hides | Open, reasonably level terrain |
| Wattle-and-daub hut | 300–700 kg timber, 0.8–2 m³ clay-rich daub, 100–250 kg thatch | Dry, stable soil near timber and clay |
| Mud-brick house | 2,000–5,000 adobe bricks, 0.5–1.5 m³ mortar | Dry or moderately dry climate |
| Stone cottage | 8–20 tonnes stone, 1–3 m³ mortar, 0.5–2 m³ timber | Stable rocky or well-drained ground |
| Timber longhouse | 8–20 m³ timber, 500–1,500 kg roofing material | Woodland, stable ground |
| Granary | 2–5 m³ timber, 1–3 tonnes masonry, roofing material | Elevated, dry, pest-resistant location |
| Communal fire shelter | 0.5–2 tonnes stone, 0.5–1.5 m³ timber | Central settlement, fire-safe clearance |
| Primitive watchtower | 3–8 m³ timber, rope, stone anchors | Elevated position with clear sightlines |

Account for exposure, decay, fire risk and local construction knowledge.

### B. Agriculture and livestock buildings

| Building | Example materials | Suitable location |
|---|---|---|
| Farmhouse | 5,000–12,000 bricks, 2–5 m³ timber, roofing | Near farmland, above flood level |
| Barn | 10–30 m³ timber, 2–8 tonnes masonry, roofing | Near fields and accessible roads |
| Grain silo | 15–40 tonnes concrete, 2–8 tonnes steel | Stable ground, near grain production and transport |
| Greenhouse | 1–5 tonnes steel/aluminum, 200–1,000 m² glazing or panels | Good sunlight, water access |
| Irrigation pumping station | 5–20 tonnes concrete, pumps, pipes, electrical equipment | Near a reliable water source |
| Dairy barn | 10–30 tonnes masonry/concrete, 3–10 tonnes steel, plumbing | Near pasture, water and feed |
| Poultry house | 2–10 tonnes masonry, timber/steel, ventilation | Well-drained land, separated from sensitive uses |
| Sheep shelter | 2–8 m³ timber, roofing, fencing | Near grazing land |
| Aquaculture facility | Tanks or lined ponds, pipes, pumps, filtration equipment | Reliable water supply, suitable water quality |
| Agricultural machinery shed | 10–40 tonnes steel, 20–80 m³ concrete, roofing | Near fields and road access |

Agricultural suitability includes surrounding productive land, feed, grazing and transport, not just the structure's footprint.

### C. Mining and resource extraction buildings

| Building | Example materials | Suitable location |
|---|---|---|
| Surface quarry shelter | Timber/steel supports, roofing, storage bins | Accessible stone deposit |
| Underground mine entrance | Timber/steel supports, drainage, ventilation equipment | Accessible underground mineral deposit |
| Mine headframe | 10–100 tonnes structural steel, reinforced foundations | Above a suitable mine shaft |
| Ore processing plant | 100–500 tonnes concrete, 30–150 tonnes steel, machinery | Near mines, transport, water and energy |
| Clay extraction yard | Storage shelters, drainage, basic equipment | Clay-rich deposit |
| Logging camp | 5–20 m³ timber, roofing, tool storage | Near harvestable forest |
| Sawmill | 20–80 tonnes concrete, 10–50 tonnes steel, machinery | Near timber supply and transport |
| Oil drilling facility | Steel structures, drilling equipment, piping, foundations | Suitable petroleum reservoir |
| Salt evaporation works | Clay-lined or engineered ponds, channels, pumps | Suitable saline water and evaporation conditions |
| Sand and gravel processing yard | Concrete pads, steel conveyors, screens | Near viable aggregate deposits |

Extraction requires a valid accessible natural source, not merely a building. A facility confers access and capacity, and a deposit provides finite or regenerating stock. Processing facilities instead require transported inputs.

### D. Manufacturing and industrial buildings

| Building | Example materials | Suitable location |
|---|---|---|
| Pottery workshop | 2,000–5,000 bricks, timber, kiln materials | Near clay, fuel and water |
| Brick kiln | 5,000–20,000 refractory/ordinary bricks, kiln fittings | Near clay and fuel, away from dense housing |
| Blacksmith workshop | Stone/brick masonry, iron fittings, forge, chimney | Near fuel and metal supply |
| Medieval forge | 5–15 tonnes masonry, 1–3 tonnes metal fittings | Near trade routes and fuel |
| Textile mill | 100–500 tonnes masonry/concrete, 20–100 tonnes steel, machinery | Near workforce, energy and transport |
| Cement plant | Large concrete/steel structures, kiln, crushers, conveyors | Near limestone and other feedstocks, major transport access |
| Steelworks | Refractory materials, concrete, structural steel, furnaces | Near bulk transport, water, energy and raw materials |
| Automobile factory | Reinforced concrete, structural steel, machinery, electrical systems | Large industrial land with road/rail access |
| Electronics factory | Controlled-environment construction, specialized electrical/HVAC systems | Reliable electricity, clean water, skilled labor |
| Semiconductor fabrication plant | High-specification cleanrooms, vibration control, ultrapure water systems | Very stable site, abundant utilities, specialized infrastructure |

Facilities require workers, equipment, transportation, utilities, appropriate feedstocks and energy to operate. Completion alone cannot produce goods. Resolve bootstrap dependencies (for example, brick-production capacity before large brick kilns) through era-appropriate alternative methods.

### E. Residential and commercial buildings

| Building | Example materials | Suitable location |
|---|---|---|
| Brick house | 8,000–20,000 bricks, mortar, roofing, timber/steel | Stable residential land |
| Two-story masonry house | 15,000–35,000 bricks, mortar, structural supports | Stable ground, road access |
| Apartment building | Concrete, steel, masonry, glass, plumbing, electrical systems | Urban land with utilities |
| High-rise residential tower | Reinforced concrete/steel, glazing, elevators, fire systems | High-capacity foundations and urban infrastructure |
| Small market stall | 100–500 kg timber, fabric/roofing | Accessible pedestrian or trade route |
| General store | 5,000–15,000 bricks, timber/steel, roofing | Near residential demand |
| Shopping center | Concrete, steel, glass, electrical and HVAC systems | High-accessibility commercial district |
| Warehouse | Steel or timber frame, foundations, roofing | Near roads, ports or industrial areas |
| Hotel | Concrete/masonry, steel, glass, plumbing, furnishings | Near transport and visitor demand |
| Office tower | Concrete/steel, glazing, elevators, HVAC | Dense commercial center with strong infrastructure |

### F. Public, military and infrastructure buildings

| Building | Example materials | Suitable location |
|---|---|---|
| Village meeting hall | Timber, stone/brick, roofing | Accessible settlement center |
| Schoolhouse | Timber/masonry, roofing, furnishings | Near residential population |
| Hospital | Concrete/steel, plumbing, power, medical infrastructure | Accessible location with reliable utilities |
| Temple | Timber, stone, bricks, decorative materials | Culturally appropriate and accessible site |
| Castle | Large quantities of stone, timber, lime mortar, iron fittings | Defensible elevated or strategically important terrain |
| City wall | Stone/brick/concrete, mortar, gates | Settlement perimeter or strategic chokepoint |
| Barracks | Masonry/concrete, timber/steel, utilities | Near military infrastructure |
| Fire station | Concrete/masonry, steel, vehicle facilities | Near roads and service coverage area |
| Water treatment plant | Concrete tanks, pipes, pumps, filtration equipment | Near water supply and distribution network |
| Power station | Concrete, steel, generators, specialized equipment | Depends on generation type and energy source |

## 4. Alternative recipes for one building function

| Method | Principal materials | Advantages | Disadvantages |
|---|---|---|---|
| Wattle and daub | Timber, branches, clay, straw | Cheap, accessible | Weathering, maintenance |
| Adobe | Clay-rich soil, sand, straw | Low manufacturing requirements | Prolonged moisture damage without protection |
| Timber frame | Logs, planks, wooden joints, fasteners | Flexible, relatively fast | Fire, pests, rot |
| Stone masonry | Stone, mortar, timber | Durable | Heavy and labor-intensive |
| Fired-brick masonry | Bricks, mortar, timber/steel | Durable, modular | Requires brick production |
| Reinforced concrete | Cement, aggregates, water, steel reinforcement | High structural capacity | Energy-intensive production |
| Engineered timber | Laminated timber, connectors, insulation | Efficient prefabrication | Specialized manufacturing |
| Prefabricated modular | Factory-produced panels, frames, connectors | Rapid site assembly | Industrial supply chains |

Cement is a binder, not concrete itself. Distinguish it from aggregates, water, reinforcement and finished concrete; likewise distinguish clay, adobe, fired bricks and refractory bricks. Reuse stable canonical resource IDs, use compatible substitutions only, and do not duplicate entries merely for a new building.

## 5. Site assessment

| Result | Meaning | Example |
|---|---|---|
| Suitable | Important requirements met | Watermill at a river with usable flow and elevation difference |
| Conditional | Possible with additional work, technology, cost or a material/utility connection | House on weak soil requiring engineered foundation |
| Prohibited | Essential requirement absent or legal/environmental restriction prevents work | Mine without an accessible required deposit |

Example proposed brick factory: clay deposit 2 km away (favorable), water available, fuel transport available, poor road access (connection recommended), too close to housing (pollution conflict), flat stable terrain. Overall **conditional** unless a legally binding rule makes it prohibited. Assessment must explain each constraint and mitigation, and revalidate before committing the site. Track construction feasibility separately from long-term operating suitability.

## 6. Construction stages and quantities

| Stage | Work | Typical resources |
|---|---|---|
| Survey | Assess terrain, soil and constraints | Equipment, labor |
| Site preparation | Clear vegetation, level terrain, excavate | Tools, machinery, fuel |
| Foundation | Footings and supports | Stone, concrete, timber, reinforcement |
| Structural frame | Load-bearing elements | Timber, bricks, stone, steel |
| Enclosure | Walls, floors, roof | Bricks, mortar, panels, roofing |
| Utilities | Water, drainage, power, ventilation | Pipes, cables, equipment |
| Finishing | Doors, windows, plaster, furnishings | Glass, timber, finishes |
| Commissioning | Inspect, test, prepare operation | Skilled labor, testing equipment |

Primitive structures may need only 2–3 stages; complex facilities need additional specialist stages. Use stage dependencies with permitted parallel work, delivered/reserved/consumed materials, equipment, weather, workforce and knowledge constraints. Progress is limited by the necessary bottleneck.

Illustrative brick-house recipe (not a validated bill of materials):

| Resource | Quantity |
|---|---:|
| Fired clay bricks | 12,000 pieces |
| Cement | 1,800 kg |
| Sand | 6,000 kg |
| Crushed stone | 4,000 kg |
| Steel reinforcement | 500 kg |
| Timber | 1.5 m³ |
| Roof tiles | 1,200 pieces |
| Glass | 12 m² |
| Water | 4,000 L |

For a single work package, T = W_required / P_effective, where W_required is labor-hours and P_effective is labor-hours achieved per in-game hour. Zero productivity pauses work, not an infinite or negative timer. Total duration depends on stage dependencies and resources, not a naive sum if tasks can overlap. Productivity depends on skills, tools, equipment, weather, access and coordination. Consume materials progressively and conserve delivered, retained, consumed, salvaged and wasted quantities.

## 7. Future datasets and identity model

Separate datasets, not one monolithic table. Names below are planned schema families, **not present or implemented datasets**.

| Dataset | Responsibility |
|---|---|
| building_definitions | Stable building identities, functions, capacities, eras |
| building_construction_recipes | Multiple methods and design variants |
| building_material_requirements | Exact canonical resources, quantities, grades, units, substitutions and waste |
| building_location_rules | Terrain, soil, climate, accessible deposits, land, infrastructure and zoning |
| building_construction_stages | Dependency graph, labor, tools, time and materials |
| building_operations | Inputs, outputs, workforce, utilities, throughput and capacity |
| building_maintenance | Wear, repair, deterioration and replacements |
| building_upgrade_paths | Compatible renovation, conversion and expansion |
| building_asset_manifest | Godot/Blender asset families, LODs and animations |
| building_environmental_effects | Pollution, noise, waste, habitat and soil effects |

Illustrative YAML, IDs are not validated entries:

```yaml
building_id: BLD_RES_000001
name: Fired-Brick Cottage
category: residential
era: medieval
construction_recipe: RECIPE_BRICK_COTTAGE_01
location:
  max_slope_degrees: 12
  requires_stable_ground: true
  flood_protection_required_if_exposed: true
  road_access: preferred
construction:
  requires_foundation: true
  labor_hours: 1200
  material_recipe_id: MAT_BRICK_COTTAGE_01
operation:
  household_capacity: 5
  maintenance_required: true
assets:
  model_family: residential_brick_cottage
  architectural_variants: supported
  lod_levels: 4
```

Separate a functional building type, architectural design, recipe/version, persistent individual instance/site and visual asset family. Use stable identifiers, validate units and references, track data maturity, and preserve instance identity and recipe versions across saves. Resolve resource references against the consolidated name index and validated detailed IDs; do not mistake numeric source cross-reference IDs for runtime IDs.

## 8. Simulation invariants

- No resources from nowhere: materials originate only in valid deposits, plants, animals, production, inventories or trade.
- No instant transport: material and labor access require valid logistics, distance and time.
- No universal recipes: available materials and technology determine eligible alternatives.
- No automatic production: completed facilities still require operational inputs.
- No permanent invulnerability: wear, disasters, maintenance and replacement matter.
- No arbitrary location bonuses: measurable factors drive productivity.
- No camera/visual dependency: construction and operation continue offscreen on the authoritative simulation clock.
- No duplicate resources: all recipes refer to the canonical catalog.
- No unrestricted upgrades: structural compatibility, foundation and technology matter.
- No unnecessary 3D duplication: modular asset families and render LOD reuse where appropriate.

Respect the simulation/rendering contract in [the architecture specification](../architecture/originfall_simulation_rendering_instructions.md). Render progress from read-only authoritative snapshots, including distant aggregate progression and save/load continuity. Never let appearance, FPS or camera affect actual resource or labor balances.

## 9. Scaling and later implementation

Target 10,000+ meaningful building definitions, not 10,000 cosmetically renamed assets or independent systems. Structure: building function → architectural design → construction recipe → location rules → operating requirements → reusable 3D asset family. A raised timber granary, masonry grain warehouse and industrial silo share storage functionality but differ in materials, climate, capacity, preservation and technology.

Future catalog batches start with primitive shelters, early houses, storage and settlement infrastructure. For each, provide dimensions, exact materials, location and mitigation requirements, construction stages, labor, knowledge, operational capacity, maintenance, environmental effects and asset needs. Then expand by functional categories and appropriate eras.

### Acceptance gates when development is authorized

- Verify unique definitions, units, exact canonical resource/recipe/technology references, data-version compatibility, valid stage dependency graph and reachable early-era supply chains.
- Test suitable, conditional and prohibited placement, including absent deposits, weak soil, flood risk, and additional work changing eligibility. The same rules apply to autonomous tribes and player settlements.
- Test material conservation through reservation, delivery, progressive consumption, pause, cancellation and recovery; no double spending, teleportation or stock creation.
- Test stage dependencies, zero workforce, skill/tool/weather variations, operational input shortages, degradation, maintenance and guarded upgrades.
- Test offscreen/far-vs-near equivalence, fixed-tick progression, unchanged results across rendering settings, saving/reloading mid-construction, and deterministic replay where practical.
- Test mobile touch placement, transparent site assessments, modular resource/asset loading and performance on actual Android devices; measure rather than assume viability.

Planning coverage: 60 representative examples, six groups, eight example construction methods, thirteen site factors, eight general construction stages and ten proposed dataset families. These examples and provisional quantities are not completed gameplay or validated engineering recipes.
