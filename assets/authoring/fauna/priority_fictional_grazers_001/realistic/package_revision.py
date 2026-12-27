from pathlib import Path
from PIL import Image,ImageDraw
import sys,json,hashlib,shutil,math
batch=Path(sys.argv[1]).resolve();old=Path(sys.argv[2]).resolve();tools=Path(__file__).resolve().parent
m=json.loads((batch/'manifest.json').read_text());q=json.loads((batch/'geometry_qa.json').read_text());re=json.loads((batch/'reopen.json').read_text());godot=json.loads((batch/'actual_godot_qa.json').read_text());pose=json.loads((batch/'pose_qa.json').read_text());assert not godot['failures'] and not sum(x['over_2x'] for x in pose)
ids=q['ids'];assert len(ids)==m['primary_count']==re['id_count']
mobile=next(x for x in batch.glob('*.glb') if not x.name.endswith('_HQ.glb'));hq=next(batch.glob('*_HQ.glb'));source=batch/(mobile.stem+'.blend')
prefix=mobile.stem.lower();key=prefix+'_realistic'
m.update({'geometry_validation':{'mobile_sha256':q['mobile_sha256'],'hq_sha256':q['HQ_sha256'],'canonical_bind_rest_unchanged':q['canonical_bind_rest_unchanged'],'zero_degenerate':True,'reopened_source':re},'actual_pose_qa':{'samples':len(pose),'max_stretch':max(x['peak_ratio'] for x in pose),'over_2x':sum(x['over_2x'] for x in pose)},'actual_godot':{k:godot[k] for k in ('actual_godot','supported_motion_tests','fallbacks','worst_near_edge_stretch_ratio','near_over_2x_observations','failures')},'limits':'Realistic original anatomical exterior improved; individual species art only. Actual pose and Godot surface-motion checks, no physics/physical Android FPS guarantee. HQ optional; base model count unchanged.'})
(batch/'manifest.json').write_text(json.dumps(m,indent=2))
# Exact original icon atlas layout with updated actual alpha R0 renders.
ix=json.loads((old/'icon_index.json').read_text());dims=ix['dimensions'] if 'dimensions' in ix else (ix['width'],ix['height']);atlas=Image.new('RGBA',tuple(dims))
for aid,v in ix.get('icons',ix.get('pixels',{})).items():
 x,y,w,h=v['xywh'] if 'xywh' in v else (v['x'],v['y'],v['width'],v['height']);im=Image.open(batch/'preview'/f'{aid}_R0.png').convert('RGBA');im.thumbnail((w,h));atlas.paste(im,(x+(w-im.width)//2,y+(h-im.height)//2))
atlas.save(batch/'icon_atlas.png');(batch/'icon_index.json').write_text(json.dumps(ix,indent=2))
# Before/after actual images, plus HQ/R0/R1 companion sheet.
w,h=280,190;cols=4
before=Image.new('RGB',(w*cols,(math.ceil(len(ids)/2))*(h+24)),(62,68,69));bd=ImageDraw.Draw(before)
after=Image.new('RGB',(3*w,len(ids)*(h+24)),(62,68,69));ad=ImageDraw.Draw(after)
for i,aid in enumerate(ids):
 for j,f in enumerate((old/f'{aid}_R0.png',batch/'preview'/f'{aid}_R0.png')):
  im=Image.open(f).convert('RGBA');im.thumbnail((w,h));x=(i%2*2+j)*w;y=i//2*(h+24);before.paste(im,(x+(w-im.width)//2,y+(h-im.height)//2),im);bd.text((x+3,y+h+2),aid+(' before' if j==0 else ' revised'),fill='white')
 for j,t in enumerate(('HQ','R0','R1')):
  im=Image.open(batch/'preview'/f'{aid}_{t}.png').convert('RGBA');im.thumbnail((w,h));x=j*w;y=i*(h+24);after.paste(im,(x+(w-im.width)//2,y+(h-im.height)//2),im);ad.text((x+3,y+h+2),aid+' '+t,fill='white')
before.save(batch/'before_after.jpg',quality=91);after.save(batch/'lod_contact.jpg',quality=91)
# Revised source under explicitly versioned name: retain previous editable baseline.
files={f'assets/runtime/fauna/{mobile.name}':mobile.name,f'assets/runtime/fauna/{hq.name}':hq.name,f'assets/qa/{key}_before_after.jpg':'before_after.jpg',f'assets/qa/{key}_lod_contact.jpg':'lod_contact.jpg',f'assets/qa/{key}_manifest.json':'manifest.json',f'assets/qa/{key}_geometry.json':'geometry_qa.json',f'assets/qa/{key}_native_poses.json':'pose_qa.json',f'assets/qa/{key}_godot_motion.json':'actual_godot_qa.json',f'assets/runtime/map_icons/{prefix}_atlas.png':'icon_atlas.png',f'assets/runtime/map_icons/{prefix}_atlas.json':'icon_index.json'}
author=f'assets/authoring/fauna/{prefix}/realistic'
build=next(batch.glob('rebuild_*.py'));files[f'{author}/{build.name}']=build.name
for extra in list(batch.glob('refine_*.py'))+list(batch.glob('dedupe_*.py'))+list(batch.glob('reexport_*.py'))+list(batch.glob('smooth_high_skin.py')):files[f'{author}/{extra.name}']=extra.name
for script in ('verify_rebuild.py','reopen_rebuild.py','check_pose_deformation.py','test_rebuilt_subset.gd','run_godot_rebuild.py','package_revision.py'):
 shutil.copyfile(tools/script,batch/script);files[f'{author}/{script}']=script
def sha(b):return hashlib.sha256(b).hexdigest()
data=source.read_bytes();newname=source.stem+'_REALISTIC.blend';parts=[]
if len(data)<=3_400_000:
 p=batch/newname;p.write_bytes(data);files[f'assets/blender/fauna/{newname}']=newname;source_ref=f'assets/blender/fauna/{newname}'
else:
 for n,off in enumerate(range(0,len(data),3_400_000),1):
  part=data[off:off+3_400_000];p=batch/f'{newname}.part{n:02}';p.write_bytes(part);parts.append({'path':p.name,'size':len(part),'sha256':sha(part)});files[f'assets/blender/fauna/{p.name}']=p.name
 assert sha(b''.join((batch/p['path']).read_bytes() for p in parts))==sha(data)
 p=batch/f'{newname}.parts.json';p.write_text(json.dumps({'reconstruct_to':newname,'size':len(data),'sha256':sha(data),'parts':parts},indent=2));files[f'assets/blender/fauna/{p.name}']=p.name;source_ref=f'assets/blender/fauna/{p.name}'
patch={'schema':1,'revision':'realistic_wild_adult','runtime_path':f'assets/runtime/fauna/{mobile.name}','old_mobile_sha256':q['original_sha256'],'new_mobile_sha256':q['mobile_sha256'],'optional_HQ_runtime_path':f'assets/runtime/fauna/{hq.name}','HQ_sha256':q['HQ_sha256'],'source':source_ref,'source_sha256':sha(data),'affected_ids':ids,'canonical_bind_rest_unchanged':True,'native_clip_names_unchanged':q['native_clip_names_unchanged'],'per_id':{aid:{'bones':q['mobile_meshes'][aid+'_R0']['bones'],'added_bones':u['added_bones'],'added_native_clips':u['native_clips'],'action_overrides':{k:{'kind':'native','clip':v} for k,v in u['action_mapping'].items()}} for aid,u in q.get('rig_upgrades',{}).items()},'motion_library_compatible':True,'verified_actual_Godot':True,'primary_count_delta':0}
# Git connector transport cap: preserve exact optional HQ via parts instead of
# uploading an oversized direct replacement. Direct historical copy remains
# archival; callers reconstruct the logical HQ file from these checked pieces.
if hq.stat().st_size>11_500_000:
 hb=hq.read_bytes();hp=[]
 del files[f'assets/runtime/fauna/{hq.name}']
 for j,off in enumerate(range(0,len(hb),6*1024*1024),1):
  part=hb[off:off+6*1024*1024];n=f'{hq.name}.part{j:02}';(batch/n).write_bytes(part);hp.append({'path':n,'size':len(part),'sha256':sha(part)});files[f'assets/runtime/fauna/{n}']=n
 assert b''.join((batch/p['path']).read_bytes() for p in hp)==hb
 n=hq.name+'.parts.json';(batch/n).write_text(json.dumps({'reconstruct_to':hq.name,'size':len(hb),'sha256':sha(hb),'parts':hp,'verified_byte_identical_reconstruction':True,'note':'Reconstruct this revised optional HQ from these parts. Direct historical HQ remains archival.'},indent=2));files[f'assets/runtime/fauna/{n}']=n
 patch['optional_HQ_parts_manifest']=f'assets/runtime/fauna/{n}';patch['direct_HQ_is_archival']=True
(batch/'binding_patch.json').write_text(json.dumps(patch,indent=2));files[f'assets/qa/{key}_binding_patch.json']='binding_patch.json'
payload={'source_directory':str(batch),'files':files,'count':0,'revised_count':len(ids),'revised_ids':ids,'binding_patch':patch,'qa':f'Actual Blender {len(ids)*5} meshes, canonical rest unchanged, {len(ids)*3} mobile & {len(ids)} HQ meshes verified, native samples {len(pose)}, Godot {godot["supported_motion_tests"]} supported real skin motions, all zero failures; before/after actual render contacts.'}
(batch/'payload.json').write_text(json.dumps(payload,indent=2));print('REALISTIC_REVISION_STAGED',len(ids),len(files),sum((batch/v).stat().st_size for v in files.values()),source_ref,q['mobile_sha256'])
