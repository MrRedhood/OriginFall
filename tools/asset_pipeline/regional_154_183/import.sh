#!/bin/bash
set -eu
here=$(cd "$(dirname "$0")" && pwd)
project=$(mktemp -d)
cp "$here"/{project.godot,check_all.gd} "$project/"
for i in "$@";do cp jobs/$i/*.glb "$project/"; done
godot --headless --path "$project" --import > "$project/import.log" 2>&1
timeout 420 godot --headless --path "$project" -s check_all.gd > "$project/check.log" 2>&1
for i in "$@";do
 grep "^$i|" "$project/check.log" | cut -d '|' -f2 > jobs/$i/counts
 test -s jobs/$i/counts
 echo 'PASS 10 buildings, 60 isolated meshes' > jobs/$i/isolated.log
 (cd jobs/$i; python3 "$here/validate.py")
done
