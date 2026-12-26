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
(70,'Roadside gasoline filling station','brand-free forecourt canopy and closed decorative service plinths',3.80,2.90),
(76,'Roadside EV slow charger','rounded freestanding public pedestal with dark display and hanging decorative cable',.55,1.25),
(78,'Home EV charging point','compact enclosed rounded wall-mounted charger with decorative cable loop',.55,.85),
(79,'Electric bus depot chargers','commercial overhead rectangular arch with closed hanging service head',2.40,2.80),
(81,'Battery swap station','wide closed exchange kiosk with staggered exterior access panels',2.80,1.85),
(91,'Portable field charging trailer','closed painted utility trailer silhouette with wheels and raised exterior panel',2.70,1.80),
(93,'Solar microgrid charging canopy','sloping photovoltaic shade roof on angled support and inert service kiosk',3.70,2.80),
(101,'Urban e-bike charging locker','tall street-level multi-door bicycle accessory locker exterior',1.45,1.85)]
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
 # Pure exterior silhouette rules; no equipment design, voltage, fuel, wiring or installation.
 def plaque(c,sz,t=10):box(c,sz,t)
 def pedestal(x,y,scale=1):
  box((x,y,.045*scale),(.44*scale,.37*scale,.09*scale),1)
  box((x,y,.59*scale),(.29*scale,.26*scale,1.03*scale),12 if used else 2)
  box((x,y-.14*scale,.79*scale),(.21*scale,.028*scale,.32*scale),4)
  box((x,y-.16*scale,.86*scale),(.14*scale,.018*scale,.11*scale),8)
  if not dam:box((x,y,1.14*scale),(.33*scale,.28*scale,.055*scale),8)
  if maint:box((x+.24*scale,y-.14*scale,.12*scale),(.18*scale,.14*scale,.17*scale),10)
 if i==0:
  box((0,0,.05),(3.62,2.36,.10),1)
  for x in (-1.43,1.43):
   box((x,0,1.27),(.13,.20,2.46),14)
   box((x,0,.19),(.25,.34,.30),2)
  box((0,0,2.52),(3.80,2.52,.16),2 if not used else 12)
  box((0,-1.25,2.50),(3.78,.08,.24),8)
  if not dam:box((0,1.25,2.50),(3.78,.08,.24),8)
  for x in (-.85,.85):
   box((x,0,.10),(.65,.75,.10),14)
   box((x,0,.54),(.42,.36,.80),2)
   box((x,-.19,.69),(.29,.025,.24),4)
   box((x,-.21,.66),(.19,.018,.06),10)
  if near or master:
   for x in (-1.15,1.15):box((x,-.94,2.41),(.44,.22,.025),15)
  if maint:box((1.23,-.74,.18),(.25,.19,.26),10)
 elif i==1:
  pedestal(0,0,1)
  if not dam:wire([(.15,.02,.92),(.27,.02,.75),(.28,.02,.28),(.20,.02,.18),(.13,.02,.30)])
 elif i==2:
  # Wall mounting plate is visual support only, not a wall construction assembly.
  box((0,.025,.49),(.45,.07,.64),14)
  # Rounded, closed housing stays fully in front of the visual mount.
  profile=[(-.16,.32),(.16,.32),(.21,.38),(.21,.64),(.16,.70),(-.16,.70),(-.21,.64),(-.21,.38)]
  back=[V((x,-.018,z)) for x,z in profile];front=[V((x*.92,-.25,.51+(z-.51)*.92)) for x,z in profile]
  m.face(list(reversed(back)),14);m.face(front,12 if used else 2)
  for j in range(len(profile)):
   k=(j+1)%len(profile);m.face([back[j],back[k],front[k],front[j]],12 if used else 2)
  box((0,-.265,.55),(.25,.025,.16),4)
  box((0,-.282,.57),(.15,.018,.06),8)
  if not dam:wire([(.14,-.10,.37),(.27,-.10,.25),(.26,-.10,.10),(.03,-.10,.06),(-.20,-.10,.13),(-.21,-.10,.32)])
  if maint:box((-.25,-.1,.37),(.12,.10,.15),10)
 elif i==3:
  box((0,0,.055),(2.25,1.05,.11),1)
  box((-.83,0,1.24),(.26,.34,2.37),12 if used else 2)
  box((-.83,0,.16),(.40,.47,.26),14)
  box((.05,0,2.43),(1.98,.36,.28),8)
  if not dam:box((.77,0,2.17),(.44,.52,.42),14)
  box((-.83,-.18,1.05),(.18,.025,.41),4)
  box((-.83,-.20,1.17),(.12,.02,.09),10)
  if near or master:box((.71,-.27,2.18),(.30,.025,.18),2)
  if maint:box((-.55,-.36,.17),(.23,.18,.25),10)
 elif i==4:
  box((0,0,.05),(2.80,1.05,.10),1)
  box((0,0,.90),(2.58,.91,1.62),12 if used else 8)
  box((0,0,1.76),(2.68,.98,.12),2)
  for x in (-.87,-.25,.37,.94):
   if dam and x==.37:continue
   box((x,-.466,.94),(.52,.04,1.38),2 if x==-.87 else 12)
   box((x-.17,-.494,.95),(.037,.03,.15),4)
  box((-.87,-.50,1.22),(.35,.026,.28),4)
  box((-.87,-.52,1.22),(.26,.018,.17),11)
  if near or master:
   for x in (-.25,.37,.94):box((x,-.50,1.46),(.34,.02,.05),10)
  if maint:box((1.22,-.6,.18),(.20,.25,.26),10)
 elif i==5:
  # Trailer exterior only, no electrical system or mechanical fitting.
  box((0,0,.42),(2.18,1.17,.16),14)
  box((-.11,0,1.02),(1.88,1.06,1.04),2 if not used else 12)
  box((-.11,0,1.57),(1.96,1.12,.075),8)
  for side in (-1,1):
   tube([(.20,side*.52,.29),(.20,side*.70,.29)],[.27,.27],4,12 if near or master else 8 if mid else 6)
   tube([(.20,side*.70,.29),(.20,side*.73,.29)],[.12,.12],14,8 if near or master else 5)
  beam((1.08,-.36,.42),(1.43,0,.40),.09,14)
  beam((1.08,.36,.42),(1.43,0,.40),.09,14)
  box((-.56,-.54,1.07),(.57,.035,.69),8)
  box((-.56,-.57,1.23),(.32,.018,.17),4)
  if not dam:tilted_panel((.25,0,1.61),1.25,.98,.12,11)
  if maint:box((-.82,-.68,.23),(.22,.20,.26),10)
 elif i==6:
  box((0,0,.055),(3.60,2.28,.11),1)
  for x in (-1.48,1.48):
   beam((x,.69,.10),(x,.45,2.32),.13,14)
   beam((x,.69,.10),(x,-.35,2.15),.09,14)
  beam((-1.72,-.88,2.14),(1.72,-.88,2.14),.10,14)
  beam((-1.72,.88,2.42),(1.72,.88,2.42),.10,14)
  for x in (-1.11,0,1.11):
   if dam and x==1.11:continue
   tilted_panel((x,0,2.16),1.08,1.82,.28,11 if not used else 12)
  pedestal(-1.18,.66,.68)
  if maint:box((1.30,.56,.18),(.20,.19,.26),10)
 elif i==7:
  box((0,0,.045),(1.42,.72,.09),1)
  box((0,0,.91),(1.26,.64,1.72),12 if used else 8)
  box((0,0,1.80),(1.35,.71,.09),2)
  for z in (.41,.93,1.45):
   for x in (-.29,.29):
    if dam and z==.93 and x==.29:continue
    box((x,-.334,z),(.53,.033,.45),2)
    box((x+.16,-.36,z),(.06,.022,.13),4)
  if near or master:box((0,-.35,1.70),(.88,.025,.09),10)
  if maint:box((.74,-.30,.16),(.17,.16,.22),10)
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
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Energy_Exterior_002.blend'),compress=True)
for o in bpy.context.selected_objects:o.select_set(False)
for o in export:o.hide_set(False);o.hide_render=False;o.select_set(True)
bpy.context.view_layer.objects.active=export[0];bpy.ops.export_scene.gltf(filepath=str(out/'Energy_Exterior_002.glb'),export_format='GLB',use_selection=True,export_apply=False,export_texcoords=True,export_normals=True,export_materials='EXPORT',export_yup=True,export_cameras=False)
(out/'manifest.json').write_text(json.dumps({'pack':'Energy Exterior 002','records':records,'blender':bpy.app.version_string,'scope':'Inert external art only; no working energy generation, fuel, electrical systems, engineering or gameplay.'},indent=2)+'\n')
