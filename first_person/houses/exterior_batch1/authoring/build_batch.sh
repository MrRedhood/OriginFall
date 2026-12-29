#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
: "${BLENDER:?}" "${GODOT:?}"
mkdir -p candidates logs qa_project/models godot_home/{data,config,cache}
export XDG_DATA_HOME="$PWD/godot_home/data" XDG_CONFIG_HOME="$PWD/godot_home/config" XDG_CACHE_HOME="$PWD/godot_home/cache"
python3 fetch_selective_pbr.py > logs/sources.log
for a in adobe alpine bamboo; do
 case "$a" in adobe) id=BLD-001301;;alpine) id=BLD-001351;;bamboo) id=BLD-001281;;esac
 f="$a/${id}_FP_EXT_MASTER.blend"
 "$BLENDER" -b -t 4 --python-exit-code 1 --python build_exterior.py -- "$a" > "logs/${a}_master.log" 2>&1
 "$BLENDER" -b "$f" -t 4 --python-exit-code 1 --python apply_selective_pbr.py > "logs/${a}_pbr.log" 2>&1
 for t in R0 R1 R2; do
  "$BLENDER" -b "$f" -t 4 --python-exit-code 1 --python export_exterior.py -- "$t" > "logs/${a}_${t}_export.log" 2>&1
 done
 "$BLENDER" -b -t 4 --python-exit-code 1 --python render_runtime.py -- "$a/${id}_FP_EXT_R0.glb" > "logs/${a}_import.log" 2>&1
 "$BLENDER" -b "${id}_FP_EXT_R0_preview.blend" -t 4 --python-exit-code 1 --python render_prop.py > "logs/${a}_render.log" 2>&1
done
python3 verify_exterior.py | tee logs/binary.log
grep -q 'EXTERIOR_BINARY_QA 9 failures=0' logs/binary.log
cp adobe/*.glb alpine/*.glb bamboo/*.glb qa_project/models/
"$GODOT" --headless --path qa_project --script test.gd > logs/godot.log 2>&1
grep -q 'EXTERIOR_GODOT_QA 297 checks failures=0' logs/godot.log
