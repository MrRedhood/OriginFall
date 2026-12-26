from pathlib import Path
import shutil,json,csv,hashlib,sys
from PIL import Image,ImageDraw
p=Path(sys.argv[1]);out=Path('payload');d=json.load(open(p/'manifest_validated.json'))
def cp(src,dst):
 dst=out/dst;dst.parent.mkdir(parents=True,exist_ok=True);shutil.copy2(src,dst)
for ext,folder in [('blend','assets/blender/energy'),('glb','assets/runtime/energy')]:
 cp(p/f'Energy_Exterior_001.{ext}',f'{folder}/Energy_Exterior_001.{ext}')
 cp(Path('motion1')/f'Energy_Exterior_Motion_001.{ext}',f'{folder}/Energy_Exterior_Motion_001.{ext}')
for f in ['energy_lods.jpg','energy_states.jpg']:
 cp(p/f,f'assets/qa/energy_exterior_001_{f}')
cp(Path('motion1/motion_review.jpg'),'assets/qa/energy_exterior_001_motion.jpg')
for r in d['records']:
 aid=r['id'];src=Image.open(p/f'{aid}_icon.png').convert('RGBA');dst=out/f'assets/icons/energy/{aid}.png';dst.parent.mkdir(parents=True,exist_ok=True);src.save(dst)
for s in ['make_atlas.py','build_energy.py','validate_energy.py','check_energy.gd','render_energy.py','sheet.py','reproduce.sh','build_motion.py','render_motion.py','motion_sheet.py','check_motion.gd','validate_motion.py','reproduce_motion.sh','audit_energy.py','package_energy.py']:
 cp(Path(s),f'tools/asset_pipeline/energy001/{s}')
cp(Path('integration.md'),'docs/assets/energy/energy_exterior_001_integration.md')
cp(Path('energy_visual_audit_001.csv'),'docs/assets/energy/energy_visual_audit_001.csv')
d['canonical_blob']='56664d855adb650df9cd1e658ef17f646d3ff3b5';d['canonical_source']='docs/infrastructure/energy/originfall_energy_power_fuel_stations_master_plan_001.md.gz'
d['verification']['images_decoded_rgba_bytes']=1024*1024*4
d['motion']={'clips':['Treadwheel_Visual_Rotation','Wind_Rotor_Visual_Rotation','Tidal_Rotor_Visual_Rotation'],'replacement_R0_only':['ENG-000009','ENG-000024','ENG-000031'],'gameplay':False}
d['sha256']={str(f.relative_to(out)):hashlib.sha256(f.read_bytes()).hexdigest() for f in out.rglob('*') if f.suffix in ('.blend','.glb')}
dst=out/'docs/assets/energy/energy_exterior_001_manifest.json';dst.parent.mkdir(parents=True,exist_ok=True);dst.write_text(json.dumps(d,indent=2)+'\n')
lines=['## Energy 001 — inert exterior energy modules','','| Status | ID | Visual | R0 | R1 | R2 |','|---|---|---|---:|---:|---:|']
for r in d['records']:
 g=r['game_ready'];lines.append(f"| ✅ | {r['id']} | {r['name']} — {r['description']} | {g['R0']['triangles']} | {g['R1']['triangles']} | {g['R2']['triangles']} |")
lines+=['','18 shared visuals, 18 existing host candidates, 2 hidden/unmapped pending. Actual visual conditions; 3 decorative rotation clips. No electrical, fuel or other operational function or physical Android FPS verification.']
Path('energy_status_append.md').write_text('\n'.join(lines)+'\n')
