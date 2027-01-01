#!/bin/bash
# One disposable emulator at a time. Attempt every advertised ABI even when a
# translated launcher fails. The combined job still fails if any attempt fails.
set -euo pipefail
api=${1:?emulator API}
apks=${2:?APK directory}
reports=${3:?report directory}
script="$(dirname "$0")/smoke_android_preview.py"
test "$api" = 24 || test "$api" = 30 || test "$api" = 35
mkdir -p "$reports"
failed=0
run_one() {
    local abi=$1
    shift
    if ! python3 "$script" --apk "$apks/OriginFall-preview-universal.apk" --static-report "$apks/universal-static.json" --expected-api "$api" --expected-abi "$abi" --output "$reports/$abi" "$@"; then
        failed=1
    fi
}
if [ "$#" -eq 4 ]; then
    case "$api:$4" in
        24:x86_64|30:x86_64|30:armeabi-v7a|30:arm64-v8a|35:arm64-v8a) run_one "$4";;
        *) echo "Unsupported requested CI matrix cell"; exit 2;;
    esac
    exit "$failed"
fi
if [ "$api" = 35 ]; then
    # Newer translator experiment: actual advertised ARM64 required.
    # Do not equate unsupported translation with a runtime pass.
    run_one arm64-v8a
    exit "$failed"
fi
run_one x86_64
if [ "$api" = 30 ]; then
    run_one arm64-v8a --allow-unsupported-translated
    run_one armeabi-v7a --allow-unsupported-translated
fi
exit "$failed"
