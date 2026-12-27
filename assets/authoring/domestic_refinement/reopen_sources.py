"""Independently reopen exact authored Blender files and verify deformation / clip lineage.
Samples every action at five fractions, both mobile tiers, checks finite vertices,
edge deformation bounds, actual joint motion; no physics simulation claim.
"""
import bpy,json,sys,hashlib,numpy as np
from pathlib import Path
ROOT=Path(__file__).resolve().parent

def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def digest(data):return hashlib.sha256(json.dumps(data,sort_keys=True,separators=(',',':')).encode()).hexdigest()
def coords(mesh):
 p=np.empty(len(mesh.vertices)*3,np.float32);mesh.vertices.foreach_get('co',p);return p.reshape(-1,3)
def rig_hash(rig):return digest([(b.name,b.parent.name if b.parent else None,b.use_deform,[tuple(r) for r in b.matrix_local],tuple(b.head_local),tuple(b.tail_local)) for b in rig.data.bones])
def action_hash(rig):
 result={}
 for t in rig.animation_data.nla_tracks:
  assert len(t.strips)==1
  strip=t.strips[0];a=strip.action;curves=[]
  for fc in a.fcurves:
   curves.append([fc.data_path,fc.array_index,fc.group.name if fc.group else None,fc.extrapolation,[(tuple(k.co),tuple(k.handle_left),tuple(k.handle_right),k.handle_left_type,k.handle_right_type,k.interpolation) for k in fc.keyframe_points]])
  result[t.name]=digest([curves,strip.name,float(strip.frame_start),float(strip.frame_end),float(strip.action_frame_start),float(strip.action_frame_end)])
 return result

def weight_hash(o):return digest([[g.name for g in o.vertex_groups],[[[g.group,g.weight] for g in v.groups] for v in o.data.vertices],[tuple(p.vertices) for p in o.data.polygons]])
def eval_coords(ob):
 e=ob.evaluated_get(bpy.context.evaluated_depsgraph_get());mesh=e.to_mesh();c=coords(mesh);e.to_mesh_clear();return c

def verify(path):
 rec=json.loads((path/'authoring.json').read_text());aid=rec['id'];src=Path(rec['source']);assert sha(src)==rec['source_sha256'];bird='life_stage' in rec;tiers=['R0','R1','R2'] if bird else ['R0','R1'];old_info={}
 if not bird:
  original=Path(rec['original_runtime_path']).parent/(rec['name']+'_rigged.blend');assert sha(original)==rec['original_source_sha256'];bpy.ops.wm.open_mainfile(filepath=str(original));r=next(x for x in bpy.context.scene.objects if x.type=='ARMATURE');repairs={}
  for t in tiers:
   mesh=bpy.data.objects[aid+'_'+t].data;before=[len(mesh.vertices),len(mesh.edges),len(mesh.polygons)];fixed=mesh.validate(verbose=False,clean_customdata=False);after=[len(mesh.vertices),len(mesh.edges),len(mesh.polygons)];repairs[t]={'required':fixed,'before_counts':before,'after_counts':after};assert before[0]==after[0] and not mesh.validate(verbose=False,clean_customdata=False)
  old_info={'rig':rig_hash(r),'actions':action_hash(r),'weights':{t:weight_hash(bpy.data.objects[aid+'_'+t]) for t in tiers},'repairs':repairs}
 bpy.ops.wm.open_mainfile(filepath=str(src));rig=next(x for x in bpy.context.scene.objects if x.type=='ARMATURE');meshes={x.name for x in bpy.context.scene.objects if x.type=='MESH'};assert meshes=={aid+'_'+t for t in tiers};assert set(b.name for b in rig.data.bones)==set(rec['bones']);assert len(rig.animation_data.nla_tracks)==len(rec['clips']);ah=action_hash(rig);assert set(ah)==set(rec['clips'])
 if not bird:
  assert old_info['rig']==rig_hash(rig) and old_info['actions']==ah,(aid,'original rig/action changed')
  if not rec.get('new_mesh_from_original_sculpt'):assert old_info['weights']=={t:weight_hash(bpy.data.objects[aid+'_'+t]) for t in tiers},(aid,'original weights/topology changed')
 base={};images={}
 for t in tiers:
  o=bpy.data.objects[aid+'_'+t];assert o.parent==rig and any(m.type=='ARMATURE' and m.object==rig for m in o.modifiers)
  assert not o.data.validate(verbose=False,clean_customdata=False),(aid,t,'invalid mesh')
  v=coords(o.data);edges=np.array([tuple(e.vertices) for e in o.data.edges],dtype=np.int32);length=np.linalg.norm(v[edges[:,0]]-v[edges[:,1]],axis=1);valid=length>1.e-7
  assert valid.sum()>0 and np.isfinite(v).all();base[t]=(o,v,edges,length,valid)
  for m in o.data.materials:
   for n in m.node_tree.nodes:
    if n.type=='TEX_IMAGE' and n.image:assert n.image.packed_file;images[n.image.name]=hashlib.sha256(bytes(n.image.packed_file.data)).hexdigest()
 assert len(images)==(2 if bird else 4)
 clips={};scene=bpy.context.scene
 for tr in rig.animation_data.nla_tracks:tr.mute=True
 for tr in rig.animation_data.nla_tracks:
  tr.mute=False;strip=tr.strips[0];start=strip.frame_start;end=strip.frame_end;clip={};motion=0;minz=999.;baseline_pose=None
  maxs={t:[] for t in tiers};p95s={t:[] for t in tiers};shift={t:0. for t in tiers};baseline={}
  for f in [0.,.20,.34,.50,.72,1.]:
   scene.frame_set(int(start+(end-start)*f));bpy.context.view_layer.update();pose=np.array([[v for row in b.matrix for v in row] for b in rig.pose.bones]) # actual evaluated pose regardless of Euler/quaternion mode
   if baseline_pose is None:baseline_pose=pose
   else:motion=max(motion,int(np.count_nonzero(np.linalg.norm(pose-baseline_pose,axis=1)>1.e-5)))
   for tier,(o,v,edges,orig,valid) in base.items():
    # Evaluate every LOD even though source opens with only R0 visible.
    o.hide_set(False);c=eval_coords(o);assert np.isfinite(c).all() and c.shape==v.shape
    if tier not in baseline:baseline[tier]=c.copy()
    shift[tier]=max(shift[tier],float(np.linalg.norm(c-baseline[tier],axis=1).max()))
    length=np.linalg.norm(c[edges[:,0]]-c[edges[:,1]],axis=1);ratio=length[valid]/orig[valid];maxs[tier].append(float(ratio.max()));p95s[tier].append(float(np.quantile(ratio,.95)));minz=min(minz,float(c[:,2].min()))
  assert motion>0,(aid,tr.name,'empty actual pose')
  assert all(x>1.e-6 for x in shift.values()),(aid,tr.name,'no evaluated mesh motion',shift)
  # Do not silently accept a catastrophic skin tear; moderate flex from
  # original articulation and tiny low-LOD feather-edge ratios are reported.
  for t in tiers:
   assert max(p95s[t])<2.3,(aid,tr.name,t,'p95 excessive edge stretch',max(p95s[t]))
   assert max(maxs[t])<15.,(aid,tr.name,t,'catastrophic edge stretch',max(maxs[t]))
  clips[tr.name]={'moving_bones':motion,'max_edge_stretch':{t:max(q) for t,q in maxs.items()},'p95_edge_stretch':{t:max(q) for t,q in p95s.items()},'max_vertex_motion_m':shift,'minimum_mesh_z_m':minz}
  tr.mute=True
 result={'id':aid,'source_sha256':sha(src),'bone_hash':rig_hash(rig),'action_hashes':ah,'original_mammal_rest_action_exact':not bird,'original_mammal_rest_action_weights_exact':not bird and not rec.get('new_mesh_from_original_sculpt',False),'original_invalid_polygon_cleanup':old_info.get('repairs',{}),'packed_image_hashes':images,'lods':tiers,'action_pose_checks':clips,'status':'BLENDER_SOURCE_REOPEN_AND_POSE_PASS','limits':'Six sampled frames per clip, all mobile tiers. Orientation, finite deformation and edge ratios, not exhaustive contact/collision validation.'}
 (path/'source_qa.json').write_text(json.dumps(result,indent=2));print('REFINED_SOURCE_PASS',aid,len(tiers),len(clips),'worst_p95',max(max(x['p95_edge_stretch'].values()) for x in clips.values()),flush=True)
if __name__=='__main__':
 args=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
 dirs=[Path(p) for p in args] if args else [p.parent for p in ROOT.glob('bird_work/*/authoring.json')]+[p.parent for p in ROOT.glob('mammal_work/*/authoring.json') if p.parent.name!='pig']+[ROOT/'pig_rebuild/final'];fail=[]
 for p in dirs:
  try:verify(p)
  except Exception as e:print('REFINED_SOURCE_FAIL',p,repr(e),flush=True);fail.append(str(p))
 if fail:raise RuntimeError('Source QA failed: '+str(fail))
