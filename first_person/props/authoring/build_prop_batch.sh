#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p logs candidates qa_project/models
python download_pinned_props.py
for id in PFS-000001 HUT-000039 LGT-000040; do
 "$BLENDER" -b -t 4 --python-exit-code 1 --python build_prop_candidates.py -- "$id" > "logs/master_$id.log" 2>&1
 for tier in R0 R1 R2; do
  "$BLENDER" -b "candidates/${id}_FP_SCAN.blend" -t 4 --python-exit-code 1 --python export_prop_candidates.py -- "$tier" > "logs/export_${id}_$tier.log" 2>&1
 done
 "$BLENDER" -b "candidates/${id}_FP_SCAN.blend" -t 4 --python-exit-code 1 --python render_prop.py > "logs/render_$id.log" 2>&1
done
python verify_prop_glbs.py
cp candidates/*.glb qa_project/models/
"$GODOT" --headless --path qa_project --editor --import --quit > logs/import.log 2>&1
"$GODOT" --headless --path qa_project --script test.gd > logs/godot.log 2>&1
cat logs/godot.log
grep -q "PROP_GODOT_QA 37 checks; 9 imported GLBs" logs/godot.log
