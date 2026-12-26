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
mat=bpy.data.materials.new('OriginFall water infrastructure natural materials');mat.use_nodes=True;mat.use_backface_culling=False
im=bpy.data.images.load(str(tex/'energy_materials.jpg'));im.pack();nt=mat.node_tree;bs=nt.nodes.get('Principled BSDF');bs.inputs['Roughness'].default_value=.88;t=nt.nodes.new('ShaderNodeTexImage');t.image=im;nt.links.new(t.outputs['Color'],bs.inputs['Base Color'])
DATA=[
(8,'Industrial waste-heat recovery','closed exterior radiator bank and sealed service housing',1.70,1.15),
(9,'Human treadwheel','wide timber treadwheel drum and upright outer frame',2.20,2.12),
(24,'Onshore wind turbine','tapered modern mast and three-blade exterior rotor',1.65,4.50),
(28,'Solar thermal tower','closed square receiver-head tower exterior module',1.25,3.80),
(31,'Tidal-stream turbine','inert submerged-style shrouded rotor exterior on low pedestal',1.55,1.34),
(32,'Wave-energy converter','three sealed floating shell modules with exterior links',2.75,.74),
(37,'Orbital solar collector','closed central exterior box with paired panel wings',3.20,1.10),
(38,'Space solar power receiver','speculative wide shallow receiver dish exterior on support',2.35,1.70),
(47,'Distribution transformer kiosk','closed pad-mounted service cabinet with external cooling ribs',1.45,1.32),
(48,'High-voltage transmission line','decorative lattice tower and sagging exterior line segment',3.20,4.70)]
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
 if moving_only:
  if i==1:drum((0,0,.99),.82,.78,14)
  elif i==2:rotor((0,-.17,3.48),1.34)
  elif i==4:rotor((0,-.14,.78),.43,3,True)
  return m
 if i==0:
  box((0,0,.06),(1.65,.83,.12),1)
  box((0,0,.58),(1.34,.68,.92),12 if used else 8)
  box((0,-.36,.61),(1.14,.045,.70),4)
  n=10 if near or master else 6 if mid else 4
  for j in range(n):
   if dam and j==n//2:continue
   x=-.52+1.04*j/max(1,n-1);box((x,-.394,.61),(.035,.035,.62),14)
  box((0,0,1.07),(1.40,.73,.085),2)
  tube([(-.66,0,.85),(-.78,0,.85)],[.05,.05],14,6 if near or master else 4)
  tube([(.66,0,.35),(.78,0,.35)],[.055,.055],14,6 if near or master else 4)
  if maint:box((.63,-.31,.14),(.17,.16,.19),5)
 elif i==1:
  for ss in (-1,1):
   beam((ss*.91,.46,.02),(ss*.74,.46,1.91),.095,5)
   beam((ss*.91,-.48,.02),(ss*.74,-.48,1.91),.085,6)
   beam((ss*.74,-.48,1.91),(ss*.74,.46,1.91),.08,5)
  beam((-.80,.46,1.90),(.80,.46,1.90),.10,5)
  if not omit_moving:drum((0,0,.99),.82,.78,14 if near or master else 8 if mid else 6)
  if maint:box((.81,-.47,.14),(.20,.17,.20),5)
 elif i==2:
  lat((0,0,0),[(.01,.29),(.065,.29),(.13,.21),(.45,.18),(2.4,.105),(3.43,.095)],2,s=N)
  box((0,.02,3.47),(.23,.42,.23),12 if used else 2)
  if not omit_moving:rotor((0,-.17,3.48),1.34)
  if maint:box((.27,-.20,.14),(.20,.16,.19),5)
 elif i==3:
  box((0,0,.08),(1.12,1.03,.16),1)
  lat((0,0,.16),[(0,.43),(.13,.43),(.25,.36),(2.42,.18),(2.92,.23)],2 if not used else 12,s=8 if near or master else 6)
  box((0,0,3.19),(.69,.69,.61),14)
  for ss in (-1,1):box((ss*.36,0,3.19),(.045,.55,.49),4)
  for j in range(4 if near or master else 2):
   yy=-.22+.44*j/max(1,3 if near or master else 1);box((0,-.36,3.19+yy),(.55,.035,.035),12)
  if not dam:box((0,0,3.53),(.75,.75,.09),2)
  if maint:box((.48,-.40,.14),(.22,.17,.20),5)
 elif i==4:
  # Closed exterior shrouded rotor and broad pedestal, no submerged operation.
  box((0,0,.08),(1.35,1.02,.16),14)
  for ss in (-1,1):beam((ss*.50,.24,.16),(ss*.31,.12,.59),.085,14)
  ring_y((0,.0,.79),.55,.095,16 if near or master else 10 if mid else 7)
  if not omit_moving:rotor((0,-.14,.78),.43,3,True)
  box((0,.24,.57),(.34,.36,.31),12)
  if maint:box((.48,-.30,.15),(.21,.17,.19),5)
 elif i==5:
  # Distinct floating shell modules; no mechanical link or energy design.
  for j in range(3):
   x=(j-1)*.86
   if dam and j==2:box((x,0,.23),(.68,.63,.25),14)
   else:shell_x((x-.37,0,.31),[(0,.24),(.08,.31),(.65,.31),(.74,.24)],12 if used else 2,10 if near or master else 6 if mid else 5)
   box((x,0,.62),(.25,.21,.10),14)
  for j in range(2):beam((-.48+j*.86,0,.32),(-.36+j*.86,0,.32),.075,14)
  if maint:box((.84,.25,.56),(.20,.15,.15),5)
 elif i==6:
  # Speculative inert collector panel assembly. No orbit, beam, propulsion or electrical design.
  box((0,0,.54),(.45,.58,.43),2 if not used else 12)
  box((0,0,.80),(.25,.30,.11),14)
  for ss in (-1,1):
   beam((ss*.24,0,.57),(ss*.60,0,.57),.055,14)
   if dam and ss==1:continue
   tilted_panel((ss*1.0,-.01,.55),1.22,.73,0,12 if used else 8)
  if maint:box((.12,-.25,.68),(.17,.14,.12),5)
 elif i==7:
  # Fictional shallow dish visual, no RF/microwave or transmission design.
  R=1.08;z=.79;n=20 if near or master else 12 if mid else 8
  lat((0,0,0),[(.01,.31),(.075,.31),(.17,.20),(.52,.15),(.65,.29)],14,s=10 if near or master else 6)
  rows=[]
  for r,h in [(.06,0),(.43,.09),(.78,.23),(R,.47)]:rows.append([V((r*math.cos(j*TAU/n),r*math.sin(j*TAU/n),z+h)) for j in range(n)])
  for j in range(len(rows)-1):
   for k in range(n):
    if dam and k==n//3:continue
    l=(k+1)%n;m.face([rows[j][k],rows[j][l],rows[j+1][l],rows[j+1][k]],2 if not used else 12)
  for k in range(3):
   a=k*TAU/3;beam((R*.83*math.cos(a),R*.83*math.sin(a),z+.35),(0,0,z+.73),.035,14)
  box((0,0,z+.76),(.18,.18,.15),14)
  if maint:box((.31,-.39,.13),(.21,.18,.19),5)
 elif i==8:
  box((0,0,.065),(1.42,.85,.13),1)
  box((0,0,.66),(1.18,.69,1.02),12 if used else 8)
  box((0,0,1.19),(1.22,.73,.085),2)
  for ss in (-1,1):
   box((ss*.28,-.36,.66),(.52,.045,.82),8)
   box((ss*.07,-.389,.66),(.035,.026,.10),14)
  # Closed external fins and neutral plaque only, no internal components.
  n=8 if near or master else 4 if mid else 3
  for j in range(n):
   if dam and j==n//2:continue
   z=.27+.64*j/max(1,n-1);box((.607,0,z),(.045,.55,.025),14)
  box((-.28,-.389,.85),(.16,.015,.10),10)
  if maint:box((.55,-.32,.14),(.19,.17,.20),5)
 elif i==9:
  # Decorative pylon, not electrical clearance, wiring, load or power-transfer design.
  for ss in (-1,1):
   for sy in (-1,1):beam((ss*.65,sy*.52,.015),(ss*.16,sy*.15,4.19),.060,12 if used else 14)
  for z in (.88,1.80,2.74,3.68) if near or master else (1.42,2.85,3.68) if mid else (2.30,3.68):
   w=.65*(1-z/4.3)+.16*z/4.3;d=.52*(1-z/4.3)+.15*z/4.3
   for ss in (-1,1) if not far else (-1,):beam((-w,ss*d,z),(w,ss*d,z),.035,12 if used else 14)
  for ss in (-1,1):
   if not far:beam((-.60,ss*.48,.22),(.18,ss*.16,4.06),.035,14)
   for z,x in ((3.40,1.10),(4.03,.76)):
    beam((0,0,z),(ss*x,0,z),.055,14)
    tube([(ss*x,0,z),(ss*x,0,z-.15)],[.032,.028],12,4)
    if not dam or ss<0:wire([(ss*x,0,z-.15),(ss*x,-.65,z-.29),(ss*x,-1.35,z-.31)])
  if maint:box((.52,-.39,.16),(.22,.18,.20),5)
 return m
root=scene.collection;col=bpy.data.collections.new('OriginFall inert exterior energy fixture original masters');root.children.link(col)
records=[];export=[];masters=[]
for i,(n,name,desc,W,H) in enumerate(DATA):
 aid=f'ENG-{n:06}';sub=bpy.data.collections.new(aid+' '+name);col.children.link(sub);loc=(i%5*5,i//5*5,0);rec={'id':aid,'name':name,'description':desc,'nodes':{}}
 for label,lod,state,steel in [('MASTER','MASTER','clean',False),('R0','R0','clean',False),('R1','R1','clean',False),('R2','R2','clean',False)]+[(x,'R1',x,False) for x in ('used','damaged','maintenance')]:
  o=create(i,lod,state,steel=steel).obj(aid+'_'+label,sub,loc if label=='MASTER' else (0,0,0));
  if n==48 and label!='MASTER':
   import bmesh;bm=bmesh.new();bm.from_mesh(o.data);bmesh.ops.triangulate(bm,faces=list(bm.faces));bm.to_mesh(o.data);bm.free();o.data.update()
  o.data.calc_loop_triangles();rec['nodes'][label]={'triangles':len(o.data.loop_triangles),'masked_faces':sum(f.material_index==1 for f in o.data.polygons)}
  if label=='MASTER':masters.append(o)
  else:export.append(o);o.hide_set(True);o.hide_render=True
 records.append(rec)
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Energy_Exterior_001.blend'),compress=True)
for o in bpy.context.selected_objects:o.select_set(False)
for o in export:o.hide_set(False);o.hide_render=False;o.select_set(True)
bpy.context.view_layer.objects.active=export[0];bpy.ops.export_scene.gltf(filepath=str(out/'Energy_Exterior_001.glb'),export_format='GLB',use_selection=True,export_apply=False,export_texcoords=True,export_normals=True,export_materials='EXPORT',export_yup=True,export_cameras=False)
(out/'manifest.json').write_text(json.dumps({'pack':'Energy Exterior 001','records':records,'blender':bpy.app.version_string,'scope':'Inert external art only; no working energy generation, fuel, electrical systems, engineering or gameplay.'},indent=2)+'\n')
