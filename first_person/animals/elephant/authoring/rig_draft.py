"""Draft transfer only; do not publish/count before anatomical refinements and pose validation."""
import bpy,bmesh,json,sys,hashlib,numpy as np
from pathlib import Path
from mathutils import Vector
from mathutils.bvhtree import BVHTree
ROOT=Path(__file__).resolve().parent;S=ROOT/'source_original';O=ROOT/'working';O.mkdir(exist_ok=True)
assert hashlib.sha256(Path(bpy.data.filepath).read_bytes()).hexdigest()=='6b288efba3e261e2a984ce94a438694e49de213660f9be2cf01d23da0cd91313'
master=S/'African_Elephant_MASTER.blend';assert hashlib.sha256(master.read_bytes()).hexdigest()=='21330ed1f61ea1e30e13810f6b7127931ebd2360565e4fdad5b5b21dbb6e8243'
rig=bpy.data.objects['FAU-000001_RIG'];hq=bpy.data.objects['FAU-000001_HQ'];assert len(rig.data.bones)==21 and len(bpy.data.actions)==15
rig.data.pose_position='REST';bpy.context.view_layer.update();hq.data.calc_loop_triangles()
rig_names=[b.name for b in rig.data.bones];names={name:i for i,name in enumerate(rig_names)};G=len(names)
coords=np.array([tuple(v.co) for v in hq.data.vertices],np.float32);tris=np.array([tuple(t.vertices) for t in hq.data.loop_triangles],np.int32);BVH=BVHTree.FromPolygons(coords.tolist(),tris.tolist(),all_triangles=True)
Wold=np.zeros((len(coords),G),np.float32)
for v in hq.data.vertices:
 for g in v.groups:
  name=hq.vertex_groups[g.group].name
  if name in names:Wold[v.index,names[name]]=g.weight
assert np.all(Wold.sum(1)>.99);Wold/=Wold.sum(1,keepdims=True)
with bpy.data.libraries.load(str(master),link=False) as (fr,to):to.objects=['FAU-000001_MASTER']
o=to.objects[0];bpy.context.scene.collection.objects.link(o);m=o.data;N=len(m.vertices);P=np.empty(N*3,np.float32);m.vertices.foreach_get('co',P);P=P.reshape(-1,3)
W=np.zeros((N,G),np.float32);ds=[]
for i,p in enumerate(P):
 loc,_,ti,d=BVH.find_nearest(Vector(p));assert ti is not None;ds.append(d)
 a,b,c=tris[ti];A,B,C=coords[a],coords[b],coords[c];v0=B-A;v1=C-A;v2=np.asarray(loc)-A
 q00=v0@v0;q01=v0@v1;q11=v1@v1;q20=v2@v0;q21=v2@v1;den=q00*q11-q01*q01
 if abs(den)<1e-15:W[i]=Wold[a]
 else:
  y=(q11*q20-q01*q21)/den;z=(q00*q21-q01*q20)/den;bc=np.clip([1-y-z,y,z],0,1);bc/=max(bc.sum(),1e-8);W[i]=Wold[[a,b,c]].T@bc
E=np.empty(len(m.edges)*2,np.int32);m.edges.foreach_get('vertices',E);E=E.reshape(-1,2);ea,eb=E.T;degree=np.maximum(np.bincount(ea,minlength=N)+np.bincount(eb,minlength=N),1)
for i in range(3):
 avg=np.empty_like(W)
 for j in range(G):avg[:,j]=(np.bincount(ea,weights=W[eb,j],minlength=N)+np.bincount(eb,weights=W[ea,j],minlength=N))/degree
 W=.7*W+.3*avg
# Exact source connected-component semantics: rigid eyes/tusks, tip nostrils,
# tiny toenails, and terminal tail tuft; separate ear bindings blend toward root.
graph=[[] for _ in P]
for a,b in E:graph[a].append(b);graph[b].append(a)
seen=np.zeros(N,bool);components=[]
for i in range(N):
 if seen[i]:continue
 q=[i];seen[i]=True
 for a in q:
  for b in graph[a]:
   if not seen[b]:seen[b]=True;q.append(b)
 components.append(np.array(q,np.int32))
assert len(components)==22
for idx in components:
 p=P[idx];sz=len(idx);c=p.mean(0)
 if sz==102386:continue
 if sz==3002:
  a=np.clip((np.abs(p[:,0])-.45)/.70,0,1);a=a*a*(3-2*a);W[idx]=0;W[idx,names['head']]=1-a;W[idx,names['earL' if c[0]>0 else 'earR']]=a;continue
 if sz==728 or (sz==362 and c[1]<0):name='head'
 elif sz==362 and c[1]>0:name='tail1'
 elif sz==200:name='trunk4'
 elif sz==178:name=('front' if c[1]<0 else 'hind')+('L' if c[0]>0 else 'R')+'Lower'
 else:raise AssertionError((sz,c))
 W[idx]=0;W[idx,names[name]]=1
W/=np.maximum(W.sum(1,keepdims=True),1e-9);i4=np.argsort(W,axis=1)[:,-4:];w4=np.take_along_axis(W,i4,axis=1);w4/=np.maximum(w4.sum(1,keepdims=True),1e-9);q4=np.rint(w4*1000).astype(np.int32);q4[np.arange(N),np.argmax(w4,axis=1)]+=1000-q4.sum(1)
assert np.all(q4>=0) and np.all(q4.sum(1)==1000)
for g in list(o.vertex_groups):o.vertex_groups.remove(g)
for name in rig_names:o.vertex_groups.new(name=name)
for j in range(G):
 rows,slots=np.where(i4==j);vals=q4[rows,slots]
 for wt in np.unique(vals):
  if wt:o.vertex_groups[j].add(rows[vals==wt].tolist(),float(wt)/1000,'REPLACE')
for obj in list(bpy.context.scene.objects):
 if obj not in (rig,o):bpy.data.objects.remove(obj,do_unlink=True)
o.name='FAU-000001_FP_WEIGHTED_DRAFT';o.parent=rig;o.hide_render=False;o.hide_set(False);o.hide_viewport=False
arm=o.modifiers.new('Original elephant skeleton','ARMATURE');arm.object=rig;arm.use_deform_preserve_volume=True
bpy.context.view_layer.update()
m.calc_loop_triangles()
receipt=dict(status='weight transfer draft only; no visual upgrade or tested pose claim',vertices=N,triangles=len(m.loop_triangles),bones=len(rig.data.bones),actions=len(bpy.data.actions),components=len(components),weight_sum_min=float(w4.sum(1).min()),weight_sum_max=float(w4.sum(1).max()),max_weight_influences=4,nearest_distance_percentiles_m=np.percentile(ds,[0,50,90,95,99,100]).tolist())
(O/'weight_transfer_draft.json').write_text(json.dumps(receipt,indent=2)+'\n');bpy.ops.wm.save_as_mainfile(filepath=str(O/'FAU-000001_FP_WEIGHTED_DRAFT.blend'));print('DRAFT_WEIGHT_TRANSFER',json.dumps(receipt),flush=True)
