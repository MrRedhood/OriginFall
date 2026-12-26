"""Original civilian vehicle exterior art for Android.
R0 near, R1 simplified, R2 route token only.
No real mechanics, propulsion, transport, engineering, riders or gameplay.
"""
import bpy,math,random,json,sys
from mathutils import Vector
from pathlib import Path
TAU=math.tau;PI=math.pi;V=lambda p:Vector(p)
args=sys.argv[sys.argv.index('--')+1:];out=Path(args[0]).resolve();out.mkdir(parents=True,exist_ok=True);tex=Path(args[1]).resolve()
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
scene=bpy.context.scene;scene.unit_settings.system='METRIC'
mat=bpy.data.materials.new('OriginFall civilian vehicle natural material atlas');mat.use_nodes=True;mat.use_backface_culling=False
im=bpy.data.images.load(str(tex/'vehicle_materials.jpg'));im.pack();nt=mat.node_tree;bs=nt.nodes.get('Principled BSDF');bs.inputs['Roughness'].default_value=.88;t=nt.nodes.new('ShaderNodeTexImage');t.image=im;nt.links.new(t.outputs['Color'],bs.inputs['Base Color'])
DATA=[
(21,'Horse wagon','open four-wheel timber wagon, slatted cargo bed',3.80,1.55),
(22,'Passenger carriage','enclosed curved-roof passenger cabin with exterior lanterns',3.82,2.30),
(23,'Mule mountain cart','compact narrow two-wheel cart with tapering slats and long twin timber stubs',2.45,1.42),
(24,'Horse-drawn tram','long urban passenger silhouette with clerestory roof and rows of dark windows',5.70,2.72),
(25,'Camel freight caravan cart','broad solid decorative wheels, arc cloth canopy and sand-colored textile',3.98,2.32),
(26,'Reed raft','pointed curving bundles of amber reeds and visible bands',3.26,.32),
(27,'Log raft','irregular timber logs, bark detail and transverse ties',4.15,.42),
(28,'Dugout canoe','elongated hollow-looking curved log shell, dark open top',4.55,.48),
(29,'Outrigger canoe','slender canoe, narrow side float and compact triangular cloth sail',5.15,2.7),
(30,'River sailboat','broad curved timber shell and square textile sail',5.65,3.70)]
MOVERS={
0:[((x,y,.48),.47,.12,'wood_compact') for x in (-.94,.89) for y in (-.73,.73)],
1:[((x,y,z),z-.014,.11,'wood_compact') for x,z in ((-.91,.56),(.88,.40)) for y in (-.74,.74)],
2:[((-.37,y,.63),.61,.10,'wood_compact') for y in (-.44,.44)],
3:[((x,y,.33),.31,.14,'metal_compact') for x in (-1.62,1.62) for y in (-.71,.71)],
4:[((x,y,.43),.42,.25,'wood_solid') for x in (-1.0,.82) for y in (-.81,.81)]}
class Mesh:
 def __init__(self,seed):self.r=random.Random(seed);self.v=[];self.f=[];self.uv=[];self.m=[];self.sm=[]
 def face(self,p,t,coords=None,kind=0,smooth=False):
  p=[V(x) for x in p]
  if sum((p[j]-p[0]).cross(p[j+1]-p[0]).length for j in range(1,len(p)-1))<1e-10:return
  n=len(self.v);self.v.extend(tuple(x) for x in p);self.f.append(tuple(range(n,n+len(p))));self.m.append(kind);self.sm.append(smooth)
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
   f.use_smooth=self.sm[f.index];f.material_index=self.m[f.index]
   for j,xy in zip(f.loop_indices,c):uv.data[j].uv=xy
  o=bpy.data.objects.new(name,me);col.objects.link(o);o.location=loc;return o
def create(i,lod,state='clean',omit_moving=False,steel=False,moving_only=False,moving_side=0,moving_index=None):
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
 # Purely decorative civilian exterior art. No user/animal anatomy, propulsion,
 # brakes, gearing, load-bearing specifications, vehicle control or real engineering.
 def tyre(c,R,th,typ):
  c=V(c);n=24 if near or master else 12
  if typ=='roller':
   n=12 if near or master else 7
   # Rough closed log roller exterior: round timber face and end grain.
   rows=[]
   for y,rr in ((-th/2,R*.94),(-th/2+.018,R),(th/2-.018,R),(th/2,R*.95)) if near or master else ((-th/2,R),(th/2,R)):
    rows.append([c+V((rr*math.cos(j*TAU/n),y,rr*math.sin(j*TAU/n))) for j in range(n)])
   for p,q in zip(rows,rows[1:]):
    for j in range(n):k=(j+1)%n;m.face([p[j],p[k],q[k],q[j]],6,smooth=True)
   m.face(list(reversed(rows[0])),5);m.face(rows[-1],5);return
  solid='solid' in typ;wood=typ.startswith('wood');rubber=typ.startswith('rubber') or typ.startswith('metal')
  if solid:
   n=12 if near or master else 8
   rows=[]
   for y,rr in ((-th/2,R*.91),(-th*.34,R),(th*.34,R),(th/2,R*.91)) if near or master else ((-th/2,R),(th/2,R)):
    rows.append([c+V((rr*math.cos(j*TAU/n),y,rr*math.sin(j*TAU/n))) for j in range(n)])
   for k0,(p,q) in enumerate(zip(rows,rows[1:])):
    for j in range(n):k=(j+1)%n;m.face([p[j],p[k],q[k],q[j]],(6 if wood else 4),smooth=True)
   m.face(list(reversed(rows[0])),5 if wood else 14);m.face(rows[-1],5 if wood else 14)
  else:
   n=(12 if typ in ('wood_compact','metal_compact') else 20) if near or master else 10
   if near or master:
    if wood:profile=[(-th/2,R*.80),(-th*.37,R),(th*.37,R),(th/2,R*.80)]
    elif typ=='metal_compact':profile=[(-th*.5,R*.82),(-th*.35,R),(th*.35,R),(th*.5,R*.82)]
    else:profile=[(-th*.45,R*.80),(-th*.5,R*.91),(-th*.30,R),(th*.30,R),(th*.5,R*.91),(th*.45,R*.80)]
    rows=[]
    for y,rr in profile:
     rows.append([c+V(((rr*(1.035 if typ=='metal_knobby' and rr==R and j%2==0 else 1))*math.cos(j*TAU/n),y,(rr*(1.035 if typ=='metal_knobby' and rr==R and j%2==0 else 1))*math.sin(j*TAU/n))) for j in range(n)])
    for k0,p in enumerate(rows):
     q=rows[(k0+1)%len(rows)]
     for j in range(n):
      k=(j+1)%n;m.face([p[j],p[k],q[k],q[j]],(14 if wood and k0==1 else 5 if wood else 4),smooth=True)
   else:
    for j in range(n):
     a=j*TAU/n;b=(j+1)*TAU/n;u=V((math.cos(a),0,math.sin(a)));v=V((math.cos(b),0,math.sin(b)))
     m.face([c+u*R,c+v*R,c+v*R*.82,c+u*R*.82],14 if wood else 4,smooth=True)
   count=8 if (wood or typ=='metal_compact') and (near or master) else 14 if near or master else 5
   for j in range(count):
    if dam and j==count//3:continue
    a=j*TAU/count;u=V((math.cos(a),0,math.sin(a)));v=V((-math.sin(a),0,math.cos(a)))
    ww=R*(.022 if wood else .010)
    m.face([c-v*ww,c+v*ww,c+u*R*.86+v*ww,c+u*R*.86-v*ww],5 if wood else 14)
  # Opaque center cap (appearance only, not an axle mechanism).
  tube([c+V((0,-th*.64,0)),c+V((0,th*.64,0))],[R*.13,R*.13],14 if not wood else 6,8 if near or master else 5)
 def pole(a,b,w=.05,t=5):
  if not near and not master and i in (4,5,6):
   a,b=V(a),V(b);v=(b-a).normalized();u=v.cross(V((0,0,1)))
   if u.length<.1:u=v.cross(V((0,1,0)))
   u.normalize();q=v.cross(u);u*=w*.5;q*=w*.5
   m.face([a-u,a+u,b+u,b-u],t);m.face([a-q,a+q,b+q,b-q],t)
  else:beam(a,b,w,t)
 def loop(p,t=6,w=.025):
  tube(p,[w]*len(p),t,5 if near or master else 3)
 def patch(c,w=.16,h=.11,t=10):
  box(c,(w,.035,h),t)
 def tray(z,x0,x1,yw,h,t=5,woven=False):
  X=x1-x0;w=yw
  box(((x0+x1)/2,0,z),(X,w*.72,.07),t)
  # tapered open basket/tray shell, no interior living space.
  for sy in (-1,1):
   p=[(x0,sy*w*.36,z),(x1,sy*w*.36,z),(x1,sy*w*.5,z+h),(x0,sy*w*.5,z+h)]
   if dam and sy>0:
    p=[p[0],p[1],p[2],(x0,sy*w*.5,z+h*.55)]
   m.face(p,t)
   pole((x0,sy*w*.50,z+h),(x1,sy*w*.50,z+h),.035,6)
  for x in (x0,x1):
   m.face([(x,-w*.36,z),(x,w*.36,z),(x,w*.5,z+h),(x,-w*.5,z+h)],t)
   if near or master:pole((x,-w*.50,z+h),(x,w*.50,z+h),.04,6)
 def seat(c,t=4):box(c,(.25,.18,.07),t)
 def handlebar(x,z,w=.42,t=14):
  pole((x,-w/2,z),(x,w*.18 if dam else w/2,z),.045,t)
  if near or master:
   for sy in (-1,1):pole((x,sy*w*.28,z),(x,sy*w*.50,z),.061,4 if t==14 else 6)
 def wheels():
  for j,(c,R,th,typ) in enumerate(MOVERS.get(i,())):
   if moving_index is not None and j!=moving_index:continue
   tyre(c,R,th,typ)
 if moving_only:
  wheels();return m
 def quad(p,t):m.face(p,t)
 def board(a,b,z,h,w,t):
  quad([(a,w,z),(b,w,z),(b,w,z+h),(a,w,z+h)],t)
 def canopy(a,b,w,z,h,t):
  # Smooth curving graphic skin, no framing design specification.
  n=8 if near or master else 4
  def pt(x,j):q=-1+2*j/n;return (x,w*q,z+h*math.sqrt(max(0,1-q*q)))
  for j in range(n):
   if dam and j==n//2:continue
   quad([pt(a,j),pt(b,j),pt(b,j+1),pt(a,j+1)],t)
  for x in (a,b):
   m.face([pt(x,j) for j in range(n+1)],t)
 def cabin(x0,x1,w,z,h,t,windows,roof_t=6):
  box(((x0+x1)/2,0,z+h/2),(x1-x0,w,h),t)
  canopy(x0-.10,x1+.10,w*.57,z+h,.25,roof_t)
  for sy in (-1,1):
   y=sy*(w/2+.004)
   for j in range(windows):
    ax=x0+.09+(x1-x0-.18)*j/windows;bx=x0+.09+(x1-x0-.18)*(j+1)/windows-.12
    quad([(ax,y,z+h*.49),(bx,y,z+h*.49),(bx,y,z+h*.91),(ax,y,z+h*.91)],3 if not dam or j else 12)
    if near or master:
     quad([(ax+.018,y+sy*.006,z+h*.87),(bx-.018,y+sy*.006,z+h*.87),(bx-.018,y+sy*.006,z+h*.90),(ax+.018,y+sy*.006,z+h*.90)],11)
   quad([(x0+.08,y,z+h*.16),(x1-.08,y,z+h*.16),(x1-.08,y,z+h*.20),(x0+.08,y,z+h*.20)],6)
  if maint:quad([(x0+.20,-w/2-.013,z+h*.25),(x0+.5,-w/2-.013,z+h*.25),(x0+.5,-w/2-.013,z+h*.40),(x0+.20,-w/2-.013,z+h*.40)],10)
 def slats(x0,x1,w,z,h,t,count):
  box(((x0+x1)/2,0,z),(x1-x0,w,.10),t)
  for sy in (-1,1):
   for k in range(3 if near or master else 2):
    if dam and sy==1 and k==1:continue
    zz=z+.11+k*h/3;board(x0,x1,zz,h*.27,sy*w*.5,t if k%2==0 else 6)
   for j in range(count):
    x=x0+(x1-x0)*j/(count-1);pole((x,sy*w*.5,z),(x,sy*w*.5,z+h),.06,6)
  for x in (x0,x1):
   quad([(x,-w*.5,z),(x,w*.5,z),(x,w*.5,z+h*.65),(x,-w*.5,z+h*.65)],t)
 def stub(a,b,w=.36):
  for sy in (-1,1):pole((a,sy*w,.65),(b,sy*w*.73,.69),.09,6)
 if i==0:
  slats(-1.53,1.35,1.22,.65,.56,6 if used else 5,4 if near or master else 2)
  stub(1.34,2.05)
  box((.95,0,1.32),(.40,1.03,.13),6)
  if maint:quad([(-1.25,-.62,.84),(-.86,-.62,.84),(-.86,-.62,1.04),(-1.25,-.62,1.04)],10)
 elif i==1:
  cabin(-1.12,.72,1.22,.81,1.18,12 if used else 8,2,4)
  box((1.04,0,.69),(.54,1.13,.17),6)
  box((1.03,0,.94),(.45,.96,.11),7)
  stub(1.33,2.04)
  for sy in (-1,1):
   box((.77,sy*.66,1.49),(.15,.13,.23),14)
   if near or master:box((.78,sy*.73,1.49),(.10,.03,.14),11)
  if dam:quad([(-.87,-.62,1.16),(-.48,-.62,1.16),(-.48,-.62,1.32),(-.87,-.62,1.32)],6)
 elif i==2:
  slats(-1.05,.43,.76,.77,.55,6 if used else 5,3 if near or master else 2)
  stub(.43,1.46,.31)
  if near or master:
   for y in (-.4,.4):pole((-1.00,y,.78),(.38,y,1.31),.035,9)
  if maint:quad([(-.81,-.39,.94),(-.47,-.39,.94),(-.47,-.39,1.12),(-.81,-.39,1.12)],10)
 elif i==3:
  cabin(-2.26,2.26,1.30,.50,1.54,12 if used else 8,7 if near or master else 5,6)
  box((0,0,2.32),(3.22,.78,.18 if not dam else .12),7)
  if near or master:box((0,0,2.43),(3.34,.88,.08),6)
  for x in (-2.49,2.49):
   box((x,0,.67),(.45,1.21,.20),6)
   quad([(x,-.62,.83),(x,.62,.83),(x,.62,1.24),(x,-.62,1.24)],8)
  if maint:quad([(-.5,-.656,.80),(.05,-.656,.80),(.05,-.656,.98),(-.5,-.656,.98)],10)
 elif i==4:
  box((-.17,0,.62),(2.69,1.38,.12),6 if used else 5)
  for sy in (-1,1):
   board(-1.48,1.16,.67,.45,sy*.69,9 if not used else 10)
   for x in (-1.48,1.16):pole((x,sy*.66,.69),(x,sy*.66,1.90),.062,6)
  canopy(-1.57,1.26,.80,1.83,.43,10 if used else 11)
  stub(1.17,2.31,.39)
  for x in (-.95,.55):
   quad([(x,-.804,1.76),(x+.13,-.804,1.76),(x+.13,-.804,1.92),(x,-.804,1.92)],9)
  if maint:quad([(-.62,-.70,.81),(.04,-.70,.81),(.04,-.70,1.01),(-.62,-.70,1.01)],7)
 elif i==5:
  # Gathered reeds with tapered ends and woven band visuals.
  n=5 if near or master else 3
  for j in range(n):
   y=(j-(n-1)/2)*.27;L=1.53-.11*abs(j-(n-1)/2);rad=.14 if n==5 else .21
   tube([(-L,y,.11),(-L*.79,y,.20),(0,y,.12),(L*.80,y,.20),(L,y,.28)],[rad*.40,rad*.85,rad,rad*.82,rad*.35],10 if used else 9,7 if near or master else 5)
  for x in (-.85,.74):
   if dam and x>0:continue
   tube([(x,-.64,.18),(x,-.48,.30),(x,.48,.30),(x,.64,.18)],[.035,.035,.035,.035],6,5 if near or master else 3)
  if maint:tube([(.11,-.63,.16),(.11,-.47,.32),(.11,.47,.32),(.11,.63,.16)],[.03,.03,.03,.03],7,5 if near or master else 3)
 elif i==6:
  n=6 if near or master else 4
  for j in range(n):
   y=(j-(n-1)/2)*(.27 if n==6 else .40);L=1.98+r.uniform(-.14,.12);rr=.14 if n==6 else .20
   tube([(-L,y,.17),(0,y,.18),(L,y,.17)],[rr,rr*(.86 if dam and j==0 else 1),rr*.90],6 if used else 5,8 if near or master else 5)
  for x in (-1.15,1.15):
   if dam and x>0:continue
   box((x,0,.31),(.13,1.66,.055),6)
  pole((-.94,-.47,.36),(1.55,.53,.36),.060,5)
  if maint:box((.40,0,.35),(.12,1.65,.06),10)
 elif i in (7,8,9):
  # Curved, hollow-looking exterior shell only. Geometry is artistic and
  # deliberately not a vessel design or structural engineering model.
  def hull(L,w,h,base_y=0,rise=.13,t=5,open_top=True):
   n=10 if near or master else 6
   def row(j):
    q=-1+2*j/n;x=L*q/2;wide=w*.5*(.06+.94*max(0,1-q*q)**.65);z=rise*abs(q)**4
    return [(x,base_y-wide,z+h),(x,base_y-wide*.8,z+h*.59),(x,base_y-wide*.33,z+h*.12),(x,base_y+wide*.33,z+h*.12),(x,base_y+wide*.80,z+h*.59),(x,base_y+wide,z+h)]
   for j in range(n):
    A=row(j);B=row(j+1)
    for k in range(5):quad([A[k],B[k],B[k+1],A[k+1]],6 if k in (1,2,3) else t)
    for sy,q0 in ((-1,0),(1,5)):
     a=A[q0];b=B[q0];aa=(a[0],a[1]-sy*w*.055,a[2]-.04);bb=(b[0],b[1]-sy*w*.055,b[2]-.04)
     if not(dam and sy==1 and j==n//2):quad([a,b,bb,aa],t)
     if open_top:quad([aa,bb,(b[0],base_y+sy*w*.10,b[2]-h*.50),(a[0],base_y+sy*w*.10,a[2]-h*.50)],6)
    if open_top:
     quad([(A[0][0],base_y-w*.10,A[0][2]-h*.50),(B[0][0],base_y-w*.10,B[0][2]-h*.50),(B[0][0],base_y+w*.10,B[0][2]-h*.50),(A[0][0],base_y+w*.10,A[0][2]-h*.50)],4)
    else:quad([A[0],B[0],B[5],A[5]],t)
   for j in (0,n):m.face(row(j),t)
  if i==7:
   hull(4.48,.86,.44,rise=.18,t=6 if used else 5)
   for x in (-.92,.89):box((x,0,.42),(.18,.66,.055),5)
   if maint:quad([(-.65,-.35,.30),(-.17,-.40,.30),(-.17,-.40,.38),(-.65,-.35,.38)],10)
  elif i==8:
   hull(5.0,.75,.42,base_y=-.42,rise=.17,t=6 if used else 5)
   hull(3.70,.30,.31,base_y=.88,rise=.10,t=6 if used else 5,open_top=False)
   for x in (-1.15,1.06):pole((x,-.72,.47),(x,.88,.40),.068,6)
   pole((0,-.42,.43),(0,-.42,2.48),.072,6)
   # Triangular textile silhouette only.
   quad([(0,-.42,2.43),(0,-.42,.86),(1.64,-.42,.92),(1.10,-.30,1.44)],10 if used else 11)
   if not dam:quad([(0,-.42,2.43),(1.10,-.30,1.44),(.63,-.32,1.94),(.16,-.37,2.34)],9)
   if maint:quad([(.18,-.43,1.05),(.48,-.43,1.05),(.48,-.43,1.26),(.18,-.43,1.26)],7)
  else:
   hull(5.54,1.42,.70,rise=.30,t=6 if used else 5)
   box((-.40,0,.65),(.70,.85,.11),6);box((1.13,0,.69),(.50,.89,.09),6)
   pole((-.05,0,.59),(-.05,0,3.50),.098,6)
   pole((-.05,-1.15,3.38),(-.05,1.15,3.38),.079,5)
   n=7 if near or master else 3
   for j in range(n):
    a=-1.09+2.18*j/n;b=-1.09+2.18*(j+1)/n
    def px(y):return .24*math.cos(y/1.1*PI/2)
    if dam and j==n//2:continue
    quad([(-.045,a,3.33),(-.045,b,3.33),(px(b),b,1.26),(px(a),a,1.26)],10 if used else 11)
   if maint:quad([(.24,-.18,1.78),(.24,.15,1.78),(.14,.15,2.16),(.14,-.18,2.16)],7)
 if not omit_moving:wheels()
 return m
root=scene.collection;col=bpy.data.collections.new('OriginFall civilian vehicle exterior original masters');root.children.link(col)
records=[];export=[];masters=[]
for i,(n,name,desc,W,H) in enumerate(DATA):
 aid=f'VEH-{n:06}';sub=bpy.data.collections.new(aid+' '+name);col.children.link(sub);loc=(i%5*7,i//5*7,0);rec={'id':aid,'name':name,'description':desc,'nodes':{}}
 variants=[('MASTER','MASTER','clean',False),('R0','R0','clean',False),('R1','R1','clean',False)]+[(x,'R1',x,False) for x in ('used','damaged','maintenance')]
 for label,lod,state,steel in variants:
  o=create(i,lod,state,steel=steel).obj(aid+'_'+label,sub,loc if label=='MASTER' else (0,0,0));
  if label!='MASTER':
   import bmesh;bm=bmesh.new();bm.from_mesh(o.data);bmesh.ops.triangulate(bm,faces=list(bm.faces));bm.to_mesh(o.data);bm.free();o.data.update()
  o.data.calc_loop_triangles();rec['nodes'][label]={'triangles':len(o.data.loop_triangles),'masked_faces':sum(f.material_index==1 for f in o.data.polygons)}
  if label=='MASTER':masters.append(o)
  else:export.append(o);o.hide_set(True);o.hide_render=True
 records.append(rec)
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Vehicles_Wagons_Rivercraft_003.blend'),compress=True)
for o in bpy.context.selected_objects:o.select_set(False)
for o in export:o.hide_set(False);o.hide_render=False;o.select_set(True)
bpy.context.view_layer.objects.active=export[0];bpy.ops.export_scene.gltf(filepath=str(out/'Vehicles_Wagons_Rivercraft_003.glb'),export_format='GLB',use_selection=True,export_apply=False,export_texcoords=True,export_normals=True,export_materials='EXPORT',export_yup=True,export_cameras=False)
(out/'manifest.json').write_text(json.dumps({'pack':'Vehicles Wagons Rivercraft 003','records':records,'blender':bpy.app.version_string,'scope':'Civilian vehicle visual exteriors only; no riders, real mechanics, engineering, transport or gameplay.'},indent=2)+'\n')
