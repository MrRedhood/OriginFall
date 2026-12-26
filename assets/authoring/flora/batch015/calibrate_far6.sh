#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
raw=result3;out=final2
python pack_far_flora.py "$raw/far" final1
blender -b "$raw/Fiber_Woodland_Flora_015.blend" -t 3 --python merge_far_flora.py -- "$raw/far" "$out" > far_merge6.log 2>&1
mkdir -p "godot-$out" "xdg-$out"/{data,config,cache}
cp ../flora010/godot-final5/project.godot "godot-$out/"
cp check_flora.gd "godot-$out/check.gd"
cp "$out/"*.glb "godot-$out/"
export XDG_DATA_HOME="$PWD/xdg-$out/data" XDG_CONFIG_HOME="$PWD/xdg-$out/config" XDG_CACHE_HOME="$PWD/xdg-$out/cache"
godot --headless --editor --path "godot-$out" --import > "import-$out.log" 2>&1
godot --headless --path "godot-$out" --script check.gd -- res://Fiber_Woodland_Flora_015.glb > "godot-$out.log" 2>&1
python validate_flora.py "$out" "godot-$out.log"
blender -b "$out/Fiber_Woodland_Flora_015.blend" -t 3 --python render_far_only.py -- "$out" > "roundtrip-$out.log" 2>&1
for f in final1/*exported.png final1/*map.png;do [[ "$f" != *_R2_exported.png ]] && cp "$f" "$out/" || true;done
blender -b "$out/Fiber_Woodland_Flora_015.blend" -t 2 --python-expr 'import bpy; m=[o for o in bpy.data.objects if o.type=="MESH"]; a=sum(o.name.endswith("_MASTER") for o in m); b=sum(o.name.endswith("_GEOMETRIC_REFERENCE") for o in m); c=sum(bool(im.packed_file) for im in bpy.data.images); print("REOPEN",len(m),a,b,c); assert (len(m),a,b,c)==(80,10,10,3)' > reopen2.log 2>&1
