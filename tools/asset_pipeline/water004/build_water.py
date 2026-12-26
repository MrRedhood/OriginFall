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
(112,'Solar thermal desalination unit','closed shallow sloped still cover and exterior collection vessel',1.72,.83),
(118,'Anaerobic sludge digester','closed domed cylindrical service tank exterior',1.70,1.92),
(125,'Concrete floodwall','narrow straight modular wall with exterior buttress profile',2.75,1.10),
(126,'Flood diversion spillway','sloped open chute segment with low sidewalls',2.62,1.38),
(128,'Stormwater culvert','visible concrete headwall and sealed dark portal exterior',1.90,1.18),
(129,'Street storm drain network','surface curb collar and rectangular slotted grate',.78,.20),
(131,'Tidal surge barrier','coastal exterior gate shell between piers',2.75,1.72),
(132,'River level gauging station','riverbank platform, symbolic gauge staff and sensor housing',1.10,1.66),
(136,'Watershed monitoring tower','slender monitoring mast with symbolic instrument deck and vane',1.30,2.68)]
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
 def dome(c,R,H,t,n):
  c=V(c);rings=[(0,R),(.26*H,R*.96),(.55*H,R*.83),(.82*H,R*.50),(H,R*.09)];lat(c,rings,t,s=n,cap0=False)
 def chute_surface(wet=False):
  # Exterior-only sloped fabric/concrete channel proxy, no real flow sizing.
  if wet:m.face([(-1.10,-.39,.32),(1.10,-.39,1.08),(1.10,.39,1.08),(-1.10,.39,.32)],11)
  else:
   m.face([(-1.23,-.48,.27),(1.23,-.48,1.03),(1.23,.48,1.03),(-1.23,.48,.27)],2)
   m.face([(-1.23,-.48,.27),(-1.23,.48,.27),(-1.23,.48,.10),(-1.23,-.48,.10)],1)
   m.face([(1.23,-.48,1.03),(1.23,.48,1.03),(1.23,.48,.10),(1.23,-.48,.10)],1)
   for y in (-.48,.48):m.face([(-1.23,y,.10),(1.23,y,.10),(1.23,y,1.03),(-1.23,y,.27)],1)
   m.face([(-1.23,-.48,.10),(1.23,-.48,.10),(1.23,.48,.10),(-1.23,.48,.10)],1)
 def tidal_panel():
  # Abstract paired curved metal gate shell, closed external representation.
  n=12 if master else 8 if near else 5 if mid else 4
  for j in range(n):
   t=j/n;u=(j+1)/n;x=-.94+1.88*t;y=-.10+.28*math.sin(PI*t);x2=-.94+1.88*u;y2=-.10+.28*math.sin(PI*u);z=.19
   m.face([(x,y,z),(x2,y2,z),(x2,y2,1.19 if not dam else 1.05),(x,y,1.19 if not dam else 1.05)],12 if used else 14)
   if near or master:beam((x,y,z),(x,y,1.17),.035,3)
  beam((-.94,-.10,1.19),(.94,-.10,1.19),.08,14)
 def vane():
  # Symbolic monitoring vane cap, decorative only, no actual measurements.
  c=V((0,0,2.61));tube([(0,0,2.51),c],[.023,.023],14,5 if near or master else 4)
  m.face([c+V((-.17,0,0)),c+V((.18,0,0)),c+V((.11,0,.095)),c+V((.02,0,.095))],14)
  m.face([c+V((-.17,0,0)),c+V((-.10,0,.08)),c+V((-.02,0,0))],12)
 if moving_only:
  if i==3:chute_surface(True)
  elif i==6:tidal_panel()
  elif i==8:vane()
  return m
 if i==0:
  # Closed still-shaped exterior and separate small catch jar, no actual process.
  X=1.64;Y=.98;z=.12
  box((0,0,.055),(X,Y,.11),1)
  for ss in (-1,1):
   box((ss*X*.46,0,.30),(.075,Y*.94,.38),6)
   box((0,ss*Y*.46,.20),(X*.91,.065,.18),5)
  p=[(-.76,-.43,.37),(.76,-.43,.37),(.76,.43,.71),(-.76,.43,.71)]
  q=[(0,-.43,.37),(0,.43,.71)]
  m.face([p[0],q[0],q[1],p[3]],2 if used else 0)
  if not dam:m.face([q[0],p[1],p[2],q[1]],2 if used else 0)
  beam(p[0],p[1],.04,14);beam(p[3],p[2],.04,14);beam(p[0],p[3],.04,14);beam(p[1],p[2],.04,14);beam(q[0],q[1],.036,14)
  for ss in (-1,1):
   x=ss*.76;m.face([(x,-.43,.37),(x,.43,.37),(x,.43,.71)],6)
  m.face([(-.76,.43,.37),(.76,.43,.37),(.76,.43,.71),(-.76,.43,.71)],5)
  if far:
   m.face([(-.725,-.62,.195),(.725,-.62,.195),(.725,-.44,.195),(-.725,-.44,.195)],5)
   for y in (-.62,-.44):m.face([(-.725,y,.195),(.725,y,.195),(.725,y,.315),(-.725,y,.315)],5)
  else:basin(0,-.53,.195,1.45,.18,.12,5,11 if used else None,.025)
  lat((.60,-.66,.02),[(0,.10),(.12,.13),(.19,.12),(.22,.08)],7,s=10 if near or master else 6)
  if maint:box((.73,.38,.12),(.19,.16,.18),5)
 elif i==1:
  R=.77;z=.08;h=1.12
  lat((0,0,z),[(0,R*.94),(.07,R),(h*.90,R),(h,R*.97)],12 if used else 2,s=N,cap1=False)
  dome((0,0,z+h),R*.97,.54,12 if used else 2,N)
  if not dam:lat((0,0,z+h+.50),[(0,.15),(.08,.15),(.11,.11)],14,s=10 if near or master else 6)
  for x in (-.42,.42):box((x,-.74,.51),(.15,.085,.28),14)
  tube([(R*.88,0,.42),(R*1.07,0,.42),(R*1.07,.14,.42)],[.055,.052,.046],14,6 if near or master else 4)
  if maint:box((R*.72,-.46,.14),(.22,.18,.22),5)
 elif i==2:
  X=2.65;Y=.35;H=1.02
  box((0,0,.07),(X,Y*1.6,.14),1)
  box((0,0,.14+H*.42),(X,Y,H*.84),12 if used else 2)
  n=4 if near or master else 3 if mid else 2
  for j in range(n):
   x=-X*.44+X*.88*j/(n-1)
   p=[(x-.07,Y/2,.14),(x+.07,Y/2,.14),(x+.07,Y*.92,.14),(x-.07,Y*.92,.14)]
   q=[(x-.07,Y/2,H*.88),(x+.07,Y/2,H*.88)]
   m.face([p[0],p[3],q[0]],1);m.face([p[1],q[1],p[2]],1);m.face([p[3],p[2],q[1],q[0]],1)
  if not dam:box((0,0,.14+H*.87),(X*1.02,Y*1.18,.06),14)
  for j in range(5 if near or master else 3 if mid else 2):
   x=-X*.44+X*.88*j/max(1,4 if near or master else 2 if mid else 1);m.face([(x-.009,-Y*.501,.15),(x+.009,-Y*.501,.15),(x+.009,-Y*.501,.14+H*.82),(x-.009,-Y*.501,.14+H*.82)],3)
  if used:waterstrip((-X*.48,-Y*.72,.15),(X*.48,-Y*.72,.15),.20)
  if maint:box((X*.43,Y*.62,.14),(.21,.17,.20),5)
 elif i==3:
  chute_surface(False)
  for ss in (-1,1):
   if dam and ss==1:continue
   p=[(-1.23,ss*.48,.27),(1.23,ss*.48,1.03),(1.23,ss*.57,1.28),(-1.23,ss*.57,.54)]
   q=[(x,y+ss*.07,z) for x,y,z in p]
   m.face(p,1);m.face(list(reversed(q)),1);m.face([p[2],p[3],q[3],q[2]],2)
   m.face([p[0],p[3],q[3],q[0]],1);m.face([p[1],q[1],q[2],p[2]],1)
  if near or master:
   for j in range(3):
    x=-.82+.82*j;z=.27+.76*(x+1.23)/2.46
    m.face([(x-.012,-.46,z+.002),(x+.012,-.46,z+.010),(x+.012,.46,z+.010),(x-.012,.46,z+.002)],3)
   for ss in (-1,1):
    for j in range(3):
     x=-.86+.86*j;z=.54+.74*(x+1.23)/2.46;box((x,ss*.62,z-.16),(.095,.09,.30),1)
  if used and not omit_moving:chute_surface(True)
  if maint:box((.64,.61,.19),(.23,.18,.21),5)
 elif i==4:
  X=1.78;Y=.44;z=.52
  box((0,0,.06),(X,1.08,.12),1)
  box((0,.08,z), (X,Y,1.02),2)
  # Closed dark recessed portal plane, no tunnel or core geometry.
  n=18 if near or master else 10 if mid else 6;R=.40;rows=[]
  for y,rad in [(-.146,.47),(-.19,.44),(-.20,.35)]:rows.append([V((rad*math.cos(j*TAU/n),y,z+rad*math.sin(j*TAU/n))) for j in range(n)])
  for j in range(2):
   for k in range(n):l=(k+1)%n;m.face([rows[j][k],rows[j][l],rows[j+1][l],rows[j+1][k]],1)
  m.face(rows[-1],4)
  if not dam:box((0,.08,1.055),(X*1.04,Y*1.15,.10),1)
  if used:waterstrip((0,-.51,.15),(0,-.17,.15),.70)
  if maint:box((.67,-.39,.12),(.20,.17,.19),5)
 elif i==5:
  X=.76;Y=.49;z=.10
  box((0,0,.045),(X,Y,.08),1)
  box((0,0,.094),(X*.79,Y*.70,.018),4)
  # Visible rectangular slotted grate surface; no below-grade geometry.
  n=9 if near or master else 6 if mid else 4
  for j in range(n):
   if dam and j==n//2:continue
   x=-X*.36+X*.72*j/max(1,n-1);box((x,0,z+.017),(.035,Y*.71,.035),14 if not used else 12)
  for ss in (-1,1):box((0,ss*Y*.41,z+.02),(X*.89,.045,.055),14)
  if used:waterstrip((-X*.44,-Y*.49,.084),(X*.44,-Y*.49,.084),.065)
  if maint:box((.40,.18,.09),(.13,.11,.12),5)
 elif i==6:
  box((0,0,.06),(2.65,1.12,.12),1)
  for ss in (-1,1):
   box((ss*1.16,0,.80),(.36,.66,1.48),2)
   box((ss*1.16,0,1.56),(.40,.70,.11),14)
  if not omit_moving:tidal_panel()
  tube([(-.95,-.10,.16),(-.95,-.10,1.40)],[.055,.055],14,6 if near or master else 4)
  tube([(.95,-.10,.16),(.95,-.10,1.40)],[.055,.055],14,6 if near or master else 4)
  if used:waterstrip((0,-.54,.15),(0,.54,.15),1.86)
  if maint:box((1.05,-.42,.15),(.24,.17,.21),5)
 elif i==7:
  box((0,0,.07),(1.03,.75,.14),1)
  for x in (-.42,.42):beam((x,.25,.14),(x,.25,.76),.065,6)
  box((0,.04,.76),(.92,.60,.075),5)
  tube([(-.36,-.24,.13),(-.36,-.24,1.56)],[.045,.038],14,6 if near or master else 4)
  # Symbolic unreadable markings, no actual calibrated gauge scale.
  box((-.36,-.28,.94),(.105,.025,1.04),13)
  n=8 if near or master else 5 if mid else 3
  for j in range(n):
   if dam and j==n-1:continue
   zz=.48+.91*j/(n-1);box((-.36,-.297,zz),(.09,.012,.022),4)
  box((.29,.23,1.03),(.22,.17,.31),12 if used else 8)
  if used:waterstrip((-.48,-.35,.16),(.48,-.35,.16),.12)
  if maint:box((.43,-.20,.13),(.18,.15,.18),5)
 elif i==8:
  for j in range(3):
   a=j*TAU/3;v=V((math.cos(a),math.sin(a),0));beam(v*.52+V((0,0,.02)),v*.12+V((0,0,2.18)),.055,14)
  for z in (.65,1.25,1.95) if near or master else (1.15,1.95):
   R=.52*(1-z/2.20)+.12*z/2.20
   for j in range(3):
    a=j*TAU/3;b=(j+1)*TAU/3;beam((R*math.cos(a),R*math.sin(a),z),(R*math.cos(b),R*math.sin(b),z),.035,14)
  box((0,0,2.20),(.48,.44,.10),14)
  box((.10,-.10,2.37),(.19,.16,.20),12 if used else 8)
  if not omit_moving and not dam:vane()
  if maint:box((.38,-.32,.14),(.22,.17,.20),5)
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
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Water_Flood_Service_004.blend'),compress=True)
for o in bpy.context.selected_objects:o.select_set(False)
for o in export:o.hide_set(False);o.hide_render=False;o.select_set(True)
bpy.context.view_layer.objects.active=export[0];bpy.ops.export_scene.gltf(filepath=str(out/'Water_Flood_Service_004.glb'),export_format='GLB',use_selection=True,export_apply=False,export_texcoords=True,export_normals=True,export_materials='EXPORT',export_yup=True,export_cameras=False)
(out/'manifest.json').write_text(json.dumps({'pack':'Water Flood Service 004','records':records,'blender':bpy.app.version_string,'scope':'External art only, no water transfer, hydraulic mechanics, equipment certification or game integration.'},indent=2)+'\n')
