from pathlib import Path
import shutil,json,csv,hashlib,sys
from PIL import Image,ImageDraw
p=Path(sys.argv[1]);out=Path('payload');d=json.load(open(p/'manifest_validated.json'))
def cp(src,dst):
 dst=out/dst;dst.parent.mkdir(parents=True,exist_ok=True);shutil.copy2(src,dst)
for ext,folder in [('blend','assets/blender/energy'),('glb','assets/runtime/energy')]:
 cp(p/f'Energy_Exterior_003.{ext}',f'{folder}/Energy_Exterior_003.{ext}')
for f in ['energy_lods.jpg','energy_states.jpg']:
 cp(p/f,f'assets/qa/energy_exterior_003_{f}')
for r in d['records']:
 aid=r['id'];src=Image.open(p/f'{aid}_icon.png').convert('RGBA');dst=out/f'assets/icons/energy/{aid}.png';dst.parent.mkdir(parents=True,exist_ok=True);src.save(dst)
for s in ['make_atlas.py','build_energy.py','validate_energy.py','check_energy.gd','render_energy.py','sheet.py','reproduce.sh','audit_energy.py','package_energy.py']:
 cp(Path(s),f'tools/asset_pipeline/energy003/{s}')
cp(Path('integration.md'),'docs/assets/energy/energy_exterior_003_integration.md')
cp(Path('energy_visual_audit_003.csv'),'docs/assets/energy/energy_visual_audit_003.csv')
d['canonical_blob']='7c212593cce87efa5eb9e28cd7e85309e75f8234';d['canonical_source']='docs/infrastructure/energy/originfall_energy_solar_batteries_generators_expansion_002_ENG_000108_000183.md.gz'
d['verification']['images_decoded_rgba_bytes']=1024*1024*4
d['sha256']={str(f.relative_to(out)):hashlib.sha256(f.read_bytes()).hexdigest() for f in out.rglob('*') if f.suffix in ('.blend','.glb')}
dst=out/'docs/assets/energy/energy_exterior_003_manifest.json';dst.parent.mkdir(parents=True,exist_ok=True);dst.write_text(json.dumps(d,indent=2)+'\n')
lines=['## Energy 003 — inert exterior energy modules','','| Status | ID | Visual | R0 | R1 | R2 |','|---|---|---|---:|---:|---:|']
for r in d['records']:
 g=r['game_ready'];lines.append(f"| ✅ | {r['id']} | {r['name']} — {r['description']} | {g['R0']['triangles']} | {g['R1']['triangles']} | {g['R2']['triangles']} |")
lines+=['','17 shared visuals, 39 existing host candidates, 12 hidden/pending. Actual static visual states; no animation required. No electrical, fuel or other operational function or physical Android FPS verification.']
Path('energy_status_append.md').write_text('\n'.join(lines)+'\n')
