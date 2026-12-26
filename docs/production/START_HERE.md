# OriginFall — Mandatory production playbook

**Status: planning only. Do not create game code, runtime assets, scenes or APKs until Aman explicitly authorizes development.** This is the first document Dot must read on every resumed OriginFall development session. It supplements the original master plan and existing catalog register. Latest owner instructions take precedence; never silently overwrite earlier source records.

## Locked product decisions

- Android-exclusive, Godot 4, GDScript by default, Blender for original editable assets and glTF exports. Native extensions only when profiling proves a need and both supported CPU architectures can run them.
- Minimum Android 7.0 (API 24), compatible OpenGL ES 3.0 GPU and driver; low-end phone with **3 GB total RAM and an older processor is the baseline, not the upgrade tier**. Aim for no perceptible stalls, sustained 35–60 FPS on supported baseline scenarios and 60+ FPS on capable high-refresh devices. Actual physical-device benchmarks are mandatory; no universal guarantee from RAM/OS alone. A stable 30 FPS emergency fallback is protection, not passing the 35 FPS floor.
- Persistent procedural civilization world: 30 founding adults (10 men, 20 women in the initial human scenario), independent societies, population and economy; initial homeland rule (150 in-game years) and successor/continuity rules in master plan. Never silently resolve open game rules.
- Three main menu buttons exactly: Play (saved worlds and Start New inside), Settings, Exit (confirmation). Android touch-first. No forced online service. No unnecessary workload or complex UI.
- **Exterior-only:** no building interiors, furniture, indoor exploration or render-only decorative interior props. Simulate domestic activities, jobs, food and health abstractly. Near-camera exterior visible actions have real simulation meaning. At night use inexpensive emissive windows for occupied/powered buildings, color determined by installed lighting; tightly budget real exterior lights only.
- Ultra-detailed appearance is an art direction, not a requirement for every object to carry an ultra-high-poly mesh. The Blender cottage demonstration is a high-detail source, not an Android runtime target. Bake detail, reuse compatible modular families, use coarse and distant representations. Never ship the demo's evaluated mesh directly as the default building.
- No repeating identical building/vehicle/character designs when their architecture, function, biome or era should differ. Economically meaningful facility variants can share modules or a silhouette if justified; no cosmetic-only duplicates counted as new features or buildings.
- No visual event, camera zoom, FPS, animation, rendering budget or quality setting can alter the authoritative world. Simulation data and presentation must be separate.
- Fictional concepts are clearly labeled and use abstract gameplay effects. Real resource and ecological values require review. No real-world weapon design or harmful pathogen procedures; represent conflict and disease through abstract game systems.

## Reading order after pause, before any work

1. Read this file and root [INSTRUCTIONS.md](../../INSTRUCTIONS.md), then newest relevant decision and source document. Read [plan.md](../../plan.md) for the vision and game rules, and [simulation and rendering architecture](../architecture/originfall_simulation_rendering_instructions.md) for authoritative state and clocks.
2. Read [original building source register](../buildings/extended_catalog_manifest.md), [subsystem source register](../catalogs/subsystem_planning_manifest.md) and [resource ecosystem](../resource_ecosystem.md). Their source hashes, stable IDs and definitions are authoritative planning inputs; never trust the quarantined retrofit.
3. Select the actual catalog ID via [design routing index](design_routing_index.csv.gz). Open its exact source using line ranges (decompress .gz before reading), not merely its name. Cross-check group duplicates and related assets/resources in the overlap and resource registries. Resolve ambiguous concepts before manufacturing.
4. Read [asset diversity and Blender workflow](asset_creation_and_diversity.md), [world environment and ecology](environment_and_world_creation.md), [all-system engineering map](system_creation_and_dependencies.md), [Android 7 and 3 GB performance gate](android_low_end_performance.md), and [session workflow/checklists](continuity_and_acceptance.md). These documents override earlier generic budgets or suggestions of indoor models; they do not overwrite original source records.
5. Confirm authorization and active milestone; select smallest coherent vertical slice with a defined acceptance test. Read only the required detailed rows during implementation, but ensure every data file remains indexed. Do not reimplement already working modules or change unrelated files.
6. Before stopping, update continuity with verified commits, real test evidence, unresolved blockers, source IDs, asset fingerprints, budgets and next action. Re-read this playbook after losing context.

## Coverage and acceptance

The archive includes 10,000 BLD candidates; 8,024 subsystem profile IDs in 17 namespaces; 9,985 normalized resource names (2,368 detailed definitions/yield rows); 500,000 first names and 50,000 surnames. None of these counts implies shipped assets, distinct biological entities, game functionality or verified realism. The asset routing file locates each primary BLD and subsystem profile; it is a draft design-review queue, not a catalog of implemented meshes. Resource and name datasets have separate indexes. All source designs, exact duplication/overlaps and uncovered requirements must be resolved before runtime import.

Progress only via actual playable slices; implementation is paused until explicitly authorized. Once authorized, original source documents remain immutable, changes must be traceable, and measured tests are the definition of completion.
