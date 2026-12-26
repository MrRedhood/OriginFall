"""Original inert exterior energy fixtures for Android.
R0 close, R1 simplified, R2 distant exterior.
No functional electrical, mechanical, fuel or process engineering. Representative visual states.
"""
import bpy,math,random,json,sys
from mathutils import Vector
from pathlib import Path
TAU=math.tau;PI=math.pi;V=lambda p:Vector(p)
args=sys.argv[sys.argv.index('--')+1:];out=Path(args[0]).resolve();out.mkdir(parents=True,exist_ok=True);tex=Path(args[1]).resolve()
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
scene=bpy.context.scene;scene.unit_settings.system='METRIC'
mat=bpy.data.materials.new('OriginFall exterior route material atlas');mat.use_nodes=True;mat.use_backface_culling=False
im=bpy.data.images.load(str(tex/'infrastructure_materials.jpg'));im.pack();nt=mat.node_tree;bs=nt.nodes.get('Principled BSDF');bs.inputs['Roughness'].default_value=.88;t=nt.nodes.new('ShaderNodeTexImage');t.image=im;nt.links.new(t.outputs['Color'],bs.inputs['Base Color'])
DATA=[
(37,'Horse tram track','historic inlaid twin rail appearance within stone-paved street module',2.55,4.10),
(44,'Signal box','small elevated brick-and-timber trackside cabin with opaque bay windows',1.70,2.40),
(45,'Level crossing','closed striped decorative barrier arm and neutral post/crossing sign exterior',2.80,1.68),
(46,'Electric overhead catenary','freestanding twin upright arch and short decorative hanging line segments',2.70,3.25),
(49,'Tram stop','compact glazed-look shelter facade, bench and neutral route sign',2.50,1.85),
(52,'Maglev guideway','futuristic uninterrupted grooved raised route shell and closed pedestal form',2.35,4.10),
(59,'Stone quay','masonry waterfront edge with stepped lower apron and closed bollard-like silhouettes',2.20,4.10),
(60,'Harbor breakwater','rough clustered angular rock exterior on tapered coastal bank',2.55,4.10),
(61,'Lighthouse','tapered masonry tower shell with opaque upper room and gallery, no light device',1.75,4.15),
(62,'Dry dock','open-top masonry basin shell with stepped outer edge and closed end facade',3.80,4.50)]
class Mesh:
 def __init__(self,seed):self.r=random.Random(seed);self.v=[];self.f=[];self.uv=[];self.m=[]
 def face(self,p,t,coords=None,kind=0):
  p=[V(x) for x in p]
  if sum((p[j]-p[0]).cross(p[j+1]-p[0]).length for j in range(1,len(p)-1))<1e-10:return
  n=len(self.v);self.v.extend(tuple(x) for x in p);self.f.append(tuple(range(n,n+len(p))));self.m.append(kind)
  if coords is None:coords=[(0,0),(1,0),(1,1),(0,1)] if len(p)==4 else [(.5+.46*math.cos(j*TAU/len(p)),.5+.46*math.sin(j*TAU/len(p))) for j in range(len(p))]
  a=t%4;b=t//4;self.uv.append([(x,y) for x,y in coords] if kind else [((a+.015+.97*x)/4,1-(b+.015+.97*(1-y))/4) for x,y in coords])
 def lathe(self,c,rings,t,sides,phase=0,wobble=0,cap0=True,cap1=True,texture_t=None):
  c=V(c);rr=[]
  for j,(z,r) in enumerate(rings):
   row=[]
   for k in range(sides):
    a=phase+k*TAU/sides;r2=r*(1+wobble*(math.sin(a*3+.4)+.55*math.cos(a*5+j*.7)));row.append(c+V((r2*math.cos(a),r2*math.sin(a),z)))
   rr.append(row)
  for j in range(len(rr)-1):
   tile=t if texture_t is None else texture_t[j]
   for k in range(sides):
    l=(k+1)%sides;self.face([rr[j][k],rr[j][l],rr[j+1][l],rr[j+1][k]],tile,[(k/sides,j/(len(rr)-1)),((k+1)/sides,j/(len(rr)-1)),((k+1)/sides,(j+1)/(len(rr)-1)),(k/sides,(j+1)/(len(rr)-1))])
  if cap0:self.face(list(reversed(rr[0])),t)
  if cap1:self.face(rr[-1],t)
 def tube(self,points,radii,t,sides=6):
  p=[V(x) for x in points];rows=[];phase=self.r.random()*TAU
  for j,c in enumerate(p):
   axis=(p[min(j+1,len(p)-1)]-p[max(0,j-1)]).normalized();u=axis.cross(V((0,0,1)))
   if u.length<.1:u=axis.cross(V((0,1,0)))
   u.normalize();v=axis.cross(u)
   rows.append([c+radii[j]*(u*math.cos(phase+k*TAU/sides)+v*math.sin(phase+k*TAU/sides)) for k in range(sides)])
  for j in range(len(rows)-1):
   for k in range(sides):
    l=(k+1)%sides;self.face([rows[j][k],rows[j][l],rows[j+1][l],rows[j+1][k]],t,[(k/sides,j/(len(rows)-1)),((k+1)/sides,j/(len(rows)-1)),((k+1)/sides,(j+1)/(len(rows)-1)),(k/sides,(j+1)/(len(rows)-1))])
  self.face(list(reversed(rows[0])),t);self.face(rows[-1],t)
 def stone(self,c,rx,ry,rz,t,sides=7,rings=3,angle=0):
  c=V(c);rows=[];ph=self.r.random()*TAU
  for j in range(rings):
   z=-.63+1.29*j/max(1,rings-1);f=(1-z*z)**.5;row=[]
   for k in range(sides):
    a=k*TAU/sides+ph;x=rx*f*math.cos(a)*(1+self.r.uniform(-.12,.12));y=ry*f*math.sin(a)*(1+self.r.uniform(-.12,.12));row.append(c+V((x*math.cos(angle)-y*math.sin(angle),x*math.sin(angle)+y*math.cos(angle),rz*z*(1+self.r.uniform(-.07,.07)))))
   rows.append(row)
  for j in range(rings-1):
   for k in range(sides):
    l=(k+1)%sides;self.face([rows[j][k],rows[j][l],rows[j+1][l],rows[j+1][k]],t)
  self.face(list(reversed(rows[0])),t);self.face(rows[-1],t)
 def disk(self,c0,r,t,sides):
  c=V(c0);self.face([c+V((r*math.cos(k*TAU/sides),r*math.sin(k*TAU/sides),0)) for k in range(sides)],t)
 def obj(self,name,col,loc):
  me=bpy.data.meshes.new(name);vs=[];mapping={};rem=[]
  for p in self.v:
   k=tuple(round(a,8) for a in p)
   if k not in mapping:mapping[k]=len(vs);vs.append(p)
   rem.append(mapping[k])
  me.from_pydata(vs,[],[tuple(rem[v] for v in f) for f in self.f]);me.update();me.materials.append(mat)
  uv=me.uv_layers.new(name='AtlasUV')
  for f,c in zip(me.polygons,self.uv):
   f.use_smooth=False;f.material_index=self.m[f.index]
   for j,xy in zip(f.loop_indices,c):uv.data[j].uv=xy
  o=bpy.data.objects.new(name,me);col.objects.link(o);o.location=loc;return o
def create(i,lod,state='clean',omit_moving=False,steel=False,moving_only=False,moving_side=0):
 aid,name,_,W,H=DATA[i];m=Mesh(891420+i*5517);r=m.r;master=lod=='MASTER';near=lod=='R0';mid=lod=='R1';far=lod=='R2'
 used=state=='used';dam=state=='damaged';maint=state=='maintenance'
 N=24 if master else 14 if near else 8 if mid else 6;U=10 if master else 6 if near else 4 if mid else 3
 def lat(c,rings,t,sides=None,s=None,**kw):m.lathe(c,rings,t,sides or s or N,**kw)
 def tube(p,rs,t,s=None):m.tube(p,rs,t,s or U)
 def stone(c,rx,ry,rz,t=1,s=None,n=None,a=0):m.stone(c,rx,ry,rz,t,s or (10 if master else 7 if near else 5 if mid else 4),n or (4 if master else 3 if near else 2),a)
 def box(c,s,t,angle=0):
  c=V(c);sx,sy,sz=[v/2 for v in s];co,si=math.cos(angle),math.sin(angle)
  def p(x,y,z):return c+V((x*co-y*si,x*si+y*co,z))
  pts=[p(-sx,-sy,-sz),p(sx,-sy,-sz),p(sx,sy,-sz),p(-sx,sy,-sz),p(-sx,-sy,sz),p(sx,-sy,sz),p(sx,sy,sz),p(-sx,sy,sz)]
  for k in ((0,3,2,1),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)):m.face([pts[j] for j in k],t)
 def beam(p,q,th,t=5):
  p,q=V(p),V(q);axis=(q-p).normalized();u=axis.cross(V((0,0,1)))
  if u.length<.1:u=axis.cross(V((0,1,0)))
  u.normalize();v=axis.cross(u)
  pts=[p+u*th/2*s+v*th/2*z for s,z in [(-1,-1),(1,-1),(1,1),(-1,1)]];end=[q+(x-p) for x in pts]
  for k in range(4):l=(k+1)%4;m.face([pts[k],pts[l],end[l],end[k]],t)
  m.face(list(reversed(pts)),t);m.face(end,t)
 def basin(cx,cy,z,X,Y,h,t=5,bottom=11,th=.045):
  # Open water/empty external basin; intentionally no fluid/sanitation simulation.
  box((cx,cy,z+th*.5),(X,Y,th),t)
  for side in (-1,1):
   box((cx,cy+side*(Y-th)*.5,z+h*.5),(X,th,h),t)
   box((cx+side*(X-th)*.5,cy,z+h*.5),(th,Y-2*th,h),t)
  if bottom is not None:box((cx,cy,z+h*.61),(X-2*th,Y-2*th,.016),bottom)
 def stand(cx,cy,z,X,Y,t=5,th=.055):
  for side in (-1,1):
   for ss in (-1,1):beam((cx+side*X*.38,cy+ss*Y*.34,.006),(cx+side*X*.43,cy+ss*Y*.38,z),th,t)
  for side in (-1,1):beam((cx+side*X*.43,cy-Y*.38,z*.58),(cx+side*X*.43,cy+Y*.38,z*.58),th*.75,t)
 def basket(c,R,h,t=9,sides=None):
  lat(c,[(.007,R*.62),(h*.45,R*.88),(h*.9,R),(h,R*.98),(h,R*.88),(.046,R*.56)],t,sides=sides or N,wobble=.017)
 def rim(c,R,h,t=10,sides=None):
  lat(c,[(h*.91,R*.98),(h*.96,R*1.018),(h,R*.99),(h*.97,R*.90)],t,sides=sides or N,cap0=False,cap1=False)
 def wheel(c,R,axisY=True,blades=8,wind=False):
  # Exterior open wheel/rotor silhouette. No mechanical or hydraulic model.
  c=V(c)
  if wind:
   for j in range(blades):
    a=j*TAU/blades;u=V((math.cos(a),0,math.sin(a)));v=V((-math.sin(a),0,math.cos(a)))
    if dam and j==blades//3:continue
    pts=[c+u*R*.17-v*R*.065,c+u*R*.93-v*R*.115,c+u*R*.98+v*R*.055,c+u*R*.24+v*R*.04]
    m.face(pts,12 if used else 14)
  else:
   n=16 if master else 12 if near else 8 if mid else 6
   for j in range(n):
    a=j*TAU/n;b=(j+1)*TAU/n;u=V((math.cos(a),0,math.sin(a)));v=V((math.cos(b),0,math.sin(b)))
    m.face([c+u*R,c+v*R,c+v*R*.84,c+u*R*.84],5)
    if master or near:
     m.face([c+u*R+V((0,.06,0)),c+v*R+V((0,.06,0)),c+v*R*.84+V((0,.06,0)),c+u*R*.84+V((0,.06,0))],6)
   for j in range(blades):
    a=j*TAU/blades;u=V((math.cos(a),0,math.sin(a)));v=V((-math.sin(a),0,math.cos(a)))
    if dam and j==blades//3:continue
    if near or master:beam(c,c+u*R*.86,.06,5)
    else:m.face([c+v*.035,c-v*.035,c+u*R*.86-v*.035,c+u*R*.86+v*.035],5)
  tube([c+V((0,-.07,0)),c+V((0,.12,0))],[R*.10,R*.10],14,8 if master or near else 5 if mid else 4)
 def waterstrip(p,q,width):
  p,q=V(p),V(q);u=V((q.y-p.y,p.x-q.x,0)).normalized()*width*.5;m.face([p-u,p+u,q+u,q-u],11)
 def tilted_panel(c,X,Y,dz,t=8):
  c=V(c);p=[c+V((x,y,z)) for x,y,z in [(-X/2,-Y/2,0),(X/2,-Y/2,0),(X/2,Y/2,dz),(-X/2,Y/2,dz)]];q=[v+V((0,0,.028)) for v in p]
  for j in range(4):k=(j+1)%4;m.face([p[j],p[k],q[k],q[j]],14)
  m.face(q,t)
  for j in range(1,5 if master or near else 3):
   t=j/(5 if master or near else 3);a=q[0].lerp(q[1],t);b=q[3].lerp(q[2],t);m.face([a+V((-.005,0,.002)),a+V((.005,0,.002)),b+V((.005,0,.002)),b+V((-.005,0,.002))],14)
 def rotor(c,R,n=3,shroud=False):
  # Broad exterior silhouette only, no real turbine blade or flow design.
  c=V(c)
  for j in range(n):
   if dam and j==1:continue
   a=j*TAU/n;u=V((math.cos(a),0,math.sin(a)));v=V((-math.sin(a),0,math.cos(a)))
   p=[c+u*R*.13-v*R*.065,c+u*R*.32-v*R*.12,c+u*R*.82-v*R*.055,c+u*R*.99+v*R*.015,c+u*R*.68+v*R*.078,c+u*R*.18+v*R*.08]
   off=V((0,.025 if not shroud else .05,0));q=[x+off for x in p]
   m.face(p,2 if not used else 12);m.face(list(reversed(q)),2 if not used else 12)
   if near or master:
    for k in range(len(p)):l=(k+1)%len(p);m.face([p[k],p[l],q[l],q[k]],14)
  tube([c+V((0,-.07,0)),c+V((0,.13,0))],[R*.11,R*.11],14,10 if near or master else 6 if mid else 5)
 def drum(c,R,Y,n):
  c=V(c)
  for j in range(n):
   a=j*TAU/n;b=(j+1)*TAU/n;u=V((math.cos(a),0,math.sin(a)));v=V((math.cos(b),0,math.sin(b)))
   for sy in (-1,1):
    q=c+V((0,sy*Y*.50,0));m.face([q+u*R,q+v*R,q+v*R*.88,q+u*R*.88],5 if not used else 6)
   if dam and j==n//2:continue
   m.face([c+u*R+V((0,-Y*.50,0)),c+v*R+V((0,-Y*.50,0)),c+v*R+V((0,Y*.50,0)),c+u*R+V((0,Y*.50,0))],6)
  for sy in (-1,1):
   q=c+V((0,sy*Y*.50,0))
   for j in range(6 if near or master else 4):
    a=j*TAU/(6 if near or master else 4);u=V((math.cos(a),0,math.sin(a)));v=V((-math.sin(a),0,math.cos(a)));m.face([q-v*.035,q+v*.035,q+u*R*.9+v*.035,q+u*R*.9-v*.035],5)
  tube([c+V((0,-Y*.60,0)),c+V((0,Y*.60,0))],[.065,.065],14,8 if near or master else 5)
 def ring_y(c,R,th,n):
  c=V(c)
  for j in range(n):
   a=j*TAU/n;b=(j+1)*TAU/n;u=V((math.cos(a),0,math.sin(a)));v=V((math.cos(b),0,math.sin(b)))
   for sy in (-1,1):
    q=c+V((0,sy*.10,0));m.face([q+u*R,q+v*R,q+v*(R-th),q+u*(R-th)],14)
   m.face([c+u*R+V((0,-.10,0)),c+v*R+V((0,-.10,0)),c+v*R+V((0,.10,0)),c+u*R+V((0,.10,0))],14)
 def shell_x(c,rings,t,sides):
  start=len(m.v);lat((0,0,0),rings,t,s=sides);cx,cy,cz=c
  for j in range(start,len(m.v)):
   x,y,z=m.v[j];m.v[j]=(cx+z,cy+x,cz+y)
 def wire(points):
  # Stylized decorative hanging exterior line geometry, no electrical design.
  if not near and not master:
   for j in range(len(points)-1):
    a,b=V(points[j]),V(points[j+1]);m.face([a+V((0,.012,0)),a-V((0,.012,0)),b-V((0,.012,0)),b+V((0,.012,0))],4)
  else:tube(points,[.014]*len(points),4,3 if mid else 4)
 # Civilian exterior scenery only: no design measurements, traffic, navigation,
 # actual electrical or hydraulic systems, vehicle control, or structural engineering.
 opened=state=='open'
 def slab(x,w,Y,z,h,t):box((x,0,z+h*.5),(w,Y,h),t)
 def surface(cx,cy,w,l,z,t):
  m.face([(cx-w/2,cy-l/2,z),(cx+w/2,cy-l/2,z),(cx+w/2,cy+l/2,z),(cx-w/2,cy+l/2,z)],t)
 def thin(a,b,w,t=14):
  if near or master:beam(a,b,w,t)
  else:
   a,b=V(a),V(b);axis=(b-a).normalized();u=axis.cross(V((1,0,0)))
   if u.length<.1:u=axis.cross(V((0,1,0)))
   u.normalize();u*=w*.5;m.face([a-u,a+u,b+u,b-u],t)
 def crate(c,sc=.18):box(c,(sc,sc,sc),10)
 def gable(X,Y,z,h,t):
  for sx in (-1,1):
   A=[(0,-Y/2,z+h),(sx*X/2,-Y/2,z),(sx*X/2,Y/2,z),(0,Y/2,z+h)]
   m.face(A,t)
   for sy in (-1,1):m.face([(0,sy*Y/2,z+h),(sx*X/2,sy*Y/2,z),(0,sy*Y/2,z)],6)
 def window(c,sz,t=4):box(c,sz,t)
 def bar_arm(y,z,L,ang=0):
  # Stripes and angular change are purely graphic pose, no crossing mechanism.
  p=V((-.98,y,z));a=V((math.cos(ang),0,math.sin(ang)))
  for j in range(6 if near or master else 4):
   n=6 if near or master else 4;u=p+a*(L*j/n);v=p+a*(L*(j+1)/n)
   if dam and j>=n-2:continue
   beam(u,v,.08,11 if j%2==0 else 5)
 def facade_quay(y,z,h,X,t):
  m.face([(-X/2,y,z),(X/2,y,z),(X/2,y,z+h),(-X/2,y,z+h)],t)
 if i==0:
  slab(0,2.46,4.12,.02,.10,13 if not used else 15)
  for x in (-1.12,1.12):slab(x,.17,4.12,.10,.08,1)
  for x in (-.35,.35):
   box((x,0,.135),(.055,4.12,.04),14)
   box((x+.05,0,.138),(.02,4.12,.018),4)
  if near or master:
   for j,y in enumerate((-1.5,-.5,.5,1.5)):
    for x in (-.83,0,.83):
     if dam and j==2 and x==0:continue
     surface(x,y,.43,.36,.122,13)
  if dam:surface(.70,.28,.38,.32,.143,7)
  if maint:crate((1.30,-1.42,.14))
 elif i==1:
  slab(0,1.52,1.30,.025,.15,1)
  box((0,0,.65),(1.23,1.02,.98),13 if not used else 15)
  box((0,0,1.40),(1.55,1.18,.55),6 if used else 5)
  # Paned exterior glazing proxy, opaque material and no interior.
  for x in (-.50,0,.50):
   if dam and x==0:continue
   window((x,-.60,1.43),(.40,.035,.34),4)
   if near or master:window((x,-.625,1.43),(.025,.022,.34),5)
  for x in (-.785,.785):window((x,0,1.43),(.035,.62,.34),4)
  gable(1.77,1.38,1.70,.35,6 if used else 5)
  box((.38,.52,1.93),(.20,.22,.48),13)
  box((-.34,-.52,.63),(.44,.05,.78),6)
  # Exterior stair-like visual block series; no actual access geometry.
  for j in range(4 if near or master else 3):
   y=-.78-j*.15;h=.15+(3-j)*.10;box((-.34,y,h*.50),(.38,.18,h),5)
  if maint:crate((-.85,-.50,.13))
 elif i==2:
  if not moving_only:
   slab(0,2.55,1.05,.015,.085,1)
   box((-.98,0,.48),(.21,.24,.78),12 if used else 8)
   box((-.98,0,.89),(.26,.28,.08),14)
   beam((1.04,.35,.10),(1.04,.35,1.40),.07,14)
   # Neutral diagonal cross visual, no actual road signal or control.
   thin((.78,.35,1.13),(1.30,.35,1.58),.09,11);thin((.78,.35,1.58),(1.30,.35,1.13),.09,11)
   box((1.04,.35,1.08),(.37,.035,.15),4)
  if not omit_moving:bar_arm(0,.91,2.27,1.05 if opened else 0)
  if maint:crate((-.72,-.40,.14))
 elif i==3:
  for x in (-1.17,1.17):
   box((x,0,.12),(.33,.35,.24),1)
   beam((x,0,.24),(x,0,2.82),.10,14 if not used else 12)
  beam((-1.17,0,2.82),(1.17,0,2.82),.12,14)
  for x in (-.64,.64):
   if dam and x>0:continue
   beam((x,0,2.82),(x,0,2.49),.055,14)
   thin((x,-1.66,2.42),(x,0,2.48),.024,4)
   thin((x,0,2.48),(x,1.66,2.42),.024,4)
  if near or master:
   for x in (-1.17,1.17):thin((x,0,2.36),(x*.70,0,2.82),.05,14)
  if maint:crate((1.34,-.18,.12))
 elif i==4:
  slab(0,2.44,1.02,.025,.13,1)
  for x in (-1.03,1.03):
   beam((x,.34,.15),(x,.34,1.75),.075,14)
   beam((x,-.35,.15),(x,-.35,1.75),.065,14)
  box((0,0,1.80),(2.52,1.12,.10),8 if not used else 12)
  box((0,.37,1.75),(2.51,.06,.14),2)
  # Opaque dark glazed-look panel; no glass transmission or interior.
  box((0,.40,.93),(1.86,.035,1.15),8)
  for x in (-.62,0,.62):
   if dam and x==0:continue
   beam((x,.38,.38),(x,.38,1.48),.038,14)
  box((0,.20,.69),(1.52,.32,.085),5)
  for x in (-.54,.54):beam((x,.20,.18),(x,.20,.66),.05,14)
  box((1.09,-.34,1.38),(.19,.04,.32),4)
  if near or master:box((1.09,-.367,1.39),(.15,.016,.22),11)
  if maint:crate((1.19,-.41,.22))
 elif i==5:
  # Smooth future route shell only; no propulsion, levitation or guidance mechanism.
  slab(0,2.20,4.12,.58,.21,2 if not used else 12)
  for x in (-.73,.73):slab(x,.29,4.12,.78,.25,14)
  surface(0,0,1.10,4.12,.798,4)
  for x in (-.95,.95):
   slab(x,.12,4.12,.80,.16,8)
  for y in (-1.25,1.25):
   box((0,y,.11),(.85,.64,.20),1)
   box((0,y,.38),(.46,.50,.46),2)
  if dam:surface(.58,.24,.25,.48,1.037,12)
  if maint:crate((.95,-1.44,1.07))
 elif i==6:
  # Shore-edge masonry block shell, no terrain or hydraulics.
  slab(0,2.02,4.12,.24,.54,13 if not used else 15)
  slab(.83,.48,4.12,.02,.24,1)
  slab(.13,1.73,4.12,.78,.09,13)
  for j in range(6 if near or master else 3):
   y=-2+(j+.5)*4/(6 if near or master else 3)
   if dam and j==2:continue
   box((.97,y,.86),(.19,4/(6 if near or master else 3)-.02,.10),1)
  for y in (-1.42,1.42):
   if dam and y>0:continue
   lat((.60,y,.87),[(0,.075),(.11,.075),(.18,.055),(.20,.09)],14,s=8 if near or master else 5)
  if maint:crate((.34,-1.44,.96))
 elif i==7:
  # Natural-looking rough exterior rock grouping, not engineered coastal protection.
  for j in range(6):
   for row in (-1,0,1):
    if dam and j==3 and row==1:continue
    rng=random.Random(56070+j*19+row);x=row*.62+rng.uniform(-.18,.18);y=-1.65+j*.66+rng.uniform(-.16,.16);z=(.34 if row else .49)+rng.uniform(-.07,.09)
    m.r=random.Random(442031+j*5+row)
    stone((x,y,z),.51+rng.uniform(-.10,.12),.38+rng.uniform(-.07,.09),(.37 if row else .49)+rng.uniform(-.07,.07),13 if not used else 15,s=7 if near or master else 5,n=3 if near or master else 2,a=.12*j+rng.uniform(-.45,.45))
  if maint:crate((.88,-1.2,.42))
 elif i==8:
  # Tower exterior only. Upper room is a blank opaque shell; existing lantern asset can attach later.
  slab(0,1.68,1.68,.02,.20,1)
  n=14 if near or master else 8
  lat((0,0,.22),[(0,.73),(.15,.70),(1.35,.57),(2.55,.40)],1 if not used else 0,s=n)
  for z,rad in ((.80,.645),(1.60,.55)):
   lat((0,0,.22+z),[(0,rad),(.045,rad)],2 if not used else 12,s=n,cap0=False,cap1=False)
  lat((0,0,2.74),[(0,.42),(.10,.56),(.24,.55)],2,s=n)
  lat((0,0,2.98),[(0,.40),(.44,.42)],4,s=10 if near or master else 6)
  for j in range(8 if near or master else 4):
   a=j*TAU/(8 if near or master else 4)
   if dam and j==2:continue
   beam((.40*math.cos(a),.40*math.sin(a),2.98),(.42*math.cos(a),.42*math.sin(a),3.42),.04,2)
  lat((0,0,3.42),[(0,.49),(.10,.49),(.38,.12),(.43,.045)],6 if used else 5,s=10 if near or master else 6)
  box((0,-.65,.65),(.29,.047,.58),6)
  if near or master:window((0,-.50,1.69),(.16,.035,.29),4)
  if maint:crate((.82,-.48,.21))
 elif i==9:
  # Open-top dry dock visual shell only. No real water, excavation, pumps or locks.
  slab(0,3.50,4.15,.015,.12,1)
  for x in (-1.47,1.47):
   slab(x,.55,4.15,.13,.65,13 if not used else 15)
   slab(x*.78,.31,4.15,.13,.31,1)
   slab(x*.57,.26,4.15,.13,.13,13)
  box((0,1.95,.47),(2.45,.27,.70),13)
  box((0,-1.92,.39),(2.36,.19,.54),14)
  if near or master:
   for x in (-.82,-.40,0,.40,.82):
    if dam and x==0:continue
    box((x,-2.03,.40),(.08,.05,.45),12)
  if dam:surface(.72,.22,.34,.47,.147,7)
  for y in (-1.26,1.26):box((0,y,.19),(1.61,.22,.13),6)
  if maint:crate((1.36,-1.38,.92))
 return m
root=scene.collection;col=bpy.data.collections.new('OriginFall route exterior original masters');root.children.link(col)
records=[];export=[];masters=[]
for i,(n,name,desc,W,H) in enumerate(DATA):
 aid=f'INF-{n:06}';sub=bpy.data.collections.new(aid+' '+name);col.children.link(sub);loc=(i%5*7,i//5*7,0);rec={'id':aid,'name':name,'description':desc,'nodes':{}}
 variants=[('MASTER','MASTER','clean',False),('R0','R0','clean',False),('R1','R1','clean',False)]+[(x,'R1',x,False) for x in ('used','damaged','maintenance')]
 if n==45:variants.append(('open','R1','open',False))
 for label,lod,state,steel in variants:
  o=create(i,lod,state,steel=steel).obj(aid+'_'+label,sub,loc if label=='MASTER' else (0,0,0));
  if label!='MASTER':
   import bmesh;bm=bmesh.new();bm.from_mesh(o.data);bmesh.ops.triangulate(bm,faces=list(bm.faces));bm.to_mesh(o.data);bm.free();o.data.update()
  o.data.calc_loop_triangles();rec['nodes'][label]={'triangles':len(o.data.loop_triangles),'masked_faces':sum(f.material_index==1 for f in o.data.polygons)}
  if label=='MASTER':masters.append(o)
  else:export.append(o);o.hide_set(True);o.hide_render=True
 records.append(rec)
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Infrastructure_Transit_Shore_003.blend'),compress=True)
for o in bpy.context.selected_objects:o.select_set(False)
for o in export:o.hide_set(False);o.hide_render=False;o.select_set(True)
bpy.context.view_layer.objects.active=export[0];bpy.ops.export_scene.gltf(filepath=str(out/'Infrastructure_Transit_Shore_003.glb'),export_format='GLB',use_selection=True,export_apply=False,export_texcoords=True,export_normals=True,export_materials='EXPORT',export_yup=True,export_cameras=False)
(out/'manifest.json').write_text(json.dumps({'pack':'Infrastructure Transit Shore 003','records':records,'blender':bpy.app.version_string,'scope':'Exterior transport-route art modules only; no engineering, navigation, routing, terrain, security or gameplay.'},indent=2)+'\n')
