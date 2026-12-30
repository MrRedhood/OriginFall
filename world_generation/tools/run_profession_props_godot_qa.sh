#!/usr/bin/env bash
set -euo pipefail
root="$(cd "$(dirname "$0")/../.." && pwd)"
baseline="${1:-$root}"
test_root="$(mktemp -d)"
trap 'rm -rf -- "$test_root"' EXIT
reuse="${2:-$baseline/assets/runtime/wearables/Legacy_Priority_Wearables_148_157.glb}"
godot_bin="${GODOT_BIN:-godot}"
mkdir -p "$test_root"/{character_qa,game/data,game/resource_icons,profession_props,cache/data,cache/config,cache/cache}
cat > "$test_root/project.godot" <<'CFG'
config_version=5
[application]
config/name="OriginFall profession equipment verification"
[rendering]
renderer/rendering_method="gl_compatibility"
renderer/rendering_method.mobile="gl_compatibility"
CFG
# Stage only the actual read-only asset profile dependency closure. The
# checked production index is tested without running its merge helper in QA.
python3 - "$baseline" "$test_root" "$reuse" <<'PY'
import pathlib,sys,re,shutil,json,hashlib
root=pathlib.Path(sys.argv[1]).resolve();world=root/'world_generation';dest=pathlib.Path(sys.argv[2]);reuse=pathlib.Path(sys.argv[3])
def copy_rel(rel):
 src=world/rel;target=dest/rel;assert src.is_file(),rel
 target.parent.mkdir(parents=True,exist_ok=True);shutil.copyfile(src,target)
todo=['game/scripts/asset_profiles.gd'];seen=set()
while todo:
 rel=todo.pop()
 if rel in seen:continue
 seen.add(rel);copy_rel(rel)
 if rel.endswith('.gd'):
  for dependency in re.findall(r'preload\("res://([^"]+)"\)',(world/rel).read_text()):
   assert '..' not in pathlib.Path(dependency).parts
   todo.append(dependency)
for rel in ['data/gather_bindings.json','game/data/resource_icon_bindings.json','game/data/city_recipe_variants.json','game/data/city_housing_expansion.json','game/data/city_specialized_storage.json','game/data/city_material_stockpiles.json','game/data/city_surface_worksites.json','game/data/city_masonry_workshops.json','game/data/city_portable_shelters.json','game/data/city_outdoor_lighting.json','game/data/building_definitions.json','game/assets/terrain_detail.png','character_qa/verify_profession_props.gd']:
 copy_rel(rel)
shutil.copytree(world/'game/data/asset_profiles',dest/'game/data/asset_profiles')
manifest=root/'docs/assets/profession_equipment_manifest.json';doc=json.loads(manifest.read_text())
assert len(doc['records'])==35 and len(doc['reuse'])==1
packs={}
for row in doc['records']:
 key=row['pack'];expected=row['runtime_sha256']
 assert key not in packs or packs[key]==expected
 packs[key]=expected
for key,expected in packs.items():
 source=root/key;assert hashlib.sha256(source.read_bytes()).hexdigest()==expected,key
 shutil.copyfile(source,dest/'profession_props'/source.name)
assert hashlib.sha256(reuse.read_bytes()).hexdigest()==doc['reuse'][0]['runtime_sha256']
shutil.copyfile(reuse,dest/'profession_props/reuse_welding_shield.glb')
icon=root/'assets/icons/machinery/profession_equipment_icons.png'
bindings=json.loads((dest/'game/data/resource_icon_bindings.json').read_text())
assert hashlib.sha256(icon.read_bytes()).hexdigest()==bindings['packs'][icon.name]['sha256']
shutil.copyfile(icon,dest/'game/resource_icons'/icon.name)
shutil.copyfile(manifest,dest/'profession_props/profession_equipment_manifest.json')
print("PROFESSION_PROP_STAGE_OK",len(packs),len(seen))
PY
export XDG_DATA_HOME="$test_root/cache/data" XDG_CONFIG_HOME="$test_root/cache/config" XDG_CACHE_HOME="$test_root/cache/cache"
"$godot_bin" --headless --editor --path "$test_root" --import
"$godot_bin" --headless --path "$test_root" --script character_qa/verify_profession_props.gd
