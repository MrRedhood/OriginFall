#!/bin/bash
set -eu
root="$(cd "$(dirname "$0")" && pwd)"
cd "$root"
python validate_beaver.py rigged/Beaver_mobile.glb rigged/mobile_validation.json
python validate_beaver.py rigged/Beaver_HQ.glb rigged/HQ_validation.json
mkdir -p godot-beaver godot-xdg/{cache,config,data}
cp rigged/Beaver_{mobile,HQ}.glb godot-beaver
cp check_beaver.gd godot-beaver/check.gd
cat > godot-beaver/project.godot <<'EOF'
config_version=5
[application]
config/name="Beaver export QA"
[rendering]
renderer/rendering_method="gl_compatibility"
rendering_method.mobile="gl_compatibility"
EOF
export XDG_DATA_HOME="$root/godot-xdg/data" XDG_CONFIG_HOME="$root/godot-xdg/config" XDG_CACHE_HOME="$root/godot-xdg/cache"
godot --headless --editor --path godot-beaver --import > godot-import.log 2>&1
for tier in mobile HQ; do
 godot --headless --path godot-beaver --script check.gd -- "res://Beaver_${tier}.glb" > "godot_${tier}.log" 2>&1
 grep FAUNA_IMPORT_OK "godot_${tier}.log"
done
blender -b rigged/Beaver_rigged.blend -t 3 --python-exit-code 1 --python reopen_beaver.py -- "$root/rigged/reopen.json" > reopen.log 2>&1
blender -b rigged/Beaver_rigged.blend -t 3 --python-exit-code 1 --python render_pose_beaver.py -- "$root/rigged/preview" > poses.log 2>&1
blender -b -t 3 --python-exit-code 1 --python render_exported_beaver.py -- "$root/rigged" > export-render.log 2>&1

blender -b rigged/Beaver_rigged.blend -t 2 --python-exit-code 1 --python check_deform_beaver.py -- "$root/deform-final.json" > deform-final.log 2>&1
blender -b rigged/Beaver_rigged.blend -t 3 --python-exit-code 1 --python render_detail_beaver.py -- "$root/rigged/close_detail" > close-detail.log 2>&1


blender -b rigged/Beaver_rigged.blend -t 2 --python-exit-code 1 --python check_tail_beaver.py -- "$root/tail-final.json" > tail-final.log 2>&1

blender -b rigged/Beaver_rigged.blend -t 2 --python-exit-code 1 --python check_tuft_beaver.py -- "$root/tuft-final.json" > tuft-final.log 2>&1

blender -b rigged/Beaver_rigged.blend -t 2 --python-exit-code 1 --python check_landing_beaver.py -- "$root/landing-final.json" > landing-final.log 2>&1
