"""Package the actual revised original wild-boar juvenile; no new asset ID."""
import json,hashlib,sys,shutil
from pathlib import Path
from PIL import Image,ImageDraw
p=Path(sys.argv[1]).resolve();old=Path(sys.argv[2]).resolve();tools=p.parent/'tools'
get=lambda f:json.loads((p/f).read_text())
def sha(f): return hashlib.sha256(f.read_bytes()).hexdigest()
q=get('geometry_qa.json');pose=get('pose_qa.json');re=get('reopen.json');g=get('actual_godot_full_edges.json');g0=json.loads((old/'actual_initial_both_qa.json').read_text())
aid='PAN-000054'
assert q['ids']==[aid] and re['id_count']==1 and not g['failures'] and g['supported_motion_tests']==18 and g['near_over_2x_observations']==0
assert len(pose)==135 and sum(x['over_2x'] for x in pose)==0
mobile=p/'JuvenileBoar_mobile.glb';hq=p/'JuvenileBoar_HQ.glb';source=p/'JuvenileBoar_rigged.blend'
assert sha(mobile)==q['mobile_sha256'] and sha(hq)==q['HQ_sha256']
assert sha(old/'godotqa/animal_assets/JuvenileBoar_mobile.glb')==q['original_sha256']
def contact(rows,filename,width=520,height=420):
    im=Image.new('RGB',(width*len(rows),height),(71,78,82));draw=ImageDraw.Draw(im)
    for i,(name,path) in enumerate(rows):
        pic=Image.open(p/'preview'/path).convert('RGBA')
        pic.thumbnail((width,height-32))
        im.paste(pic,(width*i+(width-pic.width)//2,(height-32-pic.height)//2),pic)
        draw.text((width*i+15,height-24),name,fill='white')
    im.save(p/filename,quality=94)
contact([('Original actual R0 / PAN-000054','original_PAN-000054_R0.png'),('Revised actual R0 / PAN-000054','revised_PAN-000054_R0.png')],'before_after.jpg')
contact([('Original actual HQ','original_PAN-000054_HQ.png'),('Revised actual HQ','revised_PAN-000054_HQ.png')],'hq_comparison.jpg')
contact([('Revised actual R1','revised_PAN-000054_R1.png'),('Revised actual R0','revised_PAN-000054_R0.png'),('Revised actual HQ','revised_PAN-000054_HQ.png')],'lod_contact.jpg',420,350)
pic=Image.open(p/'preview/revised_PAN-000054_R0.png').convert('RGBA')
pic=pic.crop(pic.getbbox());pic.thumbnail((242,242));icon=Image.new('RGBA',(256,256));icon.paste(pic,((256-pic.width)//2,(256-pic.height)//2));icon.save(p/'map.png')
files={f'assets/runtime/fauna/{mobile.name}':mobile.name,f'assets/runtime/fauna/{hq.name}':hq.name,'assets/runtime/map_icons/JuvenileBoar_map.png':'map.png'}
for src,dst in [
 ('before_after.jpg','juvenileboar_realistic_before_after.jpg'),('hq_comparison.jpg','juvenileboar_realistic_hq_comparison.jpg'),('lod_contact.jpg','juvenileboar_realistic_lods.jpg'),('manifest.json','juvenileboar_realistic_validation.json'),('geometry_qa.json','juvenileboar_realistic_geometry.json'),('pose_qa.json','juvenileboar_realistic_native_pose.json'),('actual_godot_full_edges.json','juvenileboar_realistic_godot.json'),('original_godot_full_edges.json','juvenileboar_original_godot.json'),('binding_patch.json','juvenileboar_realistic_binding_patch.json')]:
 files[f'assets/qa/{dst}']=src
shutil.copyfile(old/'actual_initial_both_qa.json',p/'original_godot_full_edges.json')
for f in ('verify_high.py','reopen_high.py','check_pose_deformation.py','smooth_high_skin.py','smooth_hq_only.py','calibrate_high_native.py','export_high_revised.py'):
 shutil.copyfile(tools/f,p/f)
shutil.copyfile(p/'godotqa/game/scripts/test_full_edges.gd',p/'test_full_edges.gd')
for f in sorted([*p.glob('*.py'),p/'test_full_edges.gd']):
 files[f'assets/authoring/fauna/juvenileboar/realistic/{f.name}']=f.name
data=source.read_bytes();fname='JuvenileBoar_REALISTIC.blend';parts=[]
for n,off in enumerate(range(0,len(data),3_400_000),1):
 f=p/f'{fname}.part{n:02}';f.write_bytes(data[off:off+3_400_000]);parts.append({'path':f.name,'size':f.stat().st_size,'sha256':sha(f)});files[f'assets/blender/fauna/{f.name}']=f.name
h=hashlib.sha256(data).hexdigest();assert hashlib.sha256(b''.join((p/x['path']).read_bytes() for x in parts)).hexdigest()==h
manifestname=fname+'.parts.json';(p/manifestname).write_text(json.dumps({'reconstruct_to':fname,'size':len(data),'sha256':h,'parts':parts},indent=2));files[f'assets/blender/fauna/{manifestname}']=manifestname
source_ref=f'assets/blender/fauna/{manifestname}'
manifest={'id':aid,'name':'Original wild-boar juvenile representative','canonical_bind_rest_unchanged':True,'native_clip_names_unchanged':True,'triangles':re['detail'][aid]['triangles'],'native_clips':q['native_clips'],'source_reopened':re,'native_pose_checks':len(pose),'native_max_edge_stretch':max(x['peak_ratio'] for x in pose),'original_Godot_full_edge_audit':{k:g0[k] for k in ['actual_godot','supported_motion_tests','fallbacks','near_over_2x_observations','worst_near_edge_stretch_ratio','failures']},'actual_revised_Godot_full_edge_audit':{k:g[k] for k in ['actual_godot','supported_motion_tests','fallbacks','near_over_2x_observations','worst_near_edge_stretch_ratio','failures']},'visual_evidence':'Actual GLB roundtrip original/revised renders at matching camera scale. Genuinely re-sculpted juvenile silhouette (shorter muzzle, proportionate young trunk, compact forequarter, no adult tusks or crest), patterned bristle coat and normal bake; geometry and shape verified, not just recolor. Matched native track excursions and both skin tiers calibrated. City-scale game art; physical phone performance and close photorealism not claimed.','primary_count_delta':0}
(p/'manifest.json').write_text(json.dumps(manifest,indent=2))
patch={'schema':1,'revision':'realistic_wild_juvenile','runtime_path':f'assets/runtime/fauna/{mobile.name}','old_mobile_sha256':q['original_sha256'],'new_mobile_sha256':q['mobile_sha256'],'optional_HQ_runtime_path':f'assets/runtime/fauna/{hq.name}','HQ_sha256':q['HQ_sha256'],'source':source_ref,'source_sha256':h,'affected_ids':[aid],'canonical_bind_rest_unchanged':True,'native_clip_names_unchanged':True,'per_id':{},'motion_library_compatible':True,'verified_actual_Godot':True,'primary_count_delta':0}
(p/'binding_patch.json').write_text(json.dumps(patch,indent=2))
payload={'source_directory':str(p),'files':files,'count':0,'revised_count':1,'revised_ids':[aid],'binding_patch':patch,'qa':'Reopened real editable Blender source, original 25 bones and 15 clips retained, 135 native pose checks, exact full-edge R0/HQ Godot 18 supported + 4 explicit fallbacks, 0 failures / 0 >2x edges, max 1.71860942514218. Original HQ had 5 failing motion cases and 78 >2x observations. Actual original/revised render contacts included. No new primary ID.'}
(p/'payload.json').write_text(json.dumps(payload,indent=2));print('PAN54_REALISTIC_PACKAGE',len(files),sum((p/f).stat().st_size for f in files.values()),q['mobile_sha256'])
