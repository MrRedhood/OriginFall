#!/bin/bash
set -eu
root="$(cd "$(dirname "$0")" && pwd)"
cd "$root"
python validate_snowleopard.py rigged/SnowLeopard_mobile.glb rigged/mobile_validation.json
python validate_snowleopard.py rigged/SnowLeopard_HQ.glb rigged/HQ_validation.json
mkdir -p godot-snowleopard godot-xdg/{cache,config,data}
cp rigged/SnowLeopard_{mobile,HQ}.glb godot-snowleopard
cp check_snowleopard.gd godot-snowleopard/check.gd
cat > godot-snowleopard/project.godot <<'EOF'
config_version=5
[application]
config/name="SnowLeopard export QA"
[rendering]
renderer/rendering_method="gl_compatibility"
rendering_method.mobile="gl_compatibility"
EOF
export XDG_DATA_HOME="$root/godot-xdg/data" XDG_CONFIG_HOME="$root/godot-xdg/config" XDG_CACHE_HOME="$root/godot-xdg/cache"
godot --headless --editor --path godot-snowleopard --import > godot-import.log 2>&1
for tier in mobile HQ; do
 godot --headless --path godot-snowleopard --script check.gd -- "res://SnowLeopard_${tier}.glb" > "godot_${tier}.log" 2>&1
 grep FAUNA_IMPORT_OK "godot_${tier}.log"
done
blender -b rigged/SnowLeopard_rigged.blend -t 3 --python reopen_snowleopard.py -- "$root/rigged/reopen.json" > reopen.log 2>&1
blender -b rigged/SnowLeopard_rigged.blend -t 3 --python render_pose_snowleopard.py -- "$root/rigged/preview" > poses.log 2>&1
blender -b -t 3 --python render_exported_snowleopard.py -- "$root/rigged" > export-render.log 2>&1

blender -b rigged/SnowLeopard_rigged.blend -t 2 --python check_deform_snowleopard.py -- "$root/deform-final.json" > deform-final.log 2>&1
blender -b rigged/SnowLeopard_rigged.blend -t 3 --python render_detail_snowleopard.py -- "$root/rigged/close_detail" > close-detail.log 2>&1


blender -b rigged/SnowLeopard_rigged.blend -t 2 --python check_tail_snowleopard.py -- "$root/tail-final.json" > tail-final.log 2>&1
