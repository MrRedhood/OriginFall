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
spec=[
('PVT-000001','Two-person hand-pulled heavy freight cart','heavycart'),
('PVT-000002','Early town refuse collection handcart','refuse'),
('PVT-000003','Animal hitching post and watering stop','hitchstop'),
('PVT-000004','Pack-animal bridge / narrow ford module','ford'),
('PVT-000005','Cold storage refrigerated truck','reefertruck'),
('PVT-000006','Food delivery refrigerated van','reefervan'),
('PVT-000007','Food truck mobile kitchen','foodtruck'),
('PVT-000008','Electric utility line repair truck','utility'),
('PVT-000009','Telecom maintenance van','telecom'),
('PVT-000010','Animal-drawn crop cart coupling','coupling'),
('PVT-000011','Ox-drawn crop wagon loading attachment','wagonload'),
('PVT-000012','Horse-drawn field freight hitch','freighthitch'),
]
white=(.72,.74,.70); blue=(.10,.25,.40); teal=(.09,.35,.29); grey=(.34,.38,.39); yellow=(.68,.44,.12); glass=(.045,.10,.15); rubber=(.05,.05,.047); silver=(.55,.57,.56); red=(.56,.13,.08); cream=(.65,.59,.45); brass=(.61,.46,.16)
spec=[
('VEH-000095','Metro subway train','metro'),
('VEH-000096','High-speed electric train','express'),
('VEH-000098','Maglev express','maglev'),
('VEH-000099','Hot-air balloon','balloon'),
('VEH-000100','Hydrogen airship','airship'),
('VEH-000101','Early biplane','biplane'),
('VEH-000102','Single-engine bush plane','bush'),
('VEH-000103','Passenger turboprop aircraft','turbo'),
('VEH-000104','Jet passenger airliner','airliner'),
('VEH-000105','Heavy cargo airplane','cargo'),
('VEH-000106','Civilian helicopter','heli'),
('VEH-000110','Electric vertical-lift air taxi','airtaxi'),
('VEH-000192','Rail maintenance trolley','tracktrolley'),
('VEH-000193','Double-deck commuter train','doubletrain'),
('VEH-000194','Intermodal freight train','intermodal'),
('VEH-000195','Automated airport people mover','peoplemover'),
('VEH-000197','Training glider','glider'),
('VEH-000198','Firefighting water bomber','waterbomber'),
('VEH-000199','Air ambulance plane','medplane'),
('VEH-000222','Modular mountain cable pod','cablepod')]
def prism(b,poly,z,thick,col):
 # 2D convex polygon, extruded for the distinct exterior silhouette.
 n=len(poly);vs=[(x,y,z+dz) for dz in [-thick/2,thick/2] for x,y in poly]
 fs=[tuple(reversed(range(n))),tuple(range(n,2*n))]+[(i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n)]
 b.add(vs,fs,col)
def loft(b,stations,col,d,axis='y',faceted=False):
 # stations (along-axis coordinate, lateral radius, vertical radius, vertical center).
 n=max(6,d*2 if not faceted else d)
 vs=[]
 for t,rx,rz,zc in stations:
  for j in range(n):
   a=2*pi*j/n
   vs.append((rx*cos(a),t,zc+rz*sin(a)) if axis=='y' else (rx*cos(a),rz*sin(a),t))
 fs=[tuple(reversed(range(n))),tuple(range((len(stations)-1)*n,len(stations)*n))]
 for i in range(len(stations)-1):
  for j in range(n):fs.append((i*n+j,i*n+(j+1)%n,(i+1)*n+(j+1)%n,(i+1)*n+j))
 b.add(vs,fs,col)
def cabin_windows(b,length,width,z,count,col=glass,side_h=.48):
 for side in [-1,1]:
  for i in range(count):
   y=(-length/2)+(i+.6)*length/count
   b.box((side*width/2,y,z),(.035,length/count*.72,side_h),col)
def railwheels(b,l,w,d,r=.39,count=2):
 for y in [-l*.32,l*.32]:
  for s in [-1,1]:
   for off in ([-.31,.31] if d>=6 else [0]):
    b.beam((s*w*.43-.10,y+off,r),(s*w*.43+.10,y+off,r),r,grey,max(5,d*2))
def wing(b,span,chord,sweep,y,z,col):
 for s in [-1,1]:
  pts=[(s*.30,y-chord*.50),(s*span,y+sweep-chord*.20),(s*span*.95,y+sweep+chord*.15),(s*.30,y+chord*.55)]
  if s<0:pts=list(reversed(pts))
  prism(b,pts,z,.09+chord*.052,col)
def tail(b,y,z,span,fin,col):
 wing(b,span,span*.67,.30,y,z,col)
 # Vertical fin is a flat extruded silhouette, no actual flight controls.
 v=[(-.065,y-.38,z),(-.065,y+.58,z),(-.065,y+.48,z+fin),(-.065,y+.22,z+fin)]
 b.add(v+[(.065,p[1],p[2]) for p in v],[(0,1,2,3),(4,7,6,5),(0,4,5,1),(1,5,6,2),(2,6,7,3),(3,7,4,0)],col)
def prop(b,x,y,z,r,d,col):
 # Decorative propeller silhouette not an aerodynamic model.
 b.beam((x,y-.07,z),(x,y+.07,z),r*.16 if d>=4 else r*.62,grey,max(5,d))
 if d<4:return
 for k in range(3 if d>=6 else 2):
  a=2*pi*k/(3 if d>=6 else 2)
  c=(x+cos(a)*r*.48,y,z+sin(a)*r*.48)
  b.beam((x+cos(a)*r*.10,y,z+sin(a)*r*.10),(x+cos(a)*r,y,z+sin(a)*r),r*.07,col,4)
def build(kind,d,seed):
 b=Build(d,seed)
 if kind in ['metro','express','maglev','doubletrain','peoplemover','intermodal','tracktrolley']:
  if kind=='tracktrolley':
   b.box((0,0,.50),(1.8,2.6,.22),wood);b.box((0,0,.77),(1.55,1.1,.32),grey)
   b.beam((0,0,.75),(0,0,1.55),.045,iron);b.beam((-.62,0,1.55),(.62,0,1.55),.055,wood);railwheels(b,2.5,1.7,d,.27)
  elif kind=='intermodal':
   L=10;W=2.55;b.box((0,0,.63),(W,L,.24),iron);railwheels(b,L,W,d,.42)
   # Locally distinctive open container flats; containers individually represented as exterior closed cargo blocks.
   for y,col in [(-2.32,teal),(2.32,red)]:
    b.box((0,y,1.64),(W*.93,4.43,1.80),col)
    for side in [-1,1]:
     for i in range(8 if d>=8 else 3):
      b.box((side*W*.47,y-1.9+i*(3.8/(7 if d>=8 else 2)),1.64),(.06,.035,1.67),grey)
    b.box((0,y+2.23,1.64),(.06,W*.01,1.6),iron)
  else:
   L={'metro':11,'express':14,'maglev':13,'doubletrain':12,'peoplemover':5.7}[kind]
   W={'metro':2.65,'express':2.8,'maglev':2.9,'doubletrain':2.75,'peoplemover':2.15}[kind]
   h=3.8 if kind=='doubletrain' else 2.30 if kind=='peoplemover' else 2.58
   col={'metro':silver,'express':white,'maglev':blue,'doubletrain':teal,'peoplemover':cream}[kind]
   cz=.58+h*.5
   if kind in ['express','maglev']:
    stations=[(-L*.5,W*.16,h*.23,cz-.25),(-L*.43,W*.40,h*.40,cz-.10),(-L*.33,W*.5,h*.50,cz),(L*.41,W*.5,h*.5,cz),(L*.49,W*.37,h*.39,cz)]
    loft(b,stations,col,d,faceted=True)
    b.box((0,-L*.415,cz+.47),(W*.64,.08,.45),glass)
    if kind=='express':b.box((0,0,cz+h*.51),(.75,3.1,.16),grey)
    else:b.box((0,0,.32),(W*.83,L*.91,.29),blue)
   else:
    b.box((0,0,cz),(W,L,h),col)
    b.box((0,0,cz+h*.53),(W*.95,L*.96,.15),grey)
    b.box((0,-L/2-.02,cz+.5),(W*.80,.035,.69),glass)
   count=8 if d>=8 else (5 if d>=4 else 3)
   if kind=='peoplemover':count=max(3,count//2)
   cabin_windows(b,L*.76,W,cz+.40,count,glass,.52)
   if kind=='doubletrain':cabin_windows(b,L*.76,W,cz-0.68,count,glass,.48)
   for side in [-1,1]:
    b.box((side*(W/2+.018),0,cz-.4),(.02,L*.88,.10),red if kind=='express' else blue)
    if d>=6:
     for y in [-L*.31,L*.31]:b.box((side*(W/2+.025),y,cz-.1),(.03,.80,1.76),grey)
   if kind!='maglev':railwheels(b,L,W,d,.37)
   else:b.box((0,0,.21),(W*.69,L*.88,.18),grey)
 elif kind=='cablepod':
  b.box((0,0,1.3),(2.5,2.85,2.4),teal)
  for sx in [-1,1]:b.box((sx*1.26,0,1.70),(.025,2.05,.80),glass)
  for sy in [-1,1]:b.box((0,sy*1.43,1.70),(1.9,.025,.70),glass)
  b.box((0,0,2.62),(2.43,2.7,.22),grey);b.tube([(0,0,2.7),(0,0,3.25),(0,.45,3.40)],.09,grey);b.beam((-.25,.45,3.40),(.25,.45,3.40),.10,iron)
 elif kind=='balloon':
  N=max(8,d*2);M=max(4,d)
  # Bright fabric panels on an inflated closed envelope, not actual flight apparatus.
  for i in range(N):
   a=2*pi*i/N;aa=2*pi*(i+1)/N;vs=[]
   for j in range(M+1):
    t=.11+(pi-.22)*j/M
    r=2.40*sin(t)**.68
    z=3.6+2.80*cos(t)
    for ang in [a,aa]:vs.append((r*cos(ang),r*sin(ang),z))
   fs=[(2*j,2*j+1,2*j+3,2*j+2) for j in range(M)]
   b.add(vs,fs,[red,cream,yellow,blue][(i//2)%4])
  b.beam((0,0,6.31),(0,0,6.42),.50,cream,max(6,d*2));b.beam((0,0,.71),(0,0,.86),.46,grey,max(6,d*2));b.box((0,0,.27),(1.40,1.12,.54),pale)
  for x in [-.54,.54]:
   for y in [-.43,.43]:b.beam((x,y,.52),(x*.45,y*.45,1.27),.025,hide,4)
 elif kind=='airship':
  loft(b,[(-6,.24,.36,3.3),(-4,1.65,1.70,3.3),(0,2.0,2.05,3.3),(4,1.51,1.55,3.3),(6,.20,.25,3.3)],cream,d)
  b.box((0,.1,1.03),(1.6,3.25,.77),blue);cabin_windows(b,2.7,1.6,1.18,4,glass,.30);tail(b,4.5,3.30,1.45,1.2,grey)
 elif kind in ['heli','airtaxi']:
  if kind=='heli':
   loft(b,[(-3.0,.24,.40,1.1),(-2.15,.76,.73,1.08),(1.1,.68,.64,1.10),(2.3,.32,.31,1.16)],white,d)
   b.box((0,-2.18,1.43),(1.05,.14,.50),glass)
   b.beam((0,1.7,1.21),(0,5.0,1.55),.17,teal);tail(b,4.88,1.45,1.06,.75,teal)
   b.beam((0,0,1.65),(0,0,2.14),.10,grey)
   b.box((0,0,2.18),(7.25,.18,.075),grey,.12);b.box((0,0,2.18),(.16,7.10,.07),grey,.12)
   for s in [-1,1]:
    b.beam((s*.7,-2.0,.22),(s*.7,1.6,.22),.06,grey);b.beam((s*.7,-.85,.22),(s*.43,-.85,.57),.055,grey)
  else:
   loft(b,[(-2.7,.28,.28,1.3),(-1.75,.94,.64,1.3),(1.52,.96,.64,1.3),(2.35,.55,.36,1.3)],white,d)
   b.box((0,-1.73,1.64),(1.56,.09,.43),glass)
   for x in [-1.45,1.45]:
    for y in [-1.2,1.2]:
     b.beam((x*.55,y*.65,1.3),(x,y,1.35),.13,blue)
     b.ring((x,y,1.40),.52,.52,.08,blue,plane='XY')
     b.beam((x-.37,y,1.41),(x+.37,y,1.41),.045,grey,4)
 else:
  kindparams={
   'biplane':(6.3,3.2,1.45,.52,.52,0,wood,red),
   'bush':(7.7,4.8,1.6,.55,.58,0,cream,teal),
   'turbo':(13.5,7.3,2.1,.83,.78,1.20,white,blue),
   'airliner':(23,11.8,3.15,1.27,1.05,3.2,white,blue),
   'cargo':(24,13.1,3.4,1.57,1.40,2.2,grey,red),
   'glider':(7.3,8.0,1.25,.38,.43,.5,white,red),
   'waterbomber':(13.4,7.2,2.6,.95,.85,1.1,yellow,red),
   'medplane':(10.3,6.0,1.8,.64,.69,.7,white,blue)}
  L,span,z,Rx,Rz,sweep,col,trim=kindparams[kind]
  stations=[(-L*.50,max(.09,Rx*.24),Rz*.32,z),(-L*.39,Rx*.83,Rz*.88,z),(-L*.25,Rx,Rz,z),(L*.28,Rx*.94,Rz*.94,z),(L*.50,Rx*.16,Rz*.19,z+.13)]
  loft(b,stations,col,d)
  b.box((0,-L*.39-.04,z+Rz*.48),(Rx*1.30,.08,Rz*.4),glass)
  wz=z+Rz*.42 if kind in ['bush','cargo','waterbomber','turbo'] else z-Rz*.12
  chord=span*.36
  wing(b,span,chord,sweep,-L*.04,wz,trim)
  tail(b,L*.39,z+Rz*.29,span*.31,max(.8,span*.26),trim)
  if kind=='biplane':
   wing(b,span*.96,chord,0,-L*.02,wz+1.35,trim)
   for s in [-1,1]:
    for y in [-.59,.38]:b.beam((s*span*.63,y,wz),(s*span*.60,y,wz+1.34),.045,pale,4)
  if kind in ['biplane','bush','medplane','turbo','waterbomber']:
   if kind in ['turbo','medplane','waterbomber']:
    for s in [-1,1]:
     x=s*span*.42;y=-chord*.50
     b.beam((x,y-.35,wz),(x,y+.66,wz),Rx*.42,grey,max(5,d));prop(b,x,y-.38,wz,span*.155,d,grey)
   else:prop(b,0,-L*.5,z,span*.27,d,wood)
  elif kind in ['airliner','cargo']:
   for s in [-1,1]:
    x=s*span*.38
    # Sealed nacelle silhouette, no internal engine details.
    b.beam((x,-.8,wz-.55),(x,1.2,wz-.55),Rx*.51,grey,max(6,d))
    b.beam((x,-.85,wz-.55),(x,-.77,wz-.55),Rx*.33,glass,max(6,d))
  if kind in ['airliner','turbo','medplane','waterbomber']:
   cabin_windows(b,L*.55,Rx*1.72,z+Rz*.38,9 if d>=8 else (4 if d>=4 else 2),glass,Rz*.30)
  if kind=='medplane':
   for side in [-1,1]:
    b.box((side*Rx*.86,L*.13,z+.02),(.035,L*.26,.23),teal)
    b.box((side*Rx*.88,L*.24,z-.12),(.04,.65,.68),white)
  for s in [-1,1]:
   b.beam((s*Rx*.64,-L*.14,z-Rz*.52),(s*Rx*.96,-L*.14,.30),.06,grey,5)
   b.beam((s*Rx*.96-.09,-L*.14,.3),(s*Rx*.96+.09,-L*.14,.3),.30,rubber,max(5,d))
  if kind=='waterbomber':
   for s in [-1,1]:
    loft(b,[(-L*.26,.24,.22,.62),(0,.39,.38,.62),(L*.28,.19,.19,.62)],yellow,max(4,d))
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
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(O,'Legacy_Air_Rail_001.blend'),compress=True)
bpy.ops.object.select_all(action='DESELECT')
for obs in groups.values():
 for ob in obs:
  if ob['tier']!='MASTER':ob.hide_set(False);ob.select_set(True)
bpy.ops.export_scene.gltf(filepath=os.path.join(O,'Legacy_Air_Rail_001.glb'),export_format='GLB',use_selection=True,export_extras=True,export_vertex_color='ACTIVE')
json.dump(meta,open(os.path.join(O,'manifest.json'),'w'),indent=2)
