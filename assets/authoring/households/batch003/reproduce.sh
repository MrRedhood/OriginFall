#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
OUT="${1:-result}"
python3 make_atlas.py textures
blender -b -t 3 --python build_household.py -- "$PWD/$OUT" "$PWD/textures" >build-"$OUT".log 2>&1
mkdir -p godot-test-"$OUT" godot-xdg-"$OUT"/{data,config,cache}
printf 'config_version=5\n[application]\nconfig/name="Food QA"\n[rendering]\nrenderer/rendering_method="gl_compatibility"\n' >godot-test-"$OUT"/project.godot
cp check_household.gd "$OUT/Household_Waste_Vent_Power_003.glb" godot-test-"$OUT"/
export XDG_DATA_HOME="$PWD/godot-xdg-$OUT/data" XDG_CONFIG_HOME="$PWD/godot-xdg-$OUT/config" XDG_CACHE_HOME="$PWD/godot-xdg-$OUT/cache"
godot --headless --editor --path godot-test-"$OUT" --import >godot-import-"$OUT".log 2>&1
godot --headless --path godot-test-"$OUT" --script check_household.gd -- res://Household_Waste_Vent_Power_003.glb >godot-test-"$OUT".log 2>&1
python3 validate_household.py "$OUT" godot-test-"$OUT".log
blender -b "$PWD/$OUT/Household_Waste_Vent_Power_003.blend" -t 3 --python render_household.py -- "$PWD/$OUT" >exported-"$OUT".log 2>&1
blender -b "$PWD/$OUT/Household_Waste_Vent_Power_003.blend" --python-expr 'import bpy; meshes=[o for o in bpy.data.objects if o.type=="MESH"]; masters=[o for o in meshes if o.name.endswith("_MASTER")]; packed=[i for i in bpy.data.images if i.packed_file]; print("SOURCE_REOPEN",len(meshes),len(masters),len(packed)); assert len(meshes)==70 and len(masters)==10 and len(packed)==1' >reopen-"$OUT".log 2>&1
