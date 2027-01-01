#!/usr/bin/env bash
# Isolated native QA stage only. Pinned OriginAI supports exactly three ABIs.
# i686-linux-android is explicitly rejected by its upstream build.rs; do not
# claim the four-ABI standalone player universal build supports native mode.
set -euo pipefail
[[ $# == 4 ]] || { echo "Usage: $0 OriginAI-checkout OriginFall-source staged-project reports-dir" >&2; exit 2; }
ai=$(realpath "$1"); source=$(realpath "$2"); project=$(realpath "$3"); reports=$(realpath -m "$4")
: "${GODOT_BIN:?Set official Godot 4.8 binary}" "${ANDROID_NDK_HOME:?Set pinned NDK}" "${ORIGINAI_REF:?Supply the exact full OriginAI commit from the workflow}"
[[ "$source" != "$project" && -f "$project/project.godot" && ! -e "$project/native/integrated" ]]
grep -Eq '^Pkg.Revision = 28\.2\.13676358$' "$ANDROID_NDK_HOME/source.properties"
if ! [[ "$ORIGINAI_REF" =~ ^[0-9a-f]{40}$ ]]; then
  echo "OriginAI reference must be an exact 40-character lowercase commit SHA" >&2; exit 2
fi
actual_ref=$(git -C "$ai" rev-parse HEAD)
if [[ "$actual_ref" != "$ORIGINAI_REF" ]]; then
  echo "OriginAI checkout identity mismatch: expected $ORIGINAI_REF; got $actual_ref" >&2; exit 1
fi
printf 'NATIVE_BUILD_ORIGINAI_REF %s\n' "$actual_ref"
bin="$ANDROID_NDK_HOME/toolchains/llvm/prebuilt/linux-x86_64/bin"
mkdir -p "$reports" "$project/native/integrated"/{linux,arm64,arm32,x86_64}
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
(cd "$tmp" && "$GODOT_BIN" --headless --dump-gdextension-interface)
# Editor-time native loading is genuine; both extensions refer to one shared .so.
(cd "$ai" && cargo +1.101.0 build --locked --release --lib)
host="$project/native/integrated/linux"
cp "$ai/target/release/liboriginai.so" "$host/"
nm -D --defined-only "$host/liboriginai.so" | awk '{print $NF}' | LC_ALL=C sort | diff -u "$ai/tests/exports.txt" -
cc -std=c11 -Wall -Wextra -Werror -I"$tmp" -I"$ai/include" -fPIC -shared "$source/native/workforce/bridge.c" -L"$host" -loriginai -Wl,-z,defs,-rpath,'$ORIGIN' -o "$host/libworkforce.so"
cc -std=c11 -Wall -Wextra -Werror -I"$tmp" -I"$ai/include" -fPIC -shared "$source/native/canonical/bridge.c" "$source/native/canonical/session.c" -L"$host" -loriginai -Wl,-z,defs,-rpath,'$ORIGIN' -o "$host/libcanonical.so"
for arch in arm64 arm32 x86_64; do
    case "$arch" in
      arm64) target=aarch64-linux-android; prefix=$target; machine=AArch64 ;;
      arm32) target=armv7-linux-androideabi; prefix=armv7a-linux-androideabi; machine=ARM ;;
      x86_64) target=x86_64-linux-android; prefix=$target; machine='Advanced Micro Devices X86-64' ;;
    esac
    cc="$bin/${prefix}24-clang"; test -x "$cc"
    key=$(printf '%s' "$target" | tr '[:lower:]-' '[:upper:]_')
    (cd "$ai" && env "CARGO_TARGET_${key}_LINKER=$cc" RUSTFLAGS="${RUSTFLAGS:-} -C link-arg=-Wl,-z,max-page-size=16384" cargo +1.101.0 build --release --lib --locked --target-dir target --target "$target")
    out="$project/native/integrated/$arch"
    cp "$ai/target/$target/release/liboriginai.so" "$out/"
    "$bin/llvm-nm" -D --defined-only "$out/liboriginai.so" | awk '{print $NF}' | LC_ALL=C sort | diff -u "$ai/tests/exports.txt" -
    "$cc" -std=c11 -Wall -Wextra -Werror -I"$tmp" -I"$ai/include" -fPIC -shared "$source/native/workforce/bridge.c" -L"$out" -loriginai -Wl,-z,defs,-z,max-page-size=16384 -o "$out/libworkforce.so"
    "$cc" -std=c11 -Wall -Wextra -Werror -I"$tmp" -I"$ai/include" -fPIC -shared "$source/native/canonical/bridge.c" "$source/native/canonical/session.c" -L"$out" -loriginai -Wl,-z,defs,-z,max-page-size=16384 -o "$out/libcanonical.so"
    for lib in "$out/"*.so; do
      "$bin/llvm-readelf" -h "$lib" | grep -E "Machine: +$machine$"
      "$bin/llvm-readelf" -lW "$lib" > "$reports/$arch-$(basename "$lib")-segments.txt"
    done
    for bridge in "$out/libworkforce.so" "$out/libcanonical.so"; do
      "$bin/llvm-readelf" -d "$bridge" | grep -F '[liboriginai.so]'
    done
done
# Only canonical declares the one Android export dependency. Workforce's
# DT_NEEDED resolves the same APK-native liboriginai.so via Android's loader.
for extension in canonical workforce; do
  config="$project/native/integrated/$extension.gdextension"
  {
    printf '[configuration]\nentry_symbol="originai_%s_init"\ncompatibility_minimum="4.8"\n[libraries]\n' "$extension"
    printf 'linux.x86_64="res://native/integrated/linux/lib%s.so"\n' "$extension"
    for arch in arm64 arm32 x86_64; do
      printf 'android.%s="res://native/integrated/%s/lib%s.so"\n' "$arch" "$arch" "$extension"
    done
    if [[ "$extension" == canonical ]]; then
      printf '[dependencies]\n'
      for arch in arm64 arm32 x86_64; do
        printf 'android.%s={"res://native/integrated/%s/liboriginai.so":""}\n' "$arch" "$arch"
      done
    fi
  } > "$config"
done
python3 - "$project" "$reports/native-libraries.json" "$actual_ref" <<'PY'
import hashlib,json,pathlib,sys
root=pathlib.Path(sys.argv[1])/'native/integrated'
rows={}
for arch,abi in [('arm64','arm64-v8a'),('arm32','armeabi-v7a'),('x86_64','x86_64')]:
    rows[abi]={f.name:hashlib.sha256(f.read_bytes()).hexdigest() for f in sorted((root/arch).glob('*.so'))}
    assert set(rows[abi])=={'liboriginai.so','libcanonical.so','libworkforce.so'}
pathlib.Path(sys.argv[2]).write_text(json.dumps({'schema':1,'originai_ref':sys.argv[3],'android_api':24,'ndk':'28.2.13676358','libraries':rows},indent=2))
PY
