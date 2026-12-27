"""Per-canonical-ID patches for exact existing Blender-origin high adult assets.
Verified R0/HQ deformation repair; no geometry recolor or new primary count."""
import sys,json,struct,hashlib,shutil,math
from pathlib import Path
import numpy as np
from PIL import Image,ImageDraw
B=Path(sys.argv[1]).resolve();P=B/'godotqa';root=B.parent.parent
regs=json.load(open(P/'game/data/animal_animation_bindings.json'));ids=json.load(open(B/'spec.json'))['ids'];combined=json.load(open(B/'combined_rules.json'));qa=json.load(open(B/'actual_both2_qa.json'));oldqa=json.load(open(B/'actual_initial_both_qa.json'));srcqa={r['id']:r for r in json.load(open(B/'editable_source_qa.json'))};renderqa=json.load(open(B/'actual_pose_render_manifest.json'))
assert not qa['failures'] and not qa['near_over_2x_observations']
out=B/'payloads';out.mkdir(exist_ok=True)
def sha(b):return hashlib.sha256(b).hexdigest()
def verify(original,final,rules):
 a=original.read_bytes();b=final.read_bytes();assert len(a)==len(b)
 n=struct.unpack_from('<I',a,12)[0];assert a[:28+n]==b[:28+n];g=json.loads(a[20:20+n]);bl=struct.unpack_from('<I',a,20+n)[0];assert a[28+n+bl:]==b[28+n+bl:]
 a0=np.frombuffer(a[28+n:28+n+bl],np.uint8);b0=np.frombuffer(b[28+n:28+n+bl],np.uint8);diff=a0!=b0
 ids=set()
 for node in g['nodes']:
  if 'mesh' in node and 'skin' in node:
   for p in g['meshes'][node['mesh']]['primitives']:ids.update((p['attributes']['JOINTS_0'],p['attributes']['WEIGHTS_0']))
 for anim in g.get('animations',[]):
  if anim['name'] in rules:
   for ch in anim['channels']:
    if ch['target']['path'] in ('rotation','translation'):ids.add(anim['samplers'][ch['sampler']]['output'])
 allowed=np.zeros(bl,dtype=bool)
 for i in ids:
  z=g['accessors'][i];v=g['bufferViews'][z['bufferView']];comp={5126:4,5123:2,5121:1}[z['componentType']];dim={'VEC4':4,'VEC3':3}[z['type']];sz=comp*dim;stride=v.get('byteStride',sz);off=v.get('byteOffset',0)+z.get('byteOffset',0)
  for k in range(z['count']):allowed[off+k*stride:off+k*stride+sz]=True
 assert np.all(~diff|allowed)
 return {'exact_json_geometry_texture_bind_and_timing_bytes_unchanged':True,'changed_only_allowed_joint_weight_and_measured_clip_outputs':True,'old_sha256':sha(a),'new_sha256':sha(b),'changed_bytes':int(diff.sum()),'original_native_clips':[x['name'] for x in g['animations']]}
all_payload=[]
for idx,aid in enumerate(ids):
 e=regs['animals'][aid];name=Path(e['path']).name;stem=name.removesuffix('_mobile.glb');hqname=stem+'_HQ.glb';d=out/aid;d.mkdir(exist_ok=True)
 old=B/'original_mobile'/name;new=P/'animal_assets'/name;oldhq=B/'original_hq'/hqname;newhq=P/'animal_assets'/hqname
 rules=combined.get(aid,{})
 # Mobile changed only exact selected native animation outputs. The HQ source
 # was separately re-exported after geodesic skin refinement; prove unchanged
 # geometry/rig/texture separately, then prove calibration byte scope against
 # the measured pre-calibration GLB.
 mobile=verify(old,new,rules);hq=verify(B/'precal'/hqname,newhq,rules)
 checker=Path(__file__).resolve().parent.parent/'tools/verify_high.py';code=checker.read_text();ns={'np':np,'struct':struct,'hashlib':hashlib,'json':json};exec(code[code.index('def read('):code.index('g0,m0')],ns)
 g0,m0,*_=ns['info'](oldhq);g1,m1,*_=ns['info'](newhq)
 assert set(m0)==set(m1)
 for k in m0:
  assert m0[k]['geometry_sha256']==m1[k]['geometry_sha256'] and m0[k]['triangles']==m1[k]['triangles'] and m0[k]['bones']==m1[k]['bones'] and m0[k]['bind']==m1[k]['bind']
 og,ob,*_=ns['read'](oldhq);ng,nb,*_=ns['read'](newhq)
 def textures(g,b):
  out=[]
  for im in g['images']:
   v=g['bufferViews'][im['bufferView']];o=v.get('byteOffset',0);out.append(sha(b[o:o+v['byteLength']]))
  return sorted(out)
 assert textures(og,ob)==textures(ng,nb)
 hq['precalibration_sha256']=hq['old_sha256'];hq['old_sha256']=sha(oldhq.read_bytes())
 hq['prior_HQ_geometry_material_texture_bones_and_rest_unchanged']=True
 assert mobile['original_native_clips']==hq['original_native_clips']
 assert mobile['new_sha256']==srcqa[aid]['mobile_sha256'] and hq['new_sha256']==srcqa[aid]['hq_sha256']
 for f in (new,newhq):shutil.copyfile(f,d/f.name)
 oldrow=next(x for x in oldqa['mesh_skin_action_rows'] if x['id']==aid and x['tier']=='HQ');rows=[x for x in qa['mesh_skin_action_rows'] if x['id']==aid];assert len(rows)==2
 oldmax=max(x['peak_edge_ratio'] for x in oldrow['checks']);oldex=sum(x['over_2x_observations'] for x in oldrow['checks']);mx=max(x['peak_edge_ratio'] for r in rows for x in r['checks']);ex=sum(x['over_2x_observations'] for r in rows for x in r['checks']);assert not ex and mx<=2
 report={'id':aid,'revision':'existing original high adult skin repair','old_primary_count_delta':0,'before_original_HQ':{'max_edge_ratio':oldmax,'over_2x_observations':oldex,'actions':oldrow['checks']},'after_actual_R0_HQ':{'max_edge_ratio':mx,'over_2x_observations':ex,'actions':sum(len(r['checks']) for r in rows),'checks':rows},'native_clip_calibration_factors':rules,'geometry_mobile':mobile,'geometry_HQ':hq,'source_reopen':srcqa[aid],'actual_pose_renders':[r for r in renderqa if r['id']==aid],'limits':'Repairs skin motion and preserves original geometry/materials, not an additional primary or new master sculpt. Original high-quality Blender master source remains in repository. Revised runtime-source editable Blender contains one canonical rig and actual HQ/mobile/district geometry. Physical Android performance not measured.'}
 (d/'skin_repair_qa.json').write_text(json.dumps(report,indent=2))
 W=960;H=460;img=Image.new('RGB',(W,H),(62,68,69));dr=ImageDraw.Draw(img)
 for j,stage in enumerate(('before','after')):
  im=Image.open(B/'pose_previews'/f'{aid}_{stage}.png').convert('RGBA');im.thumbnail((475,410));img.paste(im,(j*480+(480-im.width)//2,(410-im.height)//2),im)
  dr.text((j*480+8,418),aid+' '+('original existing posed GLB' if stage=='before' else 'repaired actual posed GLB'),fill='white')
  dr.text((j*480+8,435),(f'original max strain {oldmax:.3f}, >2x obs {oldex}' if stage=='before' else f'final R0/HQ max {mx:.3f}, >2x obs 0'),fill='white')
 img.save(d/'actual_pose_comparison.jpg',quality=90)
 files={f'assets/runtime/fauna/{name}':name,f'assets/runtime/fauna/{hqname}':hqname,f'assets/qa/{stem.lower()}_skin_repair.json':'skin_repair_qa.json',f'assets/qa/{stem.lower()}_skin_repair_pose.jpg':'actual_pose_comparison.jpg'}
 source=B/'editable'/srcqa[aid]['source'];data=source.read_bytes();assert sha(data)==srcqa[aid]['source_sha256']
 parts=[];fname=source.name
 if len(data)<=3_400_000:
  shutil.copyfile(source,d/fname);files[f'assets/blender/fauna/{fname}']=fname;source_ref=f'assets/blender/fauna/{fname}'
 else:
  for i,off in enumerate(range(0,len(data),3_400_000),1):
   chunk=data[off:off+3_400_000];pn=f'{fname}.part{i:02}';(d/pn).write_bytes(chunk);parts.append({'path':pn,'size':len(chunk),'sha256':sha(chunk)});files[f'assets/blender/fauna/{pn}']=pn
  assert sha(b''.join((d/x['path']).read_bytes() for x in parts))==sha(data)
  pn=f'{fname}.parts.json';(d/pn).write_text(json.dumps({'reconstruct_to':fname,'size':len(data),'sha256':sha(data),'parts':parts,'notes':'Editable runtime-source; authored original master remains unchanged.'},indent=2));files[f'assets/blender/fauna/{pn}']=pn;source_ref=f'assets/blender/fauna/{pn}'
 patch={'schema':1,'revision':'realistic_wild_adult_skin_repair','runtime_path':f'assets/runtime/fauna/{name}','old_mobile_sha256':mobile['old_sha256'],'new_mobile_sha256':mobile['new_sha256'],'optional_HQ_runtime_path':f'assets/runtime/fauna/{hqname}','HQ_sha256':hq['new_sha256'],'source':source_ref,'source_sha256':sha(data),'affected_ids':[aid],'canonical_bind_rest_unchanged':True,'native_clip_names_unchanged':True,'per_id':{},'motion_library_compatible':True,'verified_actual_Godot':True,'primary_count_delta':0}
 (d/'binding_patch.json').write_text(json.dumps(patch,indent=2));files[f'assets/qa/{stem.lower()}_skin_repair_binding_patch.json']='binding_patch.json'
 if idx==0:
  # Shared exact authoring/verification tools and full batch comparison once.
  for fn in ('calibrate_glb_animations.py','reopen_repaired_sources.py','render_actual_poses.py','package_skin_repairs.py','combined_rules.json','actual_both2_qa.json','calibration_manifest.json','calibration_round2_manifest.jsonl'):
   shutil.copyfile(B/fn,d/fn);files[f'assets/authoring/fauna/overnight_final_motion_repair/{fn}']=fn
 payload={'source_directory':str(d),'files':files,'count':0,'revised_count':1,'revised_ids':[aid],'binding_patch':patch,'qa':f'Existing original HQ {oldmax:.3f} max strain/ {oldex} excessive observations; repaired actual R0 and HQ {mx:.3f} max, 0 excess, {sum(len(r["checks"]) for r in rows)} supported skin-motion tests zero failures. Original geometry/rest/materials preserved. Reopened actual editable runtime source.'}
 (d/'payload.json').write_text(json.dumps(payload,indent=2));all_payload.append({'id':aid,'payload':str(d/'payload.json'),'bytes':sum((d/f).stat().st_size for f in files.values())})
(B/'payload_index.json').write_text(json.dumps({'count_delta':0,'revised_count':len(all_payload),'supported_tests':qa['supported_motion_tests'],'fallbacks':qa['fallbacks'],'max_stretch':qa['worst_near_edge_stretch_ratio'],'payloads':all_payload},indent=2))
print('EXISTING_HIGH_SKIN_REPAIR_STAGED',len(all_payload),sum(x['bytes'] for x in all_payload))
