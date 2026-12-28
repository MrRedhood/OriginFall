#!/bin/sh
# QA-only canonical empty camp; never used by production gameplay.
set -eu
here=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
ai=$(CDPATH= cd -- "${1:?Supply matching OriginAI checkout}" && pwd)
test -f "$here/liboriginai.so"
project=$(CDPATH= cd -- "$here/../.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/fixture" "$tmp/userdata"
cc -std=c11 -Wall -Wextra -Werror -I"$ai/include" "$here/prepare_settlement_fixture.c" -L"$here" -loriginai -Wl,-rpath,"$here" -o "$tmp/prepare"
"$tmp/prepare" "$tmp/fixture"
ORIGINFALL_QA_SETTLEMENT_FIXTURE="$tmp/fixture" XDG_DATA_HOME="$tmp/userdata" "${GODOT:-godot}" --headless --path "$project" -s character_qa/verify_native_settlement_gameplay.gd
