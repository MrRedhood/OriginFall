#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
: "${BLENDER:?}" "${GODOT:?}" "${ORIGINAL_SOURCE_DIR:?}"
mkdir -p logs candidates previews qa_project/models
python3 rehydrate_source.py "$ORIGINAL_SOURCE_DIR" "$PWD"
"$BLENDER" -b Grey_Wolf_SKIN_REPAIRED.blend -t 4 --python-exit-code 1 --python extract_repaired_skin.py > logs/repaired_skin.log 2>&1
"$BLENDER" -b Grey_Wolf_RIGGED.blend -t 4 --python-exit-code 1 --python improve_wolf.py > logs/master.log 2>&1
for tier in R0 R1 R2; do
 "$BLENDER" -b candidates/FAU-000006_FP_MASTER.blend -t 4 --python-exit-code 1 --python export_wolf_fp.py -- "$tier" > "logs/export_$tier.log" 2>&1
 "$BLENDER" -b -t 4 --python-exit-code 1 --python verify_pose_deformation.py -- "candidates/FAU-000006_FP_$tier.glb" > "logs/pose_$tier.log" 2>&1
done
python3 verify_wolf_glbs.py | tee logs/binary.log
grep -q 'WOLF_FP_BINARY_QA 3 failures=0' logs/binary.log
"$BLENDER" -b candidates/FAU-000006_FP_MASTER.blend -t 4 --python-exit-code 1 --python verify_master.py > logs/master_qa.log 2>&1
grep -q 'WOLF_MASTER_QA 24' logs/master_qa.log
cp candidates/FAU-000006_FP_R?.glb qa_project/models/
"$GODOT" --headless --path qa_project --editor --import --quit > logs/godot_import.log 2>&1
"$GODOT" --headless --path qa_project --script test.gd > logs/godot.log 2>&1
grep -q 'WOLF_FP_GODOT_QA checks=159 failures=0' logs/godot.log
"$BLENDER" -b candidates/FAU-000006_FP_MASTER.blend -t 4 --python-exit-code 1 --python render_wolf_fp.py > logs/master_render.log 2>&1
"$BLENDER" -b -t 4 --python-exit-code 1 --python render_wolf_fp.py -- candidates/FAU-000006_FP_R0.glb > logs/runtime_render.log 2>&1
