#!/bin/bash
set -eu
root="$(cd "$(dirname "$0")" && pwd)"
cd "$root"
python validate_baboon.py rigged/Baboon_mobile.glb rigged/mobile_validation.json
python validate_baboon.py rigged/Baboon_HQ.glb rigged/HQ_validation.json
mkdir -p godot-baboon godot-xdg/{cache,config,data}
cp rigged/Baboon_{mobile,HQ}.glb godot-baboon
cp check_baboon.gd godot-baboon/check.gd
cat > godot-baboon/project.godot <<'EOF'
config_version=5
[application]
config/name="Baboon export QA"
[rendering]
renderer/rendering_method="gl_compatibility"
rendering_method.mobile="gl_compatibility"
EOF
export XDG_DATA_HOME="$root/godot-xdg/data" XDG_CONFIG_HOME="$root/godot-xdg/config" XDG_CACHE_HOME="$root/godot-xdg/cache"
godot --headless --editor --path godot-baboon --import > godot-import.log 2>&1
for tier in mobile HQ; do
 godot --headless --path godot-baboon --script check.gd -- "res://Baboon_${tier}.glb" > "godot_${tier}.log" 2>&1
 grep FAUNA_IMPORT_OK "godot_${tier}.log"
done
blender -b rigged/Baboon_rigged.blend -t 3 --python reopen_baboon.py -- "$root/rigged/reopen.json" > reopen.log 2>&1
blender -b rigged/Baboon_rigged.blend -t 3 --python render_pose_baboon.py -- "$root/rigged/preview" > poses.log 2>&1
blender -b -t 3 --python render_exported_baboon.py -- "$root/rigged" > export-render.log 2>&1

blender -b rigged/Baboon_rigged.blend -t 2 --python check_deform_baboon.py -- "$root/deform-final.json" > deform-final.log 2>&1
