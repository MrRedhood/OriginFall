from pathlib import Path
import shutil,json,csv,hashlib,sys
from PIL import Image,ImageDraw
p=Path(sys.argv[1]);out=Path('payload');d=json.load(open(p/'manifest_validated.json'))
def cp(src,dst):
 dst=out/dst;dst.parent.mkdir(parents=True,exist_ok=True);shutil.copy2(src,dst)
for ext,folder in [('blend','assets/blender/vehicles'),('glb','assets/runtime/vehicles')]:
 cp(p/f'Vehicles_Wagons_Rivercraft_003.{ext}',f'{folder}/Vehicles_Wagons_Rivercraft_003.{ext}')
 cp(Path(sys.argv[2])/f'Vehicles_Wagons_Rivercraft_Motion_003.{ext}',f'{folder}/Vehicles_Wagons_Rivercraft_Motion_003.{ext}')
for f in ['vehicle_lods.jpg','vehicle_states.jpg']:
 cp(p/f,f'assets/qa/vehicles_wagons_rivercraft_003_{f}')
map_hashes=set()
cp(Path(sys.argv[2])/'motion_review.jpg','assets/qa/vehicles_wagons_rivercraft_003_motion.jpg')
for r in d['records']:
 aid=r['id'];src=Image.open(p/f'{aid}_icon.png').convert('RGBA');dst=out/f'assets/icons/vehicles/{aid}.png';dst.parent.mkdir(parents=True,exist_ok=True);src.save(dst)
 map_file=p/f'{aid}_map.png';im=Image.open(map_file).convert('RGBA');assert im.size==(128,128) and 0 in im.getchannel('A').getextrema() and im.getchannel('A').getbbox()
 h=hashlib.sha256(im.tobytes()).hexdigest();assert h not in map_hashes;map_hashes.add(h)
 cp(map_file,f'assets/icons/vehicles/{aid}_map.png')
for s in ['make_atlas.py','build_vehicles.py','validate_vehicles.py','check_vehicles.gd','render_vehicles.py','sheet.py','make_map_symbols.py','reproduce.sh','build_motion.py','validate_motion.py','check_motion.gd','render_motion.py','motion_sheet.py','reproduce_motion.sh','audit_vehicles.py','package_vehicles.py']:
 cp(Path(s),f'tools/asset_pipeline/vehicle003/{s}')
cp(Path('integration.md'),'docs/assets/vehicles/vehicles_wagons_rivercraft_003_integration.md')
cp(Path('vehicle_visual_audit_003.csv'),'docs/assets/vehicles/vehicle_visual_audit_003.csv')
d['canonical_blob']='e0135e7a9ce424fe8f81e4d14f4e92d5f52448a2';d['canonical_source']='docs/transport/vehicles/originfall_vehicles_shot_01_of_03_VEH_000001_000144.md.gz'
d['verification']['images_decoded_rgba_bytes']=1024*1024*4
d['verification']['R2_policy']='Map/route symbol only, no R2 3D geometry.'
d['verification']['unique_transparent_map_icons']=len(map_hashes)
d['motion']={'replacement_R0_only':True,'gameplay':False,'roll_wheel_counts':{'VEH-000021':4,'VEH-000022':4,'VEH-000023':2,'VEH-000024':4,'VEH-000025':4},'rock_shells':[f'VEH-{i:06}' for i in range(26,31)],'duration_s':2.04166674613953,'actual_meshes':28}
d['sha256']={str(f.relative_to(out)):hashlib.sha256(f.read_bytes()).hexdigest() for f in out.rglob('*') if f.suffix in ('.blend','.glb')}
dst=out/'docs/assets/vehicles/vehicles_wagons_rivercraft_003_manifest.json';dst.parent.mkdir(parents=True,exist_ok=True);dst.write_text(json.dumps(d,indent=2)+'\n')
lines=['## Vehicle 003 — civilian wagon and rivercraft exterior silhouettes','','| Status | ID | Visual | R0 | R1 | R2 map |','|---|---|---|---:|---:|---:|']
for r in d['records']:
 g=r['game_ready'];lines.append(f"| ✅ | {r['id']} | {r['name']} — {r['description']} | {g['R0']['triangles']} | {g['R1']['triangles']} | map |")
lines+=['','Ten standalone new civilian wagon and rivercraft exterior silhouettes, Canonically far map/route token only. Five checked decorative roll clips and five whole-shell rocking visual clips, no real vehicle operation. No actual transport, mechanics, engineering, riders or physical Android FPS verification.']
Path('vehicle_status_append.md').write_text('\n'.join(lines)+'\n')
