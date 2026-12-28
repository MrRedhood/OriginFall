"""Diagnostic source-scene walking cloth/leg intersection count at real evaluated pose frames.
The metric excludes body/head/boot meshes and compares actual trouser faces against tunic faces.
This is not collision physics; it catches visible interpenetration regression at representative frames.
"""
import bpy
from mathutils.bvhtree import BVHTree
scene=bpy.context.scene
rigs=[x for x in scene.objects if x.type=='ARMATURE']
counts={}
for r in rigs:
 for t in r.animation_data.nla_tracks:t.mute=t.name!='walk'
for frame in (1,7,13,19,25):
 scene.frame_set(frame);bpy.context.view_layer.update()
 dep=bpy.context.evaluated_depsgraph_get()
 for r in rigs:
  objs=[x for x in r.children if x.type=='MESH' and x.name.endswith('__R0')]
  if len(objs)!=1:continue
  ev=objs[0].evaluated_get(dep);mesh=ev.to_mesh()
  vs=[v.co.copy() for v in mesh.vertices]
  # Exclude boot seams (material 9 at foot) by using waist-to-shoulder z range.
  h=max(v.z for v in vs)
  cloth=[tuple(p.vertices) for p in mesh.polygons if p.material_index in (0,9) and p.center.z>h*.28]
  pants=[tuple(p.vertices) for p in mesh.polygons if p.material_index==3 and p.center.z>h*.28]
  a=BVHTree.FromPolygons(vs,cloth,all_triangles=False);b=BVHTree.FromPolygons(vs,pants,all_triangles=False)
  counts[(r.name,frame)]=len(a.overlap(b));ev.to_mesh_clear()
print('WALK_GARMENT_DIAGNOSTIC',len(rigs),'rigs',len(counts),'poses','max_intersections',max(counts.values(),default=0),'total',sum(counts.values()))
for (name,frame),n in sorted(counts.items()):
 if n>0:print('INTERSECTION',name,frame,n)

assert counts and not any(counts.values()), "Visible tunic/trouser overlap in sampled walk poses"
