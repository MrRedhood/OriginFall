# OriginFall — World Architecture Revision 002

**Status:** planning. Supersedes the minimum area in the 10-billion-km² plan. **Canonical minimum surface area: 10,000,000,000,000 km² (10 trillion km²).** Area is km², not km² squared. No implementation authorized.

## Scale and physical assumptions

For a sphere, area = 4πr², giving radius ≈ 892,062 km and diameter ≈ 1,784,124 km. The area is about 19,608 Earth surface areas. This exceeds normal rocky-planet scales, and the radius exceeds the Sun's radius. Ordinary planet mass, gravity, orbital dynamics, atmosphere and geophysics cannot simply be scaled up. OriginFall must choose an explicit fictional explanation: artificial shell/engineered world with locally regulated gravity, or deliberately nonphysical fantasy cosmology. Do not pretend this is a scientifically plausible ordinary terrestrial planet.

## Chunk loading (Minecraft-inspired, not Minecraft-identical)

Use cube-sphere coordinates (six faces, quadtree subdivision), stable 64-bit or wider region keys, and floating-origin rendering. Never represent the whole world in a single floating-point coordinate space. Chunk dimensions and view distance must be adjustable to device performance. Suggested near terrain chunk: 128 m × 128 m; nearby detailed agents and physics are bounded by strict budgets. Visible world uses adaptive quadtree LOD; horizon-scale terrain uses low-resolution summaries. Procedural generation is deterministic by world seed + face + quadtree path + versioned generator.

**Crucial:** A 128 m chunk covers 0.016384 km². Covering 10 trillion km² would imply ~610 trillion such tiles if explicitly instantiated. Never enumerate or store every tile. Generate on demand; store only visited/modified state and compact regional summaries. Most of the world remains an implicit procedural possibility.

## Four simulation tiers

1. **Active:** nearby terrain, buildings, citizens, animals, vehicles and physics at gameplay detail.
2. **Warm:** nearby settlements, routes and wildlife use reduced frequency, simplified pathfinding and crowd/traffic aggregation.
3. **Cold:** distant visited regions advance by event-based economy, demography, agriculture, ecology, politics and transport ledgers, with conserved resources and time stamps.
4. **Dormant/unvisited:** only stable seed and coarse geological/climate descriptors exist; initialize on first discovery with reproducible history rules, not billions of years of agent ticks.

Regions cannot produce unlimited resources while unloaded. Growth, harvest, migration, trade, construction and conflict are constrained by inventories, labor, water, land and travel time. The player should find plausible changes on return without simulating every distant individual.

## World generation

Generate coherent tectonic-style macroregions, ocean basins, elevation, drainage, climate cells, biome mosaics, resources, plants, wildlife and settlement potential using hierarchical deterministic functions. Use multi-scale noise plus explicit geological and hydrological constraints; avoid repeating the same landscape template. Rivers must flow downhill into valid basins or endorheic sinks; rainfall, latitude-like climate bands and ocean currents need consistent fictional rules. For extreme world size, large-scale geography should be procedurally navigable without requiring one giant global heightmap.

## Discovery and game density

Do not uniformly scatter 5,490 transport variants or 10,000 building types. Spawn facilities only where civilization demand, technology, workforce, materials and connected infrastructure justify them. Exploration rewards arise from unusual ecologies, cultures, resource combinations, geography, species interactions and persistent events. A vast empty map is not inherently endless gameplay. Provide exploration goals, routes, discoveries and meaningful settlement-development loops.

## Transport and travel times

A 10-trillion-km² world creates extreme surface distances. Walking, trains and conventional aircraft cannot realistically cross it quickly. Keep realistic local transport physics; add explicit late-game high-speed/offworld systems only after research and energy prerequisites. Do not make all distant regions reachable by routine early-era journeys. Long-distance trade and migration use bounded route networks and time-aware simulation.

## Android 7 / 3 GB RAM safeguards

Memory-budgeted chunk cache; geometry and texture LOD; mesh/material atlases; occlusion/frustum culling; GPU instancing where available; asynchronous generation and disk I/O; staged scene activation; deterministic save deltas; offscreen event queues; bounded agent counts and particle/light budgets. Exterior-only buildings, emissive windows and limited nearby dynamic lights. 35–60 FPS is a performance target, not guaranteed by architecture; profile on actual low-end Android hardware.

## Persistence and compatibility

World save = immutable world seed + generator version + visited/modified chunk deltas + region summaries + entity and civilization ledgers + transport network state + event timestamps. Compression, eviction and save migration are required. Define deterministic ID namespace and collision avoidance for generated objects. Save size grows with explored/modified content, not with theoretical surface area; it can still become large over long play sessions, so enforce disk budgets and compaction.

## Acceptance tests

- Camera crosses cube-sphere face boundaries without cracks or coordinate jitter.
- Save/reload regenerates untouched terrain identically.
- Returning after 200 game-years shows plausible bounded settlement changes.
- Remote civilizations cannot create resources without inputs or instantly teleport goods.
- Low-end Android sustains a measurable frame-time budget during chunk streaming; test actual devices.
- Save size scales with visited/changed regions, not 10 trillion km².
- Huge distances do not overflow coordinates, time, route costs or IDs.
- No indoor rendering or per-building realtime lighting is introduced.

**Planning decision:** 10 trillion km² is the minimum conceptual world surface. Exact cosmology and planetary mechanics remain open design choices; no assets or engine code have been implemented by this document.
