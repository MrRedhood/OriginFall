#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
: "${BLENDER:?}" "${GODOT:?}" "${ORIGINAL_SOURCE_DIR:?}"
mkdir -p logs candidates previews qa_project/models
python3 rehydrate_source.py "$ORIGINAL_SOURCE_DIR" "$PWD"
"$BLENDER" -b WaterBuffalo_RIGGED.blend -t 4 --python-exit-code 1 --python improve_buffalo.py > logs/master.log 2>&1
for tier in R0 R1 R2; do
 "$BLENDER" -b candidates/PAN-000027_FP_MASTER.blend -t 4 --python-exit-code 1 --python export_buffalo_fp.py -- "$tier" > "logs/export_$tier.log" 2>&1
 "$BLENDER" -b -t 4 --python-exit-code 1 --python verify_pose_deformation.py -- "candidates/PAN-000027_FP_$tier.glb" > "logs/pose_$tier.log" 2>&1
done
python3 verify_buffalo_glbs.py | tee logs/binary.log
grep -q 'BUFFALO_FP_BINARY_QA 3 failures=0' logs/binary.log
"$BLENDER" -b candidates/PAN-000027_FP_MASTER.blend -t 4 --python-exit-code 1 --python verify_master.py > logs/master_qa.log 2>&1
grep -q 'BUFFALO_MASTER_QA 24' logs/master_qa.log
cp candidates/PAN-000027_FP_R?.glb qa_project/models/
"$GODOT" --headless --path qa_project --editor --import --quit > logs/godot_import.log 2>&1
"$GODOT" --headless --path qa_project --script test.gd > logs/godot.log 2>&1
grep -q 'BUFFALO_FP_GODOT_QA checks=159 failures=0' logs/godot.log
"$BLENDER" -b candidates/PAN-000027_FP_MASTER.blend -t 4 --python-exit-code 1 --python render_buffalo_fp.py > logs/master_render.log 2>&1
"$BLENDER" -b -t 4 --python-exit-code 1 --python render_buffalo_fp.py -- candidates/PAN-000027_FP_R0.glb > logs/runtime_render.log 2>&1
