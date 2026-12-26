#!/bin/bash
set -eu
root="$(cd "$(dirname "$0")" && pwd)"
cd "$root"
python validate_dromedary.py rigged/Dromedary_mobile.glb rigged/mobile_validation.json
python validate_dromedary.py rigged/Dromedary_HQ.glb rigged/HQ_validation.json
mkdir -p godot-dromedary godot-xdg/{cache,config,data}
cp rigged/Dromedary_{mobile,HQ}.glb godot-dromedary
cp check_dromedary.gd godot-dromedary/check.gd
cat > godot-dromedary/project.godot <<'EOF'
config_version=5
[application]
config/name="Dromedary export QA"
[rendering]
renderer/rendering_method="gl_compatibility"
rendering_method.mobile="gl_compatibility"
EOF
export XDG_DATA_HOME="$root/godot-xdg/data" XDG_CONFIG_HOME="$root/godot-xdg/config" XDG_CACHE_HOME="$root/godot-xdg/cache"
godot --headless --editor --path godot-dromedary --import > godot-import.log 2>&1
for tier in mobile HQ; do
 godot --headless --path godot-dromedary --script check.gd -- "res://Dromedary_${tier}.glb" > "godot_${tier}.log" 2>&1
 grep FAUNA_IMPORT_OK "godot_${tier}.log"
done
blender -b rigged/Dromedary_rigged.blend -t 3 --python reopen_dromedary.py -- "$root/rigged/reopen.json" > reopen.log 2>&1
blender -b rigged/Dromedary_rigged.blend -t 3 --python render_pose_dromedary.py -- "$root/rigged/preview" > poses.log 2>&1
blender -b -t 3 --python render_exported_dromedary.py -- "$root/rigged" > export-render.log 2>&1

blender -b rigged/Dromedary_rigged.blend -t 2 --python check_deform_dromedary.py -- "$root/deform-final.json" > deform-final.log 2>&1
blender -b rigged/Dromedary_rigged.blend -t 3 --python render_detail_dromedary.py -- "$root/rigged/close_detail" > close-detail.log 2>&1
