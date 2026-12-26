# OriginFall — Simulation and Rendering Architecture Instructions for Dot

**Document status:** Planning specification, not an implementation authorization.  
**Target:** Android-only, Godot 4, GDScript with carefully justified native extensions where profiling requires them.  
**Priority:** Preserve world-state correctness and long-term continuity while adapting graphics and computational workload to mobile hardware.

## 0. Instructions to Dot

1. Save this document as the canonical simulation/rendering architecture specification for future development. Do not begin implementing the game until the user explicitly authorizes implementation.
2. Treat all numerical thresholds and budgets here as **starting hypotheses to benchmark**, not guarantees or fixed constants. Use device profiles and measured performance to tune them.
3. Keep simulation, presentation, persistence, and user interface separate. No gameplay resource or event may depend on whether its 3D animation played.
4. Preserve deterministic or reproducible outcomes where feasible: seeded random streams, stable IDs, authoritative event order, and serialized simulation time.
5. Build and test the smallest vertical slice before scaling to millions of citizens or hundreds of thousands of buildings. Never claim such scale is achieved without on-device measurements.

## 1. Non-negotiable invariants

- **Camera independence:** camera position, zoom, visibility, FPS, graphics settings, or occlusion cannot change economic production, births, deaths, inventories, research, political decisions, combat results, or resource depletion.
- **Authoritative state:** only simulation systems modify world state. Animations, particles, audio, and visible actor proxies are derived views of authoritative state.
- **Conservation:** resource transfers and recipes conserve quantities according to declared inputs, outputs, losses, and explicitly modeled regeneration or transformation. No duplicate inventory on unloading/reloading chunks.
- **Time independence:** in-game time advances through a controlled simulation clock, not through render-frame callbacks. Pausing and speed controls must be explicit.
- **Persistent identity:** citizens, families, settlements, buildings, vehicles, inventories, and deposits have stable unique IDs; visibility never creates new identities.
- **Causal consistency:** offscreen events remain valid when inspected. The system must not fabricate contradictory histories when zooming in.
- **Recoverability:** autosaves, crashes, chunk unloading, and device suspension must not corrupt the authoritative world.

## 2. System boundaries

### A. Simulation domain (authoritative)

- SimulationClock: simulation time, tick index, pause/speed control, catch-up policy.
- WorldState: world seed, geography, climate state, regional summaries, immutable IDs.
- EntityRegistry: citizens, families, buildings, inventories, vehicles, animal populations, ownership.
- Economy: jobs, input/output recipes, stockpiles, supply chains, prices, trade, taxes.
- Ecology: soil, forests, wildlife, water, weather, depletion, regeneration, pollution.
- Society: needs, births/deaths, migration, households, laws, politics, culture, diplomacy.
- Events: scheduled actions, event queue, conflict resolution, causality log.
- Persistence: snapshots, journals, versioned migrations, checksums and atomic saves.

### B. Presentation domain (non-authoritative)

- Camera and zoom controls.
- Visible-region streaming and terrain/building/actor render proxies.
- Mesh/material LOD, impostors, occlusion/frustum/distance culling.
- Animation LOD, particle/sound/lighting budgets, visual interpolation.
- UI overlays, map labels, interaction and selection.

### C. Bridge

A one-way `WorldState -> PresentationSnapshot -> RenderProxies` path. Player commands travel the other way as validated intent (`UI -> CommandQueue -> Simulation`), never as direct state mutations from a visual node. Snapshot updates should be incremental (dirty flags/change sets), timestamped, and safe across chunk boundaries.

## 3. Simulation clock and scheduling

- Run a fixed, explicitly configured simulation time step (e.g. a 1-second **game-time** base step in an initial prototype; do not assume this must correspond to one real second). Time scaling changes how many game-time steps are processed per wall-clock second, within a safety budget.
- Process event-based actions at their scheduled in-game timestamp: production completion, births, harvest maturity, building completion, arrivals, death, disasters.
- Prefer analytical integration or bounded scheduled updates for predictable processes (e.g. grain growth, fuel consumption, inventory spoilage), not per-frame loops over every object.
- Separate fast tactical simulation (nearby combat/traffic) from slower strategic systems (economy, demographics, climate), but use the **same authoritative timeline**.
- Use stable update ordering and subsystem-specific deterministic RNG seeds where reproducibility is required. Store pending events and RNG states in saves.
- Define a maximum catch-up work budget per render frame. If behind, defer presentation or show an explicit simulation catch-up state; **do not silently discard simulated time or events**.
- For mobile app background/suspension: save and pause by default. Any offline progression must be an explicit product decision with a bounded, auditable catch-up algorithm, not inferred from device clock alone.

## 4. Simulation LOD (SLOD) — independent from render LOD

**Important:** Camera distance alone must never decide whether an event is simulated. SLOD chooses an equivalent representation of ongoing activity, not whether activity exists.

| Simulation tier | Appropriate use | State representation | Update strategy |
|---|---|---|---|
| S0: Individual | Selected/important citizens, active combat, nearby complex interactions | Individual agents, navigation and immediate actions | Frequent fixed-step or event-based |
| S1: Household/building | Ordinary active neighborhoods | Household plans, workplace production, building inventories | Scheduled events, sparse individual updates |
| S2: District | Large urban areas outside detailed interaction | Aggregated workforce, needs, logistics, production, with persistent underlying IDs | Periodic or event-driven aggregate updates |
| S3: Settlement | Distant cities/towns | Settlement economic/demographic summaries, inventories, trade contracts | Strategic time steps and event queue |
| S4: Region/world | Continents and planet | Regional climate, migration, diplomacy, ecosystems, inter-settlement networks | Coarse-grained but causally correct events |

**Promotion/demotion rules:**

1. Promote an entity/area to finer detail for player inspection, selected citizens, battles, disasters, story-critical events, or unresolved interactions. These *importance flags* may keep offscreen objects at higher simulation fidelity.
2. Demote only after pending fine-grained actions have been reconciled. Serialize inventories, task progress, injuries, travel routes, relationships, and RNG/event state.
3. Aggregate with explicitly defined conservation rules; disaggregate by deterministic, constrained allocation of the existing totals. Do not spawn extra workers, food, wealth, or vehicles when zooming in.
4. Apply hysteresis and minimum residency times to avoid rapid tier oscillation near distance thresholds.
5. Validate SLOD equivalence with automated tests comparing outcomes at different camera trajectories and tier transitions; acceptable error tolerances must be explicit for approximated subsystems.

## 5. Rendering LOD (RLOD) and animation budgets

Render only what can materially contribute to the current frame, and choose visual detail based on projected screen size, visibility, and hardware budget.

| View | Geometry | Characters/vehicles | Animations/effects | UI |
|---|---|---|---|---|
| R0: Close | High-detail visible buildings, interiors only when needed | Relevant individual actors | Selective full animations, near-field particles, audio | Fine selection and interactions |
| R1: Street/district | Medium meshes, shared materials | Simplified actors, instanced crowds | Reduced update frequency and particles | District overlays |
| R2: Whole city | Low-poly clusters, simplified roofs, impostors | Representative traffic/crowds only | Rare landmark animations; no tiny per-agent motion | District/city metrics |
| R3: Region/planet | Terrain tiles, settlement silhouettes/icons, regional overlays | No individual actors | Only high-value weather/strategic indicators | Cities, trade, borders, events |

**Mandatory mechanisms:**

- Frustum culling and projected-size culling. Avoid rendering geometry outside the camera.
- Occlusion culling where reliable and beneficial on the selected renderer/device; benchmark overhead.
- Mesh LODs, material simplification, texture streaming/compression and impostors.
- MultiMesh/GPU instancing for repeated vegetation, props, and appropriate building components.
- Spatial partitions (grid, quadtree, or hierarchical cells), chunk streaming and object pools.
- Animation update throttling: close/important actors update frequently; distant actors sparsely or not at all. No animation processing for invisible objects unless an exceptional gameplay reason is documented (and then move that logic into simulation).
- Cap particles, shadow casters, dynamic lights, reflection cost, and audio voices according to frame budgets.
- Use view-distance hysteresis and cross-fades/transition techniques to avoid obvious popping.
- The player may select a distant city and see authoritative numbers without loading its full 3D scene.

**Rule:** Rendering optimizations may remove or approximate *visual evidence* of activity; they may not remove the activity itself.

## 6. Example — bakery production

Authoritative building data: `building_id`, `recipe_id`, input inventory (flour/water/fuel), workforce, skill, equipment, progress, output storage, maintenance state, and scheduled completion time.

1. At the scheduled production start, validate available inputs, worker availability, equipment and power/fuel.
2. Reserve or consume exact recipe quantities according to the recipe contract.
3. Schedule completion using game time, skill, building condition and technology.
4. On completion, add output and declared waste/loss, apply wear, update event log and inventory.
5. If visible, render kneading, ovens, smoke and workers as **illustrations** of production progress.
6. If invisible, render nothing; steps 1–4 still occur.
7. On chunk unload/reload or zoom changes, production progress and inventory remain unchanged except for legitimate elapsed game time.

## 7. Citizens, animals, vehicles, and traffic

- Persist each citizen's ID, household, relationships, traits, needs, occupation, health, schedule, home/workplace, travel plan and significant history as needed by game design.
- Do not instantiate a full Godot CharacterBody or run pathfinding for every world citizen. Use lightweight data records and spawn render/interaction proxies only for relevant areas.
- Distant movement uses routes, departure/arrival timestamps, congestion models and events; close movement may use local navigation and animations. Both must agree on destination and arrival time within documented tolerances.
- Simulate population needs and consumption in batches with conservation; preserve important individual exceptions.
- Wildlife populations can use ecological cohorts at regional scale while retaining named/important animals individually.
- On promotion, generate visual crowd placement consistent with population, workplace schedules and road capacity; do not pretend every citizen is simultaneously outdoors.

## 8. Buildings and procedural architecture

- Plan for **10,000 functional building definitions** as a long-term catalog target, not 10,000 unique high-poly meshes.
- Separate `BuildingDefinition` (gameplay), `BuildingInstance` (world state), `BuildingVisualFamily` (geometry/style), and `BuildingRenderProxy` (camera-visible presentation).
- Use shared modular kits for foundations, walls, doors, roofs, windows, balconies, props and structural components; variation is seeded by culture, climate, era, materials, wealth and plot shape.
- Building construction, repairs, decay, occupancy, inventory and production live in simulation. Scaffold animation, smoke, doors and workers are optional visuals.
- Store procedural asset seed and parameters rather than full generated meshes where feasible; cache and reuse common combinations.
- Building visual destruction must reflect authoritative damage state, and visual asset loading must not alter hit points or construction progress.

## 9. World streaming and memory

1. Partition the world into stable spatial chunks with hierarchical regions. Define chunk IDs independently of scene-tree nodes.
2. Keep a compact authoritative data store for unloaded regions. Only load visible or soon-to-be-visible meshes/textures and interactive proxies.
3. Prefetch based on camera motion and zoom; use cancellable asynchronous asset requests and generation counters to prevent stale loads from appearing after rapid camera moves.
4. Limit concurrent loads and GPU uploads per frame. Unload only when references and outstanding jobs are safe.
5. Separate persistence residency from rendering residency: unloading a mesh must never delete a building's inventory or citizen record.
6. Use memory budgets for CPU, GPU, texture caches, navigation, audio and temporary assets; instrument peak memory and eviction churn.
7. Handle Android lifecycle events: background, low-memory signals, interruptions, device rotation (if supported), and save/recovery.

## 10. Android device profiles and adaptive controller

**Initial, unverified targets:** low-end devices aim for stable 30 FPS; mid-range aim for 30–60 FPS; higher-end may aim for 60+ FPS if thermals permit. These are not promises.

- Measure moving averages and high-percentile frame times, CPU/GPU timings where available, memory, streaming stalls and battery/thermal signals.
- Adjust **visual** quality first: particles, shadows, dynamic lights, render scale, draw distance, mesh LOD, crowd proxy count, animation update rate.
- Adjust *computational representation* second, only with validated SLOD equivalence and preserved world outcomes.
- Avoid rapid oscillation by using hysteresis and cooldown windows. Allow manual quality settings and an automatic mode.
- Keep player-visible simulation speed explicit. Never silently slow in-game time to hide performance problems.
- Offer a lower-resolution map/strategic view that can inspect the whole planet without rendering every structure.

## 11. Data structures and contracts (conceptual)

```text
WorldState:
  world_id, world_seed, sim_time, tick_index, rng_stream_states
  regions[], settlements[], entities[], inventories[], pending_events[]

BuildingDefinition:
  definition_id, era, function, footprint, recipes[], workforce_rules
  storage_rules, upkeep, construction_costs, visual_family_id

BuildingInstance:
  instance_id, definition_id, position, owner_id, condition
  inventory_ids[], workforce_ids[], active_jobs[], procedural_visual_seed

ScheduledEvent:
  event_id, scheduled_game_time, priority, target_id, event_type
  payload, deterministic_sequence, status

PresentationSnapshot:
  simulation_version, sim_time, visible_chunk_ids[], changed_entities[]
  render_only_interpolation_state
```

Use compact serialization and explicit schema versions. Define units consistently (kg, L, game seconds, hectares, etc.) and avoid mixing real-time and game-time timestamps.

## 12. Acceptance tests Dot must plan

1. **Camera-invariance test:** run the same seeded world and commands with close-up, city, and planet camera paths; compare authoritative outputs.
2. **FPS-invariance test:** render at 15/30/60/120 FPS; simulation outcomes should remain the same under identical simulation steps.
3. **Chunk round-trip:** unload/reload a populated district; check IDs, inventories, scheduled events, production progress, relationships and ownership.
4. **Save/load replay:** snapshot mid-production or mid-journey, reload, continue, compare against uninterrupted simulation.
5. **SLOD transition:** promote/demote repeatedly; assert conservation of population, food, materials, currency and other tracked quantities.
6. **Time acceleration:** 1x/4x/16x where supported; check causality and event ordering; performance may constrain maximum playable speed.
7. **Extreme zoom test:** rapid pan/zoom across the map without orphaned render proxies, stale textures, duplicate buildings or large memory spikes.
8. **Device tests:** low-memory and mid-range Android hardware; track sustained frame time, RAM, thermal throttling, battery and crashes.
9. **Long-run test:** multi-century simulated progression with event logs, save-size growth and consistency checks.
10. **Visual correctness:** displayed citizens, construction stages, fires, damage and traffic reflect authoritative state, with documented representation limits at high zoom.

## 13. Recommended implementation sequence — only after explicit approval

1. Simulation clock, stable IDs, event queue and deterministic seeded world state.
2. Minimal settlement vertical slice: 30 citizens, one food source, one storage building, one production building, births/needs and save/load.
3. Camera-independent simulation and view-only proxies; prove camera/FPS invariance.
4. Chunk streaming, simple LOD, instancing, animation budgets and Android profiling.
5. Household/district aggregation with conservation tests and promotion/demotion.
6. Procedural building visual families and construction/damage states.
7. Regional economy, migration, climate, trade, combat and larger world-scale simulation.
8. Performance optimization based on actual hardware measurements, then expand content catalogs.

## 14. Decisions to retain

- The user wants a very large game, significantly broader in scope than conventional city builders.
- The target building content plan is approximately 10,000 functional definitions and ~70 categories; visual diversity should come from modular and procedural architecture.
- **Animations should normally execute only for objects actually rendered in the mobile camera view.** At greater zoom levels, animation, geometry and effects must be simplified or disabled based on projected importance.
- Offscreen buildings, citizens and civilizations continue their logical development; use event-driven and hierarchical simulation to keep costs manageable.
- A world/planet view must not attempt to draw or animate every citizen and building.
- **Planning only:** Do not begin game implementation, commit changes or build assets until the user explicitly instructs Dot to do so.
