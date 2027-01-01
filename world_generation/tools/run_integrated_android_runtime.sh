#!/bin/bash
# All applicable native and independent user-facing entry points are
# independently attempted on the same disposable guest with the same
# checked integrated APK, avoiding a second large packaging run.
set -euo pipefail
apks=${1:?integrated APK directory}
reports=${2:?report directory}
api=${3:-24}
abi=${4:-x86_64}
here="$(dirname "$0")"
mkdir -p "$reports"
failed=0
python3 "$here/smoke_integrated_android.py" --apk "$apks/OriginFall-integrated-universal.apk" --static-report "$apks/universal-static.json" --expected-api "$api" --expected-abi "$abi" --output "$reports" || failed=1
if [ "$api" = 24 ] && [ "$abi" = x86_64 ]; then
    python3 "$here/smoke_native_generated_android.py" --apk "$apks/OriginFall-integrated-universal.apk" --static-report "$apks/universal-static.json" --output "$reports/generated" || failed=1
fi
# The integrated APK also includes the actual independent planetary sandbox.
# Verify its real menu/seed/start/render path on every tested ABI, rather than
# treating an unrelated standalone preview APK as proof of the delivered game.
python3 "$here/smoke_android_preview.py" --apk "$apks/OriginFall-integrated-universal.apk" --static-report "$apks/universal-static.json" --expected-api "$api" --expected-abi "$abi" --output "$reports/independent" || failed=1
exit "$failed"
