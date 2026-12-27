#!/bin/bash
set -e
key=$1;title=$2;id=$3
cd "$(dirname "$0")/$key"
python validate_$key.py "rigged/${title}_mobile.glb" rigged/mobile_validation.json
python validate_$key.py "rigged/${title}_HQ.glb" rigged/HQ_validation.json
mkdir -p godotqa /tmp/godot-$key/{data,cache,config}
cp "rigged/${title}_mobile.glb" "rigged/${title}_HQ.glb" godotqa/
cp check_$key.gd godotqa/check.gd
cat >godotqa/project.godot <<'EOF'
config_version=5
[application]
config/name="OriginFall domestic fauna QA"
[rendering]
renderer/rendering_method="gl_compatibility"
EOF
export XDG_DATA_HOME=/tmp/godot-$key/data XDG_CACHE_HOME=/tmp/godot-$key/cache XDG_CONFIG_HOME=/tmp/godot-$key/config
godot --headless --path godotqa --editor --import --quit >godot_import.log 2>&1
for t in mobile HQ;do godot --headless --path godotqa --script check.gd -- "res://${title}_$t.glb" >godot_$t.log 2>&1;grep FAUNA_IMPORT_OK godot_$t.log;done
blender -b "rigged/${title}_rigged.blend" -t 2 --python-exit-code 1 --python ../render_foundational.py -- "$PWD/rigged/preview" "$id" >render.log 2>&1
grep VISUAL_RENDER_COMPLETE render.log
