#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
: "${BLENDER:?}" "${GODOT:?}"
mkdir -p next_logs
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
print("Verified pinned PBR sources")
PY
for k in vet_clinic seed_shop hay_barn maternity; do
 case "$k" in
 vet_clinic) id=PBL-000106; cmd=(build_vet_clinic.py);;
 seed_shop) id=PBL-000074; cmd=(build_farm_support.py -- seed_shop);;
 hay_barn) id=BLD-000058; cmd=(build_farm_support.py -- hay_barn);;
 maternity) id=BLD-003176; cmd=(build_maternity_hospital.py);;
 esac
 "$BLENDER" -b -t 4 --python-exit-code 1 --python "${cmd[@]}" > "next_logs/${k}_master.log" 2>&1
 master="${k}_pilot/${id}_FP_PILOT.blend"
 "$BLENDER" -b "$master" -t 4 --python-exit-code 1 --python apply_next_pbr.py > "next_logs/${k}_pbr.log" 2>&1
 "$BLENDER" -b "$master" -t 4 --python-exit-code 1 --python export_functional_facility.py > "next_logs/${k}_export.log" 2>&1
 "$GODOT" --headless --path qa_project --script res://verify_next_facility.gd -- "$PWD/${k}_pilot" | tee "next_logs/${k}_godot.log"
 grep -q 'failures=0' "next_logs/${k}_godot.log"
 "$BLENDER" -b "$master" -t 4 --python-exit-code 1 --python render_functional_facility.py > "next_logs/${k}_render.log" 2>&1
done
python3 verify_facility_glbs.py vet_clinic_pilot/*.glb seed_shop_pilot/*.glb hay_barn_pilot/*.glb maternity_pilot/*.glb | tee next_logs/binary_qa.log
grep -q 'FACILITY_BINARY_QA 4 failures=0' next_logs/binary_qa.log
