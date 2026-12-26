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
mat=bpy.data.materials.new('OriginFall inert energy service exterior materials');mat.use_nodes=True;mat.use_backface_culling=False
im=bpy.data.images.load(str(tex/'energy_materials.jpg'));im.pack();nt=mat.node_tree;bs=nt.nodes.get('Principled BSDF');bs.inputs['Roughness'].default_value=.88;t=nt.nodes.new('ShaderNodeTexImage');t.image=im;nt.links.new(t.outputs['Color'],bs.inputs['Base Color'])
DATA=[
(108,'Primitive solar thermal cooker','small reflective dish with dark closed pot silhouette on timber stand',1.45,1.08),
(113,'Thin-film flexible solar sheet','partly unfurled dark matte flexible sheet with rolled end',1.10,.18),
(121,'Solar thermal trough field','broad curved reflective exterior surface and angled end supports; inert module',2.65,1.22),
(122,'Portable folding PV charger','three hinged fabric-style rectangular dark panels and closed pouch',1.15,.12),
(136,'Swappable electric scooter pack','upright closed portable carry cassette with recessed face and carry handle',.35,.61),
(148,'Hand-crank emergency dynamo','compact enclosed hand-powered device silhouette with exterior folding crank',.48,.33),
(149,'Bicycle pedal generator','stationary bicycle-shaped exterior stand and closed neutral accessory housing',1.68,1.14),
(152,'Portable petrol generator','small closed mobile utility case in external frame with decorative wheels',1.04,.82)]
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
 # Visual art only; no radiation focus, real electrical/fuel/motor design, gears or internals.
 def flat_sheet(X,Y,points,t=11):
  rows=[]
  for y,z in points:rows.append([V((-X/2,y,z)),V((X/2,y,z))])
  for j in range(len(rows)-1):
   p,q=rows[j],rows[j+1];m.face([p[0],p[1],q[1],q[0]],t)
  for ss in (0,1):
   for j in range(len(rows)-1):
    p,q=rows[j][ss],rows[j+1][ss];m.face([p,q,q+V((0,0,.015)),p+V((0,0,.015))],14)
 def dish(c,r,depth,n,t=15):
  c=V(c);rings=[]
  for rr,z in ((.07,0),(.46,depth*.21),(1,depth)):
   rings.append([c+V((r*rr*math.cos(j*TAU/n),r*rr*math.sin(j*TAU/n),z)) for j in range(n)])
  for i0 in range(len(rings)-1):
   for j in range(n):
    k=(j+1)%n
    if dam and i0==1 and j==n//3:continue
    m.face([rings[i0][j],rings[i0+1][j],rings[i0+1][k],rings[i0][k]],t)
  m.face(rings[0],t)
 def wheel_shape(c,R,n,t=4):
  c=V(c)
  for j in range(n):
   a=j*TAU/n;b=(j+1)*TAU/n;u=V((math.cos(a),0,math.sin(a)));v=V((math.cos(b),0,math.sin(b)))
   m.face([c+u*R,c+v*R,c+v*R*.82,c+u*R*.82],t)
   if near or master:m.face([c+u*R,c+v*R,c+v*R+V((0,.045,0)),c+u*R+V((0,.045,0))],t)
  for j in range(6 if near or master else 3):
   a=j*TAU/(6 if near or master else 3);u=V((math.cos(a),0,math.sin(a)));v=V((-math.sin(a),0,math.cos(a)))
   m.face([c-v*.009,c+v*.009,c+u*R*.83+v*.009,c+u*R*.83-v*.009],14)
 def repair(c,sc=1):box(c,(.14*sc,.12*sc,.12*sc),10)
 if i==0:
  for j in range(3):
   a=j*TAU/3;beam((.58*math.cos(a),.58*math.sin(a),.01),(.22*math.cos(a),.22*math.sin(a),.65),.075,5)
  dish((0,0,.49),.65,.26,18 if near or master else 10 if mid else 8,12 if used else 15)
  lat((0,0,.67),[(0,.14),(.045,.20),(.23,.22),(.26,.19)],4,s=12 if near or master else 8)
  lat((0,0,.93),[(0,.20),(.035,.20),(.065,.10)],3,s=12 if near or master else 8)
  if not dam:box((0,0,1.015),(.09,.08,.04),14)
  if maint:repair((.46,-.32,.10),1.5)
 elif i==1:
  rows=[(-.64,.025),(-.26,.025),(.18,.025),(.42,.08),(.52,.18),(.46,.23)]
  if dam:rows=rows[:-1]
  flat_sheet(1.01,1.1,rows,12 if used else 11)
  # Decorative narrow flexible surface divisions, not a wiring diagram.
  for y,z in rows[:-2] if near or master else rows[:2]:
   box((0,y,z+.007),(.98,.013,.013),14)
  for x in (-.38,.38):
   if not dam:lat((x,.28,.013),[(0,.035),(.019,.035)],14,s=6)
  if maint:repair((.52,-.43,.055),.75)
 elif i==2:
  # Curved reflective decorative cladding with closed supports; non-functional.
  n=12 if near or master else 8 if mid else 6;Y=1.30;L=2.5
  for j in range(n):
   if dam and j==n-1:continue
   y=-Y/2+Y*j/n;y2=-Y/2+Y*(j+1)/n;z=.50+.48*(abs(y)/(Y/2))**1.65;z2=.50+.48*(abs(y2)/(Y/2))**1.65
   m.face([(-L/2,y,z),(L/2,y,z),(L/2,y2,z2),(-L/2,y2,z2)],12 if used else 15)
   for x in (-L/2,L/2):
    m.face([(x,y,z),(x,y2,z2),(x,y2,z2-.07),(x,y,z-.07)],14)
  for x in (-.94,.94):
   box((x,0,.09),(.29,.92,.18),1)
   beam((x,-.39,.13),(x,0,.49),.085,14);beam((x,.39,.13),(x,0,.49),.085,14)
  if near or master:box((0,0,.46),(2.47,.13,.065),14)
  if maint:repair((1.06,-.55,.15),1.6)
 elif i==3:
  for j,x in enumerate((-.38,0,.38)):
   if dam and j==2:continue
   box((x,0,.026),(.36,.55,.035),4)
   tilted_panel((x,0,.05),.32,.49,.02 if j!=1 else .0,12 if used else 11)
  # Opaque pouch / decorative hinged fabric case.
  box((0,-.32,.054),(.30,.15,.075),7)
  if not dam:beam((-.10,-.40,.08),(.10,-.40,.08),.025,14)
  if maint:repair((.55,-.15,.055),.85)
 elif i==4:
  # Closed portable item; no terminals, cells, chemistry or electrical components.
  box((0,0,.25),(.29,.20,.48),12 if used else 4)
  box((0,0,.493),(.32,.22,.045),8)
  box((0,-.11,.27),(.22,.025,.31),14)
  box((0,-.13,.32),(.12,.016,.045),10)
  for x in (-.10,.10):beam((x,0,.51),(x,0,.60),.031,14)
  if not dam:beam((-.10,0,.60),(.10,0,.60),.033,14)
  if near or master:
   for x in (-.11,.11):box((x,.11,.24),(.03,.02,.34),12)
  if maint:repair((.21,-.04,.06),.75)
 elif i==5:
  box((0,0,.15),(.40,.26,.25),14 if used else 8)
  box((0,-.14,.15),(.34,.026,.20),4)
  box((-.07,-.157,.16),(.12,.014,.08),10)
  tube([(.21,0,.17),(.26,0,.17)],[.054,.054],14,8 if near or master else 5)
  if not dam:
   beam((.26,0,.17),(.26,0,.31),.032,14)
   tube([(.26,0,.31),(.35,0,.31)],[.032,.032],5,6 if near or master else 4)
  if near or master:
   for x in (-.13,.02,.17):box((x,.14,.15),(.06,.016,.15),12)
  if maint:repair((-.26,-.12,.07),.8)
 elif i==6:
  # Stationary cycle exterior, not an operational pedal/generator mechanism.
  box((0,0,.045),(1.62,.52,.09),1)
  for x in (-.53,.53):
   wheel_shape((x,0,.35),.31,16 if near or master else 10 if mid else 8)
   for sy in (-1,1):
    if far:
     a=V((x,sy*.20,.075));b=V((x,0,.32));u=V((.028,0,0));m.face([a-u,a+u,b+u,b-u],14)
    else:beam((x,sy*.20,.075),(x,0,.32),.055,14)
  A=(-.53,0,.35);B=(-.13,0,.80);C=(.20,0,.37);D=(.47,0,.79);E=(.53,0,.35)
  for a,b in ((A,B),(B,C),(A,C),(B,D),(D,C),(D,E)):beam(a,b,.055,12 if used else 8)
  beam(B,(-.13,0,.94),.045,14);box((-.13,0,.96),(.27,.18,.065),4)
  beam(D,(.47,0,1.07),.04,14)
  if not dam:beam((.47,-.20,1.08),(.47,.20,1.08),.04,4)
  box((.27,.06,.24),(.32,.23,.24),14)
  if maint:repair((.63,-.19,.13),1.3)
 elif i==7:
  # Sealed exterior utility prop. No fuel tank, exhaust, engine or real internal assembly.
  box((0,0,.26),(.97,.61,.13),14)
  box((-.06,0,.51),(.72,.49,.42),12 if used else 8)
  box((-.06,-.258,.52),(.58,.024,.30),4)
  box((-.16,-.276,.57),(.20,.018,.12),12)
  if near or master:
   for x in (.03,.12,.21):box((x,-.275,.50),(.045,.021,.23),14)
  for x in (-.42,.42):
   for y in (-.31,.31):beam((x,y,.25),(x,y,.75),.045,14)
  for y in (-.31,.31):beam((-.42,y,.75),(.42,y,.75),.045,14)
  if not dam:beam((.42,-.31,.75),(.42,.31,.75),.045,14)
  for y in (-.34,.34):tube([(.23,y,.16),(.23,y+(.07 if y>0 else -.07),.16)],[.16,.16],4,10 if near or master else 6)
  if maint:repair((-.48,-.36,.14),1.35)
 return m
root=scene.collection;col=bpy.data.collections.new('OriginFall inert exterior energy fixture original masters');root.children.link(col)
records=[];export=[];masters=[]
for i,(n,name,desc,W,H) in enumerate(DATA):
 aid=f'ENG-{n:06}';sub=bpy.data.collections.new(aid+' '+name);col.children.link(sub);loc=(i%5*5,i//5*5,0);rec={'id':aid,'name':name,'description':desc,'nodes':{}}
 for label,lod,state,steel in [('MASTER','MASTER','clean',False),('R0','R0','clean',False),('R1','R1','clean',False),('R2','R2','clean',False)]+[(x,'R1',x,False) for x in ('used','damaged','maintenance')]:
  o=create(i,lod,state,steel=steel).obj(aid+'_'+label,sub,loc if label=='MASTER' else (0,0,0));
  if label!='MASTER':
   import bmesh;bm=bmesh.new();bm.from_mesh(o.data);bmesh.ops.triangulate(bm,faces=list(bm.faces));bm.to_mesh(o.data);bm.free();o.data.update()
  o.data.calc_loop_triangles();rec['nodes'][label]={'triangles':len(o.data.loop_triangles),'masked_faces':sum(f.material_index==1 for f in o.data.polygons)}
  if label=='MASTER':masters.append(o)
  else:export.append(o);o.hide_set(True);o.hide_render=True
 records.append(rec)
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Energy_Exterior_003.blend'),compress=True)
for o in bpy.context.selected_objects:o.select_set(False)
for o in export:o.hide_set(False);o.hide_render=False;o.select_set(True)
bpy.context.view_layer.objects.active=export[0];bpy.ops.export_scene.gltf(filepath=str(out/'Energy_Exterior_003.glb'),export_format='GLB',use_selection=True,export_apply=False,export_texcoords=True,export_normals=True,export_materials='EXPORT',export_yup=True,export_cameras=False)
(out/'manifest.json').write_text(json.dumps({'pack':'Energy Exterior 003','records':records,'blender':bpy.app.version_string,'scope':'Inert external art only; no working energy generation, fuel, electrical systems, engineering or gameplay.'},indent=2)+'\n')
