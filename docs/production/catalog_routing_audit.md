# OriginFall — Full catalog routing audit

Planning-only; extracted primary record source positions and source-specific hints for all **18,024** existing BLD and subsystem profile IDs. Each source file listed below was parsed end-to-end, including table rows and compressed documents. All IDs and normalized names reconcile to the existing building and subsystem canonical indexes. The resulting CSV is a navigation and authoring aid, not 18,024 finished visual recipes, validated scientific measurements, or asset counts. All entries are DRAFT. Hints are abbreviated; read the complete original record. Missing direct hints intentionally request review instead of fabrication.

## Profile count and hint review

| Namespace | Primary IDs | No direct environmental field* | No direct visual field* |
|---|---:|---:|---:|
| BLD | 10,000 | 40 | 2,000 |
| CLT | 138 | 0 | 0 |
| CRP | 193 | 0 | 0 |
| DOM | 39 | 0 | 0 |
| ENG | 183 | 76 | 107 |
| FAU | 400 | 0 | 0 |
| FOD | 150 | 150 | 0 |
| HSP | 24 | 0 | 24 |
| HUT | 142 | 142 | 0 |
| INF | 128 | 128 | 0 |
| LGT | 120 | 0 | 0 |
| MIC | 261 | 0 | 0 |
| MOB | 5,490 | 0 | 0 |
| PLT | 293 | 0 | 0 |
| SPC | 15 | 0 | 0 |
| VEH | 226 | 0 | 0 |
| VIR | 84 | 0 | 0 |
| WTR | 138 | 138 | 0 |

*Only recognized per-record field names are counted. A source may contain relevant information elsewhere in its text, section or cross-reference. Missing hints require reading the full source, not assumption. A shared standardized visual family is allowed if functional identity supports it.

## Source coverage

| Source | Lines scanned | UTF-8 source bytes |
|---|---:|---:|
| [originfall_buildings_batch_001.md](../../docs/buildings/originfall_buildings_batch_001.md) | 361 | 24,777 |
| [originfall_buildings_batch_002.md](../../docs/buildings/originfall_buildings_batch_002.md) | 604 | 45,673 |
| [originfall_buildings_batch_003.md](../../docs/buildings/originfall_buildings_batch_003.md) | 467 | 41,767 |
| [originfall_buildings_batch_004.md](../../docs/buildings/originfall_buildings_batch_004.md) | 114 | 11,180 |
| [originfall_buildings_batch_005.md](../../docs/buildings/originfall_buildings_batch_005.md) | 520 | 52,546 |
| [originfall_buildings_mega_batch_006_030.md.gz](../../docs/buildings/originfall_buildings_mega_batch_006_030.md.gz) | 11,374 | 1,398,671 |
| [originfall_buildings_mega_batch_031_060.md.gz](../../docs/buildings/originfall_buildings_mega_batch_031_060.md.gz) | 13,632 | 1,965,266 |
| [originfall_buildings_mega_batch_061_100.md.gz](../../docs/buildings/originfall_buildings_mega_batch_061_100.md.gz) | 21,608 | 2,915,829 |
| [originfall_buildings_mega_batch_101_140.md.gz](../../docs/buildings/originfall_buildings_mega_batch_101_140.md.gz) | 21,681 | 3,125,856 |
| [originfall_buildings_mega_batch_141_180.md.gz](../../docs/buildings/originfall_buildings_mega_batch_141_180.md.gz) | 16,184 | 2,737,807 |
| [originfall_buildings_mega_batch_181_230.md.gz](../../docs/buildings/originfall_buildings_mega_batch_181_230.md.gz) | 22,196 | 3,690,661 |
| [originfall_buildings_mega_batch_231_250.md.gz](../../docs/buildings/originfall_buildings_mega_batch_231_250.md.gz) | 8,903 | 1,459,285 |
| [originfall_15_sapient_species_master_plan_001_SPC_000001_000015.md](../../docs/civilizations/species/originfall_15_sapient_species_master_plan_001_SPC_000001_000015.md) | 276 | 38,685 |
| [originfall_crops_cultivation_seasons_harvest_master_plan_001_CRP_000001_000193.md.gz](../../docs/ecology/agriculture/originfall_crops_cultivation_seasons_harvest_master_plan_001_CRP_000001_000193.md.gz) | 2,366 | 386,757 |
| [originfall_plants_trees_crops_ecology_master_catalog_001_PLT_000001_000293.md.gz](../../docs/ecology/botany/originfall_plants_trees_crops_ecology_master_catalog_001_PLT_000001_000293.md.gz) | 3,548 | 643,002 |
| [originfall_domestic_animals_husbandry_master_plan_004.md](../../docs/ecology/husbandry/originfall_domestic_animals_husbandry_master_plan_004.md) | 512 | 56,889 |
| [originfall_fauna_ecology_expansion_002_FAU_000161_000400.md.gz](../../docs/ecology/originfall_fauna_ecology_expansion_002_FAU_000161_000400.md.gz) | 3,450 | 489,509 |
| [originfall_fauna_wildlife_master_plan_001.md.gz](../../docs/ecology/originfall_fauna_wildlife_master_plan_001.md.gz) | 2,352 | 416,108 |
| [originfall_food_production_cooking_consumption_master_plan_001_FOD_000001_000150.md.gz](../../docs/economy/food/originfall_food_production_cooking_consumption_master_plan_001_FOD_000001_000150.md.gz) | 1,766 | 253,398 |
| [originfall_clothing_textiles_personal_equipment_master_plan_001_CLT_000001_000138.md.gz](../../docs/economy/textiles/originfall_clothing_textiles_personal_equipment_master_plan_001_CLT_000001_000138.md.gz) | 1,325 | 175,678 |
| [originfall_microbiology_ecology_final_batch_008_MIC_000122_000261.md.gz](../../docs/health/ecology/originfall_microbiology_ecology_final_batch_008_MIC_000122_000261.md.gz) | 1,909 | 233,998 |
| [originfall_microbiology_parasites_vectors_master_catalog_005.md.gz](../../docs/health/ecology/originfall_microbiology_parasites_vectors_master_catalog_005.md.gz) | 1,778 | 222,007 |
| [originfall_virology_immunity_epidemics_public_health_006.md.gz](../../docs/health/ecology/originfall_virology_immunity_epidemics_public_health_006.md.gz) | 1,041 | 114,458 |
| [originfall_health_veterinary_crop_protection_integration_007.md](../../docs/health/originfall_health_veterinary_crop_protection_integration_007.md) | 377 | 42,104 |
| [originfall_energy_power_fuel_stations_master_plan_001.md.gz](../../docs/infrastructure/energy/originfall_energy_power_fuel_stations_master_plan_001.md.gz) | 1,330 | 140,153 |
| [originfall_energy_solar_batteries_generators_expansion_002_ENG_000108_000183.md.gz](../../docs/infrastructure/energy/originfall_energy_solar_batteries_generators_expansion_002_ENG_000108_000183.md.gz) | 882 | 106,372 |
| [originfall_household_utilities_sanitation_master_plan_001_HUT_000001_000142.md.gz](../../docs/infrastructure/households/originfall_household_utilities_sanitation_master_plan_001_HUT_000001_000142.md.gz) | 1,644 | 218,176 |
| [originfall_lighting_night_illumination_master_plan_001_LGT_000001_000120.md.gz](../../docs/infrastructure/lighting/originfall_lighting_night_illumination_master_plan_001_LGT_000001_000120.md.gz) | 1,067 | 126,276 |
| [originfall_water_infrastructure_management_master_plan_001_WTR_000001_000138.md.gz](../../docs/infrastructure/water/originfall_water_infrastructure_management_master_plan_001_WTR_000001_000138.md.gz) | 1,517 | 141,957 |
| [originfall_mobility_facilities_shot_01_of_06_MOB_000001_000915.md.gz](../../docs/transport/mobility/originfall_mobility_facilities_shot_01_of_06_MOB_000001_000915.md.gz) | 10,084 | 1,549,450 |
| [originfall_mobility_facilities_shot_02_of_06_MOB_000916_001830.md.gz](../../docs/transport/mobility/originfall_mobility_facilities_shot_02_of_06_MOB_000916_001830.md.gz) | 10,084 | 1,554,206 |
| [originfall_mobility_facilities_shot_03_of_06_MOB_001831_002745.md.gz](../../docs/transport/mobility/originfall_mobility_facilities_shot_03_of_06_MOB_001831_002745.md.gz) | 10,084 | 1,571,822 |
| [originfall_mobility_facilities_shot_04_of_06_MOB_002746_003660.md.gz](../../docs/transport/mobility/originfall_mobility_facilities_shot_04_of_06_MOB_002746_003660.md.gz) | 10,084 | 1,583,349 |
| [originfall_mobility_facilities_shot_05_of_06_MOB_003661_004575.md.gz](../../docs/transport/mobility/originfall_mobility_facilities_shot_05_of_06_MOB_003661_004575.md.gz) | 10,084 | 1,573,922 |
| [originfall_mobility_facilities_shot_06_of_06_MOB_004576_005490.md.gz](../../docs/transport/mobility/originfall_mobility_facilities_shot_06_of_06_MOB_004576_005490.md.gz) | 10,084 | 1,578,439 |
| [originfall_transport_infrastructure_networks_batch_001_INF_000001_000128.md.gz](../../docs/transport/originfall_transport_infrastructure_networks_batch_001_INF_000001_000128.md.gz) | 1,516 | 150,032 |
| [originfall_vehicles_shot_01_of_03_VEH_000001_000144.md.gz](../../docs/transport/vehicles/originfall_vehicles_shot_01_of_03_VEH_000001_000144.md.gz) | 1,967 | 267,555 |
| [originfall_vehicles_shot_02_of_03_VEH_000145_000226.md.gz](../../docs/transport/vehicles/originfall_vehicles_shot_02_of_03_VEH_000145_000226.md.gz) | 996 | 120,507 |

## Other source dependencies read with this guide

- Master plan, architecture, resource ecosystem, extraction/yield rules, building construction/location, research, naming, extended building manifest and subsystem manifest. Original resource and name registers remain the data source; no visual mesh is necessary for every inventory or name entry.
- Existing FAU/VEH/SPC/health supplemental crosswalks and mobility final blueprint are authoritative supplements, not additional primary records. Prior 846 ID/name references verified in subsystem manifest, 187 overlap pairs remain manual review candidates. Quarantined building retrofit remains excluded.
- The per-ID pointers in [design routing index](design_routing_index.csv.gz) identify original catalog rows and first/last line in **decompressed** source. Gzip contents SHA-256: `fd654377485785338dc4fb61be229eac0c47aec6d4020eaefc35638fea64a048`.
