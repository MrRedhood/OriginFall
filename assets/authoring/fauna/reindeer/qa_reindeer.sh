#!/bin/bash
set -eu
root="$(cd "$(dirname "$0")" && pwd)"
cd "$root"
python validate_reindeer.py rigged/Reindeer_mobile.glb rigged/mobile_validation.json
python validate_reindeer.py rigged/Reindeer_HQ.glb rigged/HQ_validation.json
mkdir -p godot-reindeer godot-xdg/{cache,config,data}
cp rigged/Reindeer_{mobile,HQ}.glb godot-reindeer
cp check_reindeer.gd godot-reindeer/check.gd
cat > godot-reindeer/project.godot <<'EOF'
config_version=5
[application]
config/name="Reindeer export QA"
[rendering]
renderer/rendering_method="gl_compatibility"
rendering_method.mobile="gl_compatibility"
EOF
export XDG_DATA_HOME="$root/godot-xdg/data" XDG_CONFIG_HOME="$root/godot-xdg/config" XDG_CACHE_HOME="$root/godot-xdg/cache"
godot --headless --editor --path godot-reindeer --import > godot-import.log 2>&1
for tier in mobile HQ; do
 godot --headless --path godot-reindeer --script check.gd -- "res://Reindeer_${tier}.glb" > "godot_${tier}.log" 2>&1
 grep FAUNA_IMPORT_OK "godot_${tier}.log"
done
blender -b rigged/Reindeer_rigged.blend -t 3 --python reopen_reindeer.py -- "$root/rigged/reopen.json" > reopen.log 2>&1
blender -b rigged/Reindeer_rigged.blend -t 3 --python render_pose_reindeer.py -- "$root/rigged/preview" > poses.log 2>&1
blender -b -t 3 --python render_exported_reindeer.py -- "$root/rigged" > export-render.log 2>&1

blender -b rigged/Reindeer_rigged.blend -t 2 --python check_deform_reindeer.py -- "$root/deform-final.json" > deform-final.log 2>&1
blender -b rigged/Reindeer_rigged.blend -t 3 --python render_detail_reindeer.py -- "$root/rigged/close_detail" > close-detail.log 2>&1

blender -b rigged/Reindeer_rigged.blend -t 2 --python check_horn_reindeer.py -- "$root/horn-final.json" > horn-final.log 2>&1

blender -b rigged/Reindeer_rigged.blend -t 2 --python check_landing_reindeer.py -- "$root/landing-final.json" > landing-final.log 2>&1
