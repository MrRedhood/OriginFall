#!/bin/bash
set -eu
root="$(cd "$(dirname "$0")" && pwd)"
cd "$root"
python validate_waterbuffalo.py rigged/WaterBuffalo_mobile.glb rigged/mobile_validation.json
python validate_waterbuffalo.py rigged/WaterBuffalo_HQ.glb rigged/HQ_validation.json
mkdir -p godot-waterbuffalo godot-xdg/{cache,config,data}
cp rigged/WaterBuffalo_{mobile,HQ}.glb godot-waterbuffalo
cp check_waterbuffalo.gd godot-waterbuffalo/check.gd
cat > godot-waterbuffalo/project.godot <<'EOF'
config_version=5
[application]
config/name="WaterBuffalo export QA"
[rendering]
renderer/rendering_method="gl_compatibility"
rendering_method.mobile="gl_compatibility"
EOF
export XDG_DATA_HOME="$root/godot-xdg/data" XDG_CONFIG_HOME="$root/godot-xdg/config" XDG_CACHE_HOME="$root/godot-xdg/cache"
godot --headless --editor --path godot-waterbuffalo --import > godot-import.log 2>&1
for tier in mobile HQ; do
 godot --headless --path godot-waterbuffalo --script check.gd -- "res://WaterBuffalo_${tier}.glb" > "godot_${tier}.log" 2>&1
 grep FAUNA_IMPORT_OK "godot_${tier}.log"
done
blender -b rigged/WaterBuffalo_rigged.blend -t 3 --python reopen_waterbuffalo.py -- "$root/rigged/reopen.json" > reopen.log 2>&1
blender -b rigged/WaterBuffalo_rigged.blend -t 3 --python render_pose_waterbuffalo.py -- "$root/rigged/preview" > poses.log 2>&1
blender -b -t 3 --python render_exported_waterbuffalo.py -- "$root/rigged" > export-render.log 2>&1

blender -b rigged/WaterBuffalo_rigged.blend -t 2 --python check_deform_waterbuffalo.py -- "$root/deform-final.json" > deform-final.log 2>&1

