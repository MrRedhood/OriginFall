#!/usr/bin/env bash
# Run from repository root with coding-CI sparse inputs. No live files are edited.
set -euo pipefail
root=$PWD
bin=$(command -v "${GODOT_BIN:-godot}")
[[ $("$bin" --version) == 4.8.stable.official.6b1d9928d ]]
stage=$(mktemp -d)
trap 'rm -rf "$stage"' EXIT
cp -a world_generation "$stage/"
cd "$stage"
for diff in citizens services; do
  git apply --check --whitespace=error "$root/astra/people/$diff.patch"
  git apply "$root/astra/people/$diff.patch"
done
cd world_generation
for suite in import equipment_care pantry resident_outlook selected_citizen_profile staffing_panel life_history_panel civic_services communal_leisure communal_leisure_session service_locality; do
  export HOME="$stage/$suite" XDG_CONFIG_HOME="$stage/$suite/config" XDG_DATA_HOME="$stage/$suite/data" XDG_CACHE_HOME="$stage/$suite/cache"
  mkdir -p "$HOME"
  if [[ $suite == import ]];then args=(--import); else args=(-s "game/tests/verify_city_$suite.gd"); fi
  if ! timeout 360 "$bin" --headless "${args[@]}" >"$HOME/run.log" 2>&1;then tail -30 "$HOME/run.log";exit 1;fi
  if grep -E '^(ERROR:|SCRIPT ERROR:|FAIL )' "$HOME/run.log";then exit 1;fi
  if [[ $suite != import ]];then grep -E '_QA .*failures=0' "$HOME/run.log";fi
done
