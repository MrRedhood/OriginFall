extends RefCounted
## Exact historical early manual meat, hide and fur roles. Existing shells, costs
## and visuals remain immutable; new receipts use the shared production owner.
const ROWS:={
  "BLD-000081": [
    "Primitive Butcher’s Shelter",
    "Stone Age",
    10,
    8,
    "hall",
    "family_1_food",
    "BLD-000031",
    "Butcher",
    [
      "foodlane4_trim_deer",
      "foodlane4_trim_boar",
      "foodlane4_trim_rabbit"
    ],
    "At this paid butcher shelter, named workers trim actual owned deer, wild boar or rabbit meat into corresponding trimmed food ingredients. Existing hunting and carcass owners remain separate; no live slaughter, free meat, bone collection or curing effect."
  ],
  "BLD-000086": [
    "Meat Drying Racks",
    "Stone Age",
    10,
    8,
    "hall",
    "family_1_food",
    "BLD-000085",
    "Meat drying worker",
    [
      "foodlane4_smoke_trimmed_deer",
      "foodlane4_smoke_trimmed_boar",
      "foodlane4_smoke_trimmed_rabbit"
    ],
    "Actually smoke-dry the corresponding owned trimmed deer, boar or rabbit meat and finite dry firewood to produce smoked meat at the paid rack, with named workers and elapsed time. No automatic drying, raw-stock cure, free fuel or refrigeration."
  ],
  "BLD-000091": [
    "Hide Scraping Shelter",
    "Stone Age",
    10,
    8,
    "hall",
    "family_3_industry",
    "BLD-000095",
    "Hide scraping worker",
    [
      "prepare_civilian_stock_rawhide_strip_bundle"
    ],
    "Named workers prepare an exact rawhide strip bundle from owned deer hide under the existing paid Bronze Age leatherwork method. No tanning, clothed citizen, salt curing or automatic hide acquisition."
  ],
  "BLD-000092": [
    "Hide Curing Shed",
    "Neolithic",
    5,
    4,
    "stall",
    "family_1_industry",
    "BLD-000092",
    "Hide curing worker",
    [
      "early_cure_deer_hide"
    ],
    "Paid manual salt-curing of owned deer hide and halite into distinct cured hide stock. Requires exact named labor and elapsed time; the cured stock is used by the Primitive Tannery. No free hide, salt or stock-decay simulation."
  ],
  "BLD-000093": [
    "Primitive Tannery",
    "Neolithic",
    10,
    8,
    "hall",
    "family_1_industry",
    "BLD-000093",
    "Leather tanning worker",
    [
      "early_tan_cured_deer_hide"
    ],
    "Paid manual tanning of specifically cured deer hide using owned oak bark and river freshwater into finite tanned leather inventory. Requires named labor and time. Abstract game-stock process only; no industrial water/cooling, wastewater treatment, or automatic clothing."
  ],
  "BLD-000096": [
    "Fur-Processing Hut",
    "Stone Age",
    5,
    4,
    "stall",
    "family_3_industry",
    "BLD-000096",
    "Fur garment worker",
    [
      "early_craft_rabbit_pelt_cloak"
    ],
    "Paid manual rabbit pelt garment preparation with owned rabbit pelts and rawhide cord, exact Bronze Age knowledge and named work. Produces an actual winter cloak inventory item; optional Needs distribution may issue it to a cold adult for a finite 365-game-day service interval. No free garment, child fitting or permanent warmth."
  ]
}
const SPECS:={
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
  "foodlane4_smoke_trimmed_deer": {
    "id": "foodlane4_smoke_trimmed_deer",
    "inputs": {
      "trimmed_deer_meat": 8.0,
      "dry_firewood": 2.0
    },
    "outputs": {
      "smoked_meat": 6.0
    },
    "loss_units": 4.0,
    "era": "Neolithic",
    "tech": "food.preserve",
    "workstation": "BLD-000085",
    "min_hours": 12.0,
    "labor_hours": 4.0,
    "max_workers": 2.0
  },
  "foodlane4_smoke_trimmed_boar": {
    "id": "foodlane4_smoke_trimmed_boar",
    "inputs": {
      "trimmed_boar_meat": 8.0,
      "dry_firewood": 2.0
    },
    "outputs": {
      "smoked_meat": 6.0
    },
    "loss_units": 4.0,
    "era": "Neolithic",
    "tech": "food.preserve",
    "workstation": "BLD-000085",
    "min_hours": 12.0,
    "labor_hours": 4.0,
    "max_workers": 2.0
  },
  "foodlane4_smoke_trimmed_rabbit": {
    "id": "foodlane4_smoke_trimmed_rabbit",
    "inputs": {
      "trimmed_rabbit_meat": 8.0,
      "dry_firewood": 2.0
    },
    "outputs": {
      "smoked_meat": 6.0
    },
    "loss_units": 4.0,
    "era": "Neolithic",
    "tech": "food.preserve",
    "workstation": "BLD-000085",
    "min_hours": 12.0,
    "labor_hours": 4.0,
    "max_workers": 2.0
  },
  "prepare_civilian_stock_rawhide_strip_bundle": {
    "id": "prepare_civilian_stock_rawhide_strip_bundle",
    "inputs": {
      "deer_hide": 5.0
    },
    "outputs": {
      "civilian_stock_rawhide_strip_bundle": 1.0
    },
    "loss_units": 4.0,
    "era": "Bronze Age",
    "tech": "fiber.leather",
    "workstation": "BLD-000095",
    "min_hours": 4.0,
    "labor_hours": 3.0,
    "max_workers": 2.0
  },
  "early_cure_deer_hide": {
    "id": "early_cure_deer_hide",
    "inputs": {
      "deer_hide": 6.0,
      "halite": 2.0
    },
    "outputs": {
      "cured_deer_hide_stock": 5.0
    },
    "loss_units": 3.0,
    "era": "Neolithic",
    "tech": "fiber.leather",
    "workstation": "BLD-000092",
    "min_hours": 24.0,
    "labor_hours": 4.0,
    "max_workers": 2.0
  },
  "early_tan_cured_deer_hide": {
    "id": "early_tan_cured_deer_hide",
    "inputs": {
      "cured_deer_hide_stock": 5.0,
      "oak_bark": 2.0,
      "river_freshwater": 3.0
    },
    "outputs": {
      "tanned_leather": 4.0
    },
    "loss_units": 6.0,
    "era": "Neolithic",
    "tech": "fiber.leather",
    "workstation": "BLD-000093",
    "min_hours": 48.0,
    "labor_hours": 8.0,
    "max_workers": 2.0
  },
  "early_craft_rabbit_pelt_cloak": {
    "id": "early_craft_rabbit_pelt_cloak",
    "inputs": {
      "rabbit_pelt": 4.0,
      "rawhide_cord": 2.0
    },
    "outputs": {
      "apparel_scraped_fur_winter_cloak": 1.0
    },
    "loss_units": 5.0,
    "era": "Bronze Age",
    "tech": "fiber.leather",
    "workstation": "BLD-000096",
    "min_hours": 24.0,
    "labor_hours": 8.0,
    "max_workers": 2.0
  }
}
## Previously inert Stone Age shells require a positive historical research
## entitlement before they become operating sites. No retroactive free job.
const NEW_GATES:={"BLD-000081":["family_1_food","Neolithic Food",1,5],"BLD-000086":["family_1_food","Neolithic Food",1,5],"BLD-000091":["family_3_industry","Bronze Age Industry",3,9],"BLD-000096":["family_3_industry","Bronze Age Industry",3,9]}
