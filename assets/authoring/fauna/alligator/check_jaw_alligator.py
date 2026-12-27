"""Check actual R0 articulated lower jaw, enamel attachment and sampled hinge continuity."""
import bpy,sys,json
from pathlib import Path
from mathutils.bvhtree import BVHTree
from mathutils import Vector
scene=bpy.context.scene;mesh=bpy.data.objects['FAU-000036_R0'];rig=bpy.data.objects['FAU-000036_RIG'];mesh.hide_set(False)
for tr in rig.animation_data.nla_tracks:tr.mute=True
verts=mesh.data.vertices;S=.90;parents=list(range(len(verts)))
def find(i):
 while parents[i]!=i:parents[i]=parents[parents[i]];i=parents[i]
 return i
for e in mesh.data.edges:
 a,b=map(find,e.vertices)
 if a!=b:parents[b]=a
comps={}
for v in verts:comps.setdefault(find(v.index),[]).append(v.index)
headidx=mesh.vertex_groups['head'].index;jawidx=mesh.vertex_groups['jaw'].index
def weight(i,k):return sum(g.weight for g in verts[i].groups if g.group==k)
body=set(max(comps.values(),key=len));jc=[c for c in comps.values() if min(weight(i,jawidx) for i in c)>.98]
jaw=set(max(jc,key=len));assert len(jaw)>20
lower=[c for c in jc if c[0] not in jaw]
upper=[]
for c in comps.values():
 if c[0] in body or c[0] in jaw:continue
 if all(weight(i,headidx)>.98 for i in c) and max(verts[i].co.z/S for i in c)<.43 and max(verts[i].co.y/S for i in c)<-1.35:upper.append(c)
assert len(lower)>=2 and len(upper)>=2,(len(lower),len(upper))
mesh.data.calc_loop_triangles();jawf=[];skull=[];hingef=[]
for t in mesh.data.loop_triangles:
 ids=list(t.vertices)
 if all(i in jaw for i in ids):
  jawf.append(ids)
  if min(verts[i].co.y/S for i in ids)>-1.39:hingef.append(ids)
 elif all(i in body for i in ids) and max(verts[i].co.y/S for i in ids)<-1.00:skull.append(ids)
assert jawf and skull and hingef
# Rigid enamel component roots: lower uppermost attachment relative to jaw, upper topmost.
def rootpts(c,lower):
 zz=[verts[i].co.z for i in c];cut=min(zz)+.45*(max(zz)-min(zz)) if lower else max(zz)-.40*(max(zz)-min(zz))
 return [i for i in c if verts[i].co.z<=cut] if lower else [i for i in c if verts[i].co.z>=cut]
def tip(c,low):
 return min(c,key=lambda i:verts[i].co.y)
jawtip=tip(jaw,True);upperfront=min([i for i in body if verts[i].co.z/S<.45],key=lambda i:verts[i].co.y)
records=[]
for action in bpy.data.actions:
 rig.animation_data.action=action;start,end=map(int,action.frame_range)
 for f in sorted(set([start,start+(end-start)//4,start+(end-start)//2,start+3*(end-start)//4,end])):
  scene.frame_set(f);bpy.context.view_layer.update();ev=mesh.evaluated_get(bpy.context.evaluated_depsgraph_get());m=ev.to_mesh();p=[v.co.copy() for v in m.vertices]
  J=BVHTree.FromPolygons(p,jawf,all_triangles=True,epsilon=0);H=BVHTree.FromPolygons(p,skull,all_triangles=True,epsilon=0);hinge=BVHTree.FromPolygons(p,hingef,all_triangles=True,epsilon=0)
  lo=[min(J.find_nearest(p[i])[3] for i in rootpts(c,True)) for c in lower];up=[min(H.find_nearest(p[i])[3] for i in rootpts(c,False)) for c in upper]
  gap=(p[jawtip]-p[upperfront]).length
  records.append({'clip':action.name,'frame':f,'max_lower_tooth_root_m':max(lo),'max_upper_tooth_root_m':max(up),'jaw_hinge_overlap_pairs':len(hinge.overlap(H)),'jaw_tip_distance_m':gap});ev.to_mesh_clear()
out={'lower_jaw_vertices':len(jaw),'lower_tooth_count':len(lower),'upper_tooth_count':len(upper),'sample_count':len(records),'max_lower_tooth_root_m':max(v['max_lower_tooth_root_m'] for v in records),'max_upper_tooth_root_m':max(v['max_upper_tooth_root_m'] for v in records),'minimum_hinge_overlap_pairs':min(v['jaw_hinge_overlap_pairs'] for v in records),'rest_tip_gap_m':next(v['jaw_tip_distance_m'] for v in records if v['clip']=='idle' and v['frame']==1),'opening_tip_gap_m':max(v['jaw_tip_distance_m'] for v in records if v['clip']=='jaw_open'),'samples':records}
Path(sys.argv[sys.argv.index('--')+1]).write_text(json.dumps(out,indent=2));print({k:v for k,v in out.items() if k!='samples'})

