#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
: "${BLENDER:?}" "${GODOT:?}" "${ORIGINAL_SOURCE_DIR:?}"
mkdir -p logs candidates previews qa_project/models working
python3 rehydrate_source.py "$ORIGINAL_SOURCE_DIR"
"$BLENDER" -b source_original/African_Elephant_SKIN_REPAIRED.blend -t 4 --python-exit-code 1 --python rig_draft.py > logs/rig_draft.log 2>&1
"$BLENDER" -b working/FAU-000001_FP_WEIGHTED_DRAFT.blend -t 4 --python-exit-code 1 --python refine_weights.py > logs/weights.log 2>&1
"$BLENDER" -b working/FAU-000001_WEIGHT_REFINED.blend -t 4 --python-exit-code 1 --python refine_visual.py > logs/visual.log 2>&1
"$BLENDER" -b working/FAU-000001_FP_MASTER.blend -t 4 --python-exit-code 1 --python verify_master.py > logs/master_qa.log 2>&1
grep -q 'ELEPHANT_MASTER_QA 24' logs/master_qa.log
for tier in R0 R1 R2; do
 "$BLENDER" -b working/FAU-000001_FP_MASTER.blend -t 4 --python-exit-code 1 --python export_elephant_fp.py -- "$tier" > "logs/export_$tier.log" 2>&1
 "$BLENDER" -b -t 4 --python-exit-code 1 --python verify_pose_deformation.py -- "candidates/FAU-000001_FP_$tier.glb" > "logs/pose_$tier.log" 2>&1
done
python3 verify_elephant_glbs.py | tee logs/binary.log
grep -q 'ELEPHANT_FP_BINARY_QA 3 failures=0' logs/binary.log
cp candidates/FAU-000001_FP_R?.glb qa_project/models/
"$GODOT" --headless --path qa_project --editor --import --quit > logs/godot_import.log 2>&1
"$GODOT" --headless --path qa_project --script test.gd > logs/godot.log 2>&1
grep -q 'ELEPHANT_FP_GODOT_QA checks=159 failures=0' logs/godot.log
"$BLENDER" -b working/FAU-000001_FP_MASTER.blend -t 4 --python-exit-code 1 --python render_refined.py > logs/master_render.log 2>&1
"$BLENDER" -b -t 4 --python-exit-code 1 --python render_refined.py -- candidates/FAU-000001_FP_R0.glb > logs/runtime_render.log 2>&1
cp working/FAU-000001_FP_MASTER.blend candidates/
cp working/elephant_master_qa.json working/visual_refinement.json working/weight_transfer_draft.json candidates/
