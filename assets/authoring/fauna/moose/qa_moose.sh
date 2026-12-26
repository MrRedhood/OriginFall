#!/bin/bash
set -eu
root="$(cd "$(dirname "$0")" && pwd)"
cd "$root"
python validate_moose.py rigged/Moose_mobile.glb rigged/mobile_validation.json
python validate_moose.py rigged/Moose_HQ.glb rigged/HQ_validation.json
mkdir -p godot-moose godot-xdg/{cache,config,data}
cp rigged/Moose_{mobile,HQ}.glb godot-moose
cp check_moose.gd godot-moose/check.gd
cat > godot-moose/project.godot <<'EOF'
config_version=5
[application]
config/name="Moose export QA"
[rendering]
renderer/rendering_method="gl_compatibility"
rendering_method.mobile="gl_compatibility"
EOF
export XDG_DATA_HOME="$root/godot-xdg/data" XDG_CONFIG_HOME="$root/godot-xdg/config" XDG_CACHE_HOME="$root/godot-xdg/cache"
godot --headless --editor --path godot-moose --import > godot-import.log 2>&1
for tier in mobile HQ; do
 godot --headless --path godot-moose --script check.gd -- "res://Moose_${tier}.glb" > "godot_${tier}.log" 2>&1
 grep FAUNA_IMPORT_OK "godot_${tier}.log"
done
blender -b rigged/Moose_rigged.blend -t 3 --python reopen_moose.py -- "$root/rigged/reopen.json" > reopen.log 2>&1
blender -b rigged/Moose_rigged.blend -t 3 --python render_pose_moose.py -- "$root/rigged/preview" > poses.log 2>&1
blender -b -t 3 --python render_exported_moose.py -- "$root/rigged" > export-render.log 2>&1

blender -b rigged/Moose_rigged.blend -t 2 --python check_deform_moose.py -- "$root/deform-final.json" > deform-final.log 2>&1
blender -b rigged/Moose_rigged.blend -t 3 --python render_detail_moose.py -- "$root/rigged/close_detail" > close-detail.log 2>&1

blender -b rigged/Moose_rigged.blend -t 2 --python check_horn_moose.py -- "$root/horn-final.json" > horn-final.log 2>&1

blender -b rigged/Moose_rigged.blend -t 2 --python check_landing_moose.py -- "$root/landing-final.json" > landing-final.log 2>&1
