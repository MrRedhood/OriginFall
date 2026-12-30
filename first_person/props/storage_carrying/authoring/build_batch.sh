#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
: "${BLENDER:?}" "${GODOT:?}"
mkdir -p candidates logs qa_project/models godot_home/{data,config,cache}
export XDG_DATA_HOME="$PWD/godot_home/data" XDG_CONFIG_HOME="$PWD/godot_home/config" XDG_CACHE_HOME="$PWD/godot_home/cache"
for id in BLD-000021 BLD-000118 HUT-000101 VEH-000004; do
 for tier in MASTER R0 R1 R2; do
  "$BLENDER" -b -t 4 --python-exit-code 1 --python build_storage.py -- "$id" "$tier" > "logs/${id}_$tier.log" 2>&1
 done
 "$BLENDER" -b "candidates/${id}_FP_STORAGE_MASTER.blend" -t 4 --python-exit-code 1 --python render_prop.py > "logs/${id}_master_render.log" 2>&1
 "$BLENDER" -b -t 4 --python-exit-code 1 --python render_runtime.py -- "candidates/${id}_FP_STORAGE_R0.glb" > "logs/${id}_runtime_import.log" 2>&1
 "$BLENDER" -b "${id}_FP_STORAGE_R0_preview.blend" -t 4 --python-exit-code 1 --python render_prop.py > "logs/${id}_runtime_render.log" 2>&1
done
python3 verify_storage.py | tee logs/binary.log
grep -q 'STORAGE_BINARY_QA 12 failures=0' logs/binary.log
cp candidates/*_FP_STORAGE_R?.glb qa_project/models/
"$GODOT" --headless --path qa_project --editor --import --quit > logs/godot_import.log 2>&1
"$GODOT" --headless --path qa_project --script test.gd > logs/godot_qa.log 2>&1
grep -q 'STORAGE_GODOT_QA 273 checks failures=0' logs/godot_qa.log
