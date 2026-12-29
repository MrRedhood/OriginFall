#!/usr/bin/env bash
# Five isolated functional-facility pilot candidates, never active city-builder runtime.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"
here="$(pwd)"
BL="${BLENDER:-blender}";GODOT_BIN="${GODOT:-godot}"
"$BL" --version | grep -Fx 'Blender 4.3.2'
test "$("$GODOT_BIN" --version)" = 4.8.stable.official.6b1d9928d
mkdir -p logs local_home/{.config,.cache,.local/share}
export HOME="$here/local_home" XDG_CONFIG_HOME="$here/local_home/.config" XDG_CACHE_HOME="$here/local_home/.cache" XDG_DATA_HOME="$here/local_home/.local/share"
threads="${STORY_THREADS:-4}"
python3 fetch_pbr_sources.py
"$BL" -b --factory-startup -t "$threads" --python-exit-code 1 --python build_hospital_pilot.py > logs/hospital_build.log 2>&1
grep '^HOSPITAL_PILOT_MASTER' logs/hospital_build.log
"$BL" -b hospital_pilot/PBL-000039_FP_PILOT.blend -t "$threads" --python-exit-code 1 --python apply_facility_pbr.py > logs/hospital_pbr.log 2>&1
grep '^FACILITY_PBR' logs/hospital_pbr.log
"$BL" -b hospital_pilot/PBL-000039_FP_PILOT.blend -t "$threads" --python-exit-code 1 --python export_hospital_pilot.py > logs/hospital_export.log 2>&1
grep '^HOSPITAL_PILOT_GLB' logs/hospital_export.log
"$GODOT_BIN" --headless --path qa_project --script res://verify_hospital.gd -- "$here/hospital_pilot" | tee logs/hospital_godot.log
grep -E 'HOSPITAL_GODOT_QA.*failures=0' logs/hospital_godot.log
"$BL" -b hospital_pilot/PBL-000039_FP_PILOT.blend -t "$threads" --python-exit-code 1 --python render_hospital_pilot.py > logs/hospital_render.log 2>&1
grep '^HOSPITAL_PILOT_RENDERS' logs/hospital_render.log
for item in 'school PBL-000045' 'university PBL-000047' 'barn PBL-000201' 'greenhouse PBL-000108';do
 read -r name id <<<"$item"
 "$BL" -b --factory-startup -t "$threads" --python-exit-code 1 --python build_functional_facility.py -- "$name" > "logs/${name}_build.log" 2>&1
 grep '^FACILITY_MASTER' "logs/${name}_build.log"
 "$BL" -b "${name}_pilot/${id}_FP_PILOT.blend" -t "$threads" --python-exit-code 1 --python apply_facility_pbr.py > "logs/${name}_pbr.log" 2>&1
 grep '^FACILITY_PBR' "logs/${name}_pbr.log"
 "$BL" -b "${name}_pilot/${id}_FP_PILOT.blend" -t "$threads" --python-exit-code 1 --python export_functional_facility.py > "logs/${name}_export.log" 2>&1
 grep '^FACILITY_GLB' "logs/${name}_export.log"
 "$GODOT_BIN" --headless --path qa_project --script res://verify_facility.gd -- "$here/${name}_pilot" | tee "logs/${name}_godot.log"
 grep -E 'FACILITY_GODOT_QA.*failures=0' "logs/${name}_godot.log"
 "$BL" -b "${name}_pilot/${id}_FP_PILOT.blend" -t "$threads" --python-exit-code 1 --python render_functional_facility.py > "logs/${name}_render.log" 2>&1
 grep '^FACILITY_RENDERS' "logs/${name}_render.log"
done
python3 verify_facility_glbs.py | tee logs/facility_binary_qa.log
grep -Fx 'FACILITY_BINARY_QA 5 failures=0' logs/facility_binary_qa.log
