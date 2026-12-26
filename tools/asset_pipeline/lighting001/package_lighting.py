from pathlib import Path
import shutil,json,csv,hashlib,sys
from PIL import Image,ImageDraw
p=Path(sys.argv[1]);out=Path('payload');d=json.load(open(p/'manifest_validated.json'))
def cp(src,dst):
 dst=out/dst;dst.parent.mkdir(parents=True,exist_ok=True);shutil.copy2(src,dst)
for ext,folder in [('blend','assets/blender/lighting'),('glb','assets/runtime/lighting')]:
 cp(p/f'Lighting_Primitive_001.{ext}',f'{folder}/Lighting_Primitive_001.{ext}')
for ext,folder in [('blend','assets/blender/lighting'),('glb','assets/runtime/lighting')]:
 cp(Path('motion1')/f'Lighting_Primitive_Motion_001.{ext}',f'{folder}/Lighting_Primitive_Motion_001.{ext}')
cp(p/'lighting_review.jpg','assets/qa/lighting_primitive_001_day_night.jpg')
for r in d['records']:
 aid=r['id'];src=Image.open(p/f'{aid}_R0_lit_day.png').convert('RGBA');src=src.resize((128,128),Image.Resampling.LANCZOS);dst=out/f'assets/icons/lighting/{aid}.png';dst.parent.mkdir(parents=True,exist_ok=True);src.save(dst)
for s in ['make_atlas.py','build_lighting.py','validate_lighting.py','check_lighting.gd','render_lighting.py','sheet.py','reproduce.sh','build_motion.py','check_motion.gd','validate_motion.py','audit_lighting.py','package_lighting.py']:
 cp(Path(s),f'tools/asset_pipeline/lighting001/{s}')
cp(Path('integration.md'),'docs/assets/lighting/lighting_primitive_001_integration.md')
cp(Path('lighting_visual_audit_001.csv'),'docs/assets/lighting/lighting_visual_audit_001.csv')
d['canonical_blob']='42ea3f80d8a7cb271089b1d5f820331747e98e61';d['canonical_source']='docs/infrastructure/lighting/originfall_lighting_night_illumination_master_plan_001_LGT_000001_000120.md.gz'
d['verification']['images_decoded_rgba_bytes']=1024*1024*4+256*256*4
d['motion']={'replacement_R0_only':['LGT-000002','LGT-000013'],'gameplay':False,'clips':['Branch_Torch_Flicker','Clay_Lamp_Flicker']}
d['sha256']={str(f.relative_to(out)):hashlib.sha256(f.read_bytes()).hexdigest() for f in out.rglob('*') if f.suffix in ('.blend','.glb')}
dst=out/'docs/assets/lighting/lighting_primitive_001_manifest.json';dst.parent.mkdir(parents=True,exist_ok=True);dst.write_text(json.dumps(d,indent=2)+'\n')
lines=['## Lighting 001 — primitive exterior night fixtures','','| Status | ID | Visual | R0 lit | R1 lit | R2 lit |','|---|---|---|---:|---:|---:|']
for r in d['records']:
 g=r['game_ready'];lines.append(f"| ✅ | {r['id']} | {r['name']} — {r['description']} | {g['R0_lit']['triangles']} | {g['R1_lit']['triangles']} | {g.get('R2_lit',{}).get('triangles','cull')} |")
lines+=['','Three existing/shared visual aliases and one placement composition are not unique primaries. Lit/off states share one opaque and one emission atlas; no real lights, runtime fuel, terrain illumination, or physical Android FPS verification.']
Path('lighting_status_append.md').write_text('\n'.join(lines)+'\n')
