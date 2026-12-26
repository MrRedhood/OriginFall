# OriginFall — 10,000+ Resource Ecosystem

**Status:** Planning only. No resource definitions, gameplay systems, artwork, or production chains described here are asserted to be implemented.  
**Parent:** [OriginFall Master Game Development Plan](../plan.md)  
**Content target:** At least 10,000 meaningful resource types; the current 30-category allocation sums to **11,350**. The architecture should support many more without a rewrite.

## 1. Vision and resource distribution

OriginFall needs a living resource ecosystem, not a conventional city-builder inventory. Materials exist naturally; civilizations discover, extract, cultivate, process, manufacture, trade, recycle and sometimes lose them. A catalog entry should create a meaningful gameplay possibility rather than just another name for an identical item. The initial allocation is a planning target, not a claim that these definitions or mechanics already exist.

| # | Resource category | Target types | Main sources |
|---:|---|---:|---|
| 1 | Wild animals and animal products | 550 | Forests, grasslands, mountains, oceans |
| 2 | Domesticated animals and livestock products | 250 | Farms, ranches, breeding facilities |
| 3 | Fish and aquatic organisms | 400 | Rivers, lakes, seas, oceans |
| 4 | Trees and timber products | 450 | Forests, plantations, orchards |
| 5 | Wild plants, herbs, and flowers | 600 | Forests, wetlands, grasslands |
| 6 | Agricultural crops and seeds | 450 | Farms, greenhouses |
| 7 | Fungi, algae, and microorganisms | 350 | Caves, wetlands, laboratories |
| 8 | Food ingredients and processed foods | 650 | Farms, kitchens, food factories |
| 9 | Rocks, stones, and aggregates | 300 | Mountains, caves, quarries |
| 10 | Metallic ores and refined metals | 400 | Mines, mineral deposits, refineries |
| 11 | Gemstones and crystals | 250 | Caves, mountains, mines |
| 12 | Industrial minerals and salts | 250 | Mines, salt flats, geological deposits |
| 13 | Water, gases, and atmospheric materials | 200 | Rivers, aquifers, atmosphere, industry |
| 14 | Fuels and energy materials | 250 | Forests, mines, oil fields, power industries |
| 15 | Construction materials | 500 | Quarries, sawmills, factories |
| 16 | Textiles, fibers, and clothing materials | 400 | Plants, animals, textile industries |
| 17 | Chemicals and industrial compounds | 600 | Chemical factories, laboratories |
| 18 | Medical and pharmaceutical materials | 350 | Plants, animals, laboratories |
| 19 | Tools and equipment | 500 | Workshops, factories |
| 20 | Weapons, armor, and defense equipment | 400 | Smithies, military factories |
| 21 | Machinery and mechanical components | 450 | Workshops, factories |
| 22 | Electronics and computing components | 350 | Electronics industries |
| 23 | Vehicle and transportation components | 300 | Vehicle factories, shipyards |
| 24 | Luxury, artistic, and cultural goods | 300 | Artisans, cultural industries |
| 25 | Agricultural and ecological products | 250 | Farms, forests, ecological facilities |
| 26 | Waste, scrap, and recyclable materials | 300 | Settlements, industries, recycling |
| 27 | Space and extraterrestrial materials | 350 | Asteroids, moons, planets |
| 28 | Fictional terrestrial resources | 300 | Rare biomes, unusual geological formations |
| 29 | Fictional extraterrestrial resources | 300 | Alien planets, exotic ecosystems |
| 30 | Experimental and far-future materials | 350 | Advanced laboratories, future industries |
| | **Total** | **11,350** | **Planning goal; subject to balancing** |

The initial estimate was 10,500, but the actual allocation above is 11,350. Avoid inflated counts by assigning each definition one primary category and stable ID. Tags can cross categories without counting the same definition twice.

## 2. Resource, variant, blueprint, and instance

| Concept | Example | Purpose |
|---|---|---|
| Resource type | Oak timber | Defines the material and its physical, ecological and economic properties |
| Resource variant | Seasoned oak timber | Properties or processing state that affect gameplay |
| Item blueprint | Wooden wheel | Defines how an item is made |
| Item instance | A particular wheel at 62% durability | Tracks individual condition only when necessary |

One oak tree can provide oak logs, branches, bark, leaves, acorns, saplings, natural extractives where applicable, deadwood, wood chips, sawdust, charcoal, planks, beams and furniture components. These can have different uses, qualities and conversion paths, but cosmetic variants alone should not inflate the catalog. Use aggregate inventory stacks unless individual condition matters.

## 3. Natural sources and ecological yields

### Animal species and products

Each species has a biological definition and a yield profile. Harvesting does not automatically generate every possible product; the result depends on anatomy, health, age, processing knowledge and harvesting method.

| Animal | Primary resources | Additional opportunities |
|---|---|---|
| Deer | Meat, hide, bones | Antlers, sinew |
| Wild boar | Meat, hide | Fat, bones |
| Cattle | Milk, meat, hide | Manure, draft labor |
| Sheep | Wool, milk, meat | Lanolin, hides |
| Goats | Milk, meat | Fiber, manure |
| Chickens | Eggs, meat | Feathers, manure |
| Bees | Honey, wax | Pollination services |
| Silkworms | Silk | Breeding stock |
| Fish | Meat, oil | Bones, fishmeal |
| Crabs | Meat, shells | Chitin |
| Oysters | Meat, shells | Pearls from suitable species |
| Elephants | Manure, labor where domesticated in applicable cultures | Ecological influence |
| **Fictional Emberhorn** | Heat-resistant hide, Emberhorn horn | Rare insulation materials |
| **Fictional Miststag** | Miststag fiber, antlers | Specialized textiles |
| **Fictional Deepcrawler** | Bioluminescent compounds, chitin | Advanced biological research |

Animal populations reproduce, migrate, consume water and food, respond to habitat changes and may decline or collapse under unsustainable harvest. Different products require appropriate harvesting interactions and knowledge; do not treat animals as inexhaustible loot sources.

### Plants and forests

| Plant or tree | Obtainable resources |
|---|---|
| Oak | Timber, acorns, bark, leaves |
| Pine | Timber, resin, needles, cones |
| Birch | Timber, bark, sap |
| Bamboo | Poles, shoots, fibers |
| Coconut palm | Coconuts, coir, leaves, timber |
| Rubber tree | Latex, timber |
| Olive tree | Olives, oil, timber |
| Cotton plant | Cotton fiber, seeds, seed oil |
| Flax | Linen fiber, seeds, oil |
| Hemp | Fiber, seeds, oil |
| Wheat | Grain, straw, seed |
| Rice | Grain, husks, straw |
| Sugarcane | Sugar, bagasse, molasses |
| Sunflower | Seeds, oil, biomass |
| Lavender | Flowers, aromatic oils |
| **Fictional Luminara tree** | Luminescent sap, luminous fibers |
| **Fictional Ironroot tree** | Dense hardwood, mineral-rich bark |
| **Fictional Frostbloom** | Cold-resistant fibers, rare botanical compounds |

Each species has growth stages, preferred climate, soil requirements, disease susceptibility, regeneration rate and ecological relationships. Seeds, cultivation, weather, harvest intensity and soil effects constrain supply.

### Geological formations

| Source | Potential resources |
|---|---|
| Limestone cave | Limestone, calcite, groundwater |
| Volcanic cave | Basalt, obsidian, sulfur-bearing deposits |
| Granite mountain | Granite, quartz, feldspar |
| Sedimentary basin | Coal, limestone, clay, certain ores |
| Hydrothermal vein | Quartz, gold, silver, copper minerals |
| Salt flat | Halite, gypsum, lithium-bearing brines where geologically suitable |
| River placer deposit | Gold, garnet, heavy mineral sands |
| Coastal mineral sands | Ilmenite, rutile, zircon |
| Deep ocean | Polymetallic nodules, sediments, biological resources |
| Meteorite crater | Impact glass, meteorite fragments, possible unusual mineral concentrations |

Generate geological deposits from geology, hydrology and regional conditions rather than scattering every ore in every biome. Deposits have finite quantity, grade, accessibility and extraction costs. A deposit can exist without a civilization knowing about it.

All fictional species and materials need clearly tagged lore, coherent habitat and ecosystem roles, balanced scarcity and distinct gameplay properties. The names and yields above are proposed content, not final scientific measurements.

## 4. Resource transformation and production networks

Thousands of interconnected resource transformations should underpin the economy. Illustrative iron chain:

```text
Iron ore
├── Crushing → crushed ore
├── Beneficiation → iron concentrate + tailings
└── Smelting / reduction → iron + slag
    └── Steelmaking → carbon steel / alloy steel / stainless steel
        ├── Structural beams
        ├── Tools
        ├── Machinery
        ├── Vehicles
        └── Industrial equipment
```

The actions above are abstract gameplay transformations, not real manufacturing instructions. A railway, for example, needs steel, a reducing agent or alternative production pathway, timber or concrete sleepers, electrical components when applicable, machinery, trained workers, transport, storage and functioning infrastructure.

A recipe specifies consumed inputs, tools/workstations, labor duration, energy, skill, technology, products, byproducts, waste, quantity, units and quality. Track input reservation and actual output transfer to prevent duplication. Waste, scrap, repair and recycling provide meaningful return paths. Validate prerequisite graphs, missing references and unreachable chains; permitted recycling loops should be explicitly marked and checked for material conservation rather than blindly rejected.

## 5. Historical discovery and exploitation

| Era | Example resource interactions |
|---|---|
| Stone Age | Gather branches, knap flint, tan hides, dry meat |
| Neolithic | Cultivate grain, domesticate livestock, make pottery |
| Bronze Age | Mine copper and tin, cast bronze, develop specialized workshops |
| Iron Age | Smelt iron, forge steel, improve agricultural tools |
| Medieval | Produce advanced textiles, glass, medicines, mechanical devices |
| Early Industrial | Extract coal, manufacture steel, build steam machinery |
| Industrial | Refine petroleum, develop electrical infrastructure |
| Modern | Produce polymers, semiconductors, pharmaceuticals |
| Space Age | Extract asteroid minerals, manufacture orbital components |
| Far Future | Develop fictional exotic materials and advanced technologies |

Resource existence, discovery, access, processing knowledge and local industrial capability are separate states. A Stone Age village can be founded above a lithium deposit without recognizing it. Discovering a material does not magically provide compatible tools, equipment, skills or inventory. Each settlement may learn and trade knowledge independently.

## 6. Resource properties that affect gameplay

Use typed optional property groups; not every property applies to every material.

- **Physical:** density, mass, volume, hardness, strength, flexibility, conductivity, flammability, toxicity, melting point, corrosion resistance, thermal properties.
- **Biological:** nutrition, perishability, disease risk, growth rate, fertility, genetic traits, medicinal effects, ecological role.
- **Economic:** rarity, extraction cost, labor requirements, market value, transport cost, storage requirements and trade demand.
- **Historical:** discovery prerequisites, processing technologies, cultural significance and knowledge requirements.
- **Environmental:** renewability, extraction damage, pollution, regeneration time, habitat requirements and climate sensitivity.

Use standardized units, bounded valid values, clear provenance and meaningful balance effects rather than filling irrelevant fields. Actual values vary by species, moisture, grade, condition and region; illustrative values are not scientific absolutes.

## 7. Data-driven implementation architecture

Do not hard-code thousands of behaviors into GDScript. Each resource has a stable unique ID, validated data and reusable behavioral systems. Proposed layout, consistent with the master plan:

```text
OriginFall/
├── game/
│   ├── systems/
│   │   ├── resources/
│   │   ├── extraction/
│   │   ├── crafting/
│   │   ├── production/
│   │   ├── storage/
│   │   ├── logistics/
│   │   ├── ecology/
│   │   └── economy/
│   └── data/
│       ├── resources/{biological,geological,agricultural,industrial,technological,extraterrestrial,fictional}/
│       ├── recipes/
│       ├── species/
│       ├── deposits/
│       └── technologies/
├── blender/{source,exports}/
├── plan.md
└── docs/
    ├── resource_ecosystem.md
    ├── resource_catalog.md
    ├── resource_schema.md
    ├── production_chains.md
    └── ecosystems.md
```

Planned example definition (not implemented):

```json
{
  "id": "wood.oak.log",
  "name": "Oak Log",
  "category": "wood",
  "origin": "plant.oak.common",
  "renewable": true,
  "unit": "kg",
  "properties": {
    "density_kg_m3": 700,
    "flammable": true,
    "perishable": false
  },
  "extraction": {
    "method": "logging",
    "required_tool_tags": ["wood_cutting"],
    "required_skill": "woodcutting"
  },
  "processing_outputs": [
    "wood.oak.plank",
    "wood.fuel.firewood",
    "wood.oak.chips"
  ],
  "status": "planned"
}
```

This example uses illustrative nominal density. The dotted IDs follow the master plan convention; actual schema and reference validation must be defined before populating the catalog.

### Android performance approach

A 10,000+ definition catalog is feasible in principle, but simulation interactions and rendered assets are the expensive part.

- Index resource registries by stable ID; lazy-load detailed descriptions, icons and presentation assets.
- Share data-driven behaviors across related resource types and variants.
- Batch inventory and production operations. Use aggregate quantities where fine-grained item instances are unnecessary.
- Use simulation LOD and aggregated production/consumption for distant settlements; conserve stocks, goods and population at LOD transitions.
- Version definitions and migrate saves; never tie saves to mutable filenames.
- Validate missing references, inaccessible resources, recipes, units and prohibited unintended cycles automatically.
- Many resources can share 3D representations, distinct textures, icons, colors and metadata rather than requiring 11,350 separate models.
- Profile actual supported Android devices before choosing memory/CPU/rendering budgets. No phone performance guarantee is implied by the definition count.

## 8. Discovery and Resource Encyclopedia

Keep the encyclopedia in-game, as required by the master menu design. A civilization gradually records discovered sources, properties, uses, processing methods, related technologies and known deposits. The player sees what is known, unknown and not yet exploitable.

Example: an unusual black stone appears in volcanic terrain. A tribe first recognizes its sharp edges, then learns to produce obsidian blades, improves cutting techniques and trades the goods and knowledge. The resource existed before discovery, but its practical value and availability change over generations.

## 9. Content targets and definition of done

| Target | Quantity |
|---|---:|
| Authored resource definitions | At least 10,000; current category allocation 11,350 |
| Distinct functional production chains | 1,000+ as a planning goal |
| Procedurally generated variants | Potentially tens of thousands where mechanically meaningful |

Do not pad counts with arbitrary recipes or superficial cosmetic variants. Track separately:
- **Planned:** named category or conceptual entry.
- **Authored:** complete validated resource definition with unique ID, source, properties and meaningful usage.
- **Implemented, unverified:** runtime extraction/production/storage/economy integration exists.
- **Tested:** reference/recipe validation, gameplay interaction, save/load and performance checks actually pass.
- **Blocked:** explicit missing prerequisite or compatibility issue.

The initial Stone Age milestone should exercise a small representative end-to-end ecosystem (food, potable water, timber, stone, fibers, fuel, tools, storage, spoilage, ecology, construction and trade) before expanding through eras. Each subsequent content pack must preserve actual interactions and maintain the master plan's definition of done. A large data catalog by itself is not a complete game.

## 10. Companion planning documents

The resource ecosystem is an extension of the [master plan](../plan.md), not a replacement. Future detailed planning should include:

- `docs/resource_catalog.md`: all authored resource definitions by category, primary/secondary sources, states, availability and status.
- `docs/resource_schema.md`: technical definitions, units, physical/biological/economic properties, extraction, processing, storage and compatibility.
- `docs/production_chains.md`: transformations into tools, buildings, machines and advanced technology, including resource conservation and byproducts.
- `docs/ecosystems.md`: species, biomes, growth, renewal, migration and environmental interactions.

The architecture must permit new resource packs and future updates without rewriting the simulation. This document establishes a target, not a claim that the catalog, schema, code, 3D assets or gameplay have been produced.

## 11. Individual resource catalog — Batch 001

- [Human-readable catalog](resource_catalog.md)
- [Machine-readable CSV](originfall_resource_catalog.csv)

Batch 001 is the owner's supplied planning dataset: **575 uniquely identified entries** across 31 detailed catalog categories. The Markdown rows match the CSV, with all seven required fields present and no duplicate IDs. The detailed categories are not yet mapped to the 30 broad allocation targets above. This represents 5.75% of the initial 10,000-definition minimum (about 5.07% of the 11,350 allocation), not gameplay completion. Future batches should preserve stable IDs and add source-species/deposit links, validated yields, recipe dependencies and lifecycle properties. Do not import or implement resources in Godot until the owner explicitly authorizes game development.

## 12. Individual resource catalog — Batch 002

[Batch 002: species-specific and geological resources](resource_catalog_batch_002.md) adds 692 individually named planning rows: 190 animal products, 237 aquatic products, 179 plant products and 86 geological resources. Verified 692 unique exact names within this batch and no exact-name duplicates against Batch 001. Cumulative planning catalog: **1,267** named rows (12.67% of the 10,000 minimum). Batch 002 is supplied as Markdown; stable IDs, structured CSV, taxonomy/synonym normalization (including generic versus species-specific products), recipes and quantities remain future planning work. No gameplay implementation is authorized.

## 13. Individual resource catalog — Batch 003

[Batch 003: crops, fungi, insects, aquatic plants, botanical materials, soils and fermented goods](resource_catalog_batch_003.md) contains 644 distinct named rows and IDs: 228 crop-specific, 96 fungi/cultures, 75 insect-derived, 79 aquatic plants/algae, 118 botanical materials, 23 soils/sediments, and 25 fermented products. The source Markdown accidentally repeated the identical full 644-entry table in each of seven sections; the repository copy removes the six repetitions and allocates the same unaltered rows to the intended seven sections. No resource row was added, edited or lost in that formatting correction. Checked all 644 IDs/names unique, zero exact name overlap with Batches 001–002, and zero exact ID overlap with Batch 001 (Batch 002 has no stable IDs yet). Cumulative **1,911 named planning entries** (19.11% of the 10,000 minimum); semantic synonym/dependency checks and gameplay implementation remain future work. The owner's original attachment remains unchanged.

## 14. Batch 004 and provisional extraction yields

- [Batch 004 — 353 new material and livestock planning entries](resource_catalog_batch_004.md)
- [Yield simulation specification](originfall_yield_system.md)
- [Complete provisional yield database](originfall_resource_yields.csv)

Verified 353 new unique IDs/names, zero exact ID/name overlap against existing records where IDs exist, and **2,264 cumulative named planning entries (22.64% of 10,000 minimum)**. The supplied yield CSV covers all 2,264 catalog names exactly, with 2,264 unique IDs, no missing fields, and five finite nonnegative provisional equipment values per row. It supplies provisional IDs for the previously name-only Batch 002; do not lock stable IDs or semantic taxonomy without review. Every yield row is labeled `illustrative_placeholder_not_empirical`; numerical values are game-balancing placeholders, not verified biological or engineering measurements. Distinguish physical stock, recoverable yield and throughput; cap actual recovery by available stock and use recipe mass balance for processed goods. Future planning needs individualized species/deposit values, equipment feasibility, duration, durability, fatigue, weather, regeneration and storage losses. The repeated Batch 003 attachment matches the earlier original exactly; retain the existing corrected single-table-per-category repository copy. No new game code/assets or Godot import is authorized.

## 15. Consolidated master resource name list

[resource.md — consolidated name index](resource.md) contains **9,985** distinct normalized names after removing 15 obvious singular/plural aliases from the owner's 10,000-name attachment. All 2,264 names from the detailed catalog and provisional yield database are retained exactly. There are 7,721 additional candidate names, not 9,985 additional resources. This index supersedes cumulative name counting, not the detailed Batch 001–004 documentation or the 2,264 existing provisional yield profiles. Name coverage is 99.85% of the 10,000 target, while detailed definition/yield coverage is 22.64%. No additional candidate has a verified source, recipe, yield, technology or runtime implementation merely because it appears here. Further semantic deduplication (including synonyms and equivalent processing states), taxonomy and plausibility review are necessary before locking resource IDs. The incoming list includes proposed material-processing combinations and fictional materials; unsupported combinations must be revised or excluded rather than turned into artificial count padding.

### Aliases excluded from the master index

| Canonical retained name | Duplicate alias omitted |
|---|---|
| Oak log | Oak logs |
| Hazel rod | Hazel rods |
| Bulrush stem | Bulrush stems |
| Water lily seed | Water lily seeds |
| Lotus rhizome | Lotus rhizomes |
| English oak log | English oak logs |
| Sessile oak log | Sessile oak logs |
| White oak log | White oak logs |
| Scots pine needle | Scots pine needles |
| Scots pine cone | Scots pine cones |
| Norway spruce needle | Norway spruce needles |
| Norway spruce cone | Norway spruce cones |
| Lotus seed | Lotus seeds |
| Water chestnut corm | Water chestnut corms |
| Common reed culm | Common reed culms |

The source attachment is unchanged. Planning only; no code or assets until the owner explicitly authorizes game development.

## 16. Batch 005, cumulative catalog and extraction planning

- [Batch 005](resource_catalog_batch_005.md) and [Batch 005 provisional yields](originfall_resource_batch_005_yields.csv).
- [Cumulative detailed catalog (001–004, original Markdown view)](resource_catalog_cumulative_001_004.md) and [cumulative detailed catalog (001–005 CSV, deduplicated)](originfall_resource_catalog_cumulative.csv).
- [Master resource names CSV](originfall_resources.csv), [extraction/production instructions CSV](originfall_extraction_instructions.csv), and [extraction/production instructions Markdown](originfall_extraction_instructions.md).

Batch 005 supplied 115 named rows and matching yield profiles; 11 were previously identified singular/plural aliases of existing catalog definitions and are excluded consistently from Batch 005, its yields and the cumulative catalog. The remaining 104 detailed rows add source/acquisition/use and illustrative equipment conditions to names already included in the master index, giving **2,368 detailed candidate definitions and provisional yield profiles** across the existing complete 2,264-profile yield CSV and the separate 104-row Batch 005 yield CSV. These are still unverified balancing estimates. The older 001–004 cumulative Markdown is preserved as an alternate view, not separately counted.

The supplied 10,000-row master/extraction CSVs and Markdown aligned by numeric source ID/name/order. They have been filtered consistently to the **9,985 canonical names** in [resource.md](resource.md), omitting the same 15 duplicate aliases already documented above. Their original numeric source IDs and sequence are preserved (15 gaps intentionally retained); these are reference keys, not replacements for stable named catalog IDs. Every retained CSV field and extraction Markdown entry is preserved; only duplicate rows and the descriptive count note are removed/updated. The retained review status counts are 2,368 existing-catalog methods needing review, 6,201 category templates, and 1,416 suffix templates. No extraction rates or validated production recipes are inferred from template text. All nine original attachments remain unchanged; the two duplicate resource.md copies were not committed again. No game implementation, assets or code are authorized.
