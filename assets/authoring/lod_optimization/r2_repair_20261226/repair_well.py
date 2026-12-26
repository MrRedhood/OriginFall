import bpy,sys,math,json,hashlib,struct
from pathlib import Path
out=Path(sys.argv[sys.argv.index('--')+1]).resolve();out.mkdir(parents=True,exist_ok=True)
t=bpy.data.objects['BLD-000033_R2'];src=t.data
uv=src.uv_layers.active.data
# Group source faces by geometrically coincident vertices (original has face islands).
pc=[];byv={}
for p in src.polygons:
 ks=[tuple(round(float(a),5) for a in src.vertices[i].co) for i in p.vertices];pc.append(ks)
 for key in ks:byv.setdefault(key,set()).add(p.index)
seen=set();comps=[]
for i in range(len(pc)):
 if i in seen:continue
 q=[i];seen.add(i);faces=[]
 while q:
  a=q.pop();faces.append(a)
  for v in pc[a]:
   for b in byv[v]:
    if b not in seen:seen.add(b);q.append(b)
 comps.append(faces)
V=[];F=[];U=[]
def poly(points,tex):
 start=len(V);V.extend(tuple(p) for p in points);F.append(tuple(range(start,start+len(points))));U.append(tex)
kept=[]
for c in comps:
 xyz=[v for p in c for v in pc[p]]
 zmin=min(v[2] for v in xyz);zmax=max(v[2] for v in xyz);rmax=max(math.hypot(v[0],v[1]) for v in xyz)
 # Keep exact high posts, crossbeam, rope, sling, bucket body; top annulus untouched.
 top=abs(zmin-.61)<.001 and abs(zmax-.61)<.001 and rmax>1
 if (zmax>.79 and not (.79<zmin<.81 and zmax<.86) and not (.45<zmin<.51 and .79<zmax<.84 and rmax<.44)) or top:
  kept.append((sum(len(pc[i])-2 for i in c),zmin,zmax))
  for i in c:
   p=src.polygons[i];poly([src.vertices[k].co for k in p.vertices],[tuple(uv[j].uv) for j in p.loop_indices])
# Keep source masonry block positions/gaps, use a four-triangle closed
# tetrahedron chosen by projected convex-hull fit across six independent views.
from itertools import combinations
from mathutils import Vector
u0,v0,u1,v1=.5207,.2707,.7293,.4793
tex=[(u0,v0),(u1,v0),((u0+u1)/2,v1)]
views=[]
for v in [(12,-16,11),(-12,16,9),(16,12,11),(-16,-12,9),(0,1,2),(1,0,0.5)]:
 f=Vector(v).normalized();right=Vector((0,0,1)).cross(f).normalized();up=f.cross(right).normalized();views.append((right,up))
def proj(v,view):
 p=Vector(v);return (p.dot(view[0]),p.dot(view[1]))
def cross(o,a,b):return (a[0]-o[0])*(b[1]-o[1])-(a[1]-o[1])*(b[0]-o[0])
def hull(a):
 a=sorted(set(a))
 if len(a)<3:return a
 lower=[];upper=[]
 for p in a:
  while len(lower)>1 and cross(lower[-2],lower[-1],p)<=0:lower.pop()
  lower.append(p)
 for p in reversed(a):
  while len(upper)>1 and cross(upper[-2],upper[-1],p)<=0:upper.pop()
  upper.append(p)
 return lower[:-1]+upper[:-1]
def area(a):return abs(sum(a[i][0]*a[(i+1)%len(a)][1]-a[(i+1)%len(a)][0]*a[i][1] for i in range(len(a))))*.5 if len(a)>2 else 0
def clip(subject,b):
 for i in range(len(b)):
  A=b[i];B=b[(i+1)%len(b)];old=subject;subject=[]
  if not old:break
  for j in range(len(old)):
   C=old[j-1];D=old[j];c=cross(A,B,C);d=cross(A,B,D)
   if (c>=0)!=(d>=0):
    f=c/(c-d);subject.append((C[0]+(D[0]-C[0])*f,C[1]+(D[1]-C[1])*f))
   if d>=0:subject.append(D)
 return subject
for c in comps:
 xyz=[v for p in c for v in pc[p]]
 zmin=min(v[2] for v in xyz);zmax=max(v[2] for v in xyz);rmax=max(math.hypot(v[0],v[1]) for v in xyz)
 if not (.1<zmax<.67 and rmax>.70 and zmax-zmin>.08):continue
 pts=sorted(set(xyz));center=Vector(tuple(sum(v[i] for v in pts)/len(pts) for i in range(3)))
 orig=[hull([proj(v,view) for v in pts]) for view in views];areas=[area(a) for a in orig];best=None
 for ids in combinations(range(len(pts)),4):
  sel=[Vector(pts[i]) for i in ids]
  if abs((sel[1]-sel[0]).dot((sel[2]-sel[0]).cross(sel[3]-sel[0])))<1e-5:continue
  for scale in [1.0,1.10,1.18,1.25,1.32]:
   q=[center+(v-center)*scale for v in sel]
   scores=[]
   for i,view in enumerate(views):
    a=hull([proj(v,view) for v in q]);inter=area(clip(a,orig[i]));union=area(a)+areas[i]-inter;scores.append(inter/max(union,1e-8))
   score=(scores[0]*3+scores[1]*4+sum(scores[2:])*.5)/9
   if best is None or score>best[0]:best=(score,q)
 assert best
 q=[v.copy() for v in best[1]]
 def rate(q):
  scores=[]
  for i,view in enumerate(views):
   a=hull([proj(v,view) for v in q]);inter=area(clip(a,orig[i]));union=area(a)+areas[i]-inter;scores.append(inter/max(union,1e-8))
  return (scores[0]*3+scores[1]*4+sum(scores[2:])*.5)/9
 limlo=[min(v[i] for v in pts)-.035 for i in range(3)];limhi=[max(v[i] for v in pts)+.035 for i in range(3)]
 bestscore=rate(q)
 for delta in [.045,.024,.012,.006]:
  for i in range(4):
   for ax in range(3):
    old=q[i][ax]
    for sign in [-1,1]:
     q[i][ax]=max(limlo[ax],min(limhi[ax],old+sign*delta));v=rate(q)
     if v>bestscore+1e-6:bestscore=v;old=q[i][ax]
    q[i][ax]=old
 for a,b,c,d in [(0,1,2,3),(0,1,3,2),(0,2,3,1),(1,2,3,0)]:
  face=[q[a],q[b],q[c]]
  if (q[b]-q[a]).cross(q[c]-q[a]).dot(q[d]-q[a])>0:face.reverse()
  poly(face,tex)
# Central bucket core tapered hexagonal silhouette, retain original atlas UV.
bucket=next(c for c in comps if any(.45<v[2]<.51 for p in c for v in pc[p]) and max(v[2] for p in c for v in pc[p])>.79 and max(math.hypot(v[0],v[1]) for p in c for v in pc[p])<.44)
# Sample the exact source bucket's dominant UVs.
bp=src.polygons[bucket[0]];buv=[tuple(uv[i].uv) for i in bp.loop_indices];ux=[a for a,b in buv];vy=[b for a,b in buv]
bt=[(min(ux),min(vy)),(max(ux),min(vy)),(max(ux),max(vy)),(min(ux),max(vy))]
cx,cy=.02,-.04;N=6;R=.205
pts0=[(cx+R*.88*math.cos(i*2*math.pi/N),cy+R*.88*math.sin(i*2*math.pi/N),.49) for i in range(N)]
pts1=[(cx+R*math.cos(i*2*math.pi/N),cy+R*math.sin(i*2*math.pi/N),.80) for i in range(N)]
for i in range(N):
 j=(i+1)%N;poly([pts0[i],pts0[j],pts1[j],pts1[i]],bt)
poly(pts1,[((min(ux)+max(ux))/2+(max(ux)-min(ux))*.42*math.cos(i*2*math.pi/N),(min(vy)+max(vy))/2+(max(vy)-min(vy))*.42*math.sin(i*2*math.pi/N)) for i in range(N)])
new=bpy.data.meshes.new('BLD-000033_R2_verified_far_20261226');new.from_pydata(V,[],F);new.update();new.materials.append(src.materials[0]);layer=new.uv_layers.new(name=src.uv_layers.active.name)
for p,coords in zip(new.polygons,U):
 for j,xy in zip(p.loop_indices,coords):layer.data[j].uv=xy
t.data=new;t['distance_lod_repair']='piecewise original masonry wedge proxies; preserve original block positions, gaps, major pieces and atlas'
new.calc_loop_triangles();print('KEPT',kept,'TRIANGLES',len(new.loop_triangles));assert len(new.loop_triangles)<=250
# Keep all other source objects/data and packed images intact. Save only this change.
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Settlement_Infrastructure_004.blend'),compress=True)
for o in bpy.context.selected_objects:o.select_set(False)
t.hide_set(False);t.hide_render=False;t.select_set(True);bpy.context.view_layer.objects.active=t
bpy.ops.export_scene.gltf(filepath=str(out/'target.glb'),export_format='GLB',use_selection=True,export_apply=False,export_texcoords=True,export_normals=True,export_materials='EXPORT',export_yup=True,export_cameras=False)
