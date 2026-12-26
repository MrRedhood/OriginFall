#!/bin/bash
set -eu
root="$(cd "$(dirname "$0")" && pwd)"
cd "$root"
python validate_wildboar.py rigged/WildBoar_mobile.glb rigged/mobile_validation.json
python validate_wildboar.py rigged/WildBoar_HQ.glb rigged/HQ_validation.json
mkdir -p godot-wildboar godot-xdg/{cache,config,data}
cp rigged/WildBoar_{mobile,HQ}.glb godot-wildboar
cp check_wildboar.gd godot-wildboar/check.gd
cat > godot-wildboar/project.godot <<'EOF'
config_version=5
[application]
config/name="WildBoar export QA"
[rendering]
renderer/rendering_method="gl_compatibility"
rendering_method.mobile="gl_compatibility"
EOF
export XDG_DATA_HOME="$root/godot-xdg/data" XDG_CONFIG_HOME="$root/godot-xdg/config" XDG_CACHE_HOME="$root/godot-xdg/cache"
godot --headless --editor --path godot-wildboar --import > godot-import.log 2>&1
for tier in mobile HQ; do
 godot --headless --path godot-wildboar --script check.gd -- "res://WildBoar_${tier}.glb" > "godot_${tier}.log" 2>&1
 grep FAUNA_IMPORT_OK "godot_${tier}.log"
done
blender -b rigged/WildBoar_rigged.blend -t 3 --python-exit-code 1 --python reopen_wildboar.py -- "$root/rigged/reopen.json" > reopen.log 2>&1
blender -b rigged/WildBoar_rigged.blend -t 3 --python-exit-code 1 --python render_pose_wildboar.py -- "$root/rigged/preview" > poses.log 2>&1
blender -b -t 3 --python-exit-code 1 --python render_exported_wildboar.py -- "$root/rigged" > export-render.log 2>&1

blender -b rigged/WildBoar_rigged.blend -t 2 --python-exit-code 1 --python check_deform_wildboar.py -- "$root/deform-final.json" > deform-final.log 2>&1
blender -b rigged/WildBoar_rigged.blend -t 3 --python-exit-code 1 --python render_detail_wildboar.py -- "$root/rigged/close_detail" > close-detail.log 2>&1

blender -b rigged/WildBoar_rigged.blend -t 2 --python-exit-code 1 --python check_horn_wildboar.py -- "$root/horn-final.json" > horn-final.log 2>&1

blender -b rigged/WildBoar_rigged.blend -t 2 --python-exit-code 1 --python check_landing_wildboar.py -- "$root/landing-final.json" > landing-final.log 2>&1
