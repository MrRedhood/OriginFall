#!/bin/bash
set -eu
root="$(cd "$(dirname "$0")" && pwd)"
cd "$root"
python validate_crocodile.py rigged/Crocodile_mobile.glb rigged/mobile_validation.json
python validate_crocodile.py rigged/Crocodile_HQ.glb rigged/HQ_validation.json
mkdir -p godot-crocodile godot-xdg/{cache,config,data}
cp rigged/Crocodile_{mobile,HQ}.glb godot-crocodile
cp check_crocodile.gd godot-crocodile/check.gd
cat > godot-crocodile/project.godot <<'EOF'
config_version=5
[application]
config/name="Crocodile export QA"
[rendering]
renderer/rendering_method="gl_compatibility"
rendering_method.mobile="gl_compatibility"
EOF
export XDG_DATA_HOME="$root/godot-xdg/data" XDG_CONFIG_HOME="$root/godot-xdg/config" XDG_CACHE_HOME="$root/godot-xdg/cache"
godot --headless --editor --path godot-crocodile --import > godot-import.log 2>&1
for tier in mobile HQ; do
 godot --headless --path godot-crocodile --script check.gd -- "res://Crocodile_${tier}.glb" > "godot_${tier}.log" 2>&1
 grep FAUNA_IMPORT_OK "godot_${tier}.log"
done
blender -b rigged/Crocodile_rigged.blend -t 3 --python-exit-code 1 --python reopen_crocodile.py -- "$root/rigged/reopen.json" > reopen.log 2>&1
blender -b rigged/Crocodile_rigged.blend -t 3 --python-exit-code 1 --python render_pose_crocodile.py -- "$root/rigged/preview" > poses.log 2>&1
blender -b -t 3 --python-exit-code 1 --python render_exported_crocodile.py -- "$root/rigged" > export-render.log 2>&1

blender -b rigged/Crocodile_rigged.blend -t 2 --python-exit-code 1 --python check_deform_crocodile.py -- "$root/deform-final.json" > deform-final.log 2>&1
blender -b rigged/Crocodile_rigged.blend -t 3 --python-exit-code 1 --python render_detail_crocodile.py -- "$root/rigged/close_detail" > close-detail.log 2>&1


blender -b rigged/Crocodile_rigged.blend -t 2 --python-exit-code 1 --python check_tail_crocodile.py -- "$root/tail-final.json" > tail-final.log 2>&1


blender -b rigged/Crocodile_rigged.blend -t 2 --python-exit-code 1 --python check_landing_crocodile.py -- "$root/landing-final.json" > landing-final.log 2>&1

blender -b rigged/Crocodile_rigged.blend -t 2 --python-exit-code 1 --python check_jaw_crocodile.py -- "$root/jaw-final.json" > jaw-final.log 2>&1
