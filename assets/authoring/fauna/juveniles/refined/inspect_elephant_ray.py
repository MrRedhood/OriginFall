import bpy,sys
from mathutils import Vector
from mathutils.bvhtree import BVHTree
p=sys.argv[-1];bpy.ops.wm.open_mainfile(filepath=p);o=next(o for o in bpy.data.objects if o.type=='MESH' and o.name.endswith('_HQ'));o.hide_set(False)
q=[v.co for v in o.data.vertices];lo=Vector([min(v[i] for v in q) for i in range(3)]);hi=Vector([max(v[i] for v in q) for i in range(3)]);center=(lo+hi)/2;size=max(hi-lo);direction=Vector((1,-.7,.35)).normalized();c=center+direction*size*3;orient=(center-c).to_track_quat('-Z','Y');right=orient@Vector((1,0,0));up=orient@Vector((0,1,0));scale=size*1.23
tree=BVHTree.FromPolygons(q,[p.vertices[:] for p in o.data.polygons],all_triangles=True)
for px,py in [(240,177),(255,177),(270,177),(290,177),(313,177),(325,178),(260,170),(247,190),(260,197),(290,220),(250,160),(300,160)]:
 ray=c+right*(px/480-.5)*scale+up*(.5-py/480)*scale
 hits=[]
 for k in range(5):
  loc,n,idx,d=tree.ray_cast(ray,-direction)
  if not loc:break
  hits.append((idx,tuple(round(x,3) for x in loc),round(float(n.dot(direction)),3),round(d,3)))
  ray=loc-direction*.0001
 print(px,py,hits)
