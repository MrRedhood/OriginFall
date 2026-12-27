#!/bin/bash
set -eu
root="$(cd "$(dirname "$0")" && pwd)"
cd "$root"
python validate_alligator.py rigged/Alligator_mobile.glb rigged/mobile_validation.json
python validate_alligator.py rigged/Alligator_HQ.glb rigged/HQ_validation.json
mkdir -p godot-alligator godot-xdg/{cache,config,data}
cp rigged/Alligator_{mobile,HQ}.glb godot-alligator
cp check_alligator.gd godot-alligator/check.gd
cat > godot-alligator/project.godot <<'EOF'
config_version=5
[application]
config/name="Alligator export QA"
[rendering]
renderer/rendering_method="gl_compatibility"
rendering_method.mobile="gl_compatibility"
EOF
export XDG_DATA_HOME="$root/godot-xdg/data" XDG_CONFIG_HOME="$root/godot-xdg/config" XDG_CACHE_HOME="$root/godot-xdg/cache"
godot --headless --editor --path godot-alligator --import > godot-import.log 2>&1
for tier in mobile HQ; do
 godot --headless --path godot-alligator --script check.gd -- "res://Alligator_${tier}.glb" > "godot_${tier}.log" 2>&1
 grep FAUNA_IMPORT_OK "godot_${tier}.log"
done
blender -b rigged/Alligator_rigged.blend -t 3 --python-exit-code 1 --python reopen_alligator.py -- "$root/rigged/reopen.json" > reopen.log 2>&1
blender -b rigged/Alligator_rigged.blend -t 3 --python-exit-code 1 --python render_pose_alligator.py -- "$root/rigged/preview" > poses.log 2>&1
blender -b -t 3 --python-exit-code 1 --python render_exported_alligator.py -- "$root/rigged" > export-render.log 2>&1

blender -b rigged/Alligator_rigged.blend -t 2 --python-exit-code 1 --python check_deform_alligator.py -- "$root/deform-final.json" > deform-final.log 2>&1
blender -b rigged/Alligator_rigged.blend -t 3 --python-exit-code 1 --python render_detail_alligator.py -- "$root/rigged/close_detail" > close-detail.log 2>&1


blender -b rigged/Alligator_rigged.blend -t 2 --python-exit-code 1 --python check_tail_alligator.py -- "$root/tail-final.json" > tail-final.log 2>&1


blender -b rigged/Alligator_rigged.blend -t 2 --python-exit-code 1 --python check_landing_alligator.py -- "$root/landing-final.json" > landing-final.log 2>&1

blender -b rigged/Alligator_rigged.blend -t 2 --python-exit-code 1 --python check_jaw_alligator.py -- "$root/jaw-final.json" > jaw-final.log 2>&1

