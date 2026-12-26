"""Actual R0 ear tuft attachment QA on both sides over five sampled frames per clip."""
import bpy,sys,json
from pathlib import Path
from mathutils.bvhtree import BVHTree
scene=bpy.context.scene;mesh=bpy.data.objects['FAU-000026_R0'];rig=bpy.data.objects['FAU-000026_RIG'];mesh.hide_set(False)
for tr in rig.animation_data.nla_tracks:tr.mute=True
verts=mesh.data.vertices;parent=list(range(len(verts)))
def find(i):
 while parent[i]!=i:parent[i]=parent[parent[i]];i=parent[i]
 return i
for e in mesh.data.edges:
 a,b=map(find,e.vertices)
 if a!=b:parent[b]=a
comps={}
for v in verts:comps.setdefault(find(v.index),[]).append(v.index)
body=set(max(comps.values(),key=len));mesh.data.calc_loop_triangles()
root={};earfaces={};tuftcounts={}
for side,sgn in [('L',1),('R',-1)]:
 ids=[]
 for c in comps.values():
  if c[0] in body:continue
  z=[verts[i].co.z/.55 for i in c];x=[verts[i].co.x/.55 for i in c]
  if max(z)>1.67 and min(z)>1.55 and sgn*sum(x)/len(x)>.13:ids+=c
 assert len(ids)>=4,(side,len(ids))
 tuftcounts[side]=len(ids)
 zmin=min(verts[i].co.z for i in ids);root[side]=[i for i in ids if verts[i].co.z<zmin+.015]
 earfaces[side]=[list(t.vertices) for t in mesh.data.loop_triangles if all(i in body for i in t.vertices) and min(verts[i].co.z/.55 for i in t.vertices)>1.40 and min(sgn*verts[i].co.x/.55 for i in t.vertices)>.065]
 assert earfaces[side],side
 group=mesh.vertex_groups['ear'+side]
 for i in ids:
  assert any(g.group==group.index and g.weight>.94 for g in verts[i].groups),(side,i)
records=[]
for action in bpy.data.actions:
 rig.animation_data.action=action;start,end=map(int,action.frame_range)
 for f in sorted(set([start,start+(end-start)//4,start+(end-start)//2,start+3*(end-start)//4,end])):
  scene.frame_set(f);bpy.context.view_layer.update();ev=mesh.evaluated_get(bpy.context.evaluated_depsgraph_get());m=ev.to_mesh();p=[v.co.copy() for v in m.vertices]
  distances={}
  for side in ('L','R'):
   b=BVHTree.FromPolygons(p,earfaces[side],all_triangles=True,epsilon=0);distances[side]=min(b.find_nearest(p[i])[3] for i in root[side])
  records.append({'clip':action.name,'frame':f,'root_nearest_ear_surface_m':distances});ev.to_mesh_clear()
out={'tuft_vertex_counts':tuftcounts,'ear_triangles':{k:len(v) for k,v in earfaces.items()},'sample_count':len(records),'worst_root_nearest_ear_surface_m':max(max(v['root_nearest_ear_surface_m'].values()) for v in records),'samples':records,'scope':'Actual R0 separate tuft roots versus body ear surface over sampled clips; rigid ear skin checked. Root distance is proximity (may be embedded), not continuous physical hair simulation.'}
Path(sys.argv[sys.argv.index('--')+1]).write_text(json.dumps(out,indent=2));print(out['sample_count'],out['worst_root_nearest_ear_surface_m'],flush=True)
