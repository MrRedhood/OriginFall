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
(3,'Forest boardwalk','raised narrow timber walking deck with alternating outer rails',1.25,4.10),
(4,'Stone-paved village street','irregular hand-fitted flat stone surface with low shoulders',2.60,4.10),
(10,'Coastal causeway','raised stone embankment exterior with continuous road crown and edge wall',3.05,4.10),
(11,'Timber plank road','broad ground-level timber crossing module without pedestrian rails',2.58,4.10),
(14,'Asphalt two-lane road','two-lane dark paved visual surface with intermittent white centre markings',3.12,4.10),
(16,'Urban boulevard','broad paired road strips divided by raised central median and sidewalks',4.76,4.10),
(18,'Elevated expressway','raised concrete roadway shell with decorative piers and side guards',3.35,4.10),
(19,'Tunnel highway','stone/concrete tunnel entrance portal facade, black interior occlusion only',3.45,3.0),
(21,'Stepping-stone ford','irregular natural stones in diagonal crossing strip, no river terrain',1.57,3.30),
(23,'Rope suspension footbridge','narrow bowed plank deck with decorative curved cable rails and simple end posts',1.55,4.10)]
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
def create(i,lod,state='clean',omit_moving=False,steel=False,moving_only=False):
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
 # Pure exterior game-art silhouettes. Never structural specifications, traversability, safety or engineering.
 L=4.0
 def strip(x,w,Y,z,t):
  m.face([(x-w/2,-Y/2,z),(x+w/2,-Y/2,z),(x+w/2,Y/2,z),(x-w/2,Y/2,z)],t)
 def slab(x,w,Y,z,h,t):box((x,0,z+h*.5),(w,Y,h),t)
 def rail(x,z,t=5,n=4):
  for j in range(n):
   y=-1.88+3.76*j/max(1,n-1)
   if dam and j==n//2:continue
   beam((x,y,z),(x,y,z+.46),.07,t)
  if dam:
   beam((x,-2,z+.44),(x,-.25,z+.44),.09,t)
   beam((x,.45,z+.44),(x,2,z+.44),.09,t)
  else:beam((x,-2,z+.44),(x,2,z+.44),.09,t)
 def crown(w,h,t,edge=1):
  m.face([(-w/2,-2,h),(0,-2,h+.035),(0,2,h+.035),(-w/2,2,h)],t)
  m.face([(0,-2,h+.035),(w/2,-2,h),(w/2,2,h),(0,2,h+.035)],t)
  for sx in (-1,1):m.face([(sx*w/2,-2,h),(sx*w/2,2,h),(sx*w/2,2,.01),(sx*w/2,-2,.01)],edge)
 def planks(w,z,n,t=5,sag=False):
  for j in range(n):
   y=-2+(j+.5)*4/n;h=z-(.20*(1-(y/2)**2) if sag else 0)
   if dam and j==n//2:continue
   box((0,y,h),(w,4/n-.018,.075),t if j%3 else 6)
 def marks(x,w,z,broken=True):
  if not broken:strip(x,w,4,z,11)
  else:
   for y in (-1.45,-.48,.49,1.46):
    if dam and y==.49:continue
    m.face([(x-w/2,y-.25,z),(x+w/2,y-.25,z),(x+w/2,y+.25,z),(x-w/2,y+.25,z)],11)
 def crate(p,s=.18):box(p,(s,s,s),10)
 def wear_patch(x,y,z,w,h,t=4):
  m.face([(x-w*.5,y-h*.5,z),(x+w*.43,y-h*.48,z),(x+w*.50,y+h*.27,z),(x-w*.25,y+h*.50,z)],t)
 if i==0:
  for x in (-.47,.47):
   beam((x,-2,.22),(x,2,.22),.12,6)
   for y in (-1.55,0,1.55):
    beam((x,y,.02),(x,y,.23),.11,5)
  planks(1.11,.31,22 if near or master else 8,5 if not used else 6)
  rail(-.52,.34,5,4 if near or master else 3)
  rail(.52,.34,5,4 if near or master else 3)
  if maint:crate((.72,-1.47,.12))
 elif i==1:
  slab(0,2.44,4,0,.11,1);crown(2.14,.12,13 if not used else 15)
  for x in (-1.14,1.14):
   for j in range(8 if near or master else 4):
    y=-2+(j+.5)*4/(8 if near or master else 4)
    if dam and j==2 and x>0:continue
    box((x,y,.15),(.15,.47 if near or master else .98,.15),1 if j%2 else 13)
  if near or master:
   for y in (-1.55,-.55,.45,1.45):
    for x in (-.68,.05,.72):
     if dam and y==.45 and x==.05:continue
     m.face([(x-.29,y-.29,.158),(x+.28,y-.27,.159),(x+.31,y+.24,.160),(x-.26,y+.30,.161)],13)
  if dam:wear_patch(.23,.20,.165,.52,.47,7)
  if maint:crate((1.26,-1.4,.12))
 elif i==2:
  # Raised coastal bank: exterior silhouette, no actual seawall or bearing design.
  for x in (-1,1):
   m.face([(x*1.50,-2,.03),(x*1.50,2,.03),(x*.99,2,.50),(x*.99,-2,.50)],13)
  slab(0,2.02,4,.42,.13,1);strip(0,1.80,4,.558,7 if not used else 9)
  for x in (-.98,.98):
   n=6 if near or master else 3
   for j in range(n):
    if dam and j==2 and x>0:continue
    y=-2+(j+.5)*4/n;box((x,y,.63),(.20,4/n-.026,.19),1)
  if maint:crate((.81,-1.42,.74))
 elif i==3:
  slab(0,2.46,4,.01,.10,7)
  planks(2.40,.17,24 if near or master else 15,5 if not used else 6)
  for x in (-1.14,1.14):beam((x,-2,.23),(x,2,.23),.09,6)
  if maint:crate((1.35,-1.44,.12))
 elif i==4:
  slab(0,3.04,4,0,.08,9);crown(2.74,.09,3 if not used else 12)
  for x in (-1.23,1.23):strip(x,.035,4,.103,11)
  marks(0,.048,.132)
  if dam:wear_patch(.38,.18,.135,.80,.46,4)
  if maint:crate((1.53,-1.50,.12))
 elif i==5:
  slab(0,4.66,4,0,.08,1)
  for side in (-1,1):
   strip(side*1.13,1.73,4,.092,3 if not used else 12)
   slab(side*2.12,.39,4,.08,.08,13)
   marks(side*1.05,.035,.097)
  slab(0,.67,4,.08,.13,1)
  for j in range(6 if near or master else 3):
   y=-2+(j+.5)*4/(6 if near or master else 3)
   if dam and j==2:continue
   box((0,y,.22),(.47,4/(6 if near or master else 3)-.035,.04),0)
  if maint:crate((2.26,-1.50,.22))
 elif i==6:
  slab(0,3.12,4,1.03,.23,2 if not used else 12)
  strip(0,2.80,4,1.268,3);marks(0,.045,1.276)
  for x in (-1.48,1.48):
   slab(x,.13,4,1.25,.22,2)
   if near or master:beam((x,-2,1.51),(x,2,1.51),.055,14)
  for y in (-1.28,1.28):
   box((0,y,.10),(1.08,.76,.18),1)
   box((0,y,.58),(.48,.60,.93 if not dam else .78),2)
   box((0,y,1.01),(1.08,.70,.15),2)
  if maint:crate((1.33,-1.51,1.37))
 elif i==7:
  # Closed portal facade, opaque darkness behind opening; no interior tunnel or structure engineering.
  X=1.39;R=1.17;cz=1.26;n=12 if near or master else 7
  for x in (-1.55,1.55):box((x,0,.78),(.40,.55,1.53),2 if not used else 12)
  for j in range(n):
   a=j*PI/n;b=(j+1)*PI/n;ca,cb=math.cos(a),math.cos(b);sa,sb=math.sin(a),math.sin(b)
   if dam and j==n//2:continue
   p=[(X*ca,-.30,cz+R*sa),(X*cb,-.30,cz+R*sb),((X+.27)*cb,-.30,cz+(R+.28)*sb),((X+.27)*ca,-.30,cz+(R+.28)*sa)]
   q=[(x,.28,z) for x,y,z in p];m.face(p,2 if not used else 12);m.face(list(reversed(q)),2)
   for k in range(4):l=(k+1)%4;m.face([p[k],p[l],q[l],q[k]],2)
  # Dark flat occlusion surface immediately behind, intentionally no tunnel.
  silhouette=[(-X,.24,.02),(X,.24,.02),(X,.24,cz)]+[(X*math.cos(j*PI/n),.24,cz+R*math.sin(j*PI/n)) for j in range(1,n+1)]
  m.face(silhouette,4)
  slab(0,2.72,1.25,0,.06,3)
  if near or master:box((0,-.33,2.72),(.43,.06,.18),11)
  if maint:crate((1.55,-.48,.16))
 elif i==8:
  # Identical eight step positions across LODs; independent deterministic shape seeds.
  for j in range(8):
   y=-1.50+3*j/7;x=.24*math.sin(j*1.1);rr=random.Random(846200+j)
   z=.12+rr.uniform(-.02,.03);rx=.42+rr.uniform(-.03,.06)
   if dam and j==3:continue
   m.r=random.Random(721900+j)
   stone((x,y,z),rx,.26,.18,13 if not used else 1,s=7 if near or master else 5,n=3 if near or master else 2,a=.3*math.sin(j))
  if maint:crate((.59,-1.31,.10))
 elif i==9:
  n=19 if near or master else 9
  planks(1.02,.52,n,5 if not used else 6,True)
  for x in (-.51,.51):
   for y in (-1.90,1.90):
    beam((x,y,.04),(x,y,1.12),.105,5)
   points=[(x,-2+4*j/6,.92-.20*(1-((-2+4*j/6)/2)**2)) for j in range(7)]
   if dam:points=points[:4]
   if near or master:tube(points,[.035]*len(points),6,5)
   else:
    for a,b in zip(points,points[1:]):
     a,b=V(a),V(b);u=V((0,0,.028));m.face([a-u,a+u,b+u,b-u],6)
   for j in range(5 if near or master else 3):
    y=-1.55+3.1*j/(4 if near or master else 2);z=.32+.20*(y/2)**2
    if dam and j==2:continue
    beam((x,y,z),(x,y,z+.43),.025,6)
  if maint:crate((.66,-1.6,.16))
 return m
root=scene.collection;col=bpy.data.collections.new('OriginFall route exterior original masters');root.children.link(col)
records=[];export=[];masters=[]
for i,(n,name,desc,W,H) in enumerate(DATA):
 aid=f'INF-{n:06}';sub=bpy.data.collections.new(aid+' '+name);col.children.link(sub);loc=(i%5*7,i//5*7,0);rec={'id':aid,'name':name,'description':desc,'nodes':{}}
 for label,lod,state,steel in [('MASTER','MASTER','clean',False),('R0','R0','clean',False),('R1','R1','clean',False)]+[(x,'R1',x,False) for x in ('used','damaged','maintenance')]:
  o=create(i,lod,state,steel=steel).obj(aid+'_'+label,sub,loc if label=='MASTER' else (0,0,0));
  if label!='MASTER':
   import bmesh;bm=bmesh.new();bm.from_mesh(o.data);bmesh.ops.triangulate(bm,faces=list(bm.faces));bm.to_mesh(o.data);bm.free();o.data.update()
  o.data.calc_loop_triangles();rec['nodes'][label]={'triangles':len(o.data.loop_triangles),'masked_faces':sum(f.material_index==1 for f in o.data.polygons)}
  if label=='MASTER':masters.append(o)
  else:export.append(o);o.hide_set(True);o.hide_render=True
 records.append(rec)
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Infrastructure_Routes_001.blend'),compress=True)
for o in bpy.context.selected_objects:o.select_set(False)
for o in export:o.hide_set(False);o.hide_render=False;o.select_set(True)
bpy.context.view_layer.objects.active=export[0];bpy.ops.export_scene.gltf(filepath=str(out/'Infrastructure_Routes_001.glb'),export_format='GLB',use_selection=True,export_apply=False,export_texcoords=True,export_normals=True,export_materials='EXPORT',export_yup=True,export_cameras=False)
(out/'manifest.json').write_text(json.dumps({'pack':'Infrastructure Routes 001','records':records,'blender':bpy.app.version_string,'scope':'Exterior transport-route art modules only; no engineering, navigation, routing, terrain, security or gameplay.'},indent=2)+'\n')
