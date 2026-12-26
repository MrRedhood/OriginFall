# OriginFall — Vehicles, Shot 03 of 03: Final Integrated Systems and Canonical Registry

**Status:** Final vehicle-category planning deliverable; **not implementation**. **Registry:** 226 original unbranded vehicle archetypes, `VEH-000001`–`VEH-000226`, with no missing or duplicate IDs. **Vehicle planning category closes after this file.**

## 1. Non-negotiable design contract

1. Vehicles exist as owned or shared physical assets; each occupies a location, has condition, operator or authorized autonomy, energy, cargo, mission and maintenance status.
2. All vehicle production consumes materials, staffed manufacturing capacity, power, tools, knowledge and time; no vehicles unlock automatically with elapsed years.
3. Vehicles transport **actual cargo and passengers** between reachable locations. No instant inventory transfer disguised as a vehicle trip.
4. Working equipment changes the world: tractor tillage changes soil, harvesters remove crop biomass, cranes move construction loads, tankers transfer liquids, boats fish or move cargo, rockets transfer orbital payloads.
5. All designs are original; mechanical archetypes may reference real-world engineering, but no company names, logos, copied model names or distinctive branded styling.
6. Historical constraints matter: primitive boats require rivers and woodworking; cars require roads, fuel and repair networks; aircraft need flight infrastructure; space vehicles need orbital engineering.
7. Fictional advanced vehicles are labeled speculative; no unsupported perpetual motion, infinite energy, instant teleportation or zero-cost propulsion.
8. Near-field and far-field simulations use the same conservation ledgers and deterministic event sequence.

## 2. Canonical vehicle data schema

```yaml
vehicle_archetype:
  id: VEH-000001
  display_name: original generic name
  family: human_powered
  era: prehistoric
  research_prerequisites: []
  building_id: BLD-XXXXXX  # reconcile with building registry
  materials: {timber_kg: 0, steel_kg: 0}
  work_hours: 0
  dimensions_m: [0, 0, 0]
  mass_empty_kg: 0
  max_payload_kg: 0
  passenger_seats: 0
  crew_requirements: []
  route_modes: []
  terrain_tags: []
  powertrain: {type: human, energy_resource: food, capacity: 0}
  performance: {max_speed_kmh: 0, safe_speed_kmh: 0, acceleration_mps2: 0}
  maintenance: {wear_per_km: 0, service_parts: [], service_interval_km: 0}
  attachments: []
  work_orders: []
  animation_set: []
  lod_meshes: [L0, L1, L2]
  original_design_reference: none
```

**Schema values above are placeholders, not actual physical statistics.** Use per-vehicle ranges from Shots 1 and 2, and verify each variant before production. Each instantiated vehicle also needs unique instance ID, owner, current health, cargo manifest, fuel state, assigned task and position.

## 3. Vehicle state machine

`UNBUILT → ASSEMBLY → INSPECTION → AVAILABLE → RESERVED → LOADING → EN_ROUTE → UNLOADING → AVAILABLE`

Alternate transitions: `EN_ROUTE → WAITING_FOR_ROUTE`, `EN_ROUTE → BREAKDOWN`, `BREAKDOWN → TOWED`, `AVAILABLE → SERVICE`, `SERVICE → AVAILABLE`, `ANY_SAFE_STATE → RETIRED → RECYCLED`.

**Rules:** reserve cargo at origin before departure; decrement source inventory when physically loaded; increment destination only after unloading. If interrupted, the cargo stays on the vehicle and is never duplicated. Passengers can board only at safe accessible locations; boarding time consumes simulation time.

## 4. Autonomous citizen transport AI

| Agent | Perception | Decision | Action |
|---|---|---|---|
| Farmer | crop stage, field, equipment availability | choose till/seed/harvest | assign tractor and implement or harvester |
| Driver | road state, cargo, fuel, shift | accept reachable delivery | drive, refuel, load and unload |
| Mechanic | wear, parts stock, shop queue | prioritize unsafe vehicles | inspect, repair, test |
| Fleet dispatcher | demand, depots, congestion | match jobs to vehicle capacity | reserve vehicle and route |
| Ship captain | draft, currents, weather, berths | accept safe voyage | sail, dock, load |
| Train controller | track blocks, signals, timetables | allocate rail slots | authorize departures |
| Pilot | weather, runway, airspace, fuel | plan safe flight | taxi, takeoff, cruise, land |
| Veterinary handler | animal fatigue, feed, injuries | approve safe animal traction | rest, feed, treat, harness |
| Space mission planner | orbital windows, delta-v, life support | choose feasible trajectory | launch, dock, transfer |
| Emergency dispatcher | injuries, fire, flood, road access | prioritize response | deploy ambulance, fire truck or rescue boat |

### Dispatch cost (abstract, tunable)

`job_score = priority_weight + deadline_urgency - travel_time_penalty - energy_cost_penalty - wear_penalty - route_risk_penalty - unmet_crew_penalty`.

**Safety is a hard gate, not a soft score:** an inaccessible route, insufficient energy reserve, unqualified crew or incompatible cargo must invalidate assignment.

## 5. Terrain and infrastructure compatibility

| Network | Segments / requirements | Vehicle families | Typical blockers |
|---|---|---|---|
| Footpath | passable slope, bridge width | humans, cycles, pack animals | steep cliffs, mud, flooding |
| Dirt road | traction, width, axle load | carts, motorcycles, tractors, trucks | deep ruts, washouts, bridge limits |
| Paved road | lanes, intersections, speed restrictions | cars, buses, trucks | congestion, closures, accidents |
| Farm field | crop stage, soil moisture, implement width | tractors, harvesters | soil compaction, wet fields, narrow rows |
| Rail | continuous track, gauge, signaling, platforms | locomotives, railcars | broken track, occupied block, power outage |
| River/canal | depth, current, lock, bridge clearance | barges, ferries, boats | shallow water, closed lock, strong current |
| Ocean | draft, wave/ice conditions, ports | ships, subs | storms, shoals, ice, port capacity |
| Air | airspace, weather, runway/helipad | planes, helicopters, drones | storm, insufficient runway, no landing site |
| Subsea | safe depth, navigation, docking, tether | submarines, ROVs | pressure, terrain, oxygen/energy |
| Orbit/space | launch windows, propellant, docking ports | rockets, spacecraft | insufficient delta-v, thermal/crew constraints |

## 6. Resource, energy and manufacturing ledger

| Resource | Origin | Consumers | Storage / risk |
|---|---|---|---|
| Timber | forestry and sawmills | carts, early ships, wagons | moisture and fire |
| Iron and steel | ore mining, smelting, steelworks | chassis, rails, hulls, machinery | corrosion and embodied energy |
| Aluminum | mining and refining | aircraft, bicycles, lightweight bodies | high electricity demand |
| Rubber | plants or chemical industry | tires, seals | aging and wear |
| Copper | mines and refining | motors, wiring, electronics | theft, corrosion, shortages |
| Glass | silica and glassworks | windscreens, instruments | breakage |
| Textiles and composites | fibers and chemical plants | sails, seats, airframes | weathering and repair |
| Coal and wood fuel | mining/forestry | steam transport | emissions and fire |
| Liquid fuels | petroleum refining or synthetic processes | combustion engines, aircraft, ships | storage, fire, spills |
| Electricity | generation and grid | electric cars, rail, charging | grid capacity and outages |
| Hydrogen | industrial energy production | fuel-cell transport | pressurized/cryogenic storage |
| Rocket propellant | specialized industrial chain | launchers and spacecraft | finite mass, hazardous handling |
| Feed and water | farms and wells | draft animals | welfare and fatigue |

**Inventory invariant:** `total_after = total_before + production - consumption - losses`, with every conversion and spill recorded. Fuel is not free; electricity requires generating capacity and transmission.

## 7. Farm and industrial work-order recipes

| Work order | Compatible machine | Required attachment / inputs | State change | Accounting |
|---|---|---|---|---|
| Plow | ox + ard, tractor + plow | draft power, plow, field | tilled soil | energy/feed, soil disturbance |
| Seed | tractor + drill, hand seeder | seeds, field | planted cells | seeds deducted |
| Irrigate | pump/reel trailer | water, power | soil moisture rises | water withdrawn from source |
| Fertilize | spreader or manual labor | manure/approved fertilizer | soil nutrients increase | stock depleted, runoff risk |
| Harvest wheat | reaper, combine | ripe wheat, header | crop biomass decreases | grain/straw transferred to bins |
| Harvest potatoes | digger | mature tubers, trailer | tubers removed | potatoes + field residue |
| Harvest cotton | picker | mature cotton | fiber removed | cotton inventory credited |
| Harvest forage | forage harvester | forage crop | fodder cut and chopped | fodder credited |
| Bale hay | tractor + baler | dry cut hay | hay compressed | bales credited, energy used |
| Log transport | forestry hauler | felled logs, access route | logs moved | source and destination ledgers |
| Mine loading | excavator + truck | extracted ore | ore loaded | cargo and stock ledger |
| Construct building | crane, mixer, truck | steel, concrete, workers | build progress | material consumption and wear |
| Fish commercially | fishing boat | crew, nets, fuel, viable fish stock | fish caught | ecosystem fish stock reduced |
| Trade across sea | cargo ship | cargo, port, crew, fuel | cargo moves port-to-port | ton-km, tariffs, losses |
| Evacuate citizens | bus, ferry, ambulance | passenger capacity, safe route | citizens relocated | boarding/arrival tracked |
| Launch satellite | rocket + payload | propellant, launchpad, crew | satellite enters trajectory | propellant and mission risk |

## 8. Safety, accidents and environmental consequences

- **Accidents:** risk increases with excessive speed, poor maintenance, low visibility, untrained operators, fatigue, hazardous weather and infrastructure defects. Do not imply every accident is preventable or always fatal.
- **Traffic:** congestion forms at bottlenecks; vehicles obey stopping distances and lane rules where relevant; pedestrians and wildlife receive collision avoidance.
- **Fire and spills:** fuel tanker incidents may contaminate land/water and require emergency response. Do not provide hazardous handling procedures.
- **Noise and emissions:** combustion transport affects local air quality; electric vehicles shift some impacts to power generation and material supply chains.
- **Land use:** roads fragment habitats, rail creates barriers, shipping affects waterways, farm vehicles compact soil, aircraft create noise.
- **Animal welfare:** pack/draft animals need rest, feed, water, humane loads and care; they cannot work indefinitely.
- **Space debris:** orbital traffic must track debris risk, safe separation and disposal where technology permits.

## 9. Android / Godot 4 / Blender asset and simulation contract

**Planning targets, not tested guarantees:** keep vehicle visuals and physical simulation scalable across Android hardware.

| LOD | Camera proximity | Geometry target | Animation | Logic |
|---|---|---|---|---|
| L0 | interactable nearby | typically 3k–25k triangles; large ships/aircraft may exceed with budget | wheel/track/rotor/propeller/door/cargo, damage | individual full state |
| L1 | visible mid-range | 500–5k triangles | limited moving parts | individual or route segment |
| L2 | distant | impostor or tiny mesh | minimal | deterministic route token |
| L3 | offscreen | no geometry | none | aggregated fleets, exact manifests |

**Pipeline:** original concept art → orthographic reference → Blender high-poly → optimized mesh → UV/material baking → rig/pivots → collision proxies → Godot import → animation state graph → Android profiling → correctness test. Interiors load on demand. Texture compression, material variants, instancing and occlusion are platform-dependent and must be measured.

### Standard asset deliverables per vehicle

- 4-view original silhouette sheet, era variants, wear states, paint palette and no manufacturer marks.
- Scale sheet, bounding box, pivots, wheel/track/sail/rotor/propeller animation points.
- Functional compartments: seats, cargo volume, tank capacity, implement couplers, doors, lights and gauges as relevant.
- 3D mesh L0/L1/L2, baked materials, collision geometry and rig/animation clips.
- Audio categories: engine, wheel, horn, sail, propeller, rotor, mechanical work and ambient; historically appropriate.
- Runtime manifest linking vehicle ID to manufacturing recipe, energy system, work orders and UI descriptions.

## 10. Era progression

| Era | Mobility technologies | Typical vehicle families | Unlocking research / staffed facility |
|---|---|---|---|
| Prehistoric | carrying, rafts, sledges | foot, drag, reed craft | tool experimentation camp |
| Neolithic | animal traction, dugout boats | pack systems, canoes | animal breeding station, boatyard |
| Bronze/Iron Age | wheels, axles, roads, sails | ox carts, wagons, sailboats | wheelwright, navigation school |
| Classical/medieval | larger hulls, harnesses, roads | carriages, galleys, merchant ships | road engineering yard, shipyard |
| Early modern | ocean navigation, experimental submersibles | sailing fleets, diving bells | navigation academy, experimental dock |
| Industrial | steam, precision cycles, combustion | bicycles, locomotives, early cars | mechanical research lab, engine works |
| Modern | mass production, aviation, electronics | cars, trucks, tractors, planes, submarines | automotive/aviation research institutes |
| Near future | batteries, autonomy, electric flight | robotic tractors, electric ferries, shuttles | autonomy and energy laboratories |
| Future | advanced rail, orbital logistics | maglev, spacecraft, hydrogen transport | advanced transport and orbital engineering centers |
| Far future | speculative high-energy systems | deep-space cruisers, advanced cargo | advanced physics research complex |

## 11. User interface and player controls

- **Vehicle card:** original name, type, speed, energy, wear, cargo, driver, owner, assigned job, destination, ETA and maintenance status.
- **Fleet view:** filter by category, idle/busy/repair, fuel, operator, load, location and urgency.
- **Task assignment:** select job → choose eligible vehicle → preview route, estimated resource consumption, crew and time → dispatch.
- **Field view:** highlight implement compatibility and crop readiness; a tractor alone must not show an impossible harvest action.
- **Logistics map:** route capacities, port congestion, rail block occupancy, charging/fueling depots and bottlenecks.
- **Research view:** locked vehicles show required research building, researchers, materials and discovery prerequisites.
- **Android UX:** touch-friendly contextual controls, low-clutter cards, accessible text sizing, limited simultaneous particle effects and scalable animation quality.

## 12. Deterministic acceptance tests

- [ ] 240 canonical vehicle IDs exist exactly once across Shots 1 and 2.
- [ ] A vehicle cannot be constructed without research, materials, facility and workers.
- [ ] An empty-fuel vehicle cannot complete a trip unless externally towed or supplied.
- [ ] A cargo manifest is never duplicated during interruption, loading, unloading or LOD switching.
- [ ] A tractor cannot harvest wheat without an appropriate harvesting implement; a combine can.
- [ ] Harvesting reduces actual crop biomass and credits corresponding grain and residue.
- [ ] Water tankers cannot transfer more water than carried or available at source.
- [ ] Passenger and animal welfare constraints limit legal/safe loading.
- [ ] A boat cannot cross dry terrain without a suitable amphibious capability.
- [ ] A train cannot enter an occupied single-track block without authorization.
- [ ] A plane cannot land at an unsuitable airstrip; weather and runway requirements apply.
- [ ] A submarine respects pressure/depth and crew life-support constraints.
- [ ] A rocket consumes propellant and follows orbital transfer rules.
- [ ] Offscreen trip fuel, ETA, cargo, wear and arrival match near-field simulation.
- [ ] Vehicles use original unbranded visuals and names; no copied commercial design language.
- [ ] Breakdown, traffic, accidents and environmental effects are bounded and logged.
- [ ] Performance budgets are measured on representative Android hardware before production.

## 13. Canonical registry — all 226 vehicles

| ID | Archetype | Family | Source |
|---|---|---|---|
| `VEH-000001` | Foot courier litter | Human-powered | Shot 1 |
| `VEH-000002` | Drag sledge | Human-powered | Shot 1 |
| `VEH-000003` | Log roller hauler | Human-powered | Shot 1 |
| `VEH-000004` | Hand barrow | Human-powered | Shot 1 |
| `VEH-000005` | Wheelbarrow | Human-powered | Shot 1 |
| `VEH-000006` | Cargo handcart | Human-powered | Shot 1 |
| `VEH-000007` | Kick scooter | Human-powered | Shot 1 |
| `VEH-000008` | Wooden balance bicycle | Cycles | Shot 1 |
| `VEH-000009` | High-wheel pedal cycle | Cycles | Shot 1 |
| `VEH-000010` | Safety bicycle | Cycles | Shot 1 |
| `VEH-000011` | Cargo bicycle | Cycles | Shot 1 |
| `VEH-000012` | Mountain bicycle | Cycles | Shot 1 |
| `VEH-000013` | Road racing bicycle | Cycles | Shot 1 |
| `VEH-000014` | Electric commuter bicycle | Cycles | Shot 1 |
| `VEH-000015` | Electric cargo tricycle | Cycles | Shot 1 |
| `VEH-000016` | Adaptive handcycle | Cycles | Shot 1 |
| `VEH-000017` | Solar-assisted utility cycle | Cycles | Shot 1 |
| `VEH-000018` | Pack travois | Animal-drawn | Shot 1 |
| `VEH-000019` | Donkey pack saddle | Animal-drawn | Shot 1 |
| `VEH-000020` | Ox cart | Animal-drawn | Shot 1 |
| `VEH-000021` | Horse wagon | Animal-drawn | Shot 1 |
| `VEH-000022` | Passenger carriage | Animal-drawn | Shot 1 |
| `VEH-000023` | Mule mountain cart | Animal-drawn | Shot 1 |
| `VEH-000024` | Horse-drawn tram | Animal-drawn | Shot 1 |
| `VEH-000025` | Camel freight caravan cart | Animal-drawn | Shot 1 |
| `VEH-000026` | Reed raft | Watercraft | Shot 1 |
| `VEH-000027` | Log raft | Watercraft | Shot 1 |
| `VEH-000028` | Dugout canoe | Watercraft | Shot 1 |
| `VEH-000029` | Outrigger canoe | Watercraft | Shot 1 |
| `VEH-000030` | River sailboat | Watercraft | Shot 1 |
| `VEH-000031` | Oared galley | Watercraft | Shot 1 |
| `VEH-000032` | Coastal fishing boat | Watercraft | Shot 1 |
| `VEH-000033` | Ocean merchant sailing ship | Watercraft | Shot 1 |
| `VEH-000034` | River barge | Watercraft | Shot 1 |
| `VEH-000035` | Steam paddle ferry | Watercraft | Shot 1 |
| `VEH-000036` | Diesel fishing trawler | Watercraft | Shot 1 |
| `VEH-000037` | Container cargo ship | Watercraft | Shot 1 |
| `VEH-000038` | Oil product tanker | Watercraft | Shot 1 |
| `VEH-000039` | LNG carrier | Watercraft | Shot 1 |
| `VEH-000040` | Passenger ferry | Watercraft | Shot 1 |
| `VEH-000041` | Rescue lifeboat | Watercraft | Shot 1 |
| `VEH-000042` | Hydrofoil commuter | Watercraft | Shot 1 |
| `VEH-000043` | Electric river ferry | Watercraft | Shot 1 |
| `VEH-000044` | Autonomous survey vessel | Watercraft | Shot 1 |
| `VEH-000045` | Diving bell | Underwater | Shot 1 |
| `VEH-000046` | Hand-cranked submersible | Underwater | Shot 1 |
| `VEH-000047` | Diesel-electric submarine | Underwater | Shot 1 |
| `VEH-000048` | Nuclear-powered submarine | Underwater | Shot 1 |
| `VEH-000049` | Scientific research submersible | Underwater | Shot 1 |
| `VEH-000050` | Remotely operated underwater vehicle | Underwater | Shot 1 |
| `VEH-000051` | Autonomous underwater glider | Underwater | Shot 1 |
| `VEH-000052` | Undersea cargo pod | Underwater | Shot 1 |
| `VEH-000053` | Steam road tractor | Road motor | Shot 1 |
| `VEH-000054` | Early petrol motorcycle | Road motor | Shot 1 |
| `VEH-000055` | Early petrol automobile | Road motor | Shot 1 |
| `VEH-000056` | Early delivery van | Road motor | Shot 1 |
| `VEH-000057` | City motorcycle | Road motor | Shot 1 |
| `VEH-000058` | Electric scooter | Road motor | Shot 1 |
| `VEH-000059` | Commuter hatchback | Road motor | Shot 1 |
| `VEH-000060` | Family sedan | Road motor | Shot 1 |
| `VEH-000061` | Utility pickup | Road motor | Shot 1 |
| `VEH-000062` | Off-road utility vehicle | Road motor | Shot 1 |
| `VEH-000063` | City bus | Road motor | Shot 1 |
| `VEH-000064` | Intercity coach | Road motor | Shot 1 |
| `VEH-000065` | Delivery box truck | Road motor | Shot 1 |
| `VEH-000066` | Heavy articulated truck | Road motor | Shot 1 |
| `VEH-000067` | Fuel road tanker | Road motor | Shot 1 |
| `VEH-000068` | Water tanker truck | Road motor | Shot 1 |
| `VEH-000069` | Fire engine | Road motor | Shot 1 |
| `VEH-000070` | Ambulance | Road motor | Shot 1 |
| `VEH-000071` | Electric compact car | Road motor | Shot 1 |
| `VEH-000072` | Hydrogen fuel-cell bus | Road motor | Shot 1 |
| `VEH-000073` | Autonomous electric shuttle | Road motor | Shot 1 |
| `VEH-000074` | Modular freight convoy pod | Road motor | Shot 1 |
| `VEH-000075` | Animal-drawn ard plow | Agricultural | Shot 1 |
| `VEH-000076` | Horse-drawn reaper | Agricultural | Shot 1 |
| `VEH-000077` | Steam traction plow engine | Agricultural | Shot 1 |
| `VEH-000078` | Small utility tractor | Agricultural | Shot 1 |
| `VEH-000079` | Row-crop tractor | Agricultural | Shot 1 |
| `VEH-000080` | Heavy field tractor | Agricultural | Shot 1 |
| `VEH-000081` | Combine harvester | Agricultural | Shot 1 |
| `VEH-000082` | Forage harvester | Agricultural | Shot 1 |
| `VEH-000083` | Rice transplanter | Agricultural | Shot 1 |
| `VEH-000084` | Seed drill | Agricultural | Shot 1 |
| `VEH-000085` | Crop sprayer vehicle | Agricultural | Shot 1 |
| `VEH-000086` | Baler | Agricultural | Shot 1 |
| `VEH-000087` | Electric orchard tractor | Agricultural | Shot 1 |
| `VEH-000088` | Autonomous field rover | Agricultural | Shot 1 |
| `VEH-000089` | Modular robotic harvester | Agricultural | Shot 1 |
| `VEH-000090` | Mine hand-pushed wagon | Rail | Shot 1 |
| `VEH-000091` | Steam freight locomotive | Rail | Shot 1 |
| `VEH-000092` | Steam passenger train | Rail | Shot 1 |
| `VEH-000093` | Diesel freight locomotive | Rail | Shot 1 |
| `VEH-000094` | Electric commuter train | Rail | Shot 1 |
| `VEH-000095` | Metro subway train | Rail | Shot 1 |
| `VEH-000096` | High-speed electric train | Rail | Shot 1 |
| `VEH-000097` | Battery regional train | Rail | Shot 1 |
| `VEH-000098` | Maglev express | Rail | Shot 1 |
| `VEH-000099` | Hot-air balloon | Air | Shot 1 |
| `VEH-000100` | Hydrogen airship | Air | Shot 1 |
| `VEH-000101` | Early biplane | Air | Shot 1 |
| `VEH-000102` | Single-engine bush plane | Air | Shot 1 |
| `VEH-000103` | Passenger turboprop aircraft | Air | Shot 1 |
| `VEH-000104` | Jet passenger airliner | Air | Shot 1 |
| `VEH-000105` | Heavy cargo airplane | Air | Shot 1 |
| `VEH-000106` | Civilian helicopter | Air | Shot 1 |
| `VEH-000107` | Agricultural crop aircraft | Air | Shot 1 |
| `VEH-000108` | Quadrotor survey drone | Air | Shot 1 |
| `VEH-000109` | Heavy lift delivery drone | Air | Shot 1 |
| `VEH-000110` | Electric vertical-lift air taxi | Air | Shot 1 |
| `VEH-000111` | Solar high-altitude glider | Air | Shot 1 |
| `VEH-000112` | Hydrogen regional aircraft | Air | Shot 1 |
| `VEH-000113` | Horse-drawn supply wagon | Military | Shot 1 |
| `VEH-000114` | Armored wheeled scout vehicle | Military | Shot 1 |
| `VEH-000115` | Armored personnel carrier | Military | Shot 1 |
| `VEH-000116` | Main battle tank | Military | Shot 1 |
| `VEH-000117` | Self-propelled artillery carrier | Military | Shot 1 |
| `VEH-000118` | Jet fighter aircraft | Military | Shot 1 |
| `VEH-000119` | Multirole combat aircraft | Military | Shot 1 |
| `VEH-000120` | Military transport helicopter | Military | Shot 1 |
| `VEH-000121` | Uncrewed reconnaissance aircraft | Military | Shot 1 |
| `VEH-000122` | Futuristic defensive rover | Military | Shot 1 |
| `VEH-000123` | Sounding rocket | Space | Shot 1 |
| `VEH-000124` | Orbital launch rocket | Space | Shot 1 |
| `VEH-000125` | Crewed orbital capsule | Space | Shot 1 |
| `VEH-000126` | Reusable orbital booster | Space | Shot 1 |
| `VEH-000127` | Lunar surface rover | Space | Shot 1 |
| `VEH-000128` | Pressurized planetary rover | Space | Shot 1 |
| `VEH-000129` | Orbital cargo tug | Space | Shot 1 |
| `VEH-000130` | Reusable spaceplane | Space | Shot 1 |
| `VEH-000131` | Interplanetary transport ship | Space | Shot 1 |
| `VEH-000132` | Fusion-powered deep-space cruiser | Space | Shot 1 |
| `VEH-000133` | Asteroid mining vessel | Space | Shot 1 |
| `VEH-000134` | Planetary landing shuttle | Space | Shot 1 |
| `VEH-000135` | Autonomous hover cargo skiff | Futuristic | Shot 1 |
| `VEH-000136` | Amphibious modular explorer | Futuristic | Shot 1 |
| `VEH-000137` | Hydrogen long-haul tractor | Futuristic | Shot 1 |
| `VEH-000138` | Robotic underground freight pod | Futuristic | Shot 1 |
| `VEH-000139` | Magnetic-levitation cargo sled | Futuristic | Shot 1 |
| `VEH-000140` | Electric amphibious rescue craft | Futuristic | Shot 1 |
| `VEH-000141` | Autonomous forestry hauler | Futuristic | Shot 1 |
| `VEH-000142` | High-altitude airship freighter | Futuristic | Shot 1 |
| `VEH-000143` | Vacuum-tube passenger pod | Futuristic | Shot 1 |
| `VEH-000144` | Autonomous icefield crawler | Futuristic | Shot 1 |
| `VEH-000145` | Folding city bicycle | Cycles | Shot 2 |
| `VEH-000146` | Recumbent touring tricycle | Cycles | Shot 2 |
| `VEH-000147` | Electric delivery quadricycle | Cycles | Shot 2 |
| `VEH-000148` | Bamboo utility bicycle | Cycles | Shot 2 |
| `VEH-000149` | Motorized cargo tricycle | Road motor | Shot 2 |
| `VEH-000150` | Touring motorcycle | Road motor | Shot 2 |
| `VEH-000151` | Off-road trail motorcycle | Road motor | Shot 2 |
| `VEH-000152` | Electric urban moped | Road motor | Shot 2 |
| `VEH-000153` | Three-wheeled passenger taxi | Road motor | Shot 2 |
| `VEH-000154` | Compact utility microcar | Road motor | Shot 2 |
| `VEH-000155` | Luxury touring limousine | Road motor | Shot 2 |
| `VEH-000156` | Accessible low-floor van | Road motor | Shot 2 |
| `VEH-000157` | Refrigerated food truck | Road motor | Shot 2 |
| `VEH-000158` | Livestock transport truck | Road motor | Shot 2 |
| `VEH-000159` | Cement mixer truck | Road motor | Shot 2 |
| `VEH-000160` | Waste collection truck | Road motor | Shot 2 |
| `VEH-000161` | Mobile crane truck | Road motor | Shot 2 |
| `VEH-000162` | Road grader | Road motor | Shot 2 |
| `VEH-000163` | Tracked bulldozer | Road motor | Shot 2 |
| `VEH-000164` | Hydraulic excavator | Road motor | Shot 2 |
| `VEH-000165` | Forklift loader | Road motor | Shot 2 |
| `VEH-000166` | Electric warehouse tug | Road motor | Shot 2 |
| `VEH-000167` | Rotary tiller attachment | Agricultural | Shot 2 |
| `VEH-000168` | Moldboard plow attachment | Agricultural | Shot 2 |
| `VEH-000169` | Disc harrow attachment | Agricultural | Shot 2 |
| `VEH-000170` | Potato digger | Agricultural | Shot 2 |
| `VEH-000171` | Sugarcane harvester | Agricultural | Shot 2 |
| `VEH-000172` | Cotton picker | Agricultural | Shot 2 |
| `VEH-000173` | Olive shaker harvester | Agricultural | Shot 2 |
| `VEH-000174` | Precision vegetable planter | Agricultural | Shot 2 |
| `VEH-000175` | Autonomous milking cart | Agricultural | Shot 2 |
| `VEH-000176` | Irrigation reel trailer | Agricultural | Shot 2 |
| `VEH-000177` | Coracle river skiff | Watercraft | Shot 2 |
| `VEH-000178` | Fishing catamaran | Watercraft | Shot 2 |
| `VEH-000179` | Car ferry | Watercraft | Shot 2 |
| `VEH-000180` | Harbor tugboat | Watercraft | Shot 2 |
| `VEH-000181` | Dredging vessel | Watercraft | Shot 2 |
| `VEH-000182` | Firefighting vessel | Watercraft | Shot 2 |
| `VEH-000183` | Icebreaker ship | Watercraft | Shot 2 |
| `VEH-000184` | Research oceanographic ship | Watercraft | Shot 2 |
| `VEH-000185` | Sail-powered cargo clipper | Watercraft | Shot 2 |
| `VEH-000186` | Floating river ambulance | Watercraft | Shot 2 |
| `VEH-000187` | Tourist observation submarine | Underwater | Shot 2 |
| `VEH-000188` | Seabed cable repair ROV | Underwater | Shot 2 |
| `VEH-000189` | Underwater farm service drone | Underwater | Shot 2 |
| `VEH-000190` | Deep ocean mineral survey probe | Underwater | Shot 2 |
| `VEH-000191` | Narrow-gauge timber train | Rail | Shot 2 |
| `VEH-000192` | Rail maintenance trolley | Rail | Shot 2 |
| `VEH-000193` | Double-deck commuter train | Rail | Shot 2 |
| `VEH-000194` | Intermodal freight train | Rail | Shot 2 |
| `VEH-000195` | Automated airport people mover | Rail | Shot 2 |
| `VEH-000196` | Hydrogen regional railcar | Rail | Shot 2 |
| `VEH-000197` | Training glider | Air | Shot 2 |
| `VEH-000198` | Firefighting water bomber | Air | Shot 2 |
| `VEH-000199` | Air ambulance plane | Air | Shot 2 |
| `VEH-000200` | Search and rescue tiltrotor | Air | Shot 2 |
| `VEH-000201` | Uncrewed crop mapping glider | Air | Shot 2 |
| `VEH-000202` | Supersonic passenger transport | Air | Shot 2 |
| `VEH-000203` | Tracked armored recovery vehicle | Military | Shot 2 |
| `VEH-000204` | Armored bridge-layer | Military | Shot 2 |
| `VEH-000205` | Field medical evacuation carrier | Military | Shot 2 |
| `VEH-000206` | Maritime patrol aircraft | Military | Shot 2 |
| `VEH-000207` | Coastal patrol cutter | Military | Shot 2 |
| `VEH-000208` | Uncrewed mine-clearing ground rover | Military | Shot 2 |
| `VEH-000209` | Orbital communications satellite | Space | Shot 2 |
| `VEH-000210` | Weather observation satellite | Space | Shot 2 |
| `VEH-000211` | Reusable cargo lander | Space | Shot 2 |
| `VEH-000212` | Asteroid prospecting probe | Space | Shot 2 |
| `VEH-000213` | Orbital habitat transfer ferry | Space | Shot 2 |
| `VEH-000214` | Lunar regolith excavator | Space | Shot 2 |
| `VEH-000215` | Mars cargo hauler | Space | Shot 2 |
| `VEH-000216` | Deep-space science telescope tug | Space | Shot 2 |
| `VEH-000217` | Electric canal freight robot | Futuristic | Shot 2 |
| `VEH-000218` | Self-driving municipal snowplow | Futuristic | Shot 2 |
| `VEH-000219` | Urban vertical farm delivery pod | Futuristic | Shot 2 |
| `VEH-000220` | Solar desert exploration buggy | Futuristic | Shot 2 |
| `VEH-000221` | Flood-resilient floating bus | Futuristic | Shot 2 |
| `VEH-000222` | Modular mountain cable pod | Futuristic | Shot 2 |
| `VEH-000223` | Automated ore shuttle | Futuristic | Shot 2 |
| `VEH-000224` | Smart disaster relief crawler | Futuristic | Shot 2 |
| `VEH-000225` | Floating windfarm service drone | Futuristic | Shot 2 |
| `VEH-000226` | Cryogenic habitat logistics sled | Futuristic | Shot 2 |

## 14. Final audit and handoff

**Vehicle planning is now closed after exactly three files.** Shot 1: 144 archetypes; Shot 2: 82 additional archetypes; Shot 3: integrated operations and registry. **Total: 226 unique vehicle archetypes.**

**Known production-stage gaps:** individual validated mass/dimension/efficiency figures, per-vehicle finalized BOM, exact building-ID reconciliation, vehicle-specific collision/rig data, historical verification, source-backed performance ranges and target-device benchmarks. These are intentionally identified rather than fabricated.

**Next planning category:** await user guidance. Do not create a fourth vehicle file or start actual game implementation without explicit authorization.