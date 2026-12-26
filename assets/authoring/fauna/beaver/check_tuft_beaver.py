"""Actual R0 orange upper incisor pair attachment and rigid skull weighting over sampled clips."""
import bpy,sys,json
from pathlib import Path
from mathutils.bvhtree import BVHTree
scene=bpy.context.scene;mesh=bpy.data.objects['FAU-000033_R0'];rig=bpy.data.objects['FAU-000033_RIG'];mesh.hide_set(False)
for tr in rig.animation_data.nla_tracks:tr.mute=True
verts=mesh.data.vertices;S=.35;parent=list(range(len(verts)))
def find(i):
 while parent[i]!=i:parent[i]=parent[parent[i]];i=parent[i]
 return i
for e in mesh.data.edges:
 a,b=map(find,e.vertices)
 if a!=b:parent[b]=a
comps={}
for v in verts:comps.setdefault(find(v.index),[]).append(v.index)
body=set(max(comps.values(),key=len));mesh.data.calc_loop_triangles();roots={};counts={};jaw=[]
for t in mesh.data.loop_triangles:
 if all(i in body for i in t.vertices):
  q=[verts[i].co/S for i in t.vertices]
  if max(v.y for v in q)<-1.15 and min(v.z for v in q)>.43 and max(v.z for v in q)<.67:jaw.append(list(t.vertices))
assert jaw
head=mesh.vertex_groups['head'].index
for side,s in [('L',1),('R',-1)]:
 ids=[]
 for c in comps.values():
  if c[0] in body:continue
  p=[verts[i].co/S for i in c]
  if len(c)>=4 and max(v.y for v in p)<-1.27 and .40<min(v.z for v in p)<.52 and max(v.z for v in p)<.61 and s*sum(v.x for v in p)/len(p)>.015:ids+=c
 assert len(ids)>=4,(side,len(ids))
 assert all(next((g.weight for g in verts[i].groups if g.group==head),0)>.94 for i in ids)
 counts[side]=len(ids);zmax=max(verts[i].co.z for i in ids);roots[side]=[i for i in ids if verts[i].co.z>zmax-.018]
records=[]
for action in bpy.data.actions:
 rig.animation_data.action=action;start,end=map(int,action.frame_range)
 for f in sorted(set([start,start+(end-start)//4,start+(end-start)//2,start+3*(end-start)//4,end])):
  scene.frame_set(f);bpy.context.view_layer.update();ev=mesh.evaluated_get(bpy.context.evaluated_depsgraph_get());m=ev.to_mesh();p=[v.co.copy() for v in m.vertices];b=BVHTree.FromPolygons(p,jaw,all_triangles=True,epsilon=0)
  distances={s:min(b.find_nearest(p[i])[3] for i in roots[s]) for s in ('L','R')};records.append({'clip':action.name,'frame':f,'root_nearest_muzzle_m':distances});ev.to_mesh_clear()
out={'incisor_vertex_counts':counts,'sample_count':len(records),'worst_root_nearest_muzzle_m':max(max(x['root_nearest_muzzle_m'].values()) for x in records),'samples':records,'scope':'Both actual R0 separate upper incisors rigidly skull weighted, nearest root-to-muzzle proximity sampled, not continuous tooth physics.'}
Path(sys.argv[sys.argv.index('--')+1]).write_text(json.dumps(out,indent=2));print({k:v for k,v in out.items() if k!='samples'},flush=True)
