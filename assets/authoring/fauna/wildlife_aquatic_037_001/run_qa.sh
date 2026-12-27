#!/bin/bash
set -e
d=$(realpath "$1");base=$(dirname "$(realpath "$0")");k=$(basename "$d");cd "$d"
python "$base/verify_batch.py" "$d"
blender -b *.blend -t 2 --python-exit-code 1 --python "$base/reopen_batch.py" -- "$d/reopen.json" >reopen.log 2>&1
mkdir -p godotqa "/tmp/godot-$k"/{data,cache,config}
cp *.glb godotqa/
cp "$base/godot_verify.gd" godotqa/verify.gd
cat >godotqa/project.godot <<'EOF'
config_version=5
[application]
config/name="OriginFall legacy fauna QA"
[rendering]
renderer/rendering_method="gl_compatibility"
EOF
export XDG_DATA_HOME="/tmp/godot-$k/data" XDG_CACHE_HOME="/tmp/godot-$k/cache" XDG_CONFIG_HOME="/tmp/godot-$k/config"
godot --headless --path godotqa --editor --import --quit >godot_import.log 2>&1
n=$(python -c "import json; print(len(json.load(open('manifest.json'))['assets']))")
godot --headless --path godotqa --script verify.gd -- "res://$(basename *.glb)" "$n" >godot_verify.log 2>&1
cat godot_verify.log
