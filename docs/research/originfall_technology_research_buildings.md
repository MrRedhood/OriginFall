# OriginFall — Technology Research & Discovery Buildings

**Status:** Planning specification only. Do not implement until explicitly authorized.

## Design principle

Technology emerges through observation, experimentation, practice, teaching, and accumulated evidence. Research buildings accelerate and coordinate discovery, but citizens may innovate without dedicated facilities. Discovery, understanding, and practical deployment are separate states.

## Research buildings by era

| Era | Example facilities | Research specialties |
|---|---|---|
| Stone Age | Tool experimentation shelter, fire experimentation site, plant observation camp | Knapping, hafting, fire management, plant knowledge |
| Neolithic | Crop trial field, seed selection hut, animal breeding enclosure, pottery test kiln | Domestication, farming, ceramics |
| Bronze Age | Alloy trial furnace, astronomical observation platform, surveying yard | Alloys, calendars, construction |
| Iron Age | Ironworking test forge, military engineering yard | Iron production, roads, fortification |
| Classical | Academy, library, medical study center, mechanics workshop | Mathematics, medicine, engineering |
| Medieval | University, observatory, agricultural research estate | Astronomy, agriculture, chemistry precursors |
| Early modern | Scientific laboratory, navigation school, engineering institute | Scientific method, navigation, physics |
| Industrial | Electrical laboratory, chemical research institute, engine test house | Electricity, industrial chemistry, steam |
| Modern | University campus, electronics lab, aerospace lab | Computing, medicine, aviation |
| Advanced modern | AI institute, biotechnology lab, materials research center | AI, genetics, advanced materials |
| Space Age | Orbital research station, planetary laboratory | Spaceflight, life support, planetary geology |
| Far future | Advanced physics institute, interplanetary research complex | Speculative advanced technologies |

## Representative building definitions

The quantities below are provisional gameplay estimates, not engineering specifications. IDs are provisional and must be reconciled with the canonical sequential building catalog.

### BLD-TECH-000001 — Primitive Tool Experimentation Shelter
- **Era:** Stone Age
- **Construction:** Wooden poles 200 kg; branches 100 kg; thatch 120 kg; cordage 10 kg.
- **Labor:** 100 person-hours; 1–4 experimenters/toolmakers.
- **Location:** Stable, well-drained land near a settlement; proximity to knappable stone preferred.
- **Research inputs:** Flint, chert, quartzite, bone, wood, fibers, tool wear and trial samples.
- **Potential outputs:** Improved blades, hafting, scraping, cutting, and material-selection knowledge.
- **Risks and waste:** Sharp stone waste, injuries, tool breakage.

### BLD-TECH-000002 — Agricultural Experimentation Field
- **Era:** Neolithic onward
- **Construction:** Fencing, seed storage, simple shelters, field preparation; quantities depend on plot area.
- **Labor:** 150 person-hours plus cultivation; 2–6 farmers/experimenters.
- **Location:** Cultivable soil, seasonal water access, representative test plots.
- **Research inputs:** Seeds, water, soil amendments, labor, tools.
- **Potential outputs:** Seed selection, planting calendars, irrigation methods, crop management.
- **Validation:** Seasonal and multi-year trials; results depend on climate and soil.

### BLD-TECH-000003 — Metallurgy Research Furnace
- **Era:** Bronze/Iron Age onward
- **Construction:** Refractory clay/masonry 2 tonnes; stone 500 kg; furnace components.
- **Labor:** 400 person-hours; 2–5 metallurgists and assistants.
- **Location:** Near fuel and ore supply, with fire separation and safe exhaust.
- **Research inputs:** Ore, charcoal or other fuel, flux, crucibles, molds, refractory components.
- **Potential outputs:** Improved furnace design, metal extraction methods, alloy recipes.
- **Risks and waste:** Heat, smoke, slag, failed batches, equipment damage.

### BLD-TECH-000004 — Modern Research Laboratory
- **Era:** Modern onward
- **Construction:** Concrete, steel, glazing, power distribution, ventilation, water and safety systems; quantities scale with facility footprint.
- **Staff:** 10–100+ researchers and technicians.
- **Location:** Stable site, transport access, reliable utilities, relevant safety buffers.
- **Research inputs:** Energy, supplies, equipment, experimental materials, skilled labor, funding.
- **Potential outputs:** Validated findings, prototypes, engineering designs, transferable knowledge.

## Research simulation

Each research project must define:
1. Stable project ID, field, hypothesis, and technology dependencies.
2. Knowledge prerequisites and available prior evidence.
3. Eligible facilities, researcher skills, and equipment.
4. Material, energy, labor, and time requirements.
5. Experimental stages, failure modes, and validation criteria.
6. Results, reusable discoveries, and diffusion channels.

A preliminary effort model is `research_effort = baseline × skill × equipment × knowledge × material_availability`. This is an effort estimator, **not** an automatic discovery probability. Discovery must depend on experiment outcomes and validation. Use deterministic random streams or reproducible event scheduling so camera distance never changes outcomes.

## Knowledge progression

**Observed → Hypothesized → Experimented → Validated → Understood → Deployable → Widely adopted**.

Knowledge spreads through apprenticeship, migration, trade, schools, books, communication networks, diplomacy, espionage, and reverse engineering. Technologies may be independently discovered, forgotten, preserved, or rediscovered. Understanding a technology does not guarantee access to the materials and infrastructure needed to use it.

## Integration with other systems

- Research inputs and outputs reference canonical resource IDs and production recipes.
- Facilities reference canonical building IDs, construction stages, workforce, location suitability, maintenance, and assets.
- Ordinary crafting and farming can yield discoveries without formal facilities.
- Research operates offscreen; rendering and animation are strictly presentation-only.
- Avoid duplicate technologies and arbitrary era-based automatic unlocks.
- Advanced projects require realistic supporting infrastructure and supply chains.

## Instructions for Dot

Save this document in OriginFall planning materials. Reserve a dedicated research-building category across all eras, reconcile provisional `BLD-TECH` IDs with the main building registry, and expand individual facilities into full construction/operation/asset records later. **Do not begin game implementation without explicit authorization.**
