#!/usr/bin/env bash
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$here/setup_sources.sh"
shard="${1:?shard 0-3}"
mapfile -t ids < <(python3 - "$here/npc_reference_roster.json" "$shard" <<'PY'
import sys,json
r=json.load(open(sys.argv[1]));i=int(sys.argv[2]);assert 0<=i<4
for p in r[i*13:(i+1)*13]:print(p["id"])
PY
)
[[ "${#ids[@]}" -eq 13 ]]
mkdir -p npc_logs npc_characters npc_runtime npc_renders
for id in "${ids[@]}"; do
 "$blender" -b -t 4 --factory-startup --python-exit-code 1 --python "$here/generate_npcs.py" -- "$id" > "npc_logs/generate_$id.log" 2>&1 || { tail -60 "npc_logs/generate_$id.log"; exit 1; }
 grep '^GENERATED' "npc_logs/generate_$id.log"
 "$blender" -b "npc_characters/$id.blend" -t 4 --python-exit-code 1 --python animate_story_faces.py > "npc_logs/face_$id.log" 2>&1 || { tail -60 "npc_logs/face_$id.log"; exit 1; }
 "$blender" -b "npc_characters/$id.blend" -t 4 --python-exit-code 1 --python "$here/smooth_cloth_weights.py" > "npc_logs/smooth_$id.log" 2>&1 || { tail -60 "npc_logs/smooth_$id.log"; exit 1; }
 for tier in R0 R1 R2; do
  "$blender" -b "npc_characters/$id.blend" -t 4 --python-exit-code 1 --python "$here/export_npc.py" -- "$tier" > "npc_logs/export_${id}_$tier.log" 2>&1 || { tail -60 "npc_logs/export_${id}_$tier.log"; exit 1; }
  grep '^EXPORTED' "npc_logs/export_${id}_$tier.log"
 done
 "$blender" -b "npc_characters/$id.blend" -t 4 --python-exit-code 1 --python "$here/render_npc.py" > "npc_logs/render_$id.log" 2>&1 || { tail -60 "npc_logs/render_$id.log"; exit 1; }
done
python3 verify_story_glb.py npc_runtime | tee npc_logs/binary_qa.log
grep -F 'STORY_BINARY_QA files=39 failures=0' npc_logs/binary_qa.log
"${GODOT:-godot}" --headless --path qa_project --script res://verify_story_character.gd -- "$PWD/npc_runtime" | tee npc_logs/godot_qa.log
grep -E 'STORY_GODOT_QA files=39 checks=[0-9]+ failures=0' npc_logs/godot_qa.log
