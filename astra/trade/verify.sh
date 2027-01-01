#!/usr/bin/env bash
# Run from a clean current coding-ci sparse checkout, including tests and tools.
set -euo pipefail
bin=$(command -v "${GODOT_BIN:-godot}")
[[ $("$bin" --version) == 4.8.stable.official.6b1d9928d ]]
root=$PWD
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
cp -a world_generation "$work/"
mkdir -p "$work/world_generation/game/building_assets"
git show HEAD:assets/runtime/buildings/priority/Priority_Utilities_007.glb >"$work/world_generation/game/building_assets/Priority_Utilities_007.glb"
cd "$work"
git apply --check "$root/astra/trade/orders.patch"
git apply "$root/astra/trade/orders.patch"
cd world_generation
for suite in import pre_currency_barter astra_exchange player_material_trade city_trade_only_money_migrations finite_metal_import_session city_commissioned_power_session caravan_terminal_trade; do
    export HOME="$work/home-$suite"
    export XDG_CONFIG_HOME="$HOME/config" XDG_CACHE_HOME="$HOME/cache" XDG_DATA_HOME="$HOME/data"
    mkdir -p "$HOME"
    log="$work/$suite.log"
    args=(--headless --import)
    if [[ "$suite" != import ]]; then args=(--headless -s "game/tests/verify_$suite.gd"); fi
    timeout 420 "$bin" "${args[@]}" >"$log" 2>&1 || { tail -25 "$log"; exit 1; }
    if grep -E 'SCRIPT ERROR|^ERROR:|^FAIL ' "$log"; then exit 1; fi
    if [[ "$suite" != import ]]; then grep 'failures=0' "$log"; fi
done
