# OriginFall — Mobility & Transport Final Integration Blueprint

**Planning stage; not implemented.** Companion to six MOB catalog shots, 5,490 facility variants. These are parameterized variants of reusable facility archetypes; they are not 5,490 unique art models.

## Coverage by domain

| Domain | Functional variants |
|---|---:|
| Bus and coach transit | 500 |
| Rail and metro | 520 |
| Aviation and airports | 540 |
| Parking and curbside | 480 |
| Roadways and junctions | 520 |
| Pedestrian and cycling | 480 |
| Maritime and waterways | 500 |
| Freight and supply chain | 270 |
| Public services and safety | 240 |
| Energy and transport utilities | 240 |
| Advanced future transit | 240 |
| Accessibility and civic amenities | 240 |
| Construction and maintenance | 240 |
| Historic and low technology mobility | 240 |
| Regulation and commerce | 240 |
| **Total** | **5,490** |

## 1. Network graph and demand
Each transport facility owns a stable graph node and typed connections: foot, bicycle, road, rail, air, inland water, sea, or future offworld links. Paths obey mode compatibility, transfer time, travel cost, congestion, closures, geography and accessibility. Citizens choose trips for jobs, schools, shopping, healthcare, migration and leisure. Cargo trips originate at actual inventories and end at actual consumers. Unserved demand creates queues or changes destination choices.

## 2. Capacity and scheduling
Model arrivals, departures, berth/platform/gate occupation, parking space turnover, boarding/alighting dwell time, timetable adherence, dispatch headway, crew availability, breakdowns and peak-hour loads. High-capacity facilities need more land, staff, vehicles, utilities and budget. Do not instantly teleport passengers or cargo between facilities.

## 3. Complete core facility checklist
- Bus: village stops, urban shelters, school stops, BRT lanes, depots, driver shifts, passenger shelters, ticketing, accessibility, coach terminals, electric charging, vehicle maintenance.
- Rail: halts, terminals, platforms, sidings, depots, yards, signaling, interlocking, crossings, substations, freight handling, metro and high-speed networks, safe pedestrian connections.
- Airports: runways, taxiways, aprons, stands, hangars, passenger terminal, cargo terminal, ATC, navigation, weather services, fire/rescue, fuel/charging, customs where appropriate, access road/rail and baggage simulation.
- Parking: bicycle racks, motorcycles, cars, buses, freight trucks, park-and-ride, garages, accessibility spaces, charging bays, loading/unloading and emergency access. Occupancy cannot exceed capacity.
- Roads: footpaths through expressways, intersections, bridges, tunnels, ramps, drains, pavement condition, traffic control, signage, lane priority, maintenance and winter services.
- Ports: ferries, fishing docks, shipyards, passenger ports, container/bulk terminals, river locks, navigable channels, depth and tide restrictions, fuel and shore power.
- Freight: grain silos, warehouses, cold chain, mail/parcel, market distribution, hazardous cargo isolation, customs and transfer nodes.
- Civic: sanitation, water fountains, shade, shelters, seating, accessibility, emergency response, policing, transit information and repair.
- Future: autonomous fleets, drone cargo, maglev, vertical takeoff, offworld pads and orbital terminals only after actual technology and power prerequisites.

## 4. Dependencies on existing catalogs
`INF-` roads, rail, bridges, ports and airports remain authoritative where already specified; `MOB-` profiles define a wider contextual facility/capacity registry. Map duplicates by `canonical_facility_ref` before implementation. `BLD-` remains the building registry; `VEH-` vehicle fleet; `ENG-` energy, fuel and charging; `WTR-` drainage and water; `LGT-` external illumination; `CRP-` agriculture and harvest logistics. Do not duplicate actual resources when facilities overlap.

## 5. Citizen behavior and economics
Citizens can walk, cycle, use public transport, drive, board boats or fly when affordable, available and safe. Timetables and fares affect route choice; workers commute, vehicles refuel and park, and deliveries move real goods. Each facility tracks construction cost, upkeep, staffing, depreciation, capacity, energy demand, revenue where appropriate, noise and pollution. Public transit can be subsidized and need not turn a profit.

## 6. Safety and physical constraints
Aircraft require runway/landing performance and airspace clearance; trains need continuous compatible tracks and signaling; ships need navigable depth; road vehicles need compatible surfaces and bridges with adequate load rating. Emergency access, evacuation, disabled access, fire suppression and hazardous cargo segregation are required. Extreme weather, storms, flooding, landslides, snow and outages can close routes.

## 7. Exterior-only rendering and nighttime cities
No explorable interiors or room furnishings. Render exterior shells, platforms, outdoor queues, road traffic, loading areas, construction and visible vehicles. Interior tasks and ticket halls can be represented by abstract activity slots. At night windows switch emissive colors based on power and schedule; streetlights and signal lights use emissive meshes, with only a small budget of nearby real lights. Low-end Android uses texture atlases, mesh instancing, HLOD, culling, region streaming, population aggregation and simulation ticks that decrease with distance.

## 8. QA and acceptance scenarios
1. A village citizen walks to a stop, waits for a scheduled bus, boards, travels to a market, then walks to destination; fares and time are recorded.
2. A bus runs out of fuel and is removed from service until refueled; queues and service quality respond.
3. A railway freight consignment loads grain at a silo, moves through signals, unloads at a port and becomes port inventory.
4. An airport cancels flights during severe weather and routes passengers through available alternatives.
5. A parking garage fills; arriving vehicles divert or queue without exceeding capacity.
6. A flood closes a road bridge, and pathfinding reroutes transport until repairs finish.
7. An unpowered town loses window glow and charging capacity, while limited fuel lanterns can still function.
8. A remote region with no railway does not spawn rail passengers or rail vehicles.
9. A new high-capacity terminal does not function without physical access, staff, compatible vehicles and utility supply.
10. On low-end Android, distant networks update statistically and do not spawn thousands of active vehicle agents.

## 9. Final registry policy
Maintain `MOB-` ID stability. A 5,490-item planning registry is a **scope inventory**, not a promise that every variant is necessary to render as a unique asset. Before implementation, deduplicate overlaps with existing `INF-`/`BLD-` systems, group variants into reusable archetypes, balance costs, then prioritize core bus/rail/airport/parking/road/port/freight systems. No implementation until authorized.