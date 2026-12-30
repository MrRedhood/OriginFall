#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
: "${BLENDER:?}" "${GODOT:?}" "${ORIGINAL_SOURCE_DIR:?}"
mkdir -p logs candidates previews qa_project/models working
python3 rehydrate_source.py "$ORIGINAL_SOURCE_DIR"
"$BLENDER" -b source_original/Rhinoceros_SKIN_REPAIRED.blend -t 4 --python-exit-code 1 --python rig_draft.py > logs/rig_draft.log 2>&1
"$BLENDER" -b working/FAU-000019_FP_WEIGHTED_DRAFT.blend -t 4 --python-exit-code 1 --python refine_weights.py > logs/weights.log 2>&1
"$BLENDER" -b working/FAU-000019_WEIGHT_REFINED.blend -t 4 --python-exit-code 1 --python refine_visual_draft.py > logs/visual_draft.log 2>&1
"$BLENDER" -b working/FAU-000019_VISUAL_DRAFT.blend -t 4 --python-exit-code 1 --python refine_rhino_material.py > logs/material.log 2>&1
"$BLENDER" -b working/FAU-000019_FP_MASTER.blend -t 4 --python-exit-code 1 --python verify_master.py > logs/master_qa.log 2>&1
grep -q 'RHINO_MASTER_QA 24' logs/master_qa.log
for tier in R0 R1 R2; do
 "$BLENDER" -b working/FAU-000019_FP_MASTER.blend -t 4 --python-exit-code 1 --python export_rhino_fp.py -- "$tier" > "logs/export_$tier.log" 2>&1
 "$BLENDER" -b -t 4 --python-exit-code 1 --python verify_pose_deformation.py -- "candidates/FAU-000019_FP_$tier.glb" > "logs/pose_$tier.log" 2>&1
done
python3 verify_rhino_glbs.py | tee logs/binary.log
grep -q 'RHINO_FP_BINARY_QA 3 failures=0' logs/binary.log
cp candidates/FAU-000019_FP_R?.glb qa_project/models/
"$GODOT" --headless --path qa_project --editor --import --quit > logs/godot_import.log 2>&1
"$GODOT" --headless --path qa_project --script test.gd > logs/godot.log 2>&1
grep -q 'RHINO_FP_GODOT_QA checks=159 failures=0' logs/godot.log
"$BLENDER" -b working/FAU-000019_FP_MASTER.blend -t 4 --python-exit-code 1 --python render_rhino.py > logs/master_render.log 2>&1
"$BLENDER" -b -t 4 --python-exit-code 1 --python render_rhino.py -- candidates/FAU-000019_FP_R0.glb > logs/runtime_render.log 2>&1
cp working/FAU-000019_FP_MASTER.blend candidates/
cp working/rhino_master_qa.json working/rhino_visual_receipt.json working/visual_draft.json working/weight_draft.json candidates/
