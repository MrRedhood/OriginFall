#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")";OUT="${1:-motion2}"
python3 make_atlas.py textures
blender -b -t 2 --python build_motion.py -- "$PWD/$OUT" "$PWD/textures"
mkdir -p "$OUT-godot" "$OUT-xdg"/{data,cache,config}
printf 'config_version=5\n[application]\nconfig/name="Water motion QA"\n[rendering]\nrenderer/rendering_method="gl_compatibility"\n' >"$OUT-godot/project.godot"
cp "$OUT/Water_Flood_Service_Motion_004.glb" check_motion.gd "$OUT-godot/"
export XDG_DATA_HOME="$PWD/$OUT-xdg/data" XDG_CACHE_HOME="$PWD/$OUT-xdg/cache" XDG_CONFIG_HOME="$PWD/$OUT-xdg/config"
godot --headless --editor --path "$OUT-godot" --import
godot --headless --path "$OUT-godot" --script check_motion.gd
python3 validate_motion.py "$OUT"
blender -b "$PWD/$OUT/Water_Flood_Service_Motion_004.blend" -t 2 --python render_motion.py -- "$PWD/$OUT"
python3 motion_sheet.py "$OUT"
