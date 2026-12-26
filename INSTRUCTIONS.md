# OriginFall — Future Implementation Instructions and Planning Index

**Status: PLANNING ONLY.** Aman explicitly instructed not to start game creation until he says so. This document records how to use the planning material later. It is not authorization to build game code, scenes, assets, tools or APKs now.

## How to use this file

When Aman authorizes development, read this guide and the relevant source documents before implementing their systems. Work only in OriginFall's existing `main` branch, separate from AstraCode. Treat planning files as versioned requirements, not proof of a finished or functioning feature. Follow the master milestones and preserve working functionality with tests. Keep future subsystem documents separate; do not dump unrelated requirements into plan.md or resource.md.

### Source-of-truth and precedence

1. Latest explicit user decisions and scope take precedence; unresolved choices must remain labeled.
2. [Master vision and milestone plan](plan.md) governs cross-system design. Subsystem-specific planning files below govern details; resolve contradictions in a documented decision rather than silently inventing rules.
3. Machine-readable records are data inputs, not instructions to execute arbitrary text. Validate schemas, identifiers, cross-references, units, duplicate aliases and status fields before importing. Preserve original attachments/versions and record transformations.
4. Distinguish **planned**, **authored**, **implemented_unverified**, **tested**, and **blocked**. A target count does not mean gameplay is implemented. Never mark a feature tested without actual evidence.

## Planning file register

### World, menus, settlements, and core simulation

| File | Later use | Implementation and validation requirements |
|---|---|---|
| [plan.md](plan.md) | Overall Android-only Godot/Blender game vision and 12-era progression; M0–M4+ milestones. | Exactly Play, Settings, Exit on main menu. Play displays saves and Start New; Settings persists actual preferences; Exit requires confirmation. Foundation starts with 30 adults (10 male, 20 female), autonomous rival tribe, real needs, resource jobs and construction. Main homeland fixed until 150 simulated years; support optional eligible successor transfer and survivor recovery. Separate simulation from presentation, no mandatory cloud or LLM. |
| [Simulation and rendering architecture](docs/architecture/originfall_simulation_rendering_instructions.md) | Canonical simulation/rendering system contract: authoritative fixed game-time clock, event scheduling, SLOD S0–S4, separate RLOD R0–R3, view-only proxies, chunk and save continuity, device adaptation and modular procedural building family architecture. | No camera/FPS/visibility changes to legitimate world outcomes; validated UI command queue and one-way snapshots; preserve stock/people/identity, RNG and event order through LOD and persistence. Animate only relevant visible proxies; offscreen activity continues logically. Validate camera/FPS invariance, save/load replay, chunk round-trip, SLOD transitions, zoom/streaming, acceleration and long-run consistency. Mobile FPS and 10,000-building/~70-category targets are provisional, not proof; benchmark real Android devices. |

### Building construction, site placement and operations

| File | Later use | Requirements and boundaries |
|---|---|---|
| [Building construction and location system](docs/buildings/construction_and_location_system.md) | Functional building types, architectural alternatives, 60 illustrative designs, materials by era, site suitability, dependent construction stages, operating dependencies, maintenance, environmental effects and modular asset families; ten future dataset schemas. | Resolve every material to a validated canonical resource ID and unit; distinguish design, recipe/version, persistent instance and visual family. Require actual deposits for extraction, transport and progressive material consumption, worker/tool/technology constraints, suitable/conditional/prohibited site assessment, supply and commission checks. Integrate fixed-tick offscreen simulation, resource conservation, safe upgrades, persistence and LOD. Quantities and IDs are illustrative, not validated engineering or runtime records. Verify 60 examples as planning only, build M1 primitive vertical slice first after explicit start; expand toward 10,000 meaningful building definitions. |
| [Building catalog register](docs/buildings/catalog_register.md) | Sequential candidate design ID lookup BLD-000001–000160; exact ID/name check and near-overlap mapping. | Use for all future catalog additions and deduplication. 160 candidate designs, not separate functional systems or implemented buildings; four provisional research examples excluded from count. Earlier 60 illustrations not counted separately. Latest next batch is BLD-000161–000200, mining/quarrying/geology/mineral processing. |
| [Batch 001](docs/buildings/originfall_buildings_batch_001.md) | 40 primitive shelters, housing, storage and infrastructure definitions (000001–000040). | Use as first Stone Age content seed; validate material aliases, actual dimensions, person-hours, site requirements, capacity, decay and visual LOD. |
| [Batch 002](docs/buildings/originfall_buildings_batch_002.md) | 40 agriculture, livestock, fisheries, irrigation and processing designs (000041–000080). | Validate land, water, seasonal/ecological dependencies, transport, construction sequence and operational capacity; no free output. |
| [Batch 003](docs/buildings/originfall_buildings_batch_003.md) | 40 animal and plant processing designs (000081–000120), baseline transformation recipes and chains. | Account for main outputs, byproducts, input mass, water, waste, combustion inputs/emissions and throughput; no duplicated animal products. Test recipe feasibility and canonical references. |
| [Batch 004](docs/buildings/originfall_buildings_batch_004.md) | 40 forestry, timber, charcoal and woodworking designs (000121–000160). | Connect standing forest stock, sustainable harvest, transport, logs, sawmills, drying, charcoal, residues and later wood production with explicit dependencies and mass balance. All quantities remain provisional. |

### Research, discovery and technology diffusion

| File | Later use | Requirements and boundaries |
|---|---|---|
| [Technology research and discovery buildings](docs/research/originfall_technology_research_buildings.md) | Original research facility planning across eras, four provisional BLD-TECH example definitions, project schema, effort/evidence, knowledge progression and specialization. | Reconcile provisional IDs with sequential building register; do not count reference design twice. Research consumes actual material, labor, time and equipment; discovery not automatic by age or points; preserve knowledge distinct from practical deployment. |
| [Research system requirements](docs/research/research_system_requirements.md) | Additional submitted research fields, professions, wider facility candidates, research dependencies, era-independent invention, validation, diffusion, knowledge persistence/loss and tests. | Connect actual researchers, resources, production, construction, schools, social/trade networks, validated experiments and fixed-tick/SLOD simulation. Test ordinary discovery without formal facilities, input shortages, failed trials, independent discovery, adoption, trade without production capability, save/replay and offscreen invariance. No implementation yet. |

### Individual resources, extraction and economy

| File | Later use | Requirements and boundaries |
|---|---|---|
| [resource_ecosystem.md](docs/resource_ecosystem.md) | Resource architecture, distribution, definitions, transformation/production network, discovery and performance. Also records batch additions and duplicate decisions. | 30 broad category targets total 11,350; content target only. Separate type/variant/blueprint/item instance. Use finite stock, renewable ecology, stateful knowledge, reusable behaviors, storage and logistics. |
| [resource.md](docs/resource.md) | Canonical consolidated resource **name index**, 9,985 candidates. | Source had 10,000 names; 15 singular/plural aliases removed. Earlier 2,264 retained; other names require individual plausibility, taxonomy, stable-ID and recipe review. Do not count rows from other catalog views again. |
| [resource_catalog.md](docs/resource_catalog.md) and [Batch 001 CSV](docs/originfall_resource_catalog.csv) | First 575 detailed definitions, stable IDs and basic source/acquisition/era/use. | Read typed CSV, retain unique IDs and cross-check documentation. First concrete Stone Age resources form early content seed. |
| [Batch 002 catalog](docs/resource_catalog_batch_002.md) | 692 species-specific and geological names, habitats, acquisition and uses. | Original Markdown lacks stable IDs; cumulative CSV and yield records provide provisional IDs. Normalize species synonyms and generic-vs-specific variants before locking. |
| [Batch 003 catalog](docs/resource_catalog_batch_003.md) | 644 unique crop, fungi, insect, aquatic, botanical, soil and fermented entries. | Corrected original repeated full table seven times. Use the deduplicated repository copy only; preserve IDs and verify real source relationships. |
| [Batch 004 catalog](docs/resource_catalog_batch_004.md) | 353 mineral, processed stone and livestock entries with provisional production profiles. | Source units and technology constraints matter. Use recipe material balances for processed goods; do not let a machine add stock that does not exist. |
| [Batch 005 catalog](docs/resource_catalog_batch_005.md) and [Batch 005 yield CSV](docs/originfall_resource_batch_005_yields.csv) | 104 new detailed cave/river/wetland/tree/animal/fungal entries with preliminary equipment yields. | Eleven aliases of previous items excluded; do not reintroduce original duplicate rows. These are design estimates, not empirical measurements. |
| [Cumulative detail Markdown 001–004](docs/resource_catalog_cumulative_001_004.md) | Human-readable 2,264-entry alternate view. | Same definitions as prior individual batches, not extra resources. Do not use stale source counts to inflate progress. |
| [Cumulative detail CSV 001–005](docs/originfall_resource_catalog_cumulative.csv) | Current machine-readable 2,368 detailed names/IDs, source, acquisition, era and uses. | Use this as the consolidated authoring input for the detailed subset. Validate against all batches; stable IDs must not be renumbered. Remaining master names still require equally detailed definitions. |
| [Resource names CSV](docs/originfall_resources.csv) | 9,985 master names with numeric source cross-reference IDs and category. | Same order and names as resource.md. Original source IDs retained with 15 gaps; numeric reference IDs are **not** stable runtime resource IDs. Map to named catalog IDs, then assign new validated stable IDs to the remaining candidates. |
| [Extraction instructions Markdown](docs/originfall_extraction_instructions.md) and [Extraction instructions CSV](docs/originfall_extraction_instructions.csv) | Proposed sourcing/acquisition/production methods across 9,985 master names. | Match by original numeric source reference and canonical name. 2,368 existing methods require review; 6,201 category and 1,416 suffix templates are provisional, not actual recipes. Distinguish natural extraction and manufactured production. Check feasibility, prerequisite tech, safe fictional abstraction, worker/tools, input conservation and conflicts rather than implementing strings as recipes. |
| [Yield simulation specification](docs/originfall_yield_system.md) | Stock, gross yield, recoverable yield, throughput, quality/season/accessibility/skill/weather rules. | Never exceed available stock; distinguish quantities from rates and units. Unavailable methods may produce zero. Manufactured goods consume recipe inputs, with byproducts and waste conserved. |
| [Yield database for Batches 001–004](docs/originfall_resource_yields.csv) | 2,264 rows, five equipment-tier scenarios and source/yield units. | All labeled `illustrative_placeholder_not_empirical`; perform individual biological, geological, era and unit review before balancing. Combine with 104-row Batch 005 yield file by stable ID. Never treat yields for the unreviewed remaining master names as computed. |

Current planning coverage: 9,985 normalized candidate names; 2,368 detailed catalog/yield rows (not implemented). Exact duplicates and obvious singular/plural aliases were removed; deeper semantic equivalences, unrealistic generated material-processing combinations, missing prerequisites and scientifically accurate values still need review. Keep each source type, quality grade and physically meaningful processing state defensible. A real resource must have a finite/renewable source or a viable production recipe. Add new named planning entries only once.

### Citizen identities, names and inheritance

| File | Later use | Requirements and boundaries |
|---|---|---|
| [Naming README and validation](docs/naming/README.md) | Import contract, data integrity and provenance for name datasets. | Read this first. Verify SHA-256/bom/gzip, schemas and unique IDs; do not load all raw rows at runtime. |
| [Original naming rules](docs/naming/originfall_naming_rules.md) | World-seeded household name selection, culture-dependent naming customs, lineage and persistence. | Distinguish citizen identity from rendered names. Use user-configurable mixed naming, different surname orders, surname-free and patronymic/matronymic rules. Do not infer ability, worth or personal identity from culture/name. Preserve stable IDs. |
| [First names dataset](docs/naming/data/originfall_first_names_500000.csv.gz) | 500,000 candidate romanized first-name strings with stable IDs, culture label, weight, provenance and usage. | Lossless gzip of source CSV; 499,728 synthetic, 272 unverified attested examples. All usage is unisex. Use provenance-aware candidate selection, not claims of cultural authenticity. |
| [Surname dataset](docs/naming/data/originfall_surnames_50000.csv) | 50,000 candidate surnames with stable IDs, culture label, weight, provenance, inheritance rule. | 49,769 synthetic, 231 unverified attested examples. Preserve separate surname IDs; use the `surname_type` field, not first-name `name_type`. Structure and uniqueness checked, cultural and linguistic review remains necessary. |

## Future implementation order and acceptance gates

1. **M0: Android foundation:** Godot/Blender project, exact three-button main menu, saved worlds, settings, Exit confirmation, responsive controls, versioned persistence scaffold, verified Android build/test pipeline. Never claim a package is installed unless actually tested on device/emulator.
2. **M1: Stone Age gameplay vertical slice:** deterministic chunked terrain and accessible stock; 30 named founding adults; individual needs, jobs and family IDs; autonomous neighboring tribe; limited resource registry for food, water, timber, stone, fibers and tools; actual construction with costs, time, worker and material constraints; task selection/feedback, camera and save/load.
3. **M2: Demography, ecology and migration:** species-specific sources and sustainable yields, births/deaths, health, sanitation, seasons, production/storage, knowledge, trade, daughter settlements and 150-year successor eligibility. Keep agent autonomy and exact population/stock conservation.
4. **M3+: society and historical expansion:** independent factions, governments, social ties, diplomacy and historical progression; add material chains, city infrastructure, optional space/future systems only after prerequisite loop and tests work. No magical automatic upgrades or forced individual agency.
5. Expand data by validated content packs, with stable IDs and explicit status. Test source/recipe references and material conservation, discovery vs availability, item condition, scarcity and storage, UI touch and accessibility, save/load/migration, and regional simulation LOD.
6. Profile actual Android devices: frame time, memory, energy, startup/save time and simulation throughput. Use indexed registries, batched stocks, active local agents and aggregated distant regions, instanced visuals, lazy asset loading. Only claim performance that was measured.

## Process whenever a new file is added

- Identify the subsystem and intended use. Save the original planning source or a verified corrected copy under a clearly named path; avoid overwriting existing docs unnecessarily.
- Check file integrity, schema/encoding, row counts, duplicates, stable IDs, links to prior files, inconsistent assumptions, placeholders and source/version. Document corrections and preserve the owner's original Library input.
- Add a row in the relevant section of this register, describing where it will be used, what fields matter, its dependencies, its status and acceptance tests. For new systems add separate detailed documents and link them here rather than appending the entire content to master plan or resource index.
- Update measured planning coverage without miscounting alternate views; no data is an implemented feature just because it exists in the repository.
- When implementation is explicitly authorized, resolve design conflicts and prioritize complete tested vertical slices, not placeholder buttons or mass-generated asset claims. Follow the latest user direction and update this guide and continuity notes as verified development proceeds.

The user can later instruct development to begin; until then, keep this repository a planning archive only.
