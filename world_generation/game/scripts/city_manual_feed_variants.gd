extends RefCounted
## Exact species feed recipes and fixed paid specialist workplaces.
const ROWS:={
  "BLD-000057": [
    "Fodder Drying Rack",
    "Neolithic",
    10,
    8,
    "hall",
    "family_1_industry",
    "BLD-000075",
    "Dry forage preparation worker",
    [
      "foodlane3_mix_cattle_fodder",
      "foodlane3_mix_sheep_fodder",
      "foodlane3_mix_goat_fodder"
    ],
    "Manual dry straw and grain fodder preparation from actual seasonal harvest stock. Each recipe creates only its existing exact cattle, sheep or goat feed. Named workers and purchased mill research required; no free fodder, automatic feeding, storage, spoilage bonus or animal creation."
  ],
  "BLD-000561": [
    "Cattle Feed Preparation House",
    "Neolithic",
    10,
    8,
    "hall",
    "family_1_industry",
    "BLD-000075",
    "Cattle feed preparation worker",
    [
      "foodlane3_mix_cattle_fodder"
    ],
    "Manual measured feed preparation of actual owned crops at the unchanged researched site. Dedicated cattle fodder is accepted by only that managed species, after available grazing. No automatic feeding, animal spawn, direct health or growth bonus."
  ],
  "BLD-000562": [
    "Sheep Feed Preparation House",
    "Neolithic",
    10,
    8,
    "hall",
    "family_1_industry",
    "BLD-000075",
    "Sheep feed preparation worker",
    [
      "foodlane3_mix_sheep_fodder"
    ],
    "Manual measured feed preparation of actual owned crops at the unchanged researched site. Dedicated sheep fodder is accepted by only that managed species, after available grazing. No automatic feeding, animal spawn, direct health or growth bonus."
  ],
  "BLD-000563": [
    "Goat Feed Preparation House",
    "Neolithic",
    10,
    8,
    "hall",
    "family_1_industry",
    "BLD-000075",
    "Goat feed preparation worker",
    [
      "foodlane3_mix_goat_fodder"
    ],
    "Manual measured feed preparation of actual owned crops at the unchanged researched site. Dedicated goat fodder is accepted by only that managed species, after available grazing. No automatic feeding, animal spawn, direct health or growth bonus."
  ],
  "BLD-000564": [
    "Pig Feed Preparation House",
    "Neolithic",
    10,
    8,
    "hall",
    "family_1_industry",
    "BLD-000075",
    "Pig feed preparation worker",
    [
      "foodlane3_mix_pig_fodder"
    ],
    "Manual measured feed preparation of actual owned crops at the unchanged researched site. Dedicated pig fodder is accepted by only that managed species, after available grazing. No automatic feeding, animal spawn, direct health or growth bonus."
  ],
  "BLD-000565": [
    "Chicken Feed Preparation House",
    "Neolithic",
    10,
    8,
    "hall",
    "family_1_industry",
    "BLD-000075",
    "Chicken feed preparation worker",
    [
      "foodlane3_mix_chicken_fodder"
    ],
    "Manual measured feed preparation of actual owned crops at the unchanged researched site. Dedicated chicken fodder is accepted by only that managed species, after available grazing. No automatic feeding, animal spawn, direct health or growth bonus."
  ],
  "BLD-000566": [
    "Duck Feed Preparation House",
    "Neolithic",
    10,
    8,
    "hall",
    "family_1_industry",
    "BLD-000075",
    "Duck feed preparation worker",
    [
      "foodlane3_mix_duck_fodder"
    ],
    "Manual measured feed preparation of actual owned crops at the unchanged researched site. Dedicated duck fodder is accepted by only that managed species, after available grazing. No automatic feeding, animal spawn, direct health or growth bonus."
  ],
  "BLD-000567": [
    "Horse Feed Preparation House",
    "Neolithic",
    10,
    8,
    "hall",
    "family_1_industry",
    "BLD-000075",
    "Horse feed preparation worker",
    [
      "foodlane3_mix_horse_fodder"
    ],
    "Manual measured feed preparation of actual owned crops at the unchanged researched site. Dedicated horse fodder is accepted by only that managed species, after available grazing. No automatic feeding, animal spawn, direct health or growth bonus."
  ],
  "BLD-000570": [
    "Buffalo Feed Preparation House",
    "Neolithic",
    10,
    8,
    "hall",
    "family_1_industry",
    "BLD-000075",
    "Water Buffalo feed preparation worker",
    [
      "foodlane3_mix_water_buffalo_fodder"
    ],
    "Manual measured feed preparation of actual owned crops at the unchanged researched site. Dedicated water buffalo fodder is accepted by only that managed species, after available grazing. No automatic feeding, animal spawn, direct health or growth bonus."
  ]
}
const SPECS:={
  "foodlane3_mix_cattle_fodder": {
    "id": "foodlane3_mix_cattle_fodder",
    "inputs": {
      "barley": 6.0,
      "bread_wheat_straw": 4.0
    },
    "outputs": {
      "prepared_cattle_fodder": 8.0
    },
    "loss_units": 2.0,
    "era": "Neolithic",
    "tech": "food.mill",
    "workstation": "BLD-000075",
    "min_hours": 4.0,
    "labor_hours": 4.0,
    "max_workers": 2.0
  },
  "foodlane3_mix_sheep_fodder": {
    "id": "foodlane3_mix_sheep_fodder",
    "inputs": {
      "oats": 6.0,
      "bread_wheat_straw": 4.0
    },
    "outputs": {
      "prepared_sheep_fodder": 8.0
    },
    "loss_units": 2.0,
    "era": "Neolithic",
    "tech": "food.mill",
    "workstation": "BLD-000075",
    "min_hours": 4.0,
    "labor_hours": 4.0,
    "max_workers": 2.0
  },
  "foodlane3_mix_goat_fodder": {
    "id": "foodlane3_mix_goat_fodder",
    "inputs": {
      "millet": 6.0,
      "bread_wheat_straw": 4.0
    },
    "outputs": {
      "prepared_goat_fodder": 8.0
    },
    "loss_units": 2.0,
    "era": "Neolithic",
    "tech": "food.mill",
    "workstation": "BLD-000075",
    "min_hours": 4.0,
    "labor_hours": 4.0,
    "max_workers": 2.0
  },
  "foodlane3_mix_pig_fodder": {
    "id": "foodlane3_mix_pig_fodder",
    "inputs": {
      "barley": 5.0,
      "potato": 5.0
    },
    "outputs": {
      "prepared_pig_fodder": 8.0
    },
    "loss_units": 2.0,
    "era": "Neolithic",
    "tech": "food.mill",
    "workstation": "BLD-000075",
    "min_hours": 4.0,
    "labor_hours": 4.0,
    "max_workers": 2.0
  },
  "foodlane3_mix_chicken_fodder": {
    "id": "foodlane3_mix_chicken_fodder",
    "inputs": {
      "maize": 6.0,
      "millet": 4.0
    },
    "outputs": {
      "prepared_chicken_fodder": 8.0
    },
    "loss_units": 2.0,
    "era": "Neolithic",
    "tech": "food.mill",
    "workstation": "BLD-000075",
    "min_hours": 4.0,
    "labor_hours": 4.0,
    "max_workers": 2.0
  },
  "foodlane3_mix_duck_fodder": {
    "id": "foodlane3_mix_duck_fodder",
    "inputs": {
      "maize": 6.0,
      "pea": 4.0
    },
    "outputs": {
      "prepared_duck_fodder": 8.0
    },
    "loss_units": 2.0,
    "era": "Neolithic",
    "tech": "food.mill",
    "workstation": "BLD-000075",
    "min_hours": 4.0,
    "labor_hours": 4.0,
    "max_workers": 2.0
  },
  "foodlane3_mix_horse_fodder": {
    "id": "foodlane3_mix_horse_fodder",
    "inputs": {
      "oats": 6.0,
      "barley": 4.0
    },
    "outputs": {
      "prepared_horse_fodder": 8.0
    },
    "loss_units": 2.0,
    "era": "Neolithic",
    "tech": "food.mill",
    "workstation": "BLD-000075",
    "min_hours": 4.0,
    "labor_hours": 4.0,
    "max_workers": 2.0
  },
  "foodlane3_mix_water_buffalo_fodder": {
    "id": "foodlane3_mix_water_buffalo_fodder",
    "inputs": {
      "barley": 6.0,
      "bread_wheat_straw": 4.0
    },
    "outputs": {
      "prepared_water_buffalo_fodder": 8.0
    },
    "loss_units": 2.0,
    "era": "Neolithic",
    "tech": "food.mill",
    "workstation": "BLD-000075",
    "min_hours": 4.0,
    "labor_hours": 4.0,
    "max_workers": 2.0
  }
}
