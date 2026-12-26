#!/bin/bash
set -eu
root="$(cd "$(dirname "$0")" && pwd)"
cd "$root"
python validate_otter.py rigged/Otter_mobile.glb rigged/mobile_validation.json
python validate_otter.py rigged/Otter_HQ.glb rigged/HQ_validation.json
mkdir -p godot-otter godot-xdg/{cache,config,data}
cp rigged/Otter_{mobile,HQ}.glb godot-otter
cp check_otter.gd godot-otter/check.gd
cat > godot-otter/project.godot <<'EOF'
config_version=5
[application]
config/name="Otter export QA"
[rendering]
renderer/rendering_method="gl_compatibility"
rendering_method.mobile="gl_compatibility"
EOF
export XDG_DATA_HOME="$root/godot-xdg/data" XDG_CONFIG_HOME="$root/godot-xdg/config" XDG_CACHE_HOME="$root/godot-xdg/cache"
godot --headless --editor --path godot-otter --import > godot-import.log 2>&1
for tier in mobile HQ; do
 godot --headless --path godot-otter --script check.gd -- "res://Otter_${tier}.glb" > "godot_${tier}.log" 2>&1
 grep FAUNA_IMPORT_OK "godot_${tier}.log"
done
blender -b rigged/Otter_rigged.blend -t 3 --python-exit-code 1 --python reopen_otter.py -- "$root/rigged/reopen.json" > reopen.log 2>&1
blender -b rigged/Otter_rigged.blend -t 3 --python-exit-code 1 --python render_pose_otter.py -- "$root/rigged/preview" > poses.log 2>&1
blender -b -t 3 --python-exit-code 1 --python render_exported_otter.py -- "$root/rigged" > export-render.log 2>&1

blender -b rigged/Otter_rigged.blend -t 2 --python-exit-code 1 --python check_deform_otter.py -- "$root/deform-final.json" > deform-final.log 2>&1
blender -b rigged/Otter_rigged.blend -t 3 --python-exit-code 1 --python render_detail_otter.py -- "$root/rigged/close_detail" > close-detail.log 2>&1


blender -b rigged/Otter_rigged.blend -t 2 --python-exit-code 1 --python check_tail_otter.py -- "$root/tail-final.json" > tail-final.log 2>&1


blender -b rigged/Otter_rigged.blend -t 2 --python-exit-code 1 --python check_landing_otter.py -- "$root/landing-final.json" > landing-final.log 2>&1
