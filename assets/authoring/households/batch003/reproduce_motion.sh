#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
python3 make_atlas.py textures
mkdir -p motion1 motion1-godot motion1-xdg/{data,config,cache}
blender -b -t 3 --python build_motion.py -- "$PWD/motion1" "$PWD/textures" >motion1-build.log 2>&1
printf 'config_version=5\n[application]\nconfig/name="Household Motion QA"\n[rendering]\nrenderer/rendering_method="gl_compatibility"\n' >motion1-godot/project.godot
cp check_motion.gd motion1/Household_Waste_Vent_Motion_003.glb motion1-godot/
export XDG_DATA_HOME="$PWD/motion1-xdg/data" XDG_CONFIG_HOME="$PWD/motion1-xdg/config" XDG_CACHE_HOME="$PWD/motion1-xdg/cache"
godot --headless --editor --path motion1-godot --import >motion1-import.log 2>&1
godot --headless --path motion1-godot --script check_motion.gd -- res://Household_Waste_Vent_Motion_003.glb >motion1-test.log 2>&1
blender -b "$PWD/motion1/Household_Waste_Vent_Motion_003.blend" --python-expr 'import bpy; print("MOTION_SOURCE_REOPEN",sum(o.type=="MESH" for o in bpy.data.objects),sum(o.type=="EMPTY" for o in bpy.data.objects),len(bpy.data.actions),sum(i.packed_file is not None for i in bpy.data.images)); assert sum(o.type=="MESH" for o in bpy.data.objects)==6 and sum(o.type=="EMPTY" for o in bpy.data.objects)==3 and len(bpy.data.actions)==3 and sum(i.packed_file is not None for i in bpy.data.images)==1' >motion1-reopen.log 2>&1
python3 validate_motion.py
