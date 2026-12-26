#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
raw=result3
out=final1
blender -b "$raw/Fiber_Woodland_Flora_015.blend" -t 3 --python bake_far_flora.py -- "$raw/far" > far_bake.log 2>&1
python pack_far_flora.py "$raw/far"
blender -b "$raw/Fiber_Woodland_Flora_015.blend" -t 3 --python merge_far_flora.py -- "$raw/far" "$out" > far_merge.log 2>&1
mkdir -p "godot-$out" "xdg-$out"/{data,config,cache}
cp ../flora010/godot-final5/project.godot "godot-$out/"
cp check_flora.gd "godot-$out/check.gd"
cp "$out/"*.glb "godot-$out/"
export XDG_DATA_HOME="$PWD/xdg-$out/data" XDG_CONFIG_HOME="$PWD/xdg-$out/config" XDG_CACHE_HOME="$PWD/xdg-$out/cache"
godot --headless --editor --path "godot-$out" --import > "import-$out.log" 2>&1
godot --headless --path "godot-$out" --script check.gd -- res://Fiber_Woodland_Flora_015.glb > "godot-$out.log" 2>&1
python validate_flora.py "$out" "godot-$out.log"
blender -b "$out/Fiber_Woodland_Flora_015.blend" -t 3 --python render_exported_flora.py -- "$out" > "roundtrip-$out.log" 2>&1
