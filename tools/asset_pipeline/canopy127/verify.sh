#!/usr/bin/env bash
# Run from a clean checkout with Blender 4.3.2, Godot 4.8 and Python with numpy and Pillow.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
src="$here/../../../assets/authoring"
work=$(mktemp -d)
echo "Verification output in $work"
cd "$work"
cp "$src"/*canopy_platform_dwellings_127*.py .
cp -r "$here/test" .
cp "$here/../check_individual_placement.gd" test/isolated.gd
blender -b --factory-startup --python-exit-code 1 -P canopy_platform_dwellings_127.py -- result1
blender -b result1/*.blend --python-exit-code 1 -P "$here/reopen.py" > reopen.log
grep '^GALLERY_NON_OVERLAP 10' reopen.log > gallery1.log
for f in render_*.py; do
  blender -b result1/*.blend --python-exit-code 1 -P "$f" -- result1
done
cp result1/*.glb test/
godot --headless --path test --import
godot --headless --path test -s check.gd > counts
godot --headless --path test -s isolated.gd -- Canopy_Platform_Dwellings_127.glb > isolated.log
python3 "$here/validate.py"
python3 package_canopy_platform_dwellings_127.py
echo "Inspect the generated sheets in $work/payload/assets/qa before publishing."
