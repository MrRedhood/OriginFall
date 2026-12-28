#!/usr/bin/env bash
set -euo pipefail
root="$(cd "$(dirname "$0")/../../../.." && pwd)"
baseline="$(cd "${1:-$root}" && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf -- "$tmp"' EXIT
mkdir -p "$tmp/project/animal_assets/"{regular,close} "$tmp/xdg/"{data,config,cache}
python "$root/assets/authoring/fauna/large_animal_close/verify_large_animal_close_binary.py" "$baseline"
blender -b -t 2 -P "$root/assets/authoring/fauna/large_animal_close/verify_large_animal_close_source.py"
cp "$root/assets/runtime/fauna/close/"{Horse,African_Elephant,Bengal_Tiger}_close.glb "$tmp/project/animal_assets/close/"
cp "$baseline/assets/runtime/fauna/"{Horse_Refined,African_Elephant,Bengal_Tiger}_mobile.glb "$tmp/project/animal_assets/regular/"
cp "$root/docs/assets/large_animal_close_manifest.json" "$tmp/project/"
cp "$root/assets/authoring/fauna/large_animal_close/"{measure_large_animal_import,verify_large_animal_close_runtime}.gd "$tmp/project/"
cat > "$tmp/project/project.godot" <<'GODOT'
config_version=5
[application]
config/name="OriginFall Optional Large Animal Close QA"
[rendering]
renderer/rendering_method="gl_compatibility"
renderer/rendering_method.mobile="gl_compatibility"
textures/vram_compression/import_etc2_astc=true
GODOT
python - "$tmp" <<'PY'
import pathlib,json,sys
t=pathlib.Path(sys.argv[1]);m=json.loads((t/'project/large_animal_close_manifest.json').read_text())
(t/'stage_manifest.json').write_text(json.dumps({'asset_packs':[{'target':'animal_assets/close/'+pathlib.Path(r['repository_path']).name,'actual_sha256':r['sha256']} for r in m['records']]}))
PY
export XDG_DATA_HOME="$tmp/xdg/data" XDG_CONFIG_HOME="$tmp/xdg/config" XDG_CACHE_HOME="$tmp/xdg/cache"
godot --headless --editor --path "$tmp/project" --import --quit
godot --headless --path "$tmp/project" --script measure_large_animal_import.gd | tee "$tmp/measured.log"
python "$root/assets/authoring/fauna/large_animal_close/record_large_animal_import_counts.py" "$tmp/project/large_animal_close_manifest.json" "$tmp/measured.log"
cmp "$tmp/project/large_animal_close_manifest.json" "$root/docs/assets/large_animal_close_manifest.json"
python "$baseline/world_generation/tools/optimize_preview_texture_imports.py" --project "$tmp/project" --stage-manifest "$tmp/stage_manifest.json" --report "$tmp/prepared.json"
# Force only the isolated generated close textures to reimport their new
# mobile compressor settings. No canonical source or 2D icons are touched.
python - "$tmp/project" <<'PY'
import pathlib,re,sys
root=pathlib.Path(sys.argv[1])
for f in (root/'animal_assets/close').glob('*.png.import'):
 m=re.search(r'^path="(res://[^"]+)"',f.read_text(),re.M)
 if m:
  p=root/m.group(1)[6:];assert p.is_relative_to(root/'.godot/imported')
  for q in (p,p.with_suffix('.md5')):
   if q.exists():q.unlink()
PY
godot --headless --editor --path "$tmp/project" --import --quit
python "$baseline/world_generation/tools/optimize_preview_texture_imports.py" --project "$tmp/project" --stage-manifest "$tmp/stage_manifest.json" --report "$tmp/verified.json" --verify-only
godot --headless --path "$tmp/project" --script verify_large_animal_close_runtime.gd
