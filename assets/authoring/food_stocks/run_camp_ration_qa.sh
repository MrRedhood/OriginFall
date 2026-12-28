#!/usr/bin/env bash
set -euo pipefail
root="$(cd "$(dirname "$0")/../../.." && pwd)"
baseline="${1:-$root}"
temp="$(mktemp -d)"
trap 'rm -rf -- "$temp"' EXIT
project="$temp/world_generation"
mkdir -p "$project/"{game/tests,game/data,game/resource_icons,tools,ration} "$temp/xdg/"{data,config,cache}
cp -a "$baseline/world_generation/game/scripts" "$project/game/"
cp -a "$baseline/world_generation/game/ui" "$project/game/"
cp -a "$baseline/world_generation/game/data/asset_profiles" "$project/game/data/"
cp "$baseline/world_generation/game/data/resource_icon_bindings.json" "$project/game/data/"
cp -a "$baseline/world_generation/data" "$project/"
cp "$baseline"/world_generation/*.gd "$project/"
cp "$baseline/world_generation/tools/build_asset_profile_search.py" "$project/tools/"
cp "$baseline/world_generation/game/tests/verify_food_profiles.gd" "$project/game/tests/"
if ! grep -q 'ration_count==1' "$project/game/tests/verify_food_profiles.gd"; then
 patch -d "$temp" -p1 < "$root/patches/camp_ration_food_profile_test.patch"
fi
python "$root/assets/authoring/food_stocks/apply_camp_ration_profile.py" "$temp" --additions-root "$root"
cp "$root/assets/runtime/food_stocks/Camp_Fruit_Nut_Ration.glb" "$project/ration/"
cp "$root/assets/icons/food_stocks/camp_fruit_nut_ration_icon.png" "$project/game/resource_icons/"
cp "$root/docs/assets/camp_fruit_nut_ration_manifest.json" "$project/ration/"
cp "$root/world_generation/character_qa/verify_camp_ration_visual.gd" "$project/game/tests/"
cat > "$project/project.godot" <<'GODOT'
config_version=5
[application]
config/name="OriginFall camp ration exact icon QA"
[rendering]
renderer/rendering_method="gl_compatibility"
renderer/rendering_method.mobile="gl_compatibility"
textures/vram_compression/import_etc2_astc=true
GODOT
python - "$temp" <<'PY'
import pathlib,json,sys
p=pathlib.Path(sys.argv[1]);m=json.loads((p/'world_generation/ration/camp_fruit_nut_ration_manifest.json').read_text())
(p/'stage_manifest.json').write_text(json.dumps({'asset_packs':[{'target':'ration/Camp_Fruit_Nut_Ration.glb','actual_sha256':m['pack_sha256']}]}))
PY
export XDG_DATA_HOME="$temp/xdg/data" XDG_CONFIG_HOME="$temp/xdg/config" XDG_CACHE_HOME="$temp/xdg/cache"
"${GODOT_BIN:-godot}" --headless --editor --path "$project" --import --quit
python "$baseline/world_generation/tools/optimize_preview_texture_imports.py" --project "$project" --stage-manifest "$temp/stage_manifest.json" --report "$temp/prepared.json"
"${GODOT_BIN:-godot}" --headless --editor --path "$project" --import --quit
python "$baseline/world_generation/tools/optimize_preview_texture_imports.py" --project "$project" --stage-manifest "$temp/stage_manifest.json" --report "$temp/verified.json" --verify-only
"${GODOT_BIN:-godot}" --headless --path "$project" --script game/tests/verify_camp_ration_visual.gd
"${GODOT_BIN:-godot}" --headless --path "$project" --script game/tests/verify_food_profiles.gd
