extends RefCounted
## Exact second food processing roles and immutable primary recipe specs.
const ROWS:={
  "BLD-000302": [
    "Barley Cleaning Mill",
    "Neolithic",
    10,
    8,
    "hall",
    "family_1_industry",
    "BLD-000075",
    "Barley cleaner",
    [
      "foodlane2_clean_barley"
    ],
    "Manual sorting and cleaning of the exact owned barley harvest. Finite cleaned stock used by the kitchen and later packaging works. No automatic harvesting, seed grant, mechanical mill or flour output."
  ],
  "BLD-000306": [
    "Maize Cleaning Mill",
    "Neolithic",
    10,
    8,
    "hall",
    "family_1_industry",
    "BLD-000075",
    "Maize cleaner",
    [
      "foodlane2_clean_maize"
    ],
    "Manual sorting and cleaning of the exact owned maize harvest. Finite cleaned stock used by the kitchen and later packaging works. No automatic harvesting, seed grant, mechanical mill or flour output."
  ],
  "BLD-000307": [
    "Millet Cleaning Mill",
    "Neolithic",
    10,
    8,
    "hall",
    "family_1_industry",
    "BLD-000075",
    "Millet cleaner",
    [
      "foodlane2_clean_millet"
    ],
    "Manual sorting and cleaning of the exact owned millet harvest. Finite cleaned stock used by the kitchen and later packaging works. No automatic harvesting, seed grant, mechanical mill or flour output."
  ],
  "BLD-000309": [
    "Buckwheat Cleaning Mill",
    "Neolithic",
    10,
    8,
    "hall",
    "family_1_energy",
    "BLD-000075",
    "Buckwheat cleaner",
    [
      "foodlane2_clean_buckwheat"
    ],
    "Manual sorting and cleaning of the exact owned buckwheat harvest. Finite cleaned stock used by the kitchen and later packaging works. No automatic harvesting, seed grant, mechanical mill or flour output."
  ],
  "BLD-000310": [
    "Cassava Cleaning Mill",
    "Neolithic",
    10,
    8,
    "hall",
    "family_1_industry",
    "BLD-000075",
    "Cassava cleaner",
    [
      "foodlane2_clean_cassava"
    ],
    "Manual sorting and cleaning of the exact owned cassava harvest. Finite cleaned stock used by the kitchen and later packaging works. No automatic harvesting, seed grant, mechanical mill or flour output."
  ],
  "BLD-000324": [
    "Oat Fermentation House",
    "Neolithic",
    10,
    8,
    "hall",
    "family_1_food",
    "BLD-000077",
    "Oat fermentation worker",
    [
      "foodlane2_ferment_oat"
    ],
    "Manual named-worker oat fermentation in an elapsed batch. Own the grain/flour and water first; the resulting ingredient requires a further cooking recipe. No automatic meals, powered fermenter or indefinite storage."
  ],
  "BLD-000326": [
    "Maize Fermentation House",
    "Neolithic",
    10,
    8,
    "hall",
    "family_1_food",
    "BLD-000077",
    "Maize fermentation worker",
    [
      "foodlane2_ferment_maize"
    ],
    "Manual named-worker maize fermentation in an elapsed batch. Own the grain/flour and water first; the resulting ingredient requires a further cooking recipe. No automatic meals, powered fermenter or indefinite storage."
  ],
  "BLD-000327": [
    "Millet Fermentation House",
    "Neolithic",
    10,
    8,
    "hall",
    "family_1_food",
    "BLD-000077",
    "Millet fermentation worker",
    [
      "foodlane2_ferment_millet"
    ],
    "Manual named-worker millet fermentation in an elapsed batch. Own the grain/flour and water first; the resulting ingredient requires a further cooking recipe. No automatic meals, powered fermenter or indefinite storage."
  ],
  "BLD-000328": [
    "Sorghum Fermentation House",
    "Neolithic",
    10,
    8,
    "hall",
    "family_1_food",
    "BLD-000077",
    "Sorghum fermentation worker",
    [
      "foodlane2_ferment_sorghum"
    ],
    "Manual named-worker sorghum fermentation in an elapsed batch. Own the grain/flour and water first; the resulting ingredient requires a further cooking recipe. No automatic meals, powered fermenter or indefinite storage."
  ],
  "BLD-000329": [
    "Buckwheat Fermentation House",
    "Neolithic",
    10,
    8,
    "hall",
    "family_1_food",
    "BLD-000077",
    "Buckwheat fermentation worker",
    [
      "foodlane2_ferment_buckwheat"
    ],
    "Manual named-worker buckwheat fermentation in an elapsed batch. Own the grain/flour and water first; the resulting ingredient requires a further cooking recipe. No automatic meals, powered fermenter or indefinite storage."
  ],
  "BLD-000342": [
    "Barley Food Packaging Works",
    "Industrial",
    10,
    8,
    "hall",
    "family_7_food",
    "PBL-000033",
    "Barley food packing worker",
    [
      "foodlane2_pack_barley"
    ],
    "Manual packing of owned barley into owned woven basket stock, consumed by the exact batch. Packed stocks are kitchen ingredients, not finished meals. No powered packaging, refrigeration, automatic logistics or storage extension."
  ],
  "BLD-000343": [
    "Rye Food Packaging Works",
    "Industrial",
    10,
    8,
    "hall",
    "family_7_food",
    "PBL-000033",
    "Rye food packing worker",
    [
      "foodlane2_pack_rye"
    ],
    "Manual packing of owned rye into owned woven basket stock, consumed by the exact batch. Packed stocks are kitchen ingredients, not finished meals. No powered packaging, refrigeration, automatic logistics or storage extension."
  ],
  "BLD-000344": [
    "Oat Food Packaging Works",
    "Industrial",
    10,
    8,
    "hall",
    "family_7_food",
    "PBL-000033",
    "Oat food packing worker",
    [
      "foodlane2_pack_oat"
    ],
    "Manual packing of owned oat into owned woven basket stock, consumed by the exact batch. Packed stocks are kitchen ingredients, not finished meals. No powered packaging, refrigeration, automatic logistics or storage extension."
  ],
  "BLD-000345": [
    "Rice Food Packaging Works",
    "Industrial",
    10,
    8,
    "hall",
    "family_7_food",
    "PBL-000033",
    "Rice food packing worker",
    [
      "foodlane2_pack_rice"
    ],
    "Manual packing of owned rice into owned woven basket stock, consumed by the exact batch. Packed stocks are kitchen ingredients, not finished meals. No powered packaging, refrigeration, automatic logistics or storage extension."
  ],
  "BLD-000346": [
    "Maize Food Packaging Works",
    "Industrial",
    10,
    8,
    "hall",
    "family_7_food",
    "PBL-000033",
    "Maize food packing worker",
    [
      "foodlane2_pack_maize"
    ],
    "Manual packing of owned maize into owned woven basket stock, consumed by the exact batch. Packed stocks are kitchen ingredients, not finished meals. No powered packaging, refrigeration, automatic logistics or storage extension."
  ],
  "BLD-000347": [
    "Millet Food Packaging Works",
    "Industrial",
    10,
    8,
    "hall",
    "family_7_food",
    "PBL-000033",
    "Millet food packing worker",
    [
      "foodlane2_pack_millet"
    ],
    "Manual packing of owned millet into owned woven basket stock, consumed by the exact batch. Packed stocks are kitchen ingredients, not finished meals. No powered packaging, refrigeration, automatic logistics or storage extension."
  ],
  "BLD-000348": [
    "Sorghum Food Packaging Works",
    "Industrial",
    10,
    8,
    "hall",
    "family_7_food",
    "PBL-000033",
    "Sorghum food packing worker",
    [
      "foodlane2_pack_sorghum"
    ],
    "Manual packing of owned sorghum into owned woven basket stock, consumed by the exact batch. Packed stocks are kitchen ingredients, not finished meals. No powered packaging, refrigeration, automatic logistics or storage extension."
  ],
  "BLD-000349": [
    "Buckwheat Food Packaging Works",
    "Industrial",
    10,
    8,
    "hall",
    "family_7_food",
    "PBL-000033",
    "Buckwheat food packing worker",
    [
      "foodlane2_pack_buckwheat"
    ],
    "Manual packing of owned buckwheat into owned woven basket stock, consumed by the exact batch. Packed stocks are kitchen ingredients, not finished meals. No powered packaging, refrigeration, automatic logistics or storage extension."
  ],
  "BLD-000350": [
    "Cassava Food Packaging Works",
    "Industrial",
    10,
    8,
    "hall",
    "family_7_food",
    "PBL-000033",
    "Cassava food packing worker",
    [
      "foodlane2_pack_cassava"
    ],
    "Manual packing of owned cassava into owned woven basket stock, consumed by the exact batch. Packed stocks are kitchen ingredients, not finished meals. No powered packaging, refrigeration, automatic logistics or storage extension."
  ]
}
const SPECS:={
  "foodlane2_clean_barley": {
    "id": "foodlane2_clean_barley",
    "inputs": {
      "barley": 10.0
    },
    "outputs": {
      "cleaned_barley_grain": 8.0
    },
    "loss_units": 2.0,
    "era": "Neolithic",
    "tech": "food.mill",
    "workstation": "BLD-000075",
    "min_hours": 4.0,
    "labor_hours": 4.0,
    "max_workers": 2.0
  },
  "foodlane2_clean_maize": {
    "id": "foodlane2_clean_maize",
    "inputs": {
      "maize": 10.0
    },
    "outputs": {
      "cleaned_maize_grain": 8.0
    },
    "loss_units": 2.0,
    "era": "Neolithic",
    "tech": "food.mill",
    "workstation": "BLD-000075",
    "min_hours": 4.0,
    "labor_hours": 4.0,
    "max_workers": 2.0
  },
  "foodlane2_clean_millet": {
    "id": "foodlane2_clean_millet",
    "inputs": {
      "millet": 10.0
    },
    "outputs": {
      "cleaned_millet_grain": 8.0
    },
    "loss_units": 2.0,
    "era": "Neolithic",
    "tech": "food.mill",
    "workstation": "BLD-000075",
    "min_hours": 4.0,
    "labor_hours": 4.0,
    "max_workers": 2.0
  },
  "foodlane2_clean_buckwheat": {
    "id": "foodlane2_clean_buckwheat",
    "inputs": {
      "buckwheat_seed": 10.0
    },
    "outputs": {
      "cleaned_buckwheat_grain": 8.0
    },
    "loss_units": 2.0,
    "era": "Neolithic",
    "tech": "food.mill",
    "workstation": "BLD-000075",
    "min_hours": 4.0,
    "labor_hours": 4.0,
    "max_workers": 2.0
  },
  "foodlane2_clean_cassava": {
    "id": "foodlane2_clean_cassava",
    "inputs": {
      "cassava_root": 10.0
    },
    "outputs": {
      "cleaned_cassava_root": 8.0,
      "cassava_peel": 1.0
    },
    "loss_units": 1.0,
    "era": "Neolithic",
    "tech": "food.mill",
    "workstation": "BLD-000075",
    "min_hours": 4.0,
    "labor_hours": 4.0,
    "max_workers": 2.0
  },
  "foodlane2_ferment_oat": {
    "id": "foodlane2_ferment_oat",
    "inputs": {
      "oats": 8.0,
      "river_freshwater": 3.0
    },
    "outputs": {
      "fermented_oat_slurry": 8.0
    },
    "loss_units": 3.0,
    "era": "Neolithic",
    "tech": "food.ferment",
    "workstation": "BLD-000077",
    "min_hours": 24.0,
    "labor_hours": 4.0,
    "max_workers": 2.0
  },
  "foodlane2_ferment_maize": {
    "id": "foodlane2_ferment_maize",
    "inputs": {
      "maize": 8.0,
      "river_freshwater": 3.0
    },
    "outputs": {
      "fermented_maize_dough": 8.0
    },
    "loss_units": 3.0,
    "era": "Neolithic",
    "tech": "food.ferment",
    "workstation": "BLD-000077",
    "min_hours": 24.0,
    "labor_hours": 4.0,
    "max_workers": 2.0
  },
  "foodlane2_ferment_millet": {
    "id": "foodlane2_ferment_millet",
    "inputs": {
      "millet": 8.0,
      "river_freshwater": 3.0
    },
    "outputs": {
      "fermented_millet_grain": 8.0
    },
    "loss_units": 3.0,
    "era": "Neolithic",
    "tech": "food.ferment",
    "workstation": "BLD-000077",
    "min_hours": 24.0,
    "labor_hours": 4.0,
    "max_workers": 2.0
  },
  "foodlane2_ferment_sorghum": {
    "id": "foodlane2_ferment_sorghum",
    "inputs": {
      "sorghum_grain": 8.0,
      "river_freshwater": 3.0
    },
    "outputs": {
      "fermented_sorghum_slurry": 8.0
    },
    "loss_units": 3.0,
    "era": "Neolithic",
    "tech": "food.ferment",
    "workstation": "BLD-000077",
    "min_hours": 24.0,
    "labor_hours": 4.0,
    "max_workers": 2.0
  },
  "foodlane2_ferment_buckwheat": {
    "id": "foodlane2_ferment_buckwheat",
    "inputs": {
      "buckwheat_flour": 8.0,
      "river_freshwater": 3.0
    },
    "outputs": {
      "fermented_buckwheat_batter": 8.0
    },
    "loss_units": 3.0,
    "era": "Bronze Age",
    "tech": "food.ferment",
    "workstation": "BLD-000077",
    "min_hours": 24.0,
    "labor_hours": 4.0,
    "max_workers": 2.0
  },
  "foodlane2_pack_barley": {
    "id": "foodlane2_pack_barley",
    "inputs": {
      "cleaned_barley_grain": 6.0,
      "civilian_stock_woven_food_basket": 1.0
    },
    "outputs": {
      "basket_packed_barley": 6.0
    },
    "loss_units": 1.0,
    "era": "Industrial",
    "tech": "food.refined",
    "workstation": "PBL-000033",
    "min_hours": 3.0,
    "labor_hours": 4.0,
    "max_workers": 2.0
  },
  "foodlane2_pack_rye": {
    "id": "foodlane2_pack_rye",
    "inputs": {
      "rye_grain": 6.0,
      "civilian_stock_woven_food_basket": 1.0
    },
    "outputs": {
      "basket_packed_rye": 6.0
    },
    "loss_units": 1.0,
    "era": "Industrial",
    "tech": "food.refined",
    "workstation": "PBL-000033",
    "min_hours": 3.0,
    "labor_hours": 4.0,
    "max_workers": 2.0
  },
  "foodlane2_pack_oat": {
    "id": "foodlane2_pack_oat",
    "inputs": {
      "oat_grain": 6.0,
      "civilian_stock_woven_food_basket": 1.0
    },
    "outputs": {
      "basket_packed_oat": 6.0
    },
    "loss_units": 1.0,
    "era": "Industrial",
    "tech": "food.refined",
    "workstation": "PBL-000033",
    "min_hours": 3.0,
    "labor_hours": 4.0,
    "max_workers": 2.0
  },
  "foodlane2_pack_rice": {
    "id": "foodlane2_pack_rice",
    "inputs": {
      "rice": 6.0,
      "civilian_stock_woven_food_basket": 1.0
    },
    "outputs": {
      "basket_packed_rice": 6.0
    },
    "loss_units": 1.0,
    "era": "Industrial",
    "tech": "food.refined",
    "workstation": "PBL-000033",
    "min_hours": 3.0,
    "labor_hours": 4.0,
    "max_workers": 2.0
  },
  "foodlane2_pack_maize": {
    "id": "foodlane2_pack_maize",
    "inputs": {
      "cleaned_maize_grain": 6.0,
      "civilian_stock_woven_food_basket": 1.0
    },
    "outputs": {
      "basket_packed_maize": 6.0
    },
    "loss_units": 1.0,
    "era": "Industrial",
    "tech": "food.refined",
    "workstation": "PBL-000033",
    "min_hours": 3.0,
    "labor_hours": 4.0,
    "max_workers": 2.0
  },
  "foodlane2_pack_millet": {
    "id": "foodlane2_pack_millet",
    "inputs": {
      "cleaned_millet_grain": 6.0,
      "civilian_stock_woven_food_basket": 1.0
    },
    "outputs": {
      "basket_packed_millet": 6.0
    },
    "loss_units": 1.0,
    "era": "Industrial",
    "tech": "food.refined",
    "workstation": "PBL-000033",
    "min_hours": 3.0,
    "labor_hours": 4.0,
    "max_workers": 2.0
  },
  "foodlane2_pack_sorghum": {
    "id": "foodlane2_pack_sorghum",
    "inputs": {
      "sorghum_grain": 6.0,
      "civilian_stock_woven_food_basket": 1.0
    },
    "outputs": {
      "basket_packed_sorghum": 6.0
    },
    "loss_units": 1.0,
    "era": "Industrial",
    "tech": "food.refined",
    "workstation": "PBL-000033",
    "min_hours": 3.0,
    "labor_hours": 4.0,
    "max_workers": 2.0
  },
  "foodlane2_pack_buckwheat": {
    "id": "foodlane2_pack_buckwheat",
    "inputs": {
      "cleaned_buckwheat_grain": 6.0,
      "civilian_stock_woven_food_basket": 1.0
    },
    "outputs": {
      "basket_packed_buckwheat": 6.0
    },
    "loss_units": 1.0,
    "era": "Industrial",
    "tech": "food.refined",
    "workstation": "PBL-000033",
    "min_hours": 3.0,
    "labor_hours": 4.0,
    "max_workers": 2.0
  },
  "foodlane2_pack_cassava": {
    "id": "foodlane2_pack_cassava",
    "inputs": {
      "cleaned_cassava_root": 6.0,
      "civilian_stock_woven_food_basket": 1.0
    },
    "outputs": {
      "basket_packed_cassava": 6.0
    },
    "loss_units": 1.0,
    "era": "Industrial",
    "tech": "food.refined",
    "workstation": "PBL-000033",
    "min_hours": 3.0,
    "labor_hours": 4.0,
    "max_workers": 2.0
  }
}
