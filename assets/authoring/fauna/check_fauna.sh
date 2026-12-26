#!/bin/bash
set -euo pipefail
sp=$1;title=$2
for i in {1..90}; do test -f "$sp"_final/"$title"_HQ.glb && break; sleep 1; done
for tier in mobile HQ; do
 f="$sp"_final/"$title"_"$tier".glb
 python validate_fauna.py "$f" "$sp"_final/"$tier"_validation.json
 d="$sp"_godot_"$tier"
 mkdir -p "$d/data" "$d/config" "$d/cache"
 cp ../batch014/godot-test/project.godot "$d/"
 cp check_fauna.gd "$d/"
 cp "$f" "$d/"
 export XDG_DATA_HOME="$PWD/$d/data" XDG_CONFIG_HOME="$PWD/$d/config" XDG_CACHE_HOME="$PWD/$d/cache"
 godot --headless --editor --path "$d" --import > "$d/import.log" 2>&1
 godot --headless --path "$d" --script check_fauna.gd -- "res://$title"_"$tier".glb > "$d/check.log" 2>&1
 grep FAUNA_IMPORT_OK "$d/check.log"
done
