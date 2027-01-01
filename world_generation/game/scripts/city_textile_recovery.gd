extends RefCounted
## Exact new recovery contracts. No virgin-material cycle or equipment simulation.
const ROWS:={
  "PBL-000038": [
    "Textile and leather recycling depot",
    "Modern",
    16,
    13,
    "compound",
    "family_8_industry",
    "PBL-000038",
    "Textile recovery craftsman",
    [
      "reclaim_owned_cotton_tunics",
      "reclaim_owned_linen_loincloths",
      "craft_reclaimed_patch_foot_wrap"
    ],
    "Manual recovery of usable patches from owned cotton tunics and woven loincloths, then exact reclaimed patch foot-wrap crafting. Finite paid stock and named workers; no virgin cotton/flax recovery, leather recycling, heat/safety/equipping effects or automatic stock."
  ]
}
const SPECS:={
  "reclaim_owned_cotton_tunics": {
    "id": "reclaim_owned_cotton_tunics",
    "name": "Recover textile patches from owned cotton tunics",
    "inputs": {
      "apparel_cotton_tunic": 3.0
    },
    "outputs": {
      "reclaimed_textile_patch": 2.0
    },
    "loss_units": 1.0,
    "era": "Modern",
    "tech": "fiber.reclaim_textile",
    "workstation": "PBL-000038",
    "min_hours": 6.0,
    "labor_hours": 5.0,
    "max_workers": 2.0
  },
  "reclaim_owned_linen_loincloths": {
    "id": "reclaim_owned_linen_loincloths",
    "name": "Recover textile patches from owned woven loincloths",
    "inputs": {
      "apparel_early_woven_loincloth": 3.0
    },
    "outputs": {
      "reclaimed_textile_patch": 2.0
    },
    "loss_units": 1.0,
    "era": "Modern",
    "tech": "fiber.reclaim_textile",
    "workstation": "PBL-000038",
    "min_hours": 6.0,
    "labor_hours": 5.0,
    "max_workers": 2.0
  },
  "craft_reclaimed_patch_foot_wrap": {
    "id": "craft_reclaimed_patch_foot_wrap",
    "name": "Craft reclaimed patch foot-wrap",
    "inputs": {
      "reclaimed_textile_patch": 2.0,
      "hemp_rope": 1.0
    },
    "outputs": {
      "reclaimed_patch_foot_wrap": 1.0
    },
    "loss_units": 2.0,
    "era": "Modern",
    "tech": "fiber.reclaim_textile",
    "workstation": "PBL-000038",
    "min_hours": 6.0,
    "labor_hours": 5.0,
    "max_workers": 2.0
  }
}
