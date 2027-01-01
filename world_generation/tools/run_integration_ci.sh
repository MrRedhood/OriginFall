#!/usr/bin/env bash
set -euo pipefail
godot=${1:?Godot executable}
project=${2:?Staged project}
reports=${3:?Report directory}
mkdir -p "$reports"
test -x "$godot"
test -f "$project/project.godot"
test -f "$project/native/workforce/workforce.gdextension"
test -s "$project/native/workforce/liboriginai.so"
test -s "$project/native/workforce/libworkforce.so"
test -s "$project/native/canonical/libcanonical.so"
run() {
    local name="$1" seconds="$2" marker="$3"
    shift 3
    local home="$reports/xdg-$name"
    mkdir -p "$home"/{cache,data,config,runtime}
    chmod 700 "$home/runtime"
    XDG_CACHE_HOME="$home/cache" XDG_DATA_HOME="$home/data" XDG_CONFIG_HOME="$home/config" XDG_RUNTIME_DIR="$home/runtime" timeout --kill-after=10 "$seconds" "$godot" --headless --path "$project" "$@" 2>&1 | tee "$reports/$name.log"
    if grep -E 'SCRIPT ERROR:|Parse Error:|^ERROR:|Failed to load script|leaked at exit|(^|[[:space:]])(failures|failed|errors)[:= ][[:space:]]*[1-9][0-9]*' "$reports/$name.log"; then
        echo "Unexpected error or failed assertion in $name"; exit 1
    fi
    if [ -n "$marker" ]; then grep -F "$marker" "$reports/$name.log"; fi
}
run import 900 '' --editor --import
run chronology 240 'DISTRICT_CALENDAR_FIX' --script res://game/tests/verify_originai_calendar_chronology.gd
run workforce 300 'WORKFORCE_OK' --script res://game/tests/verify_originai_workforce.gd
run magic 300 'CAMPUS_OK' --script res://game/tests/verify_originai_magic.gd
run native-session 300 'FULL_SESSION_DISTRICT_NATIVE' --script res://game/tests/verify_originai_full_session.gd
run native-citizens 180 'NATIVE CITIZEN CONTRACT' --script res://character_qa/verify_native_citizen_contract.gd
run citizen-budget 120 'CITIZEN RENDER BUDGET' --script res://character_qa/verify_citizen_render_budget.gd
run citizen-active-budget 120 'CITIZEN ACTIVE RENDER BUDGET' --script res://character_qa/verify_citizen_active_budget.gd
run coordinate 240 'NATIVE COORDINATE FRAME' --script res://character_qa/verify_native_coordinate_frame.gd
run resource 180 'OriginAI resource view:' --script res://character_qa/verify_originai_resource_view.gd
run geography-audit 240 'NATIVE SPATIAL SNAPSHOT' --script res://character_qa/verify_native_spatial_snapshot.gd
run native-canonical 300 'CANONICAL_NATIVE_GAMEPLAY' --script res://character_qa/verify_native_canonical_gameplay.gd
run native-menu 300 'NATIVE MENU GAMEPLAY' --verbose --script res://character_qa/verify_native_menu_gameplay.gd
run native-stream 300 'NATIVE_CHUNK_STREAM' --script res://character_qa/verify_native_chunk_stream.gd
run native-cover 300 'NATIVE_DECORATIVE_COVER' --script res://character_qa/verify_native_decorative_cover.gd
run native-time-controller 300 'NATIVE_TIME_CONTROLLER' --script res://character_qa/verify_native_time_controller.gd
run native-time-scene 300 'NATIVE_TIME_SCENE' --script res://character_qa/verify_native_time_scene.gd
run native-management-ui 300 'NATIVE MANAGEMENT UI' --script res://character_qa/verify_native_management_ui.gd
run native-supply-desk 300 "NATIVE SUPPLY DESK checks=49 failures=0" --script res://character_qa/verify_native_supply_desk.gd
run native-knowledge 300 "NATIVE KNOWLEDGE checks=82 failures=0" --script res://character_qa/verify_native_knowledge.gd
run native-wellbeing 300 "NATIVE WELLBEING checks=58 failures=0" --script res://character_qa/verify_native_wellbeing.gd
run native-construction-desk 300 "NATIVE CONSTRUCTION DESK checks=47 failures=0" --script res://character_qa/verify_native_construction_desk.gd
run native-society-panel 300 "NATIVE SOCIETY PANEL checks=45 failures=0" --script res://character_qa/verify_native_society_panel.gd
run native-trade-panel 300 "NATIVE TRADE PANEL checks=99 failures=0" --script res://character_qa/verify_native_trade_panel.gd
run native-farm-panel 300 "NATIVE FARM PANEL checks=73 failures=0" --script res://character_qa/verify_native_farm_panel.gd
run native-work-panel 300 "NATIVE WORK PANEL checks=68 failures=0" --script res://character_qa/verify_native_work_panel.gd
run native-resident-inspector 300 "NATIVE RESIDENT INSPECTOR checks=48 failures=0" --script res://character_qa/verify_native_resident_inspector.gd
run native-onboarding-guide 300 'NATIVE ONBOARDING GUIDE' --script res://character_qa/verify_native_onboarding_guide.gd
run native-regional-map 300 'NATIVE_REGIONAL_MAP' --script res://character_qa/verify_native_regional_map.gd
run native-citizen-reuse 300 'NATIVE_CITIZEN_REUSE' --script res://character_qa/verify_native_citizen_reuse.gd
run auto-actor-hook 120 'AUTO_ACTOR_HOOK' --script res://character_qa/verify_auto_actor_combined.gd
run close-wildlife-runtime 120 'CLOSE_WILDLIFE_RUNTIME' --script res://character_qa/verify_close_wildlife_runtime.gd
run close-wildlife-scene 300 'CLOSE_WILDLIFE_SCENE' --script res://character_qa/verify_close_wildlife_scene.gd
run close-livestock-runtime 180 'CLOSE_LIVESTOCK_RUNTIME' --script res://character_qa/verify_close_livestock_runtime.gd
run close-large-animals-runtime 240 'CLOSE_LARGE_ANIMAL_RUNTIME' --script res://character_qa/verify_close_large_animals_runtime.gd
run close-livestock-scene 300 'CLOSE_LIVESTOCK_SCENE' --script res://character_qa/verify_close_livestock_scene.gd
run native-surface-material 180 'NATIVE_SURFACE_MATERIAL' --script res://character_qa/verify_native_surface_material.gd
run native-generated-physical 360 'NATIVE_GENERATED_PHYSICAL' --script res://character_qa/verify_native_generated_physical_navigation.gd
run native-generated-geography 600 'NATIVE_SEEDED_GEOGRAPHIC' --script res://character_qa/verify_native_generated_geographic_preview.gd
run native-mapped-local 360 'NATIVE_MAPPED_PREVIEW' --script res://character_qa/verify_native_mapped_preview.gd
run native-city-hud 240 'NATIVE_CITY_HUD' --script res://character_qa/verify_native_city_hud.gd
run native-geographic-relief 300 'NATIVE_GEOGRAPHIC_RELIEF' --script res://character_qa/verify_native_geographic_relief.gd
run native-mapped-surface 360 "NATIVE_MAPPED_SURFACE" --script res://character_qa/verify_native_mapped_surface.gd
run native-mapped-relief-site 300 'MAPPED_RELIEF_SITE' --script res://character_qa/verify_mapped_relief_structures.gd
run native-planned-route 240 'NATIVE_PLANNED_ROUTE' --script res://character_qa/verify_native_planned_route.gd
run native-mapped-route 360 'NATIVE_MAPPED_ROUTE' --script res://character_qa/verify_native_mapped_route.gd
run native-idle-visual-budget 240 'NATIVE_IDLE_VISUAL_BUDGET' --script res://character_qa/verify_native_idle_visual_budget.gd
run native-committed-movement 360 'NATIVE_COMMITTED_MOVEMENT' --script res://character_qa/verify_native_committed_movement.gd
run native-mapped-committed-movement 360 'NATIVE_MAPPED_COMMITTED_MOVEMENT' --script res://character_qa/verify_native_mapped_committed_movement.gd
run native-mapped-woodland 600 'NATIVE_MAPPED_WOODLAND' --script res://character_qa/verify_native_mapped_woodland.gd
run native-geographic-expansion 600 'NATIVE_GEOGRAPHIC_EXPANSION checks=37 failures=0' --script res://character_qa/verify_native_geographic_expansion.gd
run native-source-planet-atlas 1000 'NATIVE_SOURCE_PLANET_ATLAS checks=' --script res://character_qa/verify_native_source_planet_atlas.gd
run native-expansion-touch 750 'NATIVE_EXPANSION_TOUCH checks=18 failures=0' --script res://character_qa/verify_native_expansion_touch.gd
run native-weather-optics 120 'NATIVE_WEATHER_PRESENTATION_FIXTURES checks=36 failures=0' --script res://character_qa/verify_native_weather_presentation.gd
run native-weather-actual 750 'NATIVE_WEATHER_ACTUAL_SCENE checks=107 failures=0' --script res://character_qa/verify_native_weather_scene.gd
run native-camp-stock 600 'NATIVE_CAMP_STOCK checks=159 failures=0' --script res://character_qa/verify_native_camp_stock_desk.gd
run independent-visual-reuse 300 'INDEPENDENT_VISUAL_REUSE checks=29 failures=0' --script res://character_qa/verify_independent_visual_reuse.gd
run vegetation-uniform-dedup 300 'VEGETATION_UNIFORM_DEDUP checks=2770 failures=0' --script res://character_qa/verify_vegetation_uniform_dedup.gd
run native-physical-navigation 120 'NATIVE_PHYSICAL_NAVIGATION' --script res://character_qa/verify_native_physical_navigation.gd
run stretched-menu-touch 90 'STRETCHED_MENU_TOUCH' --script res://tests/verify_stretched_menu_touch.gd
run screen-geometry 90 'SCREEN_GEOMETRY' --script res://tests/verify_physical_screen_geometry.gd
run auto-graphics-unit 90 'AUTO_GRAPHICS_UNIT' --script res://tests/verify_auto_graphics_quality.gd
run auto-graphics-scene 300 'AUTO_GRAPHICS_SCENE' --script res://character_qa/verify_auto_graphics_scene.gd
run native-frame-observation 120 'NATIVE_FRAME_OBSERVATION_UNIT' --script res://character_qa/verify_native_frame_observation.gd
run native-recipe-workflow 300 "NATIVE RECIPE WORKFLOW checks=57 failed=0" --script res://character_qa/verify_native_recipe_workflow.gd
run native-voluntary-founding 300 'NATIVE_VOLUNTARY_FOUNDING' --script res://character_qa/verify_native_voluntary_founding.gd
echo "ORIGINFALL_INTEGRATION_CI_PASS"
