#!/usr/bin/env bash
set -euo pipefail
asset_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../authoring" && pwd)"
cd "$asset_root"
blender="${BLENDER:-blender}"
"$blender" --version | grep -Fx 'Blender 4.3.2'
if [[ ! -d mpfb2/.git ]]; then
 git clone --filter=blob:none --no-checkout https://github.com/makehumancommunity/mpfb2.git mpfb2
 git -C mpfb2 checkout 33c2ef9af463d4e3c245026dfb5e27902584102c
fi
[[ "$(git -C mpfb2 rev-parse HEAD)" == 33c2ef9af463d4e3c245026dfb5e27902584102c ]]
if [[ ! -f system_assets.zip ]]; then
 curl --fail --location --retry 3 --silent --show-error https://files.makehumancommunity.org/asset_packs/makehuman_system_assets/makehuman_system_assets_cc0.zip -o system_assets.zip
fi
printf '%s  %s\n' b542127a8e25547c7c29c19f2d1d2adb9a664c80396ecd694095dbc8028a0107 system_assets.zip | sha256sum --check
if [[ ! -d system_assets/packs ]]; then unzip -q system_assets.zip -d system_assets; fi
mkdir -p blender_user/extensions/user_default sandbox_home/.config sandbox_home/.cache sandbox_home/.local/share
if [[ ! -e blender_user/extensions/user_default/mpfb ]]; then ln -s "$asset_root/mpfb2/src/mpfb" blender_user/extensions/user_default/mpfb; fi
export HOME="$asset_root/sandbox_home" XDG_CONFIG_HOME="$asset_root/sandbox_home/.config" XDG_CACHE_HOME="$asset_root/sandbox_home/.cache" XDG_DATA_HOME="$asset_root/sandbox_home/.local/share"
