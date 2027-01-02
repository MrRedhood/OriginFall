#!/usr/bin/env bash
set -euo pipefail
godot=${1:?Godot executable}
project=${2:?Staged project}
reports=${3:?Report directory}
mkdir -p "$reports"
test -x "$godot"
test -f "$project/project.godot"
# Independent fallback is intentionally tested without a native extension.
test ! -f "$project/native/canonical/canonical.gdextension"
run() {
    local name="$1" seconds="$2" marker="$3"
    shift 3
    local home="$reports/xdg-$name"
    mkdir -p "$home"/{cache,data,config,runtime}
    chmod 700 "$home/runtime"
    XDG_CACHE_HOME="$home/cache" XDG_DATA_HOME="$home/data" XDG_CONFIG_HOME="$home/config" XDG_RUNTIME_DIR="$home/runtime" timeout --kill-after=10 "$seconds" "$godot" --headless --path "$project" "$@" 2>&1 | tee "$reports/$name.log"
    if grep -E 'SCRIPT ERROR:|Parse Error:|^ERROR:|Failed to load script|(^|[[:space:]])(failures|failed|errors)[:= ][[:space:]]*[1-9][0-9]*' "$reports/$name.log"; then
        echo "Unexpected error or failed assertion in $name"; exit 1
    fi
    if [ -n "$marker" ]; then grep -F "$marker" "$reports/$name.log"; fi
}
run import 900 '' --editor --import
run virtual-structure-markers 180 'VIRTUAL_STRUCTURE_MARKERS_QA' --script res://game/tests/verify_virtual_structure_markers.gd
run virtual-region-ledger 90 'VIRTUAL_REGION_STATE_QA' --script res://game/tests/verify_virtual_region_state.gd
run virtual-sector-batching 90 'VIRTUAL_MULTIMESH_QA' --script res://game/tests/verify_virtual_multimesh_buckets.gd
run building-static-batch 90 'BUILDING_STATIC_BATCH_QA' --script res://game/tests/verify_building_static_batch.gd
run compatibility-light-budget 60 'COMPATIBILITY_LIGHT_BUDGET' --script res://game/tests/verify_compatibility_light_budget.gd
run production-cohorts 300 'COHORT_QA' --script res://tests/verify_compatibility_cohorts.gd
run exact-construction-recipe-bindings 180 'SUMMARY 603 checks; 0 failures' --script res://game/tests/verify_construction.gd
run natural-pack-mesh-index 180 'NATURAL_PACK_MESH_INDEX' --script res://tests/verify_natural_pack_mesh_index.gd
run prepared-world-map 240 'PREPARED_WORLD_MAP' --script res://tests/verify_prepared_world_map.gd
run chunk-stream-priority 240 'CHUNK_STREAM_PRIORITY' --script res://tests/verify_chunk_stream_priority.gd
run mobile-hud 240 'WORLD HUD LAYOUT' --script res://tests/verify_world_hud_layout.gd
run premium-menu 240 'PREMIUM MOBILE MENU' --script res://tests/verify_premium_mobile_menu.gd
run scenic-menu-loading 90 'SCENIC_MENU_LOADING_QA checks=68 failures=0' --script res://tests/verify_scenic_menu_loading.gd
run home-touch-density 90 'HOME_TOUCH_DENSITY_QA checks=165 failures=0' --script res://tests/verify_home_touch_density.gd
run menu-lazy-setup 120 'MENU_LAZY_SETUP_QA' --script res://tests/verify_menu_lazy_setup.gd
run workshop-navigation 300 'MOBILE WORKSHOP NAVIGATION' --script res://tests/verify_mobile_workshop_navigation.gd
run neolithic-road 240 'NEOLITHIC_ROAD_QA' --script res://game/tests/verify_neolithic_dirt_road.gd
run regional-flora3 900 'REGIONAL_FLORA3_QA' --script res://game/tests/verify_regional_flora_revision3.gd
run regional-flora-ui 600 'REGIONAL_FLORA3_UI' --script res://game/tests/verify_regional_flora_ui.gd
run wild-stock4 900 'WILD_STOCK4_QA' --script res://game/tests/verify_wild_stock_flora_revision4.gd
run wild-stock4-ui 600 'WILD_STOCK4_UI' --script res://game/tests/verify_wild_stock_flora_ui.gd
run real-neolithic-road 360 'REAL_NEOLITHIC_DIRT_ROAD' --script res://game/tests/verify_real_neolithic_dirt_road.gd
run path-owner 180 'PEDESTRIAN_PATH_QA' --script res://game/tests/verify_pedestrian_path.gd
run real-path 360 'REAL_PEDESTRIAN_PATH' --script res://game/tests/verify_real_pedestrian_path.gd
run placement-review 180 'LIVE_PLACEMENT_REVIEW' --script res://game/tests/verify_live_placement_review.gd
run screen-geometry 90 'SCREEN_GEOMETRY' --script res://tests/verify_physical_screen_geometry.gd
run stretched-menu 90 'STRETCHED_MENU_TOUCH' --script res://tests/verify_stretched_menu_touch.gd
run auto-graphics-unit 90 'AUTO_GRAPHICS_UNIT' --script res://tests/verify_auto_graphics_quality.gd
run placement-touch 360 'REAL_LIVE_PLACEMENT_TOUCH' --script res://game/tests/verify_real_live_placement_touch.gd
run building-tickets 240 'BUILDING_TICKET_TESTS' --script res://game/tests/verify_building_ticket_regression.gd
run cross-owner-view 240 'CROSS_OWNER_VIEW_BINDING' --script res://game/tests/verify_cross_owner_view_binding.gd
run camp-food 600 'CAMP_FOOD_QA' --script res://game/tests/verify_camp_food_routes.gd
run regional-recipe 600 'REGIONAL_RECIPE_QA' --script res://game/tests/verify_regional_recipe_routes.gd
run production-quota 600 'PRODUCTION_QUOTA_QA' --script res://game/tests/verify_production_quota.gd
run stock-held-projection 180 'CITY_STOCK_REFRESH_CACHE_QA' --script res://game/tests/verify_city_stock_refresh_cache.gd
run production-quota-reserve 600 'PRODUCTION_QUOTA_RESERVE_QA' --script res://game/tests/verify_production_quota_reserve.gd
run early-workplaces 900 'EARLY_WORKPLACES_QA' --script res://game/tests/verify_early_workplaces.gd
run late-regional-processing 900 'LATE_REGIONAL_PROCESSING_QA' --script res://game/tests/verify_late_regional_processing.gd
run household-processing 900 'HOUSEHOLD_PROCESSING_QA' --script res://game/tests/verify_household_processing.gd
run processed-seed-cultivation 1200 'PROCESSED_SEED_CULTIVATION_QA' --script res://game/tests/verify_processed_seed_cultivation.gd
run processed-seed-irrigation-union 900 'PROCESSED_SEED_IRRIGATION_UNION_QA' --script res://game/tests/verify_processed_seed_irrigation_union.gd
run river-maintenance 900 'RIVER_MAINTENANCE_QA' --script res://game/tests/verify_river_maintenance_workplace.gd
run material-plans 900 'MATERIAL_PLANS_QA' --script res://game/tests/verify_construction_material_plans.gd
run project-supplies 120 "PROJECT_SUPPLIES_QA" --script res://game/tests/verify_project_supplies.gd
run colony-catalog 180 "COLONY_BUILD_QA" --script res://game/tests/verify_colony_catalog.gd
run ag-batch1-acceptance 360 "AG_BATCH1_ACCEPTANCE_QA" --script res://game/tests/verify_ag_batch1_acceptance.gd
run build-card-truth 360 "BUILD_CARD_TRUTH_QA checks=72 failures=0" --script res://game/tests/verify_build_card_truth.gd
run aux-asset-guide 360 "AUX_ASSET_GUIDE_QA checks=266 failures=0" --script res://game/tests/verify_aux_asset_guide.gd
run census-office 360 "CENSUS_OFFICE_QA" --script res://game/tests/verify_census_office.gd
run timber-raw-tank 360 "TIMBER_RAW_TANK_QA" --script res://game/tests/verify_timber_raw_water_tank.gd
run regional-chart 120 "REGIONAL_CHART_QA" --script res://game/tests/verify_regional_chart.gd
run nearest-geography 300 "NEAREST_GEOGRAPHY_QA" --script res://game/tests/verify_nearest_geography.gd
run starter-craft 360 'STARTER_CRAFT_QA' --script res://game/tests/verify_starter_craft_routes.gd
run recipes-gathering 300 'RECIPE WORKFLOW:' --script res://game/tests/verify_recipe_workflow.gd
run lazy-guide 300 'LAZY_GUIDE' --script res://game/tests/verify_lazy_world_guide.gd
run independent-session 300 'INDEPENDENT QA' --script res://game/tests/verify_independent_session.gd
run chronology 240 'DISTRICT_CALENDAR_FIX' --script res://game/tests/verify_originai_calendar_chronology.gd
run save-recovery 300 'SAVE_RECOVERY_QA' --script res://game/tests/verify_save_recovery.gd
run city-legacy-migrations 360 'CITY_LEGACY_MIGRATION_QA' --script res://game/tests/verify_city_legacy_migrations.gd
run city-crisis-session 240 'CITY_CRISIS_SESSION_QA' --script res://game/tests/verify_city_crisis_session.gd
run city-crisis-newborn 240 'CITY_CRISIS_NEWBORN_QA' --script res://game/tests/verify_crisis_newborn_exposure.gd
run city-area-queue 240 'CITY_AREA_QUEUE_QA' --script res://game/tests/verify_city_area_queue.gd
run city-wheat-residue-session 360 'CITY_WHEAT_RESIDUE_SESSION_QA' --script res://game/tests/verify_city_wheat_residue_session.gd
run limestone-margin 360 'LIMESTONE_MARGIN_QA' --script res://game/tests/verify_limestone_margin_stock.gd
run spring-seep 180 'SPRING_SEEP_QA' --script res://game/tests/verify_spring_seep_stock.gd
run halite-coast 180 'HALITE_COAST_QA' --script res://game/tests/verify_halite_coast_stock.gd
run exact-source-workers 180 'EXACT_SOURCE_AREA_QA' --script res://game/tests/verify_exact_source_area_workers.gd
run spring-salt-recipes 120 'SPRING_SALT_RECIPE_QA' --script res://game/tests/verify_spring_salt_recipe_consumption.gd
run selective-felling 180 'SELECTIVE_FELLING_QA' --script res://game/tests/verify_selective_felling.gd
run limestone-downstream 360 'LIMESTONE_DOWNSTREAM_QA' --script res://game/tests/verify_limestone_downstream.gd
run paid-roof-tile 360 'VILLAGE_KILN_ROOF_QA' --script res://game/tests/verify_village_kiln_roof_tile.gd
run paid-kiln-sites 360 'PAID_KILN_SITES_QA' --script res://game/tests/verify_paid_kiln_sites.gd
run village-latrine 360 'VILLAGE_LATRINE_QA' --script res://game/tests/verify_village_latrine.gd
run winnowing-yard 360 'WINNOWING_YARD_QA' --script res://game/tests/verify_winnowing_yard.gd
run exact-orchard-compatibility 360 'CITY_ORCHARD_PROCESSING_QA' --script res://game/tests/verify_city_orchard_processing.gd
run paid-lime-chain 360 'LIME_CHAIN_QA' --script res://game/tests/verify_lime_material_chain.gd
run paid-pozzolanic-concrete 360 'POZZOLANIC_CONCRETE_QA' --script res://game/tests/verify_pozzolanic_concrete.gd
run finite-limestone-worksite 360 'CITY_LIMESTONE_WORKSITE_QA' --script res://game/tests/verify_city_limestone_worksite_session.gd
run recipe-crew-allocation 180 'RECIPE_CREW_ALLOCATION_QA' --script res://game/tests/verify_recipe_crew_allocation.gd
run project-crew-transfer 180 'PROJECT_CREW_TRANSFER_QA' --script res://game/tests/verify_project_crew_transfer.gd
run named-work-priority 180 'NAMED_WORK_PRIORITY_QA' --script res://game/tests/verify_named_work_priority.gd
run retail-ration-reserve 360 'CITY_RETAIL_RATION_RESERVE_QA' --script res://game/tests/verify_city_retail_ration_reserve.gd
run retail-ration-session 360 'CITY_RETAIL_RATION_SESSION_QA' --script res://game/tests/verify_city_retail_ration_session.gd
run staffing-report 180 'CITY_STAFFING_REPORT_QA' --script res://game/tests/verify_city_staffing_report.gd
run population-planning 180 'CITY_POPULATION_PLANNING_QA' --script res://game/tests/verify_city_population_planning.gd
run life-history 180 'CITY_LIFE_HISTORY_QA' --script res://game/tests/verify_city_life_history.gd
run life-history-panel 240 'CITY_LIFE_HISTORY_PANEL_QA' --script res://game/tests/verify_city_life_history_panel.gd
run staffing-panel 240 'CITY_STAFFING_PANEL_QA' --script res://game/tests/verify_city_staffing_panel.gd
run alchemical-supportive-care 360 'ALCHEMICAL_SUPPORTIVE_QA' --script res://game/tests/verify_alchemical_supportive_care.gd
run local-replenishment 360 'CITY_HAUL_REPLENISH_QA' --script res://game/tests/verify_city_haul_replenishment.gd
run local-replenishment-session 360 'CITY_LOCAL_REPLENISH_SESSION_QA' --script res://game/tests/verify_city_haul_replenishment_session.gd
run regional-replenishment 180 'CITY_REGIONAL_REPLENISH_QA' --script res://game/tests/verify_city_regional_replenish.gd
run regional-replenishment-session 360 'CITY_REGIONAL_REPLENISH_SESSION_QA' --script res://game/tests/verify_city_regional_replenish_session.gd
run crop-auto-harvest 180 'CROP_AUTO_HARVEST_QA' --script res://game/tests/verify_crop_auto_harvest.gd
run crop-auto-sow 360 'CROP_AUTO_SOW_QA' --script res://game/tests/verify_crop_auto_sow.gd
run crop-rotation 360 'CROP_ROTATION_QA' --script res://game/tests/verify_crop_rotation.gd
run crop-auto-sow-session 360 'CROP_AUTO_SOW_SESSION_QA' --script res://game/tests/verify_crop_auto_sow_session.gd
run crop-auto-harvest-session 180 'CROP_AUTO_HARVEST_SESSION_QA' --script res://game/tests/verify_crop_auto_harvest_session.gd
run livestock-economy 360 'LIVESTOCK_ECONOMY_QA' --script res://game/tests/verify_livestock_economy.gd
run livestock-adult-sex-mix 90 'W08_ADULT_SEX_MIX' --script res://game/tests/verify_w08_adult_sex_mix.gd
run city-aromatic-process 600 'ASTRA_PROCESS_QA' --script res://game/tests/verify_city_aromatic_process.gd
run city-blueprint-session 240 'CITY_BLUEPRINT_SESSION_QA' --script res://game/tests/verify_city_blueprint_session.gd
run city-density-redevelopment 360 'CITY_DENSITY_REDEVELOPMENT_QA' --script res://game/tests/verify_city_density_redevelopment.gd
run city-tax-decision 360 'CITY_TAX_DECISION_QA' --script res://game/tests/verify_city_tax_decision.gd
run village-meeting-activation 360 'VILLAGE_MEETING_QA' --script res://game/tests/verify_village_meeting_activation.gd
run city-planning-ui 360 'CITY_PLANNING_UI_QA' --script res://game/tests/verify_city_planning_ui.gd
run optional-profile-default 120 'OPTIONAL_CONTENT_PROFILE_QA' --script res://game/tests/verify_optional_content_profiles.gd
run long-calendar 600 '"simulated_days":365' --script res://game/tests/verify_long_calendar.gd
run city-regional-haul 360 'CITY_REGIONAL_HAUL_QA' --script res://game/tests/verify_city_regional_haul.gd
run city-haul-source-reserve 360 'CITY_HAUL_RESERVE_QA' --script res://game/tests/verify_city_haul_reserve.gd
run city-regional-session 360 'CITY_REGIONAL_SESSION_QA' --script res://game/tests/verify_city_regional_session.gd
run city-regional-haul-boundaries 360 'CITY_REGIONAL_HAUL_BOUNDARY_QA' --script res://game/tests/verify_city_regional_haul_boundaries.gd
run city-regional-chronology 360 'CITY_REGIONAL_CHRONOLOGY_QA' --script res://game/tests/verify_city_regional_chronology.gd
echo ORIGINFALL_CODING_CI_PASS
