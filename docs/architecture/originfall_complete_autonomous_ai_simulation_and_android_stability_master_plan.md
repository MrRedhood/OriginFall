# OriginFall — Autonomous AI, Player Authority & Crash-Resilient World Simulation

**Status:** Canonical planning specification; no implementation authorized.  
**Version:** 1.0 · 2026-12-26  
**Platform target:** Android 7+, including low-end devices with approximately 3 GB RAM.  
**World:** At least 10 trillion km² of procedurally generated surface area, streamed by chunks and simulated at multiple levels of detail.

## 1. Immutable game canon and authority contract

- The original human founders are **Om (18), Mira (28), Ananya (23), Kavya (25), Ishita (30)**. Exactly five human founders arrive from Earth. Other intelligent species can inhabit OriginFall.
- **SURVIVE** is the only permanent overarching mission. **Game over occurs only when the count of living biological humans is exactly zero.** No birth, infertility, a childless generation, or an elderly last survivor does not by itself end the game.
- The player has comprehensive **strategic direction**: place buildings and infrastructure, choose settlement sites, set zoning, resource targets, trade offers and routes, expedition destinations, research priorities, laws, diplomacy and military objectives. These are directives, **not possession of individual minds**.
- NPCs autonomously decide whether and how to comply based on ability, knowledge, employment, safety, personality, beliefs, loyalty, incentives, relationships and consent. The simulation records refusal, negotiation, resignation, migration, protest, rebellion and other plausible responses.
- **Romantic love, affirmative consent, adult reproductive compatibility and reproductive choice** govern ordinary human conception. The player can attempt coercive or abusive policies, but commands do not overwrite desire or guarantee pregnancy; represent abuse through resistance and social/legal consequences without depicting sexual violence. Psychological crises must never be an automatic punishment or sensationalized spectacle.
- All five founders die simultaneously **32 years after arrival, when Om turns 50** (Mira 60, Ananya 55, Kavya 57, Ishita 62) and become Worldbound. This is a fixed narrative event; earlier death, resurrection and continuity edge cases require explicit game-rule handling, not silent contradictions.
- Their Great Ascension triggers **2× original world resource capacity** plus continuing regeneration. Local deposits can still be exhausted temporarily; extraction and transport remain necessary. Worldbound spirits do **not** count as living humans.
- Buildings are **exterior-only**. Indoor labor, family life, intimacy, sleep and manufacturing are abstract simulations, not traversable rooms. Night windows glow through emissive materials; only a tightly capped number of nearby dynamic outdoor lights may be used.
- Core simulation runs **offline**, without requiring a cloud LLM. AI means deterministic/rule-based game simulation: utility AI, hierarchical planners, state machines, event systems, stochastic models, and aggregate population simulation.

## 2. Fundamental AI design

**Not pure randomness:** `Decision = valid actions → hard constraints → needs/goals → utility scoring → bounded randomness → action → consequences`. Randomness varies plausible outcomes; it never ignores physical prerequisites, character agency or established world rules.

**Orders are proposals to agents:** Player action creates an `Order` with target, priority, resources, location, legality, expected labor, deadline and risks. NPC/faction evaluators may accept, counteroffer, defer, refuse or actively oppose. Execution requires actual workers, access, technology, logistics and time. Feedback explicitly explains why an order failed.

**Trait model:** `genetic predisposition + developmental influences + culture + lived experiences + current state → observed behavior`. Inherited aptitudes are probabilistic, not predetermined personality or profession. Babies, children, teens, adults and elders use species-specific development; minors are never eligible for reproductive interactions.

**Event causality:** Every major world event carries a cause ID, affected entities, timestamps, state deltas and an optional human-readable explanation. Preserve historical records compactly, not as unlimited full-resolution logs.

## 3. Complete AI simulation catalog

The following modules are a **comprehensive initial implementation scope**, not a claim that every possible real-world process can be individually simulated. Each module specifies the behavior to model; all use the performance tiers and failure protections in Sections 4–10.

### Individual cognition and agency

| ID | Simulation | Required behavior | Distant/offscreen approximation |
|---|---|---|---|
| SIM-0001 | Needs and survival priorities | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Household/cohort statistics; expand to individuals only when relevant |
| SIM-0002 | Goal selection and utility scoring | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Household/cohort statistics; expand to individuals only when relevant |
| SIM-0003 | Personality expression and behavioral tendencies | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Household/cohort statistics; expand to individuals only when relevant |
| SIM-0004 | Heritable temperament and aptitudes | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Household/cohort statistics; expand to individuals only when relevant |
| SIM-0005 | Learning and skill acquisition | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Household/cohort statistics; expand to individuals only when relevant |
| SIM-0006 | Memory formation, decay and recall | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Household/cohort statistics; expand to individuals only when relevant |
| SIM-0007 | Emotion, mood and stress regulation | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Household/cohort statistics; expand to individuals only when relevant |
| SIM-0008 | Fear, trauma and recovery | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Household/cohort statistics; expand to individuals only when relevant |
| SIM-0009 | Trust, loyalty and perceived legitimacy | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Household/cohort statistics; expand to individuals only when relevant |
| SIM-0010 | Autonomy, refusal and negotiation | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Household/cohort statistics; expand to individuals only when relevant |
| SIM-0011 | Daily routines and sleep | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Household/cohort statistics; expand to individuals only when relevant |
| SIM-0012 | Individual planning and task interruption | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Household/cohort statistics; expand to individuals only when relevant |
| SIM-0013 | Risk estimation and uncertainty | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Household/cohort statistics; expand to individuals only when relevant |
| SIM-0014 | Social reputation and rumor | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Household/cohort statistics; expand to individuals only when relevant |
| SIM-0015 | Moral values and belief change | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Household/cohort statistics; expand to individuals only when relevant |
| SIM-0016 | Habit formation and behavior adaptation | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Household/cohort statistics; expand to individuals only when relevant |
| SIM-0017 | Disability, injury accommodation and accessibility | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Household/cohort statistics; expand to individuals only when relevant |
| SIM-0018 | Life goals and personal aspirations | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Household/cohort statistics; expand to individuals only when relevant |

### Families, reproduction and generations

| ID | Simulation | Required behavior | Distant/offscreen approximation |
|---|---|---|---|
| SIM-0019 | Attraction and romantic compatibility | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Household/cohort statistics; expand to individuals only when relevant |
| SIM-0020 | Mutual love and relationship commitment | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Household/cohort statistics; expand to individuals only when relevant |
| SIM-0021 | Consent and reproductive choice | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Household/cohort statistics; expand to individuals only when relevant |
| SIM-0022 | Partnership formation and dissolution | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Household/cohort statistics; expand to individuals only when relevant |
| SIM-0023 | Fertility and reproductive compatibility | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Household/cohort statistics; expand to individuals only when relevant |
| SIM-0024 | Conception and pregnancy | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Household/cohort statistics; expand to individuals only when relevant |
| SIM-0025 | Birth and neonatal survival | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Household/cohort statistics; expand to individuals only when relevant |
| SIM-0026 | Infant care and dependency | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Household/cohort statistics; expand to individuals only when relevant |
| SIM-0027 | Childhood growth and milestones | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Household/cohort statistics; expand to individuals only when relevant |
| SIM-0028 | Adolescent development and education | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Household/cohort statistics; expand to individuals only when relevant |
| SIM-0029 | Adult body and age-related changes | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Household/cohort statistics; expand to individuals only when relevant |
| SIM-0030 | Elder care and mortality | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Household/cohort statistics; expand to individuals only when relevant |
| SIM-0031 | Genetic inheritance and rare variation | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Household/cohort statistics; expand to individuals only when relevant |
| SIM-0032 | Family resemblance and anti-clone diversity | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Household/cohort statistics; expand to individuals only when relevant |
| SIM-0033 | Hereditary personality predispositions | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Household/cohort statistics; expand to individuals only when relevant |
| SIM-0034 | Parenting styles and guardianship | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Household/cohort statistics; expand to individuals only when relevant |
| SIM-0035 | Family trees and kinship rules | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Household/cohort statistics; expand to individuals only when relevant |
| SIM-0036 | Household formation and migration | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Household/cohort statistics; expand to individuals only when relevant |
| SIM-0037 | Inheritance of possessions and obligations | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Household/cohort statistics; expand to individuals only when relevant |
| SIM-0038 | Intergenerational cultural transmission | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Household/cohort statistics; expand to individuals only when relevant |
| SIM-0039 | Family conflict and reconciliation | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Household/cohort statistics; expand to individuals only when relevant |
| SIM-0040 | Reproductive coercion resistance and social consequences | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Household/cohort statistics; expand to individuals only when relevant |
| SIM-0041 | Founder Worldbound Ascension and succession | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Household/cohort statistics; expand to individuals only when relevant |

### Society, institutions and culture

| ID | Simulation | Required behavior | Distant/offscreen approximation |
|---|---|---|---|
| SIM-0042 | Friendship, rivalries and social networks | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Settlement/faction aggregates, periodic event-driven updates |
| SIM-0043 | Community cooperation and mutual aid | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Settlement/faction aggregates, periodic event-driven updates |
| SIM-0044 | Social norms and etiquette | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Settlement/faction aggregates, periodic event-driven updates |
| SIM-0045 | Language change and dialects | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Settlement/faction aggregates, periodic event-driven updates |
| SIM-0046 | Names, identity and naming customs | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Settlement/faction aggregates, periodic event-driven updates |
| SIM-0047 | Education systems and literacy | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Settlement/faction aggregates, periodic event-driven updates |
| SIM-0048 | Religion, myth and philosophy | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Settlement/faction aggregates, periodic event-driven updates |
| SIM-0049 | Festivals, ceremonies and traditions | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Settlement/faction aggregates, periodic event-driven updates |
| SIM-0050 | Arts, music and storytelling | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Settlement/faction aggregates, periodic event-driven updates |
| SIM-0051 | Cultural diffusion and assimilation | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Settlement/faction aggregates, periodic event-driven updates |
| SIM-0052 | Social stratification and mobility | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Settlement/faction aggregates, periodic event-driven updates |
| SIM-0053 | Inequality and poverty | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Settlement/faction aggregates, periodic event-driven updates |
| SIM-0054 | Migration and integration | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Settlement/faction aggregates, periodic event-driven updates |
| SIM-0055 | Discrimination and institutional reform | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Settlement/faction aggregates, periodic event-driven updates |
| SIM-0056 | Public opinion and protest | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Settlement/faction aggregates, periodic event-driven updates |
| SIM-0057 | Media and information propagation | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Settlement/faction aggregates, periodic event-driven updates |
| SIM-0058 | Crime prevention, investigation and justice | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Settlement/faction aggregates, periodic event-driven updates |
| SIM-0059 | Prisons, rehabilitation and reintegration | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Settlement/faction aggregates, periodic event-driven updates |
| SIM-0060 | Corruption and whistleblowing | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Settlement/faction aggregates, periodic event-driven updates |
| SIM-0061 | Public health behavior and sanitation | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Settlement/faction aggregates, periodic event-driven updates |
| SIM-0062 | Social welfare and disaster relief | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Settlement/faction aggregates, periodic event-driven updates |
| SIM-0063 | Demographic trends and census | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Settlement/faction aggregates, periodic event-driven updates |

### Politics, governance and diplomacy

| ID | Simulation | Required behavior | Distant/offscreen approximation |
|---|---|---|---|
| SIM-0064 | Settlement leadership and succession | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Settlement/faction aggregates, periodic event-driven updates |
| SIM-0065 | Tribal councils and customary law | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Settlement/faction aggregates, periodic event-driven updates |
| SIM-0066 | Political party emergence and membership | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Settlement/faction aggregates, periodic event-driven updates |
| SIM-0067 | Political campaigns and elections | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Settlement/faction aggregates, periodic event-driven updates |
| SIM-0068 | Coalitions and legislative negotiation | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Settlement/faction aggregates, periodic event-driven updates |
| SIM-0069 | Policy drafting, enforcement and revision | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Settlement/faction aggregates, periodic event-driven updates |
| SIM-0070 | Taxation and public budgets | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Settlement/faction aggregates, periodic event-driven updates |
| SIM-0071 | Government legitimacy and accountability | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Settlement/faction aggregates, periodic event-driven updates |
| SIM-0072 | Civil rights and personal freedoms | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Settlement/faction aggregates, periodic event-driven updates |
| SIM-0073 | Civil unrest, strikes and rebellion | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Settlement/faction aggregates, periodic event-driven updates |
| SIM-0074 | Separatism and territorial autonomy | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Settlement/faction aggregates, periodic event-driven updates |
| SIM-0075 | Diplomatic recognition and embassies | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Settlement/faction aggregates, periodic event-driven updates |
| SIM-0076 | Treaties, alliances and trade agreements | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Settlement/faction aggregates, periodic event-driven updates |
| SIM-0077 | Border claims and territorial disputes | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Settlement/faction aggregates, periodic event-driven updates |
| SIM-0078 | Espionage and counterintelligence abstraction | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Settlement/faction aggregates, periodic event-driven updates |
| SIM-0079 | Peace negotiations and mediation | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Settlement/faction aggregates, periodic event-driven updates |
| SIM-0080 | International organizations and federations | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Settlement/faction aggregates, periodic event-driven updates |
| SIM-0081 | Sanctions and embargoes | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Settlement/faction aggregates, periodic event-driven updates |
| SIM-0082 | Colonial expansion and settlement governance | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Settlement/faction aggregates, periodic event-driven updates |
| SIM-0083 | Civilization collapse and institutional recovery | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Settlement/faction aggregates, periodic event-driven updates |

### Economy, labor and infrastructure

| ID | Simulation | Required behavior | Distant/offscreen approximation |
|---|---|---|---|
| SIM-0084 | Employment, wages and occupations | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Regional production/consumption, stocks, capacity and route flows |
| SIM-0085 | Labor allocation and worker refusal | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Regional production/consumption, stocks, capacity and route flows |
| SIM-0086 | Crafting and manufacturing chains | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Regional production/consumption, stocks, capacity and route flows |
| SIM-0087 | Supply and demand and price discovery | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Regional production/consumption, stocks, capacity and route flows |
| SIM-0088 | Barter, money and banking | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Regional production/consumption, stocks, capacity and route flows |
| SIM-0089 | Credit, debt and default | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Regional production/consumption, stocks, capacity and route flows |
| SIM-0090 | Business creation and competition | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Regional production/consumption, stocks, capacity and route flows |
| SIM-0091 | Markets, taxation and tariffs | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Regional production/consumption, stocks, capacity and route flows |
| SIM-0092 | Trade route formation and routing | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Regional production/consumption, stocks, capacity and route flows |
| SIM-0093 | Warehouse inventory and spoilage | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Regional production/consumption, stocks, capacity and route flows |
| SIM-0094 | Logistics, freight and bottlenecks | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Regional production/consumption, stocks, capacity and route flows |
| SIM-0095 | Construction orders and site selection | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Regional production/consumption, stocks, capacity and route flows |
| SIM-0096 | Building operation and maintenance | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Regional production/consumption, stocks, capacity and route flows |
| SIM-0097 | Road, rail, port and airport operation | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Regional production/consumption, stocks, capacity and route flows |
| SIM-0098 | Public transit and travel demand | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Regional production/consumption, stocks, capacity and route flows |
| SIM-0099 | Power generation and grid balancing | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Regional production/consumption, stocks, capacity and route flows |
| SIM-0100 | Water sourcing, treatment and distribution | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Regional production/consumption, stocks, capacity and route flows |
| SIM-0101 | Waste handling and recycling | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Regional production/consumption, stocks, capacity and route flows |
| SIM-0102 | Telecommunications and information networks | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Regional production/consumption, stocks, capacity and route flows |
| SIM-0103 | Housing allocation without interiors | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Regional production/consumption, stocks, capacity and route flows |
| SIM-0104 | Food security and rationing | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Regional production/consumption, stocks, capacity and route flows |
| SIM-0105 | Resource depletion and regeneration | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Regional production/consumption, stocks, capacity and route flows |
| SIM-0106 | Mining geology and deposit discovery | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Regional production/consumption, stocks, capacity and route flows |
| SIM-0107 | Forestry and timber harvest | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Regional production/consumption, stocks, capacity and route flows |
| SIM-0108 | Agriculture, crop seasons and soil health | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Regional production/consumption, stocks, capacity and route flows |
| SIM-0109 | Animal husbandry and veterinary care | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Regional production/consumption, stocks, capacity and route flows |
| SIM-0110 | Fishing and aquaculture | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Regional production/consumption, stocks, capacity and route flows |
| SIM-0111 | Infrastructure aging and failure | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Regional production/consumption, stocks, capacity and route flows |
| SIM-0112 | Technological substitution and obsolescence | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Regional production/consumption, stocks, capacity and route flows |

### Exploration, science and technology

| ID | Simulation | Required behavior | Distant/offscreen approximation |
|---|---|---|---|
| SIM-0113 | Player-directed expeditions and destinations | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Settlement/faction aggregates, periodic event-driven updates |
| SIM-0114 | NPC-led opportunistic exploration | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Settlement/faction aggregates, periodic event-driven updates |
| SIM-0115 | Terrain discovery and map knowledge | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Settlement/faction aggregates, periodic event-driven updates |
| SIM-0116 | Navigation and route planning | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Settlement/faction aggregates, periodic event-driven updates |
| SIM-0117 | Weather-aware expedition decisions | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Settlement/faction aggregates, periodic event-driven updates |
| SIM-0118 | Hazard assessment and retreat | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Settlement/faction aggregates, periodic event-driven updates |
| SIM-0119 | Research agenda and player priorities | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Settlement/faction aggregates, periodic event-driven updates |
| SIM-0120 | Scientific hypothesis and experimentation | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Settlement/faction aggregates, periodic event-driven updates |
| SIM-0121 | Discovery prerequisites and knowledge transfer | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Settlement/faction aggregates, periodic event-driven updates |
| SIM-0122 | Education, libraries and archives | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Settlement/faction aggregates, periodic event-driven updates |
| SIM-0123 | Engineering prototypes and testing | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Settlement/faction aggregates, periodic event-driven updates |
| SIM-0124 | Technology diffusion and trade secrets | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Settlement/faction aggregates, periodic event-driven updates |
| SIM-0125 | Archaeology and ancient ruins | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Settlement/faction aggregates, periodic event-driven updates |
| SIM-0126 | First contact with other species | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Settlement/faction aggregates, periodic event-driven updates |
| SIM-0127 | Spaceflight and extraterrestrial exploration | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Settlement/faction aggregates, periodic event-driven updates |
| SIM-0128 | Surveying and cartography | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Settlement/faction aggregates, periodic event-driven updates |
| SIM-0129 | Settlement site evaluation | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Settlement/faction aggregates, periodic event-driven updates |
| SIM-0130 | Resource prospecting and geological surveys | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Settlement/faction aggregates, periodic event-driven updates |

### Conflict, security and military

| ID | Simulation | Required behavior | Distant/offscreen approximation |
|---|---|---|---|
| SIM-0131 | Threat assessment and defense posture | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Faction strength, supply, attrition and front-level resolution |
| SIM-0132 | Military recruitment and training | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Faction strength, supply, attrition and front-level resolution |
| SIM-0133 | Army logistics and supply lines | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Faction strength, supply, attrition and front-level resolution |
| SIM-0134 | Strategic war goals and declarations | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Faction strength, supply, attrition and front-level resolution |
| SIM-0135 | Tactical engagement at active front | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Faction strength, supply, attrition and front-level resolution |
| SIM-0136 | Abstract distant battle resolution | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Faction strength, supply, attrition and front-level resolution |
| SIM-0137 | Fortifications and siege outcomes | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Faction strength, supply, attrition and front-level resolution |
| SIM-0138 | Morale, desertion and surrender | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Faction strength, supply, attrition and front-level resolution |
| SIM-0139 | Civilian evacuation and protection | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Faction strength, supply, attrition and front-level resolution |
| SIM-0140 | Casualties, injuries and medical support | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Faction strength, supply, attrition and front-level resolution |
| SIM-0141 | Occupation, resistance and insurgency | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Faction strength, supply, attrition and front-level resolution |
| SIM-0142 | Ceasefires and peace settlement | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Faction strength, supply, attrition and front-level resolution |
| SIM-0143 | Banditry and settlement security | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Faction strength, supply, attrition and front-level resolution |
| SIM-0144 | Refugee flows and postwar recovery | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Faction strength, supply, attrition and front-level resolution |
| SIM-0145 | Historical grievances and reconciliation | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Faction strength, supply, attrition and front-level resolution |

### Ecology, environment and other species

| ID | Simulation | Required behavior | Distant/offscreen approximation |
|---|---|---|---|
| SIM-0146 | Weather, seasons and local climate | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Biome-cell stocks, flows, birth/death rates and hazard probabilities |
| SIM-0147 | Hydrology, rivers and groundwater | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Biome-cell stocks, flows, birth/death rates and hazard probabilities |
| SIM-0148 | Floods, droughts and storms | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Biome-cell stocks, flows, birth/death rates and hazard probabilities |
| SIM-0149 | Wildfires and fire spread | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Biome-cell stocks, flows, birth/death rates and hazard probabilities |
| SIM-0150 | Earthquakes and geological hazards | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Biome-cell stocks, flows, birth/death rates and hazard probabilities |
| SIM-0151 | Soil erosion and nutrient cycles | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Biome-cell stocks, flows, birth/death rates and hazard probabilities |
| SIM-0152 | Vegetation succession and seed dispersal | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Biome-cell stocks, flows, birth/death rates and hazard probabilities |
| SIM-0153 | Forest competition and canopy growth | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Biome-cell stocks, flows, birth/death rates and hazard probabilities |
| SIM-0154 | Wildlife movement and habitat selection | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Biome-cell stocks, flows, birth/death rates and hazard probabilities |
| SIM-0155 | Predator-prey and food web dynamics | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Biome-cell stocks, flows, birth/death rates and hazard probabilities |
| SIM-0156 | Animal reproduction and aging | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Biome-cell stocks, flows, birth/death rates and hazard probabilities |
| SIM-0157 | Animal domestication and training | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Biome-cell stocks, flows, birth/death rates and hazard probabilities |
| SIM-0158 | Species-specific sapient behavior | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Biome-cell stocks, flows, birth/death rates and hazard probabilities |
| SIM-0159 | Species-specific life stages and reproduction | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Biome-cell stocks, flows, birth/death rates and hazard probabilities |
| SIM-0160 | Inter-species diplomacy and trade | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Biome-cell stocks, flows, birth/death rates and hazard probabilities |
| SIM-0161 | Cross-species disease ecology | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Biome-cell stocks, flows, birth/death rates and hazard probabilities |
| SIM-0162 | Pollination and plant-animal interaction | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Biome-cell stocks, flows, birth/death rates and hazard probabilities |
| SIM-0163 | Invasive species and ecological imbalance | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Biome-cell stocks, flows, birth/death rates and hazard probabilities |
| SIM-0164 | Biodiversity and extinction risk | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Biome-cell stocks, flows, birth/death rates and hazard probabilities |
| SIM-0165 | Ocean currents and marine food webs | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Biome-cell stocks, flows, birth/death rates and hazard probabilities |
| SIM-0166 | Airborne species migration | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Biome-cell stocks, flows, birth/death rates and hazard probabilities |
| SIM-0167 | Pollution and environmental remediation | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Biome-cell stocks, flows, birth/death rates and hazard probabilities |
| SIM-0168 | Resource renewal after Great Ascension | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Biome-cell stocks, flows, birth/death rates and hazard probabilities |

### Health, safety and disaster response

| ID | Simulation | Required behavior | Distant/offscreen approximation |
|---|---|---|---|
| SIM-0169 | Nutrition, hydration and fatigue | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Settlement/faction aggregates, periodic event-driven updates |
| SIM-0170 | Disease exposure and infection progression | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Settlement/faction aggregates, periodic event-driven updates |
| SIM-0171 | Immunity, vaccination and healthcare | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Settlement/faction aggregates, periodic event-driven updates |
| SIM-0172 | Maternal and infant healthcare | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Settlement/faction aggregates, periodic event-driven updates |
| SIM-0173 | Injury, wound care and recovery | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Settlement/faction aggregates, periodic event-driven updates |
| SIM-0174 | Mental wellbeing and social support | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Settlement/faction aggregates, periodic event-driven updates |
| SIM-0175 | Age-related illness and mortality | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Settlement/faction aggregates, periodic event-driven updates |
| SIM-0176 | Epidemic surveillance and response | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Settlement/faction aggregates, periodic event-driven updates |
| SIM-0177 | Hospital staffing and capacity | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Settlement/faction aggregates, periodic event-driven updates |
| SIM-0178 | Emergency alerts and evacuation | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Settlement/faction aggregates, periodic event-driven updates |
| SIM-0179 | Food and water contamination | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Settlement/faction aggregates, periodic event-driven updates |
| SIM-0180 | Occupational safety and accidents | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Settlement/faction aggregates, periodic event-driven updates |
| SIM-0181 | Heat, cold and exposure | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Settlement/faction aggregates, periodic event-driven updates |
| SIM-0182 | Disaster relief and reconstruction | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Settlement/faction aggregates, periodic event-driven updates |

### History, player interaction and world persistence

| ID | Simulation | Required behavior | Distant/offscreen approximation |
|---|---|---|---|
| SIM-0183 | Player construction and placement validation | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Persistent events, compact snapshots and prioritized summaries |
| SIM-0184 | Player trade and economic directives | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Persistent events, compact snapshots and prioritized summaries |
| SIM-0185 | Player settlement founding and zoning | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Persistent events, compact snapshots and prioritized summaries |
| SIM-0186 | Player exploration and research priorities | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Persistent events, compact snapshots and prioritized summaries |
| SIM-0187 | Player diplomacy and military directives | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Persistent events, compact snapshots and prioritized summaries |
| SIM-0188 | NPC interpretation and acceptance of orders | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Persistent events, compact snapshots and prioritized summaries |
| SIM-0189 | Refusal, protest, flight and retaliation | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Persistent events, compact snapshots and prioritized summaries |
| SIM-0190 | Player reputation and historical legacy | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Persistent events, compact snapshots and prioritized summaries |
| SIM-0191 | Event chronicle and civilization history | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Persistent events, compact snapshots and prioritized summaries |
| SIM-0192 | Quest and emergent event generation | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Persistent events, compact snapshots and prioritized summaries |
| SIM-0193 | Generational genealogies and founder lineage | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Persistent events, compact snapshots and prioritized summaries |
| SIM-0194 | Human-extinction-only game over | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Persistent events, compact snapshots and prioritized summaries |
| SIM-0195 | Year-32 synchronized founder ascension | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Persistent events, compact snapshots and prioritized summaries |
| SIM-0196 | Double resource capacity and renewable stocks | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Persistent events, compact snapshots and prioritized summaries |
| SIM-0197 | Unloaded-world aggregate progression | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Persistent events, compact snapshots and prioritized summaries |
| SIM-0198 | Chunk streaming and persistence | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Persistent events, compact snapshots and prioritized summaries |
| SIM-0199 | Save, reload and deterministic replay | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Persistent events, compact snapshots and prioritized summaries |
| SIM-0200 | UI event summarization and notification prioritization | Evaluate triggers, prerequisites, decisions, state changes, consequences and audit events | Persistent events, compact snapshots and prioritized summaries |

**Catalog total: 200 simulation modules across 10 domains.** Modules are design responsibilities, not 200 independent per-frame loops.

## 4. Simulation level of detail (SLOD): how an enormous world stays playable

| Tier | Scope | Typical behavior | Example cadence (tunable, not guaranteed) |
|---|---|---|---|
| S0 — Active | Camera-visible actors, active battles, direct interaction | Movement, animation, nearby pathfinding, urgent needs, local combat | Visuals at frame rate; AI decisions at ~2–10 Hz; physics only when needed |
| S1 — Local | Nearby but off-camera actors and buildings | Task plans, inventory transfers, relationships, local hazards | ~0.5–2 Hz or event-driven |
| S2 — Settlement | Unloaded settlements and their population cohorts | Labor, births, deaths, food, health, politics, trade | Every several simulated hours/days |
| S3 — Region | Distant regions, ecology and faction fronts | Aggregate supply, migration, ecology, diplomacy, war | Simulated days/weeks or scheduled events |
| S4 — Planetary | Global statistics, world resource stocks, large historical transitions | Rare global changes, periodic resource regeneration and extinction check | Event-driven and long-interval updates |

**Promotion/demotion:** As the player approaches a settlement, materialize only relevant individuals from saved identities/cohorts; as the player leaves, reconcile their exact changes back into aggregates. Never regenerate named people or family histories arbitrarily. Tier transitions must conserve population, goods, wealth, resource stocks and persistent damage.

**No global per-NPC loop:** The game must not update millions of people individually every frame. Only an active bounded set gets high-frequency AI. Distant NPCs may retain identity and family data while their routine behavior is simulated in cohorts. Important named individuals can receive sparse event-driven updates even when far away.

**Chunk loading is distinct from simulation:** Render/physics chunks can be unloaded while a region's aggregated economy, births, politics, conflict and ecology continue. World generation uses stable seeds plus stored player modifications. Use spatial indexing and a region/sector hierarchy; never enumerate the entire 10-trillion-km² world at once.

## 5. Scheduler, budgets and load shedding

**Target frame budget:** At 30 FPS the total frame time is 33.3 ms; at 60 FPS it is 16.7 ms. These budgets include rendering, input, audio and simulation. The AI must receive a dynamically limited portion of the frame, not monopolize it.

Illustrative starting limits, **to be profiled per device**:

| Budget | Low-end initial policy |
|---|---|
| Main-thread AI | ~0.5–1.5 ms/frame, bounded and interruptible |
| Background simulation | Fixed work quota per tick; yield on thermal/CPU pressure |
| Full-detail thinking agents | Start ~24–48 active; adapt downward/upward based on frame time |
| Local pathfinding | Bounded requests per tick; incremental A* with node/time caps |
| Distant settlement updates | Batched, amortized, prioritized; never all at once |
| Events/UI notifications | Coalesce duplicates; bounded queues; player-important alerts first |
| Cache | Explicit memory ceilings, LRU eviction and compact representations |
| Save operations | Snapshot + journal on worker thread; short atomic commit |

**Adaptive quality:** If rolling frame time, memory pressure or thermal status exceeds thresholds, first reduce distant simulation frequency, pathfinding concurrency, decorative animation, and noncritical AI reevaluations. Do not reduce correctness-critical accounting, game-over checks, consent constraints or save integrity. Restore detail gradually with hysteresis to avoid oscillation.

**Scheduling priority:** (P0) imminent safety, extinction, save consistency, player-facing direct actions; (P1) nearby actors and active crises; (P2) settlement production and orders; (P3) distant factions; (P4) ambient ecology/history. Aged tasks gain bounded priority to prevent starvation.

**Determinism:** Per-world, per-region and per-entity pseudorandom streams seeded from stable identifiers and simulation time. Replayable event logs and deterministic resolution order where feasible. Randomness must not depend on rendering frame rate.

**Example bounded scheduler pseudocode:**

```text
on_simulation_tick():
    budget = adaptive_budget(device_metrics, gameplay_priority)
    process_critical_events_with_reserved_budget()
    while budget.remaining > MIN_JOB_SLICE and queue.has_ready_job():
        job = queue.pop_highest_priority_with_aging()
        result = job.run_incremental(max_steps=STEP_CAP, time_slice=budget.slice)
        validate_and_commit_transaction(result.state_deltas)
        if result.incomplete: queue.defer(job)
    publish_coalesced_ui_events()
```

No unbounded `while`, synchronous full-world scans, or unlimited recursive agent planning on the gameplay thread.

## 6. Memory, persistence and crash recovery

1. **Memory ceilings:** Keep only nearby mesh/texture/animation data, capped AI working sets and a small number of region summaries resident. Pool frequently allocated objects, use compact numeric IDs and arrays for hot data, and prevent runaway allocations.
2. **Persistence:** Stable entity IDs, versioned schema, region-partitioned snapshots, append-only transactional event journal, checksums and atomic file replacement. Keep two known-good save generations.
3. **Write safety:** Commit changes to an isolated region transaction; never half-apply births, deaths, transfers, battle casualties or resource extraction. Crash recovery replays complete journal records only.
4. **Backgrounding:** On Android lifecycle pause, stop expensive work, finish or cancel safe transactions, checkpoint high-priority state, and resume idempotently. Never assume background execution is unlimited.
5. **Corrupt data:** Detect invalid checksums and out-of-range values; quarantine affected records, restore last valid snapshot, and report recovery to the player. Avoid silently inventing missing humans or deleting settlements.
6. **Version migrations:** Migrate saves with tests, backwards-compatible readers where possible, and backups before destructive schema changes.
7. **Event storms:** Deduplicate cascading triggers; cap event fan-out and recursion depth; use circuit breakers for repeatedly failing regions. Deferred events must retain causality.
8. **Asynchronous workers:** Immutable snapshots or message-passing between threads; apply world changes only through validated authoritative transactions. Prevent races between chunk unloading and AI jobs.
9. **Watchdogs:** Detect stuck jobs, repeated pathfinding failure, invalid references and overlong updates; cancel, back off and safely retry rather than blocking the frame.
10. **Fallback behavior:** On severe load, switch distant AI to coarse deterministic aggregate progression and suspend nonessential cosmetic simulations; never fake a successful command without recording its actual outcome.

## 7. Consistency rules and edge cases

- **Population ledger:** births add one living human; deaths subtract one exactly once; migration changes location but not global count; Worldbound ascension does not add living humans. Global extinction check runs after committed population transactions, including during fast-forward and offscreen simulation.
- **Reproduction:** Mutual love, informed adult consent and reproductive compatibility are hard prerequisites for ordinary conception. Forced orders cannot directly set conception state. A fictional genomic diversity mechanism is required to address the five-founder bottleneck; it must be explicitly specified and tested before implementation.
- **Founder Ascension:** At Year 32, the canonical five-founder event occurs together. If a founder dies earlier through gameplay, a story rule must be chosen (e.g., protected destiny until Year 32, or a retained soul imprint); **do not implement contradictory death rules silently**. If humanity is extinct beforehand, the game has already ended.
- **Great Renewal:** `renewable_capacity = 2 * original_capacity` is a world-level cap/reference, while regeneration is a bounded rate with environmental and location rules. Never create resources every render frame; process by region and time delta. Apply no negative inventories, overflow or resource duplication on reload.
- **Economy:** Goods move between inventories via balanced transactions; trade cannot conjure items. Supply lines and labor matter. Aggregate and detailed layers must reconcile without duplication.
- **War:** Named casualties must reconcile with population counts; distant battle approximations must not resurrect dead units or double-count losses. Orders may be refused and desertion is possible.
- **Culture and politics:** Political parties and elections arise only when institutions permit; faction decisions are constrained by knowledge, communication, organization and logistics. Avoid random events without causal explanation.
- **Planet size:** Do not compute or allocate planet-wide tiles. Use 64-bit or wider spatial identifiers where needed, carefully chosen coordinate origins and local floating-origin transforms to avoid precision errors.
- **Species:** Each sapient species has distinct physiology, life-stage timings, reproduction and AI preferences. Cross-species reproduction is disabled unless specifically designed; humans alone determine the human-extinction game-over condition.

## 8. Architecture: data and module boundaries

- **World authority:** Owns immutable world seed, simulation clock, resource accounting, canonical rules and event IDs.
- **Player directive service:** Validates strategic requests and emits orders; never edits NPC feelings directly.
- **Entity/identity store:** Stores persistent people, genealogy, traits, relationships, skills, health and important memories.
- **Behavior engine:** Hybrid utility AI + hierarchical tasks + event-triggered finite-state machines; expensive planners only for selected important agents.
- **Settlement/faction engine:** Aggregate demographics, economy, policy, technology, diplomacy and war.
- **Ecology/physics engine:** Regional environment stocks, hazards and active-area physics.
- **Spatial streaming service:** Chunks, sectors, HLOD, interest management, identity materialization.
- **Scheduler:** Priorities, time slices, fairness, throttling, cancellation and deferred work.
- **Transaction/event bus:** Validated state deltas, replayable history, bounded subscriber fan-out.
- **Persistence service:** Atomic region snapshots, journals, checksums, recovery and migration.
- **UI observability:** Player-facing explanation of decisions, rejection reasons, lineage, politics, trade, wars and historical events.

## 9. Tests and acceptance criteria before release

**Correctness:** deterministic seed replay; zero-population-only game over; no duplicate births/deaths; no negative inventories; no forced romantic consent; stable genealogies; political causality; founder event at exact year; 2× resource capacity with bounded regeneration; no teleporting goods or armies.

**Stress:** simulate 10, 1,000, 100,000 and 1,000,000+ population using increasing aggregate representation; thousands of settlements and active trade routes; multiple wars, epidemics, storms and simultaneous migrations; frequent camera jumps; rapid fast-forward; long-running idle soak tests.

**Android lifecycle:** force-stop during save, low-memory kill, background/foreground repeatedly, thermal throttling, screen rotation, interrupted installation/update, insufficient disk space, corrupt journal, and save migration. Validate recovery and no population duplication.

**Performance gates:** record p50/p95/p99 frame time, main-thread stalls, peak RSS, GC frequency, scheduler backlog, event-queue depth, save latency, battery drain and thermal state on real Android 7+ devices including 3 GB RAM. Adjust budgets based on measurements; **35–60 FPS is an aspiration, not a guaranteed outcome**.

**Game feel:** a player order yields visible action or a reasoned refusal; nearby characters appear individual; distant societies develop plausibly; events can be explained; camera movement never triggers a world-wide simulation spike.

## 10. Recommended phased development sequence (planning only)

1. **Foundation:** IDs, event transactions, save recovery, scheduler, chunk/region partition, deterministic random streams, SLOD transitions.
2. **Human life:** needs, traits, genetics, aging, consent-based love/reproduction, pregnancy, births/deaths, genealogy, extinction check.
3. **Settlement economy:** player orders, NPC compliance/refusal, building placement, farming, inventories, labor, production, trade and research.
4. **Civilization autonomy:** political systems, parties, laws, diplomacy, migration, war and cultural development.
5. **World ecology and 15 species:** species-specific growth, ecosystems, wildlife, disease, disasters, resource regeneration.
6. **Narrative systems:** founders, year-32 Great Ascension, Great Renewal, long-term history and player-facing explanation UI.
7. **Scale/optimization:** low-end profiling, aggregate fidelity, event storms, stress tests, crash recovery and extensive save compatibility.

## 11. Non-negotiable constraints

- **Planning only** until the user explicitly authorizes implementation.
- **No cloud AI dependency** for core NPC and civilization behavior.
- **No explorable interiors**; indoor activities are abstracted.
- **No global real-time simulation of all individuals** across the planet.
- **No player mind-control**; coercive orders have resistance and consequences.
- **No ending except zero living humans.**
- **No claim of crash-proof software**; instead enforce budgets, isolation, validation, monitoring, recovery and device testing.

---

**Integration:** This master plan supersedes earlier generic autonomous-AI descriptions wherever player authority, NPC consent, simulation scale, or performance requirements differ. Existing canonical catalogs for species (`SPC-`), fauna (`FAU-`), buildings (`BLD-`), transport (`MOB-`/`VEH-`/`INF-`), crops (`CRP-`), plants (`PLT-`), energy (`ENG-`) and water (`WTR-`) remain referenced rather than duplicated.
