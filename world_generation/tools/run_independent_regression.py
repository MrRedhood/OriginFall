#!/usr/bin/env python3
"""Host-only regression orchestrator; copies a staged OriginFall Godot project."""
from __future__ import annotations
import argparse
import collections
import concurrent.futures
import hashlib
import json
import os
import re
import shutil
import signal
import subprocess
import sys
import time
import threading
from pathlib import Path

# Explicit suite and completion contract. Exit 0 alone is insufficient.
# All timeouts include any engine/world initialization and are adjustable only
# through the global bounded multiplier. Tests retain their own inner deadlines.
CORE = {
    'game/tests/verify_virtual_region_scale.gd': ('VIRTUAL_REGION_SCALE_QA ', 180),
    'game/tests/verify_city_portable_session.gd': ('CITY_PORTABLE_SESSION_QA ', 360),
    'game/tests/verify_city_orchard_processing.gd': ('CITY_ORCHARD_PROCESSING_QA ', 360),
    'game/tests/verify_city_orchard_textile_visual_links.gd': ('CITY_ORCHARD_TEXTILE_VISUAL_LINKS_QA ', 360),
    'game/tests/verify_city_portable_shelters.gd': ('CITY_PORTABLE_SHELTERS_QA ', 360),
    'game/tests/verify_industrial_fields_rev15.gd': ('FIELD15_QA ', 360),
    'game/tests/verify_v2_fauna_revision7.gd': ('V2_FAUNA_REVISION7_QA ', 360),
    'game/tests/verify_city_public_leisure.gd': ('CITY_PUBLIC_LEISURE_QA ', 360),
    'game/tests/verify_city_specialty_meals.gd': ('CITY_SPECIALTY_MEALS_QA ', 360),
    'game/tests/verify_city_specialty_public_session.gd': ('CITY_SPECIALTY_PUBLIC_SESSION_QA ', 360),
    'game/tests/verify_city_adobe_construction.gd': ('CITY_ADOBE_CONSTRUCTION_QA ', 360),
    'game/tests/verify_city_adobe_material_catalog.gd': ('CITY_ADOBE_MATERIAL_CATALOG_QA ', 360),
    'game/tests/verify_city_household_orchard_catalog.gd': ('CITY_HOUSEHOLD_ORCHARD_CATALOG_QA ', 360),
    'game/tests/verify_city_household_stock_visual_links.gd': ('CITY_HOUSEHOLD_STOCK_VISUAL_LINKS_QA ', 360),
    'game/tests/verify_city_prepared_meals.gd': ('CITY_PREPARED_MEALS_QA ', 360),
    'game/tests/verify_city_prepared_meal_session.gd': ('CITY_PREPARED_MEAL_SESSION_QA ', 360),
    'game/tests/verify_perennial_orchards_rev14.gd': ('ORCHARD14_QA ', 360),
    'game/tests/verify_v2_fauna_revision6.gd': ('V2_FAUNA_REVISION6_QA ', 360),
    'game/tests/verify_city_snack_market_session.gd': ('CITY_SNACK_MARKET_SESSION_QA ', 360),
    'game/tests/verify_city_snack_market.gd': ('CITY_SNACK_MARKET_QA ', 360),
    "game/tests/verify_city_retail_ration_reserve.gd": ("CITY_RETAIL_RATION_RESERVE_QA ", 360),
    "game/tests/verify_city_retail_ration_session.gd": ("CITY_RETAIL_RATION_SESSION_QA ", 360),
    'game/tests/verify_city_surface_worksites.gd': ('CITY_SURFACE_WORKSITE_QA ', 360),
    'game/tests/verify_city_surface_worksites_session.gd': ('CITY_SURFACE_WORKSITE_SESSION_QA ', 360),
    'game/tests/verify_city_limestone_worksite_session.gd': ('CITY_LIMESTONE_WORKSITE_QA ', 360),
    'game/tests/verify_city_rev12_stock_visual_links.gd': ('CITY_REV12_STOCK_VISUAL_LINKS_QA ', 360),
    'game/tests/verify_city_food_ordinary_stock.gd': ('CITY_FOOD_ORDINARY_STOCK_QA ', 360),
    'game/tests/verify_perennial_orchards_rev13.gd': ('PERENNIAL_ORCHARD_QA ', 360),
    'game/tests/verify_v2_fauna_revision5.gd': ('V2_FAUNA_REVISION5_QA ', 360),
    'game/tests/verify_city_practical_school_session.gd': ('CITY_PRACTICAL_SCHOOL_SESSION_QA ', 360),
    'game/tests/verify_terminal_ingredient_imports.gd': ('TERMINAL_INGREDIENT_IMPORTS_QA ', 600),
    'game/tests/verify_terminal_expansion_v8.gd': ('TERMINAL_EXPANSION_V8_QA ', 600),
    'game/tests/verify_local_merchant_variants.gd': ('LOCAL_MERCHANT_VARIANTS_QA ', 600),
    'game/tests/verify_terminal_honey_chain.gd': ('TERMINAL_HONEY_CHAIN_QA ', 600),
    'game/tests/verify_hazel_rod_pruning.gd': ('HAZEL_ROD_QA ', 300),
    'game/tests/verify_manual_workshop_variants.gd': ('MANUAL_WORKSHOP_VARIANTS_QA ', 480),
    'game/tests/verify_plant_prep_workshops_session.gd': ('PLANT_PREP_WORKSHOPS_QA ', 600),
    'game/tests/verify_early_hide_food_workshops.gd': ('EARLY_HIDE_FOOD_QA ', 480),
    'game/tests/verify_industrial_manual_variants.gd': ('INDUSTRIAL_MANUAL_VARIANTS_QA ', 600),
    'game/tests/verify_domestic_metallurgy_session.gd': ('DOMESTIC_METALLURGY_QA ', 600),
    'game/tests/verify_textile_preparation_variants.gd': ('TEXTILE_PREPARATION_VARIANTS_QA ', 600),
    'game/tests/verify_textile_finishing_variants.gd': ('TEXTILE_FINISHING_VARIANTS_QA ', 600),
    'game/tests/verify_domestic_textile_chain_session.gd': ('DOMESTIC_TEXTILE_CHAIN_QA ', 600),
    'game/tests/verify_food_manual_variants.gd': ('FOOD_MANUAL_VARIANTS_QA ', 600),
    'game/tests/verify_postharvest_methods_session.gd': ('POSTHARVEST_METHODS_QA ', 600),
    'game/tests/verify_food_crop_processing_session.gd': ('FOOD_CROP_PROCESSING_QA ', 600),
    'game/tests/verify_food_field_aliases_session.gd': ('FOOD_FIELD_ALIASES_QA ', 600),
    'game/tests/verify_food_livestock_housing_session.gd': ('FOOD_LIVESTOCK_HOUSING_QA ', 600),
    'game/tests/verify_food_species_fodder_session.gd': ('FOOD_SPECIES_FODDER_QA ', 600),
    'game/tests/verify_owned_storage_variants.gd': ('OWNED_STORAGE_VARIANTS_QA ', 420),
    'game/tests/verify_textile_recovery.gd': ('TEXTILE_RECOVERY_QA ', 600),
    'game/tests/verify_textile_export_trade.gd': ('TEXTILE_EXPORT_TRADE_QA ', 600),
    'game/tests/verify_city_mineral_haul_session.gd': ('MINERAL_HAUL_SESSION_QA ', 600),
    'game/tests/verify_manual_raw_receivers_session.gd': ('MANUAL_RAW_RECEIVERS_SESSION_QA ', 600),
    'game/tests/verify_liquid_reservoir_session.gd': ('LIQUID_RESERVOIR_SESSION_QA ', 600),
    'game/tests/verify_mineral_outcrop_workers.gd': ('MINERAL_OUTCROP_WORKERS_QA ', 600),
    'game/tests/verify_native_surface_rock_workers.gd': ('NATIVE_SURFACE_ROCK_WORKERS_QA ', 600),
    'game/tests/verify_nettle_fiber_clipping.gd': ('NETTLE_FIBER_QA ', 600),
    'game/tests/verify_city_rev11_stock_visual_links.gd': ('CITY_REV11_STOCK_VISUAL_LINKS_QA ', 360),
    'game/tests/verify_city_practical_schools.gd': ('CITY_PRACTICAL_SCHOOLS_QA ', 360),
    'game/tests/verify_subject_school_alias_mentors.gd': ('SUBJECT_SCHOOL_ALIAS_MENTORS_QA ', 600),
    'game/tests/verify_city_research_support.gd': ('CITY_RESEARCH_SUPPORT_QA ', 600),
    'game/tests/verify_city_research_field_observation.gd': ('CITY_RESEARCH_FIELD_OBSERVATION_QA ', 600),
    'game/tests/verify_city_health_surveillance.gd': ('CITY_HEALTH_SURVEILLANCE_QA ', 600),
    'game/tests/verify_city_forest_survey.gd': ('CITY_FOREST_SURVEY_QA ', 600),
    'game/tests/verify_city_ranger_protection.gd': ('CITY_RANGER_PROTECTION_QA ', 600),
    'game/tests/verify_subject_school_alias_session.gd': ('SUBJECT_SCHOOL_ALIAS_SESSION_QA ', 600),
    'game/tests/verify_city_material_stockpiles.gd': ('CITY_MATERIAL_STOCKPILE_QA ', 360),
    'game/tests/verify_city_stock_extension.gd': ('CITY_STOCK_EXTENSION_QA ', 360),
    'game/tests/verify_specialty_fields_rev12.gd': ('FIELD12_QA ', 360),
    'game/tests/verify_v2_fauna_revision4.gd': ('V2_FAUNA_REVISION4_QA ', 360),
    'game/tests/verify_city_vegetable_seed_catalog.gd': ('CITY_VEGETABLE_SEED_CATALOG_QA ', 360),
    'game/tests/verify_vegetable_fields_rev11.gd': ('VEGETABLE_FIELD_QA ', 360),
    'game/tests/verify_city_hygiene_care.gd': ('CITY_HYGIENE_CARE_QA ', 360),
    'game/tests/verify_preventive_wash_priority.gd': ('PREVENTIVE_WASH_PRIORITY_QA ', 180),
    'game/tests/verify_preventive_wash_session.gd': ('PREVENTIVE_WASH_SESSION_QA ', 360),
    'game/tests/verify_village_latrine.gd': ('VILLAGE_LATRINE_QA ', 360),
    'game/tests/verify_city_hygiene_session.gd': ('CITY_HYGIENE_SESSION_QA ', 360),
    'game/tests/verify_city_pfd_visual_links.gd': ('CITY_PFD_VISUAL_LINKS_QA ', 360),
    'game/tests/verify_city_outdoor_lighting.gd': ('CITY_OUTDOOR_LIGHT_QA ', 360),
    'game/tests/verify_city_outdoor_lighting_session.gd': ('CITY_OUTDOOR_LIGHT_SESSION_QA ', 360),
    'game/tests/verify_city_oil_fixture_extras.gd': ('CITY_OIL_FIXTURE_EXTRAS_QA ', 600),
    'game/tests/verify_city_fat_fixture.gd': ('CITY_FAT_FIXTURE_QA ', 600),
    'game/tests/verify_city_solar_streetlight.gd': ('CITY_SOLAR_STREETLIGHT_QA ', 600),
    'game/tests/verify_v2_flora_revision10.gd': ('V2_FLORA10_QA ', 360),
    'game/tests/verify_city_playability.gd': ('CITY_PLAYABILITY_QA ', 360),
    'game/tests/verify_ag_batch1_acceptance.gd': ('AG_BATCH1_ACCEPTANCE_QA checks=72 failures=0', 360),
    'game/tests/verify_build_browse_cache.gd': ('BUILD_BROWSE_CACHE_QA ', 180),
    'game/tests/verify_build_card_truth.gd': ('BUILD_CARD_TRUTH_QA checks=72 failures=0', 360),
    'game/tests/verify_aux_asset_guide.gd': ('AUX_ASSET_GUIDE_QA checks=266 failures=0', 360),
    'game/tests/verify_finite_metal_import_session.gd': ('FINITE_METAL_IMPORT_SESSION_QA ', 500),
    'game/tests/verify_finite_metal_import_modern.gd': ('FINITE_METAL_IMPORT_MODERN_QA ', 500),
    'game/tests/verify_city_density_redevelopment.gd': ('CITY_DENSITY_REDEVELOPMENT_QA ', 360),
    'game/tests/verify_city_blueprint_planning.gd': ('CITY_BLUEPRINT_PLANNING_QA ', 360),
    'game/tests/verify_city_paved_road_session.gd': ('CITY_PAVED_ROAD_SESSION_QA ', 600),
    'game/tests/verify_city_zoning.gd': ('CITY_ZONING_QA ', 360),
    'game/tests/verify_city_zoning_panel.gd': ('CITY_ZONING_PANEL_QA ', 480),
    'game/tests/verify_development_survey.gd': ('DEVELOPMENT_SURVEY_QA ', 240),
    'game/tests/verify_maintenance_readiness.gd': ('CITY_MAINTENANCE_READINESS_QA ', 240),
    'game/tests/verify_city_blueprint_session.gd': ('CITY_BLUEPRINT_SESSION_QA ', 360),
    "game/tests/verify_city_stock_refresh_cache.gd": ("CITY_STOCK_REFRESH_CACHE_QA ", 180),
    "game/tests/verify_city_fast_calendar_budget.gd": ("CITY_FAST_CALENDAR_BUDGET_QA ", 60),
    "game/tests/verify_city_visual_theme.gd": ("CITY_VISUAL_THEME_QA ", 600),
    "game/tests/verify_live_world_settings.gd": ("LIVE_WORLD_SETTINGS_QA ", 420),
    "game/tests/verify_v3_terrain_shore_visual.gd": ("V3_TERRAIN_SHORE_QA ", 180),
    "game/tests/verify_v3_shoreline_tessellation.gd": ("V3_SHORELINE_TESSELLATION_QA ", 180),
    "game/tests/verify_authored_building_overlays.gd": ("AUTHORED_BUILDING_OVERLAY_QA ", 300),
    "game/tests/verify_authored_livestock_shelters.gd": ("AUTHORED_LIVESTOCK_SHELTER_QA ", 360),
    "game/tests/verify_dual_reserve_research.gd": ("DUAL_RESERVE_RESEARCH_QA ", 420),
    "game/tests/verify_residential_allocation_session.gd": ("RESIDENTIAL_ALLOCATION_SESSION_QA ", 600),
    "game/tests/verify_founding_flag.gd": ("FOUNDING_FLAG_QA ", 60),
    "game/tests/verify_young_harvest_research.gd": ("YOUNG_HARVEST_RESEARCH_QA ", 420),
    "game/tests/verify_automatic_construction_queue.gd": ("AUTOMATIC_CONSTRUCTION_QUEUE_QA ", 600),
    "game/tests/verify_actual_city_placement_ui.gd": ("ACTUAL_CITY_PLACEMENT_UI_QA ", 600),
    "game/tests/verify_terrain_solid_canopy.gd": ("TERRAIN_SOLID_CANOPY_QA ", 120),
    "game/tests/verify_open_yard_pallet_mesh.gd": ("OPEN_YARD_PALLET_MESH_QA ", 240),
    "game/tests/verify_city_station_inspector.gd": ("CITY_STATION_INSPECTOR_QA ", 420),
    "game/tests/verify_city_build_strip.gd": ("CITY_BUILD_STRIP_QA ", 420),
    "game/tests/verify_research_tree_ui.gd": ("RESEARCH_TREE_UI_QA ", 420),
    "game/tests/verify_city_speed_connected.gd": ("ORIGINFALL_CONNECTED_SPEED_QA ", 180),
    "game/tests/verify_automatic_construction_session.gd": ("AUTOMATIC_CONSTRUCTION_QA ", 240),
    "game/tests/verify_construction_returning_workers.gd": ("CONSTRUCTION_RETURNING_WORKERS_QA ", 360),
    "game/tests/verify_partial_construction_delivery_session.gd": ("PARTIAL_CONSTRUCTION_DELIVERY_QA ", 240),
    "game/tests/verify_starter_yard_clearance_session.gd": ("STARTER_YARD_CLEARANCE_QA ", 240),
    "game/tests/verify_starter_yard_async_v3.gd": ("STARTER_YARD_ASYNC_V3_QA ", 360),
    "game/tests/verify_citizen_render_projection.gd": ("CITIZEN_RENDER_PROJECTION_QA ", 180),
    'game/tests/verify_asset_connections.gd': ('ASSET_CONNECTIONS_QA ', 360),
    'game/tests/verify_citizen_hunting.gd': ('CITIZEN_HUNTING_QA ', 360),
    'game/tests/verify_silica_nodule_stock.gd': ('SILICA_NODULE_QA ', 300),
    'game/tests/verify_boar_specialist.gd': ('BOAR_SPECIALIST_QA ', 180),
    'game/tests/verify_boar_hunting.gd': ('BOAR_HUNT_QA ', 180),
    'game/tests/verify_city_calendar_research.gd': ('CITY_CALENDAR_RESEARCH_QA ', 360),
    'game/tests/verify_research_tier_live.gd': ('RESEARCH_TIER_LIVE_QA checks=614 failures=0', 420),
    # Standard opening reserves replace 178 individual gathering receipts; all 89 nonreceipt checks remain.
    'game/tests/verify_research_clock_ui.gd': ('RESEARCH_CLOCK_UI_QA checks=209 failures=0', 420),
    'game/tests/verify_research_action_identity.gd': ('RESEARCH_ACTION_IDENTITY_QA checks=27 failures=0', 420),
    'game/tests/verify_management_visual_panels.gd': ('MANAGEMENT_VISUAL_PANELS_QA checks=', 180),
    'game/tests/verify_city_citizen_careers.gd': ('CITY_CAREERS_QA ', 360),
    'game/tests/verify_city_citizen_education.gd': ('CITY_CITIZEN_EDUCATION_QA ', 360),
    'game/tests/verify_city_citizen_families.gd': ('CITY_CITIZEN_FAMILIES_QA ', 360),
    'game/tests/verify_city_citizen_money.gd': ('CITY_MONEY_QA ', 360),
    'game/tests/verify_city_citizen_survival.gd': ('CITY_CITIZEN_SURVIVAL_QA ', 360),
    'game/tests/verify_vulnerable_ration_priority.gd': ('VULNERABLE_RATION_PRIORITY_QA ', 360),
    'game/tests/verify_vulnerable_ration_session.gd': ('VULNERABLE_RATION_SESSION_QA ', 360),
    'game/tests/verify_city_thermal_service.gd': ('CITY_THERMAL_SERVICE_QA ', 180),
    'game/tests/verify_performance_terrain_presentation.gd': ('PERFORMANCE_TERRAIN_QA ', 600),
    'game/tests/verify_performance_scene_geometry.gd': ('PERFORMANCE_SCENE_GEOMETRY_QA ', 600),
    'game/tests/verify_opening_provision_policy.gd': ('OPENING_PROVISION_POLICY_QA ', 600),
    'game/tests/verify_citizen_performance_presence.gd': ('CITIZEN_PERFORMANCE_PRESENCE_QA ', 600),
    'game/tests/verify_startup_progress.gd': ('STARTUP_PROGRESS_QA ', 600),
    'game/tests/verify_compact_city_hud.gd': ('COMPACT_CITY_HUD_QA ', 300),
    'game/tests/verify_masonry_export_trade.gd': ('MASONRY_EXPORT_TRADE_QA ', 900),
    'game/tests/verify_food_fodder_rack_session.gd': ('FOOD_FODDER_RACK_QA ', 600),
    'game/tests/verify_food_dairy_session.gd': ('FOOD_DAIRY_QA ', 600),
    'game/tests/verify_coastal_debris_session.gd': ('COASTAL_DEBRIS_SESSION_QA ', 600),
    'game/tests/verify_coastal_storage_aliases_session.gd': ('COASTAL_STORAGE_ALIASES_QA ', 600),
    'game/tests/verify_sorting_storage_aliases_session.gd': ('SORTING_STORAGE_ALIASES_QA ', 600),
    'game/tests/verify_finite_surface_aliases_session.gd': ('FINITE_SURFACE_ALIASES_QA ', 600),
    'game/tests/verify_hand_tool_surface_aliases_session.gd': ('HAND_TOOL_SURFACE_ALIASES_QA ', 600),
    'game/tests/verify_wood_export_trade.gd': ('WOOD_EXPORT_TRADE_QA ', 600),
    'game/tests/verify_wood_cutting_variants.gd': ('WOOD_CUTTING_PRESS_QA ', 600),
    'game/tests/verify_wood_biomass_variants.gd': ('WOOD_BIOMASS_CORK_QA ', 600),
    'game/tests/verify_prepared_ceramics_variants.gd': ('PREPARED_CERAMICS_QA ', 600),
    'game/tests/verify_paper_recovery_variants.gd': ('PAPER_RECOVERY_VARIANTS_QA ', 600),
    'game/tests/verify_ore_weathering_geography.gd': ('ORE_GEOGRAPHY_QA ', 600),
    'game/tests/verify_ore_concentrate_methods.gd': ('ORE_CONCENTRATE_METHODS_QA ', 600),
    'game/tests/verify_ore_concentrate_chains.gd': ('ORE_CONCENTRATE_CHAINS_QA ', 600),
    'game/tests/verify_ore_mineral_workers.gd': ('ORE_MINERAL_WORKERS_QA ', 600),
    'game/tests/verify_ore_iron_workers.gd': ('ORE_IRON_WORKERS_QA ', 600),
    'game/tests/verify_ore_copper_workers.gd': ('ORE_COPPER_WORKERS_QA ', 600),
    'game/tests/verify_lime_gypsum_clinker_variants.gd': ('LIME_GYPSUM_CLINKER_QA ', 600),
    'game/tests/verify_food_selected_seed_session.gd': ('FOOD_SELECTED_SEED_QA ', 600),
    'game/tests/verify_food_processing3_session.gd': ('FOOD_PROCESSING3_QA ', 600),
    'game/tests/verify_food_orchard_modules_session.gd': ('FOOD_ORCHARD_MODULES_QA ', 600),
    'game/tests/verify_domestic_wood_paper_chain_session.gd': ('DOMESTIC_WOOD_PAPER_CHAIN_QA ', 600),
    'game/tests/verify_domestic_masonry_chains_session.gd': ('DOMESTIC_MASONRY_CHAINS_QA ', 600),
    'game/tests/verify_concrete_glass_wire_variants.gd': ('CONCRETE_GLASS_WIRE_QA ', 600),
    'game/tests/verify_combined_manual_modules.gd': ('COMBINED_MANUAL_MODULES_QA ', 600),
    'game/tests/verify_city_trauma_care.gd': ('TRAUMA_CARE_QA ', 600),
    'game/tests/verify_city_occupational_injury.gd': ('OCCUPATIONAL_INJURY_QA ', 600),
    'game/tests/verify_stock_category_coverage.gd': ('STOCK_CATEGORY_COVERAGE_QA ', 180),
    'game/tests/verify_masonry_metal_variants.gd': ('MASONRY_METAL_VARIANTS_QA ', 600),
    'game/tests/verify_tree_raw_material_clipping.gd': ('TREE_RAW_MATERIAL_QA ', 600),
    'game/tests/verify_district_thermal_refuge.gd': ('DISTRICT_REFUGE_QA ', 600),
    'game/tests/verify_city_weather_refuge.gd': ('WEATHER_REFUGE_QA ', 600),
    'game/tests/verify_food_forage_aliases_session.gd': ('FOOD_FORAGE_ALIASES_QA ', 600),
    'game/tests/verify_food_storage_variants.gd': ('FOOD_STORAGE_VARIANTS_QA ', 600),
    'game/tests/verify_city_thermal_clothing.gd': ('CITY_THERMAL_CLOTHING_QA ', 180),
    'game/tests/verify_city_thermal_clothing_session.gd': ('CITY_THERMAL_CLOTHING_SESSION_QA ', 360),
    'game/tests/verify_thermal_needs_projection.gd': ('THERMAL_NEEDS_PROJECTION_QA ', 120),
    'game/tests/verify_city_thermal_session.gd': ('CITY_THERMAL_SESSION_QA ', 360),
    'game/tests/verify_city_renewable_grid.gd': ('CITY_RENEWABLE_GRID_QA ', 180),
    'game/tests/verify_city_sewer_network.gd': ('CITY_SEWER_NETWORK_QA ', 360),
    'game/tests/verify_city_sewer_connected_session.gd': ('CITY_SEWER_CONNECTED_SESSION_QA ', 500),
    'game/tests/verify_city_utility_dispatch.gd': ('CITY_UTILITY_DISPATCH_QA ', 360),
    'game/tests/verify_city_commissioned_power_session.gd': ('CITY_COMMISSIONED_POWER_SESSION_QA ', 500),
    'game/tests/verify_city_utility_inspection.gd': ('CITY_UTILITY_INSPECTION_QA ', 360),
    'game/tests/verify_city_civic_services.gd': ('CITY_CIVIC_SERVICES_QA ', 360),
    'game/tests/verify_alchemical_supportive_care.gd': ('ALCHEMICAL_SUPPORTIVE_QA ', 360),
    'game/tests/verify_city_civic_variants.gd': ('CITY_CIVIC_VARIANTS_QA ', 360),
    'game/tests/verify_city_communal_leisure.gd': ('CITY_LEISURE_QA ', 360),
    'game/tests/verify_city_communal_leisure_session.gd': ('CITY_LEISURE_SESSION_QA ', 360),
    'game/tests/verify_village_meeting_activation.gd': ('VILLAGE_MEETING_QA ', 360),
    'game/tests/verify_crop_emergency_harvest.gd': ('CROP_EMERGENCY_HARVEST_QA ', 360),
    'game/tests/verify_crop_emergency_harvest_session.gd': ('CROP_EMERGENCY_HARVEST_SESSION_QA ', 480),
    'game/tests/verify_crop_soil_survey.gd': ('CROP_SOIL_SURVEY_QA ', 360),
    'game/tests/verify_crop_soil_survey_session.gd': ('CROP_SOIL_SURVEY_SESSION_QA ', 480),
    'game/tests/verify_city_crop_farms.gd': ('CITY_CROP_FARM_QA ', 360),
    'game/tests/verify_city_haul_careers.gd': ('CITY_HAUL_CAREERS_QA ', 360),
    'game/tests/verify_city_haul_panel.gd': ('CITY_HAUL_PANEL_QA ', 360),
    'game/tests/verify_city_haul_reserve.gd': ('CITY_HAUL_RESERVE_QA ', 360),
    'game/tests/verify_city_haul_replenishment.gd': ('CITY_HAUL_REPLENISH_QA ', 360),
    'game/tests/verify_city_haul_replenishment_session.gd': ('CITY_LOCAL_REPLENISH_SESSION_QA ', 360),
    'game/tests/verify_parallel_local_replenish_session.gd': ('PARALLEL_LOCAL_REPLENISH_QA ', 600),
    'game/tests/verify_city_regional_replenish.gd': ('CITY_REGIONAL_REPLENISH_QA ', 180),
    'game/tests/verify_city_regional_replenish_session.gd': ('CITY_REGIONAL_REPLENISH_SESSION_QA ', 360),
    'game/tests/verify_city_haul_presenter.gd': ('CITY_HAUL_PRESENTER_QA ', 360),
    'game/tests/verify_city_housing_expansion.gd': ('CITY_HOUSING_QA ', 360),
    'game/tests/verify_city_industry_catalog.gd': ('CITY_INDUSTRY_QA ', 360),
    'game/tests/verify_city_local_haul.gd': ('CITY_LOCAL_HAUL_QA ', 360),
    'game/tests/verify_city_regional_haul.gd': ('CITY_REGIONAL_HAUL_QA ', 360),
    'game/tests/verify_city_regional_chronology.gd': ('CITY_REGIONAL_CHRONOLOGY_QA ', 360),
    'game/tests/verify_city_regional_haul_boundaries.gd': ('CITY_REGIONAL_HAUL_BOUNDARY_QA ', 360),
    'game/tests/verify_city_regional_session.gd': ('CITY_REGIONAL_SESSION_QA ', 360),
    'game/tests/verify_caravan_terminal_trade.gd': ('CARAVAN_TERMINAL_TRADE_QA ', 360),
    'game/tests/verify_expanded_merchant_terminal.gd': ('EXPANDED_MERCHANT_TERMINAL_QA ', 500),
    'game/tests/verify_city_named_work.gd': ('CITY_NAMED_WORK_QA ', 360),
    'game/tests/verify_city_nonbuilding_assets.gd': ('CITY_NONBUILDING_ASSET_QA ', 360),
    'game/tests/verify_city_prepared_dishes.gd': ('CITY_PREPARED_DISH_QA ', 360),
    'game/tests/verify_city_public_safety.gd': ('CITY_PUBLIC_SAFETY_QA ', 360),
    'game/tests/verify_city_raw_water_session.gd': ('CITY_RAW_WATER_SESSION_QA ', 360),
    'game/tests/verify_city_raw_water_tanks.gd': ('CITY_RAW_WATER_TANKS_QA ', 360),
    'game/tests/verify_city_recipe_variants.gd': ('CITY_RECIPE_VARIANTS_QA ', 360),
    'game/tests/verify_civilian_steel_chain.gd': ('CIVILIAN_STEEL_CHAIN_QA ', 360),
    'game/tests/verify_city_resource_supply_coverage.gd': ('CITY_RESOURCE_SUPPLY_QA ', 360),
    'game/tests/verify_city_specialized_storage.gd': ('CITY_SPECIAL_STORAGE_QA ', 360),
    'game/tests/verify_city_storage.gd': ('CITY_STORAGE_QA ', 360),
    'game/tests/verify_city_tax_wellbeing.gd': ('CITY_TAX_WELLBEING_QA ', 360),
    'game/tests/verify_city_tax_decision.gd': ('CITY_TAX_DECISION_QA ', 360),
    'game/tests/verify_city_planning_ui.gd': ('CITY_PLANNING_UI_QA ', 360),
    'game/tests/verify_optional_content_profiles.gd': ('OPTIONAL_CONTENT_PROFILE_QA ', 120),
    'game/tests/verify_city_crisis.gd': ('CITY_CRISIS_QA ', 240),
    'game/tests/verify_city_crisis_session.gd': ('CITY_CRISIS_SESSION_QA ', 240),
    'game/tests/verify_city_area_queue.gd': ('CITY_AREA_QUEUE_QA ', 240),
    'game/tests/verify_crisis_newborn_exposure.gd': ('CITY_CRISIS_NEWBORN_QA ', 240),
    'game/tests/verify_city_crop_weather.gd': ('CITY_CROP_WEATHER_QA ', 240),
    'game/tests/verify_city_wheat_residue.gd': ('CITY_WHEAT_RESIDUE_QA ', 360),
    'game/tests/verify_city_wheat_residue_session.gd': ('CITY_WHEAT_RESIDUE_SESSION_QA ', 360),
    'game/tests/verify_city_water_careers.gd': ('CITY_WATER_CAREER_QA ', 360),
    'game/tests/verify_complete_asset_guide.gd': ('COMPLETE_ASSET_GUIDE_QA ', 360),
    'game/tests/verify_construction_tiles.gd': ('CITY_CONSTRUCTION_TILES_QA ', 360),
    'game/tests/verify_construction_upgrades.gd': ('CONSTRUCTION_UPGRADES_QA ', 360),
    'game/tests/verify_material_research_live.gd': ('MATERIAL_RESEARCH_LIVE_QA ', 600),
    'game/tests/verify_automatic_hammer_capacity.gd': ('AUTOMATIC_HAMMER_CAPACITY_QA ', 600),
    'game/tests/verify_research_query_scale.gd': ('RESEARCH_QUERY_SCALE_QA ', 300),
    'game/tests/verify_crop_visuals.gd': ('CROP_VISUAL_QA ', 360),
    'game/tests/verify_expanded_crop_assets.gd': ('EXPANDED_CROP_ASSET_QA ', 360),
    'game/tests/verify_living_catalog_identity.gd': ('LIVING_CATALOG_IDENTITY_QA ', 360),
    'game/tests/verify_settler_pause_arrival.gd': ('SETTLER_PAUSE_ARRIVAL_QA ', 360),
    'game/tests/verify_staffed_water_service.gd': ('STAFFED_WATER_QA ', 360),
    'game/tests/verify_v2_fauna_extension.gd': ('V2_FAUNA_EXTENSION_QA ', 360),
    'game/tests/verify_v2_fauna_revision2.gd': ('V2_FAUNA_REVISION2_QA ', 360),
    'game/tests/verify_v2_fauna_revision3.gd': ('V2_FAUNA_REVISION3_QA ', 360),
    'game/tests/verify_v2_flora_revision9.gd': ('V2_FLORA9_QA ', 360),
    'game/tests/verify_exterior_costs.gd': ('EXTERIOR_COSTS ', 360),
    'game/tests/verify_v2_mobile_lod.gd': ('V2_MOBILE_LOD_QA ', 360),
    'game/tests/verify_volcanic_margin_stock.gd': ('VOLCANIC_MARGIN_QA ', 360),
    'game/tests/verify_granite_margin_stock.gd': ('GRANITE_MARGIN_QA ', 360),
    'game/tests/verify_limestone_margin_stock.gd': ('LIMESTONE_MARGIN_QA ', 360),
    'game/tests/verify_spring_seep_stock.gd': ('SPRING_SEEP_QA ', 180),
    'game/tests/verify_halite_coast_stock.gd': ('HALITE_COAST_QA ', 180),
    'game/tests/verify_exact_source_area_workers.gd': ('EXACT_SOURCE_AREA_QA ', 180),
    'game/tests/verify_spring_salt_recipe_consumption.gd': ('SPRING_SALT_RECIPE_QA ', 120),
    'game/tests/verify_limestone_downstream.gd': ('LIMESTONE_DOWNSTREAM_QA ', 360),
    'game/tests/verify_village_kiln_roof_tile.gd': ('VILLAGE_KILN_ROOF_QA ', 360),
    'game/tests/verify_paid_kiln_sites.gd': ('PAID_KILN_SITES_QA ', 360),
    'game/tests/verify_city_selected_citizen_panel.gd': ('CITY_SELECTED_CITIZEN_PANEL_QA ', 360),
    'game/tests/verify_city_selected_citizen_profile.gd': ('CITY_SELECTED_CITIZEN_PROFILE_QA ', 360),
    'game/tests/verify_city_storage_discoverability.gd': ('CITY_STORAGE_DISCOVERABILITY_QA ', 360),
    'game/tests/verify_city_storage_local_haul.gd': ('CITY_STORAGE_LOCAL_HAUL_QA ', 360),
    'game/tests/verify_auxiliary_storage.gd': ('AUXILIARY_STORAGE_QA ', 360),
    'game/tests/verify_aux_supply_shops_session.gd': ('AUX_SUPPLY_SHOPS_SESSION_QA ', 360),
    'game/tests/verify_wood_sorting_yards_session.gd': ('WOOD_SORTING_YARDS_QA ', 360),
    'game/tests/verify_tailor_workshop_session.gd': ('TAILOR_WORKSHOP_SESSION_QA ', 360),
    'game/tests/verify_city_storage_local_haul_session.gd': ('CITY_STORAGE_LOCAL_HAUL_SESSION_QA ', 360),
    'game/tests/verify_city_storage_overview.gd': ('CITY_STORAGE_OVERVIEW_QA ', 360),
    'game/tests/verify_city_storage_overview_panel.gd': ('CITY_STORAGE_OVERVIEW_PANEL_QA ', 360),
    'game/tests/verify_city_storage_yard.gd': ('CITY_STORAGE_YARD_QA ', 360),
    'game/tests/verify_city_storage_yard_session.gd': ('CITY_STORAGE_YARD_SESSION_QA ', 360),
    'game/tests/verify_city_root_cellar.gd': ('CITY_ROOT_CELLAR_QA ', 360),
    'game/tests/verify_warehouse_material_trade.gd': ('WAREHOUSE_MATERIAL_TRADE_QA ', 500),
    'game/tests/verify_expanded_merchant_goods.gd': ('EXPANDED_MERCHANT_GOODS_QA ', 500),
    'game/tests/verify_player_material_trade.gd': ('PLAYER_MATERIAL_TRADE_QA ', 500),
    'game/tests/verify_pre_currency_barter.gd': ('PRE_CURRENCY_BARTER_QA ', 600),
    'game/tests/verify_public_notice_board.gd': ('PUBLIC_NOTICE_BOARD_QA ', 500),
    'game/tests/verify_census_guide_link.gd': ('CENSUS_GUIDE_LINK_QA ', 180),
    'game/tests/verify_common_paid_alias_guide.gd': ('COMMON_PAID_ALIAS_GUIDE_QA ', 180),
    'game/tests/verify_build_category_gate.gd': ('BUILD_CATEGORY_GATE_QA ', 360),
    'game/tests/verify_build_catalog_periodic_refresh.gd': ('BUILD_CATALOG_REFRESH_QA ', 420),
    'game/tests/verify_developer_exact_cards.gd': ('DEVELOPER_EXACT_CARDS_QA checks=46 failures=0', 120),
    'game/tests/verify_census_office.gd': ('CENSUS_OFFICE_QA ', 360),
    'game/tests/verify_manual_reserve_depot_session.gd': ('MANUAL_RESERVE_DEPOT_SESSION_QA ', 400),
    'game/tests/verify_manual_reserve_depot.gd': ('MANUAL_RESERVE_DEPOT_QA ', 300),
    'game/tests/verify_cobbler_workshop.gd': ('COBBLER_WORKSHOP_QA ', 400),
    'game/tests/verify_wood_tub_workshop.gd': ('WOOD_TUB_WORKSHOP_QA ', 400),
    'game/tests/verify_wood_tool_workshop.gd': ('WOOD_TOOL_WORKSHOP_QA ', 400),
    'game/tests/verify_glass_workshop.gd': ('GLASS_WORKSHOP_QA ', 400),
    'game/tests/verify_v1_paid_alias_admission.gd': ('V1_PAID_ALIAS_ADMISSION_QA ', 240),
    'game/tests/verify_segmented_raw_water_receiver.gd': ('SEGMENTED_RAW_RECEIVER_QA ', 300),
    'game/tests/verify_segmented_raw_receiver_session.gd': ('SEGMENTED_RAW_RECEIVER_SESSION_QA ', 400),
    'game/tests/verify_grain_elevator.gd': ('GRAIN_ELEVATOR_QA ', 300),
    'game/tests/verify_seed_bank.gd': ('SEED_BANK_QA ', 300),
    'game/tests/verify_seed_bank_session.gd': ('SEED_BANK_SESSION_QA ', 400),
    'game/tests/verify_grain_elevator_session.gd': ('GRAIN_ELEVATOR_SESSION_QA ', 400),
    'game/tests/verify_timber_raw_water_tank.gd': ('TIMBER_RAW_TANK_QA ', 360),
    'game/tests/verify_civic_information_offices.gd': ('CIVIC_INFORMATION_OFFICES_QA ', 360),
    'game/tests/verify_city_public_service_reports.gd': ('CITY_PUBLIC_SERVICE_REPORTS_QA ', 600),
    'game/tests/verify_city_targeted_care.gd': ('CITY_TARGETED_CARE_QA ', 600),
    'game/tests/verify_medical_reserve_variants.gd': ('MEDICAL_RESERVE_VARIANTS_QA ', 600),
    'game/tests/verify_city_memorial_ground.gd': ('CITY_MEMORIAL_GROUND_QA ', 600),
    'game/tests/verify_city_preventive_facilities.gd': ('CITY_PREVENTIVE_FACILITIES_QA ', 600),
    'game/tests/verify_commissioned_wrought_iron.gd': ('COMMISSIONED_WROUGHT_IRON_QA ', 500),
    'game/tests/verify_city_market_currency_session.gd': ('CITY_MARKET_CURRENCY_SESSION_QA ', 360),
    'game/tests/verify_city_trade_only_money_migrations.gd': ('CITY_TRADE_ONLY_MIGRATIONS_QA ', 360),
    'game/tests/verify_starter_market.gd': ('STARTER_MARKET_QA ', 450),
    'game/tests/verify_starter_market_distribution.gd': ('STARTER_MARKET_DISTRIBUTION_QA ', 177),
    'game/tests/verify_winnowing_yard.gd': ('WINNOWING_YARD_QA ', 360),
    'game/tests/verify_lime_material_chain.gd': ('LIME_CHAIN_QA ', 360),
    'game/tests/verify_pozzolanic_concrete.gd': ('POZZOLANIC_CONCRETE_QA ', 360),
    'game/tests/verify_recipe_crew_allocation.gd': ('RECIPE_CREW_ALLOCATION_QA ', 180),
    'game/tests/verify_project_crew_transfer.gd': ('PROJECT_CREW_TRANSFER_QA ', 180),
    'game/tests/verify_named_work_priority.gd': ('NAMED_WORK_PRIORITY_QA ', 180),
    'game/tests/verify_construction_material_priority.gd': ('CONSTRUCTION_MATERIAL_PRIORITY_QA ', 180),
    'game/tests/verify_construction_material_priority_session.gd': ('CONSTRUCTION_MATERIAL_PRIORITY_SESSION_QA ', 360),
    'game/tests/verify_construction_material_forecast.gd': ('CONSTRUCTION_MATERIAL_FORECAST_QA ', 240),
    'game/tests/verify_city_staffing_report.gd': ('CITY_STAFFING_REPORT_QA ', 180),
    'game/tests/verify_city_population_planning.gd': ('CITY_POPULATION_PLANNING_QA ', 180),
    'game/tests/verify_city_demographic_cohorts.gd': ('CITY_DEMOGRAPHIC_COHORTS_QA ', 360),
    'game/tests/verify_city_life_history.gd': ('CITY_LIFE_HISTORY_QA ', 180),
    'game/tests/verify_city_life_history_panel.gd': ('CITY_LIFE_HISTORY_PANEL_QA ', 240),
    'game/tests/verify_city_staffing_panel.gd': ('CITY_STAFFING_PANEL_QA ', 240),
    'game/tests/verify_crop_auto_harvest.gd': ('CROP_AUTO_HARVEST_QA ', 180),
    'game/tests/verify_crop_auto_harvest_session.gd': ('CROP_AUTO_HARVEST_SESSION_QA ', 180),
    'game/tests/verify_crop_auto_sow.gd': ('CROP_AUTO_SOW_QA ', 360),
    'game/tests/verify_crop_auto_sow_session.gd': ('CROP_AUTO_SOW_SESSION_QA ', 360),
    'game/tests/verify_precision_seed_research_session.gd': ('PRECISION_SEED_RESEARCH_LIVE_QA ', 600),
    'game/tests/verify_precision_wheat_residue.gd': ('PRECISION_WHEAT_QA ', 300),
    'game/tests/verify_crop_rotation.gd': ('CROP_ROTATION_QA ', 360),
    'game/tests/verify_wild_seed_search.gd': ('WILD_SEED_SEARCH_QA ', 360),
    'game/tests/verify_livestock_economy.gd': ('LIVESTOCK_ECONOMY_QA ', 360),
    'game/tests/verify_w08_adult_sex_mix.gd': ('W08_ADULT_SEX_MIX ', 90),
    'game/tests/verify_city_aromatic_process.gd': ('ASTRA_PROCESS_QA ', 600),
    "game/tests/verify_virtual_world.gd": ("VIRTUAL_WORLD_QA", 180),
    "game/tests/verify_virtual_500_world.gd": ("VIRTUAL_500_WORLD_QA", 180),
    'game/tests/verify_coordinate_save_boundaries.gd': ('COORDINATE_SAVE_BOUNDARIES_QA ', 600),
    "game/tests/verify_v1_roster_policy.gd": ("V1_ROSTER_QA", 120),
    "game/tests/verify_v1_virtual_fauna.gd": ("V1_VIRTUAL_FAUNA_QA", 300),
    "game/tests/verify_virtual_structure_markers.gd": ("VIRTUAL_STRUCTURE_MARKERS_QA checks=", 180),
    "game/tests/verify_virtual_region_state.gd": ("VIRTUAL_REGION_STATE_QA checks=", 90),
    "game/tests/verify_virtual_multimesh_buckets.gd": ("VIRTUAL_MULTIMESH_QA checks=", 90),
    "game/tests/benchmark_virtual_region_state.gd": ("VIRTUAL_REGION_BENCHMARK_QA scenarios=3 failures=0", 240),
    "game/tests/verify_nearest_geography.gd": ("NEAREST_GEOGRAPHY_QA checks=", 300),
    "game/tests/verify_project_supplies.gd": ("PROJECT_SUPPLIES_QA checks=", 180),
    "tests/verify_natural_pack_mesh_index.gd": ("NATURAL_PACK_MESH_INDEX",180),
    "tests/verify_prepared_world_map.gd": ("PREPARED_WORLD_MAP",240),
    "tests/verify_chunk_stream_priority.gd": ("CHUNK_STREAM_PRIORITY",240),
    "game/tests/verify_compatibility_light_budget.gd": ("COMPATIBILITY_LIGHT_BUDGET", 60),
    "tests/verify_physical_screen_geometry.gd": ("SCREEN_GEOMETRY: 56/56 checks passed", 90),
    "tests/verify_stretched_menu_touch.gd": ("STRETCHED_MENU_TOUCH: 30/30 checks passed", 90),
    "tests/verify_recipe_dependency_guide.gd": ("RECIPE_DEPENDENCY_GUIDE ", 300),
    "tests/verify_planet_overview_navigation.gd": ("PLANET_OVERVIEW_NAVIGATION ", 300),
    "game/tests/verify_managed_ledger_integrity.gd": ("MANAGED_LEDGER_INTEGRITY ", 180),
    "tests/verify_settlement_needs.gd": ("SETTLEMENT_NEEDS ", 300),
    "tests/verify_auto_graphics_quality.gd": ("AUTO_GRAPHICS_UNIT checks=36 failures=0", 90),
    "game/tests/verify_berry_cultivation_expiry.gd": ("BERRY_CULTIVATION_EXPIRY ", 360),
    "game/tests/verify_hand_irrigation.gd": ("HAND_IRRIGATION_QA ", 900),
    "game/tests/verify_berry_cultivation.gd": ("BERRY_CULTIVATION_QA ", 900),
    "game/tests/verify_berry_cultivation_projection.gd": ("BERRY_CULTIVATION_PROJECTION ", 300),
    "game/tests/verify_berry_cultivation_ui.gd": ("BERRY_CULTIVATION_UI ", 900),
    "tests/verify_local_basket_storage.gd": ("LOCAL BASKET QA checks=83 failures=0",300),
    "tests/verify_economy_overview.gd": ("ECONOMY_OVERVIEW checks=112 failures=0", 550),
    "tests/verify_connected_route_planning.gd": ("CONNECTED_ROUTE_QA checks=50 failures=0",320),
    "tests/verify_compact_site_review.gd": ("COMPACT_SITE_REVIEW checks=64 failures=0",600),
    "game/tests/verify_seed_crop8_projection.gd": ("SEED_CROP8_PROJECTION ", 300),
    "game/tests/verify_seed_stock_revision8.gd": ("SEED_STOCK8_QA ", 900),
    "game/tests/verify_seed_crop8_irrigation_union.gd": ("SEED_CROP8_IRRIGATION_UNION ", 600),
    "game/tests/verify_seed_stock8_ui.gd": ("SEED_STOCK8_UI ", 600),
    "tests/verify_cultivation.gd": ("CULTIVATION_QA checks=36 failures=0", 360),
    "tests/verify_cultivation_carcass_union.gd": ("CULTIVATION CARCASS UNION checks=16 failures=0", 360),
    "tests/verify_cultivation_projection.gd": ("CULTIVATION_PROJECTION_QA checks=9 failures=0", 240),
    "tests/verify_production.gd": ("PRODUCTION_QA:", 180),
    "tests/verify_additive_compatibility.gd": ("ADDITIVE_QA:", 120),
    "tests/verify_compatibility_cohorts.gd": ("COHORT_QA ", 300),
    "game/tests/verify_neolithic_dirt_road.gd": ("NEOLITHIC_ROAD_QA ", 240),
    "game/tests/verify_pedestrian_path.gd": ("PEDESTRIAN_PATH_QA ", 180),
    "game/tests/verify_construction.gd": ("SUMMARY ", 180),
    "game/tests/verify_live_placement_review.gd": ("LIVE_PLACEMENT_REVIEW ", 180),
    "game/tests/verify_construction_spatial_index.gd": ("CONSTRUCTION_SPATIAL ", 180),
    "game/tests/verify_station_expansion.gd": ("STATION_EXPANSION_CHECKS ", 240),
    "game/tests/verify_local_water_service.gd": ("WATER_QA ", 240),
    "game/tests/verify_bamboo_source.gd": ("BAMBOO_QA ", 300),
    "game/tests/verify_stone_age_bootstrap.gd": ("STONE_AGE_BOOTSTRAP ", 240),
    "game/tests/verify_rainwater_bootstrap.gd": ("REAL_RAIN_BOOTSTRAP ", 240),
    "game/tests/verify_regional_fuel_routes.gd": ("REGIONAL_FUEL_QA ", 240),
    "game/tests/verify_manual_craft_routes.gd": ("MANUAL_CRAFT_QA checks=178 failures=0", 240),
    "game/tests/verify_caldera_craft_routes.gd": ("CALDERA_CRAFT_QA checks=192 failures=0", 300),
    "game/tests/verify_camp_food_routes.gd": ("CAMP_FOOD_QA ", 600),
    "game/tests/verify_regional_recipe_routes.gd": ("REGIONAL_RECIPE_QA ", 600),
    "game/tests/verify_production_quota.gd": ("PRODUCTION_QUOTA_QA ", 600),
    "game/tests/verify_production_quota_reserve.gd": ("PRODUCTION_QUOTA_RESERVE_QA ", 600),
    "game/tests/verify_early_workplaces.gd": ("EARLY_WORKPLACES_QA ", 900),
    "game/tests/verify_late_regional_processing.gd": ("LATE_REGIONAL_PROCESSING_QA ", 900),
    "game/tests/verify_household_processing.gd": ("HOUSEHOLD_PROCESSING_QA ", 900),
    "game/tests/verify_processed_seed_cultivation.gd": ("PROCESSED_SEED_CULTIVATION_QA ", 1200),
    "game/tests/verify_processed_seed_irrigation_union.gd": ("PROCESSED_SEED_IRRIGATION_UNION_QA ", 900),
    "game/tests/verify_river_maintenance_workplace.gd": ("RIVER_MAINTENANCE_QA ", 900),
    "game/tests/verify_construction_material_plans.gd": ("MATERIAL_PLANS_QA ", 900),
    "game/tests/verify_starter_craft_routes.gd": ("STARTER_CRAFT_QA ", 360),
    "game/tests/verify_early_recipe_routes.gd": ("EARLY_ROUTE_QA ", 240),
    "tests/verify_site_vegetation_clearance.gd": ("CLEARANCE_QA ", 240),
    "tests/verify_occupied_vegetation.gd": ("OCCUPIED_VEGETATION ", 240),
    "tests/verify_natural_gathering.gd": ("GATHER_QA:", 240),
    "game/tests/verify_plant_harvest_chronology.gd": ("PLANT_HARVEST_CHRONOLOGY checks=29 failures=0", 360),
    "tests/verify_caldera_sources.gd": ("CALDERA_QA ", 240),
    "tests/verify_loose_sources.gd": ("LOOSE_QA:", 240),
    "game/tests/verify_selective_felling.gd": ("SELECTIVE_FELLING_QA ", 180),
    "game/tests/verify_loose_chronology.gd": ("LOOSE_CHRONOLOGY checks=20 failures=0", 360),
    "tests/verify_reed_pool.gd": ("REED POOL QA ", 240),
    "tests/verify_plant_ecology.gd": ("PLANT_ECOLOGY_QA:", 240),
    "game/tests/verify_supplemental_flora.gd": ("SUPPLEMENTAL_FLORA_QA ", 360),
    "game/tests/verify_woodland_flora_revision2.gd": ("WOODLAND_REV2_QA ", 600),
    "game/tests/verify_regional_flora_revision3.gd": ("REGIONAL_FLORA3_QA ", 900),
    "game/tests/verify_forest_stock_flora_revision5.gd": ("FOREST_STOCK5_QA ", 900),
    "game/tests/verify_raw_stock_flora_revision6.gd": ("RAW_STOCK6_QA ", 900),
    "game/tests/verify_floating_stock_flora_revision7.gd": ("FLOATING7_QA ", 900),
    "game/tests/verify_floating_stock_flora_weather.gd": ("FLOATING7_WEATHER ", 300),
    "game/tests/verify_wild_stock_flora_revision4.gd": ("WILD_STOCK4_QA ", 900),
    "game/tests/verify_animal_proximity.gd": ("ANIMAL PROXIMITY ", 240),
    "game/tests/verify_animal_ecology.gd": ("ANIMAL ECOLOGY ", 240),
    "game/tests/verify_managed_duck_care.gd": ("MANAGED_DUCK_CARE actual checks=", 900),
    "game/tests/verify_managed_duck_care_expiry.gd": ("MANAGED_DUCK_CARE_EXPIRY ", 900),
    "game/tests/verify_animal_survival_integrity.gd": ("ANIMAL SURVIVAL QA ", 180),
    "game/tests/verify_carcass_restore_integrity.gd": ("CARCASS RESTORE INTEGRITY 27 checks; 0 failures", 180),
    "game/tests/verify_carcass_collection.gd": ("CARCASS COLLECTION QA 49 checks; 0 failures", 240),
    "game/tests/verify_live_identity.gd": ("LIVE_IDENTITY checks=20 errors=0", 360),
    "game/tests/test_lifecycle.gd": ("lifecycle checks passed", 180),
    "game/tests/verify_juvenile_expansion.gd": ("JUVENILE EXPANSION ", 180),
    "game/tests/verify_living_ecology.gd": ("LIVING ECOLOGY FAILURES=", 240),
    "game/tests/verify_ecology_archive.gd": ("ARCHIVE_QA ", 360),
    "game/tests/verify_archive_lineage.gd": ("ARCHIVE_LINEAGE ", 240),
    "game/tests/verify_long_calendar.gd": ('"simulated_days":365', 600),
    "game/tests/verify_originai_calendar_chronology.gd": ("DISTRICT_CALENDAR_FIX ", 240),
    "game/tests/verify_recipe_workflow.gd": ("RECIPE WORKFLOW:", 300),
    "game/tests/verify_recipe_guide_refresh.gd": ("RECIPE_GUIDE_REFRESH_QA checks=53 failures=0", 240),
    "game/tests/verify_resource_route_refresh.gd": ("RESOURCE_ROUTE_REFRESH_QA checks=33 failures=0", 240),
    "game/tests/verify_reference_route.gd": ("REFERENCE_ROUTE_QA checks=33 failures=0", 300),
    "game/tests/verify_season_growth.gd": ("SEASON_QA ", 240),
    "game/tests/verify_solar.gd": ("SOLAR QA ", 60),
    "game/tests/verify_weather_visual.gd": ("WEATHER VISUAL ", 240),
    "game/tests/verify_save_recovery.gd": ("SAVE_RECOVERY_QA ", 240),
    "game/tests/verify_city_legacy_migrations.gd": ("CITY_LEGACY_MIGRATION_QA ", 360),
    "game/tests/verify_visible_maple.gd": ("MAPLE FIX VERIFIED:", 240),
    "tests/test_main_menu.gd": ("PASS menu:", 90),
    "tests/test_world_menu_controller.gd": ("PASS menu bridge:", 90),
    "tests/verify_quality.gd": ("QUALITY_TESTS ", 90),
    "game/tests/verify_instance_count.gd": ("INSTANCE_COUNT ", 240),
    "tests/verify_living_projection_regression.gd": ("LIVING_PROJECTION_TESTS ", 240),
    "game/tests/verify_environment_palette.gd": ("ENVIRONMENT_PALETTE_TESTS ", 240),
    "tests/verify.gd": ("FAILURES=0", 240),
    "tests/verify_extra.gd": ("EXTRA FAILURES=0", 240),
    "tests/verify_environment.gd": ("ENVIRONMENT FAILURES=0", 240),
    "tests/verify_environment_distribution.gd": ("DISTRIBUTION PASS", 240),
    "tests/verify_planet_atlas.gd": ("ATLAS_QA ", 240),
    "tests/verify_geography_build_performance.gd": ("GEOGRAPHY_BUILD_QA ", 240),
}
SCENE = {
    "game/tests/verify_new_game_difficulty.gd": ("NEW_GAME_DIFFICULTY_QA ", 480),
    "game/tests/verify_climate_scenarios.gd": ("CLIMATE_SCENARIO_QA ", 480),
    "game/tests/verify_suggested_world_starts.gd": ("SUGGESTED_WORLD_STARTS_QA ", 480),
    "game/tests/verify_virtual_game_entry.gd": ("VIRTUAL_GAME_ENTRY_QA", 600),
    "game/tests/verify_v1_build_catalog.gd": ("V1_BUILD_CATALOG_QA checks=", 360),
    "game/tests/verify_housing_redevelopment.gd": ("HOUSING_APPEARANCE_QA checks=", 360),
    "game/tests/benchmark_city_building_perf.gd": ("CITY_BUILDING_PERFORMANCE_QA checks=", 360),
    "game/tests/verify_building_static_batch.gd": ("BUILDING_STATIC_BATCH_QA checks=", 90),
    "game/tests/verify_regional_chart.gd": ("REGIONAL_CHART_QA checks=", 180),
    "game/tests/verify_colony_catalog.gd": ("COLONY_BUILD_QA checks=", 360),
    "game/tests/verify_terrain_surface.gd": ("TERRAIN SURFACE checks=952 failures=0", 240),
    "game/tests/verify_terrain_geometry.gd": ("TERRAIN GEOMETRY checks=3685 failures=0", 240),
    "tests/verify_assets.gd": ("ASSET FAILURES=0", 180),
    "tests/verify_environment_assets.gd": ("ENVIRONMENT ASSETS ", 240),
    "tests/verify_vegetation.gd": ("VEGETATION_QA:", 180),
    "tests/verify_flora_lod_policy.gd": ("FLORA_LOD_POLICY ", 300),
    "tests/verify_measured_canopy_roles.gd": ("TOP8_CANOPY_POLICY_QA ", 300),
    "tests/verify_decoration_batch_budget.gd": ("DECORATION BATCH BUDGET ", 120),
    "tests/verify_flora_lod_live.gd": ("FLORA_LOD_LIVE ", 360),
    "tests/verify_plant_phenology.gd": ("PHENOLOGY_QA ", 240),
    "tests/verify_water_surface.gd": ("WATER SURFACE ", 240),
    "tests/verify_world_effects.gd": ("WORLD EFFECTS checks=151 failures=0", 240),
    "game/tests/verify_motion_live_registry.gd": ("MOTION_LIVE_REGISTRY_TESTS ", 120),
    "game/tests/verify_building_ticket_regression.gd": ("BUILDING_TICKET_TESTS ", 240),
    "game/tests/verify_failed_presenter_tickets.gd": ("mode=patched genuine_loader_failures=4", 90),
    "game/tests/verify_local_building_view_query.gd": ("LOCAL_BUILDING_VIEW_QUERY ", 240),
    "game/tests/verify_cross_owner_view_binding.gd": ("CROSS_OWNER_VIEW_BINDING ", 240),
    "game/tests/verify_building_view_boundary.gd": ("BUILDING_VIEW_BOUNDARY ", 240),
    "game/tests/verify_construction_clarity.gd": ("CONSTRUCTION CLARITY ", 240),
    "game/tests/verify_construction_visual_work.gd": ("CONSTRUCTION_VISUAL_WORK_QA ", 240),
    "game/tests/verify_living_view_boundary.gd": ("LIVING_VIEW_BOUNDARY ", 240),
    "game/tests/verify_production_view_boundary.gd": ("PRODUCTION_VIEW_QA ", 300),
    "game/tests/verify_cardinal_orientation.gd": ("CARDINAL_ORIENTATION ", 240),
    "game/tests/verify_resource_icons.gd": ("RESOURCE ICON QA ", 180),
    "game/tests/verify_exact_stock_icon_expansion.gd": ("EXACT_STOCK_ICON_QA ", 180),
    "game/tests/verify_active_construction_icons.gd": ("ACTIVE CONSTRUCTION ICONS ", 180),
    "game/tests/verify_early_stock_profiles.gd": ("EARLY_STOCK_PROFILES ", 180),
    "game/tests/verify_asset_profiles.gd": ("PROFILE_CHECKS ", 300),
    "game/tests/verify_geographic_profile.gd": ("GEOGRAPHIC_PROFILE ", 300),
    "game/tests/verify_geology_asset_profiles.gd": ("GEOLOGY_ASSET_PROFILE_CHECKS ", 120),
    "game/tests/verify_common_advanced_building_profiles.gd": ("COMMON_ADVANCED_BUILDING_PROFILE_QA ", 180),
    "game/tests/verify_priority_building_asset_profiles.gd": ("PRIORITY_BUILDING_PROFILE_QA ", 180),
    "game/tests/verify_flora_profile_truth.gd": ("FLORA_PROFILE_TRUTH ", 180),
    "game/tests/verify_animal_asset_profiles.gd": ("ANIMAL_ASSET_PROFILE_CHECKS ", 180),
    "game/tests/verify_utility_asset_profiles.gd": ("UTILITY_ASSET_PROFILE_CHECKS ", 120),
    "game/tests/verify_lazy_world_guide.gd": ("LAZY_GUIDE ", 120),
    "game/tests/verify_shared_icon_lifetime.gd": ("SHARED_ICON_LIFETIME ", 300),
    "game/tests/verify_civilian_profiles.gd": ("CIVILIAN_PROFILE_GODOT_PASS ", 120),
    "game/tests/verify_food_profiles.gd": ("FOOD_STOCK_PROFILES_GODOT_PASS ", 120),
    "game/tests/verify_botanical_seed_stock_profiles.gd": ("BOTANICAL_SEED_STOCK_PROFILES_QA checks=26 failures=0", 180),
    "game/tests/verify_wild_feather_stock_profile.gd": ("WILD_FEATHER_STOCK_PROFILES_QA checks=14 failures=0",180),
    "game/tests/verify_new_civilian_art_profiles.gd": ("NEW_CIVILIAN_ART_PROFILES ", 120),
    "game/tests/verify_growth_visual.gd": ("GROWTH VISUAL ", 240),
    "game/tests/verify_animal_water_visual.gd": ("AQUATIC_VISUAL_QA ", 300),
    "game/tests/verify_animal_render_motion.gd": ("ANIMAL_RENDER_MOTION_QA ", 300),
    "game/tests/verify_live_animal_render_clock.gd": ("LIVE_ANIMAL_RENDER_CLOCK ", 300),
    "game/tests/verify_actual_aquatic_projection.gd": ("ACTUAL_AQUATIC_PROJECTION ", 300),
    "game/tests/verify_juvenile_care.gd": ("JUVENILE_CARE ", 240),
    "game/scripts/test_animal_animation_integration.gd": ("ANIMAL_INTEGRATION_RESULT ", 900),
    "game/scripts/test_juvenile_animation_integration.gd": ("JUVENILE_INTEGRATION_RESULT ", 600),
    "game/tests/verify_independent_session.gd": ("INDEPENDENT QA ", 300),
    "game/tests/verify_living_preview.gd": ("LIVE CALENDAR ", 300),
    "tests/verify_preview.gd": ("PREVIEW PASS ", 300),
    "game/tests/verify_actual_atlas_bridge.gd": ("ACTUAL ATLAS BRIDGE ", 300),
    "game/tests/verify_real_menu_bridge.gd": ("REAL MENU BRIDGE ", 360),
    "game/tests/verify_real_camera_gestures.gd": ("REAL_CAMERA_GESTURES ", 300),
    "game/tests/verify_real_bamboo_gather_ui.gd": ("BAMBOO_UI_QA ", 300),
    "game/tests/verify_real_gather_feedback.gd": ("GATHER_FEEDBACK_QA ", 300),
    "game/tests/verify_managed_duck_care_ui.gd": ("MANAGED_DUCK_CARE_UI ", 900),
    "game/tests/verify_wildlife_observations.gd": ("WILDLIFE_OBSERVATIONS ", 900),
    "game/tests/verify_wildlife_shed_feather.gd": ("WILDLIFE_SHED_FEATHER ", 900),
    "game/tests/verify_real_neolithic_dirt_road.gd": ("REAL_NEOLITHIC_DIRT_ROAD ", 360),
    "game/tests/verify_real_pedestrian_path.gd": ("REAL_PEDESTRIAN_PATH ", 360),
    "game/tests/verify_real_site_clearance_ui.gd": ("REAL_SITE_CLEARANCE_UI ", 360),
    "game/tests/verify_real_live_placement_touch.gd": ("REAL_LIVE_PLACEMENT_TOUCH ", 360),
    "game/tests/verify_real_rainwater_ui.gd": ("REAL_RAINWATER_UI ", 360),
    "game/tests/verify_real_recovery_ui.gd": ("ACTUAL RECOVERY UI ", 360),
    "game/tests/verify_async_world_menu.gd": ("ASYNC_WORLD_MENU ", 900),
    "game/tests/verify_legacy_flora_menu.gd": ("LEGACY_FLORA_MENU_QA ", 900),
    "game/tests/verify_published_flora1_menu.gd": ("PUBLISHED_FLORA1_MENU_QA ", 900),
    "game/tests/verify_woodland_flora2_menu.gd": ("WOODLAND_FLORA2_MENU_QA ", 900),
    "game/tests/verify_woodland_flora_ui.gd": ("WOODLAND_FLORA2_UI ", 600),
    "game/tests/verify_regional_flora_ui.gd": ("REGIONAL_FLORA3_UI ", 600),
    "game/tests/verify_forest_stock_flora_ui.gd": ("FOREST_STOCK5_UI ", 600),
    "game/tests/verify_raw_stock_flora_ui.gd": ("RAW_STOCK6_UI ", 600),
    "game/tests/verify_floating_stock_flora_ui.gd": ("FLOATING7_UI ", 600),
    "game/tests/verify_wild_stock_flora_ui.gd": ("WILD_STOCK4_UI ", 600),
    "game/tests/verify_supplemental_flora_ui.gd": ("SUPPLEMENTAL_FLORA_UI ", 600),
    "tests/test_workbench_theme.gd": ("WORKBENCH_THEME ", 300),
    "tests/verify_world_hud_layout.gd": ("WORLD HUD LAYOUT ", 300),
    "tests/verify_mobile_workshop_navigation.gd": ("MOBILE WORKSHOP NAVIGATION", 300),
    "tests/verify_world_setup_preview.gd": ("WORLD_SETUP_PREVIEW_QA ", 180),
    "game/tests/verify_map_setup_live.gd": ("MAP_SETUP_LIVE_QA ", 600),
    "tests/test_city_audio_director.gd": ("CITY_AUDIO_QA ", 180),
    "tests/verify_premium_mobile_menu.gd": ("PREMIUM MOBILE MENU", 240),
    "tests/verify_scenic_menu_loading.gd": ("SCENIC_MENU_LOADING_QA checks=68 failures=0", 90),
    "tests/verify_home_touch_density.gd": ("HOME_TOUCH_DENSITY_QA checks=165 failures=0", 90),
    "tests/verify_menu_lazy_setup.gd": ("MENU_LAZY_SETUP_QA ", 120),
    "tests/verify_vegetation_projection.gd": ("VEGETATION_PROJECTION_QA ", 60),
    "tests/verify_world_select_navigation.gd": ("WORLD_SELECT_NAV checks=146 failures=0",360),
    "game/tests/verify_dedicated_campus_visuals.gd": ("CAMPUS_DEDICATED_VISUALS", 240),
    "game/tests/verify_frame_observation.gd": ("FRAME_OBSERVATION ", 180),
}
# Never execute helper scripts as suites: these generate fixtures, benchmarks,
# or QA exports. Their results are not general regression acceptance gates.
EXCLUDED = {"tests/setup_world_stub.gd","game/tests/verify_ore_weathering_workers.gd","game/tests/city_test_historical_wallets.gd","game/tests/city_stock_icon_compaction_fixture.gd","tests/stub_world.gd", "tests/counting_plant_ecology.gd",
            "tests/benchmark_planet_atlas.gd", "tests/benchmark_production.gd",
    "tests/measure_flora_lod_regions.gd",
    "tests/benchmark_supplemental_flora.gd",
    "tests/benchmark_woodland_flora_revision2.gd",
    "tests/fixtures/generate_flora_revision1_fixture.gd",
    "tests/benchmark_decoration_startup.gd",
    "game/tests/benchmark_animal_proximity.gd",
            "tests/build_compatibility_manifest.gd", "tests/export_environment_gallery.gd",
            "tests/export_world_evidence.gd", "game/tests/repro_visible_maple.gd",
            # Required by android-integrated.yml after both extensions and
            # the stage-only instrumentation have been installed; not an
            # independent-app regression or silently skipped workflow check.
            "tests/verify_integrated_native_probe_host.gd",
            "tests/verify_preview_map_probe_host.gd"}
# Native workforce is an opt-in runtime built from OriginAI; the independent
# app can be tested without it. Native suites remain explicitly classified and
# run in --suite native or complete (never reported as passed by all-independent).
NATIVE = {
    "game/tests/verify_originai_workforce.gd": ("WORKFORCE_OK ", 300),
    "game/tests/verify_originai_magic.gd": ("CAMPUS_OK ", 300),
    "game/tests/verify_originai_full_session.gd": ("FULL_SESSION_DISTRICT_NATIVE ", 300),
}
INDEPENDENT = {**CORE, **SCENE}
ALL = {**INDEPENDENT, **NATIVE}
SUITES = {"all": INDEPENDENT, "core": CORE, "scene": SCENE, "native": NATIVE, "complete": ALL}
NATIVE_FILES = ("native/workforce/workforce.gdextension",
                "native/workforce/libworkforce.so", "native/workforce/liboriginai.so")

def missing_native_files(project: Path, selected: list[str]) -> list[str]:
    if not (set(selected) & set(NATIVE)):
        return []
    return [rel for rel in NATIVE_FILES if not (project/rel).is_file()
            or (project/rel).stat().st_size <= 0]
# Exact external developer evidence required by a suite, not app runtime.
# Copy only this fixed file from the project's authorized repository sibling
# into the isolated output sibling, and hash it with all other inputs.
EXTERNAL_EVIDENCE = {
    "game/tests/verify_active_construction_icons.gd":
        ("assets/qa/active_construction_profiles_001_manifest.json",),
    "game/tests/verify_dedicated_campus_visuals.gd":
        ("docs/assets/dedicated_campus_exteriors_manifest.json",
         "docs/assets/dedicated_campus_exteriors_icon_manifest.json"),
}

# This deliberately missing .tscn fixture emits precise loader diagnostics.
# No general "Parse Error" or "failed loading" exceptions. Exact expected
# counts reflect the four independently injected failed tickets on Godot 4.8.
EXPECTED = {
    "game/tests/verify_failed_presenter_tickets.gd": {
        "ERROR: Cannot open file 'user://originfall_qa_intentionally_absent.tscn'.": 4,
        "ERROR: Failed loading resource: user://originfall_qa_intentionally_absent.tscn.": 4,
        "ERROR: user://originfall_qa_broken_preview_scene.tscn:3 - Parse Error: [ext_resource] referenced non-existent resource at: user://originfall_qa_intentionally_absent.tscn.": 8,
        "ERROR: Failed loading resource: user://originfall_qa_broken_preview_scene.tscn.": 4,
    }
}
# Engine script error, error, warning and explicit test failures are retained.
# Stack detail stays in raw logs, no substring suppression.
DIAG = re.compile(r"^\s*(?:SCRIPT ERROR:|ERROR:|WARNING:|FATAL:|FAIL(?:\s|:)|FAILURE(?:\s|:))")
ANSI = re.compile(r"\x1b\[[0-?]*[ -/]*[@-~]")

def sha256(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as f:
        while data := f.read(1024 * 1024):
            h.update(data)
    return h.hexdigest()

def classify(path: Path, script: str, marker: str, code: int | None,
             timed_out: bool) -> dict:
    raw = path.read_text(encoding="utf-8", errors="replace")
    lines = [ANSI.sub("", s).strip() for s in raw.splitlines()]
    diagnostics = collections.Counter(line for line in lines if DIAG.match(line))
    expected = EXPECTED.get(script, {})
    matched = {line: min(count, diagnostics.get(line, 0)) for line, count in expected.items()}
    unexpected = {line: count-matched.get(line, 0)
                  for line, count in diagnostics.items() if count > matched.get(line, 0)}
    missing = {line: count-matched[line] for line, count in expected.items() if matched[line] < count}
    found = any(marker in line for line in lines) if marker else True
    nonzero_counters = [line for line in lines if re.search(
        r'\b(?:failures|failed|errors)"?\s*[:= ]\s*[1-9][0-9]*', line, re.I)]
    ok = code == 0 and not timed_out and found and not unexpected and not missing and not nonzero_counters
    return {"status": "pass" if ok else ("timeout" if timed_out else "fail"),
            "exit_code":code,"completion_marker":marker,"marker_observed":found,
            "unexpected_diagnostics":unexpected,"expected_diagnostics_observed":matched,
            "expected_diagnostics_missing":missing,"nonzero_failure_counters":nonzero_counters,
            "log_bytes":path.stat().st_size,"log_sha256":sha256(path)}

def isolated_env(home: Path) -> dict[str, str]:
    env = os.environ.copy()
    for key, sub in [("XDG_DATA_HOME","data"), ("XDG_CONFIG_HOME","config"), ("XDG_CACHE_HOME","cache"),
                     ("XDG_STATE_HOME","state"), ("XDG_RUNTIME_DIR","runtime"), ("HOME","home"), ("TMPDIR","tmp")]:
        p = home/sub
        p.mkdir(parents=True,exist_ok=False,mode=0o700)
        env[key] = str(p)
    # This is a host regression, not an Android export or connected-device
    # operation. Remove inherited SDK location from the editor environment.
    sdk_paths={env.get(k, "") for k in ("ANDROID_HOME","ANDROID_SDK_ROOT")} - {""}
    for k in ("ANDROID_HOME","ANDROID_SDK_ROOT","ANDROID_NDK_HOME","ADB_SERVER_SOCKET","CONSTRUCTION_ICON_QA"):
        env.pop(k,None)
    env["PATH"]=os.pathsep.join(p for p in env.get("PATH","").split(os.pathsep)
                                if not any(p==sdk or p.startswith(sdk+os.sep) for sdk in sdk_paths))
    return env

def signal_group(process: subprocess.Popen, sig: int) -> None:
    try:
        os.killpg(process.pid,sig)
    except ProcessLookupError:
        pass  # child exited between wait and signal

class ProcessSupervisor:
    """Own every spawned session, including cancellation during parallel work."""
    def __init__(self):
        self.lock=threading.Lock()
        self.active=set()
        self.cancelled=False

    def start(self,args,cwd,env,handle):
        with self.lock:
            if self.cancelled:raise InterruptedError("runner cancelled")
            p=subprocess.Popen(args,cwd=cwd,env=env,stdout=handle,stderr=subprocess.STDOUT,start_new_session=True)
            self.active.add(p)
            return p

    def reap(self,process):
        with self.lock:
            # A helper can survive its leader. Always close the owned group
            # before releasing it from the supervisor, even on a clean exit.
            signal_group(process,signal.SIGKILL)
            self.active.discard(process)

    def cancel(self):
        with self.lock:
            self.cancelled=True
            for p in self.active:signal_group(p,signal.SIGKILL)


def run_command(args: list[str], cwd: Path, env: dict, log: Path, seconds: float,
                supervisor=None) -> tuple[int | None,bool,float]:
    start=time.monotonic()
    timed=False
    supervisor=supervisor or ProcessSupervisor()
    with log.open("wb") as handle:
        process=supervisor.start(args,cwd,env,handle)
        try:
            code=process.wait(timeout=seconds)
        except subprocess.TimeoutExpired:
            timed=True
            signal_group(process,signal.SIGTERM)
            try:code=process.wait(timeout=5)
            except subprocess.TimeoutExpired:
                signal_group(process,signal.SIGKILL)
                code=process.wait()
        except BaseException:
            signal_group(process,signal.SIGKILL)
            process.wait()
            raise
        finally:
            supervisor.reap(process)
    return code,timed,round(time.monotonic()-start,3)


def imported_tree_identity(root: Path) -> dict:
    """Independent exact byte receipt for every regular imported-project file."""
    h=hashlib.sha256();count=0;size=0
    for p in sorted(root.rglob("*")):
        if p.is_symlink():raise ValueError("imported worker tree unexpectedly contains symlink: "+str(p))
        if not p.is_file():continue
        n=p.stat().st_size
        row=[p.relative_to(root).as_posix(),n,sha256(p)]
        h.update((json.dumps(row,separators=(",",":"))+"\n").encode())
        count+=1;size+=n
    return {"files":count,"bytes":size,"sha256":h.hexdigest()}


MAX_WORKERS = 20
# Conservative workstation-only guard, not a measured Android memory budget.
WORKER_RAM_BYTES = 2 * 1024**3
HOST_RESERVE_BYTES = 1024**3

def host_capacity(output: Path) -> dict:
    """Snapshot resources before duplicating imported trees; no optimistic guesses."""
    try:
        cpus=len(os.sched_getaffinity(0))
    except (AttributeError,OSError):
        cpus=os.cpu_count() or 1
    available=None
    try:
        for line in Path("/proc/meminfo").read_text().splitlines():
            if line.startswith("MemAvailable:"):
                available=int(line.split()[1])*1024
                break
    except (OSError,ValueError,IndexError):
        pass
    # Container limits can be lower than Linux host MemAvailable.
    for maximum,current in (
        ("/sys/fs/cgroup/memory.max","/sys/fs/cgroup/memory.current"),
        ("/sys/fs/cgroup/memory/memory.limit_in_bytes","/sys/fs/cgroup/memory/memory.usage_in_bytes"),
    ):
        try:
            cap=Path(maximum).read_text().strip()
            if cap!="max":
                remaining=max(0,int(cap)-int(Path(current).read_text().strip()))
                available=remaining if available is None else min(available,remaining)
        except (OSError,ValueError):
            continue
    return {"cpu_count":max(1,cpus),"available_ram_bytes":available,
            "free_disk_bytes":shutil.disk_usage(output).free}

def worker_plan(requested: int, parallel_tests: int, snapshot_bytes: int, capacity: dict) -> dict:
    """Choose a safe upper bound, reserving host RAM and disk for logs and processes."""
    ram=capacity["available_ram_bytes"]
    ram_cap=max(1,(ram-HOST_RESERVE_BYTES)//WORKER_RAM_BYTES) if ram is not None else 1
    disk_cap=1+max(0,(capacity["free_disk_bytes"]-HOST_RESERVE_BYTES)//max(1,snapshot_bytes))
    caps={"request":requested,"parallel_tests":max(1,parallel_tests),
          "cpu":max(1,capacity["cpu_count"]),"ram":ram_cap,"disk":disk_cap}
    return {"requested":requested,"effective":max(1,min(caps.values())),
            "caps":caps,**capacity,"snapshot_copy_bytes":snapshot_bytes,
            "per_worker_ram_reserve_bytes":WORKER_RAM_BYTES,
            "host_reserve_bytes":HOST_RESERVE_BYTES}

def largest_parallel_wave(selected, mobile_script):
    biggest=current=0
    for script in selected:
        if script==mobile_script:current=0
        else:
            current+=1;biggest=max(biggest,current)
    return biggest

def prepare_worker(snapshot: Path, output: Path, external: list[dict], number: int=2,
                   expected: dict | None=None) -> tuple[Path,dict]:
    """Copy already imported exact project and read-only evidence independently."""
    if not 2<=number<=MAX_WORKERS:raise ValueError("invalid worker number")
    parent=output/f"worker-{number}";parent.mkdir()
    dest=parent/"project"
    expected=expected if expected is not None else imported_tree_identity(snapshot)
    shutil.copytree(snapshot,dest,symlinks=False)
    actual=imported_tree_identity(dest)
    if actual!=expected:raise ValueError("imported worker copy differs from verified snapshot")
    for row in external:
        src=output/row["path"];dst=parent/row["path"]
        dst.parent.mkdir(parents=True,exist_ok=True)
        shutil.copyfile(src,dst)
        if sha256(dst)!=row["sha256"]:raise ValueError("worker external evidence SHA mismatch")
    return dest,expected


def execute_tests(selected, stages, mobile, mobile_script, output, godot, timeout_factor,
                  supervisor, record):
    """Bounded one-process-per-stage scheduler. Publish original selection order.

    Mobile runs alone at its original index. No worker shares a writable project
    or per-test XDG. Only the main thread publishes summaries/console rows.
    """
    completed={}
    next_report=1
    def publish(index,row):
        nonlocal next_report
        completed[index]=row
        while next_report in completed:
            record(next_report,completed.pop(next_report))
            next_report+=1

    def run_one(index,script,stage):
        name=f"{index:02d}-{Path(script).stem}"
        log=output/(name+".log")
        if not (stage/script).is_file():
            return {"script":script,"status":"missing","exit_code":None}
        marker,timeout=ALL[script]
        cmd=[str(godot),"--headless","--path",str(stage),"--script",script]
        home=output/(name+"-xdg")
        code,timed,elapsed=run_command(cmd,stage,isolated_env(home),log,timeout*timeout_factor,supervisor)
        row=classify(log,script,marker,code,timed)
        row.update({"script":script,"command":cmd,"elapsed_seconds":elapsed,"timeout_seconds":timeout*timeout_factor,
                    "log":log.name,"xdg":home.name})
        return row

    def wave(items):
        if len(stages)==1:
            for index,script in items:publish(index,run_one(index,script,stages[0]))
            return
        # Dynamic stage assignment, never two tests in one stage at once.
        todo=iter(items);pool=concurrent.futures.ThreadPoolExecutor(max_workers=len(stages))
        active={}
        def submit(stage):
            item=next(todo,None)
            if item is not None:
                i,script=item
                active[pool.submit(run_one,i,script,stage)]=(i,stage)
        try:
            for stage in stages:submit(stage)
            while active:
                done,_=concurrent.futures.wait(active,return_when=concurrent.futures.FIRST_COMPLETED)
                for future in sorted(done,key=lambda f:active[f][0]):
                    i,stage=active.pop(future)
                    publish(i,future.result())
                    submit(stage)
        except BaseException:
            supervisor.cancel()
            for future in active:future.cancel()
            raise
        finally:pool.shutdown(wait=True,cancel_futures=True)

    batch=[]
    for i,script in enumerate(selected,1):
        if script==mobile_script:
            wave(batch);batch=[]
            publish(i,run_one(i,script,mobile))
        else:batch.append((i,script))
    wave(batch)
    if completed or next_report!=len(selected)+1:raise RuntimeError("regression result ordering incomplete")

def write_json(path: Path, data: dict) -> None:
    temp=path.with_suffix(".tmp")
    temp.write_text(json.dumps(data,indent=2,sort_keys=True)+"\n",encoding="utf-8")
    temp.replace(path)

def copy_external_evidence(project: Path, output: Path, selected: list[str]) -> list[dict]:
    paths=sorted({path for script in selected for path in EXTERNAL_EVIDENCE.get(script,())})
    rows=[]
    for rel in paths:
        source=project.parent/rel
        if source.is_symlink() or not source.is_file() or source.stat().st_size<=0 or source.stat().st_size>2*1024*1024:
            raise ValueError("required canonical test evidence missing/invalid: "+rel)
        if project.parent not in source.resolve().parents:
            raise ValueError("canonical test evidence leaves repository: "+rel)
        destination=output/rel
        destination.parent.mkdir(parents=True,exist_ok=True)
        source_hash=sha256(source)
        shutil.copyfile(source,destination)
        if sha256(destination)!=source_hash:
            raise ValueError("external evidence changed during snapshot: "+rel)
        rows.append({"path":rel,"bytes":destination.stat().st_size,"sha256":source_hash})
    return rows

def main() -> int:
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--mobile-project",type=Path,help="Isolated checked V1 stage for the Android-only LOD regression")
    parser.add_argument("--project",required=True,type=Path,help="already staged Godot project, assets included")
    parser.add_argument("--godot",required=True,type=Path)
    parser.add_argument("--output",required=True,type=Path,help="new directory outside the input project")
    parser.add_argument("--suite",choices=list(SUITES),default="all",help="all = independent only; complete = independent + native (requires compiled host bridge)")
    parser.add_argument("--only",action="append",choices=sorted(ALL),help="choose explicit tests; repeat")
    parser.add_argument("--timeout-factor",type=float,default=1.0)
    parser.add_argument("--workers",type=int,choices=range(1,MAX_WORKERS+1),default=1,help="opt-in up to 20 isolated workers, conservatively capped by CPU/RAM/disk; default serial")
    parser.add_argument("--source-label",default="local staged snapshot (not immutable remote verification)")
    args=parser.parse_args()
    project=args.project.resolve()
    output=args.output.resolve()
    godot=args.godot.resolve()
    if output==project or project in output.parents or output.exists():
        parser.error("--output must be a new directory outside --project")
    if not (project/"project.godot").is_file() or not godot.is_file() or not os.access(godot,os.X_OK):
        parser.error("staged project.godot and executable Godot required")
    if not 0.25<=args.timeout_factor<=4:
        parser.error("--timeout-factor must be within 0.25..4")
    selected=list(dict.fromkeys(args.only or SUITES[args.suite]))
    missing_native=missing_native_files(project,selected)
    if missing_native:
        parser.error("native suite requires staged host bridge: "+", ".join(missing_native))
    output.mkdir(parents=True)
    supervisor=ProcessSupervisor()
    def terminate(_sig,_frame):raise KeyboardInterrupt("runner terminated")
    previous_sigterm=signal.signal(signal.SIGTERM,terminate)
    summary={"schema":1,"source_label":args.source_label,"project":str(project),
             "godot":str(godot),"godot_sha256":sha256(godot),"selected":selected,
             "not_selected":sorted(set(ALL)-set(selected)),"excluded_helpers":sorted(EXCLUDED),
             "native_not_selected":sorted(set(NATIVE)-set(selected)),"native_selected":sorted(set(NATIVE)&set(selected)),
             "results":[],"workers":args.workers,"status":"in_progress","scope":"Linux host Godot; not Android runtime or FPS evidence"}
    result_path=output/"summary.json"
    write_json(result_path,summary)
    try:
        # Fresh source snapshot and freshly imported derived .godot data.
        # Dereference the staged project's animal-asset symlink into the copy.
        # No input project or shared Godot cache writes.
        snapshot=output/"project"
        shutil.copytree(project,snapshot,symlinks=False,ignore=shutil.ignore_patterns(".godot",".git","__pycache__","*.orig","*.rej"))
        manifest=[]
        for p in sorted(snapshot.rglob("*")):
            if p.is_file():manifest.append({"path":p.relative_to(snapshot).as_posix(),"bytes":p.stat().st_size,"sha256":sha256(p)})
        external_evidence=copy_external_evidence(project,output,selected)
        manifest_path=output/"input-files.json"
        write_json(manifest_path,{"files":manifest,"external_evidence":external_evidence})
        summary["input_manifest_sha256"]=sha256(manifest_path)
        summary["input_file_count"]=len(manifest)+len(external_evidence)
        summary["external_evidence"]=external_evidence
        discovered={p.relative_to(snapshot).as_posix() for directory in ["tests","game/tests"] for p in (snapshot/directory).glob("*.gd")}
        discovered.update(p.relative_to(snapshot).as_posix() for p in (snapshot/"game/scripts").glob("test_*.gd"))
        summary["unclassified_scripts"]=sorted(discovered-set(ALL)-EXCLUDED)
        summary["missing_scripts"]=sorted(set(ALL)-discovered)
        summary["missing_selected"]=sorted(set(selected)-discovered)
        # Fresh import may expose source or shader parse failures. Capture them.
        import_log=output/"import.log"
        cmd=[str(godot),"--headless","--path",str(snapshot),"--editor","--import"]
        code,timed,elapsed=run_command(cmd,snapshot,isolated_env(output/"import-xdg"),import_log,900*args.timeout_factor,supervisor)
        imp=classify(import_log,"<import>","",code,timed)
        imp.update({"command":cmd,"elapsed_seconds":elapsed,"log":"import.log"})
        summary["import"]=imp
        write_json(result_path,summary)
        if imp["status"]!="pass":
            summary["status"]="import_failed"
            write_json(result_path,summary)
            return 1
        mobile_script="game/tests/verify_v2_mobile_lod.gd"
        mobile=snapshot
        if args.mobile_project and mobile_script in selected:
            mobile_input=args.mobile_project.resolve()
            if output==mobile_input or mobile_input in output.parents:
                raise ValueError("Mobile project must not contain runner output")
            if (mobile_input/mobile_script).read_bytes()!=(snapshot/mobile_script).read_bytes():
                raise ValueError("Mobile and full regression sources differ")
            mobile=output/"mobile-project"
            shutil.copytree(mobile_input,mobile,symlinks=False,ignore=shutil.ignore_patterns(".godot",".git","__pycache__","*.orig","*.rej"))
            cmd=[str(godot),"--headless","--path",str(mobile),"--editor","--import"]
            mobile_log=output/"mobile-import.log"
            code,timed,elapsed=run_command(cmd,mobile,isolated_env(output/"mobile-import-xdg"),mobile_log,900*args.timeout_factor,supervisor)
            summary["mobile_import"]=classify(mobile_log,"<import>","",code,timed)
            summary["mobile_project_sha256"]=sha256(mobile/"project.godot")
            if summary["mobile_import"]["status"]!="pass":
                summary["status"]="import_failed"
                write_json(result_path,summary)
                return 1
        stages=[snapshot]
        if args.workers>1 and largest_parallel_wave(selected,mobile_script)>1:
            copy_start=time.monotonic()
            identity=imported_tree_identity(snapshot)
            size=identity["bytes"]+sum(row["bytes"] for row in external_evidence)
            plan=worker_plan(args.workers,largest_parallel_wave(selected,mobile_script),
                             size,host_capacity(output))
            summary["worker_limits"]=plan
            for number in range(2,plan["effective"]+1):
                stage,_=prepare_worker(snapshot,output,external_evidence,number,identity)
                stages.append(stage)
            summary["worker_snapshot_identity"]=identity
            summary["worker_snapshot_copy_seconds"]=round(time.monotonic()-copy_start,3)
        summary["effective_workers"]=len(stages)
        summary["worker_project_paths"]=[str(stage) for stage in stages]
        write_json(result_path,summary)
        def record(index,row):
            script=row["script"]
            name=f"{index:02d}-{Path(script).stem}"
            summary["results"].append(row)
            write_json(result_path,summary)
            if row["status"]=="missing":print(f"{name}: missing",flush=True)
            else:print(f"{name}: {row['status']} exit={row['exit_code']} seconds={row['elapsed_seconds']}",flush=True)
        test_start=time.monotonic()
        execute_tests(selected,stages,mobile,mobile_script,output,godot,args.timeout_factor,supervisor,record)
        summary["test_phase_seconds"]=round(time.monotonic()-test_start,3)
        counts=collections.Counter(row["status"] for row in summary["results"])
        summary["counts"]=dict(counts)
        # A subset may pass, but report missing and unclassified full-suite
        # scripts explicitly. A full sweep cannot pass with incomplete coverage.
        ok=counts["pass"]==len(selected) and not summary["missing_selected"]
        full= set(selected)==set(INDEPENDENT) or set(selected)==set(ALL)
        if full and (summary["missing_scripts"] or summary["unclassified_scripts"]):
            ok=False
        summary["native_status"]=("not_run" if not summary["native_selected"] else
                                  "pass" if not summary["native_not_selected"] and all(row["status"]=="pass" for row in summary["results"] if row["script"] in NATIVE)
                                  else "selected_pass" if all(row["status"]=="pass" for row in summary["results"] if row["script"] in NATIVE) else "fail")
        summary["status"]="pass" if ok and full else "selected_pass" if ok else "fail"
        write_json(result_path,summary)
        return 0 if ok else 1
    except BaseException as e:
        supervisor.cancel()
        summary["status"]="interrupted" if isinstance(e,KeyboardInterrupt) else "runner_error"
        summary["runner_error"]=f"{type(e).__name__}: {e}"
        write_json(result_path,summary)
        print(summary["runner_error"],file=sys.stderr)
        return 130 if isinstance(e,KeyboardInterrupt) else 2
    finally:
        signal.signal(signal.SIGTERM,previous_sigterm)

if __name__=="__main__":
    sys.exit(main())
