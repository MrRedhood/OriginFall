"""Actual runtime flexible paddle tail root attachment, distal tail clearance, and floor checks."""
import bpy,sys,json
from pathlib import Path
from mathutils.bvhtree import BVHTree
scene=bpy.context.scene;mesh=bpy.data.objects['FAU-000036_R0'];rig=bpy.data.objects['FAU-000036_RIG'];mesh.hide_set(False)
for tr in rig.animation_data.nla_tracks:tr.mute=True
verts=mesh.data.vertices;S=.90;parent=list(range(len(verts)))
def find(i):
 while parent[i]!=i:parent[i]=parent[parent[i]];i=parent[i]
 return i
for e in mesh.data.edges:
 a,b=map(find,e.vertices)
 if a!=b:parent[b]=a
comps={}
for v in verts:comps.setdefault(find(v.index),[]).append(v.index)
body=set(max(comps.values(),key=len));tailids=[]
for c in comps.values():
 if c[0] in body:continue
 y=[verts[i].co.y/S for i in c]
 if max(y)>1.70 and min(y)>.75:tailids+=c
assert len(tailids)>25,(len(tailids),[len(c) for c in comps.values()])
allowed={mesh.vertex_groups[k].index for k in ['pelvis','tail0','tail1','tail2','tail3','tail4']}
for i in tailids:assert sum(g.weight for g in verts[i].groups if g.group in allowed)>.98
mesh.data.calc_loop_triangles();tail=[];trunk=[];rump=[];proximal=[]
for t in mesh.data.loop_triangles:
 ix=list(t.vertices)
 if all(i in tailids for i in ix):
  if min(verts[i].co.y/S for i in ix)>1.08:tail.append(ix)
  if max(verts[i].co.y/S for i in ix)<1.19:proximal.append(ix)
 elif all(i in body for i in ix):
  if max(verts[i].co.y/S for i in ix)<.80:trunk.append(ix)
  if min(verts[i].co.y/S for i in ix)>.65:rump.append(ix)
assert tail and trunk and rump and proximal
ymin=min(verts[i].co.y for i in tailids);root=[i for i in tailids if verts[i].co.y<ymin+.065];records=[]
for action in bpy.data.actions:
 rig.animation_data.action=action;start,end=map(int,action.frame_range)
 for f in sorted(set([start,start+(end-start)//4,start+(end-start)//2,start+3*(end-start)//4,end])):
  scene.frame_set(f);bpy.context.view_layer.update();ev=mesh.evaluated_get(bpy.context.evaluated_depsgraph_get());m=ev.to_mesh();p=[v.co.copy() for v in m.vertices]
  t=BVHTree.FromPolygons(p,tail,all_triangles=True,epsilon=0);b=BVHTree.FromPolygons(p,trunk,all_triangles=True,epsilon=0);r=BVHTree.FromPolygons(p,rump,all_triangles=True,epsilon=0)
  ov=t.overlap(b);dist=min(r.find_nearest(p[i])[3] for i in root);rootpairs=BVHTree.FromPolygons(p,proximal,all_triangles=True,epsilon=0).overlap(r)
  records.append({'clip':action.name,'frame':f,'tail_trunk_triangle_overlaps':len(ov),'tail_root_nearest_rump_surface_m':dist,'proximal_tail_rump_attachment_pairs':len(rootpairs),'tail_floor_min_m':min((ev.matrix_world@p[i]).z for i in tailids),'full_mesh_floor_min_m':min((ev.matrix_world@q).z for q in p)});ev.to_mesh_clear()
out={'tail_vertices':len(tailids),'tail_triangles':len(tail),'trunk_triangles':len(trunk),'sample_count':len(records),'total_overlapping_triangle_pairs':sum(v['tail_trunk_triangle_overlaps'] for v in records),'worst_tail_root_nearest_rump_m':max(v['tail_root_nearest_rump_surface_m'] for v in records),'tail_floor_min_m':min(v['tail_floor_min_m'] for v in records),'full_mesh_floor_min_m':min(v['full_mesh_floor_min_m'] for v in records),'minimum_proximal_tail_rump_attachment_pairs':min(v['proximal_tail_rump_attachment_pairs'] for v in records),'samples':records,'scope':'Actual separately skinned laterally compressed armored tail beyond normal attached root versus trunk; attachment proximity and floor sampled; no continuous collision simulation.'}
Path(sys.argv[sys.argv.index('--')+1]).write_text(json.dumps(out,indent=2));print({k:v for k,v in out.items() if k!='samples'},flush=True)

