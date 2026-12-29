#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
: "${BLENDER:?}" "${GODOT:?}"
mkdir -p candidates logs qa_project/models godot_home/{data,config,cache}
export XDG_DATA_HOME="$PWD/godot_home/data" XDG_CONFIG_HOME="$PWD/godot_home/config" XDG_CACHE_HOME="$PWD/godot_home/cache"
python3 download_pinned_props.py > logs/sources.log
"$BLENDER" -b -t 4 --python-exit-code 1 --python build_open_clay_pot.py > logs/master.log 2>&1
for tier in R0 R1 R2; do
 "$BLENDER" -b candidates/FOD-000005_FP_OPEN_MASTER.blend -t 4 --python-exit-code 1 --python export_prop_candidates.py -- "$tier" > "logs/export_$tier.log" 2>&1
done
python3 verify_prop_glbs.py |tee logs/binary.log
grep -q 'PROP_BINARY_QA 3 failures=0' logs/binary.log
cp candidates/*.glb qa_project/models/
"$GODOT" --headless --path qa_project --editor --import --quit > logs/godot_import.log 2>&1
"$GODOT" --headless --path qa_project --script test.gd -- 3 > logs/godot_qa.log 2>&1
grep -q 'PROP_GODOT_QA 13 checks; 3 imported GLBs' logs/godot_qa.log
"$BLENDER" -b candidates/FOD-000005_FP_OPEN_MASTER.blend -t 4 --python-exit-code 1 --python render_prop.py > logs/master_render.log 2>&1
"$BLENDER" -b -t 4 --python-exit-code 1 --python render_runtime.py > logs/runtime_import.log 2>&1
"$BLENDER" -b runtime_pot_R0.blend -t 4 --python-exit-code 1 --python render_prop.py > logs/runtime_render.log 2>&1
