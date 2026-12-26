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
(63,'Shipbuilding slipway','broad inclined masonry shoreline ramp with twin external wooden-looking track strips',2.75,4.10),
(76,'Hangar','large arched corrugated opaque civilian aircraft shelter exterior with closed dark facade panels',3.95,3.65),
(77,'Paved runway','broad dark surface with abstract fictional white stripe motif, no real markings standard',3.80,4.12),
(79,'Air traffic control tower','tall civilian airport tower shell with enclosed octagonal observation cap',2.15,4.15),
(82,'Helipad','isolated square pad shell with abstract ring and stylized H map motif',2.75,2.75),
(89,'High-altitude airship mooring mast','slender civilian landmark mast with decorative circular cap and closed base shelter',2.00,4.10),
(94,'Farm loading ramp','raised weathered timber platform with short inclined ramp and open side rails',2.15,3.80),
(97,'Grain elevator','modern tall grouped cylindrical storage-shell cluster and closed head house',3.25,3.70),
(104,'Factory loading dock','modular double raised dock apron against short closed industrial facade, no interior',3.65,2.40),
(109,'Truck weighbridge','low rectangular inset dark platform with small adjacent opaque booth',3.25,4.10)]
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
 # Inert fictional civilian exterior art: no actual airport, launch, load, measurement,
 # docking, electrical, structural or hydraulic engineering or gameplay mechanisms.
 def slab(x,w,Y,z,h,t):box((x,0,z+h*.5),(w,Y,h),t)
 def surface(cx,cy,w,l,z,t):
  m.face([(cx-w/2,cy-l/2,z),(cx+w/2,cy-l/2,z),(cx+w/2,cy+l/2,z),(cx-w/2,cy+l/2,z)],t)
 def incline(w,y0,y1,z0,z1,t,lower=.04):
  p=[(-w/2,y0,z0),(w/2,y0,z0),(w/2,y1,z1),(-w/2,y1,z1)]
  q=[(x,y,lower) for x,y,z in p]
  m.face(p,t)
  for j in range(4):k=(j+1)%4;m.face([p[j],p[k],q[k],q[j]],1)
  m.face(list(reversed(q)),1)
 def thin(a,b,w,t=14):
  if near or master:beam(a,b,w,t)
  else:
   a,b=V(a),V(b);axis=(b-a).normalized();u=axis.cross(V((1,0,0)))
   if u.length<.1:u=axis.cross(V((0,1,0)))
   u.normalize();u*=w*.5;m.face([a-u,a+u,b+u,b-u],t)
 def crate(c,sc=.18):box(c,(sc,sc,sc),10)
 def cap_arch(w,L,z,r,n,t):
  rows=[]
  for sy in (-1,1):
   rows.append([(w*.5*math.cos(j*PI/n),sy*L/2,z+r*math.sin(j*PI/n)) for j in range(n+1)])
  for j in range(n):
   if dam and j==n//2:continue
   m.face([rows[0][j],rows[0][j+1],rows[1][j+1],rows[1][j]],t)
  for row in rows:m.face(row,t)
 def paint_ring(R,w,z,n,t):
  for j in range(n):
   a=j*TAU/n;b=(j+1)*TAU/n
   if dam and j==n//3:continue
   m.face([(R*math.cos(a),R*math.sin(a),z),(R*math.cos(b),R*math.sin(b),z),((R-w)*math.cos(b),(R-w)*math.sin(b),z),((R-w)*math.cos(a),(R-w)*math.sin(a),z)],t)
 if i==0:
  incline(2.57,-2.06,2.06,.12,.67,13 if not used else 15)
  for x in (-.62,.62):
   # Narrow decorative inset bands; not actual rails or an operating launch.
   m.face([(x-.075,-2.06,.132),(x+.075,-2.06,.132),(x+.075,2.06,.682),(x-.075,2.06,.682)],6)
  for x in (-1.23,1.23):
   thin((x,-2.06,.16),(x,2.06,.77),.13,1)
   for j in range(6 if near or master else 3):
    y=-1.75+3.5*j/(5 if near or master else 2);z=.12+.55*(y+2.06)/4.12
    if dam and j==2:continue
    box((x,y,z+.05),(.15,.24,.11),13)
  if maint:crate((1.12,1.6,.74))
 elif i==1:
  slab(0,3.65,3.45,.025,.13,1)
  for x in (-1.68,1.68):box((x,0,.73),(.15,3.35,1.16),12 if used else 8)
  cap_arch(3.50,3.45,1.30,.94,16 if near or master else 9,12 if used else 2)
  # Opaque exterior closed door facade; no inside or aircraft servicing.
  box((0,-1.70,.70),(3.28,.09,1.12),14)
  box((0,1.70,.70),(3.28,.09,1.12),12)
  for j in range(7 if near or master else 4):
   x=-1.37+2.74*j/(6 if near or master else 3)
   if dam and j==2:continue
   box((x,-1.756,.70),(.035,.028,1.10),12)
  box((-.89,-1.757,.60),(.40,.03,.83),8)
  for x in (-1.76,1.76):box((x,0,1.21),(.05,3.45,.08),14)
  if near or master:
   for y in (-1.08,0,1.08):thin((-1.77,y,.16),(-1.77,y,1.25),.045,14)
  if maint:crate((1.65,-1.46,.27),.25)
 elif i==2:
  slab(0,3.65,4.12,.02,.08,1)
  surface(0,0,3.42,4.12,.107,3 if not used else 12)
  # Fictional visual lane motif, not runway approach guidance.
  for y in (-1.56,-.52,.52,1.56):
   if dam and y==.52:continue
   surface(0,y,.09,.40,.113,11)
  for x in (-1.30,1.30):surface(x,0,.06,4.12,.113,11)
  for x in (-.72,-.36,.36,.72):
   surface(x,-1.81,.12,.22,.114,11)
  if dam:surface(.91,.20,.42,.37,.119,4)
  if maint:crate((1.77,-1.43,.15))
 elif i==3:
  slab(0,1.85,1.75,.025,.17,1)
  lat((0,0,.19),[(0,.60),(.19,.60),(.39,.44),(2.43,.36),(2.65,.53)],2 if not used else 12,s=10 if near or master else 7)
  box((0,-.44,.66),(.28,.045,.53),4)
  lat((0,0,2.84),[(0,.62),(.12,.64)],14,s=8 if near or master else 6)
  lat((0,0,2.96),[(0,.67),(.45,.66)],4,s=8 if near or master else 6)
  for j in range(8 if near or master else 6):
   a=j*TAU/(8 if near or master else 6)
   if dam and j==2:continue
   beam((.64*math.cos(a),.64*math.sin(a),2.97),(.66*math.cos(a),.66*math.sin(a),3.41),.045,2)
  lat((0,0,3.41),[(0,.71),(.09,.70),(.24,.26)],8 if not used else 12,s=8 if near or master else 6)
  if near or master:window_dummy=0;box((0,-.37,1.75),(.16,.035,.24),4)
  if maint:crate((.85,-.55,.25))
 elif i==4:
  slab(0,2.64,2.64,.025,.13,2 if not used else 12)
  surface(0,0,2.45,2.45,.162,4)
  paint_ring(.92,.06,.167,36 if near or master else 20,11)
  # Stylized neutral H motif, not an operational helipad standard.
  for x in (-.25,.25):surface(x,0,.08,.72,.17,11)
  surface(0,0,.52,.08,.171,11)
  if dam:surface(.73,.64,.24,.26,.176,3)
  if maint:crate((1.20,-1.10,.20))
 elif i==5:
  # Civilian airship landmark silhouette. No functional mooring attachment.
  slab(0,1.68,1.62,.025,.15,1)
  lat((0,0,.17),[(0,.29),(.20,.29),(.38,.23),(2.92,.14),(3.27,.22)],12 if used else 14,s=10 if near or master else 7)
  lat((0,0,3.44),[(0,.24),(.11,.42),(.22,.40),(.30,.20)],8 if not used else 12,s=10 if near or master else 7)
  for x in (-.54,.54):
   if dam and x>0:continue
   thin((x,.17,.18),(0,.17,1.28),.062,14)
  box((.50,.42,.42),(.55,.46,.50),2)
  box((.50,.18,.43),(.30,.04,.30),4)
  if near or master:box((.5,.40,.69),(.61,.50,.055),8)
  if maint:crate((-.72,-.51,.23))
 elif i==6:
  # Wooden raised loading-platform visual, no real loading or accessibility function.
  slab(0,1.85,1.63,.49,.14,5 if not used else 6)
  for x in (-.72,.72):
   for y in (-.64,.64):beam((x,y,.04),(x,y,.50),.11,6)
  # Short inclined ramp along the front, distinct from water slipway masonry.
  incline(1.47,-2.03,-.82,.08,.63,5 if not used else 6)
  for j in range(8 if near or master else 4):
   y=-2.03+(j+.5)*1.21/(8 if near or master else 4);z=.08+.55*(y+2.03)/1.21
   if dam and j==2:continue
   surface(0,y,1.41,.045,z+.009,6)
  for x in (-.82,.82):
   for y in (-.69,.69):beam((x,y,.64),(x,y,1.10),.055,5)
   if not dam:beam((x,-.74,1.10),(x,.74,1.10),.065,5)
   else:beam((x,-.74,1.10),(x,-.08,1.10),.065,6)
  if maint:crate((.89,.54,.74))
 elif i==7:
  # Distinct compact group of tall sealed silo silhouettes and closed head-house.
  slab(0,3.10,2.43,.025,.17,1)
  for j,(x,y) in enumerate(((-.90,.34),(0,.34),(.90,.34))):
   h=2.20+(.12 if j==1 else 0)
   lat((x,y,.20),[(0,.40),(.10,.43),(h,.43),(h+.23,.16)],12 if used else 2,s=12 if near or master else 8)
   if near or master:
    for z in (.65,1.25,1.85):lat((x,y,z),[(0,.444),(.04,.444)],14,s=12,cap0=False,cap1=False)
  box((0,-.70,1.33),(.85,.67,2.28),8 if not used else 12)
  box((0,-.70,2.55),(.96,.76,.22),2)
  box((0,-1.03,.68),(.39,.04,.82),4)
  if not dam:box((0,-.29,2.26),(2.50,.29,.22),14)
  if near or master:box((0,-1.04,1.84),(.42,.035,.25),4)
  if maint:crate((1.37,-.67,.27),.23)
 elif i==8:
  slab(0,3.45,2.08,.025,.14,1)
  box((0,.54,1.08),(3.20,.75,1.82),2 if not used else 12)
  box((0,.37,2.03),(3.43,1.22,.12),8)
  slab(0,3.15,1.18,.17,.27,1)
  for x in (-.78,.78):
   box((x,.125,1.10),(1.30,.055,1.28),14)
   for sy in (-1,1):box((x+sy*.61,.087,1.10),(.095,.055,1.31),4)
   if near or master:
    for z in (.79,1.15,1.50):box((x,.089,z),(1.10,.023,.033),12)
   if dam and x>0:continue
   box((x,-.62,.43),(.92,.12,.13),4)
  if maint:crate((1.32,-.80,.57))
 elif i==9:
  # Decorative inset platform and adjacent opaque booth; no scale, sensors or actual weighing.
  slab(-.22,2.35,4.12,.025,.10,1)
  slab(-.22,2.09,3.32,.13,.065,14 if not used else 12)
  for x in (-1.22,.78):
   surface(x,0,.055,3.25,.202,11)
  for j in range(5 if near or master else 3):
   y=-1.28+2.56*j/(4 if near or master else 2)
   if dam and j==2:continue
   surface(-.22,y,1.91,.027,.204,12)
  box((1.04,.89,.57),(.72,.77,.94),8)
  box((1.04,.89,1.09),(.83,.86,.10),2)
  box((.659,.89,.72),(.030,.50,.35),4)
  box((1.04,.49,.63),(.44,.04,.63),14)
  if maint:crate((1.32,.25,.20))
 return m
root=scene.collection;col=bpy.data.collections.new('OriginFall route exterior original masters');root.children.link(col)
records=[];export=[];masters=[]
for i,(n,name,desc,W,H) in enumerate(DATA):
 aid=f'INF-{n:06}';sub=bpy.data.collections.new(aid+' '+name);col.children.link(sub);loc=(i%5*7,i//5*7,0);rec={'id':aid,'name':name,'description':desc,'nodes':{}}
 variants=[('MASTER','MASTER','clean',False),('R0','R0','clean',False),('R1','R1','clean',False)]+[(x,'R1',x,False) for x in ('used','damaged','maintenance')]
 for label,lod,state,steel in variants:
  o=create(i,lod,state,steel=steel).obj(aid+'_'+label,sub,loc if label=='MASTER' else (0,0,0));
  if label!='MASTER':
   import bmesh;bm=bmesh.new();bm.from_mesh(o.data);bmesh.ops.triangulate(bm,faces=list(bm.faces));bm.to_mesh(o.data);bm.free();o.data.update()
  o.data.calc_loop_triangles();rec['nodes'][label]={'triangles':len(o.data.loop_triangles),'masked_faces':sum(f.material_index==1 for f in o.data.polygons)}
  if label=='MASTER':masters.append(o)
  else:export.append(o);o.hide_set(True);o.hide_render=True
 records.append(rec)
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Infrastructure_Civilian_Logistics_004.blend'),compress=True)
for o in bpy.context.selected_objects:o.select_set(False)
for o in export:o.hide_set(False);o.hide_render=False;o.select_set(True)
bpy.context.view_layer.objects.active=export[0];bpy.ops.export_scene.gltf(filepath=str(out/'Infrastructure_Civilian_Logistics_004.glb'),export_format='GLB',use_selection=True,export_apply=False,export_texcoords=True,export_normals=True,export_materials='EXPORT',export_yup=True,export_cameras=False)
(out/'manifest.json').write_text(json.dumps({'pack':'Infrastructure Civilian Logistics 004','records':records,'blender':bpy.app.version_string,'scope':'Exterior transport-route art modules only; no engineering, navigation, routing, terrain, security or gameplay.'},indent=2)+'\n')
