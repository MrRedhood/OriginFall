#!/usr/bin/env bash
set -euo pipefail
root="$(cd "$(dirname "$0")/../.." && pwd)"
baseline="${1:-$root}"
crystal="${2:-$baseline/assets/runtime/resources/Priority_Resources_Minerals_007.glb}"
tools="${3:-$baseline/assets/runtime/machinery/Priority_Machinery_fiction_tools.glb}"
rack="${4:-$baseline/assets/runtime/advanced/Advanced_Civilian_Stock_018_026.glb}"
test_root="$(mktemp -d)"
trap 'rm -rf -- "$test_root"' EXIT
mkdir -p "$test_root"/{game/tests,game/data,game/resource_icons,tools,magic,cache/data,cache/config,cache/cache}
cat > "$test_root/project.godot" <<'GODOT'
config_version=5
[application]
config/name="OriginFall magic reference validation"
[rendering]
renderer/rendering_method="gl_compatibility"
renderer/rendering_method.mobile="gl_compatibility"
GODOT
cp -a "$baseline/world_generation/game/scripts" "$test_root/game/"
cp -a "$baseline/world_generation/game/data/asset_profiles" "$test_root/game/data/"
cp "$baseline/world_generation/game/data/"{resource_icon_bindings,city_recipe_variants,city_housing_expansion,city_specialized_storage,city_material_stockpiles,city_surface_worksites,city_masonry_workshops,city_portable_shelters,city_outdoor_lighting,building_definitions}.json "$test_root/game/data/"
cp -a "$baseline/world_generation/data" "$test_root/"
cp "$baseline"/world_generation/*.gd "$test_root/"
cp "$baseline/world_generation/tools/build_asset_profile_search.py" "$test_root/tools/"
mkdir -p "$test_root/merge/world_generation"
cp -a "$test_root/game" "$test_root/merge/world_generation/"
cp -a "$test_root/tools" "$test_root/merge/world_generation/"
python "$root/assets/authoring/magic/apply_magic_profiles.py" "$test_root/merge" --additions-root "$root"
cp "$test_root/merge/world_generation/game/data/asset_profiles/"*.json "$test_root/game/data/asset_profiles/"
cp "$test_root/merge/world_generation/game/data/resource_icon_bindings.json" "$test_root/game/data/"
rm -rf "$test_root/merge"
cp "$root"/assets/runtime/magic/*.glb "$test_root/magic/"
cp "$crystal" "$test_root/magic/crystal.glb"
cp "$tools" "$test_root/magic/tools.glb"
cp "$rack" "$test_root/magic/rack.glb"
cp "$root/assets/icons/magic/originfall_magic_reference_icons.png" "$test_root/game/resource_icons/"
cp "$root/docs/assets/magic_visuals_manifest.json" "$test_root/magic/"
cp "$root/world_generation/character_qa/verify_magic_visuals.gd" "$test_root/game/tests/"
export XDG_DATA_HOME="$test_root/cache/data" XDG_CONFIG_HOME="$test_root/cache/config" XDG_CACHE_HOME="$test_root/cache/cache"
"${GODOT_BIN:-godot}" --headless --editor --path "$test_root" --import --quit
"${GODOT_BIN:-godot}" --headless --path "$test_root" --script game/tests/verify_magic_visuals.gd
