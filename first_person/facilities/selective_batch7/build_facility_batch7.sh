#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
: "${BLENDER:?}" "${GODOT:?}"
A="${1:?facility}"
case "$A" in
 orchard_care) id=BLD-000049;;
 pediatrics) id=BLD-000818;;
 carpentry_school) id=BLD-000884;;
 *) exit 2;;
esac
mkdir -p selective_logs qa_project godot_home/{data,config,cache}
export XDG_DATA_HOME="$PWD/godot_home/data" XDG_CONFIG_HOME="$PWD/godot_home/config" XDG_CACHE_HOME="$PWD/godot_home/cache"
python3 verify_sources.py "${ORIGINAL_REPO:?}" > selective_logs/source_verified.log
python3 fetch_selective_pbr.py > selective_logs/pbr_source.log 2>&1
"$BLENDER" -b -t 4 --python-exit-code 1 --python build_facility_batch7.py -- "$A" > "selective_logs/${A}_master.log" 2>&1
F="${A}_pilot/${id}_FP_PILOT.blend"
"$BLENDER" -b "$F" -t 4 --python-exit-code 1 --python apply_selective_pbr.py > "selective_logs/${A}_pbr.log" 2>&1
"$BLENDER" -b "$F" -t 4 --python-exit-code 1 --python export_selective_facility_safe.py > "selective_logs/${A}_export.log" 2>&1
"$GODOT" --headless --path qa_project --script res://verify_next_facility.gd -- "$PWD/${A}_pilot" | tee "selective_logs/${A}_godot.log"
grep -q 'failures=0' "selective_logs/${A}_godot.log"
python3 verify_facility_glbs.py "${A}_pilot/"*.glb | tee "selective_logs/${A}_binary.log"
grep -q 'FACILITY_BINARY_QA 1 failures=0' "selective_logs/${A}_binary.log"
"$BLENDER" -b "$F" -t 4 --python-exit-code 1 --python render_selective_facility.py > "selective_logs/${A}_render.log" 2>&1
