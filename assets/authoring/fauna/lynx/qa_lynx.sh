#!/bin/bash
set -eu
root="$(cd "$(dirname "$0")" && pwd)"
cd "$root"
python validate_lynx.py rigged/Lynx_mobile.glb rigged/mobile_validation.json
python validate_lynx.py rigged/Lynx_HQ.glb rigged/HQ_validation.json
mkdir -p godot-lynx godot-xdg/{cache,config,data}
cp rigged/Lynx_{mobile,HQ}.glb godot-lynx
cp check_lynx.gd godot-lynx/check.gd
cat > godot-lynx/project.godot <<'EOF'
config_version=5
[application]
config/name="Lynx export QA"
[rendering]
renderer/rendering_method="gl_compatibility"
rendering_method.mobile="gl_compatibility"
EOF
export XDG_DATA_HOME="$root/godot-xdg/data" XDG_CONFIG_HOME="$root/godot-xdg/config" XDG_CACHE_HOME="$root/godot-xdg/cache"
godot --headless --editor --path godot-lynx --import > godot-import.log 2>&1
for tier in mobile HQ; do
 godot --headless --path godot-lynx --script check.gd -- "res://Lynx_${tier}.glb" > "godot_${tier}.log" 2>&1
 grep FAUNA_IMPORT_OK "godot_${tier}.log"
done
blender -b rigged/Lynx_rigged.blend -t 3 --python reopen_lynx.py -- "$root/rigged/reopen.json" > reopen.log 2>&1
blender -b rigged/Lynx_rigged.blend -t 3 --python render_pose_lynx.py -- "$root/rigged/preview" > poses.log 2>&1
blender -b -t 3 --python render_exported_lynx.py -- "$root/rigged" > export-render.log 2>&1

blender -b rigged/Lynx_rigged.blend -t 2 --python check_deform_lynx.py -- "$root/deform-final.json" > deform-final.log 2>&1
blender -b rigged/Lynx_rigged.blend -t 3 --python render_detail_lynx.py -- "$root/rigged/close_detail" > close-detail.log 2>&1


blender -b rigged/Lynx_rigged.blend -t 2 --python check_tail_lynx.py -- "$root/tail-final.json" > tail-final.log 2>&1

blender -b rigged/Lynx_rigged.blend -t 2 --python check_tuft_lynx.py -- "$root/tuft-final.json" > tuft-final.log 2>&1
