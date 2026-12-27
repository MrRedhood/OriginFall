#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
python verify.py
cp *.glb godotqa/pack.glb
export XDG_CONFIG_HOME="$PWD/godotqa/config" XDG_DATA_HOME="$PWD/godotqa/data" XDG_CACHE_HOME="$PWD/godotqa/cache"
mkdir -p "$XDG_CONFIG_HOME" "$XDG_DATA_HOME" "$XDG_CACHE_HOME"
timeout 60 godot --headless --path godotqa --editor --import --quit > godotqa/import.log 2>&1
timeout 60 godot --headless --path godotqa -s verify.gd > godotqa/verify.log 2>&1
python - <<'PY'
import json, pathlib
p=pathlib.Path('.')
g=json.loads((p/'geometry.json').read_text());expected={x['node']:x['triangles'] for x in g['meshes']}
actual=json.loads(next(x for x in (p/'godotqa/verify.log').read_text().splitlines() if x.startswith('{')))
assert expected==actual,(len(expected),len(actual))
(p/'godot_import.json').write_text(json.dumps({'godot':'4.8 Compatibility headless','imported':len(actual),'meshes':actual},indent=2))
print('Godot import exact',len(actual))
PY
blender -b -t 2 *.blend --python-expr "import bpy; a=[o for o in bpy.data.objects if o.type=='MESH']; assert len(a)==32; assert all(not o.data.validate(verbose=False,clean_customdata=False) for o in a); i=bpy.data.images.get('OriginFall_Exterior_SurfaceTile_512'); assert i and i.packed_file and tuple(i.size)==(512,512); print('REOPENED',len(a),'MESHES; packed texture 512x512')" > reopen.log 2>&1
grep REOPENED reopen.log
