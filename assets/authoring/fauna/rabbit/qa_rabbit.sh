#!/bin/bash
set -eu
root="$(cd "$(dirname "$0")" && pwd)"
cd "$root"
python validate_rabbit.py rigged/Rabbit_mobile.glb rigged/mobile_validation.json
python validate_rabbit.py rigged/Rabbit_HQ.glb rigged/HQ_validation.json
mkdir -p godot-rabbit godot-xdg/{cache,config,data}
cp rigged/Rabbit_{mobile,HQ}.glb godot-rabbit
cp check_rabbit.gd godot-rabbit/check.gd
cat > godot-rabbit/project.godot <<'EOF'
config_version=5
[application]
config/name="Rabbit export QA"
[rendering]
renderer/rendering_method="gl_compatibility"
rendering_method.mobile="gl_compatibility"
EOF
export XDG_DATA_HOME="$root/godot-xdg/data" XDG_CONFIG_HOME="$root/godot-xdg/config" XDG_CACHE_HOME="$root/godot-xdg/cache"
godot --headless --editor --path godot-rabbit --import > godot-import.log 2>&1
for tier in mobile HQ; do
 godot --headless --path godot-rabbit --script check.gd -- "res://Rabbit_${tier}.glb" > "godot_${tier}.log" 2>&1
 grep FAUNA_IMPORT_OK "godot_${tier}.log"
done
blender -b rigged/Rabbit_rigged.blend -t 3 --python-exit-code 1 --python reopen_rabbit.py -- "$root/rigged/reopen.json" > reopen.log 2>&1
blender -b rigged/Rabbit_rigged.blend -t 3 --python-exit-code 1 --python render_pose_rabbit.py -- "$root/rigged/preview" > poses.log 2>&1
blender -b -t 3 --python-exit-code 1 --python render_exported_rabbit.py -- "$root/rigged" > export-render.log 2>&1

blender -b rigged/Rabbit_rigged.blend -t 2 --python-exit-code 1 --python check_deform_rabbit.py -- "$root/deform-final.json" > deform-final.log 2>&1
blender -b rigged/Rabbit_rigged.blend -t 3 --python-exit-code 1 --python render_detail_rabbit.py -- "$root/rigged/close_detail" > close-detail.log 2>&1


blender -b rigged/Rabbit_rigged.blend -t 2 --python-exit-code 1 --python check_tail_rabbit.py -- "$root/tail-final.json" > tail-final.log 2>&1

blender -b rigged/Rabbit_rigged.blend -t 2 --python-exit-code 1 --python check_tuft_rabbit.py -- "$root/tuft-final.json" > tuft-final.log 2>&1

blender -b rigged/Rabbit_rigged.blend -t 2 --python-exit-code 1 --python check_landing_rabbit.py -- "$root/landing-final.json" > landing-final.log 2>&1
