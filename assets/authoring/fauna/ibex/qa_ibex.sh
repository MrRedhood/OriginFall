#!/bin/bash
set -eu
root="$(cd "$(dirname "$0")" && pwd)"
cd "$root"
python validate_ibex.py rigged/Ibex_mobile.glb rigged/mobile_validation.json
python validate_ibex.py rigged/Ibex_HQ.glb rigged/HQ_validation.json
mkdir -p godot-ibex godot-xdg/{cache,config,data}
cp rigged/Ibex_{mobile,HQ}.glb godot-ibex
cp check_ibex.gd godot-ibex/check.gd
cat > godot-ibex/project.godot <<'EOF'
config_version=5
[application]
config/name="Ibex export QA"
[rendering]
renderer/rendering_method="gl_compatibility"
rendering_method.mobile="gl_compatibility"
EOF
export XDG_DATA_HOME="$root/godot-xdg/data" XDG_CONFIG_HOME="$root/godot-xdg/config" XDG_CACHE_HOME="$root/godot-xdg/cache"
godot --headless --editor --path godot-ibex --import > godot-import.log 2>&1
for tier in mobile HQ; do
 godot --headless --path godot-ibex --script check.gd -- "res://Ibex_${tier}.glb" > "godot_${tier}.log" 2>&1
 grep FAUNA_IMPORT_OK "godot_${tier}.log"
done
blender -b rigged/Ibex_rigged.blend -t 3 --python reopen_ibex.py -- "$root/rigged/reopen.json" > reopen.log 2>&1
blender -b rigged/Ibex_rigged.blend -t 3 --python render_pose_ibex.py -- "$root/rigged/preview" > poses.log 2>&1
blender -b -t 3 --python render_exported_ibex.py -- "$root/rigged" > export-render.log 2>&1

blender -b rigged/Ibex_rigged.blend -t 2 --python check_deform_ibex.py -- "$root/deform-final.json" > deform-final.log 2>&1
blender -b rigged/Ibex_rigged.blend -t 3 --python render_detail_ibex.py -- "$root/rigged/close_detail" > close-detail.log 2>&1

blender -b rigged/Ibex_rigged.blend -t 2 --python check_horn_ibex.py -- "$root/horn-final.json" > horn-final.log 2>&1
