#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p furnished_logs
python3 - <<'PY'
import hashlib,json,urllib.request
from pathlib import Path
r=Path.cwd();d=r/"pbr_source";d.mkdir(exist_ok=True)
for x in json.loads((r/"next_pbr_source_manifest.json").read_text())["records"]:
 assert x["license"]=="CC0-1.0" and x["url"].startswith("https://dl.polyhaven.org/file/ph-assets/Textures/")
 p=d/x["file"];assert p.name==x["file"]
 data=p.read_bytes() if p.exists() else urllib.request.urlopen(urllib.request.Request(x["url"],headers={"User-Agent":"OriginFall-AssetAuthoring/1.0"}),timeout=60).read()
 assert len(data)==x["bytes"] and hashlib.sha256(data).hexdigest()==x["sha256"]
 p.write_bytes(data)
print("Verified pinned material sources")
PY
python3 ../facility_furnishings/download_pinned_props.py
"$BLENDER" -b -t 4 --python-exit-code 1 --python build_agronomy_school.py > furnished_logs/master.log 2>&1
master="agronomy_pilot/BLD-000883_FP_PILOT.blend"
"$BLENDER" -b "$master" -t 4 --python-exit-code 1 --python apply_next_pbr.py > furnished_logs/pbr.log 2>&1
"$BLENDER" -b "$master" -t 4 --python-exit-code 1 --python export_furnished_facility.py > furnished_logs/export.log 2>&1
"$GODOT" --headless --path qa_project --script res://verify_next_facility.gd -- "$PWD/agronomy_pilot" | tee furnished_logs/agronomy_godot.log
grep -q 'failures=0' furnished_logs/agronomy_godot.log
python3 verify_facility_glbs.py agronomy_pilot/*.glb | tee furnished_logs/binary_qa.log
grep -q 'FACILITY_BINARY_QA 1 failures=0' furnished_logs/binary_qa.log
"$BLENDER" -b "$master" -t 4 --python-exit-code 1 --python render_agronomy.py > furnished_logs/render.log 2>&1
