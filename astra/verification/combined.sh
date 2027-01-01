#!/usr/bin/env bash
# Run at the checkout root using coding-ci sparse source paths. No live edits.
set -euo pipefail
root=$PWD
bin=$(command -v "${GODOT_BIN:-godot}")
[[ $("$bin" --version) == 4.8.stable.official.6b1d9928d ]]
stage=$(mktemp -d)
trap 'rm -rf "$stage"' EXIT
cp -a world_generation "$stage/"
mkdir -p "$stage/world_generation/game/building_assets"
git show HEAD:assets/runtime/buildings/priority/Priority_Utilities_007.glb > "$stage/world_generation/game/building_assets/Priority_Utilities_007.glb"
mkdir -p "$stage/world_generation/game/astra"
cp astra/{incidents,verification}/*.gd "$stage/world_generation/game/astra/"
cd "$stage"
for item in districts/district districts/traffic districts/suitability districts/milestones people/citizens people/services trade/orders incidents/owners utilities/diagnostics utilities/process; do
  echo "Checking $item"
  git apply --whitespace=error "$root/astra/$item.patch"
done
cd world_generation
run_suite() {
  local suite=$1
  local h="$stage/profiles/${suite##*/}"
  export HOME="$h" XDG_CONFIG_HOME="$h/config" XDG_CACHE_HOME="$h/cache" XDG_DATA_HOME="$h/data"
  mkdir -p "$h"
  local args=(-s "game/$suite.gd")
  if [[ $suite == generate ]]; then args=(-s game/tests/verify_city_playability.gd -- --write-manifest); fi
  if [[ $suite == import ]]; then args=(--import); fi
  if ! timeout 420 "$bin" --headless "${args[@]}" >"$h/run.log" 2>&1 || grep -Eq '^(SCRIPT ERROR|ERROR:|FAIL )' "$h/run.log"; then
    tail -22 "$h/run.log"; return 1
  fi
  if [[ $suite != import ]]; then grep -E '_QA .*failures=0' "$h/run.log"; fi
}
run_suite import
# Regenerate only in the disposable copy. Check both reviewed identities before
# comparing the generated ledger with a separate ordinary compiler run.
fixture=tests/fixtures/city_playability_manifest.json
echo "ca6225013c9d2faa60cc48cd5fef3d0c8cb17abc12b7f39c34c6fe771f84c3ac  $fixture" | sha256sum -c -
run_suite generate
echo "1fc4b3408d9b131b4a4ebf3d3567a53d6087f3972a8c4c2093b2b799a607a017  $fixture" | sha256sum -c -
export -f run_suite
export stage bin
printf '%s\n' astra/verify_{incidents,dispatch,native,scale,order_inputs} tests/verify_city_{portable_shelters,portable_session,playability,aromatic_process,commute_flow,district_growth,density_redevelopment,zoning_panel,service_locality,equipment_care,pantry,resident_outlook,utility_inspection,sewer_connected_session,commissioned_power_session} tests/verify_{production_quota,production_quota_reserve,astra_exchange,caravan_terminal_trade,pre_currency_barter} | xargs -n1 -P "${ASTRA_JOBS:-2}" bash -ec 'run_suite "$1"' _
