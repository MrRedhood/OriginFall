from pathlib import Path
import shutil,json,csv,hashlib,sys
from PIL import Image,ImageDraw
p=Path(sys.argv[1]);out=Path('payload');d=json.load(open(p/'manifest_validated.json'))
def cp(src,dst):
 dst=out/dst;dst.parent.mkdir(parents=True,exist_ok=True);shutil.copy2(src,dst)
for ext,folder in [('blend','assets/blender/infrastructure'),('glb','assets/runtime/infrastructure')]:
 cp(p/f'Infrastructure_Civilian_Logistics_004.{ext}',f'{folder}/Infrastructure_Civilian_Logistics_004.{ext}')
for f in ['infrastructure_lods.jpg','infrastructure_states.jpg']:
 cp(p/f,f'assets/qa/infrastructure_civilian_logistics_004_{f}')
map_hashes=set()
for r in d['records']:
 aid=r['id'];src=Image.open(p/f'{aid}_icon.png').convert('RGBA');dst=out/f'assets/icons/infrastructure/{aid}.png';dst.parent.mkdir(parents=True,exist_ok=True);src.save(dst)
 map_file=p/f'{aid}_map.png';im=Image.open(map_file).convert('RGBA');assert im.size==(128,128) and 0 in im.getchannel('A').getextrema() and im.getchannel('A').getbbox()
 h=hashlib.sha256(im.tobytes()).hexdigest();assert h not in map_hashes;map_hashes.add(h)
 cp(map_file,f'assets/icons/infrastructure/{aid}_map.png')
for s in ['make_atlas.py','build_infrastructure.py','validate_infrastructure.py','check_infrastructure.gd','render_infrastructure.py','sheet.py','make_map_symbols.py','reproduce.sh','audit_infrastructure.py','package_infrastructure.py']:
 cp(Path(s),f'tools/asset_pipeline/infrastructure004/{s}')
cp(Path('integration.md'),'docs/assets/infrastructure/infrastructure_civilian_logistics_004_integration.md')
cp(Path('infrastructure_visual_audit_004.csv'),'docs/assets/infrastructure/infrastructure_visual_audit_004.csv')
d['canonical_blob']='d12b7c63071efce01825598d18aaa33b1895ff7d';d['canonical_source']='docs/transport/originfall_transport_infrastructure_networks_batch_001_INF_000001_000128.md.gz'
d['verification']['images_decoded_rgba_bytes']=1024*1024*4
d['verification']['R2_policy']='Map/route symbol only, no R2 3D geometry.'
d['verification']['unique_transparent_map_icons']=len(map_hashes)
d['sha256']={str(f.relative_to(out)):hashlib.sha256(f.read_bytes()).hexdigest() for f in out.rglob('*') if f.suffix in ('.blend','.glb')}
dst=out/'docs/assets/infrastructure/infrastructure_civilian_logistics_004_manifest.json';dst.parent.mkdir(parents=True,exist_ok=True);dst.write_text(json.dumps(d,indent=2)+'\n')
lines=['## Infrastructure 004 — inert civilian logistics modules','','| Status | ID | Visual | R0 | R1 | R2 map |','|---|---|---|---:|---:|---:|']
for r in d['records']:
 g=r['game_ready'];lines.append(f"| ✅ | {r['id']} | {r['name']} — {r['description']} | {g['R0']['triangles']} | {g['R1']['triangles']} | map |")
lines+=['','Five shared visual references, 25 host/composite candidates, 4 terrain-dependent and 3 hidden/out-of-scope profiles. Canonical far map/route art only. No structural, aircraft, transport or operational engineering, and no physical Android FPS verification.']
Path('infrastructure_status_append.md').write_text('\n'.join(lines)+'\n')
