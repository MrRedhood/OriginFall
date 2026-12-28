#!/usr/bin/env bash
set -euo pipefail
root="$(cd "$(dirname "$0")/../../../.." && pwd)"
baseline="${1:-$root}"
tmp="$(mktemp -d)"
trap 'rm -rf -- "$tmp"' EXIT
mkdir -p "$tmp/project/animal_assets/"{regular,close} "$tmp/xdg/"{data,config,cache}
cp "$root/assets/runtime/fauna/close/"{WildBoar,Deer,Rabbit}_close.glb "$tmp/project/animal_assets/close/"
cp "$baseline/assets/runtime/fauna/"{WildBoar,Deer,Rabbit}_mobile.glb "$tmp/project/animal_assets/regular/"
cp "$root/docs/assets/early_wildlife_close_coat_manifest.json" "$tmp/project/"
cp "$root/assets/authoring/fauna/close_coat/verify_close_coat_runtime.gd" "$tmp/project/"
cat > "$tmp/project/project.godot" <<'GODOT'
config_version=5
[application]
config/name="OriginFall Optional Wildlife Close QA"
[rendering]
renderer/rendering_method="gl_compatibility"
renderer/rendering_method.mobile="gl_compatibility"
textures/vram_compression/import_etc2_astc=true
GODOT
python - "$tmp" <<'PY'
import pathlib,json,sys
t=pathlib.Path(sys.argv[1]);m=json.loads((t/'project/early_wildlife_close_coat_manifest.json').read_text())
(t/'stage_manifest.json').write_text(json.dumps({'asset_packs':[{'target':'animal_assets/close/'+pathlib.Path(r['repository_path']).name,'actual_sha256':r['sha256']} for r in m['records']]}))
PY
export XDG_DATA_HOME="$tmp/xdg/data" XDG_CONFIG_HOME="$tmp/xdg/config" XDG_CACHE_HOME="$tmp/xdg/cache"
"${GODOT_BIN:-godot}" --headless --editor --path "$tmp/project" --import --quit
python "$baseline/world_generation/tools/optimize_preview_texture_imports.py" --project "$tmp/project" --stage-manifest "$tmp/stage_manifest.json" --report "$tmp/prepared.json"
"${GODOT_BIN:-godot}" --headless --editor --path "$tmp/project" --import --quit
python "$baseline/world_generation/tools/optimize_preview_texture_imports.py" --project "$tmp/project" --stage-manifest "$tmp/stage_manifest.json" --report "$tmp/verified.json" --verify-only
"${GODOT_BIN:-godot}" --headless --path "$tmp/project" --script verify_close_coat_runtime.gd
