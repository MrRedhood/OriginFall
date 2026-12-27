#!/usr/bin/env bash
# Official prebuilt Godot 4.8 and exact Google Android SDK archives. All build
# tools and the disposable debug signing key remain outside the repository.
set -euo pipefail
if [[ $# -ne 1 ]]; then echo "Usage: $0 <fresh-or-existing-dedicated-tool-dir>" >&2; exit 2; fi
mkdir -p "$1"
ROOT="$(cd "$1" && pwd)"
DOWNLOADS="$ROOT/downloads"
mkdir -p "$DOWNLOADS" "$ROOT/sdk/build-tools" "$ROOT/sdk/platforms" "$ROOT/godot" "$ROOT/local/share/godot/export_templates/4.8.stable" "$ROOT/config/godot" "$ROOT/cache"
if [[ -z "${JAVA_HOME:-}" || ! -x "$JAVA_HOME/bin/java" || ! -x "$JAVA_HOME/bin/keytool" ]]; then echo "Configure JAVA_HOME with JDK 17 (or supported higher JDK)." >&2; exit 1; fi
fetch() {
 local name="$1" url="$2" hash="$3" file="$DOWNLOADS/$1"
 if [[ -f "$file" ]] && printf '%s  %s\n' "$hash" "$file" | sha256sum -c --status; then return; fi
 curl --fail --location --retry 3 --connect-timeout 30 --max-time 1800 --silent --show-error "$url" -o "$file.part"
 printf '%s  %s\n' "$hash" "$file.part" | sha256sum --check
 mv "$file.part" "$file"
}
GODOT_URL="https://github.com/godotengine/godot-builds/releases/download/4.8-stable"
SDK_URL="https://dl.google.com/android/repository"
fetch Godot_v4.8-stable_linux.x86_64.zip "$GODOT_URL/Godot_v4.8-stable_linux.x86_64.zip" df6cc1aa1dab73ae61bfe9607a4cbcd8e9d8312f1c2792bc7234c2c3bb3b8893
fetch Godot_v4.8-stable_export_templates.tpz "$GODOT_URL/Godot_v4.8-stable_export_templates.tpz" b8469c093e25fab3b78c8e3e12474cd962550116ba363eac7bb83adc9c730c78
fetch build-tools_r36.1_linux.zip "$SDK_URL/build-tools_r36.1_linux.zip" a7b5889e4a79fcf3b0976bef40d401f4240fb1eed891d9d91169da1111e11d78
fetch platform-tools_r37.0.4-linux.zip "$SDK_URL/platform-tools_r37.0.4-linux.zip" dc3b78d8707b2163a510bc6a4715315e7735df71282d5112544fceeb96ad9ec8
fetch platform-36_r02.zip "$SDK_URL/platform-36_r02.zip" 37607369a28c5b640b3a7998868d45898ebcb777565a0e85f9acf36f29631d2e
fetch commandlinetools-linux-17093898_latest.zip "$SDK_URL/commandlinetools-linux-17093898_latest.zip" c71a5ad028f8cd0ed744b0876beb0007f93d082a7ba3e215685bb2b6420da9d3

unzip -q -o "$DOWNLOADS/Godot_v4.8-stable_linux.x86_64.zip" Godot_v4.8-stable_linux.x86_64 -d "$ROOT/godot"
GODOT_BIN="$ROOT/godot/Godot_v4.8-stable_linux.x86_64"
chmod +x "$GODOT_BIN"
[[ "$("$GODOT_BIN" --version)" == "4.8.stable.official.6b1d9928d" ]]
# Extract only the needed prebuilt APK templates, not the rest of the 1.35 GB archive.
python3 - "$DOWNLOADS/Godot_v4.8-stable_export_templates.tpz" "$ROOT/local/share/godot/export_templates/4.8.stable" <<'PY'
import pathlib, shutil, sys, zipfile
src,dst=pathlib.Path(sys.argv[1]),pathlib.Path(sys.argv[2])
with zipfile.ZipFile(src) as z:
    for name in ("android_debug.apk","android_release.apk","version.txt"):
        with z.open("templates/"+name) as inp,(dst/name).open("wb") as out:shutil.copyfileobj(inp,out)
if (dst/"version.txt").read_text().strip()!="4.8.stable":raise SystemExit("Wrong export template version")
PY
# Official archive names have fixed, verified layout. Extract in a dedicated tool root.
unzip -q -o "$DOWNLOADS/build-tools_r36.1_linux.zip" -d "$ROOT/sdk/build-tools"
if [[ -d "$ROOT/sdk/build-tools/36.1.0" ]]; then
  # Only tool-root content; remove the freshly unzipped duplicate when retrying.
  rm -r "$ROOT/sdk/build-tools/android-16"
else
  mv "$ROOT/sdk/build-tools/android-16" "$ROOT/sdk/build-tools/36.1.0"
fi
unzip -q -o "$DOWNLOADS/platform-tools_r37.0.4-linux.zip" -d "$ROOT/sdk"
unzip -q -o "$DOWNLOADS/platform-36_r02.zip" -d "$ROOT/sdk/platforms"
mkdir -p "$ROOT/sdk/cmdline-tools"
if [[ ! -x "$ROOT/sdk/cmdline-tools/latest/bin/sdkmanager" ]]; then
  unzip -q -o "$DOWNLOADS/commandlinetools-linux-17093898_latest.zip" -d "$ROOT/sdk/cmdline-tools"
  mv "$ROOT/sdk/cmdline-tools/cmdline-tools" "$ROOT/sdk/cmdline-tools/latest"
fi
[[ -x "$ROOT/sdk/build-tools/36.1.0/aapt" && -x "$ROOT/sdk/build-tools/36.1.0/apksigner" && -x "$ROOT/sdk/platform-tools/adb" ]]
"$ROOT/sdk/build-tools/36.1.0/aapt" dump badging "$ROOT/local/share/godot/export_templates/4.8.stable/android_debug.apk" > "$ROOT/template-badging.txt"
grep -F "sdkVersion:'24'" "$ROOT/template-badging.txt"
grep -F "targetSdkVersion:'36'" "$ROOT/template-badging.txt"
grep -F "uses-gl-es: '0x30000'" "$ROOT/template-badging.txt"
grep -F "native-code: 'arm64-v8a' 'armeabi-v7a' 'x86' 'x86_64'" "$ROOT/template-badging.txt"
umask 077
if [[ ! -f "$ROOT/debug.keystore" ]]; then
 "$JAVA_HOME/bin/keytool" -genkeypair -keystore "$ROOT/debug.keystore" -alias androiddebugkey -keyalg RSA -keysize 2048 -validity 1000 -storepass android -keypass android -dname 'CN=OriginFall Preview, O=Development, C=US'
fi
cat > "$ROOT/config/godot/editor_settings-4.8.tres" <<SETTINGS
[gd_resource type="EditorSettings" format=3]

[resource]
export/android/android_sdk_path="$ROOT/sdk"
export/android/java_sdk_path="$JAVA_HOME"
export/android/debug_keystore="$ROOT/debug.keystore"
export/android/debug_keystore_user="androiddebugkey"
export/android/debug_keystore_pass="android"
SETTINGS
{
 printf 'export XDG_CONFIG_HOME=%q\n' "$ROOT/config"
 printf 'export XDG_DATA_HOME=%q\n' "$ROOT/local/share"
 printf 'export XDG_CACHE_HOME=%q\n' "$ROOT/cache"
 printf 'export ANDROID_HOME=%q\n' "$ROOT/sdk"
 printf 'export ANDROID_SDK_ROOT=%q\n' "$ROOT/sdk"
 printf 'export JAVA_HOME=%q\n' "$JAVA_HOME"
 printf 'export GODOT_BIN=%q\n' "$GODOT_BIN"
 printf 'export GODOT_ANDROID_KEYSTORE_DEBUG_PATH=%q\n' "$ROOT/debug.keystore"
 printf 'export GODOT_ANDROID_KEYSTORE_DEBUG_USER=androiddebugkey\n'
 printf 'export GODOT_ANDROID_KEYSTORE_DEBUG_PASSWORD=android\n'
 printf 'export PATH=%q:"$PATH"\n' "$ROOT/sdk/platform-tools"
} > "$ROOT/env.sh"
echo "OFFICIAL_ANDROID_PREVIEW_TOOLCHAIN_OK"
