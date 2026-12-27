import bpy, math, random, json, os
from mathutils import Vector
from math import sin,cos,pi
O=os.path.dirname(os.path.abspath(__file__))
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
wood=(.36,.19,.075); pale=(.55,.34,.16); hide=(.24,.10,.047); black=(.075,.058,.045); iron=(.22,.24,.24); brass=(.44,.31,.11); cloth=(.50,.38,.19); stone=(.32,.31,.26); red=(.27,.09,.045); grass=(.24,.31,.14)
m=bpy.data.materials.new('OriginFall warm earth/metal baked palette');m.use_nodes=True
n=m.node_tree.nodes.new('ShaderNodeVertexColor');n.layer_name='Paint';p=m.node_tree.nodes.get('Principled BSDF');m.node_tree.links.new(n.outputs['Color'],p.inputs['Base Color']);p.inputs['Roughness'].default_value=.82
class Build:
 def __init__(self,detail,seed):
  self.v=[];self.f=[]; self.c=[];self.detail=detail;self.r=random.Random(seed)
 def add(self,v,f,col):
  o=len(self.v);self.v+=v;self.f += [tuple(o+i for i in x) for x in f]
  for _ in v:
   k=.91+.16*self.r.random();self.c.append(tuple(min(1,k*x) for x in col)+(1,))
 def box(self,center,size,col,ang=0):
  x,y,z=center;a,b,c=[i/2 for i in size];vs=[]
  for i,j,k in [(-1,-1,-1),(1,-1,-1),(1,1,-1),(-1,1,-1),(-1,-1,1),(1,-1,1),(1,1,1),(-1,1,1)]:
   u=i*a;v=j*b;vs.append((x+u*cos(ang)-v*sin(ang),y+u*sin(ang)+v*cos(ang),z+k*c))
  self.add(vs,[(0,3,2,1),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)],col)
 def beam(self,a,b,rad,col,sides=None):
  sides=sides or max(3,self.detail);a=Vector(a);b=Vector(b);axis=(b-a).normalized();ref=Vector((0,0,1)) if abs(axis.z)<.85 else Vector((1,0,0));u=axis.cross(ref).normalized();v=axis.cross(u)
  vs=[tuple(t+rad*(u*cos(2*pi*j/sides)+v*sin(2*pi*j/sides))) for t in [a,b] for j in range(sides)]
  fs=[tuple(reversed(range(sides))),tuple(range(sides,sides*2))]+[(i,(i+1)%sides,(i+1)%sides+sides,i+sides) for i in range(sides)]
  self.add(vs,fs,col)
 def tube(self,pts,r,col,closed=False,sides=None):
  sides=sides or max(3,self.detail//2);cs=len(pts)
  if closed:seq=pts+[pts[0]]
  else:seq=pts
  vs=[]
  for i,point in enumerate(pts):
   pre=Vector(pts[(i-1)%cs] if closed or i else pts[0]); nxt=Vector(pts[(i+1)%cs] if closed or i<cs-1 else pts[-1]);axis=(nxt-pre).normalized();ref=Vector((0,0,1)) if abs(axis.z)<.92 else Vector((1,0,0));u=axis.cross(ref).normalized();v=axis.cross(u)
   vs += [tuple(Vector(point)+r*(cos(2*pi*j/sides)*u+sin(2*pi*j/sides)*v)) for j in range(sides)]
  f=[]
  for i in range(cs if closed else cs-1):
   j=(i+1)%cs
   for k in range(sides):f.append((i*sides+k,i*sides+(k+1)%sides,j*sides+(k+1)%sides,j*sides+k))
  if not closed:f += [tuple(reversed(range(sides))),tuple(range((cs-1)*sides,cs*sides))]
  self.add(vs,f,col)
 def ring(self,center,a,b,r,col,plane='XZ',start=0,end=2*pi):
  x,y,z=center; N=max(6,self.detail*2);closed=abs(end-start-2*pi)<.01
  pts=[]
  for j in range(N if closed else N+1):
   ang=start+(end-start)*j/N;u=a*cos(ang);v=b*sin(ang)
   pts.append((x+u,y,z+v) if plane=='XZ' else (x+u,y+v,z))
  self.tube(pts,r,col,closed)
 def wedge(self,center,sz,col):
  x,y,z=center;a,b,h=sz;vs=[(x-a/2,y-b/2,z),(x+a/2,y-b/2,z),(x+a/2,y+b/2,z),(x-a/2,y+b/2,z),(x-a/2,y-b/2,z+h),(x-a/2,y+b/2,z+h)]
  self.add(vs,[(0,3,2,1),(0,1,4),(3,5,2),(0,4,5,3),(4,1,2,5)],col)
 def mesh(self,id,tier):
  me=bpy.data.meshes.new(id+'_'+tier);me.from_pydata(self.v,[],self.f);me.update()
  attr=me.color_attributes.new(name='Paint',type='BYTE_COLOR',domain='POINT')
  for a,c in zip(attr.data,self.c):a.color=c
  me.color_attributes.active_color=attr
  ob=bpy.data.objects.new(id+'_'+tier,me);bpy.context.collection.objects.link(ob);ob.data.materials.append(m);ob['id']=id;ob['tier']=tier
  # Keep ground pivots; center horizontal bbox.
  mn=[min(v[i] for v in self.v) for i in range(3)];mx=[max(v[i] for v in self.v) for i in range(3)]
  for v in me.vertices:v.co.x-=(mx[0]+mn[0])/2;v.co.y-=(mx[1]+mn[1])/2;v.co.z-=mn[2]
  me.calc_loop_triangles();return ob
white=(.72,.74,.70); blue=(.10,.25,.40); teal=(.09,.35,.29); grey=(.34,.38,.39); yellow=(.68,.44,.12); glass=(.045,.10,.15); rubber=(.05,.05,.047); silver=(.55,.57,.56); red=(.56,.13,.08); cream=(.65,.59,.45); brass=(.61,.46,.16)
spec=[
('INF-000005','Packed-earth cart road','cartroad'),
('INF-000006','Gravel farm lane','gravel'),
('INF-000007','Cobblestone town road','cobble'),
('INF-000008','Mountain switchback road','switchback'),
('INF-000009','Desert caravan track','deserttrack'),
('INF-000012','Brick urban street','brickroad'),
('INF-000013','Macadam regional road','macadam'),
('INF-000015','Concrete arterial road','concrete'),
('INF-000038','Steam railway line','railway'),
('INF-000039','Rail passing loop','passing'),
('INF-000055','Canoe beach','beach'),
('INF-000064','Canal lock','lock'),
('INF-000078','Taxiway','taxiway')]
def prism(b,poly,z,thick,col):
 # 2D convex polygon, extruded for the distinct exterior silhouette.
 n=len(poly);vs=[(x,y,z+dz) for dz in [-thick/2,thick/2] for x,y in poly]
 fs=[tuple(reversed(range(n))),tuple(range(n,2*n))]+[(i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n)]
 b.add(vs,fs,col)

sand=(.53,.42,.27); earth=(.35,.28,.18); gravel=(.39,.38,.34); water=(.045,.18,.22); brick=(.46,.22,.13); concrete=(.57,.57,.53)
def ground(b,W,L,d,kind):
 n=max(4,d*2);m=max(6,d*2);vs=[];colors=[]
 for i in range(m+1):
  y=-L/2+L*i/m
  for j in range(n+1):
   x=-W/2+W*j/n
   u=abs(x)
   if kind=='cartroad':
    z=.14-.095*math.exp(-((u-.87)/.32)**2)+.019*sin(y*1.7+x*2.3);c=earth if u<1.8 else grass
   elif kind=='gravel':
    z=.16-.045*(u/W)+.04*sin(x*4.1+y*6.4);c=gravel if u<1.65 else grass
   elif kind=='deserttrack':
    z=.18+.14*sin(y*.7+x*.65)-.075*math.exp(-((u-.75)/.35)**2);c=sand if u<1.7 else (.61,.49,.31)
   elif kind=='macadam':
    z=.14+.08*(1-u/(W/2));c=(.28,.28,.26) if u<2.1 else earth
   else:z=.09;c=earth
   vs.append((x,y,z));colors.append(c)
 faces=[]
 for i in range(m):
  for j in range(n):
   a=i*(n+1)+j;faces.extend([(a,a+1,a+n+2),(a,a+n+2,a+n+1)])
 # Assign precomputed per-vertex palette directly.
 o=len(b.v);b.v+=vs;b.f.extend(tuple(o+x for x in f) for f in faces);b.c.extend(tuple(v*(.91+.12*b.r.random()) for v in c)+(1,) for c in colors)
def route_strip(b,pts,width,z,col):
 vs=[]
 for i,(x,y) in enumerate(pts):
  pre=Vector(pts[max(0,i-1)]);nxt=Vector(pts[min(len(pts)-1,i+1)]);u=(nxt-pre).normalized();perp=Vector((-u.y,u.x));vs.append((x+perp.x*width/2,y+perp.y*width/2,z));vs.append((x-perp.x*width/2,y-perp.y*width/2,z))
 f=[(2*i,2*i+1,2*i+3,2*i+2) for i in range(len(pts)-1)]
 b.add(vs,f,col)
def build(kind,d,seed):
 b=Build(d,seed)
 if kind in ['cartroad','gravel','deserttrack','macadam']:
  W=5.3 if kind!='macadam' else 6.5;L=12;ground(b,W,L,d,kind)
  if kind=='gravel':
   n=32 if d>=8 else 10 if d>=4 else 0
   for i in range(n):
    x=b.r.uniform(-1.45,1.45);y=b.r.uniform(-5.8,5.8);r=b.r.uniform(.06,.18)
    b.wedge((x,y,.15),(r,r*.7,r*.5),(.43,.41,.35))
  if kind=='deserttrack':
   for x in [-2.3,2.3]:
    for y in [-3.5,2.7]:b.wedge((x,y,.06),(.32,.28,.32),stone)
  if kind=='macadam' and d>=8:
   for y in [-4,-1,2,5]:
    for s in [-1,1]:b.box((s*2.18,y,.12),(.20,.34,.12),stone)
 elif kind in ['cobble','brickroad','concrete','taxiway']:
  L=12;W=5.4 if kind in ['cobble','brickroad'] else 7.6 if kind=='concrete' else 10.8
  c=stone if kind=='cobble' else brick if kind=='brickroad' else concrete if kind=='concrete' else (.18,.19,.19)
  b.box((0,0,.08),(W,L,.16),c)
  if kind=='cobble':
   n=9 if d>=8 else 5 if d>=4 else 3;m=15 if d>=8 else 8 if d>=4 else 4
   for i in range(m):
    for j in range(n):
     x=-W*.46+(j+.5)*W*.92/n;y=-L*.49+(i+.5)*L*.98/m
     b.box((x,y,.16+b.r.uniform(0,.035)),(W*.86/n,L*.91/m,.065),tuple(v*b.r.uniform(.8,1.18) for v in stone),b.r.uniform(-.06,.06))
  elif kind=='brickroad':
   n=8 if d>=8 else 4 if d>=4 else 2;m=16 if d>=8 else 6 if d>=4 else 3
   for i in range(m):
    for j in range(n):
     x=-W*.44+(j+.5)*W*.88/n+(.10 if i%2 and j<n-1 else 0);y=-L*.48+(i+.5)*L*.96/m;b.box((x,y,.17),(W*.81/n,L*.88/m,.035),tuple(v*b.r.uniform(.87,1.11) for v in brick))
   for s in [-1,1]:b.box((s*W*.46,0,.22),(.23,L,.16),stone)
  elif kind=='concrete':
   for y in ([-4,-2,0,2,4] if d>=8 else [-4,0,4] if d>=4 else [0]):b.box((0,y,.165),(W*.98,.035,.012),grey)
   for s in [-1,1]:
    b.box((s*W*.47,0,.19),(.30,L,.08),stone)
   for y in [-4,-1,2,5]:b.box((0,y,.173),(.10,.60,.015),white)
  else:
   # Fictional abstract civilian airport surface marker pattern, no real markings standard.
   for y in ([-4,-2,0,2,4] if d>=4 else [-4,0,4]):b.box((0,y,.17),(.19,.60,.016),yellow)
   for s in [-1,1]:
    b.box((s*W*.47,0,.14),(.15,L,.15),grey)
    if d>=8:
     for y in [-4.5,0,4.5]:b.box((s*W*.43,y,.20),(.15,.15,.14),blue)
 elif kind=='switchback':
  # Exterior mountainous route shape and graded slopes; no engineering or collision claim.
  n=max(6,d*2);vs=[];f=[]
  for i in range(n+1):
   for j in range(n+1):
    x=-7+14*j/n;y=-7+14*i/n
    z=.7+max(0,y+4)*.20+max(0,x+2)*.15+.18*sin(x*.6)*cos(y*.5);vs.append((x,y,z))
  for i in range(n):
   for j in range(n):
    a=i*(n+1)+j;f.extend([(a,a+1,a+n+2),(a,a+n+2,a+n+1)])
  b.add(vs,f,stone)
  pts=[(-6,-5),(-1,-5),(4,-4),(5,-2),(4,0),(0,1),(-5,2),(-6,5)]
  # Simplified graded road ribbon conforms to sampled elevation.
  v=[]
  for i,(x,y) in enumerate(pts):
   a=Vector(pts[max(0,i-1)]);c=Vector(pts[min(len(pts)-1,i+1)]);u=(c-a).normalized();perp=Vector((-u.y,u.x))
   for s in [-1,1]:
    xx=x+s*perp.x*.80;yy=y+s*perp.y*.80;zz=.7+max(0,yy+4)*.20+max(0,xx+2)*.15+.18*sin(xx*.6)*cos(yy*.5)+.12;v.append((xx,yy,zz))
  b.add(v,[(2*i,2*i+1,2*i+3,2*i+2) for i in range(len(pts)-1)],earth)
 elif kind in ['railway','passing']:
  L=14;W=7 if kind=='passing' else 3.2
  b.box((0,0,.10),(W,L,.20),gravel)
  centers=[[(0,-7),(0,7)]] if kind=='railway' else [[(-.4,-7),(-.4,7)],[(-.4,-6),(.0,-4),(1.75,-2),(1.75,2),(.0,4),(-.4,6)]]
  for points in centers:
   for side in [-1,1]:
    pts=[(x+side*.45,y) for x,y in points]
    route_strip(b,pts,.15,.43,(.055,.060,.065))
   if len(points)==2:
    count=18 if d>=8 else 10 if d>=4 else 6
    for i in range(count):b.box((points[0][0],-6.5+i*13/(count-1),.25),(1.50,.16,.11),wood)
   else:
    for i,(x,y) in enumerate(points):
     b.box((x,y,.25),(1.5,.16,.11),wood)
     if d>=8 and i<len(points)-1:
      xx=(x+points[i+1][0])/2;yy=(y+points[i+1][1])/2;b.box((xx,yy,.25),(1.5,.16,.11),wood)
 elif kind=='beach':
  W=10;L=9;n=max(6,d*2);vs=[];colors=[];f=[]
  for i in range(n+1):
   for j in range(n+1):
    x=-W/2+W*j/n;y=-L/2+L*i/n
    boundary=-.8+.40*sin(x*.7);z=.04 if y<boundary else .12+.13*(y-boundary)
    vs.append((x,y,z));colors.append(water if y<boundary else sand if y<boundary+1.5 else earth)
  for i in range(n):
   for j in range(n):
    a=i*(n+1)+j;f.extend([(a,a+1,a+n+2),(a,a+n+2,a+n+1)])
  b.v+=vs;b.f+=f;b.c += [tuple(x for x in c)+(1,) for c in colors]
  for x in [-2.5,2.2]:b.box((x,1.1,.30),(.17,.17,.42),pale)
 elif kind=='lock':
  # Exposed inert canal structure exterior only; no working gate mechanism or hydraulics.
  L=13;W=8;b.box((0,0,.08),(W,L,.16),stone);b.box((0,0,.20),(W*.53,L,.06),water)
  for s in [-1,1]:
   b.box((s*W*.32,0,.64),(W*.15,L,1.26),stone)
   b.box((s*W*.40,0,1.36),(W*.14,L,.18),concrete)
   if d>=8:
    for y in [-4.4,-1.2,1.2,4.4]:b.box((s*W*.31,y,.76),(.20,.23,1.4),grey)
  for y in [-L*.32,L*.32]:
   b.box((0,y,.71),(W*.53,.17,1.20),wood)
   for x in ([-W*.18,0,W*.18] if d>=4 else [0]):b.box((x,y,.86),(.065,.20,1.35),iron)
 return b
# Shared authoring and QA metadata. All assets are non-operating art.
groups={};meta=[]
for i,(id,name,kind) in enumerate(spec):
 obs=[]
 for tier,d in [('MASTER',20),('R0',10),('R1',6),('R2',3)]:
  ob=build(kind,d,i+2100).mesh(id,tier);obs.append(ob)
 groups[id]=obs;meta.append({'id':id,'name':name,'runtime_triangles':{o['tier']:len(o.data.loop_triangles) for o in obs},'bounds_m_visual_only':list(obs[1].dimensions),'independent_nodes':True})
scene=bpy.context.scene;scene.render.engine='BLENDER_WORKBENCH';scene.display.shading.light='STUDIO';scene.display.shading.color_type='VERTEX';scene.display.shading.show_cavity=True;scene.display.shading.cavity_type='BOTH';scene.world.color=(.055,.055,.055);scene.render.film_transparent=True;scene.render.image_settings.file_format='PNG'
bpy.ops.object.camera_add();cam=bpy.context.object;cam.data.type='ORTHO';scene.camera=cam
for id,_,kind in spec:
 for aid,obs in groups.items():
  for ob in obs:ob.hide_render=not(aid==id and ob['tier']=='R0')
 ob=groups[id][1];dims=ob.dimensions;scale=max(dims)*1.52;focus=Vector((0,0,dims.z*.46));cam.location=focus+Vector((3,-4,3))*scale;cam.rotation_euler=(focus-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.ortho_scale=scale
 scene.render.resolution_x=scene.render.resolution_y=380;scene.render.resolution_percentage=100;scene.render.filepath=os.path.join(O,id+'_R0.png');bpy.ops.render.render(write_still=True)
 scene.render.resolution_x=scene.render.resolution_y=128;scene.render.filepath=os.path.join(O,id+'_icon.png');bpy.ops.render.render(write_still=True)
for obs in groups.values():
 for ob in obs:ob.hide_render=False;ob.hide_set(ob['tier']!='R0')
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(O,'Legacy_Routes_004.blend'),compress=True)
bpy.ops.object.select_all(action='DESELECT')
for obs in groups.values():
 for ob in obs:
  if ob['tier']!='MASTER':ob.hide_set(False);ob.select_set(True)
bpy.ops.export_scene.gltf(filepath=os.path.join(O,'Legacy_Routes_004.glb'),export_format='GLB',use_selection=True,export_extras=True,export_vertex_color='ACTIVE')
json.dump(meta,open(os.path.join(O,'manifest.json'),'w'),indent=2)
