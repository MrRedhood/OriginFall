#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
: "${BLENDER:?}" "${GODOT:?}" "${ORIGINAL_SOURCE_DIR:?}"
mkdir -p logs candidates previews qa_project/models godot_home/{data,config,cache}
export XDG_DATA_HOME="$PWD/godot_home/data" XDG_CONFIG_HOME="$PWD/godot_home/config" XDG_CACHE_HOME="$PWD/godot_home/cache"
python3 rehydrate_source.py "$ORIGINAL_SOURCE_DIR" "$PWD" > logs/source.log
"$BLENDER" -b African_Lion_REALISTIC.blend -t 4 --python-exit-code 1 --python improve_lion.py > logs/master.log 2>&1
for f in African_Lion_RIGGED.blend African_Lion_REALISTIC.blend candidates/FAU-000003_FP_MASTER.blend; do
 n=$(basename "$f" .blend)
 "$BLENDER" -b "$f" -t 4 --python-exit-code 1 --python fingerprint_rig.py -- "candidates/${n}_rig_signature.json" > "logs/${n}_signature.log" 2>&1
done
python3 - <<'PY'
import json
from pathlib import Path
r=Path("candidates");a,b,c=(json.loads((r/(n+"_rig_signature.json")).read_text()) for n in ("African_Lion_RIGGED","African_Lion_REALISTIC","FAU-000003_FP_MASTER"))
assert a["bone_signature"]==b["bone_signature"]==c["bone_signature"]
assert b["rig_actions_sha256"]==c["rig_actions_sha256"]
print("CANONICAL_BIND_AND_CURRENT_ACTIONS_UNCHANGED")
PY
for tier in R0 R1 R2; do
 "$BLENDER" -b candidates/FAU-000003_FP_MASTER.blend -t 4 --python-exit-code 1 --python export_lion_fp.py -- "$tier" > "logs/export_$tier.log" 2>&1
 "$BLENDER" -b -t 4 --python-exit-code 1 --python verify_pose_deformation.py -- "candidates/FAU-000003_FP_$tier.glb" > "logs/pose_$tier.log" 2>&1
done
python3 verify_lion_glbs.py | tee logs/binary.log
grep -q 'LION_FP_BINARY_QA 3 failures=0' logs/binary.log
"$BLENDER" -b candidates/FAU-000003_FP_MASTER.blend -t 4 --python-exit-code 1 --python verify_master.py > logs/master_qa.log 2>&1
grep -q 'LION_MASTER_QA 24' logs/master_qa.log
cp candidates/FAU-000003_FP_R?.glb qa_project/models/
"$GODOT" --headless --path qa_project --script test.gd > logs/godot.log 2>&1
grep -q 'LION_FP_GODOT_QA checks=159 failures=0' logs/godot.log
"$BLENDER" -b candidates/FAU-000003_FP_MASTER.blend -t 4 --python-exit-code 1 --python render_lion_fp.py > logs/master_render.log 2>&1
"$BLENDER" -b -t 4 --python-exit-code 1 --python render_lion_fp.py -- candidates/FAU-000003_FP_R0.glb > logs/runtime_render.log 2>&1
