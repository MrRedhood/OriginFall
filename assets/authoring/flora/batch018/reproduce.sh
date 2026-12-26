#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
OUT="${1:-result}"
python3 make_atlas.py textures
blender -b -t 3 --python build_flora.py -- "$PWD/$OUT" "$PWD/textures" > build.log 2>&1
mkdir -p godot-test godot-xdg/{data,config,cache}
printf 'config_version=5\n[application]\nconfig/name="Vegetation QA"\n[rendering]\nrenderer/rendering_method="gl_compatibility"\n' > godot-test/project.godot
cp check_flora.gd godot-test/
cp "$OUT/Aquatic_Woodland_Flora_018.glb" godot-test/
export XDG_DATA_HOME="$PWD/godot-xdg/data" XDG_CONFIG_HOME="$PWD/godot-xdg/config" XDG_CACHE_HOME="$PWD/godot-xdg/cache"
godot --headless --editor --path godot-test --import > godot-import.log 2>&1
godot --headless --path godot-test --script check_flora.gd -- res://Aquatic_Woodland_Flora_018.glb > godot-test.log 2>&1
python3 validate_flora.py "$OUT" godot-test.log
blender -b "$PWD/$OUT/Aquatic_Woodland_Flora_018.blend" -t 3 --python render_exported_flora.py -- "$PWD/$OUT" > exported.log 2>&1
blender -b "$PWD/$OUT/Aquatic_Woodland_Flora_018.blend" --python-expr 'import bpy; meshes=[o for o in bpy.data.objects if o.type=="MESH"]; masters=[o for o in meshes if o.name.endswith("_MASTER")]; packed=[i for i in bpy.data.images if i.packed_file]; print("SOURCE_REOPEN",len(meshes),len(masters),len(packed)); assert len(meshes)==70 and len(masters)==10 and len(packed)==2' > reopen.log 2>&1
# Run package_flora.py only after visual inspection of actual screenshots.
