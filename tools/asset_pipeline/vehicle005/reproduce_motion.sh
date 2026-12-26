#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"; OUT="${1:-motion1}"
python3 make_atlas.py textures
blender -b -t 3 --python build_motion.py -- "$PWD/$OUT" "$PWD/textures" >"$OUT-build.log" 2>&1
mkdir -p "$OUT-godot" "$OUT-xdg"/{data,config,cache}
printf 'config_version=5\n[application]\nconfig/name="Decorative exterior motion QA"\n[rendering]\nrenderer/rendering_method="gl_compatibility"\n' >"$OUT-godot/project.godot"
cp check_motion.gd "$OUT/Vehicles_Civilian_Transition_Motion_005.glb" "$OUT-godot/"
export XDG_DATA_HOME="$PWD/$OUT-xdg/data" XDG_CONFIG_HOME="$PWD/$OUT-xdg/config" XDG_CACHE_HOME="$PWD/$OUT-xdg/cache"
godot --headless --editor --path "$OUT-godot" --import >"$OUT-import.log" 2>&1
godot --headless --path "$OUT-godot" --script check_motion.gd >"$OUT-test.log" 2>&1
python3 validate_motion.py "$OUT" "${2:-result1}"
blender -b "$PWD/$OUT/Vehicles_Civilian_Transition_Motion_005.blend" -t 3 --python render_motion.py -- "$PWD/$OUT" >"$OUT-render.log" 2>&1
python3 motion_sheet.py "$OUT"
