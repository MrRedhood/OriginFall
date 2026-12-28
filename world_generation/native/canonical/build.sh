#!/bin/sh
set -eu
here=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
ai=$(CDPATH= cd -- "${1:?Supply OriginAI checkout}" && pwd)
library=${2:-"$ai/target/release/liboriginai.so"}
test -f "$library"
if test "$(realpath "$library")" != "$(realpath -m "$here/liboriginai.so")"; then cp "$library" "$here/liboriginai.so"; fi
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
(cd "$tmp" && "${GODOT:-godot}" --headless --dump-gdextension-interface)
cc -std=c11 -Wall -Wextra -Werror -I"$tmp" -I"$ai/include" -fPIC -shared "$here/bridge.c" "$here/session.c" -L"$here" -loriginai -Wl,-z,defs,-rpath,'$ORIGIN' -o "$here/libcanonical.so"
cat >"$here/canonical.gdextension" <<'CONFIG'
[configuration]
entry_symbol="originai_canonical_init"
compatibility_minimum="4.8"
[libraries]
linux.x86_64="res://native/canonical/libcanonical.so"
CONFIG
