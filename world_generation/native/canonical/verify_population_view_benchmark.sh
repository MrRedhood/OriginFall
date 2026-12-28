#!/usr/bin/env bash
# Three actual native synthetic shared worlds + bounded Godot presenter. QA only.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
ai=$(cd "${1:?exact OriginAI checkout}" && pwd)
measure=$(realpath "${2:?measured process helper}")
reports=$(realpath -m "${3:?new report folder}")
project=$(cd "$here/../.." && pwd)
test -f "$here/liboriginai.so"
test -f "$project/character_qa/verify_native_population_view_budget.gd"
mkdir -p "$reports"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cc -std=c11 -Wall -Wextra -Werror -I"$ai/include" "$here/prepare_population_view_benchmark.c" -L"$here" -loriginai -Wl,-rpath,"$here" -o "$tmp/fixture"
python3 "$measure" --log "$reports/native-views.json" --report "$reports/native-performance.json" --timeout 300 -- "$tmp/fixture"
mkdir -p "$tmp"/{data,config,cache}
ORIGINFALL_QA_POPULATION_VIEWS="$reports/native-views.json" XDG_DATA_HOME="$tmp/data" XDG_CONFIG_HOME="$tmp/config" XDG_CACHE_HOME="$tmp/cache" \
python3 "$measure" --log "$reports/presentation.log" --report "$reports/presentation-performance.json" --timeout 300 -- "${GODOT:-godot}" --headless --path "$project" -s res://character_qa/verify_native_population_view_budget.gd
grep -F 'NATIVE_POPULATION_VIEW_BUDGET' "$reports/presentation.log"
if grep -E 'SCRIPT ERROR:|^ERROR:|leaked at exit|failures=[1-9]' "$reports/presentation.log";then exit 1;fi
