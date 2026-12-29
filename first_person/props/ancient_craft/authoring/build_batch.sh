#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
: "${BLENDER:?}" "${GODOT:?}"
mkdir -p candidates logs qa_project/models godot_home/{data,config,cache}
export XDG_DATA_HOME="$PWD/godot_home/data" XDG_CONFIG_HOME="$PWD/godot_home/config" XDG_CACHE_HOME="$PWD/godot_home/cache"
for id in FOD-000006 FOD-000007 FOD-000010 FOD-000016; do
 "$BLENDER" -b -t 4 --python-exit-code 1 --python build_props.py -- "$id" > "logs/${id}_build.log" 2>&1
 for tier in R0 R1 R2; do
  "$BLENDER" -b "candidates/${id}_FP_CRAFT_MASTER.blend" -t 4 --python-exit-code 1 --python export_prop_candidates.py -- "$tier" > "logs/${id}_$tier.log" 2>&1
 done
 "$BLENDER" -b -t 4 --python-exit-code 1 --python render_runtime.py -- "candidates/${id}_FP_CRAFT_MASTER_R0.glb" > "logs/${id}_import.log" 2>&1
 "$BLENDER" -b "${id}_FP_CRAFT_MASTER_R0_preview.blend" -t 4 --python-exit-code 1 --python render_prop.py > "logs/${id}_render.log" 2>&1
done
python3 verify_craft_glbs.py | tee logs/binary.log
grep -q 'CRAFT_BINARY_QA 12 failures=0' logs/binary.log
cp candidates/*.glb qa_project/models/
"$GODOT" --headless --path qa_project --editor --import --quit > logs/godot_import.log 2>&1
"$GODOT" --headless --path qa_project --script test.gd > logs/godot_qa.log 2>&1
grep -q 'CRAFT_GODOT_QA 186 checks failures=0' logs/godot_qa.log
