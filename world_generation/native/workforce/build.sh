#!/bin/sh
set -eu
here=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
ai=$(CDPATH= cd -- "${1:?Supply the OriginAI source directory}" && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
(cd "$ai" && cargo build --locked --lib --target-dir target)
(cd "$tmp" && "${GODOT:-godot}" --headless --dump-gdextension-interface)
cc -std=c11 -Wall -Wextra -Werror -I"$tmp" -I"$ai/include" -fPIC -shared "$here/bridge.c" -L"$ai/target/debug" -loriginai -Wl,-rpath,'$ORIGIN' -o "$here/libworkforce.so"
cp "$ai/target/debug/liboriginai.so" "$here/"
cat >"$here/workforce.gdextension" <<'CONFIG'
[configuration]
entry_symbol="originai_workforce_init"
compatibility_minimum="4.8"
[libraries]
linux.x86_64="res://native/workforce/libworkforce.so"
CONFIG
