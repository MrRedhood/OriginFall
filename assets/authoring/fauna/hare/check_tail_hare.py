"""Sample actual short hare raised hare tail clearance versus non-root body and floor in all exported motions."""
import bpy,sys,json
from pathlib import Path
from mathutils.bvhtree import BVHTree
scene=bpy.context.scene;mesh=bpy.data.objects['FAU-000032_R0'];rig=bpy.data.objects['FAU-000032_RIG'];mesh.hide_set(False)
for tr in rig.animation_data.nla_tracks:tr.mute=True
verts=mesh.data.vertices;mesh.data.calc_loop_triangles();tail=[];body=[]
for t in mesh.data.loop_triangles:
 ix=list(t.vertices)
 if min(verts[i].co.y/.29 for i in ix)>.98:tail.append(ix)
 elif max(verts[i].co.y/.29 for i in ix)<.84:body.append(ix)
assert len(tail)>5 and len(body)>300,(len(tail),len(body))
tail_ids=set(i for f in tail for i in f);records=[]
for action in bpy.data.actions:
 rig.animation_data.action=action;start,end=map(int,action.frame_range)
 for f in sorted(set([start,start+(end-start)//4,start+(end-start)//2,start+3*(end-start)//4,end])):
  scene.frame_set(f);bpy.context.view_layer.update();ev=mesh.evaluated_get(bpy.context.evaluated_depsgraph_get());m=ev.to_mesh()
  p=[v.co.copy() for v in m.vertices]
  t=BVHTree.FromPolygons(p,tail,all_triangles=True,epsilon=0);b=BVHTree.FromPolygons(p,body,all_triangles=True,epsilon=0)
  overlaps=t.overlap(b);records.append({'clip':action.name,'frame':f,'tail_nonroot_body_triangle_overlaps':len(overlaps),'tail_floor_min_m':float(min(p[i].z for i in tail_ids)),'full_mesh_floor_min_m':float(min(v.z for v in p))});ev.to_mesh_clear()
out={'tail_vertices':len(tail_ids),'tail_triangles':len(tail),'body_triangles':len(body),'sample_count':len(records),'total_overlapping_triangle_pairs':sum(x['tail_nonroot_body_triangle_overlaps'] for x in records),'tail_floor_min_m':min(x['tail_floor_min_m'] for x in records),'full_mesh_floor_min_m':min(x['full_mesh_floor_min_m'] for x in records),'samples':records,'scope':'R0 actual triangle overlap and floor clearance, raised hare tail beyond attached base versus non-tail body, sampled clips, not continuous collision simulation.'}
Path(sys.argv[sys.argv.index('--')+1]).write_text(json.dumps(out,indent=2));print(out['sample_count'],out['total_overlapping_triangle_pairs'],out['tail_floor_min_m'],flush=True)
