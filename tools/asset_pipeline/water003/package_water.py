from pathlib import Path
import shutil,json,csv,hashlib,sys
from PIL import Image,ImageDraw
p=Path(sys.argv[1]);out=Path('payload');d=json.load(open(p/'manifest_validated.json'))
def cp(src,dst):
 dst=out/dst;dst.parent.mkdir(parents=True,exist_ok=True);shutil.copy2(src,dst)
for ext,folder in [('blend','assets/blender/water'),('glb','assets/runtime/water')]:
 cp(p/f'Water_Irrigation_003.{ext}',f'{folder}/Water_Irrigation_003.{ext}')
 cp(Path('motion1')/f'Water_Irrigation_Motion_003.{ext}',f'{folder}/Water_Irrigation_Motion_003.{ext}')
for f in ['water_lods.jpg','water_states.jpg']:
 cp(p/f,f'assets/qa/water_irrigation_003_{f}')
cp(Path('motion1/motion_review.jpg'),'assets/qa/water_irrigation_003_motion.jpg')
for r in d['records']:
 aid=r['id'];src=Image.open(p/f'{aid}_icon.png').convert('RGBA');dst=out/f'assets/icons/water/{aid}.png';dst.parent.mkdir(parents=True,exist_ok=True);src.save(dst)
for s in ['make_atlas.py','build_water.py','validate_water.py','check_water.gd','render_water.py','sheet.py','reproduce.sh','build_motion.py','render_motion.py','motion_sheet.py','check_motion.gd','validate_motion.py','reproduce_motion.sh','audit_water.py','package_water.py']:
 cp(Path(s),f'tools/asset_pipeline/water003/{s}')
cp(Path('integration.md'),'docs/assets/water/water_irrigation_003_integration.md')
cp(Path('water_visual_audit_003.csv'),'docs/assets/water/water_visual_audit_003.csv')
d['canonical_blob']='e881b4ed9855df419dc9ff15b8d24639a73409f8';d['canonical_source']='docs/infrastructure/water/originfall_water_infrastructure_management_master_plan_001_WTR_000001_000138.md.gz'
d['verification']['images_decoded_rgba_bytes']=1024*1024*4
d['motion']={'clips':['Paddle_Wheel_Decorative_Rotation','Inclined_Ribbon_Decorative_Spin','Lock_Gate_Visual_Swing','Sluice_Panel_Visual_Lift'],'replacement_R0_only':['WTR-000070','WTR-000072','WTR-000084','WTR-000085'],'gameplay':False}
d['sha256']={str(f.relative_to(out)):hashlib.sha256(f.read_bytes()).hexdigest() for f in out.rglob('*') if f.suffix in ('.blend','.glb')}
dst=out/'docs/assets/water/water_irrigation_003_manifest.json';dst.parent.mkdir(parents=True,exist_ok=True);dst.write_text(json.dumps(d,indent=2)+'\n')
lines=['## Water 003 — lifting and irrigation exterior fixtures','','| Status | ID | Visual | R0 | R1 | R2 |','|---|---|---|---:|---:|---:|']
for r in d['records']:
 g=r['game_ready'];lines.append(f"| ✅ | {r['id']} | {r['name']} — {r['description']} | {g['R0']['triangles']} | {g['R1']['triangles']} | {g['R2']['triangles']} |")
lines+=['','3 shared visuals, 18 mapped host candidates, 5 concealed and 3 terrain pending. Used/damaged/maintenance visual states; four decorative motion clips. No hydraulic function or physical Android FPS verification.']
Path('water_status_append.md').write_text('\n'.join(lines)+'\n')
