"""Actual posed runtime geometry check for long palmate antler intersections with trunk (not root seating)."""
import bpy,sys,json
from pathlib import Path
from mathutils.bvhtree import BVHTree
scene=bpy.context.scene;mesh=bpy.data.objects['FAU-000027_R0'];rig=bpy.data.objects['FAU-000027_RIG'];mesh.hide_set(False)
for tr in rig.animation_data.nla_tracks:tr.mute=True
verts=mesh.data.vertices;N=len(verts);parent=list(range(N))
def find(i):
 while parent[i]!=i:parent[i]=parent[parent[i]];i=parent[i]
 return i
def union(a,b):
 a=find(a);b=find(b)
 if a!=b:parent[b]=a
for e in mesh.data.edges:union(*e.vertices)
comps={}
for v in verts:comps.setdefault(find(v.index),[]).append(v.index)
horn_ids=set();body_ids=set(max(comps.values(),key=len))
for ids in comps.values():
 zz=[verts[i].co.z/.94 for i in ids]
 if min(zz)>2.13 and max(zz)>2.65 and len(ids)>10:horn_ids.update(ids)
assert len(horn_ids)>25 and len(body_ids)>100,(len(horn_ids),len(body_ids))
hornfaces=[];trunkfaces=[]
mesh.data.calc_loop_triangles()
for t in mesh.data.loop_triangles:
 ix=list(t.vertices)
 if all(i in horn_ids for i in ix) and min(verts[i].co.z/.94 for i in ix)>2.32:hornfaces.append(ix)
 elif all(i in body_ids for i in ix) and min(verts[i].co.y/.94 for i in ix)>-1.20 and min(verts[i].co.z/.94 for i in ix)>1.15:trunkfaces.append(ix)
assert hornfaces and trunkfaces
records=[]
for action in bpy.data.actions:
 rig.animation_data.action=action;start,end=map(int,action.frame_range)
 for f in sorted(set([start,start+(end-start)//4,start+(end-start)//2,start+3*(end-start)//4,end])):
  scene.frame_set(f);bpy.context.view_layer.update();ev=mesh.evaluated_get(bpy.context.evaluated_depsgraph_get());m=ev.to_mesh()
  p=[v.co.copy() for v in m.vertices];horn_floor=min((ev.matrix_world@p[i]).z for i in horn_ids);full_floor=min((ev.matrix_world@q).z for q in p);h=BVHTree.FromPolygons(p,hornfaces,all_triangles=True,epsilon=0);b=BVHTree.FromPolygons(p,trunkfaces,all_triangles=True,epsilon=0)
  overlaps=h.overlap(b);records.append({'clip':action.name,'frame':f,'horn_trunk_triangle_overlaps':len(overlaps),'horn_floor_min_m':horn_floor,'full_mesh_floor_min_m':full_floor});ev.to_mesh_clear()
out={'horn_vertices':len(horn_ids),'horn_triangles':len(hornfaces),'trunk_triangles':len(trunkfaces),'sample_count':len(records),'total_overlapping_triangle_pairs':sum(x['horn_trunk_triangle_overlaps'] for x in records),'samples':records,'horn_floor_min_m':min(x['horn_floor_min_m'] for x in records),'full_mesh_floor_min_m':min(x['full_mesh_floor_min_m'] for x in records),'scope':'R0 actual triangle overlap check, two independent horn components versus torso excluding normal horn seating, sampled clips; not continuous collision simulation.'}
Path(sys.argv[sys.argv.index('--')+1]).write_text(json.dumps(out,indent=2));print(out['sample_count'],out['total_overlapping_triangle_pairs'],flush=True)
