#!/usr/bin/env bash
set -euo pipefail
root="$(cd "$(dirname "$0")/../../../.." && pwd)"
baseline="$(cd "${1:-$root}" && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf -- "$tmp"' EXIT
mkdir -p "$tmp/project/animal_assets/"{regular,close} "$tmp/xdg/"{data,config,cache}
# This CI gate verifies exact imported assets/animations. Blender-source
# and raw binary geometry QA remain the separate, locally executed full gate.
GODOT_BIN=${GODOT_BIN:-godot}
python3 - "$root" "$baseline" <<'PYTHON'
import hashlib,json,pathlib,sys
root,baseline=map(pathlib.Path,sys.argv[1:])
for row in json.loads((root/"docs/assets/large_animal_close_manifest.json").read_text())["records"]:
    p=root/row["repository_path"]
    assert hashlib.sha256(p.read_bytes()).hexdigest()==row["sha256"]
    assert hashlib.sha256((baseline/row["original_repository_path"]).read_bytes()).hexdigest()==row["original_sha256"]
PYTHON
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
python3 - "$tmp" <<'PY'
import pathlib,json,sys
t=pathlib.Path(sys.argv[1]);m=json.loads((t/'project/large_animal_close_manifest.json').read_text())
(t/'stage_manifest.json').write_text(json.dumps({'asset_packs':[{'target':'animal_assets/close/'+pathlib.Path(r['repository_path']).name,'actual_sha256':r['sha256']} for r in m['records']]}))
PY
export XDG_DATA_HOME="$tmp/xdg/data" XDG_CONFIG_HOME="$tmp/xdg/config" XDG_CACHE_HOME="$tmp/xdg/cache"
"$GODOT_BIN" --headless --editor --path "$tmp/project" --import --quit
"$GODOT_BIN" --headless --path "$tmp/project" --script measure_large_animal_import.gd | tee "$tmp/measured.log"
python3 "$root/assets/authoring/fauna/large_animal_close/record_large_animal_import_counts.py" "$tmp/project/large_animal_close_manifest.json" "$tmp/measured.log"
cmp "$tmp/project/large_animal_close_manifest.json" "$root/docs/assets/large_animal_close_manifest.json"
python3 "$baseline/world_generation/tools/optimize_preview_texture_imports.py" --project "$tmp/project" --stage-manifest "$tmp/stage_manifest.json" --report "$tmp/prepared.json"
# Force only the isolated generated close textures to reimport their new
# mobile compressor settings. No canonical source or 2D icons are touched.
python3 - "$tmp/project" <<'PY'
import pathlib,re,sys
root=pathlib.Path(sys.argv[1])
for f in (root/'animal_assets/close').glob('*.png.import'):
 m=re.search(r'^path="(res://[^"]+)"',f.read_text(),re.M)
 if m:
  p=root/m.group(1)[6:];assert p.is_relative_to(root/'.godot/imported')
  for q in (p,p.with_suffix('.md5')):
   if q.exists():q.unlink()
PY
"$GODOT_BIN" --headless --editor --path "$tmp/project" --import --quit
python3 "$baseline/world_generation/tools/optimize_preview_texture_imports.py" --project "$tmp/project" --stage-manifest "$tmp/stage_manifest.json" --report "$tmp/verified.json" --verify-only
"$GODOT_BIN" --headless --path "$tmp/project" --script verify_large_animal_close_runtime.gd
