#!/bin/sh
# Run after building the exact OriginAI release for all three API24 targets.
set -eu
here=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
ai=$(CDPATH= cd -- "${1:?Supply OriginAI checkout}" && pwd)
bin=${ANDROID_NDK_HOME:?Set ANDROID_NDK_HOME}/toolchains/llvm/prebuilt/linux-x86_64/bin
sh "$here/build.sh" "$ai"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
(cd "$tmp" && "${GODOT:-godot}" --headless --dump-gdextension-interface)
cp "$here/canonical.gdextension" "$tmp/config"
for arch in arm64 arm32 x86_64; do
    case "$arch" in
      arm64) target=aarch64-linux-android; prefix=$target ;;
      arm32) target=armv7-linux-androideabi; prefix=armv7a-linux-androideabi ;;
      x86_64) target=x86_64-linux-android; prefix=$target ;;
    esac
    cc="$bin/${prefix}24-clang"
    key=$(printf '%s' "$target" | tr '[:lower:]-' '[:upper:]_')
    (cd "$ai" && env "CARGO_TARGET_${key}_LINKER=$cc" RUSTFLAGS="${RUSTFLAGS:-} -C link-arg=-Wl,-z,max-page-size=16384" cargo build --release --lib --locked --target-dir target --target "$target")
    out="$here/android/$arch"; mkdir -p "$out"
    cp "$ai/target/$target/release/liboriginai.so" "$out/"
    "$cc" -std=c11 -Wall -Wextra -Werror -I"$tmp" -I"$ai/include" -fPIC -shared "$here/bridge.c" "$here/session.c" -L"$out" -loriginai -Wl,-z,defs,-z,max-page-size=16384 -o "$out/libcanonical.so"
    "$bin/llvm-readelf" -d "$out/libcanonical.so" | grep -F '[liboriginai.so]'
    printf 'android.%s="res://native/canonical/android/%s/libcanonical.so"\n' "$arch" "$arch" >>"$tmp/config"
done
echo '[dependencies]' >>"$tmp/config"
for arch in arm64 arm32 x86_64; do
    printf 'android.%s={"res://native/canonical/android/%s/liboriginai.so":""}\n' "$arch" "$arch" >>"$tmp/config"
done
cp "$tmp/config" "$here/canonical.gdextension"
