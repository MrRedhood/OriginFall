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
(70,'Waterwheel lifting station','paddled exterior wheel and shallow open channel base',2.20,2.00),
(71,'Chain pump station','tall timber frame with visible bucket-loop silhouette',1.40,2.10),
(72,'Screw water lift','inclined exterior helix visual in open support frame',2.30,1.78),
(84,'Canal lock and gate','stone channel module and two diagonal wooden gate panels',2.80,1.45),
(85,'Automated canal sluice','upright vertical gate and closed control-cabinet exterior',2.30,1.75),
(91,'Sprinkler irrigation array','short pipe rail and three exposed sprinkler heads',2.50,.65),
(92,'Center-pivot irrigation machine','modular wheeled truss and field pipe profile',3.25,1.40),
(93,'Drip irrigation manifold','compact exposed pipe junction and visible valve handles',1.24,.68),
(102,'Soil-moisture sensing station','small sealed sensor-post enclosure and panel',.66,1.26),
(108,'Community drinking-water kiosk','open-front sheltered exterior dispensing counter and basin',2.10,2.15)]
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
 def wheel_y(c,R,sides):
  c=V(c);rr=[]
  for y,rad in ([(-.09,R*.90),(-.06,R),(.06,R),(.09,R*.90),(.105,R*.57)] if near or master else [(-.09,R*.94),(.09,R*.94),(.105,R*.57)] if mid else [(-.09,R*.94),(.09,R*.94)]):
   rr.append([c+V((rad*math.cos(k*TAU/sides),y,rad*math.sin(k*TAU/sides))) for k in range(sides)])
  for j in range(len(rr)-1):
   for k in range(sides):l=(k+1)%sides;m.face([rr[j][k],rr[j][l],rr[j+1][l],rr[j+1][k]],4 if j<3 else 14)
  m.face(rr[-1],14);m.face(list(reversed(rr[0])),4)
 def paddled_wheel(c,R,n):
  c=V(c);seg=14 if near or master else 8 if mid else 6
  for j in range(seg):
   a=j*TAU/seg;b=(j+1)*TAU/seg;u=V((math.cos(a),0,math.sin(a)));v=V((math.cos(b),0,math.sin(b)))
   for sy in (-1,1):
    q=c+V((0,sy*.10,0));m.face([q+u*R,q+v*R,q+v*R*.79,q+u*R*.79],5)
   m.face([c+u*R+V((0,-.10,0)),c+v*R+V((0,-.10,0)),c+v*R+V((0,.10,0)),c+u*R+V((0,.10,0))],6)
  for j in range(n):
   if dam and j==n//3:continue
   a=j*TAU/n;u=V((math.cos(a),0,math.sin(a)));v=V((-math.sin(a),0,math.cos(a)))
   m.face([c-v*.04,c+v*.04,c+u*R*.84+v*.04,c+u*R*.84-v*.04],6)
   # Large visible paddle face; no actual wheel engineering.
   p=c+u*R*.88
   m.face([p-u*.14+V((0,-.20,0)),p+u*.09+V((0,-.20,0)),p+u*.09+V((0,.20,0)),p-u*.14+V((0,.20,0))],5 if not used else 6)
  tube([c+V((0,-.16,0)),c+V((0,.20,0))],[.075,.075],14,8 if near or master else 5 if mid else 4)
 def chain_wheel(c,R,n=8):
  c=V(c);rr=[]
  for y,rad in [(-.05,R),(.05,R)]:rr.append([c+V((rad*math.cos(k*TAU/n),y,rad*math.sin(k*TAU/n))) for k in range(n)])
  for k in range(n):l=(k+1)%n;m.face([rr[0][k],rr[0][l],rr[1][l],rr[1][k]],14)
  m.face(rr[0],6);m.face(list(reversed(rr[1])),6)
 def helix(c,p,q,R):
  # Abstract inclined ribbon form. No real screw sizing, pitch or hydraulic calculation.
  p,q=V(p),V(q);axis=(q-p).normalized();u=axis.cross(V((0,0,1))).normalized();v=axis.cross(u);n=54 if master else 36 if near else 18 if mid else 12
  for j in range(n):
   pts=[]
   for k in (j,j+1):
    t=k/n;a=t*TAU*3;center=p.lerp(q,t);rad=u*math.cos(a)+v*math.sin(a);pts.extend([center+rad*R*.32,center+rad*R])
   m.face([pts[0],pts[1],pts[3],pts[2]],14 if not used else 12)
  tube([p,q],[R*.12,R*.12],6,6 if near or master else 4)
 def gate_panel(a,b,z,H,t=5,damage=False):
  a,b=V(a),V(b); # closed exterior panel, visual only
  axis=(b-a).normalized();v=Vector((0,0,1));p=a+v*z;q=b+v*z
  if damage:q=q-v*.08
  m.face([p,q,q+v*H,p+v*H],t)
  beam(p+v*.08,q+v*.08,.055,6);beam(p+v*(H-.08),q+v*(H-.08),.055,6)
  if near or master:beam(p+v*.08,q+v*(H-.08),.047,6)
 def spray_dots(p,scale):
  # Sparse decorative translucent-looking opaque blue dots, no fluid particle simulation.
  p=V(p)
  for j in range(3):
   a=j*TAU/3;x=p+V((math.cos(a)*scale,math.sin(a)*scale,.07));u=V((math.cos(a),math.sin(a),0))*.022;v=V((0,0,.018));m.face([x-u,x+u,x+v],11)
 if moving_only:
  if i==0:paddled_wheel((.13,0,.93),.78,10)
  elif i==2:helix((0,0,0),(-.90,0,.24),(.90,0,1.45),.21)
  elif i==3:gate_panel((-.90,-.14,0),(0,.24,0),.14,.78,5)
  elif i==4:box((0,-.06,.66),(.96,.12,.92),14)
  return m
 if i==0:
  # Shallow exterior channel shell and distinctive paddle wheel.
  basin(0,-.42,.025,1.98,.68,.23,5,11 if used else None,.055)
  for ss in (-1,1):
   beam((ss*.83,.20,.02),(ss*.71,.20,1.82),.092,6)
   beam((ss*.80,-.55,.02),(ss*.71,.20,1.82),.070,5)
  beam((-.75,.20,1.82),(.75,.20,1.82),.09,5)
  if not omit_moving:paddled_wheel((.13,0,.93),.78,10 if near or master else 6 if mid else 4)
  if maint:box((.72,-.36,.12),(.20,.15,.17),5)
 elif i==1:
  # Bucket-loop visual on closed support frame, not chain pump design.
  for ss in (-1,1):
   beam((ss*.56,.18,.025),(ss*.48,.18,1.95),.09,5)
   beam((ss*.55,-.30,.025),(ss*.48,.18,1.95),.07,6)
  beam((-.55,.18,1.95),(.55,.18,1.95),.10,5)
  for z in (.40,1.72):chain_wheel((0,-.12,z),.24,12 if near or master else 8 if mid else 6)
  for ss in (-1,1):beam((ss*.23,-.12,.42),(ss*.23,-.12,1.70),.035,14 if not used else 12)
  n=6 if near or master else 4 if mid else 3
  for j in range(n):
   if dam and j==n//2:continue
   z=.46+1.10*j/max(1,n-1);ss=-1 if j%2 else 1
   # Short external cup proxy, not exact bucket geometry.
   box((ss*.25,-.18,z),(.14,.14,.11),6)
  if far:
   m.face([(-.56,-.64,.02),(.56,-.64,.02),(.56,-.065,.02),(-.56,-.065,.02)],5)
   for y in (-.64,-.065):m.face([(-.56,y,.02),(.56,y,.02),(.56,y,.17),(-.56,y,.17)],5)
  else:basin(0,-.35,.02,1.12,.57,.15,5,11 if used else None,.045)
  if maint:box((.48,-.32,.12),(.20,.17,.18),5)
 elif i==2:
  # Inclined open exterior decorative helix and supporting trough; no operational dimensions.
  p=V((-.90,0,.24));q=V((.90,0,1.45))
  for ss in (-1,1):
   beam((p.x,ss*.27,.02),(p.x,ss*.27,.27),.07,6)
   beam((q.x,ss*.27,.02),(q.x,ss*.27,1.45),.09,6)
   beam((p.x,ss*.27,.29),(q.x,ss*.27,1.50),.07,5)
  # External open frame bottom, water visible only as a representative lower strip.
  m.face([p+V((0,-.26,-.22)),q+V((0,-.26,-.22)),q+V((0,.26,-.22)),p+V((0,.26,-.22))],5)
  if not dam:m.face([p+V((0,.26,-.22)),q+V((0,.26,-.22)),q+V((0,.26,.10)),p+V((0,.26,.10))],5)
  if not omit_moving:helix((0,0,0),p,q,.21)
  if used:m.face([p+V((0,-.18,-.19)),q+V((0,-.18,-.19)),q+V((0,.18,-.19)),p+V((0,.18,-.19))],11)
  if maint:box((.75,-.29,.12),(.21,.17,.20),5)
 elif i==3:
  X=2.72;Y=1.80
  box((0,0,.05),(X,Y,.10),1)
  for sx in (-1,1):
   box((sx*X*.46,0,.43),(.26,Y,.76),1)
   box((sx*X*.46,.24,.87),(.30,.37,.15),3)
  if not omit_moving:gate_panel((-.90,-.14,0),(0,.24,0),.14,.78,5,dam)
  gate_panel((.90,-.14,0),(0,.24,0),.14,.62 if dam else .78,5)
  for x in (-.90,.90):tube([(x,-.14,.13),(x,-.14,1.03)],[.055,.055],14,6 if near or master else 4)
  if used:waterstrip((0,-.84,.13),(0,.84,.13),1.72)
  if maint:box((1.14,.57,.13),(.22,.17,.21),5)
 elif i==4:
  # Upright decorative vertical panel and closed service casing, no real gate control.
  box((0,0,.06),(2.18,1.20,.12),1)
  for ss in (-1,1):
   box((ss*.87,0,.70),(.24,.40,1.28),1)
   beam((ss*.57,0,.12),(ss*.57,0,1.64),.075,14)
  beam((-.60,0,1.64),(.60,0,1.64),.095,14)
  if not omit_moving:box((0,-.06,.66),(.96,.12,.76 if dam else .92),12 if used else 14)
  box((.99,.25,.88),(.24,.25,.40),12)
  if used:waterstrip((0,-.54,.16),(0,.54,.16),1.50)
  if maint:box((.90,-.32,.14),(.23,.17,.20),5)
 elif i==5:
  X=2.44;z=.075
  tube([(-X*.50,0,z),(X*.50,0,z)],[.041,.041],14,8 if near or master else 5 if mid else 4)
  for j in range(3):
   x=-.92+.92*j;box((x,0,.038),(.20,.19,.065),1)
   tube([(x,0,z),(x,0,.47)],[.031,.025],14,6 if near or master else 4)
   if not dam or j!=1:
    lat((x,0,.46),[(0,.052),(.035,.072),(.06,.04)],12 if used else 14,s=10 if near or master else 6 if mid else 4)
    if not far:tube([(x-.052,0,.49),(x+.052,0,.49)],[.016,.016],14,4)
   if used:spray_dots((x,0,.53),.19)
  if maint:box((1.0,-.25,.13),(.19,.16,.16),5)
 elif i==6:
  X=3.17;z=1.19
  for ss in (-1,1):
   tube([(-X*.5,ss*.14,z),(X*.5,ss*.14,z)],[.037,.037],14,6 if near or master else 4)
  for j in range(5 if near or master else 3 if mid else 2):
   x=-X*.47+X*.94*j/max(1,(4 if near or master else 2 if mid else 1))
   beam((x,-.14,z),(x,.14,z),.037,14)
   if not dam or j!=1:beam((x,-.14,z),(min(X*.49,x+.51),.14,z-.30),.034,14)
  for x in (-1.17,1.17):
   for ss in (-1,1):beam((x,ss*.30,.29),(x,ss*.14,z),.052,14)
   for y in (-.30,.30):wheel_y((x,y,.22),.22,8 if near or master else 5 if mid else 4)
  if used:
   for x in (-.90,0,.90):m.face([(x-.025,0,z),(x+.025,0,z),(x+.015,0,z-.26),(x-.015,0,z-.26)],11)
  if maint:box((1.10,-.38,.16),(.23,.17,.21),5)
 elif i==7:
  X=1.16;z=.34
  box((0,0,.045),(X,.56,.09),1)
  tube([(-X*.47,0,z),(X*.47,0,z)],[.046,.046],14,8 if near or master else 5 if mid else 4)
  for j in range(3):
   x=-.38+.38*j
   tube([(x,0,z),(x,-.22,z),(x,-.26,.16)],[.033,.032,.029],14,6 if near or master else 4)
   if not dam or j!=1:
    lat((x,-.15,z),[(0,.052),(.045,.052)],12 if used else 14,s=8 if near or master else 5)
    if used:beam((x,-.19,z+.05),(x,.03,z+.05),.025,14)
    else:beam((x-.09,-.15,z+.05),(x+.09,-.15,z+.05),.025,14)
  if maint:box((.43,.20,.12),(.19,.16,.17),5)
 elif i==8:
  box((0,0,.045),(.49,.49,.09),1)
  tube([(0,0,.08),(0,0,1.06)],[.045,.037],14,8 if near or master else 5 if mid else 4)
  box((0,-.065,.77),(.28,.19,.34),12)
  tilted_panel((0,.04,1.06),.45,.38,.13,12 if used else 3 if dam else 8)
  tube([(-.08,-.11,.62),(-.15,-.11,.24),(-.15,-.11,.08)],[.013]*3,14,4)
  if maint:box((.21,-.20,.12),(.16,.15,.17),5)
 elif i==9:
  X=1.96;Y=1.12
  box((0,0,.06),(X*1.03,Y*1.06,.12),1)
  for x in (-X*.45,X*.45):
   for y in (-Y*.43,Y*.43):beam((x,y,.13),(x,y,1.95),.075,6)
  p=[(-X*.52,-Y*.53,1.93),(X*.52,-Y*.53,1.93),(X*.52, Y*.53,1.93),(-X*.52,Y*.53,1.93)]
  q=[(-X*.50,0,2.20),(X*.50,0,2.20)]
  m.face([p[0],p[1],q[1],q[0]],5)
  if not dam:m.face([p[2],p[3],q[0],q[1]],5)
  box((0,.34,.64),(X*.86,.12,1.00),5)
  basin(0,-.15,.88,X*.78,.47,.15,2,11 if used else None,.045)
  for ss in (-1,1):tube([(ss*.36,.20,1.01),(ss*.36,.12,1.22),(ss*.36,-.13,1.22),(ss*.36,-.13,1.15)],[.027,.026,.024,.022],14,5 if near or master else 4)
  if maint:box((X*.40,-.32,.16),(.24,.18,.19),5)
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
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Water_Irrigation_003.blend'),compress=True)
for o in bpy.context.selected_objects:o.select_set(False)
for o in export:o.hide_set(False);o.hide_render=False;o.select_set(True)
bpy.context.view_layer.objects.active=export[0];bpy.ops.export_scene.gltf(filepath=str(out/'Water_Irrigation_003.glb'),export_format='GLB',use_selection=True,export_apply=False,export_texcoords=True,export_normals=True,export_materials='EXPORT',export_yup=True,export_cameras=False)
(out/'manifest.json').write_text(json.dumps({'pack':'Water Irrigation 003','records':records,'blender':bpy.app.version_string,'scope':'External art only, no water transfer, hydraulic mechanics, equipment certification or game integration.'},indent=2)+'\n')
