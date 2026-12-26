from pathlib import Path
import shutil,json,csv,hashlib,sys
from PIL import Image,ImageDraw
import numpy as np
exec(open("icons_sheet.py").read().split("p=Path(sys.argv[1]);")[0])
p=Path(sys.argv[1]);out=Path('payload');d=json.load(open(p/'manifest_validated.json'))
def cp(src,dst):
 dst=out/dst;dst.parent.mkdir(parents=True,exist_ok=True);shutil.copy2(src,dst)
for ext,folder in [('blend','assets/blender/lighting'),('glb','assets/runtime/lighting')]:
 cp(p/f'Lighting_Exterior_005.{ext}',f'{folder}/Lighting_Exterior_005.{ext}')
for ext,folder in [('blend','assets/blender/lighting'),('glb','assets/runtime/lighting')]:
 cp(Path('motion2')/f'Lighting_Exterior_Motion_005.{ext}',f'{folder}/Lighting_Exterior_Motion_005.{ext}')
cp(p/'lighting_review.jpg','assets/qa/lighting_exterior_005_day_night.jpg')
cp(p/'variant_states.jpg','assets/qa/lighting_exterior_005_variant_states.jpg')
cp(Path('motion2/motion_review.jpg'),'assets/qa/lighting_exterior_005_motion.jpg')
cp(p/'icons_32px.jpg','assets/qa/lighting_exterior_005_icons_32px.jpg')
for r in d['records']:
 aid=r['id'];src=icon(p/f'{aid}_R0_lit_day.png',aid,128);dst=out/f'assets/icons/lighting/{aid}.png';dst.parent.mkdir(parents=True,exist_ok=True);src.save(dst)
for s in ['make_atlas.py','build_lighting.py','validate_lighting.py','check_lighting.gd','render_lighting.py','sheet.py','variant_sheet.py','icons_sheet.py','build_motion.py','render_motion.py','motion_sheet.py','reproduce_motion.sh','check_motion.gd','validate_motion.py','reproduce.sh','audit_lighting.py','package_lighting.py']:
 cp(Path(s),f'tools/asset_pipeline/lighting005/{s}')
cp(Path('integration.md'),'docs/assets/lighting/lighting_exterior_005_integration.md')
cp(Path('lighting_visual_audit_005.csv'),'docs/assets/lighting/lighting_visual_audit_005.csv')
d['canonical_blob']='42ea3f80d8a7cb271089b1d5f820331747e98e61';d['canonical_source']='docs/infrastructure/lighting/originfall_lighting_night_illumination_master_plan_001_LGT_000001_000120.md.gz'
def brightness(f):
 a=np.asarray(Image.open(f).convert('RGBA'));return int(a[a[...,3]>128,:3].max())
d['verification']['night_render_pixel_checks']={}
for r in d['records']:
 aid=r['id'];off=brightness(p/f'{aid}_R0_off_night.png');on=brightness(p/f'{aid}_R0_lit_night.png');assert off<=3 and on>100
 d['verification']['night_render_pixel_checks'][aid]={'off_max_rgb':off,'lit_max_rgb':on}
d['verification']['images_decoded_rgba_bytes']=1024*1024*4+256*256*4
d['verification']['variant_rgb_max']=json.load(open(p/'variant_state_stats.json'))
d['motion']={'clips':['Factory_Indicator_Decorative_Rotation'],'replacement_R0_only':['LGT-000079'],'gameplay':False,'note':'Visual rotation only; blue/white and amber/red meshes are discrete states.'}
d['sha256']={str(f.relative_to(out)):hashlib.sha256(f.read_bytes()).hexdigest() for f in out.rglob('*') if f.suffix in ('.blend','.glb')}
dst=out/'docs/assets/lighting/lighting_exterior_005_manifest.json';dst.parent.mkdir(parents=True,exist_ok=True);dst.write_text(json.dumps(d,indent=2)+'\n')
lines=['## Lighting 005 — exterior public and worksite night fixtures','','| Status | ID | Visual | R0 lit | R1 lit | R2 lit |','|---|---|---|---:|---:|---:|']
for r in d['records']:
 g=r['game_ready'];lines.append(f"| ✅ | {r['id']} | {r['name']} — {r['description']} | {g['R0_lit']['triangles']} | {g['R1_lit']['triangles']} | {g.get('R2_lit',{}).get('triangles','cull')} |")
lines+=['','Two shared visual aliases, seven host compositions and two host-shader pending profiles are not unique primaries. Lit/off states share one opaque and one emission atlas; no real lights, runtime fuel, terrain illumination, or physical Android FPS verification.']
Path('lighting_status_append.md').write_text('\n'.join(lines)+'\n')
