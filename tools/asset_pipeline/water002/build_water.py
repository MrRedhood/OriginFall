"""Original exterior water fixtures for Android.
R0 close, R1 simplified, R2 distant exterior.
No hydraulic simulation or below-grade interiors. Representative visual states.
"""
import bpy,math,random,json,sys
from mathutils import Vector
from pathlib import Path
TAU=math.tau;PI=math.pi;V=lambda p:Vector(p)
args=sys.argv[sys.argv.index('--')+1:];out=Path(args[0]).resolve();out.mkdir(parents=True,exist_ok=True);tex=Path(args[1]).resolve()
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
scene=bpy.context.scene;scene.unit_settings.system='METRIC'
mat=bpy.data.materials.new('OriginFall water infrastructure natural materials');mat.use_nodes=True;mat.use_backface_culling=False
im=bpy.data.images.load(str(tex/'water_materials.jpg'));im.pack();nt=mat.node_tree;bs=nt.nodes.get('Principled BSDF');bs.inputs['Roughness'].default_value=.88;t=nt.nodes.new('ShaderNodeTexImage');t.image=im;nt.links.new(t.outputs['Color'],bs.inputs['Base Color'])
DATA=[
(36,'Collapsible emergency bladder tank','closed low flexible padded reservoir exterior with seam',1.80,.55),
(37,'Mobile tanker trailer','closed horizontal water tank on wheeled trailer chassis',2.55,1.55),
(39,'Large modular reservoir tank','large low rectangular modular panel tank enclosure',2.40,1.55),
(47,'Earth-embankment reservoir','modular exterior graded earth embankment silhouette',3.6,1.75),
(48,'Rockfill dam reservoir','modular rock-faced embankment exterior segment',3.6,1.80),
(49,'Concrete gravity dam reservoir','modular straight concrete exterior wall profile',3.6,2.00),
(50,'Arch dam reservoir','curved exterior concrete wall segment',3.6,2.00),
(63,'Floating-solar reservoir','four-module tilted panel raft with visible flotation exterior',2.50,1.35),
(67,'Gravity-fed aqueduct','raised masonry two-arch exterior channel segment',3.60,2.30),
(69,'Timber water flume','raised timber open channel and braced support frame',3.20,1.50)]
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
   f.use_smooth=True;f.material_index=self.m[f.index]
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
 def axial_x(c,rings,t,sides=None):
  start=len(m.v);lat((0,0,0),rings,t,sides or N)
  cx,cy,cz=c
  for j in range(start,len(m.v)):
   x,y,z=m.v[j];m.v[j]=(cx+z,cy+x,cz+y)
 def wheel_y(c,R,sides):
  c=V(c);rr=[]
  for y,rad in ([(-.09,R*.90),(-.06,R),(.06,R),(.09,R*.90),(.105,R*.57)] if near or master else [(-.09,R*.94),(.09,R*.94),(.105,R*.57)] if mid else [(-.09,R*.94),(.09,R*.94)]):
   rr.append([c+V((rad*math.cos(k*TAU/sides),y,rad*math.sin(k*TAU/sides))) for k in range(sides)])
  for j in range(len(rr)-1):
   for k in range(sides):l=(k+1)%sides;m.face([rr[j][k],rr[j][l],rr[j+1][l],rr[j+1][k]],4 if j<3 else 14)
  m.face(rr[-1],14);m.face(list(reversed(rr[0])),4)
 def dam_section(X,base,crest,H,t,curved=False,rock=False):
  # Exterior illustrative silhouette only. No functional dam geometry or engineering dimensions.
  # cross section from ground-facing shore to dry side, capped as a decorative segment.
  if curved:
   n=10 if master else 7 if near else 4 if mid else 3;corners=[]
   for j in range(n+1):
    a=-.59+1.18*j/n;x=X*.5*math.sin(a)/math.sin(.59);y=base*.35*(1-math.cos(a))/max(.001,1-math.cos(.59))
    corners.append((x,y))
  else:
   n=(5 if near or master else 3 if mid else 1) if t==7 or rock else 1;corners=[(-X/2+X*j/n,.025*math.sin(j*1.9) if j not in (0,n) else 0) for j in range(n+1)]
  rows=[]
  profile=[(.025,-base*.52,0),(.18*H,-base*.42,0),(H,-crest*.5,0),(H,crest*.5,0),(.15*H,base*.47,0),(.025,base*.54,0)]
  if t==2:profile=[(.025,-crest*.53,0),(.18*H,-crest*.51,0),(H,-crest*.50,0),(H,crest*.5,0),(.15*H,base*.47,0),(.025,base*.54,0)]
  for z,y,f in profile:
   rows.append([V((x,y+cy,z)) for x,cy in corners])
  for j in range(len(rows)-1):
   tt=0 if j==2 and t==7 else t
   for k in range(n):m.face([rows[j][k],rows[j][k+1],rows[j+1][k+1],rows[j+1][k]],tt)
  m.face([r[0] for r in rows],t);m.face(list(reversed([r[-1] for r in rows])),t)
  # End faces are sealed decorative shell; no hidden interior.
  if rock:
   count=26 if master else 22 if near else 6 if mid else 3
   for ss in (-1,1):
    for j in range(count):
     x=r.uniform(-X*.46,X*.46);z=r.uniform(.17*H,.82*H);y=ss*(base*.47*(1-z/H)+crest*.5*(z/H)-.025)
     rx=r.uniform(.16,.29);ry=r.uniform(.08,.13);rz=r.uniform(.10,.18)
     stone((x,y,z),rx,ry,rz,1 if j%3 else 3,s=5 if near or master else 4,n=2,a=j*.2+ss*.3)

  else:
   count=5 if master or near else 3 if mid else 2
   if t in (1,2):
    for j in range(count):
     x=-X*.42+X*.84*j/max(1,count-1)
     if curved:continue
     m.face([(x-.012,base*.48,.15),(x+.012,base*.48,.15),(x+.012,crest*.51,H*.97),(x-.012,crest*.51,H*.97)],3)
     m.face([(x-.013,-crest*.535,.08),(x+.013,-crest*.535,.08),(x+.013,-crest*.505,H*.98),(x-.013,-crest*.505,H*.98)],3)
  if used:waterstrip((-X*.49,-base*.51,.13), (X*.49,-base*.51,.13),base*.34)
 def arch_bay(cx,cz,R,Y,t,n):
  # Ring segments with nonexplorable arch void, no structural sizing.
  for j in range(n):
   a=j*PI/n;b=(j+1)*PI/n
   pts=[V((cx+R*math.cos(a),-Y/2,cz+R*math.sin(a))),V((cx+R*math.cos(b),-Y/2,cz+R*math.sin(b))),V((cx+(R+.18)*math.cos(b),-Y/2,cz+(R+.18)*math.sin(b))),V((cx+(R+.18)*math.cos(a),-Y/2,cz+(R+.18)*math.sin(a)))]
   q=[v+V((0,Y,0)) for v in pts]
   m.face(pts,t);m.face(list(reversed(q)),t);m.face([pts[0],q[0],q[1],pts[1]],3);m.face([pts[2],pts[3],q[3],q[2]],t)
 if moving_only:
  if i==1:
   for sy in (-1,1):wheel_y((.44,sy*.50,.34),.31,12)
  elif i==8:waterstrip((-1.70,0,2.12),(1.70,0,2.12),.34)
  elif i==9:waterstrip((-1.48,0,1.25),(1.48,0,1.25),.34)
  return m
 if i==0:
  # Soft closed bladder shape, visible fill-state silhouette rather than internal volume.
  X=1.72;Y=1.10;h=.50 if used else .30 if dam else .40;n=20 if master else 12 if near else 8 if mid else 6
  rows=[]
  for z,f in [(.015,.77),(.06,.97),(h*.52,1),(h*.90,.88),(h,.60)]:
   row=[]
   for j in range(n):
    a=j*TAU/n;x=math.copysign(abs(math.cos(a))**.48,math.cos(a))*X/2*f;y=math.copysign(abs(math.sin(a))**.48,math.sin(a))*Y/2*f;row.append(V((x,y,z)))
   rows.append(row)
  for j in range(len(rows)-1):
   for k in range(n):l=(k+1)%n;m.face([rows[j][k],rows[j][l],rows[j+1][l],rows[j+1][k]],8 if not used else 12)
  m.face(rows[-1],8);m.face(list(reversed(rows[0])),8)
  for ss in (-1,1):
   # External seam/sling visual, not lifting instructions.
   m.face([(-X*.42,ss*Y*.49,.07),(X*.42,ss*Y*.49,.07),(X*.42,ss*Y*.49,.10),(-X*.42,ss*Y*.49,.10)],14)
  lat((X*.23,0,h*.91),[(0,.07),(.055,.065)],14,s=8 if near or master else 6)
  if maint:box((X*.36,-Y*.45,.10),(.19,.16,.16),5)
 elif i==1:
  # Closed water trailer, no vehicle controls or certified transport design.
  box((0,0,.27),(2.17,.79,.13),14)
  axial_x((- .91,0,.87),[(0,.30),(.12,.46),(.27,.51),(1.55,.51),(1.73,.45),(1.82,.30)],12 if used else 2,sides=16 if near or master else 8 if mid else 6)
  for x in (-.56,.56):
   box((x,0,.43),(.14,.70,.23),14)
  if near or master or mid:
   for x in (-.55,.55) if near or master else (0,):
    start=len(m.v);lat((0,0,0),[(0,.527),(.05,.527)],14,s=16 if near or master else 8,cap0=False,cap1=False)
    for j in range(start,len(m.v)):
     xx,yy,zz=m.v[j];m.v[j]=(x+zz,xx,.87+yy)
  if not omit_moving:
   for sy in (-1,1):wheel_y((.44,sy*.50,.34),.31,12 if near or master else 8 if mid else 6)
  tube([(-1.04,0,.25),(-1.48,0,.23)],[.04,.035],14,4)
  if not dam:lat((0,0,1.37),[(0,.12),(.07,.12),(.09,.10)],14,s=10 if near or master else 6)
  if maint:box((.82,-.41,.20),(.18,.16,.18),5)
 elif i==2:
  X=2.28;Y=1.62;h=1.32
  box((0,0,.07),(X*1.04,Y*1.04,.14),1)
  box((0,0,.14+h*.50),(X,Y,h),12 if used else 8)
  # Repeating exterior panel bays; near true ribs, mid/far thin facade lines.
  n=4 if near or master else 3 if mid else 2
  for x in [(-X*.45+X*.90*j/(n-1)) for j in range(n)]:
   for sy in (-1,1):box((x,sy*Y*.51,.14+h*.50),(.055,.045,h*.94),14)
  for y in (-Y*.44,Y*.44):
   for sx in (-1,1):box((sx*X*.51,y,.14+h*.50),(.045,.055,h*.94),14)
  box((0,0,1.46),(X*1.02,Y*1.02,.068),14)
  if not dam:box((-.40,0,1.51),(.38,.38,.07),12)
  tube([(X*.50,0,.29),(X*.60,0,.29)],[.055,.052],14,5 if near or master else 4)
  if maint:box((X*.47,-Y*.38,.15),(.23,.16,.18),5)
 elif i==3:
  dam_section(3.50,2.30,.55,1.55,7)
  # Grass crown and earthy side surface, not functional embankment.
  if not dam:box((0,0,1.57),(3.50,.55,.035),0)
  if near or master:
   for j in range(7):
    x=-1.55+.48*j;y=-.34-.03*(j%3);z=1.48-.06*(j%3);m.face([(x-.09,y,z),(x+.06,y-.07,z-.05),(x+.12,y+.02,z+.015),(x-.05,y+.04,z+.035)],0)
  if maint:box((1.30,.70,.15),(.30,.21,.25),6)
 elif i==4:
  dam_section(3.50,2.16,.48,1.64,13,rock=True)
  if not dam:box((0,0,1.66),(3.50,.47,.035),3)
  if maint:box((1.30,.67,.15),(.30,.21,.25),6)
 elif i==5:
  dam_section(3.50,1.75,.48,1.91,2)
  if not dam:
   for j in range(3 if near or master else 2):
    x=-1.37+2.74*j/max(1,2 if near or master else 1);box((x,0,1.95),(.095,.56,.085),14)
  if maint:box((1.30,.53,.15),(.30,.21,.25),6)
 elif i==6:
  dam_section(3.50,.78,.38,1.90,2,curved=True)
  # Visible segmented top cap; curved shape differs from straight wall.
  n=7 if near or master else 4 if mid else 3
  for j in range(n):
   a=-.59+1.18*j/n;b=-.59+1.18*(j+1)/n;x=3.5*.5*math.sin(a)/math.sin(.59);y=.78*.35*(1-math.cos(a))/max(.001,1-math.cos(.59));x2=3.5*.5*math.sin(b)/math.sin(.59);y2=.78*.35*(1-math.cos(b))/max(.001,1-math.cos(.59))
   if dam and j==n//2:continue
   m.face([(x,y-.20,1.92),(x2,y2-.20,1.92),(x2,y2+.20,1.92),(x,y+.20,1.92)],14)
  for ss in (-1,1):box((ss*1.74,.46,.96),(.20,.46,1.91),2)
  if near or master or mid:
   for j in range(1,n):
    a=-.59+1.18*j/n;x=3.5*.5*math.sin(a)/math.sin(.59);y=.78*.35*(1-math.cos(a))/max(.001,1-math.cos(.59));m.face([(x-.012,y-.204,.08),(x+.012,y-.204,.08),(x+.012,y-.194,1.88),(x-.012,y-.194,1.88)],3)
  if maint:box((1.20,.48,.15),(.30,.21,.25),6)
 elif i==7:
  # Floating array exterior, not a duplicate simulated reservoir.
  for y in (-.62,.62):
   axial_x((-1.11,y,.17),[(0,.11),(.13,.20),(2.09,.20),(2.23,.11)],14,sides=10 if near or master else 6)
  for x in (-.92,.92):beam((x,-.67,.38),(x,.67,.38),.07,14)
  for x in (-.55,.55):
   for y in (-.36,.36):
    if dam and x>0 and y>0:continue
    tilted_panel((x,y,.54),.99,.58,.25,12 if used else 8)
  if used:waterstrip((-1.22,-.75,.13),(1.22,-.75,.13),.30)
  if maint:box((.96,.55,.42),(.19,.17,.17),5)
 elif i==8:
  Y=.52;R=.64;cz=.77
  for x in (-1.56,0,1.56):box((x,0,.40),(.29,Y,.81),1)
  for x in (-.78,.78):arch_bay(x,cz,R,Y,1,10 if near or master else 6 if mid else 4)
  box((0,0,1.77),(3.52,.65,.21),1)
  for ss in (-1,1):
   if not dam or ss<0:box((0,ss*.29,2.05),(3.52,.12,.38),1)
  if not omit_moving and used:waterstrip((-1.70,0,2.12),(1.70,0,2.12),.34)
  if maint:box((1.42,.45,.14),(.24,.18,.22),5)
 elif i==9:
  X=3.12;Y=.52;z=1.12
  for x in (-1.30,0,1.30):
   for sy in (-1,1):beam((x,sy*.23,.015),(x,sy*.23,z),.075,6)
   beam((x,-.23,z-.05),(x,.23,z-.05),.065,5)
  for sy in (-1,1):beam((-1.27,sy*.23,.14),(0,sy*.23,z),.055,5)
  box((0,0,z+.08),(X,Y,.08),6)
  for ss in (-1,1):
   if not dam or ss<0:box((0,ss*Y*.45,z+.22),(X,.065,.28),5)
  if not omit_moving and used:waterstrip((-1.48,0,1.25),(1.48,0,1.25),.34)
  if maint:box((1.22,-.36,.15),(.25,.20,.18),5)
 return m
root=scene.collection;col=bpy.data.collections.new('OriginFall exterior water fixture original masters');root.children.link(col)
records=[];export=[];masters=[]
for i,(n,name,desc,W,H) in enumerate(DATA):
 aid=f'WTR-{n:06}';sub=bpy.data.collections.new(aid+' '+name);col.children.link(sub);loc=(i%5*5,i//5*5,0);rec={'id':aid,'name':name,'description':desc,'nodes':{}}
 for label,lod,state,steel in [('MASTER','MASTER','clean',False),('R0','R0','clean',False),('R1','R1','clean',False),('R2','R2','clean',False)]+[(x,'R1',x,False) for x in ('used','damaged','maintenance')]:
  o=create(i,lod,state,steel=steel).obj(aid+'_'+label,sub,loc if label=='MASTER' else (0,0,0));
  o.data.calc_loop_triangles();rec['nodes'][label]={'triangles':len(o.data.loop_triangles),'masked_faces':sum(f.material_index==1 for f in o.data.polygons)}
  if label=='MASTER':masters.append(o)
  else:export.append(o);o.hide_set(True);o.hide_render=True
 records.append(rec)
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Water_Reservoirs_002.blend'),compress=True)
for o in bpy.context.selected_objects:o.select_set(False)
for o in export:o.hide_set(False);o.hide_render=False;o.select_set(True)
bpy.context.view_layer.objects.active=export[0];bpy.ops.export_scene.gltf(filepath=str(out/'Water_Reservoirs_002.glb'),export_format='GLB',use_selection=True,export_apply=False,export_texcoords=True,export_normals=True,export_materials='EXPORT',export_yup=True,export_cameras=False)
(out/'manifest.json').write_text(json.dumps({'pack':'Water Reservoirs 002','records':records,'blender':bpy.app.version_string,'scope':'External art only, no water transfer, hydraulic mechanics, equipment certification or game integration.'},indent=2)+'\n')
