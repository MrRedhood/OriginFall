# OriginFall — Fauna Systems 003: Genetics, Reproduction, Domestication & Ecological Balancing

**Stage:** Design specification only. **Scope:** all 400 fauna IDs (`FAU-000001`–`FAU-000400`), with a per-ID tuning crosswalk. **Authority:** original species catalogs remain authoritative for species descriptions; this supplement does not replace them.

## 1. Corrections and data-quality gates

- Prior catalog 001 uses five-digit FAU identifiers and catalog 002 uses six digits. **Canonical ID format is `FAU-000001`** (six digits); convert `FAU-00001` to `FAU-000001` without renumbering.
- Some prior species descriptions are broad taxa rather than strict biological species; tag as `taxon_scope=broad` until resolved.
- Catalog 002 has a few inherited placeholder traits (e.g., randomly assigned diurnal/nocturnal status, overly broad reproductive templates). **Do not treat those as facts.** Activity and breeding must be species-reviewed.
- No precise body mass, gestation, fertility, lifespan, habitat range or conservation label is asserted without evidence. Numerical values below are **dimensionless simulation defaults** for prototyping, not biological measurements.
- Fictional taxa require an anatomy, respiration, locomotion, life-history and ecological-energy review before art production.

## 2. Individual entity state

| Field | Data | Update logic |
|---|---|---|
| `species_id`, `individual_id`, `cohort_id` | Stable IDs | Immutable, except cohort membership |
| `age_days`, `life_stage`, `sex_role`, `fertility_state` | Life history | Daily/seasonal |
| `energy_kj`, `hydration`, `fat_reserve`, `body_condition` | Physiology | Consumption − metabolism − movement − reproduction |
| `health`, `injury`, `parasite_load`, `disease_state` | Health | Exposure and recovery |
| `fear`, `stress`, `aggression`, `curiosity`, `habituation` | Behavior | Decay and encounter learning |
| `group_id`, `dominance`, `kinship`, `bond_strength` | Social | Event-driven |
| `home_range`, `migration_route`, `nest_or_den`, `territory` | Space | Seasonal / event-driven |
| `genotype_seed`, `trait_vector`, `pedigree_depth` | Genetics | Conception; deterministic inheritance |
| `trust_by_citizen`, `threat_memory`, `forage_memory` | Memory | Sparse, capped records |

## 3. Reproduction: explicit lifecycle modules

| Module | Typical scope | Required states |
|---|---|---|
| Placental live birth | Most mammals | estrus/season, conception, gestation, birth, lactation, weaning |
| Egg-laying vertebrate | Birds, many reptiles, monotremes | nesting, egg production, incubation, hatching, care |
| Aquatic broadcast spawning | Many fish/invertebrates | spawning aggregation, gamete release, larval transport, settlement |
| Brooding / mouthbrooding | Some fish and invertebrates | egg custody, parental cost, fry release |
| Male pregnancy/brooding | Seahorses and pipefish | mate transfer, brood pouch, release |
| Metamorphosis | Insects, amphibians | egg, larva/nymph, pupa where relevant, adult |
| Eusocial colony | Bees, termites, some wasps | queen/reproductive caste, workers, brood, colony stores, swarming |
| Colonial budding | Corals and selected invertebrates | polyp replication, fragmentation, sexual recruitment |
| Fictional bespoke | Original creatures | must specify a physically plausible lifecycle |

**Breeding gates:** mature compatible reproductive roles, sufficient energy, season/temperature, suitable habitat, nest/den availability, low enough stress, genetic viability and population carrying capacity. Offspring mortality is explicitly simulated; do not apply fixed birth counts without environmental limits.

## 4. Genetics and evolution

Use a **bounded polygenic trait model** rather than thousands of genes. Each species has inherited normalized alleles for: size, speed, stamina, insulation, camouflage, sensory acuity, disease resistance, temperament, fecundity and parental investment. Species-specific masks disable irrelevant traits. Example: `phenotype = clamp(base_species + weighted_alleles + developmental_environment, biological_bounds)`.

- At conception, recombine parental alleles using a seeded deterministic PRNG; rare mutation alters an allele within species limits.
- Inbreeding risk depends on relatedness and effective breeding population; it may reduce juvenile survival or fertility without automatically killing offspring.
- Selection follows actual survival and reproduction, not arbitrary evolution points. Evolutionary change occurs over many generations, with bounded rates and no instant species transformation.
- Migration introduces gene flow. Founder effects and drift are modeled at cohort scale. No cross-species breeding unless an explicit compatible hybridization rule is documented.
- Domestication traits and wild traits are separate; selective breeding shifts population distributions gradually.

## 5. Domestication eligibility and stages

**Eligibility factors:** diet affordable to humans, breeding feasibility in captivity, social tolerance, flight/panic response, aggression risk, handling safety, generation time, habitat needs, disease risk and economic value. A creature may be trainable as an individual but not realistically domesticable as a species.

| Stage | Meaning | Required evidence |
|---|---|---|
| 0 Wild | Avoids or tolerates humans opportunistically | none |
| 1 Habituated | Learns humans are sometimes non-threatening | repeated non-harmful encounters |
| 2 Tamed individual | Learned response to handlers | sustained training, welfare, food |
| 3 Managed breeding | Humans influence mate choice and survival | enclosures, husbandry knowledge |
| 4 Domestic population | Heritable behavioral/physical change over generations | selection, reproductive continuity |
| 5 Specialized breed | Selected production or work traits | long-term breeding and records |

**Candidates for early management:** dog/wolf lineage, goats, sheep, cattle, pigs, horses, donkeys, chickens, ducks, geese, llamas, alpacas, bees and selected fish. **Not all catalog animals are eligible.** Captive breeding, zoo keeping, rehabilitation, and domestication are distinct systems.

## 6. Human–animal relationships

| Scenario | Animal perception | Possible actions | Citizen consequences |
|---|---|---|---|
| Farmer near grazing herbivore | distance, offspring, crop access | graze, retreat, warn, defend | crop loss, tolerance, injury risk |
| Hunter stalks herd | wind, cover, weapons, group signals | flee, scatter, mob, counterattack | meat/hide if kill succeeds; herd mortality |
| Citizen feeds wild scavenger | food, prior reward, competitors | approach, beg, raid, defend | habituation, disease/attack risk |
| Child approaches nest | proximity, nesting state | alarm, bluff, defend, flee | injury risk; cultural learning |
| Shepherd with guard dog | predator scent, pack support | predator avoids or tests herd | livestock survival and stress |
| Fisherman enters estuary | nets, fish schools, disturbance | fish flee, scavengers approach | changed catch and wildlife bycatch |
| Keeper handles trained mount | trust, pain, fatigue, cues | cooperate, balk, panic | travel capacity, welfare |
| Citizens build a dam | river flow, spawning route | migrate, fail passage, recolonize | fisheries and ecosystem change |
| Forest logging crew | noise, canopy loss, roads | disperse, forage elsewhere, conflict | habitat fragmentation |
| Wildlife researcher observes | scent, distance, prior harm | ignore, hide, investigate | knowledge gain without automatic capture |

**Citizen-specific memory:** animal stores only salient citizen/settlement signatures, bounded by memory budget; fear learned from one person does not universally apply to every citizen. Group alarm calls spread risk perception with attenuation.

## 7. Ecological accounting and population equations

Daily individual energy: `E_next = clamp(E + assimilated_food − basal_cost − locomotion_cost − thermoregulation_cost − reproduction_cost, 0, E_max)`.

Available prey kill budget: `kills ≤ accessible_live_prey`; edible mass, carcass remains and scavenger transfer are conserved. Plant grazing: `removed_biomass ≤ standing_edible_biomass`. Reproduction: `recruits ≤ successful_births × juvenile_survival`, with survival dependent on food, disease, shelter and predation.

**Carrying capacity:** `K = min(K_food, K_water, K_space, K_nesting, K_climate)` for relevant factors; no instantaneous culling when `N>K`, instead survival, emigration and fecundity respond over time.

**Population stress tests:** isolated island herbivores; predator reintroduction; drought; winter freeze; overfishing; reef bleaching; urban scavengers; invasive species; disease outbreak; wildlife corridor restoration; domesticated herd expansion; fictional predator invasion. Track conservation of biomass and avoid unbounded exponential growth.

## 8. Movement, group and fear rules

- Movement types: terrestrial walk/run/climb/burrow, flight/soar/glide, freshwater swim, marine swim/dive, amphibious transitions; terrain cost uses slope, cover, water depth, temperature and hazard.
- Group modes: solitary, pair, family, herd, flock, school, pod, colony, pack, eusocial superorganism; groups split/merge on season, food and risk.
- Fear triggers must be evidence-based: predator cues, unfamiliar citizens, fires, loud noise, habitat destruction, injury, nest threats; habituation is conditional and reversible.
- Migration follows remembered/learned corridors and seasonal resource gradients. Offscreen cohorts use the same ecological stocks and calendar as onscreen individuals.

## 9. Visual assets and animation

Use anatomical families (ungulate, feline, canine, rodent, bird, bat, fish, shark/ray, cetacean, reptile, amphibian, arthropod, mollusk, fictional body plan) with modular proportions and species-specific silhouettes. Each has life-stage variants, sexual dimorphism only where applicable, coat/skin patterns, wounds, seasonal color and a minimum relevant animation set. Fictional species require orthographic concept sheets and joint-motion validation before rigging.

## 10. Canonical per-species tuning crosswalk (400 entries)

Each row links to the species' source record. **Values are provisional normalized bounds** for four simulation controls: `risk sensitivity`, `reproductive opportunity`, `dispersal tendency`, `juvenile vulnerability`. These are **design ranges, not real-world species statistics**, and should not be interpreted as measured biology. Individual species tuning is intentionally not fabricated; an evidence review is required to narrow each interval.

| Canonical ID | Species | Status | Model family | Risk sensitivity | Reproduction opportunity | Dispersal | Juvenile vulnerability | Source |
|---|---|---|---|---|---|---|---|---|
| `FAU-000001` | African elephant | real | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 001 |
| `FAU-000002` | Asian elephant | real | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 001 |
| `FAU-000003` | Lion | real | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 001 |
| `FAU-000004` | Tiger | real | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 001 |
| `FAU-000005` | Leopard | real | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 001 |
| `FAU-000006` | Wolf | real | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 001 |
| `FAU-000007` | Red fox | real | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 001 |
| `FAU-000008` | Brown bear | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 001 |
| `FAU-000009` | Polar bear | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 001 |
| `FAU-000010` | Giant panda | real | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 001 |
| `FAU-000011` | Gorilla | real | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 001 |
| `FAU-000012` | Chimpanzee | real | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 001 |
| `FAU-000013` | Baboon | real | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 001 |
| `FAU-000014` | Giraffe | real | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 001 |
| `FAU-000015` | Zebra | real | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 001 |
| `FAU-000016` | Wildebeest | real | aerial_or_bird | 0.04–0.25 | 0.05–0.35 | 0.05–0.40 | 0.30–0.85 | 001 |
| `FAU-000017` | Cape buffalo | real | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 001 |
| `FAU-000018` | Hippopotamus | real | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 001 |
| `FAU-000019` | Rhinoceros | real | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 001 |
| `FAU-000020` | Camel | real | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 001 |
| `FAU-000021` | Dromedary | real | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 001 |
| `FAU-000022` | Yak | real | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 001 |
| `FAU-000023` | Mountain goat | real | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 001 |
| `FAU-000024` | Ibex | real | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 001 |
| `FAU-000025` | Snow leopard | real | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 001 |
| `FAU-000026` | Lynx | real | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 001 |
| `FAU-000027` | Moose | real | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 001 |
| `FAU-000028` | Reindeer | real | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 001 |
| `FAU-000029` | Wild boar | real | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 001 |
| `FAU-000030` | Deer | real | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 001 |
| `FAU-000031` | Rabbit | real | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 001 |
| `FAU-000032` | Hare | real | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 001 |
| `FAU-000033` | Beaver | real | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 001 |
| `FAU-000034` | Otter | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 001 |
| `FAU-000035` | Crocodile | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 001 |
| `FAU-000036` | Alligator | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 001 |
| `FAU-000037` | Komodo dragon | real | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 001 |
| `FAU-000038` | Python | real | aerial_or_bird | 0.04–0.25 | 0.05–0.35 | 0.05–0.40 | 0.30–0.85 | 001 |
| `FAU-000039` | Cobra | real | amphibian | 0.08–0.35 | 0.08–0.40 | 0.10–0.45 | 0.25–0.80 | 001 |
| `FAU-000040` | Monitor lizard | real | reptile | 0.05–0.25 | 0.05–0.35 | 0.06–0.40 | 0.25–0.85 | 001 |
| `FAU-000041` | Tortoise | real | reptile | 0.05–0.25 | 0.05–0.35 | 0.06–0.40 | 0.25–0.85 | 001 |
| `FAU-000042` | Frog | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 001 |
| `FAU-000043` | Salamander | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 001 |
| `FAU-000044` | Hedgehog | real | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 001 |
| `FAU-000045` | Porcupine | real | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 001 |
| `FAU-000046` | Mole | real | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 001 |
| `FAU-000047` | Squirrel | real | aerial_or_bird | 0.04–0.25 | 0.05–0.35 | 0.05–0.40 | 0.30–0.85 | 001 |
| `FAU-000048` | Rat | real | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 001 |
| `FAU-000049` | Mouse | real | aerial_or_bird | 0.04–0.25 | 0.05–0.35 | 0.05–0.40 | 0.30–0.85 | 001 |
| `FAU-000050` | Bat | real | aerial_or_bird | 0.04–0.25 | 0.05–0.35 | 0.05–0.40 | 0.30–0.85 | 001 |
| `FAU-000051` | Honeybee | real | aerial_or_bird | 0.04–0.25 | 0.05–0.35 | 0.05–0.40 | 0.30–0.85 | 001 |
| `FAU-000052` | Ant | real | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 001 |
| `FAU-000053` | Termite | real | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 001 |
| `FAU-000054` | Butterfly | real | aerial_or_bird | 0.04–0.25 | 0.05–0.35 | 0.05–0.40 | 0.30–0.85 | 001 |
| `FAU-000055` | Dragonfly | real | aerial_or_bird | 0.04–0.25 | 0.05–0.35 | 0.05–0.40 | 0.30–0.85 | 001 |
| `FAU-000056` | Earthworm | real | aerial_or_bird | 0.04–0.25 | 0.05–0.35 | 0.05–0.40 | 0.30–0.85 | 001 |
| `FAU-000057` | Vulture | real | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 001 |
| `FAU-000058` | Eagle | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 001 |
| `FAU-000059` | Falcon | real | aerial_or_bird | 0.04–0.25 | 0.05–0.35 | 0.05–0.40 | 0.30–0.85 | 001 |
| `FAU-000060` | Owl | real | aerial_or_bird | 0.04–0.25 | 0.05–0.35 | 0.05–0.40 | 0.30–0.85 | 001 |
| `FAU-000061` | Raven | real | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 001 |
| `FAU-000062` | Crow | real | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 001 |
| `FAU-000063` | Parrot | real | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 001 |
| `FAU-000064` | Toucan | real | aerial_or_bird | 0.04–0.25 | 0.05–0.35 | 0.05–0.40 | 0.30–0.85 | 001 |
| `FAU-000065` | Hummingbird | real | aerial_or_bird | 0.04–0.25 | 0.05–0.35 | 0.05–0.40 | 0.30–0.85 | 001 |
| `FAU-000066` | Woodpecker | real | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 001 |
| `FAU-000067` | Swan | real | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 001 |
| `FAU-000068` | Duck | real | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 001 |
| `FAU-000069` | Goose | real | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 001 |
| `FAU-000070` | Flamingo | real | aerial_or_bird | 0.04–0.25 | 0.05–0.35 | 0.05–0.40 | 0.30–0.85 | 001 |
| `FAU-000071` | Pelican | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 001 |
| `FAU-000072` | Seagull | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 001 |
| `FAU-000073` | Albatross | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 001 |
| `FAU-000074` | Penguin | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 001 |
| `FAU-000075` | Ostrich | real | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 001 |
| `FAU-000076` | Emu | real | aerial_or_bird | 0.04–0.25 | 0.05–0.35 | 0.05–0.40 | 0.30–0.85 | 001 |
| `FAU-000077` | Peacock | real | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 001 |
| `FAU-000078` | Chicken | real | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 001 |
| `FAU-000079` | Turkey | real | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 001 |
| `FAU-000080` | Pigeon | real | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 001 |
| `FAU-000081` | Dolphin | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 001 |
| `FAU-000082` | Orca | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 001 |
| `FAU-000083` | Blue whale | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 001 |
| `FAU-000084` | Humpback whale | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 001 |
| `FAU-000085` | Sperm whale | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 001 |
| `FAU-000086` | Great white shark | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 001 |
| `FAU-000087` | Tiger shark | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 001 |
| `FAU-000088` | Hammerhead shark | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 001 |
| `FAU-000089` | Whale shark | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 001 |
| `FAU-000090` | Manta ray | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 001 |
| `FAU-000091` | Stingray | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 001 |
| `FAU-000092` | Tuna | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 001 |
| `FAU-000093` | Salmon | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 001 |
| `FAU-000094` | Trout | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 001 |
| `FAU-000095` | Carp | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 001 |
| `FAU-000096` | Catfish | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 001 |
| `FAU-000097` | Piranha | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 001 |
| `FAU-000098` | Electric eel | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 001 |
| `FAU-000099` | Seahorse | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 001 |
| `FAU-000100` | Clownfish | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 001 |
| `FAU-000101` | Parrotfish | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 001 |
| `FAU-000102` | Grouper | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 001 |
| `FAU-000103` | Moray eel | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 001 |
| `FAU-000104` | Octopus | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 001 |
| `FAU-000105` | Squid | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 001 |
| `FAU-000106` | Cuttlefish | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 001 |
| `FAU-000107` | Jellyfish | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 001 |
| `FAU-000108` | Sea turtle | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 001 |
| `FAU-000109` | Seal | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 001 |
| `FAU-000110` | Sea lion | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 001 |
| `FAU-000111` | Walrus | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 001 |
| `FAU-000112` | Crab | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 001 |
| `FAU-000113` | Lobster | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 001 |
| `FAU-000114` | Shrimp | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 001 |
| `FAU-000115` | Krill | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 001 |
| `FAU-000116` | Starfish | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 001 |
| `FAU-000117` | Sea urchin | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 001 |
| `FAU-000118` | Coral polyp | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 001 |
| `FAU-000119` | Oyster | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 001 |
| `FAU-000120` | Clam | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 001 |
| `FAU-000121` | Mussel | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 001 |
| `FAU-000122` | Sea anemone | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 001 |
| `FAU-000123` | Axolotl | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 001 |
| `FAU-000124` | Manatee | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 001 |
| `FAU-000125` | Platypus | real | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 001 |
| `FAU-000126` | Mossback grazer | fictional | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 001 |
| `FAU-000127` | Glasshorn stag | fictional | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 001 |
| `FAU-000128` | Embermane prowler | fictional | aerial_or_bird | 0.04–0.25 | 0.05–0.35 | 0.05–0.40 | 0.30–0.85 | 001 |
| `FAU-000129` | Duneburrow strider | fictional | aerial_or_bird | 0.04–0.25 | 0.05–0.35 | 0.05–0.40 | 0.30–0.85 | 001 |
| `FAU-000130` | Siltback behemoth | fictional | aerial_or_bird | 0.04–0.25 | 0.05–0.35 | 0.05–0.40 | 0.30–0.85 | 001 |
| `FAU-000131` | Frostveil lynx | fictional | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 001 |
| `FAU-000132` | Thunderhoof | fictional | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 001 |
| `FAU-000133` | Rootjaw digger | fictional | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 001 |
| `FAU-000134` | Canopy sailer | fictional | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 001 |
| `FAU-000135` | Bramblehide boar | fictional | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 001 |
| `FAU-000136` | Cinderwing drake | fictional | aerial_or_bird | 0.04–0.25 | 0.05–0.35 | 0.05–0.40 | 0.30–0.85 | 001 |
| `FAU-000137` | Skywhistle glider | fictional | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 001 |
| `FAU-000138` | Stormcrest roclet | fictional | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 001 |
| `FAU-000139` | Lanternmoth | fictional | aerial_or_bird | 0.04–0.25 | 0.05–0.35 | 0.05–0.40 | 0.30–0.85 | 001 |
| `FAU-000140` | Cloudray | fictional | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 001 |
| `FAU-000141` | Spirebeak | fictional | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 001 |
| `FAU-000142` | Ashfeather runner | fictional | aerial_or_bird | 0.04–0.25 | 0.05–0.35 | 0.05–0.40 | 0.30–0.85 | 001 |
| `FAU-000143` | Moonplume owlbeast | fictional | aerial_or_bird | 0.04–0.25 | 0.05–0.35 | 0.05–0.40 | 0.30–0.85 | 001 |
| `FAU-000144` | Galehorn kite | fictional | aerial_or_bird | 0.04–0.25 | 0.05–0.35 | 0.05–0.40 | 0.30–0.85 | 001 |
| `FAU-000145` | Mistfin swallow | fictional | aerial_or_bird | 0.04–0.25 | 0.05–0.35 | 0.05–0.40 | 0.30–0.85 | 001 |
| `FAU-000146` | Reefglass eel | fictional | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 001 |
| `FAU-000147` | Abyss lanternjaw | fictional | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 001 |
| `FAU-000148` | Tideback leviathan | fictional | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 001 |
| `FAU-000149` | Kelpwarden | fictional | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 001 |
| `FAU-000150` | Pearlfin dartfish | fictional | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 001 |
| `FAU-000151` | Siltveil ambusher | fictional | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 001 |
| `FAU-000152` | Brinecrest crawler | fictional | aerial_or_bird | 0.04–0.25 | 0.05–0.35 | 0.05–0.40 | 0.30–0.85 | 001 |
| `FAU-000153` | Glowmantle squid | fictional | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 001 |
| `FAU-000154` | Shellspire grazer | fictional | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 001 |
| `FAU-000155` | Frostcurrent serpent | fictional | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 001 |
| `FAU-000156` | Riverbell jelly | fictional | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 001 |
| `FAU-000157` | Mirewhisker | fictional | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 001 |
| `FAU-000158` | Crystalgill grazer | fictional | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 001 |
| `FAU-000159` | Coralshield crab | fictional | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 001 |
| `FAU-000160` | Deepchime whale | fictional | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 001 |
| `FAU-000161` | Aardvark | real | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 002 |
| `FAU-000162` | African wild dog | real | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 002 |
| `FAU-000163` | Cheetah | real | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 002 |
| `FAU-000164` | Spotted hyena | real | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 002 |
| `FAU-000165` | Striped hyena | real | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 002 |
| `FAU-000166` | Caracal | real | aerial_or_bird | 0.04–0.25 | 0.05–0.35 | 0.05–0.40 | 0.30–0.85 | 002 |
| `FAU-000167` | Serval | real | amphibian | 0.08–0.35 | 0.08–0.40 | 0.10–0.45 | 0.25–0.80 | 002 |
| `FAU-000168` | Fennec fox | real | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 002 |
| `FAU-000169` | Arctic fox | real | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 002 |
| `FAU-000170` | Maned wolf | real | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 002 |
| `FAU-000171` | Dhole | real | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 002 |
| `FAU-000172` | Wolverine | real | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 002 |
| `FAU-000173` | Honey badger | real | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 002 |
| `FAU-000174` | Meerkat | real | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 002 |
| `FAU-000175` | Mongoose | real | reptile | 0.05–0.25 | 0.05–0.35 | 0.06–0.40 | 0.25–0.85 | 002 |
| `FAU-000176` | Pangolin | real | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 002 |
| `FAU-000177` | Nine-banded armadillo | real | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 002 |
| `FAU-000178` | Sloth | real | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 002 |
| `FAU-000179` | Giant anteater | real | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 002 |
| `FAU-000180` | Tapir | real | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 002 |
| `FAU-000181` | Capybara | real | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 002 |
| `FAU-000182` | Agouti | real | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 002 |
| `FAU-000183` | Cape porcupine | real | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 002 |
| `FAU-000184` | European hedgehog | real | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 002 |
| `FAU-000185` | Star-nosed mole | real | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 002 |
| `FAU-000186` | Vole | real | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 002 |
| `FAU-000187` | Lemming | real | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 002 |
| `FAU-000188` | Muskrat | real | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 002 |
| `FAU-000189` | Nutria | real | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 002 |
| `FAU-000190` | Mink | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 002 |
| `FAU-000191` | Stoat | real | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 002 |
| `FAU-000192` | Weasel | real | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 002 |
| `FAU-000193` | Bison | real | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 002 |
| `FAU-000194` | Pronghorn | real | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 002 |
| `FAU-000195` | Saiga antelope | real | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 002 |
| `FAU-000196` | Okapi | real | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 002 |
| `FAU-000197` | Bongo | real | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 002 |
| `FAU-000198` | Kudu | real | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 002 |
| `FAU-000199` | Springbok | real | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 002 |
| `FAU-000200` | Musk ox | real | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 002 |
| `FAU-000201` | Bighorn sheep | real | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 002 |
| `FAU-000202` | Chamois | real | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 002 |
| `FAU-000203` | Alpaca | real | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 002 |
| `FAU-000204` | Llama | real | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 002 |
| `FAU-000205` | Vicuna | real | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 002 |
| `FAU-000206` | Warthog | real | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 002 |
| `FAU-000207` | Peccary | real | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 002 |
| `FAU-000208` | Giant forest hog | real | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 002 |
| `FAU-000209` | Red panda | real | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 002 |
| `FAU-000210` | Tree kangaroo | real | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 002 |
| `FAU-000211` | Wallaby | real | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 002 |
| `FAU-000212` | Wombat | real | aerial_or_bird | 0.04–0.25 | 0.05–0.35 | 0.05–0.40 | 0.30–0.85 | 002 |
| `FAU-000213` | Tasmanian devil | real | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 002 |
| `FAU-000214` | Quokka | real | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 002 |
| `FAU-000215` | Echidna | real | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 002 |
| `FAU-000216` | Short-beaked echidna (Tasmanian population) | real | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 002 |
| `FAU-000217` | Flying squirrel | real | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 002 |
| `FAU-000218` | Sugar glider | real | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 002 |
| `FAU-000219` | Ring-tailed lemur | real | aerial_or_bird | 0.04–0.25 | 0.05–0.35 | 0.05–0.40 | 0.30–0.85 | 002 |
| `FAU-000220` | Aye-aye | real | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 002 |
| `FAU-000221` | Harpy eagle | real | aerial_or_bird | 0.04–0.25 | 0.05–0.35 | 0.05–0.40 | 0.30–0.85 | 002 |
| `FAU-000222` | Golden eagle | real | aerial_or_bird | 0.04–0.25 | 0.05–0.35 | 0.05–0.40 | 0.30–0.85 | 002 |
| `FAU-000223` | Peregrine falcon | real | aerial_or_bird | 0.04–0.25 | 0.05–0.35 | 0.05–0.40 | 0.30–0.85 | 002 |
| `FAU-000224` | Osprey | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 002 |
| `FAU-000225` | Secretarybird | real | aerial_or_bird | 0.04–0.25 | 0.05–0.35 | 0.05–0.40 | 0.30–0.85 | 002 |
| `FAU-000226` | Kestrel | real | aerial_or_bird | 0.04–0.25 | 0.05–0.35 | 0.05–0.40 | 0.30–0.85 | 002 |
| `FAU-000227` | Barn owl | real | aerial_or_bird | 0.04–0.25 | 0.05–0.35 | 0.05–0.40 | 0.30–0.85 | 002 |
| `FAU-000228` | Snowy owl | real | aerial_or_bird | 0.04–0.25 | 0.05–0.35 | 0.05–0.40 | 0.30–0.85 | 002 |
| `FAU-000229` | Great horned owl | real | aerial_or_bird | 0.04–0.25 | 0.05–0.35 | 0.05–0.40 | 0.30–0.85 | 002 |
| `FAU-000230` | Hornbill | real | aerial_or_bird | 0.04–0.25 | 0.05–0.35 | 0.05–0.40 | 0.30–0.85 | 002 |
| `FAU-000231` | Keel-billed toucan | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 002 |
| `FAU-000232` | Kingfisher | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 002 |
| `FAU-000233` | Bee-eater | real | aerial_or_bird | 0.04–0.25 | 0.05–0.35 | 0.05–0.40 | 0.30–0.85 | 002 |
| `FAU-000234` | Swift | real | aerial_or_bird | 0.04–0.25 | 0.05–0.35 | 0.05–0.40 | 0.30–0.85 | 002 |
| `FAU-000235` | Wandering albatross | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 002 |
| `FAU-000236` | Frigatebird | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 002 |
| `FAU-000237` | Gannet | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 002 |
| `FAU-000238` | Cormorant | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 002 |
| `FAU-000239` | Dalmatian pelican | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 002 |
| `FAU-000240` | Lesser flamingo | real | aerial_or_bird | 0.04–0.25 | 0.05–0.35 | 0.05–0.40 | 0.30–0.85 | 002 |
| `FAU-000241` | Crane | real | aerial_or_bird | 0.04–0.25 | 0.05–0.35 | 0.05–0.40 | 0.30–0.85 | 002 |
| `FAU-000242` | Stork | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 002 |
| `FAU-000243` | Heron | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 002 |
| `FAU-000244` | Ibis | real | aerial_or_bird | 0.04–0.25 | 0.05–0.35 | 0.05–0.40 | 0.30–0.85 | 002 |
| `FAU-000245` | Spoonbill | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 002 |
| `FAU-000246` | Avocet | real | aerial_or_bird | 0.04–0.25 | 0.05–0.35 | 0.05–0.40 | 0.30–0.85 | 002 |
| `FAU-000247` | Puffin | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 002 |
| `FAU-000248` | Penguin emperor | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 002 |
| `FAU-000249` | Penguin gentoo | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 002 |
| `FAU-000250` | Cassowary | real | aerial_or_bird | 0.04–0.25 | 0.05–0.35 | 0.05–0.40 | 0.30–0.85 | 002 |
| `FAU-000251` | Southern cassowary (juvenile ecology) | real | aerial_or_bird | 0.04–0.25 | 0.05–0.35 | 0.05–0.40 | 0.30–0.85 | 002 |
| `FAU-000252` | Rhea | real | aerial_or_bird | 0.04–0.25 | 0.05–0.35 | 0.05–0.40 | 0.30–0.85 | 002 |
| `FAU-000253` | Kiwi | real | aerial_or_bird | 0.04–0.25 | 0.05–0.35 | 0.05–0.40 | 0.30–0.85 | 002 |
| `FAU-000254` | Hoatzin | real | aerial_or_bird | 0.04–0.25 | 0.05–0.35 | 0.05–0.40 | 0.30–0.85 | 002 |
| `FAU-000255` | Lyrebird | real | aerial_or_bird | 0.04–0.25 | 0.05–0.35 | 0.05–0.40 | 0.30–0.85 | 002 |
| `FAU-000256` | Bowerbird | real | aerial_or_bird | 0.04–0.25 | 0.05–0.35 | 0.05–0.40 | 0.30–0.85 | 002 |
| `FAU-000257` | Bird-of-paradise | real | aerial_or_bird | 0.04–0.25 | 0.05–0.35 | 0.05–0.40 | 0.30–0.85 | 002 |
| `FAU-000258` | Ruby-throated hummingbird | real | aerial_or_bird | 0.04–0.25 | 0.05–0.35 | 0.05–0.40 | 0.30–0.85 | 002 |
| `FAU-000259` | Sunbird | real | aerial_or_bird | 0.04–0.25 | 0.05–0.35 | 0.05–0.40 | 0.30–0.85 | 002 |
| `FAU-000260` | Nectar bat | real | aerial_or_bird | 0.04–0.25 | 0.05–0.35 | 0.05–0.40 | 0.30–0.85 | 002 |
| `FAU-000261` | Fruit bat | real | aerial_or_bird | 0.04–0.25 | 0.05–0.35 | 0.05–0.40 | 0.30–0.85 | 002 |
| `FAU-000262` | Vampire bat | real | aerial_or_bird | 0.04–0.25 | 0.05–0.35 | 0.05–0.40 | 0.30–0.85 | 002 |
| `FAU-000263` | Flying fox | real | aerial_or_bird | 0.04–0.25 | 0.05–0.35 | 0.05–0.40 | 0.30–0.85 | 002 |
| `FAU-000264` | Monarch butterfly | real | aerial_or_bird | 0.04–0.25 | 0.05–0.35 | 0.05–0.40 | 0.30–0.85 | 002 |
| `FAU-000265` | Atlas moth | real | aerial_or_bird | 0.04–0.25 | 0.05–0.35 | 0.05–0.40 | 0.30–0.85 | 002 |
| `FAU-000266` | Emperor dragonfly | real | aerial_or_bird | 0.04–0.25 | 0.05–0.35 | 0.05–0.40 | 0.30–0.85 | 002 |
| `FAU-000267` | Damselfly | real | aerial_or_bird | 0.04–0.25 | 0.05–0.35 | 0.05–0.40 | 0.30–0.85 | 002 |
| `FAU-000268` | Locust | real | aerial_or_bird | 0.04–0.25 | 0.05–0.35 | 0.05–0.40 | 0.30–0.85 | 002 |
| `FAU-000269` | Western honeybee | real | aerial_or_bird | 0.04–0.25 | 0.05–0.35 | 0.05–0.40 | 0.30–0.85 | 002 |
| `FAU-000270` | Bumblebee | real | aerial_or_bird | 0.04–0.25 | 0.05–0.35 | 0.05–0.40 | 0.30–0.85 | 002 |
| `FAU-000271` | Paper wasp | real | aerial_or_bird | 0.04–0.25 | 0.05–0.35 | 0.05–0.40 | 0.30–0.85 | 002 |
| `FAU-000272` | Termite alate | real | aerial_or_bird | 0.04–0.25 | 0.05–0.35 | 0.05–0.40 | 0.30–0.85 | 002 |
| `FAU-000273` | Mosquito | real | aerial_or_bird | 0.04–0.25 | 0.05–0.35 | 0.05–0.40 | 0.30–0.85 | 002 |
| `FAU-000274` | Fin whale | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 002 |
| `FAU-000275` | Gray whale | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 002 |
| `FAU-000276` | Pygmy sperm whale | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 002 |
| `FAU-000277` | Beluga whale | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 002 |
| `FAU-000278` | Narwhal | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 002 |
| `FAU-000279` | Bowhead whale | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 002 |
| `FAU-000280` | Dugong | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 002 |
| `FAU-000281` | West Indian manatee | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 002 |
| `FAU-000282` | Sea otter | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 002 |
| `FAU-000283` | Bearded seal | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 002 |
| `FAU-000284` | Leopard seal | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 002 |
| `FAU-000285` | Harbor seal | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 002 |
| `FAU-000286` | Elephant seal | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 002 |
| `FAU-000287` | Shortfin mako shark | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 002 |
| `FAU-000288` | Bull shark | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 002 |
| `FAU-000289` | Scalloped hammerhead | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 002 |
| `FAU-000290` | Megamouth shark | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 002 |
| `FAU-000291` | Basking shark | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 002 |
| `FAU-000292` | Reef manta ray | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 002 |
| `FAU-000293` | Southern stingray | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 002 |
| `FAU-000294` | Black ghost knifefish | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 002 |
| `FAU-000295` | Arapaima | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 002 |
| `FAU-000296` | Red-bellied pacu | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 002 |
| `FAU-000297` | Pacu | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 002 |
| `FAU-000298` | Catfish giant | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 002 |
| `FAU-000299` | Sturgeon | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 002 |
| `FAU-000300` | Salmon Atlantic | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 002 |
| `FAU-000301` | Trout brown | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 002 |
| `FAU-000302` | Carp common | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 002 |
| `FAU-000303` | Tilapia Nile | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 002 |
| `FAU-000304` | Pike northern | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 002 |
| `FAU-000305` | Perch European | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 002 |
| `FAU-000306` | Barracuda | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 002 |
| `FAU-000307` | Green moray | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 002 |
| `FAU-000308` | Grouper giant | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 002 |
| `FAU-000309` | Stoplight parrotfish | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 002 |
| `FAU-000310` | Ocellaris clownfish | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 002 |
| `FAU-000311` | Lined seahorse | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 002 |
| `FAU-000312` | Pipefish | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 002 |
| `FAU-000313` | Flying fish | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 002 |
| `FAU-000314` | Tuna bluefin | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 002 |
| `FAU-000315` | Swordfish | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 002 |
| `FAU-000316` | Sailfish | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 002 |
| `FAU-000317` | Mahi-mahi | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 002 |
| `FAU-000318` | Octopus common | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 002 |
| `FAU-000319` | Giant Pacific octopus | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 002 |
| `FAU-000320` | Broadclub cuttlefish | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 002 |
| `FAU-000321` | Humboldt squid | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 002 |
| `FAU-000322` | Nautilus | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 002 |
| `FAU-000323` | Jellyfish moon | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 002 |
| `FAU-000324` | Portuguese man o war | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 002 |
| `FAU-000325` | Sea turtle green | real | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 002 |
| `FAU-000326` | Sea turtle leatherback | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 002 |
| `FAU-000327` | Saltwater crocodile | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 002 |
| `FAU-000328` | Marine iguana | real | reptile | 0.05–0.25 | 0.05–0.35 | 0.06–0.40 | 0.25–0.85 | 002 |
| `FAU-000329` | Horseshoe crab | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 002 |
| `FAU-000330` | Blue crab | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 002 |
| `FAU-000331` | Lobster American | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 002 |
| `FAU-000332` | Krill Antarctic | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 002 |
| `FAU-000333` | Sea urchin purple | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 002 |
| `FAU-000334` | Sea star ochre | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 002 |
| `FAU-000335` | Coral polyp staghorn | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 002 |
| `FAU-000336` | Giant clam | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 002 |
| `FAU-000337` | Duneshade stalker | fictional | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 002 |
| `FAU-000338` | Sandprowler | fictional | aerial_or_bird | 0.04–0.25 | 0.05–0.35 | 0.05–0.40 | 0.30–0.85 | 002 |
| `FAU-000339` | Glasshorn grazer | fictional | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 002 |
| `FAU-000340` | Cinderback burrower | fictional | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 002 |
| `FAU-000341` | Ashclaw hunter | fictional | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 002 |
| `FAU-000342` | Basalt tortoise | fictional | reptile | 0.05–0.25 | 0.05–0.35 | 0.06–0.40 | 0.25–0.85 | 002 |
| `FAU-000343` | Frostveil prowler | fictional | aerial_or_bird | 0.04–0.25 | 0.05–0.35 | 0.05–0.40 | 0.30–0.85 | 002 |
| `FAU-000344` | Glacier mauler | fictional | aerial_or_bird | 0.04–0.25 | 0.05–0.35 | 0.05–0.40 | 0.30–0.85 | 002 |
| `FAU-000345` | Rimehorn grazer | fictional | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 002 |
| `FAU-000346` | Mossback colossus | fictional | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 002 |
| `FAU-000347` | Rootwhisker | fictional | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 002 |
| `FAU-000348` | Mosslynx | fictional | aerial_or_bird | 0.04–0.25 | 0.05–0.35 | 0.05–0.40 | 0.30–0.85 | 002 |
| `FAU-000349` | Bloomwing glider | fictional | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 002 |
| `FAU-000350` | Canopy viperwing | fictional | amphibian | 0.08–0.35 | 0.08–0.40 | 0.10–0.45 | 0.25–0.80 | 002 |
| `FAU-000351` | Vinejaw browser | fictional | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 002 |
| `FAU-000352` | Boglamp lurker | fictional | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 002 |
| `FAU-000353` | Marshjaw | fictional | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 002 |
| `FAU-000354` | Reedshield grazer | fictional | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 002 |
| `FAU-000355` | Tideglass skimmer | fictional | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 002 |
| `FAU-000356` | Coralspine sentinel | fictional | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 002 |
| `FAU-000357` | Reefmaw hunter | fictional | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 002 |
| `FAU-000358` | Abyssal lanternray | fictional | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 002 |
| `FAU-000359` | Trenchjaw leviathan | fictional | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 002 |
| `FAU-000360` | Siltwhorl eel | fictional | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 002 |
| `FAU-000361` | Cloudmanta | fictional | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 002 |
| `FAU-000362` | Stormtalon | fictional | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 002 |
| `FAU-000363` | Galeplume runner | fictional | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 002 |
| `FAU-000364` | Moonbark screecher | fictional | aerial_or_bird | 0.04–0.25 | 0.05–0.35 | 0.05–0.40 | 0.30–0.85 | 002 |
| `FAU-000365` | Starpetal moth | fictional | aerial_or_bird | 0.04–0.25 | 0.05–0.35 | 0.05–0.40 | 0.30–0.85 | 002 |
| `FAU-000366` | Embercrest pollinator | fictional | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 002 |
| `FAU-000367` | Duskglass crawler | fictional | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 002 |
| `FAU-000368` | Echojaw cavehunter | fictional | aerial_or_bird | 0.04–0.25 | 0.05–0.35 | 0.05–0.40 | 0.30–0.85 | 002 |
| `FAU-000369` | Crystalfin cavefish | fictional | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 002 |
| `FAU-000370` | Palehorn cavegrazer | fictional | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 002 |
| `FAU-000371` | Sunscale ridgebeast | fictional | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 002 |
| `FAU-000372` | Ridgewing drifter | fictional | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 002 |
| `FAU-000373` | Frostpetal moth | fictional | aerial_or_bird | 0.04–0.25 | 0.05–0.35 | 0.05–0.40 | 0.30–0.85 | 002 |
| `FAU-000374` | Mirrorlake filterer | fictional | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 002 |
| `FAU-000375` | Lakeglass predator | fictional | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 002 |
| `FAU-000376` | Coppercrest scavenger | fictional | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 002 |
| `FAU-000377` | Thunderhoof browser | fictional | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 002 |
| `FAU-000378` | Raincall frog | fictional | amphibian | 0.08–0.35 | 0.08–0.40 | 0.10–0.45 | 0.25–0.80 | 002 |
| `FAU-000379` | Mangrove needlejaw | fictional | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 002 |
| `FAU-000380` | Dawnveil grazer | fictional | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 002 |
| `FAU-000381` | Ironquill forager | fictional | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 002 |
| `FAU-000382` | Sporeback gardener | fictional | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 002 |
| `FAU-000383` | Sapphire sailfish | fictional | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 002 |
| `FAU-000384` | Kelpveil grazer | fictional | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 002 |
| `FAU-000385` | Sunreef cleaner | fictional | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 002 |
| `FAU-000386` | Foghorn cliffbeast | fictional | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 002 |
| `FAU-000387` | Dustwing cicada | fictional | aerial_or_bird | 0.04–0.25 | 0.05–0.35 | 0.05–0.40 | 0.30–0.85 | 002 |
| `FAU-000388` | Emberglass beetle | fictional | aerial_or_bird | 0.04–0.25 | 0.05–0.35 | 0.05–0.40 | 0.30–0.85 | 002 |
| `FAU-000389` | Saltwhistle wader | fictional | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 002 |
| `FAU-000390` | Boreal sailhare | fictional | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 002 |
| `FAU-000391` | Dunefin sand-swimmer | fictional | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 002 |
| `FAU-000392` | Reefbell jelly | fictional | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 002 |
| `FAU-000393` | Violet mudskipper | fictional | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 002 |
| `FAU-000394` | Opalwing dragonfly | fictional | aerial_or_bird | 0.04–0.25 | 0.05–0.35 | 0.05–0.40 | 0.30–0.85 | 002 |
| `FAU-000395` | Crownroot giant | fictional | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 002 |
| `FAU-000396` | Spindrift skater | fictional | terrestrial_or_other | 0.04–0.30 | 0.05–0.40 | 0.05–0.40 | 0.30–0.90 | 002 |
| `FAU-000397` | Nightreef octopod | fictional | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 002 |
| `FAU-000398` | Mud crab mangrove | real | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 002 |
| `FAU-000399` | Resplendent quetzal | real | aerial_or_bird | 0.04–0.25 | 0.05–0.35 | 0.05–0.40 | 0.30–0.85 | 002 |
| `FAU-000400` | Duskcurrent ribbonfish | fictional | aquatic | 0.03–0.22 | 0.05–0.30 | 0.05–0.25 | 0.35–0.90 | 002 |

## 11. Implementation readiness checklist (design gate only)

- [ ] Resolve broad taxa into species-level or intentional group-level definitions.
- [ ] Verify biological statistics from species-specific references.
- [ ] Review inconsistent prior placeholders; fix ecological guild and activity defaults.
- [ ] Convert predator/prey names to canonical species or resource references.
- [ ] Validate reproduction modules per species and life stage.
- [ ] Define domestication eligibility individually, not by generic family.
- [ ] Produce asset family and animation inventory with realistic Android budgets.
- [ ] Simulate conservation of biomass, births/deaths and migration under stress tests.
- [ ] Keep all 400 original IDs and track any correction as an amendment.

**Planning only: no implementation, art generation, or code changes authorized.**