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
(24,'Stone arch bridge','single rounded masonry opening beneath stone road shell and low parapets',2.50,4.20),
(25,'Covered timber bridge','gable-roof wooden exterior with exposed weathered end panels and dark openings',2.10,4.20),
(26,'Floating pontoon bridge','wide board deck above separate rounded closed floating-style shells',2.48,4.20),
(27,'Iron truss bridge','open iron lattice silhouette around a narrow paved crossing deck',2.53,4.20),
(28,'Steel girder bridge','low paved deck with broad exposed side girders and closed masonry end facades',2.72,4.20),
(30,'Cable-stayed bridge','tall central tower with diagonal visual stays, clean deck and edge guards',2.78,4.20),
(31,'Suspension road bridge','paired tower silhouettes and curved dark hanging cable/rail outlines',2.78,5.10),
(32,'Rail viaduct','three masonry arch openings beneath a dark twin-rail crossing surface',2.15,5.10),
(33,'Movable bascule bridge','two closed deck halves above end blocks, optional open decorative alternative',2.50,4.20),
(36,'Mine narrow-gauge track','two thin dark rail strips on irregular weathered timber sleepers and gravel bed',1.28,4.20)]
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
 # Fictional exterior scenery only. Forms are not structural schemes, route designs,
 # engineering dimensions, actual transport standards, loads or real bridge mechanics.
 opened=state=='open'
 def slab(x,w,Y,z,h,t):box((x,0,z+h*.5),(w,Y,h),t)
 def surface(cx,cy,w,l,z,t):
  m.face([(cx-w/2,cy-l/2,z),(cx+w/2,cy-l/2,z),(cx+w/2,cy+l/2,z),(cx-w/2,cy+l/2,z)],t)
 def railbar(x,z,t=14,n=4,L=4.0):
  for j in range(n):
   y=-L/2+.12+(L-.24)*j/max(1,n-1)
   if dam and j==n//2:continue
   beam((x,y,z),(x,y,z+.24),.045,t)
  if not dam:beam((x,-L/2,z+.24),(x,L/2,z+.24),.055,t)
  else:beam((x,-L/2,z+.24),(x,.26,z+.24),.055,t)
 def deck(w,L,z,h=.13,t=2,track=False):
  slab(0,w,L,z,h,t)
  surface(0,0,w-.14,L,z+h+.008,9 if track else 3)
  if not track:
   for y in (-1.48,-.48,.52,1.52):
    if dam and y==.52:continue
    surface(0,y,.04,.48,z+h+.015,11)
 def abut(x,y,w,l,z,h,t=1):box((x,y,z+h*.5),(w,l,h),t)
 def planar_bar(a,b,w,t):
  a,b=V(a),V(b);axis=(b-a).normalized()
  u=axis.cross(V((1,0,0)))
  if u.length<.1:u=axis.cross(V((0,1,0)))
  u.normalize();u*=w*.5;m.face([a-u,a+u,b+u,b-u],t)
 def thin(a,b,w,t=14):
  if near or master:beam(a,b,w,t)
  else:planar_bar(a,b,w,t)
 def arch(cy,R,hcz,w,top,n,t=13):
  # Visible facade shell and shadowed hollow opening; no real arch/foundation design.
  for j in range(n):
   a=j*PI/n;b=(j+1)*PI/n
   if dam and j==n//2:continue
   pa=(cy+R*math.cos(a),hcz+R*.80*math.sin(a));pb=(cy+R*math.cos(b),hcz+R*.80*math.sin(b))
   qa=(cy+(R+.19)*math.cos(a),hcz+(R+.19)*.80*math.sin(a));qb=(cy+(R+.19)*math.cos(b),hcz+(R+.19)*.80*math.sin(b))
   for x in (-w/2,w/2):
    m.face([(x,*pa),(x,*pb),(x,*qb),(x,*qa)],t)
    m.face([(x,*qa),(x,*qb),(x,qb[0],top),(x,qa[0],top)],t)
   m.face([(-w/2,*pa),(w/2,*pa),(w/2,*pb),(-w/2,*pb)],1)
 def gable_roof(w,L,z,h,t):
  for sx in (-1,1):
   pts=[(0,-L/2,z+h),(sx*w/2,-L/2,z),(sx*w/2,L/2,z),(0,L/2,z+h)]
   m.face(pts,t);m.face([V(x)+V((0,0,-.06)) for x in reversed(pts)],6)
   m.face([(0,-L/2,z+h),(sx*w/2,-L/2,z),(sx*w/2,-L/2,z-.06),(0,-L/2,z+h-.06)],5)
   m.face([(0,L/2,z+h),(sx*w/2,L/2,z),(sx*w/2,L/2,z-.06),(0,L/2,z+h-.06)],5)
 def float_shell(c,L,R,t,n):
  # Exterior rounded shells, not buoyancy or marine engineering.
  c=V(c);rows=[]
  profile=((-L/2,R*.55,R*.65),(-L*.30,R,R),(.30*L,R,R),(L/2,R*.55,R*.65)) if near or master else ((-L/2,R*.78,R*.85),(L/2,R*.78,R*.85))
  for y,rx,rz in profile:
   rows.append([c+V((rx*math.cos(j*TAU/n),y,rz*math.sin(j*TAU/n))) for j in range(n)])
  for p,q in zip(rows,rows[1:]):
   for j in range(n):k=(j+1)%n;m.face([p[j],p[k],q[k],q[j]],t)
  m.face(list(reversed(rows[0])),t);m.face(rows[-1],t)
 def train_rails(w,L,z,n):
  for j in range(n):
   y=-L/2+(j+.5)*L/n
   if dam and j==n//2:continue
   box((0,y,z),(w*.76,.12,.055),6 if used else 5)
  for x in (-w*.22,w*.22):beam((x,-L/2,z+.07),(x,L/2,z+.07),.045,14)
 def bridge_case(x,y,z,w=.18):box((x,y,z),(w,w,w),10)
 if i==0:
  slab(0,2.28,4.12,1.23,.13,1);surface(0,0,2.03,4.12,1.371,13 if not used else 15)
  arch(0,1.32,.07,2.05,1.23,14 if near or master else 7,15 if used else 13)
  for y in (-1.75,1.75):abut(0,y,2.14,.68,.025,1.20,13)
  for x in (-1.05,1.05):
   slab(x,.16,4.12,1.36,.24,1)
   if near or master:
    for y in (-1.50,-.75,0,.75,1.50):
     if dam and y==0 and x>0:continue
     box((x,y,1.62),(.19,.20,.065),13)
  if maint:bridge_case(.94,-1.52,1.51,.20)
 elif i==1:
  slab(0,1.85,4.12,.38,.13,6)
  for y in (-1.71,1.71):abut(0,y,1.81,.57,.01,.36,1)
  for x in (-.89,.89):
   box((x,0,.77),(.085,4.12,.53),6 if used else 5)
   for j in range(5 if near or master else 3):
    y=-1.95+3.90*j/(4 if near or master else 2)
    if dam and j==2:continue
    thin((x,y,.51),(x,y,1.70),.085,5)
   beam((x,-2.06,1.62),(x,2.06,1.62),.09,5)
  gable_roof(2.12,4.20,1.67,.49,6 if used else 5)
  # Dark flat interior occluder near central wall, no explorable interiors.
  m.face([(-.79,0,.53),(.79,0,.53),(.79,0,1.61),(0,0,2.05),(-.79,0,1.61)],4)
  for y in (-2.04,2.04):
   m.face([(-.93,y,1.68),(.93,y,1.68),(0,y,2.10)],6)
  if maint:bridge_case(.98,-1.65,.46)
 elif i==2:
  # Broad closed pontoon-like visual forms, no flotation or load model.
  for j in range(4):
   y=-1.55+1.04*j
   if dam and j==2:continue
   for x in (-.70,.70):
    float_shell((x,y,.24),.87,.28,12 if used else 8,7 if near or master else 5)
  slab(0,2.21,4.12,.46,.10,5)
  for j in range(14 if near or master else 7):
   y=-2+(j+.5)*4/(14 if near or master else 7)
   if dam and j==4:continue
   surface(0,y,2.07,4/(14 if near or master else 7)-.016,.569,5 if (j%2 and not used) else 6)
  for x in (-1.05,1.05):railbar(x,.57,6,4 if near or master else 3,4.1)
  if maint:bridge_case(.92,-1.63,.67)
 elif i==3:
  deck(2.18,4.12,.45,.15,14 if not used else 12)
  for y in (-1.80,1.80):abut(0,y,2.17,.50,.025,.44,1)
  for x in (-1.06,1.06):
   beam((x,-2,.62),(x,2,.62),.09,14);beam((x,-1.50,1.88),(x,1.50,1.88),.095,14)
   for j in range(4):
    y=-1.50+j;thin((x,y,.63),(x,y,1.88),.065,12 if used else 14)
   for j in range(3):
    y=-1.50+j
    if dam and j==1 and x>0:continue
    a,b=((x,y,.63),(x,y+1,1.88)) if j%2==0 else ((x,y,1.88),(x,y+1,.63));thin(a,b,.065,14)
   for sy in (-1,1):thin((x,sy*2,.63),(x,sy*1.5,1.88),.075,14)
  if near or master:
   for y in (-1.5,0,1.5):beam((-1.06,y,1.88),(1.06,y,1.88),.075,14)
  if maint:bridge_case(.85,-1.64,.70)
 elif i==4:
  deck(2.45,4.12,.82,.16,2)
  for y in (-1.70,1.70):abut(0,y,2.17,.63,.03,.81,1)
  for x in (-.82,.82):
   box((x,0,.64),(.19,4.12,.30),12 if used else 14)
   box((x,0,.77),(.27,4.12,.055),14)
   box((x,0,.53),(.27,4.12,.055),14)
   if near or master:
    for y in (-1.25,-.42,.42,1.25):
     if dam and y==.42 and x>0:continue
     box((x,y,.65),(.28,.065,.30),12)
  for x in (-1.16,1.16):railbar(x,.99,14,3,4.1)
  if maint:bridge_case(.95,-1.5,1.08)
 elif i==5:
  deck(2.48,4.12,.50,.14,2 if not used else 12)
  for x in (-.98,.98):
   beam((x,0,.07),(x,0,2.42),.16,2)
   beam((x,0,2.42),(x*.74,0,2.98),.14,2)
   for j,y in enumerate((-.52,-1.18,-1.92,.52,1.18,1.92)):
    if not near and not master and j in (0,3):continue
    if dam and j==4 and x>0:continue
    thin((x,0,2.42+(.10 if abs(y)<1 else .34)),(x,y,.69),.029,14)
  beam((-.98,0,2.44),(.98,0,2.44),.15,2)
  for x in (-1.17,1.17):slab(x,.09,4.12,.65,.16,14)
  if maint:bridge_case(.95,-1.63,.79)
 elif i==6:
  deck(2.50,5.02,.46,.14,2 if not used else 12)
  for y in (-1.41,1.41):
   for x in (-1.02,1.02):
    beam((x,y,.04),(x,y,2.60),.20,2)
   beam((-1.02,y,2.60),(1.02,y,2.60),.18,2)
   abut(0,y,2.27,.48,.03,.43,1)
  for x in (-1.08,1.08):
   P=[(x,-2.5,.76),(x,-1.41,2.63),(x,-.91,1.85),(x,-.45,1.46),(x,0,1.35),(x,.45,1.46),(x,.91,1.85),(x,1.41,2.63),(x,2.5,.76)]
   if dam and x>0:P=P[:6]
   if near or master:tube(P,[.042]*len(P),14,5)
   else:
    for a,b in zip(P,P[1:]):planar_bar(a,b,.057,14)
   for p in P[2:-2] if near or master else P[2:-2:2]:
    if dam and p[1]==.45:continue
    thin(p,(x,p[1],.64),.022,14)
   slab(x,.09,5.02,.62,.14,14)
  if maint:bridge_case(.91,-2.17,.75)
 elif i==7:
  deck(1.90,5.02,1.60,.13,13 if not used else 15,True)
  for cy in (-1.60,0,1.60):arch(cy,.66,.20,1.67,1.60,10 if near or master else 4,13 if not used else 15)
  for y in (-2.35,-.80,.80,2.35):abut(0,y,1.73,.27,.025,1.57,13)
  train_rails(1.66,5.02,1.79,17 if near or master else 6)
  if maint:bridge_case(.94,-2.10,1.83)
 elif i==8:
  z=.56
  for sy in (() if moving_only else (-1,1)):
   y=sy*1.78;abut(0,y,2.36,.44,.03,.55,2 if not used else 12)
   # Closed generic decorative end housing, no movement mechanism.
   box((sy*1.00,y,.80),(.25,.36,.39),14)
  # Two inert deck surfaces; in open artwork rotate the visible leaves only.
  for sy in (() if omit_moving else ((moving_side,) if moving_side else (-1,1))):
   a=len(m.v);box((0,sy*.91,z),(2.24,1.80,.13),2 if not used else 12)
   surface(0,sy*.91,2.00,1.78,z+.071,3)
   surface(0,sy*.91,.04,.75,z+.080,11)
   for x in (-1.06,1.06):box((x,sy*.91,z+.17),(.065,1.80,.24),14)
   if opened:
    pivot=sy*1.81;ang=-sy*.82;co=math.cos(ang);si=math.sin(ang)
    for k in range(a,len(m.v)):
     x,y0,z0=m.v[k];y=y0-pivot;zz=z0-z;m.v[k]=(x,pivot+y*co-zz*si,z+y*si+zz*co)
  if dam:box((.92,.32,.76),(.22,.42,.09),12)
  if maint:bridge_case(.91,-1.45,.73)
 elif i==9:
  slab(0,1.20,4.12,.015,.08,9 if not used else 7)
  train_rails(1.03,4.12,.145,23 if near or master else 12)
  if near or master:
   for y in (-1.52,-.43,.64,1.71):
    if dam and y==.64:continue
    box((.43,y,.13),(.14,.08,.045),13)
  if maint:bridge_case(.70,-1.5,.13)
 return m
root=scene.collection;col=bpy.data.collections.new('OriginFall route exterior original masters');root.children.link(col)
records=[];export=[];masters=[]
for i,(n,name,desc,W,H) in enumerate(DATA):
 aid=f'INF-{n:06}';sub=bpy.data.collections.new(aid+' '+name);col.children.link(sub);loc=(i%5*7,i//5*7,0);rec={'id':aid,'name':name,'description':desc,'nodes':{}}
 variants=[('MASTER','MASTER','clean',False),('R0','R0','clean',False),('R1','R1','clean',False)]+[(x,'R1',x,False) for x in ('used','damaged','maintenance')]
 if n==33:variants.append(('open','R1','open',False))
 for label,lod,state,steel in variants:
  o=create(i,lod,state,steel=steel).obj(aid+'_'+label,sub,loc if label=='MASTER' else (0,0,0));
  if label!='MASTER':
   import bmesh;bm=bmesh.new();bm.from_mesh(o.data);bmesh.ops.triangulate(bm,faces=list(bm.faces));bm.to_mesh(o.data);bm.free();o.data.update()
  o.data.calc_loop_triangles();rec['nodes'][label]={'triangles':len(o.data.loop_triangles),'masked_faces':sum(f.material_index==1 for f in o.data.polygons)}
  if label=='MASTER':masters.append(o)
  else:export.append(o);o.hide_set(True);o.hide_render=True
 records.append(rec)
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Infrastructure_Bridges_002.blend'),compress=True)
for o in bpy.context.selected_objects:o.select_set(False)
for o in export:o.hide_set(False);o.hide_render=False;o.select_set(True)
bpy.context.view_layer.objects.active=export[0];bpy.ops.export_scene.gltf(filepath=str(out/'Infrastructure_Bridges_002.glb'),export_format='GLB',use_selection=True,export_apply=False,export_texcoords=True,export_normals=True,export_materials='EXPORT',export_yup=True,export_cameras=False)
(out/'manifest.json').write_text(json.dumps({'pack':'Infrastructure Bridges 002','records':records,'blender':bpy.app.version_string,'scope':'Exterior transport-route art modules only; no engineering, navigation, routing, terrain, security or gameplay.'},indent=2)+'\n')
