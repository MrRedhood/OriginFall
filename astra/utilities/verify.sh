#!/usr/bin/env bash
# From repository root, use a clean checkout with coding-ci.yml sparse inputs.
set -euo pipefail
bin=$(command -v "${GODOT_BIN:-godot}")
[[ $("$bin" --version) == 4.8.stable.official.6b1d9928d ]]
root=$PWD
temp=$(mktemp -d)
trap 'rm -rf "$temp"' EXIT
cp -a world_generation "$temp/"
cd "$temp"
export HOME="$temp/user" XDG_CONFIG_HOME="$temp/config" XDG_CACHE_HOME="$temp/cache" XDG_DATA_HOME="$temp/data"
mkdir -p "$HOME"
git apply --check "$root/astra/utilities/utility.patch"
git apply "$root/astra/utilities/utility.patch"
cd world_generation
"$bin" --headless --import > "$temp/import.log" 2>&1 || { tail -30 "$temp/import.log"; exit 1; }
if grep -E 'SCRIPT ERROR|^ERROR:' "$temp/import.log"; then exit 1; fi
for test in sewer_network renewable_grid hygiene_session utility_inspection utility_dispatch blueprint_planning blueprint_session zoning zoning_panel; do
  log="$temp/$test.log"
  start=$SECONDS
  timeout 240 "$bin" --headless -s "game/tests/verify_city_$test.gd" >"$log" 2>&1 || { tail -25 "$log"; exit 1; }
  if grep -E 'SCRIPT ERROR|^ERROR:|^FAIL ' "$log"; then exit 1; fi
  grep -E 'ASTRA_|AS_U03_GATE|_QA ' "$log"
  grep -q 'failures=0' "$log" || exit 1
  echo "$test host elapsed $((SECONDS-start))s"
done
