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
cd "$stage"
git apply --whitespace=error "$root/astra/buildings/benches.patch"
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
  if [[ $suite == tests/verify_site_matrix ]]; then grep -Fx "SITE_MATRIX sites=1475 batches=2950" "$h/run.log"; elif [[ $suite != import ]]; then grep -E '_QA .*failures=0' "$h/run.log"; fi
}
run_suite import
# Regenerate only in the disposable copy. Check both reviewed identities before
# comparing the generated ledger with a separate ordinary compiler run.
fixture=tests/fixtures/city_playability_manifest.json
echo "ca6225013c9d2faa60cc48cd5fef3d0c8cb17abc12b7f39c34c6fe771f84c3ac  $fixture" | sha256sum -c -
run_suite generate
echo "e98de438cbfdac4949791d179196bc71cc4e1d495700238c937063da8afaff8c  $fixture" | sha256sum -c -
export -f run_suite
export stage bin
printf '%s\n' tests/verify_{site_matrix,site_benches,city_playability,construction_material_plans} | xargs -n1 -P "${ASTRA_JOBS:-2}" bash -ec 'run_suite "$1"' _
