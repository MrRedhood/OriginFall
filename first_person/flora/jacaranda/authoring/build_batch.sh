#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
: "${BLENDER:?}" "${GODOT:?}"
mkdir -p candidates logs qa_project/models godot_home/{data,config,cache}
export XDG_DATA_HOME="$PWD/godot_home/data" XDG_CONFIG_HOME="$PWD/godot_home/config" XDG_CACHE_HOME="$PWD/godot_home/cache"
python3 download_pinned_props.py > logs/sources.log
"$BLENDER" -b -t 4 --python-exit-code 1 --python build_jacaranda.py > logs/wood.log 2>&1
"$BLENDER" -b -t 4 --python-exit-code 1 --python create_bloom_atlas.py > logs/atlas.log 2>&1
"$BLENDER" -b candidates/PLT-000201_FP_FLOWERING_MASTER.blend -t 4 --python-exit-code 1 --python add_dense_panicles.py > logs/panicles.log 2>&1
for tier in R0 R1; do
 "$BLENDER" -b candidates/PLT-000201_FP_FLOWERING_MASTER.blend -t 4 --python-exit-code 1 --python export_jacaranda.py -- "$tier" > "logs/export_$tier.log" 2>&1
done
"$BLENDER" -b -t 4 --python-exit-code 1 --python render_impostor.py > logs/impostor_render.log 2>&1
"$BLENDER" -b -t 4 --python-exit-code 1 --python export_impostor.py > logs/impostor_export.log 2>&1
python3 verify_jacaranda.py | tee logs/binary.log
grep -q 'JACARANDA_BINARY_QA 3 failures=0' logs/binary.log
cp candidates/*.glb qa_project/models/
"$GODOT" --headless --path qa_project --editor --import --quit > logs/godot_import.log 2>&1
"$GODOT" --headless --path qa_project --script test.gd > logs/godot_qa.log 2>&1
grep -q 'JACARANDA_GODOT_QA 79 checks failures=0' logs/godot_qa.log
"$BLENDER" -b candidates/PLT-000201_FP_FLOWERING_MASTER.blend -t 4 --python-exit-code 1 --python render_prop.py > logs/master_render.log 2>&1
for tier in R0 R1 R2; do
 "$BLENDER" -b -t 4 --python-exit-code 1 --python render_runtime.py -- "$tier" > "logs/import_$tier.log" 2>&1
 "$BLENDER" -b "runtime_$tier.blend" -t 4 --python-exit-code 1 --python render_prop.py > "logs/render_$tier.log" 2>&1
done
