#!/bin/bash
set -eu
root="$(cd "$(dirname "$0")" && pwd)"
cd "$root"
python validate_camel.py rigged/Camel_mobile.glb rigged/mobile_validation.json
python validate_camel.py rigged/Camel_HQ.glb rigged/HQ_validation.json
mkdir -p godot-camel godot-xdg/{cache,config,data}
cp rigged/Camel_{mobile,HQ}.glb godot-camel
cp check_camel.gd godot-camel/check.gd
cat > godot-camel/project.godot <<'EOF'
config_version=5
[application]
config/name="Camel export QA"
[rendering]
renderer/rendering_method="gl_compatibility"
rendering_method.mobile="gl_compatibility"
EOF
export XDG_DATA_HOME="$root/godot-xdg/data" XDG_CONFIG_HOME="$root/godot-xdg/config" XDG_CACHE_HOME="$root/godot-xdg/cache"
godot --headless --editor --path godot-camel --import > godot-import.log 2>&1
for tier in mobile HQ; do
 godot --headless --path godot-camel --script check.gd -- "res://Camel_${tier}.glb" > "godot_${tier}.log" 2>&1
 grep FAUNA_IMPORT_OK "godot_${tier}.log"
done
blender -b rigged/Camel_rigged.blend -t 3 --python reopen_camel.py -- "$root/rigged/reopen.json" > reopen.log 2>&1
blender -b rigged/Camel_rigged.blend -t 3 --python render_pose_camel.py -- "$root/rigged/preview" > poses.log 2>&1
blender -b -t 3 --python render_exported_camel.py -- "$root/rigged" > export-render.log 2>&1

blender -b rigged/Camel_rigged.blend -t 2 --python check_deform_camel.py -- "$root/deform-final.json" > deform-final.log 2>&1
blender -b rigged/Camel_rigged.blend -t 3 --python render_detail_camel.py -- "$root/rigged/close_detail" > close-detail.log 2>&1
