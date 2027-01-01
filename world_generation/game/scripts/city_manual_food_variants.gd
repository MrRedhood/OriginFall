extends RefCounted
## Exact paid food production variants, not generic support benches.
const ROWS:={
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
