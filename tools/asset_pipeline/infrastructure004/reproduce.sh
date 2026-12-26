#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"; OUT="${1:-result}"
python3 make_atlas.py textures
blender -b -t 3 --python build_infrastructure.py -- "$PWD/$OUT" "$PWD/textures" >build-"$OUT".log 2>&1
mkdir -p godot-test-"$OUT" godot-xdg-"$OUT"/{data,config,cache}
printf 'config_version=5\n[application]\nconfig/name="Infrastructure QA"\n[rendering]\nrenderer/rendering_method="gl_compatibility"\n' >godot-test-"$OUT"/project.godot
cp check_infrastructure.gd "$OUT/Infrastructure_Civilian_Logistics_004.glb" godot-test-"$OUT"/
export XDG_DATA_HOME="$PWD/godot-xdg-$OUT/data" XDG_CONFIG_HOME="$PWD/godot-xdg-$OUT/config" XDG_CACHE_HOME="$PWD/godot-xdg-$OUT/cache"
godot --headless --editor --path godot-test-"$OUT" --import >godot-import-"$OUT".log 2>&1
godot --headless --path godot-test-"$OUT" --script check_infrastructure.gd -- res://Infrastructure_Civilian_Logistics_004.glb >godot-test-"$OUT".log 2>&1
python3 validate_infrastructure.py "$OUT" godot-test-"$OUT".log
blender -b "$PWD/$OUT/Infrastructure_Civilian_Logistics_004.blend" -t 3 --python render_infrastructure.py -- "$PWD/$OUT" >exported-"$OUT".log 2>&1
python3 make_map_symbols.py "$OUT"
python3 sheet.py "$OUT"
blender -b "$PWD/$OUT/Infrastructure_Civilian_Logistics_004.blend" --python-expr 'import bpy; m=[o for o in bpy.data.objects if o.type=="MESH"]; print("SOURCE_REOPEN",len(m),len([o for o in m if o.name.endswith("_MASTER")]),len([i for i in bpy.data.images if i.packed_file]));assert len(m)==60 and len([o for o in m if o.name.endswith("_MASTER")])==10 and len([i for i in bpy.data.images if i.packed_file])==1' >reopen-"$OUT".log 2>&1
