#!/bin/bash
set -eu
root="$(cd "$(dirname "$0")" && pwd)"
cd "$root"
python validate_chimpanzee.py rigged/Chimpanzee_mobile.glb rigged/mobile_validation.json
python validate_chimpanzee.py rigged/Chimpanzee_HQ.glb rigged/HQ_validation.json
mkdir -p godot-chimpanzee godot-xdg/{cache,config,data}
cp rigged/Chimpanzee_{mobile,HQ}.glb godot-chimpanzee
cp check_chimpanzee.gd godot-chimpanzee/check.gd
cat > godot-chimpanzee/project.godot <<'EOF'
config_version=5
[application]
config/name="Chimpanzee export QA"
[rendering]
renderer/rendering_method="gl_compatibility"
rendering_method.mobile="gl_compatibility"
EOF
export XDG_DATA_HOME="$root/godot-xdg/data" XDG_CONFIG_HOME="$root/godot-xdg/config" XDG_CACHE_HOME="$root/godot-xdg/cache"
godot --headless --editor --path godot-chimpanzee --import > godot-import.log 2>&1
for tier in mobile HQ; do
 godot --headless --path godot-chimpanzee --script check.gd -- "res://Chimpanzee_${tier}.glb" > "godot_${tier}.log" 2>&1
 grep FAUNA_IMPORT_OK "godot_${tier}.log"
done
blender -b rigged/Chimpanzee_rigged.blend -t 3 --python reopen_chimpanzee.py -- "$root/rigged/reopen.json" > reopen.log 2>&1
blender -b rigged/Chimpanzee_rigged.blend -t 3 --python render_pose_chimpanzee.py -- "$root/rigged/preview" > poses.log 2>&1
blender -b -t 3 --python render_exported_chimpanzee.py -- "$root/rigged" > export-render.log 2>&1
