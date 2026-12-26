#!/bin/bash
set -eu
root="$(cd "$(dirname "$0")" && pwd)"
cd "$root"
python validate_panda.py rigged/Giant_Panda_mobile.glb rigged/mobile_validation.json
python validate_panda.py rigged/Giant_Panda_HQ.glb rigged/HQ_validation.json
mkdir -p godot-panda godot-xdg/{cache,config,data}
cp rigged/Giant_Panda_{mobile,HQ}.glb godot-panda
cp check_panda.gd godot-panda/check.gd
cat > godot-panda/project.godot <<'EOF'
config_version=5
[application]
config/name="Panda export QA"
[rendering]
renderer/rendering_method="gl_compatibility"
rendering_method.mobile="gl_compatibility"
EOF
export XDG_DATA_HOME="$root/godot-xdg/data" XDG_CONFIG_HOME="$root/godot-xdg/config" XDG_CACHE_HOME="$root/godot-xdg/cache"
godot --headless --editor --path godot-panda --import > godot-import.log 2>&1
for tier in mobile HQ; do
 godot --headless --path godot-panda --script check.gd -- "res://Giant_Panda_${tier}.glb" > "godot_${tier}.log" 2>&1
 grep FAUNA_IMPORT_OK "godot_${tier}.log"
done
blender -b rigged/Giant_Panda_rigged.blend -t 3 --python reopen_panda.py -- "$root/rigged/reopen.json" > reopen.log 2>&1
blender -b rigged/Giant_Panda_rigged.blend -t 3 --python render_pose_panda.py -- "$root/rigged/preview" > poses.log 2>&1
blender -b -t 3 --python render_exported_panda.py -- "$root/rigged" > export-render.log 2>&1
