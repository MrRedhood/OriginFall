#!/usr/bin/env bash
# Run from a sparse source checkout with coding-ci.yml's project inputs.
set -euo pipefail
root=$PWD
bin=$(command -v "${GODOT_BIN:-godot}")
[[ $("$bin" --version) == 4.8.stable.official.6b1d9928d ]]
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
cp -a world_generation "$work/"
cd "$work"
git apply --check "$root/astra/districts/district.patch"
git apply "$root/astra/districts/district.patch"
git apply --check "$root/astra/districts/traffic.patch"
git apply "$root/astra/districts/traffic.patch"
git apply "$root/astra/districts/suitability.patch"
git apply "$root/astra/districts/milestones.patch"
cd world_generation
fresh_profile(){
  export HOME="$work/$1" XDG_CONFIG_HOME="$work/$1/config" XDG_CACHE_HOME="$work/$1/cache" XDG_DATA_HOME="$work/$1/data"
  mkdir -p "$HOME"
}
fresh_profile import
"$bin" --headless --import >"$work/import.log" 2>&1 || { tail -25 "$work/import.log"; exit 1; }
if grep -E '^ERROR:|SCRIPT ERROR' "$work/import.log"; then exit 1; fi
for test in zoning zoning_panel density_redevelopment district_growth commute_flow citizen_careers blueprint_planning; do
  fresh_profile "$test"
  log="$work/$test.log"
  timeout 300 "$bin" --headless -s "game/tests/verify_city_$test.gd" >"$log" 2>&1 || { tail -24 "$log"; exit 1; }
  if grep -E '^FAIL |^ERROR:|SCRIPT ERROR' "$log"; then exit 1; fi
  grep -E 'DISTRICT_|COMMUTE_FLOW|_QA ' "$log"
  grep -q 'failures=0' "$log" || exit 1
done
