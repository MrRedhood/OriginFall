#!/bin/bash
set -eu
root="$(cd "$(dirname "$0")" && pwd)"
cd "$root"
python validate_gorilla.py rigged/Gorilla_mobile.glb rigged/mobile_validation.json
python validate_gorilla.py rigged/Gorilla_HQ.glb rigged/HQ_validation.json
mkdir -p godot-gorilla godot-xdg/{cache,config,data}
cp rigged/Gorilla_{mobile,HQ}.glb godot-gorilla
cp check_gorilla.gd godot-gorilla/check.gd
cat > godot-gorilla/project.godot <<'EOF'
config_version=5
[application]
config/name="Gorilla export QA"
[rendering]
renderer/rendering_method="gl_compatibility"
rendering_method.mobile="gl_compatibility"
EOF
export XDG_DATA_HOME="$root/godot-xdg/data" XDG_CONFIG_HOME="$root/godot-xdg/config" XDG_CACHE_HOME="$root/godot-xdg/cache"
godot --headless --editor --path godot-gorilla --import > godot-import.log 2>&1
for tier in mobile HQ; do
 godot --headless --path godot-gorilla --script check.gd -- "res://Gorilla_${tier}.glb" > "godot_${tier}.log" 2>&1
 grep FAUNA_IMPORT_OK "godot_${tier}.log"
done
blender -b rigged/Gorilla_rigged.blend -t 3 --python reopen_gorilla.py -- "$root/rigged/reopen.json" > reopen.log 2>&1
blender -b rigged/Gorilla_rigged.blend -t 3 --python render_pose_gorilla.py -- "$root/rigged/preview" > poses.log 2>&1
blender -b -t 3 --python render_exported_gorilla.py -- "$root/rigged" > export-render.log 2>&1
