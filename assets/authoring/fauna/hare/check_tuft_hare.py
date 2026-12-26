"""Actual R0 separate flexible ear pinna root attachment and exposed ear clearance over sampled clips."""
import bpy,sys,json
from pathlib import Path
from mathutils.bvhtree import BVHTree
scene=bpy.context.scene;mesh=bpy.data.objects['FAU-000032_R0'];rig=bpy.data.objects['FAU-000032_RIG'];mesh.hide_set(False)
for tr in rig.animation_data.nla_tracks:tr.mute=True
verts=mesh.data.vertices;parent=list(range(len(verts)));S=.29
def find(i):
 while parent[i]!=i:parent[i]=parent[parent[i]];i=parent[i]
 return i
for e in mesh.data.edges:
 a,b=map(find,e.vertices)
 if a!=b:parent[b]=a
comps={}
for v in verts:comps.setdefault(find(v.index),[]).append(v.index)
body=set(max(comps.values(),key=len));mesh.data.calc_loop_triangles()
root={};earfaces={};earcounts={};skull=[];trunk=[]
for t in mesh.data.loop_triangles:
 if not all(i in body for i in t.vertices):continue
 p=[verts[i].co/S for i in t.vertices]
 if min(v.z for v in p)>.88 and max(v.y for v in p)<-.68:skull.append(list(t.vertices))
 if min(v.y for v in p)>-.58:trunk.append(list(t.vertices))
assert skull and trunk
for side,sgn in [('L',1),('R',-1)]:
 ids=[]
 for c in comps.values():
  if c[0] in body:continue
  z=[verts[i].co.z/S for i in c];x=[verts[i].co.x/S for i in c]
  if max(z)>1.60 and min(z)>1.07 and sgn*sum(x)/len(x)>.055:ids+=c
 assert len(ids)>=12,(side,len(ids))
 earcounts[side]=len(ids);zmin=min(verts[i].co.z for i in ids);root[side]=[i for i in ids if verts[i].co.z<zmin+.020]
 earfaces[side]=[list(t.vertices) for t in mesh.data.loop_triangles if all(i in ids for i in t.vertices) and min(verts[i].co.z/S for i in t.vertices) >1.30]
 assert earfaces[side],side
 allowed={mesh.vertex_groups[k].index for k in ('head','ear'+side,'earTip'+side)}
 for i in ids:assert sum(g.weight for g in verts[i].groups if g.group in allowed)>.98,(side,i)
records=[]
for action in bpy.data.actions:
 rig.animation_data.action=action;start,end=map(int,action.frame_range)
 for f in sorted(set([start,start+(end-start)//4,start+(end-start)//2,start+3*(end-start)//4,end])):
  scene.frame_set(f);bpy.context.view_layer.update();ev=mesh.evaluated_get(bpy.context.evaluated_depsgraph_get());m=ev.to_mesh();p=[v.co.copy() for v in m.vertices]
  b=BVHTree.FromPolygons(p,skull,all_triangles=True,epsilon=0);t=BVHTree.FromPolygons(p,trunk,all_triangles=True,epsilon=0)
  distances={side:min(b.find_nearest(p[i])[3] for i in root[side]) for side in ('L','R')}
  et={side:BVHTree.FromPolygons(p,earfaces[side],all_triangles=True,epsilon=0) for side in ('L','R')}
  records.append({'clip':action.name,'frame':f,'head_root_nearest_m':distances,'exposed_ear_trunk_pairs':sum(len(et[s].overlap(t)) for s in ('L','R')),'exposed_ear_ear_pairs':len(et['L'].overlap(et['R']))});ev.to_mesh_clear()
out={'ear_vertex_counts':earcounts,'ear_triangles':{k:len(v) for k,v in earfaces.items()},'sample_count':len(records),'worst_root_nearest_head_surface_m':max(max(v['head_root_nearest_m'].values()) for v in records),'total_exposed_ear_trunk_pairs':sum(v['exposed_ear_trunk_pairs'] for v in records),'total_exposed_ear_ear_pairs':sum(v['exposed_ear_ear_pairs'] for v in records),'samples':records,'scope':'Actual R0 separate flexible pinnae roots versus head surface and exposed ears versus trunk/opposite ear over sampled clips; root distance is proximity including embedded attachment; not continuous physical collision system.'}
Path(sys.argv[sys.argv.index('--')+1]).write_text(json.dumps(out,indent=2));print({k:v for k,v in out.items() if k!='samples'},flush=True)
