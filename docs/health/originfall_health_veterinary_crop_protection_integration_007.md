# OriginFall — Integrated Citizen Health, Veterinary Medicine & Crop Protection 007

**Status:** Design specification only; no game implementation. **Continuity:** `MIC-000001`–`MIC-000121`, `VIR-000001`–`VIR-000084`, and the 400-entry `FAU` wildlife catalog. This document introduces **no duplicate organism species**.

## 1. Design principles

- Every illness, infestation or crop failure requires an actual organism, susceptible host and compatible exposure pathway. Never generate spontaneous outbreaks solely to create difficulty.
- A mosquito or tick may be present without carrying a pathogen. A pathogen cannot jump to incompatible hosts. Human, animal and plant conditions have different mechanisms.
- Health is individual for nearby citizens/animals and cohort-based at distance; changing camera distance never changes epidemiological outcomes.
- Public-health measures have costs, lead times, maintenance, cultural acceptance and sometimes ecological tradeoffs. No universal cure, vaccine or pesticide.
- Beneficial microorganisms are simulated as positive ecosystem actors; avoid treating all bacteria and fungi as threats.
- All statistics below are **game design parameters**, not validated clinical rates. Scientific fact checking and sensitivity analysis are required before implementation.

## 2. Citizen health state and needs

| State | Key variables | Consequences |
|---|---|---|
| Baseline | age, nutrition, hydration, pregnancy, sleep, chronic conditions | modifies health resilience |
| Exposure | organism ID, route, contact time band, host compatibility | may cause no infection |
| Infection | pathogen-specific stage, infectiousness, symptom severity | mobility, work and contact patterns change |
| Care | access, diagnosis quality, supplies, caregiver time | can alter outcomes where appropriate |
| Recovery | functional ability, immunity, follow-up needs | return to activity; some conditions persist |
| Disability | lasting impairment where plausible | occupational accommodation, support requirements |
| Death | cause category and life history | demographic and household effects |

**Care pathway:** citizen notices symptoms → seeks support according to knowledge/access → caregiver triages → diagnosis confidence evolves → intervention chosen → resource consumption and follow-up. Early settlements may have effective supportive care without germ theory; modern medicine improves diagnosis and prevention.

## 3. Animal health and welfare

Track feed and water intake, body condition, injury, reproduction, parasite burden, herd contact, species-specific infection, stress and care. Sick animals may be isolated where appropriate; isolation consumes pens, feed, water and caretakers. Veterinary interventions must respect the animal species and disease. Livestock losses alter meat, milk, eggs, wool, transport and manure availability; wild-animal health changes predator–prey balances. Animal culling is never a default automatic action; model ethical and resource consequences where relevant.

## 4. Crop, soil and stored-food protection

Plants have growth stage, nutrition, water stress, infection state, pest pressure, varietal resistance and yield potential. Crop disease cannot spread without a plausible source. Grain pests require accessible stored food; beneficial root symbionts require suitable plants and soils. Prevention includes crop rotation, sanitation, seed inspection, resistant cultivars, biodiversity, biological control and safe storage. Excessive pesticide use can harm pollinators, water quality and predator insects.

## 5. Research, discovery and medical professions

| Profession | Function | Required workplace | Earliest stage |
|---|---|---|---|
| Village healer | observation, wound care, supportive care | herbal knowledge shelter | early settlement |
| Water steward | protect sources and monitor quality | well shelter | early settlement |
| Sanitation worker | latrine and waste upkeep | waste yard | early settlement |
| Midwife | maternal and infant support | care hut | early settlement |
| Animal keeper | feed, clean, observe animal health | livestock pen | early settlement |
| Herbalist | catalog useful and harmful plants | herbal study hut | early settlement |
| Food inspector | food storage and preparation checks | market inspection booth | agricultural |
| Granary keeper | moisture and pest monitoring | granary | agricultural |
| Shepherd | pasture management and animal checks | sheepfold | agricultural |
| Beekeeper | colony health and mite monitoring | apiary | agricultural |
| Drainage engineer | design water runoff systems | civil works office | classical |
| Veterinary healer | animal injuries and disease management | animal treatment shelter | classical |
| Apothecary | prepare and inventory remedies | apothecary | medieval |
| Crop scout | identify pest and blight patterns | farm inspection hut | medieval |
| Public bath attendant | maintain clean bathing facilities | public bath | classical |
| Microscopist | observe microorganisms and tissues | microscopy laboratory | early modern |
| Epidemiologist | investigate patterns of illness | public health institute | industrial |
| Veterinarian | diagnose and treat animal disease | veterinary clinic | industrial |
| Nurse | monitor and care for patients | clinic | industrial |
| Physician | clinical diagnosis and treatment | hospital | industrial |
| Laboratory technician | process diagnostic specimens | diagnostic laboratory | modern |
| Vaccination coordinator | manage eligibility and coverage | vaccination clinic | modern |
| Vector ecologist | monitor vector habitats and exposure | vector surveillance station | modern |
| Environmental health officer | monitor food, water and waste risks | sanitation authority | modern |
| Infection prevention specialist | improve care facility safety | hospital infection-control unit | modern |
| Agronomist | manage crop and soil health | crop research station | modern |
| Plant pathologist | investigate crop infections | plant health laboratory | modern |
| Pharmacist | manage medicines and safe dispensing | pharmacy | modern |
| Immunologist | study immune responses | immunology institute | modern |
| Wildlife veterinarian | monitor and care for wild animals | wildlife health center | modern |
| One Health coordinator | integrate human, animal and environment surveillance | regional coordination center | modern |
| Bioinformatics analyst | analyze aggregated surveillance patterns | health analytics institute | advanced |

**Research staffing rule:** each research building needs assigned citizens with relevant skills, consumables and a research question. Discoveries can also emerge through daily practice; formal research improves reliability and diffusion. No knowledge is unlocked merely because a year passes.

## 6. Infrastructure expansion — 24 specialized facilities

**Material units:** timber m³, stone t, clay m³, metal kg, glass m², textiles m². Bills are illustrative game quantities, not construction advice. Facility IDs `HSP-001`–`HSP-024` are **planning aliases** to be reconciled with the 10,000-building `BLD` catalog, not additional finalized building IDs.

| ID | Facility | Stage | Timber | Stone | Clay | Metal | Glass | Staff | Inputs → service | Site constraint |
|---|---|---|---:|---:|---:|---:|---:|---:|---|---|
| `HSP-001` | Protected well house | early | 1.4 | 0.8 | 0.4 | 0 | 0 | 2 | cleaning labor + filters → safer water | upstream of latrines |
| `HSP-002` | Village hygiene hut | early | 1.8 | 0.5 | 0.6 | 0 | 0 | 2 | water + soap-like cleansers → hygiene access | within walking distance |
| `HSP-003` | Livestock sick pen | agricultural | 4 | 1 | 0.3 | 10 | 0 | 3 | feed + water + bedding → animal care | separate from healthy herds |
| `HSP-004` | Poultry inspection coop | agricultural | 2 | 0.4 | 0.2 | 5 | 0 | 2 | cleaning + feed → flock surveillance | near poultry housing |
| `HSP-005` | Granary pest station | agricultural | 1.5 | 0.3 | 0.3 | 3 | 0 | 2 | drying + inspection → reduced storage loss | dry grain district |
| `HSP-006` | Apiary health shed | agricultural | 1 | 0.1 | 0.1 | 2 | 0 | 2 | monitoring + protective gear → hive checks | near forage |
| `HSP-007` | Crop scout outpost | agricultural | 1.2 | 0.2 | 0.2 | 2 | 0 | 2 | field labor → crop alerts | near fields |
| `HSP-008` | Drainage maintenance yard | classical | 2 | 2 | 0.8 | 25 | 0 | 4 | tools + labor → drain upkeep | watershed planning |
| `HSP-009` | Care and isolation shelter | classical | 3 | 1 | 0.8 | 10 | 0 | 4 | clean water + bedding → supportive care | accessible, ventilated |
| `HSP-010` | Public food inspection hall | classical | 4 | 2 | 0.6 | 20 | 0 | 4 | inspection labor → safer food market | market district |
| `HSP-011` | Veterinary treatment house | medieval | 4 | 1.5 | 0.5 | 35 | 0 | 4 | bandages + feed → animal care | near livestock routes |
| `HSP-012` | Herbal and specimen archive | medieval | 3 | 1 | 0.4 | 12 | 0 | 3 | observations + records → knowledge | dry secure room |
| `HSP-013` | Microscopy workshop | early modern | 4 | 2 | 0.5 | 35 | 3 | 4 | optical instruments + labor → organism observation | stable clean interior |
| `HSP-014` | Community waterworks | industrial | 8 | 15 | 3 | 600 | 15 | 12 | energy + filtration media → treated water | safe intake and drainage |
| `HSP-015` | Sewer treatment works | industrial | 10 | 22 | 5 | 750 | 8 | 15 | energy + labor → safer effluent | downstream of intake |
| `HSP-016` | Regional veterinary clinic | industrial | 6 | 5 | 1 | 160 | 8 | 8 | medicines + supplies → veterinary treatment | livestock-accessible |
| `HSP-017` | Public health bureau | industrial | 6 | 4 | 1 | 110 | 12 | 8 | reports + staff → outbreak coordination | central settlement |
| `HSP-018` | Vaccination and outreach clinic | modern | 5 | 4 | 1 | 180 | 15 | 8 | vaccines + cold chain → immunization | accessible to citizens |
| `HSP-019` | Clinical diagnostic laboratory | modern | 7 | 5 | 1 | 250 | 20 | 12 | reagents + electricity → diagnostic reports | safe specimen logistics |
| `HSP-020` | Vector surveillance station | modern | 4 | 2 | 0.4 | 90 | 6 | 5 | traps + field reports → risk map | representative habitats |
| `HSP-021` | Crop pathology institute | modern | 7 | 4 | 1 | 240 | 15 | 10 | samples + staff → crop diagnostics | near farm region |
| `HSP-022` | Wildlife health center | modern | 8 | 5 | 1 | 220 | 12 | 9 | feed + care → wildlife recovery | habitat edge |
| `HSP-023` | Integrated One Health center | modern | 12 | 8 | 2 | 500 | 35 | 18 | surveillance data + staff → coordinated response | regional hub |
| `HSP-024` | Environmental forecasting center | advanced | 10 | 9 | 1 | 800 | 50 | 16 | sensors + computing → risk forecasts | grid and network access |

## 7. Twenty-four linked simulation scenarios

Each scenario must be simulated only when the necessary organism, host, environment and knowledge conditions are met. The named prevention methods are **high-level gameplay concepts**, not clinical instructions.

| # | Event | Catalog organism | Reservoir / context | Exposure or interaction | Consequences | Prevention / response | Workers | Metrics |
|---:|---|---|---|---|---|---|---|---|
| 1 | Village water contamination | `MIC-000006` (Vibrio cholerae (toxigenic)) | unsafe drinking water | shared well, waste runoff | diarrheal illness and dehydration; work disruption | protect wells, treat water, separate latrines | water steward, sanitation worker, healer | clean-water coverage, illness, water quality |
| 2 | Undercooked poultry market | `MIC-000003` (Salmonella enterica) | contaminated poultry food | slaughter, storage, cooking | gastrointestinal illness; market confidence loss | food inspection, cooking, handwashing | butcher, inspector, cook | food safety, cases, waste |
| 3 | Riverbank schistosomiasis | `MIC-000046` (Schistosoma mansoni) | freshwater snail intermediate host | contact with infested freshwater | long-term human health burden | sanitation, safer water access, health care | water engineer, health worker | snail habitat, exposure, prevalence |
| 4 | Marsh malaria | `MIC-000036` (Plasmodium falciparum) | human infection plus Anopheles vector | infected mosquito bites | febrile illness; reduced workforce | bed nets, appropriate vector management, clinical care | vector ecologist, clinician | vector abundance, pathogen prevalence, bed net coverage |
| 5 | Dengue in dense town | `VIR-000036` (Dengue virus) | infected people plus competent Aedes mosquitoes | infected Aedes bites | outbreak pressure, healthcare demand | covered water storage, source reduction, mosquito avoidance | public health officer, sanitation team | container habitats, cases, healthcare occupancy |
| 6 | Mountain tick exposure | `MIC-000020` (Borrelia burgdorferi) | wildlife/tick cycle | infected tick bites | illness after forest work | tick checks, protective clothing, medical care | forester, ranger, clinician | tick encounters, exposure, early care |
| 7 | Livestock abortion cluster | `MIC-000024` (Brucella melitensis) | infected goats and sheep | animal fluids, raw dairy | livestock reproductive losses; zoonotic illness | pasteurization, veterinary testing, safe handling | herder, veterinarian, dairy inspector | herd health, raw milk share |
| 8 | Floodwater fever | `MIC-000023` (Leptospira interrogans) | rodent/livestock urine in water | contaminated floodwater | human and animal illness | flood protection, footwear, rodent management | drainage engineer, medic | flood exposure, rodent density |
| 9 | Dog bite and rabies | `VIR-000046` (Rabies virus) | infected mammal reservoir | infectious bite or saliva exposure | severe, nearly always fatal once symptomatic human infection | dog vaccination, bite prevention, prompt post-exposure medical care | veterinarian, animal-control worker, clinician | dog vaccination, bite incidents, care access |
| 10 | Crowded winter respiratory season | `VIR-000001` (Influenza A virus) | infected human population | shared air | respiratory illness, workforce loss | ventilation, vaccination where available, healthcare | ventilation technician, clinician | indoor air, immunity, occupancy |
| 11 | Measles in susceptible settlement | `VIR-000009` (Measles virus) | infected human source | airborne spread | highly contagious illness and complications | vaccination and public-health response | vaccinator, epidemiologist | susceptible cohort, coverage |
| 12 | Poultry influenza concern | `VIR-000055` (Avian influenza A(H5N1)) | infected birds | contact with infected birds/environment; host compatibility required | poultry mortality and trade interruption; rare human infection possible | flock surveillance, veterinary biosecurity, safe handling | poultry keeper, veterinarian | flock health, contact routes |
| 13 | Pig herd crisis | `VIR-000057` (African swine fever virus) | infected pigs/wild suids | animal movement and contaminated material | major pig mortality, supply shock; not a human infection | movement controls, veterinary surveillance, biosecurity | pig farmer, veterinarian | pig mortality, movement, farm biosecurity |
| 14 | Cattle foot-and-mouth outbreak | `VIR-000056` (Foot-and-mouth disease virus) | infected cloven-hoofed animals | animal contact and contaminated materials | milk yield reduction, movement restrictions | veterinary vaccination where appropriate, quarantine, hygiene | herder, livestock inspector | animal cases, milk yield |
| 15 | Bee colony mite stress | `MIC-000063` (Varroa destructor) | honeybee colonies | colony-to-colony mite spread | weakened colonies and reduced pollination | apiary monitoring, integrated mite control | beekeeper, pollination steward | mite burden, colony survival |
| 16 | Sheep pasture parasite overload | `MIC-000062` (Haemonchus contortus) | sheep/goat grazing system | infective larvae on pasture | anemia and reduced growth | rotational grazing, veterinary parasite monitoring | shepherd, veterinarian | pasture contamination, body condition |
| 17 | Poor grain store infestation | `MIC-000097` (Weevil rice) | stored cereals | grain storage contact | grain mass loss and spoilage | dry sealed granaries, inspection | granary keeper, store inspector | grain loss, humidity |
| 18 | Locust swarm over farmland | `MIC-000090` (Locust desert) | arid grassland breeding areas | swarming crop feeding | large harvest losses and food scarcity | early monitoring, crop diversification, integrated response | field scout, agronomist | locust density, crop biomass |
| 19 | Potato field late blight | `MIC-000107` (Phytophthora infestans) | potato/tomato crop and moist fields | infected plant material and weather-mediated dispersal | yield loss and famine pressure | resistant varieties, monitoring, crop hygiene | agronomist, seed steward | crop infection, food reserves |
| 20 | Rice planthopper surge | `MIC-000094` (Rice brown planthopper) | rice paddies | plant feeding and local dispersal | rice yield loss | monitoring, ecological pest management | rice farmer, agronomist | planthopper counts, rice yields |
| 21 | Crop viral disease | `VIR-000068` (Tomato yellow leaf curl virus) | infected tomato plants and whitefly vector | whitefly transmission | tomato yield reduction | vector management, resistant varieties, clean seedlings | horticulturist, crop inspector | vector density, crop symptoms |
| 22 | Fermentation and food preservation | `MIC-000028` (Lactobacillus species) | food fermentation communities | controlled fermentation | beneficial food production; safety depends on process | clean equipment, appropriate food handling | fermenter, food scientist | food quality, spoilage |
| 23 | Legume soil recovery | `MIC-000029` (Rhizobium species) | legume root nodules | root symbiosis | nitrogen fixation and soil fertility | maintain legumes and healthy soils | farmer, soil researcher | soil nitrogen, legume yield |
| 24 | Reef parasite pressure | `MIC-000115` (Reefglass leech) | fictional reef hosts | contact with fish | fish irritation and reduced condition | reef habitat care and veterinary aquaculture management | reef keeper, aquatic veterinarian | host burden, reef health |

## 8. Cross-catalog linkage register (205 organism records)

These entries reference the existing catalogs without creating new taxa. Each must eventually receive host compatibility, seasonal distribution, and verified disease associations. **No generic biological rate is invented here.**

| Organism ID | Organism | Origin catalog | Validation task |
|---|---|---|---|
| `MIC-000001` | Escherichia coli (commensal strains) | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000002` | Shiga toxin-producing E. coli | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000003` | Salmonella enterica | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000004` | Campylobacter jejuni | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000005` | Shigella species | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000006` | Vibrio cholerae (toxigenic) | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000007` | Vibrio vulnificus | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000008` | Vibrio parahaemolyticus | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000009` | Listeria monocytogenes | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000010` | Staphylococcus aureus | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000011` | Streptococcus pyogenes | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000012` | Streptococcus pneumoniae | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000013` | Mycobacterium tuberculosis | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000014` | Mycobacterium leprae | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000015` | Clostridium tetani | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000016` | Clostridium botulinum | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000017` | Clostridioides difficile | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000018` | Bacillus anthracis | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000019` | Yersinia pestis | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000020` | Borrelia burgdorferi | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000021` | Rickettsia rickettsii | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000022` | Coxiella burnetii | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000023` | Leptospira interrogans | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000024` | Brucella melitensis | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000025` | Bordetella pertussis | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000026` | Neisseria meningitidis | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000027` | Helicobacter pylori | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000028` | Lactobacillus species | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000029` | Rhizobium species | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000030` | Nitrosomonas species | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000031` | Nitrobacter species | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000032` | Bacillus subtilis | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000033` | Pseudomonas fluorescens | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000034` | Acetobacter aceti | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000035` | Streptococcus thermophilus | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000036` | Plasmodium falciparum | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000037` | Plasmodium vivax | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000038` | Giardia duodenalis | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000039` | Entamoeba histolytica | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000040` | Cryptosporidium parvum | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000041` | Toxoplasma gondii | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000042` | Trypanosoma brucei | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000043` | Trypanosoma cruzi | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000044` | Leishmania donovani | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000045` | Leishmania major | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000046` | Schistosoma mansoni | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000047` | Schistosoma haematobium | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000048` | Ascaris lumbricoides | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000049` | Trichuris trichiura | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000050` | Hookworm (Necator americanus) | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000051` | Strongyloides stercoralis | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000052` | Taenia solium | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000053` | Taenia saginata | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000054` | Echinococcus granulosus | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000055` | Fasciola hepatica | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000056` | Clonorchis sinensis | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000057` | Trichinella spiralis | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000058` | Enterobius vermicularis | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000059` | Onchocerca volvulus | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000060` | Wuchereria bancrofti | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000061` | Dirofilaria immitis | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000062` | Haemonchus contortus | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000063` | Varroa destructor | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000064` | Sarcoptes scabiei | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000065` | Pediculus humanus capitis | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000066` | Ctenocephalides felis | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000067` | Ixodes scapularis | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000068` | Rhipicephalus microplus | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000069` | Anopheles gambiae complex | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000070` | Aedes aegypti | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000071` | Aedes albopictus | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000072` | Culex quinquefasciatus | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000073` | Culex pipiens complex | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000074` | Tsetse fly (Glossina species) | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000075` | Sand fly (Phlebotomus species) | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000076` | Blackfly (Simulium species) | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000077` | Triatomine kissing bug | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000078` | Stable fly (Stomoxys calcitrans) | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000079` | Horsefly (Tabanus species) | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000080` | Biting midge (Culicoides species) | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000081` | Housefly (Musca domestica) | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000082` | Blowfly (Calliphoridae) | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000083` | Screwworm fly (Cochliomyia hominivorax) | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000084` | Deer tick (Ixodes ricinus) | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000085` | Bed bug (Cimex lectularius) | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000086` | Human body louse | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000087` | Oriental rat flea (Xenopsylla cheopis) | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000088` | Cockroach German | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000089` | Cockroach American | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000090` | Locust desert | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000091` | Aphid green peach | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000092` | Whitefly silverleaf | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000093` | Fall armyworm | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000094` | Rice brown planthopper | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000095` | Colorado potato beetle | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000096` | Termite subterranean | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000097` | Weevil rice | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000098` | Clothes moth | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000099` | Dust mite | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000100` | Candida albicans | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000101` | Aspergillus fumigatus | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000102` | Trichophyton rubrum | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000103` | Microsporum canis | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000104` | Histoplasma capsulatum | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000105` | Cryptococcus neoformans | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000106` | Puccinia graminis | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000107` | Phytophthora infestans | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000108` | Saccharomyces cerevisiae | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000109` | Penicillium roqueforti | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000110` | Trichoderma harzianum | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000111` | Mycorrhizal fungi (guild) | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000112` | Ashspore crawler | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000113` | Mistveil gnat | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000114` | Glowgut symbiont | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000115` | Reefglass leech | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000116` | Frostmold blight | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000117` | Dune itch mite | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000118` | Lumenpool protozoan | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000119` | Rootveil bacterium | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000120` | Cinderwing midge | 005 | verify ecological reservoir, host, and control mapping |
| `MIC-000121` | Siltrot bacterium | 005 | verify ecological reservoir, host, and control mapping |
| `VIR-000001` | Influenza A virus | 006 | verify host range, route, and prevention mapping |
| `VIR-000002` | Influenza B virus | 006 | verify host range, route, and prevention mapping |
| `VIR-000003` | SARS-CoV-2 | 006 | verify host range, route, and prevention mapping |
| `VIR-000004` | Respiratory syncytial virus | 006 | verify host range, route, and prevention mapping |
| `VIR-000005` | Human rhinovirus | 006 | verify host range, route, and prevention mapping |
| `VIR-000006` | Human metapneumovirus | 006 | verify host range, route, and prevention mapping |
| `VIR-000007` | Parainfluenza viruses | 006 | verify host range, route, and prevention mapping |
| `VIR-000008` | Adenoviruses (respiratory types) | 006 | verify host range, route, and prevention mapping |
| `VIR-000009` | Measles virus | 006 | verify host range, route, and prevention mapping |
| `VIR-000010` | Mumps virus | 006 | verify host range, route, and prevention mapping |
| `VIR-000011` | Rubella virus | 006 | verify host range, route, and prevention mapping |
| `VIR-000012` | Varicella-zoster virus | 006 | verify host range, route, and prevention mapping |
| `VIR-000013` | Human coronavirus OC43 | 006 | verify host range, route, and prevention mapping |
| `VIR-000014` | Human coronavirus 229E | 006 | verify host range, route, and prevention mapping |
| `VIR-000015` | Human coronavirus NL63 | 006 | verify host range, route, and prevention mapping |
| `VIR-000016` | Human coronavirus HKU1 | 006 | verify host range, route, and prevention mapping |
| `VIR-000017` | Norovirus | 006 | verify host range, route, and prevention mapping |
| `VIR-000018` | Rotavirus A | 006 | verify host range, route, and prevention mapping |
| `VIR-000019` | Hepatitis A virus | 006 | verify host range, route, and prevention mapping |
| `VIR-000020` | Hepatitis E virus | 006 | verify host range, route, and prevention mapping |
| `VIR-000021` | Astrovirus | 006 | verify host range, route, and prevention mapping |
| `VIR-000022` | Sapovirus | 006 | verify host range, route, and prevention mapping |
| `VIR-000023` | Enterovirus A71 | 006 | verify host range, route, and prevention mapping |
| `VIR-000024` | Coxsackievirus A16 | 006 | verify host range, route, and prevention mapping |
| `VIR-000025` | Poliovirus | 006 | verify host range, route, and prevention mapping |
| `VIR-000026` | Hepatitis B virus | 006 | verify host range, route, and prevention mapping |
| `VIR-000027` | Hepatitis C virus | 006 | verify host range, route, and prevention mapping |
| `VIR-000028` | Human immunodeficiency virus 1 | 006 | verify host range, route, and prevention mapping |
| `VIR-000029` | Human T-lymphotropic virus 1 | 006 | verify host range, route, and prevention mapping |
| `VIR-000030` | Epstein-Barr virus | 006 | verify host range, route, and prevention mapping |
| `VIR-000031` | Cytomegalovirus | 006 | verify host range, route, and prevention mapping |
| `VIR-000032` | Human papillomavirus high-risk types | 006 | verify host range, route, and prevention mapping |
| `VIR-000033` | Herpes simplex virus 1 | 006 | verify host range, route, and prevention mapping |
| `VIR-000034` | Herpes simplex virus 2 | 006 | verify host range, route, and prevention mapping |
| `VIR-000035` | Parvovirus B19 | 006 | verify host range, route, and prevention mapping |
| `VIR-000036` | Dengue virus | 006 | verify host range, route, and prevention mapping |
| `VIR-000037` | Zika virus | 006 | verify host range, route, and prevention mapping |
| `VIR-000038` | Chikungunya virus | 006 | verify host range, route, and prevention mapping |
| `VIR-000039` | Yellow fever virus | 006 | verify host range, route, and prevention mapping |
| `VIR-000040` | West Nile virus | 006 | verify host range, route, and prevention mapping |
| `VIR-000041` | Japanese encephalitis virus | 006 | verify host range, route, and prevention mapping |
| `VIR-000042` | Tick-borne encephalitis virus | 006 | verify host range, route, and prevention mapping |
| `VIR-000043` | Crimean-Congo hemorrhagic fever virus | 006 | verify host range, route, and prevention mapping |
| `VIR-000044` | Rift Valley fever virus | 006 | verify host range, route, and prevention mapping |
| `VIR-000045` | Oropouche virus | 006 | verify host range, route, and prevention mapping |
| `VIR-000046` | Rabies virus | 006 | verify host range, route, and prevention mapping |
| `VIR-000047` | Nipah virus | 006 | verify host range, route, and prevention mapping |
| `VIR-000048` | Hendra virus | 006 | verify host range, route, and prevention mapping |
| `VIR-000049` | Hantavirus pulmonary syndrome viruses | 006 | verify host range, route, and prevention mapping |
| `VIR-000050` | Seoul orthohantavirus | 006 | verify host range, route, and prevention mapping |
| `VIR-000051` | Ebola virus (Zaire ebolavirus) | 006 | verify host range, route, and prevention mapping |
| `VIR-000052` | Marburg virus | 006 | verify host range, route, and prevention mapping |
| `VIR-000053` | Mpox virus | 006 | verify host range, route, and prevention mapping |
| `VIR-000054` | Lassa virus | 006 | verify host range, route, and prevention mapping |
| `VIR-000055` | Avian influenza A(H5N1) | 006 | verify host range, route, and prevention mapping |
| `VIR-000056` | Foot-and-mouth disease virus | 006 | verify host range, route, and prevention mapping |
| `VIR-000057` | African swine fever virus | 006 | verify host range, route, and prevention mapping |
| `VIR-000058` | Classical swine fever virus | 006 | verify host range, route, and prevention mapping |
| `VIR-000059` | Newcastle disease virus | 006 | verify host range, route, and prevention mapping |
| `VIR-000060` | Infectious bursal disease virus | 006 | verify host range, route, and prevention mapping |
| `VIR-000061` | Canine distemper virus | 006 | verify host range, route, and prevention mapping |
| `VIR-000062` | Canine parvovirus 2 | 006 | verify host range, route, and prevention mapping |
| `VIR-000063` | Feline panleukopenia virus | 006 | verify host range, route, and prevention mapping |
| `VIR-000064` | Bovine viral diarrhea virus | 006 | verify host range, route, and prevention mapping |
| `VIR-000065` | Bluetongue virus | 006 | verify host range, route, and prevention mapping |
| `VIR-000066` | Rabbit hemorrhagic disease virus | 006 | verify host range, route, and prevention mapping |
| `VIR-000067` | Tobacco mosaic virus | 006 | verify host range, route, and prevention mapping |
| `VIR-000068` | Tomato yellow leaf curl virus | 006 | verify host range, route, and prevention mapping |
| `VIR-000069` | Cucumber mosaic virus | 006 | verify host range, route, and prevention mapping |
| `VIR-000070` | Potato virus Y | 006 | verify host range, route, and prevention mapping |
| `VIR-000071` | Rice tungro viruses (complex) | 006 | verify host range, route, and prevention mapping |
| `VIR-000072` | Banana bunchy top virus | 006 | verify host range, route, and prevention mapping |
| `VIR-000073` | Citrus tristeza virus | 006 | verify host range, route, and prevention mapping |
| `VIR-000074` | Barley yellow dwarf viruses | 006 | verify host range, route, and prevention mapping |
| `VIR-000075` | Bacteriophages (general guild) | 006 | verify host range, route, and prevention mapping |
| `VIR-000076` | Marine cyanophages | 006 | verify host range, route, and prevention mapping |
| `VIR-000077` | Mycoviruses (general guild) | 006 | verify host range, route, and prevention mapping |
| `VIR-000078` | Endogenous viral elements | 006 | verify host range, route, and prevention mapping |
| `VIR-000079` | Frostveil herd fever virus *(fictional)* | 006 | verify host range, route, and prevention mapping |
| `VIR-000080` | Glowfin reef mosaic virus *(fictional)* | 006 | verify host range, route, and prevention mapping |
| `VIR-000081` | Embercrest nest virus *(fictional)* | 006 | verify host range, route, and prevention mapping |
| `VIR-000082` | Mossback leaf fever virus *(fictional)* | 006 | verify host range, route, and prevention mapping |
| `VIR-000083` | Cloudmanta wingfade virus *(fictional)* | 006 | verify host range, route, and prevention mapping |
| `VIR-000084` | Siltwhorl scale spot virus *(fictional)* | 006 | verify host range, route, and prevention mapping |

## 9. Performance and deterministic simulation

- **Near camera:** individual citizen and animal disease states; individual mosquitoes only when visible and meaningful. Microbes represented through host state and optional microscope UI.
- **Settlement scale:** cohort infection transitions, water/food exposure, vector habitat density and care capacity.
- **Regional scale:** sparse transport/importation links, seasonal climate and wildlife corridors; event-driven updates.
- **World scale:** aggregated reservoirs and migration/trade pressure. All scales share the same deterministic seed and stock ledgers.
- **Conservation checks:** no pathogen circulation without source, no livestock cases without host, no vector infection without compatible host cycle, no crop losses beyond standing biomass, no medicine use without supplies.
- **Budget checks:** clinic queues cannot exceed staff throughput; vaccination requires valid supplies and access; vector control cannot eliminate every insect without ecological consequences.

## 10. Acceptance tests

- [ ] A settlement with no introduced pathogen and no infected reservoir has zero spontaneous pathogen cases.
- [ ] Mosquitoes without dengue virus can bite but cannot transmit dengue.
- [ ] A crop-only pathogen cannot cause human illness by default.
- [ ] Vaccination reduces appropriate risk but never confers universal protection.
- [ ] Wildlife disease outcomes remain identical whether wildlife is rendered or offscreen.
- [ ] Safe-water construction consumes materials, labor, maintenance and energy where applicable.
- [ ] Beneficial Rhizobium increases legume nitrogen availability within soil nutrient constraints.
- [ ] A granary pest outbreak consumes actual grain mass and is limited by accessible stocks.
- [ ] Animal-care capacity and welfare affect herd outcomes; no automatic mass culling.
- [ ] Historical discovery depends on observations, experimentation and assigned researchers.
- [ ] Fictional microbes never silently acquire real-world disease associations.
- [ ] All 121 MIC and 84 VIR IDs remain stable; no duplicated organism populations.

## 11. Deferred design work

Detailed disease-specific parameters, historical regional distributions, age-specific susceptibility, care effectiveness, medical resource recipes, public trust dynamics, accessibility, scientific sourcing and building catalog reconciliation must be completed before implementation. Clinical and veterinary guidance must be reviewed by qualified sources.

**Scope complete for Batch 007:** 32 medical/ecological professions, 24 facilities, 24 scenario chains and a 205-organism crosswalk. **Planning only.**