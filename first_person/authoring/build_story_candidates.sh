#!/usr/bin/env bash
# Isolated experimental pipeline, never uses or edits city-builder assets.
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$here"
blender="${BLENDER:-blender}"
if ! "$blender" --version | grep -Fx 'Blender 4.3.2'; then
 echo 'Blender 4.3.2 required' >&2; exit 1
fi
if [[ ! -d mpfb2/.git ]]; then
 git clone --filter=blob:none --no-checkout https://github.com/makehumancommunity/mpfb2.git mpfb2
 git -C mpfb2 checkout 33c2ef9af463d4e3c245026dfb5e27902584102c
fi
[[ "$(git -C mpfb2 rev-parse HEAD)" == 33c2ef9af463d4e3c245026dfb5e27902584102c ]]
if [[ ! -f system_assets.zip ]]; then
 curl --fail --location --retry 3 --silent --show-error https://files.makehumancommunity.org/asset_packs/makehuman_system_assets/makehuman_system_assets_cc0.zip -o system_assets.zip
fi
printf '%s  %s\n' b542127a8e25547c7c29c19f2d1d2adb9a664c80396ecd694095dbc8028a0107 system_assets.zip | sha256sum --check
if [[ ! -d system_assets/packs ]]; then unzip -q system_assets.zip -d system_assets; fi
mkdir -p blender_user/extensions/user_default sandbox_home/.config sandbox_home/.cache sandbox_home/.local/share
if [[ ! -e blender_user/extensions/user_default/mpfb ]]; then ln -s "$here/mpfb2/src/mpfb" blender_user/extensions/user_default/mpfb; fi
export HOME="$here/sandbox_home" XDG_CONFIG_HOME="$here/sandbox_home/.config" XDG_CACHE_HOME="$here/sandbox_home/.cache" XDG_DATA_HOME="$here/sandbox_home/.local/share"
mkdir -p logs
"$blender" -b --factory-startup --python-exit-code 1 --python-expr 'import numpy; import PIL; print("STORY_PYTHON_READY")' | grep STORY_PYTHON_READY
for id in OM-C OM-T OM-A F24-C F24-T F24-A F28-C F28-T F28-A; do
 "$blender" -b -t "${STORY_THREADS:-4}" --factory-startup --python-exit-code 1 --python generate_story_characters.py -- "$id" > "logs/generate_$id.log" 2>&1
 grep '^GENERATED' "logs/generate_$id.log"
 "$blender" -b "characters/OFST-$id.blend" -t "${STORY_THREADS:-4}" --python-exit-code 1 --python animate_story_faces.py > "logs/face_$id.log" 2>&1
 grep '^FACIAL_CLIPS' "logs/face_$id.log"
 for tier in R0 R1 R2; do
  "$blender" -b "characters/OFST-$id.blend" -t "${STORY_THREADS:-4}" --python-exit-code 1 --python export_story_character.py -- "$tier" > "logs/export_${id}_$tier.log" 2>&1
  grep '^EXPORTED' "logs/export_${id}_$tier.log"
 done
 if [[ "${STORY_RENDER:-1}" == 1 ]]; then
  "$blender" -b "characters/OFST-$id.blend" -t "${STORY_THREADS:-4}" --python-exit-code 1 --python render_story_character.py > "logs/render_$id.log" 2>&1
 fi
done
python3 verify_story_glb.py runtime
if [[ -n "${GODOT:-}" ]]; then
 "$GODOT" --headless --path qa_project --script res://verify_story_character.gd -- "$here/runtime" | tee logs/godot_qa.log
 grep -E 'STORY_GODOT_QA files=27 checks=[0-9]+ failures=0' logs/godot_qa.log
fi
test "$(find characters -maxdepth 1 -name '*.blend' | wc -l)" -eq 9
test "$(find runtime -maxdepth 1 -name '*.glb' | wc -l)" -eq 27
echo "STORY_CANDIDATES_BUILT 9 27"
