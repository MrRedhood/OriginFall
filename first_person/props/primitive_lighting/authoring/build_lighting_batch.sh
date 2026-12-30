#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
: "${BLENDER:?}" "${GODOT:?}"
mkdir -p candidates logs qa_project/models godot_home/{data,config,cache}
export XDG_DATA_HOME="$PWD/godot_home/data" XDG_CONFIG_HOME="$PWD/godot_home/config" XDG_CACHE_HOME="$PWD/godot_home/cache"
for id in LGT-000007 LGT-000008 LGT-000009 LGT-000013 LGT-000014; do
 for tier in MASTER R0 R1 R2; do
  "$BLENDER" -b -t 4 --python-exit-code 1 --python build_lighting.py -- "$id" "$tier" > "logs/${id}_$tier.log" 2>&1
 done
 "$BLENDER" -b "candidates/${id}_FP_LIGHT_MASTER_lit.blend" -t 4 --python-exit-code 1 --python render_prop.py > "logs/${id}_master_render.log" 2>&1
 for state in lit off; do
  "$BLENDER" -b -t 4 --python-exit-code 1 --python render_runtime.py -- "candidates/${id}_FP_LIGHT_R0_${state}.glb" > "logs/${id}_${state}_runtime_import.log" 2>&1
  "$BLENDER" -b "${id}_FP_LIGHT_R0_${state}_preview.blend" -t 4 --python-exit-code 1 --python render_prop.py > "logs/${id}_${state}_runtime_render.log" 2>&1
 done
done
python3 verify_lighting.py | tee logs/binary.log
grep -q 'LIGHTING_BINARY_QA 30 files, 15 body geometry pairs, failures=0' logs/binary.log
cp candidates/*_FP_LIGHT_R?_*.glb qa_project/models/
"$GODOT" --headless --path qa_project --editor --import --quit > logs/godot_import.log 2>&1
"$GODOT" --headless --path qa_project --script test.gd > logs/godot_qa.log 2>&1
grep -q 'LIGHTING_GODOT_QA checks=612 failures=0' logs/godot_qa.log
