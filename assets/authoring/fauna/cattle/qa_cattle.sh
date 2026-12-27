#!/bin/bash
set -eu
root="$(cd "$(dirname "$0")" && pwd)"
cd "$root"
python validate_cattle.py rigged/Cattle_mobile.glb rigged/mobile_validation.json
python validate_cattle.py rigged/Cattle_HQ.glb rigged/HQ_validation.json
mkdir -p godot-cattle godot-xdg/{cache,config,data}
cp rigged/Cattle_{mobile,HQ}.glb godot-cattle
cp check_cattle.gd godot-cattle/check.gd
cat > godot-cattle/project.godot <<'EOF'
config_version=5
[application]
config/name="Cattle export QA"
[rendering]
renderer/rendering_method="gl_compatibility"
rendering_method.mobile="gl_compatibility"
EOF
export XDG_DATA_HOME="$root/godot-xdg/data" XDG_CONFIG_HOME="$root/godot-xdg/config" XDG_CACHE_HOME="$root/godot-xdg/cache"
godot --headless --editor --path godot-cattle --import > godot-import.log 2>&1
for tier in mobile HQ; do
 godot --headless --path godot-cattle --script check.gd -- "res://Cattle_${tier}.glb" > "godot_${tier}.log" 2>&1
 grep FAUNA_IMPORT_OK "godot_${tier}.log"
done
blender -b rigged/Cattle_rigged.blend -t 3 --python reopen_cattle.py -- "$root/rigged/reopen.json" > reopen.log 2>&1
blender -b rigged/Cattle_rigged.blend -t 3 --python render_pose_cattle.py -- "$root/rigged/preview" > poses.log 2>&1
blender -b -t 3 --python render_exported_cattle.py -- "$root/rigged" > export-render.log 2>&1

blender -b rigged/Cattle_rigged.blend -t 2 --python check_deform_cattle.py -- "$root/deform-final.json" > deform-final.log 2>&1

