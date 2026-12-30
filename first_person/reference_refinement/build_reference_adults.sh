#!/usr/bin/env bash
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$here/setup_sources.sh"
mkdir -p reference_logs reference_characters reference_runtime reference_renders
for id in OM-A F24-A F28-A; do
 "$blender" -b -t 4 --factory-startup --python-exit-code 1 --python "$here/refine_adults.py" -- "$id" > "reference_logs/generate_$id.log" 2>&1 || { tail -60 "reference_logs/generate_$id.log"; exit 1; }
 "$blender" -b "reference_characters/OFST-$id.blend" -t 4 --python-exit-code 1 --python animate_story_faces.py > "reference_logs/face_$id.log" 2>&1 || { tail -60 "reference_logs/face_$id.log"; exit 1; }
 "$blender" -b "reference_characters/OFST-$id.blend" -t 4 --python-exit-code 1 --python "$here/smooth_cloth_weights.py" > "reference_logs/smooth_$id.log" 2>&1 || { tail -60 "reference_logs/smooth_$id.log"; exit 1; }
 "$blender" -b "reference_characters/OFST-$id.blend" -t 4 --python-exit-code 1 --python "$here/verify_master.py" -- "$PWD/../candidates/masters/OFST-$id.blend" "$PWD/reference_characters/OFST-$id-master-qa.json" > "reference_logs/master_$id.log" 2>&1 || { tail -60 "reference_logs/master_$id.log"; exit 1; }
 grep '^MASTER_REFERENCE_QA' "reference_logs/master_$id.log"
 for tier in R0 R1 R2; do
  "$blender" -b "reference_characters/OFST-$id.blend" -t 4 --python-exit-code 1 --python "$here/export_refinement.py" -- "$tier" > "reference_logs/export_${id}_$tier.log" 2>&1 || { tail -60 "reference_logs/export_${id}_$tier.log"; exit 1; }
  grep '^EXPORTED' "reference_logs/export_${id}_$tier.log"
 done
 "$blender" -b "reference_characters/OFST-$id.blend" -t 4 --python-exit-code 1 --python "$here/render_refinement.py" > "reference_logs/render_$id.log" 2>&1 || { tail -60 "reference_logs/render_$id.log"; exit 1; }
done
python3 verify_story_glb.py reference_runtime | tee reference_logs/binary_qa.log
grep -F 'STORY_BINARY_QA files=9 failures=0' reference_logs/binary_qa.log
"${GODOT:-godot}" --headless --path qa_project --script res://verify_story_character.gd -- "$PWD/reference_runtime" | tee reference_logs/godot_qa.log
grep -E 'STORY_GODOT_QA files=9 checks=[0-9]+ failures=0' reference_logs/godot_qa.log
