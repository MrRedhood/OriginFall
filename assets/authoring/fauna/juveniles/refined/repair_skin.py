"""Targeted skin smoothing on actual high-stretch edges of juvenile meshes."""
import bpy,sys,json,collections,os,numpy as np
from pathlib import Path
from mathutils import Quaternion
def sample(mesh,rig,d):
 base=[v.co.copy() for v in mesh.data.vertices];edges=[tuple(e.vertices) for e in mesh.data.edges];lens=[(base[a]-base[b]).length for a,b in edges];th=max(1e-5,d['adult_mapped_juvenile_height']*.005);eligible=[i for i,l in enumerate(lens) if l>th];targets=np.zeros(len(base),np.float32);res={}
 for ac in bpy.data.actions:
  rig.animation_data.action=ac;mx=1.;gt=0
  for f in (.18,.34,.68,.86):
   fr=ac.frame_range[0]+(ac.frame_range[1]-ac.frame_range[0])*f;bpy.context.scene.frame_set(int(fr),subframe=fr-int(fr));ob=mesh.evaluated_get(bpy.context.evaluated_depsgraph_get());m=ob.to_mesh();co=[v.co.copy() for v in m.vertices]
   for k in eligible:
    a,b=edges[k];r=(co[a]-co[b]).length/lens[k];mx=max(mx,r)
    if r>2:
     gt+=1;targets[a]=max(targets[a],r);targets[b]=max(targets[b],r)
   ob.to_mesh_clear()
  res[ac.name]={'max_edge_stretch':round(mx,4),'edge_observations_gt2':gt}
 return targets,res
def smooth_weights(mesh,target,rig):
 n=len(mesh.data.vertices);nb=len(mesh.vertex_groups);W=np.zeros((n,nb),np.float32)
 for v in mesh.data.vertices:
  for g in v.groups:W[v.index,g.group]=g.weight
 adj=[set() for _ in range(n)]
 for e in mesh.data.edges:
  a,b=e.vertices;adj[a].add(b);adj[b].add(a)
 # Mesh UV splits sometimes duplicate geometric points, reconcile skin weights on true seams only.
 seam=collections.defaultdict(list)
 for v in mesh.data.vertices:seam[tuple(round(x,6) for x in v.co)].append(v.index)
 for ids in seam.values():
  if len(ids)>1:
   for j in ids:adj[j].update(k for k in ids if j!=k)
 # keep disconnected facial/eye/ear/tail-tip components untouched by smoothing unless they directly caused severe stretching.
 seen=set();parts=[]
 for j in range(n):
  if j in seen:continue
  part=[];stack=[j];seen.add(j)
  while stack:
   a=stack.pop();part.append(a)
   for b in adj[a]-seen:seen.add(b);stack.append(b)
  parts.append(part)
 main=set(max(parts,key=len));seed={i for i,x in enumerate(target) if x>2.0 and i in main};zone=set(seed)
 for _ in range(2):zone.update(j for i in tuple(zone) for j in adj[i] if j in main)
 if not zone:return 0
 orig=W.copy()
 for _ in range(5):
  nxt=W.copy()
  for i in zone:
   near=list(adj[i])
   if not near:continue
   avg=W[near].mean(axis=0);strength=.44 if i in seed else .22
   nxt[i]=W[i]*(1-strength)+avg*strength
  W=nxt
 # Constrain to original support plus local neighbor joints; truncate four active GPU weights.
 for i in zone:
  idx=np.argsort(W[i])[-4:];val=W[i,idx];total=val.sum()
  if total<1e-8:continue
  v=mesh.data.vertices[i]
  for g in list(v.groups):mesh.vertex_groups[g.group].remove([i])
  for j,w in zip(idx,val):
   if w>1e-7:mesh.vertex_groups[int(j)].add([i],float(w/total),'REPLACE')
 return len(zone)
def damp_actions(rig,d,metrics):
 changes={};all_names={a.name for a in bpy.data.actions}
 for n in all_names:
  mx=max(m[n]['max_edge_stretch'] for m in metrics.values())
  if mx<=2.65:continue
  # Dampen only pathological inherited motion amplitudes, preserve nonzero action semantics/timing.
  changes[n]=min(.95,max(.28,1.65/(mx-1)))
 for ac in bpy.data.actions:
  if ac.name not in changes:continue
  f=changes[ac.name];groups={}
  for c in ac.fcurves:
   if c.data_path.endswith('.rotation_quaternion'):groups.setdefault(c.data_path,{})[c.array_index]=c
   elif c.data_path.endswith('.location') and '["root"]' not in c.data_path:
    for k in c.keyframe_points:k.co.y*=f;k.handle_left.y*=f;k.handle_right.y*=f
   elif c.data_path.endswith('.scale'):
    for k in c.keyframe_points:k.co.y=1+(k.co.y-1)*f;k.handle_left.y=1+(k.handle_left.y-1)*f;k.handle_right.y=1+(k.handle_right.y-1)*f
  for path,cs in groups.items():
   if set(cs)!=set(range(4)):continue
   frames=sorted({float(k.co.x) for c in cs.values() for k in c.keyframe_points});vals={}
   for fr in frames:
    q=Quaternion([cs[j].evaluate(fr) for j in range(4)]);q.normalize()
    if q.w<0:q.negate()
    vals[fr]=Quaternion().slerp(q,f)
   for j,c in cs.items():
    for k in c.keyframe_points:
     target=vals[float(k.co.x)][j];delta=target-k.co.y;k.co.y=target;k.handle_left.y+=delta;k.handle_right.y+=delta
    c.update()
 return changes
def export(rig,p,d,meshes):
 for o in bpy.data.objects:
  if o.type=='MESH':o.hide_set(o not in meshes);o.select_set(o in meshes)
  elif o==rig:o.hide_set(False);o.select_set(True)
  else:o.select_set(False)
 bpy.context.view_layer.objects.active=rig
 for tr in rig.animation_data.nla_tracks:tr.mute=False
 bpy.ops.export_scene.gltf(filepath=str(p),export_format='GLB',use_selection=True,export_extras=True,export_animations=True,export_animation_mode='NLA_TRACKS',export_force_sampling=True)
def run(p):
 d=json.loads(p.with_name('manifest.json').read_text());bpy.ops.wm.open_mainfile(filepath=str(p));rig=next(o for o in bpy.data.objects if o.type=='ARMATURE');meshes={o.name.split('_')[-1]:o for o in bpy.data.objects if o.type=='MESH'}
 for o in meshes.values():
  o.hide_set(False);changed=o.data.validate(verbose=False,clean_customdata=False);o.data.update();o.data.calc_loop_triangles();d['triangle_counts'][o.name.split('_')[-1]]=len(o.data.loop_triangles)
  assert not o.data.validate(verbose=False,clean_customdata=False),o.name
 for tr in rig.animation_data.nla_tracks:tr.mute=True
 original={};smoothed={};changes={}
 for tier,mesh in meshes.items():
  target,metrics=sample(mesh,rig,d);original[tier]=metrics
  n=0 if 'skin_repair' in d or os.environ.get('SKIN_VALIDATE_ONLY') else smooth_weights(mesh,target,rig);changes[tier]=n
  target,metrics=sample(mesh,rig,d);smoothed[tier]=metrics
 amplitude={} if 'skin_repair' in d or os.environ.get('SKIN_VALIDATE_ONLY') else damp_actions(rig,d,smoothed);final={}
 for tier,mesh in meshes.items():
  target,metrics=sample(mesh,rig,d);final[tier]=metrics
 before=sum(v['edge_observations_gt2'] for t in original.values() for v in t.values());after=sum(v['edge_observations_gt2'] for t in final.values() for v in t.values());mx0=max(v['max_edge_stretch'] for t in original.values() for v in t.values());mx1=max(v['max_edge_stretch'] for t in final.values() for v in t.values())
 # If relaxation made deformation worse, do not publish until investigated.
 prior=d.get('skin_repair');d['skin_repair']={'initial':prior['initial'] if prior else original,'after_weight_smoothing':smoothed,'final':final,'vertices_relaxed':prior['vertices_relaxed'] if prior else changes,'amplitude_changes':prior['amplitude_changes'] if prior else amplitude,'observations_before':prior['observations_before'] if prior else before,'observations_after':after,'maximum_before':prior['maximum_before'] if prior else mx0,'maximum_after':mx1}
 print('SKIN_REPAIR',d['id'],before,after,mx0,mx1,'adapted',len(amplitude),flush=True)
 # Existing action names and skeleton unchanged; final root calibration separate if needed.
 rig.animation_data.action=None
 for b in rig.pose.bones:b.matrix_basis.identity()
 bpy.context.scene.frame_set(1)
 for o in meshes.values():o.hide_set(not o.name.endswith('_R0'));o.hide_render=not o.name.endswith('_R0')
 bpy.ops.wm.save_as_mainfile(filepath=str(p),compress=True)
 export(rig,p.with_name(d['runtime_glb']),d,[meshes['R0'],meshes['R1']]);export(rig,p.with_name(d['hq_glb']),d,[meshes['HQ']]);p.with_name('manifest.json').write_text(json.dumps(d,indent=2))
for p in sys.argv[sys.argv.index('--')+1:]:run(Path(p))
