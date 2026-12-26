#!/bin/bash
set -eu
root="$(cd "$(dirname "$0")" && pwd)"
cd "$root"
python validate_deer.py rigged/Deer_mobile.glb rigged/mobile_validation.json
python validate_deer.py rigged/Deer_HQ.glb rigged/HQ_validation.json
mkdir -p godot-deer godot-xdg/{cache,config,data}
cp rigged/Deer_{mobile,HQ}.glb godot-deer
cp check_deer.gd godot-deer/check.gd
cat > godot-deer/project.godot <<'EOF'
config_version=5
[application]
config/name="Deer export QA"
[rendering]
renderer/rendering_method="gl_compatibility"
rendering_method.mobile="gl_compatibility"
EOF
export XDG_DATA_HOME="$root/godot-xdg/data" XDG_CONFIG_HOME="$root/godot-xdg/config" XDG_CACHE_HOME="$root/godot-xdg/cache"
godot --headless --editor --path godot-deer --import > godot-import.log 2>&1
for tier in mobile HQ; do
 godot --headless --path godot-deer --script check.gd -- "res://Deer_${tier}.glb" > "godot_${tier}.log" 2>&1
 grep FAUNA_IMPORT_OK "godot_${tier}.log"
done
blender -b rigged/Deer_rigged.blend -t 3 --python-exit-code 1 --python reopen_deer.py -- "$root/rigged/reopen.json" > reopen.log 2>&1
blender -b rigged/Deer_rigged.blend -t 3 --python-exit-code 1 --python render_pose_deer.py -- "$root/rigged/preview" > poses.log 2>&1
blender -b -t 3 --python-exit-code 1 --python render_exported_deer.py -- "$root/rigged" > export-render.log 2>&1

blender -b rigged/Deer_rigged.blend -t 2 --python-exit-code 1 --python check_deform_deer.py -- "$root/deform-final.json" > deform-final.log 2>&1
blender -b rigged/Deer_rigged.blend -t 3 --python-exit-code 1 --python render_detail_deer.py -- "$root/rigged/close_detail" > close-detail.log 2>&1

blender -b rigged/Deer_rigged.blend -t 2 --python-exit-code 1 --python check_horn_deer.py -- "$root/horn-final.json" > horn-final.log 2>&1

blender -b rigged/Deer_rigged.blend -t 2 --python-exit-code 1 --python check_landing_deer.py -- "$root/landing-final.json" > landing-final.log 2>&1
