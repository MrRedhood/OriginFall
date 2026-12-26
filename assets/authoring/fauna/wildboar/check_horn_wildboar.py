"""Actual R0 sampled tusk root/rigid skin, exposed tusk and tail clearance (no gameplay)."""
import bpy,sys,json
from pathlib import Path
from mathutils.bvhtree import BVHTree
scene=bpy.context.scene;mesh=bpy.data.objects['FAU-000029_R0'];rig=bpy.data.objects['FAU-000029_RIG'];mesh.hide_set(False)
for tr in rig.animation_data.nla_tracks:tr.mute=True
verts=mesh.data.vertices;N=len(verts);parent=list(range(N));S=.55
def find(i):
 while parent[i]!=i:parent[i]=parent[parent[i]];i=parent[i]
 return i
def union(a,b):
 a=find(a);b=find(b)
 if a!=b:parent[b]=a
for e in mesh.data.edges:union(*e.vertices)
comps={}
for v in verts:comps.setdefault(find(v.index),[]).append(v.index)
body_ids=set(max(comps.values(),key=len));tuskcomps=[]
for ids in comps.values():
 if set(ids)==body_ids:continue
 p=[verts[i].co/S for i in ids]
 if len(ids)>=4 and min(v.y for v in p)<-1.43 and max(v.y for v in p)<-1.40 and .65<min(v.z for v in p)<.86 and max(abs(v.x) for v in p)>.16 and max(v.z for v in p)>.78:
  tuskcomps.append(set(ids))
assert len(tuskcomps)>=2,(len(tuskcomps),[(len(ids),[tuple(verts[i].co/S) for i in ids[:2]]) for ids in comps.values()])
tusk_ids=set().union(*tuskcomps);head_index=mesh.vertex_groups['head'].index
assert all(next((g.weight for g in verts[i].groups if g.group==head_index),0)>.94 for i in tusk_ids)
tuskfaces=[];bodyfaces=[];tailfaces=[];tailbody=[];jawfaces=[]
roots=[min(ids,key=lambda i:abs(verts[i].co.x)) for ids in tuskcomps];tail_ids={i for i in body_ids if verts[i].co.y/S>1.15 and .59<verts[i].co.z/S<1.02}
mesh.data.calc_loop_triangles()
for t in mesh.data.loop_triangles:
 ix=list(t.vertices);p=[verts[i].co/S for i in ix]
 if all(i in tusk_ids for i in ix) and min(abs(v.x) for v in p)>.19:tuskfaces.append(ix)
 if all(i in body_ids for i in ix):
  if min(v.y for v in p)>-1.28:bodyfaces.append(ix)
  if max(v.y for v in p)<-1.36 and min(v.z for v in p)>.63 and max(v.z for v in p)<1.02:jawfaces.append(ix)
  if all(i in tail_ids for i in ix):tailfaces.append(ix)
  elif max(v.y for v in p)<1.08:tailbody.append(ix)
assert tuskfaces and bodyfaces and tailfaces and tailbody and jawfaces,(len(tuskfaces),len(bodyfaces),len(tailfaces),len(tailbody),len(jawfaces))
records=[]
for action in bpy.data.actions:
 rig.animation_data.action=action;start,end=map(int,action.frame_range)
 for f in sorted(set([start,start+(end-start)//4,start+(end-start)//2,start+3*(end-start)//4,end])):
  scene.frame_set(f);bpy.context.view_layer.update();ev=mesh.evaluated_get(bpy.context.evaluated_depsgraph_get());m=ev.to_mesh()
  p=[v.co.copy() for v in m.vertices];tuskfloor=min((ev.matrix_world@p[i]).z for i in tusk_ids);tailfloor=min((ev.matrix_world@p[i]).z for i in tail_ids);fullfloor=min((ev.matrix_world@q).z for q in p)
  tree=lambda f:BVHTree.FromPolygons(p,f,all_triangles=True,epsilon=0)
  tuskover=tree(tuskfaces).overlap(tree(bodyfaces));tailover=tree(tailfaces).overlap(tree(tailbody));jaw=tree(jawfaces)
  dist=max(jaw.find_nearest(p[i])[3] for i in roots)
  records.append({'clip':action.name,'frame':f,'tusk_trunk_triangle_overlaps':len(tuskover),'tail_body_triangle_overlaps':len(tailover),'tusk_root_max_nearest_jaw_m':dist,'tusk_floor_min_m':tuskfloor,'tail_floor_min_m':tailfloor,'full_mesh_floor_min_m':fullfloor});ev.to_mesh_clear()
out={'tusk_components':len(tuskcomps),'tusk_vertices':len(tusk_ids),'tusk_triangles':len(tuskfaces),'body_triangles':len(bodyfaces),'tail_vertices':len(tail_ids),'tail_triangles':len(tailfaces),'sample_count':len(records),'total_tusk_overlapping_triangle_pairs':sum(x['tusk_trunk_triangle_overlaps'] for x in records),'total_tail_overlapping_triangle_pairs':sum(x['tail_body_triangle_overlaps'] for x in records),'worst_tusk_root_nearest_jaw_m':max(x['tusk_root_max_nearest_jaw_m'] for x in records),'tusk_floor_min_m':min(x['tusk_floor_min_m'] for x in records),'tail_floor_min_m':min(x['tail_floor_min_m'] for x in records),'full_mesh_floor_min_m':min(x['full_mesh_floor_min_m'] for x in records),'samples':records,'scope':'Actual R0 exposed tusk beyond normal seated base versus trunk, tail beyond attached base versus body. Tusk root closest distance to jaw surface including embedded root; sampled only, not continuous collision simulation.'}
Path(sys.argv[sys.argv.index('--')+1]).write_text(json.dumps(out,indent=2));print({k:v for k,v in out.items() if k!='samples'},flush=True)
