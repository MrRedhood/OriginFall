#!/bin/bash
set -eu
root="$(cd "$(dirname "$0")" && pwd)"
cd "$root"
python validate_mountaingoat.py rigged/MountainGoat_mobile.glb rigged/mobile_validation.json
python validate_mountaingoat.py rigged/MountainGoat_HQ.glb rigged/HQ_validation.json
mkdir -p godot-mountaingoat godot-xdg/{cache,config,data}
cp rigged/MountainGoat_{mobile,HQ}.glb godot-mountaingoat
cp check_mountaingoat.gd godot-mountaingoat/check.gd
cat > godot-mountaingoat/project.godot <<'EOF'
config_version=5
[application]
config/name="MountainGoat export QA"
[rendering]
renderer/rendering_method="gl_compatibility"
rendering_method.mobile="gl_compatibility"
EOF
export XDG_DATA_HOME="$root/godot-xdg/data" XDG_CONFIG_HOME="$root/godot-xdg/config" XDG_CACHE_HOME="$root/godot-xdg/cache"
godot --headless --editor --path godot-mountaingoat --import > godot-import.log 2>&1
for tier in mobile HQ; do
 godot --headless --path godot-mountaingoat --script check.gd -- "res://MountainGoat_${tier}.glb" > "godot_${tier}.log" 2>&1
 grep FAUNA_IMPORT_OK "godot_${tier}.log"
done
blender -b rigged/MountainGoat_rigged.blend -t 3 --python reopen_mountaingoat.py -- "$root/rigged/reopen.json" > reopen.log 2>&1
blender -b rigged/MountainGoat_rigged.blend -t 3 --python render_pose_mountaingoat.py -- "$root/rigged/preview" > poses.log 2>&1
blender -b -t 3 --python render_exported_mountaingoat.py -- "$root/rigged" > export-render.log 2>&1

blender -b rigged/MountainGoat_rigged.blend -t 2 --python check_deform_mountaingoat.py -- "$root/deform-final.json" > deform-final.log 2>&1
blender -b rigged/MountainGoat_rigged.blend -t 3 --python render_detail_mountaingoat.py -- "$root/rigged/close_detail" > close-detail.log 2>&1
