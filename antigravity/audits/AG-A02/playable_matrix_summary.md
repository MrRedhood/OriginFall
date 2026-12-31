# AG-A02 — Playable / Reference-Only Matrix

- **Registered asset identities:** `4275`
- **Workstations (`production_catalog.json`):** `118`
- **Technologies (`production_catalog.json`):** `42`
- **Recipes:** `855` (`{'registered_workstation': 855}`)
- **Resources:** `2583` (`{'external_input_only': 400, 'produced_by_recipe': 595, 'reference_only': 1588}`)
- **Dependency cycles:** `[]` · **Uncovered resources:** `1988`

> **Note:** `executable_witnessed` here reflects strict static data-owner witness files (construction definitions, expansions, workplaces, workstations). Runtime playability checks (such as Dot's `CITY_PLAYABILITY_QA`: 852 playable / 1,512 reference-only construction plans) also evaluate dynamic research/material chains.

## Asset Identities by Classification

| Classification | Count |
|---|---:|
| `executable_witnessed` | 577 |
| `living_ecology` | 619 |
| `material_blocked` | 5 |
| `stock_external_or_reference` | 162 |
| `stock_with_recipe` | 205 |
| `visual_only_reference` | 2707 |

## Construction Witness Files

| Witness File | Extracted IDs |
|---|---:|
| `building_definitions.json` | 95 |
| `city_housing_expansion.json` | 356 |
| `city_masonry_workshops.json` | 3 |
| `city_material_stockpiles.json` | 16 |
| `city_outdoor_lighting.json` | 7 |
| `city_portable_shelters.json` | 10 |
| `city_recipe_variants.json` | 21 |
| `city_specialized_storage.json` | 23 |
| `city_surface_worksites.json` | 7 |
| `civic_buildings.json` | 3 |
| `early_workplaces.json` | 2 |
| `river_workplace.json` | 1 |

## Classification Breakdown by ID Prefix

| Prefix | executable_witnessed | material_blocked | living_ecology | stock_with_recipe | stock_external_or_reference | visual_only_reference |
|---|---:|---:|---:|---:|---:|---:|
| `APE` | 0 | 0 | 0 | 13 | 18 | 18 |
| `BLD` | 558 | 2 | 0 | 0 | 0 | 1397 |
| `CIT` | 0 | 0 | 138 | 0 | 0 | 0 |
| `CRP` | 0 | 0 | 22 | 0 | 0 | 0 |
| `ENG` | 0 | 0 | 0 | 0 | 0 | 26 |
| `EST` | 0 | 0 | 0 | 6 | 2 | 0 |
| `FAU` | 0 | 0 | 96 | 0 | 0 | 0 |
| `FOD` | 0 | 0 | 0 | 11 | 0 | 28 |
| `HUT` | 0 | 0 | 0 | 4 | 0 | 36 |
| `INF` | 0 | 0 | 0 | 0 | 0 | 56 |
| `JUV` | 0 | 0 | 32 | 0 | 0 | 0 |
| `LGT` | 4 | 3 | 0 | 0 | 0 | 55 |
| `PAN` | 0 | 0 | 60 | 0 | 0 | 0 |
| `PBL` | 15 | 0 | 0 | 0 | 0 | 189 |
| `PFD` | 0 | 0 | 0 | 88 | 0 | 208 |
| `PFS` | 0 | 0 | 0 | 23 | 72 | 9 |
| `PLT` | 0 | 0 | 271 | 0 | 0 | 0 |
| `PMC` | 0 | 0 | 0 | 6 | 0 | 236 |
| `PRS` | 0 | 0 | 0 | 17 | 70 | 116 |
| `PST` | 0 | 0 | 0 | 0 | 0 | 3 |
| `PTE` | 0 | 0 | 0 | 0 | 0 | 11 |
| `PVT` | 0 | 0 | 0 | 0 | 0 | 12 |
| `TRN` | 0 | 0 | 0 | 0 | 0 | 20 |
| `VEH` | 0 | 0 | 0 | 0 | 0 | 139 |
| `WEA` | 0 | 0 | 0 | 37 | 0 | 109 |
| `WTR` | 0 | 0 | 0 | 0 | 0 | 39 |

## Known Material-Blocked Plans

| Plan ID | Blocker |
|---|---|
| `BLD-000928` | `aluminum_ingot` |
| `BLD-000929` | `aluminum_ingot` |
| `LGT-000011` | `cast_bronze` |
| `LGT-000019` | `cast_bronze` |
| `LGT-000022` | `cast_bronze` |
