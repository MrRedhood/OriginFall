# OriginFall — Research, Knowledge and Technology Development Requirements

**Planning only, 26 December 2026.** Companion to the original [technology research and discovery buildings](originfall_technology_research_buildings.md). This document preserves additional requirements in Aman's accompanying message that are not fully enumerated in the attached specification. No game implementation is authorized.

## Research facilities and historical range

Citizens discover technologies through ordinary observation, experimentation, practical experience and knowledge preservation. Years elapsed alone never unlock a technology. Research facilities accelerate, organize and improve reproducibility without being mandatory for early discoveries. Reserve a dedicated category comprising hundreds of meaningful designs distributed across historical eras.

| Era | Candidate facilities | Research fields |
|---|---|---|
| Stone Age | Experimentation camp, toolmaking research shelter, fire experimentation site, plant observation hut | Stone tools, fire management, hunting methods, plant knowledge |
| Neolithic | Agricultural experimentation field, seed selection hut, animal breeding station, pottery experimentation workshop | Farming, domestication, pottery, irrigation |
| Bronze Age | Metallurgy experimentation furnace, astronomical observation platform, early mathematics school, construction experimentation yard | Bronze production, calendars, surveying, architecture |
| Iron Age | Ironworking research forge, military engineering workshop, road engineering yard | Ironworking, tools, infrastructure |
| Classical | Library, academy, medical study center, mechanical experimentation workshop | Mathematics, medicine, engineering, philosophy |
| Medieval | University, alchemical laboratory, observatory, agricultural research estate | Chemistry precursors, astronomy, farming, mechanical engineering |
| Early modern | Scientific laboratory, navigation school, anatomical research center, engineering institute | Scientific methods, navigation, medicine, physics |
| Industrial | Industrial research laboratory, electrical experimentation workshop, chemical research institute | Steam, electricity, industrial chemistry |
| Modern | University research campus, electronics laboratory, pharmaceutical research center, aerospace laboratory | Computing, medicine, aviation, electronics |
| Advanced modern | AI research institute, biotechnology laboratory, quantum research center, materials science laboratory | AI, genetics, quantum technologies, advanced materials |
| Space Age | Orbital research station, planetary science laboratory, space engineering institute | Spaceflight, extraterrestrial geology, life-support systems |
| Far future | Advanced physics institute, interplanetary research complex, speculative technology laboratory | Advanced propulsion, novel materials, future technologies |

These facility names are candidates, not assigned sequential definitions. An early individual may experiment without holding a formal modern research profession.

## Workers and expertise

| Profession | Responsibility |
|---|---|
| Experimenter | Tests ideas and materials |
| Toolmaker | Improves tools and manufacturing techniques |
| Herbalist | Studies useful plants |
| Agricultural researcher | Tests crops and farming methods |
| Animal breeder | Develops domestication and breeding knowledge |
| Metallurgist | Studies ores, alloys and smelting |
| Scholar | Preserves and develops knowledge |
| Mathematician | Develops mathematical methods |
| Engineer | Designs and improves technologies |
| Physician-researcher | Investigates health and treatment |
| Chemist | Studies substances and reactions |
| Physicist | Studies physical processes |
| Biologist | Studies organisms and ecosystems |
| Computer scientist | Develops computational technologies |
| Aerospace engineer | Develops aircraft and spacecraft technologies |

Professions emerge from civilization development, education and existing knowledge. Model citizen skills independently of job titles; knowledge, tools and actual practice determine eligibility. Facility research specializations must not all be equally effective at every field.

## Dependency network and discovery

Use a technology dependency network rather than automatic era unlocks or arbitrary research-point thresholds. Research combines existing knowledge, experimentation, materials, skilled workers, equipment and time. Alternative prerequisite routes and independent discovery allow geographically and culturally distinct civilizations to develop in different orders.

Bronze production example: access to copper-bearing minerals and tin-bearing minerals or suitable feedstock, knowledge of furnace construction and metalworking, suitable fuel, eligible workers, successful alloy experimentation and preserved results. Trade can supply bronze even before local manufacturing capability exists. Do not assume trade possession grants manufacturing knowledge or local feedstock availability.

The four provisional BLD-TECH examples in the attached document have actual proposed construction amounts, staff, locations, inputs, outputs and maintenance/risk dependencies. Reconcile them with the existing sequential catalog before assigning canonical IDs. Agricultural field trials can be seasonal or multi-year; failed metallurgical experiments can consume resources and damage equipment while generating useful evidence. Modern research requires funding, trained staff, equipment, utilities and maintenance. Keep research effects as in-game abstractions, not executable real-world hazardous instructions.

| Field | Representative discoveries |
|---|---|
| Survival | Fire management, shelter construction, food preservation |
| Agriculture | Domestication, irrigation, fertilizers, mechanized farming |
| Animal science | Breeding, veterinary medicine, livestock management |
| Materials | Ceramics, metallurgy, alloys, composites |
| Construction | Masonry, arches, reinforced concrete, skyscrapers |
| Transportation | Wheels, sailing, engines, aviation, spacecraft |
| Energy | Waterwheels, steam engines, electricity, nuclear energy |
| Medicine | Sanitation, surgery, vaccines, biotechnology |
| Communication | Writing, printing, telegraphy, radio, internet |
| Computing | Mechanical computing, electronics, software, AI |
| Military | Abstract fortifications, military technology and logistics |
| Environmental science | Conservation, climate modeling, pollution control |
| Space exploration | Rockets, orbital stations, planetary settlements |
| Advanced science | Quantum technologies, advanced propulsion, speculative physics |

## Effort, evidence, validation and knowledge diffusion

Provisional effort estimate: R = B × S × E × K × M.

- R: accumulated effective research effort.
- B: baseline research effort.
- S: researcher skill factor.
- E: equipment and facility effectiveness.
- K: existing knowledge and prerequisite factor.
- M: actual material and experimental-resource availability.

This is not a direct discovery probability or a guarantee of success when a progress bar is full. Model hypotheses, experiments, outcomes, prototypes where applicable, field trials and validation criteria. Deduct physically supplied materials, labor, time and equipment capacity; preserve byproducts and waste through the resource ledger. A successful experiment must be validated and retained; failed experiments may add evidence, not automatic technology unlocks.

Represent observed, hypothesized, experimented, validated/discovered, understood, practically deployable and widely adopted states. Knowledge diffuses through apprenticeships, schools, libraries, universities, books, communication technologies, trade, migration, diplomacy, observation, abstract espionage and reverse engineering of acquired artifacts. Knowledge may be lost when practitioners die or records/infrastructure disappear, or preserved and rediscovered. A settlement may understand a steam engine but lack materials and manufacturing infrastructure to deploy it.

Independent research networks must continue on the authoritative fixed game-time clock when offscreen; distant research may aggregate using deterministic event scheduling or reproducible random streams. Preserve experimental state, resources, evidence and identity across save/load and simulation LOD; the player's camera or frame rate cannot influence results.

## Integration and future acceptance gates

- Research facilities use the [construction and site system](../buildings/construction_and_location_system.md), [catalog register](../buildings/catalog_register.md), canonical resource registry, production recipes, technology dependencies, skills, jobs, social records, maintenance and modular visual assets.
- Validate stable technology and experiment IDs; distinguish knowledge from production availability. Avoid cyclic prerequisites without feasible starting alternatives and duplicate functional discoveries.
- Ordinary activity must be capable of discovering appropriate early technologies with no formal research building. Organized facilities require actual eligible workers, material, tools and time.
- Test failed trials that consume input, knowledge diffusion across citizens/settlements, independent discovery, preservation/loss/rediscovery, imported goods without manufacturing capability, supply interruptions and successful deployment only after required supporting infrastructure exists.
- Test deterministic results for equivalent simulation states, offscreen vs visible research, paused/resumed experiments, save migration and actual Android resource budgets. Never claim a discovered or implemented technology from a planning entry alone.
- Upcoming sequential building Batch 005 remains mining, quarrying, geological gathering and mineral processing. Research receives dedicated catalog batches later; related experimentation structures may also appear in other categories but must share canonical definitions.

All requirements remain proposed game mechanics; no actual code, assets, installation, or deployment should begin until Aman explicitly directs development to start.
