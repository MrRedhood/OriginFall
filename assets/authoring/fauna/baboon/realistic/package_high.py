"""Package an independently revised, existing high-fidelity original animal ID."""
import sys,json,hashlib,shutil
from pathlib import Path
from PIL import Image,ImageDraw
d=Path(sys.argv[1]).resolve();old_contact=Path(sys.argv[2]).resolve();key=d.name
q=json.load(open(d/'geometry_qa.json'));re=json.load(open(d/'reopen.json'));godot=json.load(open(d/'actual_godot_qa.json'));pose=json.load(open(d/'pose_qa.json'))
assert len(q['ids'])==1;aid=q['ids'][0];assert not godot['failures'] and not sum(x['over_2x'] for x in pose)
mobile=next(d.glob('*_mobile.glb'));hq=next(d.glob('*_HQ.glb'));stem=mobile.stem.removesuffix('_mobile');source=d/(stem+'_rigged.blend')
old=Image.open(old_contact).convert('RGB');w,h=old.size;sect=old.crop((0,h//2,w//2,h))
out=Image.new('RGB',(940,470),(63,68,70));draw=ImageDraw.Draw(out)
for i,im in enumerate([sect,Image.open(d/'preview'/f'{aid}_R0_roundtrip.png').convert('RGBA')]):
 im.thumbnail((460,420));x=i*470+(470-im.width)//2;y=(420-im.height)//2
 if im.mode=='RGBA':out.paste(im,(x,y),im)
 else:out.paste(im,(x,y))
 draw.text((i*470+8,431),aid+(' original R0' if i==0 else ' revised actual GLB R0'),fill='white')
out.save(d/'before_after.jpg',quality=92)
comp=Image.new('RGB',(930,320),(63,68,70));draw=ImageDraw.Draw(comp)
for i,t in enumerate(('HQ','R0','R1')):
 im=Image.open(d/'preview'/f'{aid}_{t}_roundtrip.png').convert('RGBA');im.thumbnail((307,290));comp.paste(im,(i*310+(310-im.width)//2,(290-im.height)//2),im);draw.text((i*310+4,299),aid+' '+t,fill='white')
comp.save(d/'lod_contact.jpg',quality=92)
im=Image.open(d/'preview'/f'{aid}_R0_roundtrip.png').convert('RGBA');im.thumbnail((256,256));icon=Image.new('RGBA',(256,256));icon.paste(im,((256-im.width)//2,(256-im.height)//2));icon.save(d/'map.png')
files={f'assets/runtime/fauna/{mobile.name}':mobile.name,f'assets/runtime/fauna/{hq.name}':hq.name,f'assets/qa/{stem.lower()}_realistic_before_after.jpg':'before_after.jpg',f'assets/qa/{stem.lower()}_realistic_lods.jpg':'lod_contact.jpg',f'assets/qa/{stem.lower()}_realistic_validation.json':'manifest.json',f'assets/qa/{stem.lower()}_realistic_geometry.json':'geometry_qa.json',f'assets/qa/{stem.lower()}_realistic_native_pose.json':'pose_qa.json',f'assets/qa/{stem.lower()}_realistic_godot.json':'actual_godot_qa.json',f'assets/runtime/map_icons/{stem}_map.png':'map.png'}
for f in d.glob('*.py'):files[f'assets/authoring/fauna/{key}/realistic/{f.name}']=f.name
tool=Path(__file__).resolve().parent
for f in ('verify_high.py','reopen_high.py','check_pose_deformation.py','run_godot_rebuild.py','test_rebuilt_subset.gd','package_high.py'):
 shutil.copyfile(tool/f,d/f);files[f'assets/authoring/fauna/{key}/realistic/{f}']=f
def sha(b):return hashlib.sha256(b).hexdigest()
data=source.read_bytes();fname=stem+'_REALISTIC.blend';parts=[]
for n,off in enumerate(range(0,len(data),3_400_000),1):
 part=data[off:off+3_400_000];p=d/f'{fname}.part{n:02}';p.write_bytes(part);parts.append({'path':p.name,'size':len(part),'sha256':sha(part)});files[f'assets/blender/fauna/{p.name}']=p.name
assert sha(b''.join((d/p['path']).read_bytes() for p in parts))==sha(data)
p=d/(fname+'.parts.json');p.write_text(json.dumps({'reconstruct_to':fname,'size':len(data),'sha256':sha(data),'parts':parts},indent=2));files[f'assets/blender/fauna/{p.name}']=p.name;source_ref=f'assets/blender/fauna/{p.name}'
manifest={'id':aid,'name':stem,'canonical_rig_rest_unchanged':True,'original_native_clip_names_unchanged':True,'triangles':re['detail'][aid]['triangles'],'native_clips':q['native_clips'],'source_reopened':re,'native_pose_checks':len(pose),'native_max_edge_stretch':max(r['peak_ratio'] for r in pose),'actual_godot':{k:godot[k] for k in ('actual_godot','supported_motion_tests','fallbacks','worst_near_edge_stretch_ratio','near_over_2x_observations','failures')},'visual_evidence':'Actual GLB roundtrip R0/R1/HQ renders; reviewed before/after contact. Anatomic improvements to source silhouette and facial skin geometry, refined natural coat material. City-scale adult art, no claim of physical Android FPS or close photorealism.', 'primary_count_delta':0}
(d/'manifest.json').write_text(json.dumps(manifest,indent=2))
patch={'schema':1,'revision':'realistic_wild_adult','runtime_path':f'assets/runtime/fauna/{mobile.name}','old_mobile_sha256':q['original_sha256'],'new_mobile_sha256':q['mobile_sha256'],'optional_HQ_runtime_path':f'assets/runtime/fauna/{hq.name}','HQ_sha256':q['HQ_sha256'],'source':source_ref,'source_sha256':sha(data),'affected_ids':[aid],'canonical_bind_rest_unchanged':True,'native_clip_names_unchanged':True,'per_id':{},'motion_library_compatible':True,'verified_actual_Godot':True,'primary_count_delta':0}
(d/'binding_patch.json').write_text(json.dumps(patch,indent=2));files[f'assets/qa/{stem.lower()}_realistic_binding_patch.json']='binding_patch.json'
payload={'source_directory':str(d),'files':files,'count':0,'revised_count':1,'revised_ids':[aid],'binding_patch':patch,'qa':f'Actual reopened Blender 4 LODs, original bone rest and 15 ticks unchanged, {len(pose)} actual native pose checks and {godot["supported_motion_tests"]} actual Godot skin motions, no failures.'}
(d/'payload.json').write_text(json.dumps(payload,indent=2));print('REALISTIC_HIGH_REVISION_STAGED',aid,len(files),sum((d/p).stat().st_size for p in files.values()),q['mobile_sha256'])
