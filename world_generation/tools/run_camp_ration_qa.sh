#!/usr/bin/env bash
set -euo pipefail
root="$(cd "$(dirname "$0")/../.." && pwd)"
baseline="${1:-$root}"
temp="$(mktemp -d)"
trap 'rm -rf -- "$temp"' EXIT
project="$temp/world_generation"
mkdir -p "$project/"{game/tests,game/data,game/resource_icons,tools,ration} "$temp/xdg/"{data,config,cache}
cp -a "$baseline/world_generation/game/scripts" "$project/game/"
cp -a "$baseline/world_generation/game/ui" "$project/game/"
cp -a "$baseline/world_generation/game/data/asset_profiles" "$project/game/data/"
cp "$baseline/world_generation/game/data/"{resource_icon_bindings,asset_connections,city_recipe_variants,city_housing_expansion,city_specialized_storage,city_material_stockpiles,city_surface_worksites,city_masonry_workshops,city_portable_shelters,city_outdoor_lighting,building_definitions}.json "$project/game/data/"
cp -a "$baseline/world_generation/data" "$project/"
cp "$baseline"/world_generation/*.gd "$project/"
cp "$baseline/world_generation/tools/build_asset_profile_search.py" "$project/tools/"
cp "$baseline/world_generation/game/tests/verify_food_profiles.gd" "$project/game/tests/"
# The current canonical catalog already contains the authored ration. Verify
# current exact identity and every existing recipe relation, without running
# a historical profile merge against legitimately expanded recipe data.
python - "$project" <<'PYQA'
import json,pathlib,sys
p=pathlib.Path(sys.argv[1]);runtime=p/'game/data'
records=json.loads((runtime/'asset_profiles/PFS.json').read_text())['records']
catalog=json.loads((p/'data/production_catalog.json').read_text())['recipes']
def links(resource):
 return [r['id'] for r in catalog if resource in r['inputs'] or resource in r['outputs']]
for i,res in {'PFS-000006':'wild_fig','PFS-000008':'tamarind_pod','PFS-000013':'passion_fruit','PFS-000035':'brazil_nut','PFS-000104':'camp_fruit_nut_ration','PFS-000072':'dried_fruit'}.items():
 row=records[i]
 assert row['resource_id']==res and row.get('staged_recipe_links')==links(res), i
assert records['PFS-000072']['visual_alias_resources']==['camp_dried_wild_forage']
assert records['PFS-000072']['staged_alias_recipe_links']['camp_dried_wild_forage']==links('camp_dried_wild_forage')
bind=json.loads((runtime/'resource_icon_bindings.json').read_text())
assert bind['resources']['camp_fruit_nut_ration']==bind['assets']['PFS-000104']
assert bind['assets']['PFS-000104']['rect']==[0,0,128,128]
print("RATION_CURRENT_PROFILE_EXACT",len(catalog))
PYQA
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
