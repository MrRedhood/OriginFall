import bpy,bmesh,sys
from mathutils import Vector
bpy.ops.wm.open_mainfile(filepath=sys.argv[-1])
for o in bpy.data.objects:
 if o.type!='MESH':continue
 bm=bmesh.new();bm.from_mesh(o.data)
 print(o.name,'v',len(bm.verts),'boundary edges before',sum(e.is_boundary for e in bm.edges))
 bmesh.ops.remove_doubles(bm,verts=list(bm.verts),dist=1e-5)
 print('v',len(bm.verts),'boundary edges after',sum(e.is_boundary for e in bm.edges));seen=set()
 for v in bm.verts:
  if v in seen or not any(e.is_boundary for e in v.link_edges):continue
  q=[v];seen.add(v);part=[]
  while q:
   a=q.pop();part.append(a)
   for e in a.link_edges:
    if not e.is_boundary:continue
    b=e.other_vert(a)
    if b not in seen:seen.add(b);q.append(b)
  box=[[round(min(v.co[i] for v in part),3),round(max(v.co[i] for v in part),3)] for i in range(3)]
  print('boundary',len(part),box, 'degree',sorted({sum(e.is_boundary for e in v.link_edges) for v in part}))
