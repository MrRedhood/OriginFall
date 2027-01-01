extends RefCounted
## Exact paid food production variants, not generic support benches.
const ROWS:={
  "BLD-000351": [
    "Cattle Processing Shelter",
    "Neolithic",
    10,
    8,
    "hall",
    "family_1_industry",
    "BLD-000106",
    "Cow milk fermentation worker",
    [
      "yogurt_cow_milk"
    ],
    "Manual existing cow-milk fermentation recipe. Uses only actual owned corresponding milk and elapsed named work, producing finite yogurt food stock. No milking, hunting, slaughter, automatic animals or cold-chain effect."
  ],
  "BLD-000352": [
    "Sheep Processing Shelter",
    "Neolithic",
    10,
    8,
    "hall",
    "family_1_industry",
    "BLD-000106",
    "Sheep milk fermentation worker",
    [
      "yogurt_sheep_milk"
    ],
    "Manual existing sheep-milk fermentation recipe. Uses only actual owned corresponding milk and elapsed named work, producing finite yogurt food stock. No milking, hunting, slaughter, automatic animals or cold-chain effect."
  ],
  "BLD-000353": [
    "Goat Processing Shelter",
    "Neolithic",
    10,
    8,
    "hall",
    "family_1_industry",
    "BLD-000106",
    "Goat milk fermentation worker",
    [
      "yogurt_goat_milk"
    ],
    "Manual existing goat-milk fermentation recipe. Uses only actual owned corresponding milk and elapsed named work, producing finite yogurt food stock. No milking, hunting, slaughter, automatic animals or cold-chain effect."
  ],
  "BLD-000361": [
    "Cattle Preservation House",
    "Neolithic",
    10,
    8,
    "hall",
    "family_1_industry",
    "BLD-000104",
    "Cattle dairy preservation worker",
    [
      "cheese_cow_milk"
    ],
    "Manual existing cow-milk cheese preparation, a finite dairy transformation from actual owned stock and named workers. No slaughter, additional preservation-duration or cold-storage simulation."
  ],
  "BLD-000371": [
    "Cattle Fat and Oil Works",
    "Neolithic",
    10,
    8,
    "hall",
    "family_1_food",
    "BLD-000103",
    "Cow dairy-fat worker",
    [
      "butter_cow_milk"
    ],
    "Manual existing cow-milk churning produces butter from exact owned milk. No body-fat substitution, slaughter, automatic milk, powered oil machinery or extra stock."
  ],
  "BLD-000372": [
    "Sheep Fat and Oil Works",
    "Neolithic",
    10,
    8,
    "hall",
    "family_1_food",
    "BLD-000103",
    "Sheep dairy-fat worker",
    [
      "butter_sheep_milk"
    ],
    "Manual existing sheep-milk churning produces butter from exact owned milk. No body-fat substitution, slaughter, automatic milk, powered oil machinery or extra stock."
  ],
  "BLD-000373": [
    "Goat Fat and Oil Works",
    "Neolithic",
    10,
    8,
    "hall",
    "family_1_food",
    "BLD-000103",
    "Goat dairy-fat worker",
    [
      "butter_goat_milk"
    ],
    "Manual existing goat-milk churning produces butter from exact owned milk. No body-fat substitution, slaughter, automatic milk, powered oil machinery or extra stock."
  ],
  "BLD-000381": [
    "Cattle Protein Processing Works",
    "Neolithic",
    10,
    8,
    "hall",
    "family_1_industry",
    "BLD-000104",
    "Cow dairy-protein worker",
    [
      "cheese_cow_milk"
    ],
    "Manual exact cow-milk cheese recipe for finite dairy protein food stock. No meat, slaughter, body-fat processing, auto milk or additional protein bonus."
  ],
  "BLD-000382": [
    "Sheep Protein Processing Works",
    "Neolithic",
    10,
    8,
    "hall",
    "family_1_industry",
    "BLD-000104",
    "Sheep dairy-protein worker",
    [
      "cheese_sheep_milk"
    ],
    "Manual exact sheep-milk cheese recipe for finite dairy protein food stock. No meat, slaughter, body-fat processing, auto milk or additional protein bonus."
  ],
  "BLD-000383": [
    "Goat Protein Processing Works",
    "Neolithic",
    10,
    8,
    "hall",
    "family_1_industry",
    "BLD-000104",
    "Goat dairy-protein worker",
    [
      "cheese_goat_milk"
    ],
    "Manual exact goat-milk cheese recipe for finite dairy protein food stock. No meat, slaughter, body-fat processing, auto milk or additional protein bonus."
  ],
  "BLD-000356": [
    "Poultry Processing Shelter",
    "Neolithic",
    10,
    8,
    "hall",
    "family_1_industry",
    "BLD-000031",
    "Poultry egg cook",
    [
      "foodlane6_cook_chicken_eggs",
      "foodlane6_cook_duck_eggs",
      "foodlane6_cook_turkey_eggs",
      "foodlane6_cook_quail_eggs"
    ],
    "Manual timed cooking of actual owned chicken, duck, turkey or quail egg stock with water and fuel. No poultry meat, slaughter, new animal grant or raw egg safety claim."
  ],
  "BLD-000386": [
    "Poultry Protein Processing Works",
    "Neolithic",
    10,
    8,
    "hall",
    "family_1_industry",
    "BLD-000031",
    "Poultry protein meal cook",
    [
      "foodlane6_prepare_egg_rice_meal"
    ],
    "Manual preparation of an egg-and-rice meal from actual cooked egg stock, owned grain and vegetables, water and fuel. No raw poultry meat, slaughter, automatic egg or food grants. Downstream actual Poultry Processing Shelter output required."
  ],
  "BLD-005966": [
    "Cheese aging cellars exterior",
    "Neolithic",
    10,
    8,
    "hall",
    "family_1_industry",
    "BLD-000104",
    "Cellar cheese maturer",
    [
      "foodlane6_mature_cheese"
    ],
    "Manual finite timed maturation of actual owned cheese and salt. Minimum 720 workshop hours (30 simulated days), named labor and completed paid cellar required. No new raw milk, free food, refrigerator, preservation-duration bonus or general storage system."
  ],
  "BLD-000082": [
    "Butcher’s Workshop",
    "Neolithic",
    10,
    8,
    "hall",
    "family_1_industry",
    "BLD-000031",
    "Game meat portioning worker",
    [
      "foodlane4_trim_deer",
      "foodlane4_trim_boar",
      "foodlane4_trim_rabbit"
    ],
    "Manual preparation of actual owned deer, boar or rabbit meat into trimmed ingredients. Actual later smoke-curing produces ration. No hunting, domestic slaughter, carcass grant, new byproducts or cold storage."
  ],
  "BLD-000359": [
    "Rabbit Processing Shelter",
    "Neolithic",
    10,
    8,
    "hall",
    "family_1_industry",
    "BLD-000025",
    "Rabbit preservation worker",
    [
      "camp_preserve_rabbit_meat"
    ],
    "Manual existing rabbit meat preservation batch from owned rabbit meat and fuel. No hunting, captive slaughter or extra byproducts."
  ],
  "BLD-000385": [
    "Deer Protein Processing Works",
    "Neolithic",
    10,
    8,
    "hall",
    "family_1_industry",
    "BLD-000085",
    "Deer protein preservation worker",
    [
      "preserve_deer_meat"
    ],
    "Manual existing deer meat preservation batch from owned deer meat and fuel; produces exact finite smoked meat."
  ],
  "BLD-000387": [
    "Fish Protein Processing Works",
    "Neolithic",
    10,
    8,
    "hall",
    "family_1_food",
    "BLD-000064",
    "Fish protein drying worker",
    [
      "dry_common_carp_meat",
      "dry_rainbow_trout_meat",
      "dry_atlantic_cod_meat",
      "dry_atlantic_salmon_meat"
    ],
    "Manual finite drying of owned fish protein stock. Exact available species only; no fishing, hatchery, powered machinery or freezing."
  ],
  "BLD-000389": [
    "Rabbit Protein Processing Works",
    "Neolithic",
    10,
    8,
    "hall",
    "family_1_industry",
    "BLD-000025",
    "Rabbit protein preservation worker",
    [
      "camp_preserve_rabbit_meat"
    ],
    "Manual existing rabbit protein preservation batch; processed owned rabbit meat and fuel only, no hunting or extra meat creation."
  ],
  "BLD-000375": [
    "Deer Fat and Oil Works",
    "Neolithic",
    10,
    8,
    "hall",
    "family_1_food",
    "BLD-000087",
    "Deer fat rendering worker",
    [
      "foodlane4_render_deer_fat"
    ],
    "Manual timed rendering of exact owned deer fat acquired through the existing advanced hunting method. No automatic hunt, carcass, other species substitution or extra fuel."
  ],
  "BLD-000396": [
    "Poultry Byproduct Workshop",
    "Neolithic",
    10,
    8,
    "hall",
    "family_1_industry",
    "BLD-000132",
    "Poultry byproduct drying worker",
    [
      "foodlane4_dry_chicken_manure",
      "foodlane4_dry_duck_manure",
      "foodlane4_dry_turkey_manure"
    ],
    "Manual processing of actual owned chicken, duck or turkey manure into existing dried dung fuel. No automatic animal slaughter, eggs, manure creation or new heat multiplier."
  ],
  "PBL-000021": [
    "Vegetable dehydration plant",
    "Neolithic",
    10,
    8,
    "hall",
    "family_1_industry",
    "BLD-000116",
    "Vegetable drying worker",
    [
      "foodlane4_dehydrate_carrot",
      "foodlane4_dehydrate_cabbage",
      "foodlane4_dehydrate_onion"
    ],
    "Manual elapsed drying batches from owned carrots, cabbage or onions; resulting dried vegetables feed a separate actual cooking recipe. No powered machine, shelf-life simulation or free harvest."
  ],
  "PBL-000019": [
    "Fruit juice extraction and bottling plant",
    "Neolithic",
    10,
    8,
    "hall",
    "family_1_food",
    "BLD-000120",
    "Fruit juice bottling worker",
    [
      "foodlane4_jar_apple_juice",
      "foodlane4_jar_pear_juice"
    ],
    "Manual pressing and packing of exact owned wild apple or pear into owned jar stock. Prepared fruit ration; no water replacement, automatic bottling, refrigeration or powered machine."
  ],
  "PBL-000017": [
    "Sugarcane residue composting yard",
    "Neolithic",
    13,
    11,
    "yard",
    "family_1_industry",
    "BLD-000077",
    "Bagasse compost worker",
    [
      "foodlane4_compost_bagasse"
    ],
    "Manual elapsed compost batch from actual pressed sugarcane residue, owned cattle manure and water. Exact fertile stock is consumed by existing general field sowing for the same capped +20% potential yield; never automatic fertilizer application, extra stacked boost or free harvest."
  ],
  "BLD-000501": [
    "Wheat Seed Selection House",
    "Neolithic",
    10,
    8,
    "hall",
    "family_1_energy",
    "BLD-000042",
    "Bread wheat seed selection worker",
    [
      "foodlane5_select_bread_wheat"
    ],
    "Manual sorting of actual owned Bread wheat into separate dedicated planting stock. This stock is consumed only by explicit matching field sowing; it preserves a planting reserve from ordinary food/ingredient demands. Existing sowing area, seasonal labor and any independently researched 10–20% seed cost saving apply unchanged. No extra germination, harvest yield or growth bonus."
  ],
  "BLD-000502": [
    "Rice Seed Selection House",
    "Neolithic",
    10,
    8,
    "hall",
    "family_1_industry",
    "BLD-000042",
    "Rice seed selection worker",
    [
      "foodlane5_select_rice"
    ],
    "Manual sorting of actual owned Rice into separate dedicated planting stock. This stock is consumed only by explicit matching field sowing; it preserves a planting reserve from ordinary food/ingredient demands. Existing sowing area, seasonal labor and any independently researched 10–20% seed cost saving apply unchanged. No extra germination, harvest yield or growth bonus."
  ],
  "BLD-000503": [
    "Maize Seed Selection House",
    "Neolithic",
    10,
    8,
    "hall",
    "family_1_industry",
    "BLD-000042",
    "Maize seed selection worker",
    [
      "foodlane5_select_maize"
    ],
    "Manual sorting of actual owned Maize into separate dedicated planting stock. This stock is consumed only by explicit matching field sowing; it preserves a planting reserve from ordinary food/ingredient demands. Existing sowing area, seasonal labor and any independently researched 10–20% seed cost saving apply unchanged. No extra germination, harvest yield or growth bonus."
  ],
  "BLD-000504": [
    "Barley Seed Selection House",
    "Neolithic",
    10,
    8,
    "hall",
    "family_1_industry",
    "BLD-000042",
    "Barley seed selection worker",
    [
      "foodlane5_select_barley"
    ],
    "Manual sorting of actual owned Barley into separate dedicated planting stock. This stock is consumed only by explicit matching field sowing; it preserves a planting reserve from ordinary food/ingredient demands. Existing sowing area, seasonal labor and any independently researched 10–20% seed cost saving apply unchanged. No extra germination, harvest yield or growth bonus."
  ],
  "BLD-000505": [
    "Millet Seed Selection House",
    "Neolithic",
    10,
    8,
    "hall",
    "family_1_industry",
    "BLD-000042",
    "Millet seed selection worker",
    [
      "foodlane5_select_millet"
    ],
    "Manual sorting of actual owned Millet into separate dedicated planting stock. This stock is consumed only by explicit matching field sowing; it preserves a planting reserve from ordinary food/ingredient demands. Existing sowing area, seasonal labor and any independently researched 10–20% seed cost saving apply unchanged. No extra germination, harvest yield or growth bonus."
  ],
  "BLD-000506": [
    "Potato Seed Selection House",
    "Neolithic",
    10,
    8,
    "hall",
    "family_1_industry",
    "BLD-000042",
    "Potato seed selection worker",
    [
      "foodlane5_select_potato"
    ],
    "Manual sorting of actual owned Potato into separate dedicated planting stock. This stock is consumed only by explicit matching field sowing; it preserves a planting reserve from ordinary food/ingredient demands. Existing sowing area, seasonal labor and any independently researched 10–20% seed cost saving apply unchanged. No extra germination, harvest yield or growth bonus."
  ],
  "BLD-000508": [
    "Cotton Seed Selection House",
    "Neolithic",
    10,
    8,
    "hall",
    "family_1_industry",
    "BLD-000042",
    "Cotton seed seed selection worker",
    [
      "foodlane5_select_cotton_seed"
    ],
    "Manual sorting of actual owned Cotton seed into separate dedicated planting stock. This stock is consumed only by explicit matching field sowing; it preserves a planting reserve from ordinary food/ingredient demands. Existing sowing area, seasonal labor and any independently researched 10–20% seed cost saving apply unchanged. No extra germination, harvest yield or growth bonus."
  ],
  "BLD-000509": [
    "Flax Seed Selection House",
    "Neolithic",
    10,
    8,
    "hall",
    "family_1_industry",
    "BLD-000042",
    "Flax seed seed selection worker",
    [
      "foodlane5_select_flax_seed"
    ],
    "Manual sorting of actual owned Flax seed into separate dedicated planting stock. This stock is consumed only by explicit matching field sowing; it preserves a planting reserve from ordinary food/ingredient demands. Existing sowing area, seasonal labor and any independently researched 10–20% seed cost saving apply unchanged. No extra germination, harvest yield or growth bonus."
  ],
  "BLD-000105": [
    "Creamery",
    "Industrial",
    10,
    8,
    "hall",
    "family_7_industry",
    "BLD-000103",
    "Creamery butter maker",
    [
      "butter_cow_milk",
      "butter_sheep_milk",
      "butter_goat_milk"
    ],
    "Manual creamery churning from owned cow, sheep or goat milk; existing timed butter batches and exact quantities. No automatic milking, powered cream separator or refrigerated storage."
  ],
  "PBL-000025": [
    "Cheese and yogurt production house",
    "Neolithic",
    10,
    8,
    "hall",
    "family_1_industry",
    "BLD-000104",
    "Dairy cheesemaker",
    [
      "cheese_cow_milk",
      "cheese_sheep_milk",
      "cheese_goat_milk"
    ],
    "Manual cheese production from owned cow, sheep or goat milk under the original research and named batch timing. Yogurt, automatic milking, separate ripening inventory and refrigeration are not supplied here."
  ],
  "BLD-000633": [
    "Coastal Fish Catch Processing House",
    "Neolithic",
    10,
    8,
    "hall",
    "family_1_food",
    "BLD-000064",
    "Coastal fish preservation worker",
    [
      "dry_atlantic_cod_meat",
      "dry_atlantic_salmon_meat"
    ],
    "Manual drying of owned Atlantic cod and Atlantic salmon using unchanged fish-preservation recipes. A processing site only; it does not catch, rear or produce new fish."
  ],
  "BLD-000634": [
    "Deepwater Fish Catch Processing House",
    "Neolithic",
    10,
    8,
    "hall",
    "family_1_water",
    "BLD-000064",
    "Deepwater fish preservation worker",
    [
      "dry_atlantic_cod_meat"
    ],
    "Manual drying of owned Atlantic cod using the canonical timed preservation batch. No deepwater fishing, trawler, fishing yield, or refrigeration."
  ],
  "BLD-000357": [
    "Fish Processing Shelter",
    "Neolithic",
    10,
    8,
    "hall",
    "family_1_food",
    "BLD-000064",
    "River and lake fish preservation worker",
    [
      "dry_common_carp_meat",
      "dry_rainbow_trout_meat"
    ],
    "Manual drying of owned common carp and rainbow trout. Uses exact existing finite fish-preservation batches; no automatic catch, fish hatchery or freezing."
  ],
  "BLD-000355": [
    "Deer Processing Shelter",
    "Neolithic",
    10,
    8,
    "hall",
    "family_1_industry",
    "BLD-000085",
    "Venison preservation worker",
    [
      "preserve_deer_meat"
    ],
    "Manual smoked venison batches use owned deer meat and dry fuel. No automatic hunting, slaughter, regrowth, carcass minting or additional byproducts."
  ],
  "PBL-000007": [
    "Fresh sugarcane juice stall",
    "Neolithic",
    5,
    4,
    "stall",
    "family_1_industry",
    "BLD-000120",
    "Sugarcane juice press worker",
    [
      "foodlane_press_sugarcane_juice"
    ],
    "Manual pressing of owned sugarcane for finite cane juice and bagasse. The juice can supply the jaggery workshop. No direct hydration, retail sale, machinery or free crop yield."
  ],
  "PBL-000013": [
    "Jaggery boiling and moulding workshop",
    "Neolithic",
    10,
    8,
    "hall",
    "family_1_food",
    "BLD-000120",
    "Jaggery boiling worker",
    [
      "foodlane_boil_jaggery"
    ],
    "Manual timed jaggery boiling consumes owned pressed cane juice and fuel. Jaggery is a rice porridge ingredient. No refined-sugar yield, free stock or automatic cane pressing."
  ],
  "PBL-000069": [
    "Chinese dim sum shop",
    "Neolithic",
    10,
    8,
    "hall",
    "family_1_industry",
    "BLD-000031",
    "Dim sum cook",
    [
      "foodlane_vegetable_dumplings"
    ],
    "Manual cooking of steamed vegetable dumplings from owned flour, vegetables, water and fuel. Exact prepared ration stock only; no automatic customer purchase or broader dim sum menu."
  ],
  "PBL-000067": [
    "Sushi takeaway",
    "Neolithic",
    10,
    8,
    "hall",
    "family_1_industry",
    "BLD-000031",
    "Sushi cook",
    [
      "foodlane_cooked_fish_sushi"
    ],
    "Manual preparation of one cooked-fish sushi dish from finite rice, fish, vinegar, vegetables, water and fuel. Ready ration only; no raw seafood handling, cold chain or takeaway retail."
  ],
  "PBL-000070": [
    "Kebab and shawarma shop",
    "Neolithic",
    10,
    8,
    "hall",
    "family_1_industry",
    "BLD-000031",
    "Kebab cook",
    [
      "foodlane_venison_kebab"
    ],
    "Manual named-worker preparation of one venison kebab from owned deer meat, onions, oil and fuel. Ready ration only; no shawarma recipe, retail sale or automatic animal harvest."
  ],
  "PBL-000022": [
    "Potato chips processing factory",
    "Industrial",
    16,
    13,
    "compound",
    "family_7_industry",
    "BLD-000031",
    "Potato chip worker",
    [
      "foodlane_potato_crisps"
    ],
    "Manual potato chip batches consume owned potatoes, oil, salt and fuel. Prepared ration stock only; industrial technique and site gate remain required. No powered frying line, packaging, machinery or automatic stock."
  ],
  "PBL-000028": [
    "Tea leaf drying and grading factory",
    "Industrial",
    16,
    13,
    "compound",
    "family_7_industry",
    "BLD-000116",
    "Tea drying worker",
    [
      "foodlane_dry_tea_leaf"
    ],
    "Manual controlled tea-leaf drying from owned leaf and fuel. Dried leaf supplies the hearth black-tea preparation route. No grading machinery, automatic leaf growth, sale, or hydration benefit."
  ]
}
const SPECS:={
  "yogurt_cow_milk": {
    "id": "yogurt_cow_milk",
    "inputs": {
      "cow_milk": 10.0
    },
    "outputs": {
      "yogurt": 8.0
    },
    "loss_units": 2.0,
    "era": "Neolithic",
    "tech": "food.dairy",
    "workstation": "BLD-000106",
    "min_hours": 8.0,
    "labor_hours": 4.0,
    "max_workers": 2.0
  },
  "yogurt_sheep_milk": {
    "id": "yogurt_sheep_milk",
    "inputs": {
      "sheep_milk": 10.0
    },
    "outputs": {
      "yogurt": 8.0
    },
    "loss_units": 2.0,
    "era": "Neolithic",
    "tech": "food.dairy",
    "workstation": "BLD-000106",
    "min_hours": 8.0,
    "labor_hours": 4.0,
    "max_workers": 2.0
  },
  "yogurt_goat_milk": {
    "id": "yogurt_goat_milk",
    "inputs": {
      "goat_milk": 10.0
    },
    "outputs": {
      "yogurt": 8.0
    },
    "loss_units": 2.0,
    "era": "Neolithic",
    "tech": "food.dairy",
    "workstation": "BLD-000106",
    "min_hours": 8.0,
    "labor_hours": 4.0,
    "max_workers": 2.0
  },
  "foodlane6_cook_chicken_eggs": {
    "id": "foodlane6_cook_chicken_eggs",
    "inputs": {
      "chicken_egg": 6.0,
      "river_freshwater": 3.0,
      "dry_firewood": 1.0
    },
    "outputs": {
      "cooked_poultry_egg_stock": 6.0
    },
    "loss_units": 4.0,
    "era": "Neolithic",
    "tech": "food.hearth",
    "workstation": "BLD-000031",
    "min_hours": 3.0,
    "labor_hours": 4.0,
    "max_workers": 2.0
  },
  "foodlane6_cook_duck_eggs": {
    "id": "foodlane6_cook_duck_eggs",
    "inputs": {
      "duck_egg": 6.0,
      "river_freshwater": 3.0,
      "dry_firewood": 1.0
    },
    "outputs": {
      "cooked_poultry_egg_stock": 6.0
    },
    "loss_units": 4.0,
    "era": "Neolithic",
    "tech": "food.hearth",
    "workstation": "BLD-000031",
    "min_hours": 3.0,
    "labor_hours": 4.0,
    "max_workers": 2.0
  },
  "foodlane6_cook_turkey_eggs": {
    "id": "foodlane6_cook_turkey_eggs",
    "inputs": {
      "domestic_turkey_eggs": 6.0,
      "river_freshwater": 3.0,
      "dry_firewood": 1.0
    },
    "outputs": {
      "cooked_poultry_egg_stock": 6.0
    },
    "loss_units": 4.0,
    "era": "Neolithic",
    "tech": "food.hearth",
    "workstation": "BLD-000031",
    "min_hours": 3.0,
    "labor_hours": 4.0,
    "max_workers": 2.0
  },
  "foodlane6_cook_quail_eggs": {
    "id": "foodlane6_cook_quail_eggs",
    "inputs": {
      "domestic_quail_eggs": 6.0,
      "river_freshwater": 3.0,
      "dry_firewood": 1.0
    },
    "outputs": {
      "cooked_poultry_egg_stock": 6.0
    },
    "loss_units": 4.0,
    "era": "Neolithic",
    "tech": "food.hearth",
    "workstation": "BLD-000031",
    "min_hours": 3.0,
    "labor_hours": 4.0,
    "max_workers": 2.0
  },
  "foodlane6_prepare_egg_rice_meal": {
    "id": "foodlane6_prepare_egg_rice_meal",
    "inputs": {
      "cooked_poultry_egg_stock": 6.0,
      "rice": 6.0,
      "cabbage": 2.0,
      "river_freshwater": 4.0,
      "dry_firewood": 2.0
    },
    "outputs": {
      "dish_egg_rice_meal": 10.0
    },
    "loss_units": 10.0,
    "era": "Neolithic",
    "tech": "food.hearth",
    "workstation": "BLD-000031",
    "min_hours": 4.0,
    "labor_hours": 4.0,
    "max_workers": 2.0
  },
  "foodlane6_mature_cheese": {
    "id": "foodlane6_mature_cheese",
    "inputs": {
      "cheese": 8.0,
      "halite": 1.0
    },
    "outputs": {
      "matured_cheese_stock": 7.0
    },
    "loss_units": 2.0,
    "era": "Neolithic",
    "tech": "food.dairy",
    "workstation": "BLD-000104",
    "min_hours": 720.0,
    "labor_hours": 4.0,
    "max_workers": 2.0
  },
  "foodlane4_trim_deer": {
    "id": "foodlane4_trim_deer",
    "inputs": {
      "deer_meat": 10.0
    },
    "outputs": {
      "trimmed_deer_meat": 8.0
    },
    "loss_units": 2.0,
    "era": "Neolithic",
    "tech": "food.prepare",
    "workstation": "BLD-000031",
    "min_hours": 4.0,
    "labor_hours": 4.0,
    "max_workers": 2.0
  },
  "foodlane4_trim_boar": {
    "id": "foodlane4_trim_boar",
    "inputs": {
      "boar_meat": 10.0
    },
    "outputs": {
      "trimmed_boar_meat": 8.0
    },
    "loss_units": 2.0,
    "era": "Neolithic",
    "tech": "food.prepare",
    "workstation": "BLD-000031",
    "min_hours": 4.0,
    "labor_hours": 4.0,
    "max_workers": 2.0
  },
  "foodlane4_trim_rabbit": {
    "id": "foodlane4_trim_rabbit",
    "inputs": {
      "rabbit_meat": 10.0
    },
    "outputs": {
      "trimmed_rabbit_meat": 8.0
    },
    "loss_units": 2.0,
    "era": "Neolithic",
    "tech": "food.prepare",
    "workstation": "BLD-000031",
    "min_hours": 4.0,
    "labor_hours": 4.0,
    "max_workers": 2.0
  },
  "camp_preserve_rabbit_meat": {
    "id": "camp_preserve_rabbit_meat",
    "inputs": {
      "rabbit_meat": 10.0,
      "dry_firewood": 2.0
    },
    "outputs": {
      "smoked_meat": 6.0
    },
    "loss_units": 6.0,
    "era": "Neolithic",
    "tech": "food.preserve",
    "workstation": "BLD-000025",
    "min_hours": 12.0,
    "labor_hours": 5.0,
    "max_workers": 2.0
  },
  "foodlane4_render_deer_fat": {
    "id": "foodlane4_render_deer_fat",
    "inputs": {
      "deer_fat": 10.0,
      "dry_firewood": 2.0
    },
    "outputs": {
      "deer_rendered_cooking_fat": 7.0
    },
    "loss_units": 5.0,
    "era": "Neolithic",
    "tech": "food.prepare",
    "workstation": "BLD-000087",
    "min_hours": 8.0,
    "labor_hours": 4.0,
    "max_workers": 2.0
  },
  "foodlane4_dry_chicken_manure": {
    "id": "foodlane4_dry_chicken_manure",
    "inputs": {
      "domestic_chicken_manure": 10.0
    },
    "outputs": {
      "dried_dung_fuel": 7.0
    },
    "loss_units": 3.0,
    "era": "Neolithic",
    "tech": "wood.drying",
    "workstation": "BLD-000132",
    "min_hours": 24.0,
    "labor_hours": 4.0,
    "max_workers": 2.0
  },
  "foodlane4_dry_duck_manure": {
    "id": "foodlane4_dry_duck_manure",
    "inputs": {
      "domestic_duck_manure": 10.0
    },
    "outputs": {
      "dried_dung_fuel": 7.0
    },
    "loss_units": 3.0,
    "era": "Neolithic",
    "tech": "wood.drying",
    "workstation": "BLD-000132",
    "min_hours": 24.0,
    "labor_hours": 4.0,
    "max_workers": 2.0
  },
  "foodlane4_dry_turkey_manure": {
    "id": "foodlane4_dry_turkey_manure",
    "inputs": {
      "domestic_turkey_manure": 10.0
    },
    "outputs": {
      "dried_dung_fuel": 7.0
    },
    "loss_units": 3.0,
    "era": "Neolithic",
    "tech": "wood.drying",
    "workstation": "BLD-000132",
    "min_hours": 24.0,
    "labor_hours": 4.0,
    "max_workers": 2.0
  },
  "foodlane4_dehydrate_carrot": {
    "id": "foodlane4_dehydrate_carrot",
    "inputs": {
      "carrot": 10.0,
      "dry_firewood": 2.0
    },
    "outputs": {
      "dried_carrot_ingredient": 6.0
    },
    "loss_units": 6.0,
    "era": "Neolithic",
    "tech": "food.preserve",
    "workstation": "BLD-000116",
    "min_hours": 12.0,
    "labor_hours": 4.0,
    "max_workers": 2.0
  },
  "foodlane4_dehydrate_cabbage": {
    "id": "foodlane4_dehydrate_cabbage",
    "inputs": {
      "cabbage": 10.0,
      "dry_firewood": 2.0
    },
    "outputs": {
      "dried_cabbage_ingredient": 6.0
    },
    "loss_units": 6.0,
    "era": "Neolithic",
    "tech": "food.preserve",
    "workstation": "BLD-000116",
    "min_hours": 12.0,
    "labor_hours": 4.0,
    "max_workers": 2.0
  },
  "foodlane4_dehydrate_onion": {
    "id": "foodlane4_dehydrate_onion",
    "inputs": {
      "onion": 10.0,
      "dry_firewood": 2.0
    },
    "outputs": {
      "dried_onion_ingredient": 6.0
    },
    "loss_units": 6.0,
    "era": "Neolithic",
    "tech": "food.preserve",
    "workstation": "BLD-000116",
    "min_hours": 12.0,
    "labor_hours": 4.0,
    "max_workers": 2.0
  },
  "foodlane4_jar_apple_juice": {
    "id": "foodlane4_jar_apple_juice",
    "inputs": {
      "wild_apple": 10.0,
      "civilian_stock_clay_water_jar": 1.0
    },
    "outputs": {
      "jarred_apple_juice": 6.0
    },
    "loss_units": 5.0,
    "era": "Neolithic",
    "tech": "food.refined",
    "workstation": "BLD-000120",
    "min_hours": 5.0,
    "labor_hours": 4.0,
    "max_workers": 2.0
  },
  "foodlane4_jar_pear_juice": {
    "id": "foodlane4_jar_pear_juice",
    "inputs": {
      "wild_pear": 10.0,
      "civilian_stock_clay_water_jar": 1.0
    },
    "outputs": {
      "jarred_pear_juice": 6.0
    },
    "loss_units": 5.0,
    "era": "Neolithic",
    "tech": "food.refined",
    "workstation": "BLD-000120",
    "min_hours": 5.0,
    "labor_hours": 4.0,
    "max_workers": 2.0
  },
  "foodlane4_compost_bagasse": {
    "id": "foodlane4_compost_bagasse",
    "inputs": {
      "sugarcane_bagasse": 4.0,
      "cattle_manure": 4.0,
      "river_freshwater": 2.0
    },
    "outputs": {
      "sugarcane_residue_compost": 8.0
    },
    "loss_units": 2.0,
    "era": "Neolithic",
    "tech": "food.ferment",
    "workstation": "BLD-000077",
    "min_hours": 72.0,
    "labor_hours": 4.0,
    "max_workers": 2.0
  },
  "foodlane5_select_bread_wheat": {
    "id": "foodlane5_select_bread_wheat",
    "inputs": {
      "bread_wheat": 10.0
    },
    "outputs": {
      "selected_planting_bread_wheat": 8.0
    },
    "loss_units": 2.0,
    "era": "Neolithic",
    "tech": "food.prepare",
    "workstation": "BLD-000042",
    "min_hours": 4.0,
    "labor_hours": 4.0,
    "max_workers": 2.0
  },
  "foodlane5_select_rice": {
    "id": "foodlane5_select_rice",
    "inputs": {
      "rice": 10.0
    },
    "outputs": {
      "selected_planting_rice": 8.0
    },
    "loss_units": 2.0,
    "era": "Neolithic",
    "tech": "food.prepare",
    "workstation": "BLD-000042",
    "min_hours": 4.0,
    "labor_hours": 4.0,
    "max_workers": 2.0
  },
  "foodlane5_select_maize": {
    "id": "foodlane5_select_maize",
    "inputs": {
      "maize": 10.0
    },
    "outputs": {
      "selected_planting_maize": 8.0
    },
    "loss_units": 2.0,
    "era": "Neolithic",
    "tech": "food.prepare",
    "workstation": "BLD-000042",
    "min_hours": 4.0,
    "labor_hours": 4.0,
    "max_workers": 2.0
  },
  "foodlane5_select_barley": {
    "id": "foodlane5_select_barley",
    "inputs": {
      "barley": 10.0
    },
    "outputs": {
      "selected_planting_barley": 8.0
    },
    "loss_units": 2.0,
    "era": "Neolithic",
    "tech": "food.prepare",
    "workstation": "BLD-000042",
    "min_hours": 4.0,
    "labor_hours": 4.0,
    "max_workers": 2.0
  },
  "foodlane5_select_millet": {
    "id": "foodlane5_select_millet",
    "inputs": {
      "millet": 10.0
    },
    "outputs": {
      "selected_planting_millet": 8.0
    },
    "loss_units": 2.0,
    "era": "Neolithic",
    "tech": "food.prepare",
    "workstation": "BLD-000042",
    "min_hours": 4.0,
    "labor_hours": 4.0,
    "max_workers": 2.0
  },
  "foodlane5_select_potato": {
    "id": "foodlane5_select_potato",
    "inputs": {
      "potato": 10.0
    },
    "outputs": {
      "selected_planting_potato": 8.0
    },
    "loss_units": 2.0,
    "era": "Neolithic",
    "tech": "food.prepare",
    "workstation": "BLD-000042",
    "min_hours": 4.0,
    "labor_hours": 4.0,
    "max_workers": 2.0
  },
  "foodlane5_select_cotton_seed": {
    "id": "foodlane5_select_cotton_seed",
    "inputs": {
      "cotton_seed": 10.0
    },
    "outputs": {
      "selected_planting_cotton_seed": 8.0
    },
    "loss_units": 2.0,
    "era": "Neolithic",
    "tech": "food.prepare",
    "workstation": "BLD-000042",
    "min_hours": 4.0,
    "labor_hours": 4.0,
    "max_workers": 2.0
  },
  "foodlane5_select_flax_seed": {
    "id": "foodlane5_select_flax_seed",
    "inputs": {
      "flax_seed": 10.0
    },
    "outputs": {
      "selected_planting_flax_seed": 8.0
    },
    "loss_units": 2.0,
    "era": "Neolithic",
    "tech": "food.prepare",
    "workstation": "BLD-000042",
    "min_hours": 4.0,
    "labor_hours": 4.0,
    "max_workers": 2.0
  },
  "butter_cow_milk": {
    "id": "butter_cow_milk",
    "inputs": {
      "cow_milk": 10.0
    },
    "outputs": {
      "butter": 3.0
    },
    "loss_units": 7.0,
    "era": "Neolithic",
    "tech": "food.dairy",
    "workstation": "BLD-000103",
    "min_hours": 8.0,
    "labor_hours": 4.0,
    "max_workers": 2.0
  },
  "butter_sheep_milk": {
    "id": "butter_sheep_milk",
    "inputs": {
      "sheep_milk": 10.0
    },
    "outputs": {
      "butter": 3.0
    },
    "loss_units": 7.0,
    "era": "Neolithic",
    "tech": "food.dairy",
    "workstation": "BLD-000103",
    "min_hours": 8.0,
    "labor_hours": 4.0,
    "max_workers": 2.0
  },
  "butter_goat_milk": {
    "id": "butter_goat_milk",
    "inputs": {
      "goat_milk": 10.0
    },
    "outputs": {
      "butter": 3.0
    },
    "loss_units": 7.0,
    "era": "Neolithic",
    "tech": "food.dairy",
    "workstation": "BLD-000103",
    "min_hours": 8.0,
    "labor_hours": 4.0,
    "max_workers": 2.0
  },
  "cheese_cow_milk": {
    "id": "cheese_cow_milk",
    "inputs": {
      "cow_milk": 10.0
    },
    "outputs": {
      "cheese": 4.0
    },
    "loss_units": 6.0,
    "era": "Neolithic",
    "tech": "food.dairy",
    "workstation": "BLD-000104",
    "min_hours": 8.0,
    "labor_hours": 4.0,
    "max_workers": 2.0
  },
  "cheese_sheep_milk": {
    "id": "cheese_sheep_milk",
    "inputs": {
      "sheep_milk": 10.0
    },
    "outputs": {
      "cheese": 4.0
    },
    "loss_units": 6.0,
    "era": "Neolithic",
    "tech": "food.dairy",
    "workstation": "BLD-000104",
    "min_hours": 8.0,
    "labor_hours": 4.0,
    "max_workers": 2.0
  },
  "cheese_goat_milk": {
    "id": "cheese_goat_milk",
    "inputs": {
      "goat_milk": 10.0
    },
    "outputs": {
      "cheese": 4.0
    },
    "loss_units": 6.0,
    "era": "Neolithic",
    "tech": "food.dairy",
    "workstation": "BLD-000104",
    "min_hours": 8.0,
    "labor_hours": 4.0,
    "max_workers": 2.0
  },
  "dry_atlantic_cod_meat": {
    "id": "dry_atlantic_cod_meat",
    "inputs": {
      "atlantic_cod_meat": 10.0
    },
    "outputs": {
      "dried_fish": 5.0
    },
    "loss_units": 5.0,
    "era": "Neolithic",
    "tech": "food.preserve",
    "workstation": "BLD-000064",
    "min_hours": 12.0,
    "labor_hours": 3.0,
    "max_workers": 2.0
  },
  "dry_atlantic_salmon_meat": {
    "id": "dry_atlantic_salmon_meat",
    "inputs": {
      "atlantic_salmon_meat": 10.0
    },
    "outputs": {
      "dried_fish": 5.0
    },
    "loss_units": 5.0,
    "era": "Neolithic",
    "tech": "food.preserve",
    "workstation": "BLD-000064",
    "min_hours": 12.0,
    "labor_hours": 3.0,
    "max_workers": 2.0
  },
  "dry_common_carp_meat": {
    "id": "dry_common_carp_meat",
    "inputs": {
      "common_carp_meat": 10.0
    },
    "outputs": {
      "dried_fish": 5.0
    },
    "loss_units": 5.0,
    "era": "Neolithic",
    "tech": "food.preserve",
    "workstation": "BLD-000064",
    "min_hours": 12.0,
    "labor_hours": 3.0,
    "max_workers": 2.0
  },
  "dry_rainbow_trout_meat": {
    "id": "dry_rainbow_trout_meat",
    "inputs": {
      "rainbow_trout_meat": 10.0
    },
    "outputs": {
      "dried_fish": 5.0
    },
    "loss_units": 5.0,
    "era": "Neolithic",
    "tech": "food.preserve",
    "workstation": "BLD-000064",
    "min_hours": 12.0,
    "labor_hours": 3.0,
    "max_workers": 2.0
  },
  "preserve_deer_meat": {
    "id": "preserve_deer_meat",
    "inputs": {
      "deer_meat": 10.0,
      "dry_firewood": 2.0
    },
    "outputs": {
      "smoked_meat": 6.0
    },
    "loss_units": 6.0,
    "era": "Neolithic",
    "tech": "food.preserve",
    "workstation": "BLD-000085",
    "min_hours": 12.0,
    "labor_hours": 5.0,
    "max_workers": 2.0
  },
  "foodlane_press_sugarcane_juice": {
    "id": "foodlane_press_sugarcane_juice",
    "inputs": {
      "sugarcane_stalk": 10.0
    },
    "outputs": {
      "cane_juice_raw": 5.0,
      "sugarcane_bagasse": 4.0
    },
    "loss_units": 1.0,
    "era": "Neolithic",
    "tech": "food.refined",
    "workstation": "BLD-000120",
    "min_hours": 3.0,
    "labor_hours": 4.0,
    "max_workers": 2.0
  },
  "foodlane_boil_jaggery": {
    "id": "foodlane_boil_jaggery",
    "inputs": {
      "cane_juice_raw": 10.0,
      "dry_firewood": 2.0
    },
    "outputs": {
      "jaggery_stock": 6.0
    },
    "loss_units": 6.0,
    "era": "Neolithic",
    "tech": "food.hearth",
    "workstation": "BLD-000120",
    "min_hours": 5.0,
    "labor_hours": 4.0,
    "max_workers": 2.0
  },
  "foodlane_vegetable_dumplings": {
    "id": "foodlane_vegetable_dumplings",
    "inputs": {
      "wheat_flour": 6.0,
      "cabbage": 3.0,
      "carrot": 2.0,
      "river_freshwater": 4.0,
      "dry_firewood": 2.0
    },
    "outputs": {
      "dish_vegetable_steamed_dumplings": 8.0
    },
    "loss_units": 9.0,
    "era": "Bronze Age",
    "tech": "food.hearth",
    "workstation": "BLD-000031",
    "min_hours": 4.0,
    "labor_hours": 5.0,
    "max_workers": 2.0
  },
  "foodlane_cooked_fish_sushi": {
    "id": "foodlane_cooked_fish_sushi",
    "inputs": {
      "rice": 6.0,
      "common_carp_meat": 3.0,
      "rice_vinegar": 1.0,
      "cucumber": 2.0,
      "river_freshwater": 3.0,
      "dry_firewood": 2.0
    },
    "outputs": {
      "dish_cooked_fish_sushi": 8.0
    },
    "loss_units": 9.0,
    "era": "Bronze Age",
    "tech": "food.hearth",
    "workstation": "BLD-000031",
    "min_hours": 4.0,
    "labor_hours": 5.0,
    "max_workers": 2.0
  },
  "foodlane_venison_kebab": {
    "id": "foodlane_venison_kebab",
    "inputs": {
      "deer_meat": 7.0,
      "onion": 2.0,
      "sunflower_oil": 1.0,
      "dry_firewood": 2.0
    },
    "outputs": {
      "dish_venison_kebab": 7.0
    },
    "loss_units": 5.0,
    "era": "Bronze Age",
    "tech": "food.hearth",
    "workstation": "BLD-000031",
    "min_hours": 3.0,
    "labor_hours": 4.0,
    "max_workers": 2.0
  },
  "foodlane_potato_crisps": {
    "id": "foodlane_potato_crisps",
    "inputs": {
      "potato": 10.0,
      "sunflower_oil": 2.0,
      "halite": 1.0,
      "dry_firewood": 2.0
    },
    "outputs": {
      "potato_crisps_stock": 7.0
    },
    "loss_units": 8.0,
    "era": "Industrial",
    "tech": "food.refined",
    "workstation": "BLD-000031",
    "min_hours": 4.0,
    "labor_hours": 4.0,
    "max_workers": 2.0
  },
  "foodlane_dry_tea_leaf": {
    "id": "foodlane_dry_tea_leaf",
    "inputs": {
      "tea_leaf": 10.0,
      "dry_firewood": 2.0
    },
    "outputs": {
      "tea_leaf_dried_stock": 5.0
    },
    "loss_units": 7.0,
    "era": "Industrial",
    "tech": "food.preserve",
    "workstation": "BLD-000116",
    "min_hours": 12.0,
    "labor_hours": 3.0,
    "max_workers": 2.0
  }
}
