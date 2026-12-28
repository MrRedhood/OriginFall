#!/bin/bash
# Both actual user-facing entry points are independently attempted on the
# same disposable API24 guest, reinstalling the same checked APK for each.
set -euo pipefail
apks=${1:?integrated APK directory}
reports=${2:?report directory}
api=${3:-24}
abi=${4:-x86_64}
here="$(dirname "$0")"
mkdir -p "$reports"
failed=0
python3 "$here/smoke_integrated_android.py" --apk "$apks/OriginFall-integrated-$abi.apk" --static-report "$apks/$abi-static.json" --expected-api "$api" --expected-abi "$abi" --output "$reports" || failed=1
if [ "$api" = 24 ] && [ "$abi" = x86_64 ]; then
    python3 "$here/smoke_native_generated_android.py" --apk "$apks/OriginFall-integrated-x86_64.apk" --static-report "$apks/x86_64-static.json" --output "$reports/generated" || failed=1
fi
exit "$failed"
