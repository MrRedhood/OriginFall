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
(11,'Cargo bicycle','elongated low-front-box cycle with smaller forward wheel and dark rear saddle',2.33,1.15),
(12,'Mountain bicycle','reinforced angled frame, visibly thicker knobby-style tires and raised fork silhouette',1.88,1.18),
(13,'Road racing bicycle','slender long diamond frame, thin tires and curved drop-bar exterior',1.93,1.12),
(14,'Electric commuter bicycle','easy-step curved frame with closed opaque battery-like housing and rear rack',1.90,1.17),
(15,'Electric cargo tricycle','three-wheel cargo platform, compact upright front and closed cargo tray',2.12,1.30),
(16,'Adaptive handcycle','recumbent three-wheel silhouette with angled padded seat and neutral handhold',2.22,.87),
(17,'Solar-assisted utility cycle','three-wheel weatherproof cargo shell and dark panel canopy, speculative appearance only',2.23,1.72),
(18,'Pack travois','long V-spreading timber poles with triangular hide webbing, no attached animal',2.20,.82),
(19,'Donkey pack saddle','curved leather-like saddle pad and paired woven side pannier baskets, animal absent',1.20,.90),
(20,'Ox cart','heavy high-sided wooden box, large paired spoked wheels and long decorative drawbar/yoke',2.80,1.58)]
# Visual centers for decorative wheel pose only, not real dimensions or mechanisms.
MOVERS={
 0:[((-.76,0,.35),.34,.075,'metal_spoke'),((1.04,0,.23),.22,.065,'metal_spoke')],
 1:[((-.60,0,.36),.35,.125,'metal_knobby'),((.60,0,.36),.35,.125,'metal_knobby')],
 2:[((-.64,0,.35),.34,.045,'metal_spoke'),((.64,0,.35),.34,.045,'metal_spoke')],
 3:[((-.62,0,.34),.33,.075,'metal_spoke'),((.62,0,.34),.33,.075,'metal_spoke')],
 4:[((-.64,-.53,.28),.27,.11,'metal_compact'),((-.64,.53,.28),.27,.11,'metal_compact'),((.79,0,.25),.24,.09,'metal_compact')],
 5:[((-.60,-.46,.31),.30,.06,'metal_compact'),((-.60,.46,.31),.30,.06,'metal_compact'),((.91,0,.29),.28,.06,'metal_compact')],
 6:[((-.58,-.53,.28),.27,.11,'metal_compact'),((-.58,.53,.28),.27,.11,'metal_compact'),((.85,0,.25),.24,.09,'metal_compact')],
 9:[((-.38,-.68,.56),.55,.125,'wood_spoke'),((-.38,.68,.56),.55,.125,'wood_spoke')]
}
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
   n=18 if near or master else 9
   rows=[]
   for y,rr in ((-th/2,R*.91),(-th*.34,R),(th*.34,R),(th/2,R*.91)) if near or master else ((-th/2,R),(th/2,R)):
    rows.append([c+V((rr*math.cos(j*TAU/n),y,rr*math.sin(j*TAU/n))) for j in range(n)])
   for k0,(p,q) in enumerate(zip(rows,rows[1:])):
    for j in range(n):k=(j+1)%n;m.face([p[j],p[k],q[k],q[j]],(6 if wood else 4),smooth=True)
   m.face(list(reversed(rows[0])),5 if wood else 14);m.face(rows[-1],5 if wood else 14)
  else:
   n=(14 if typ=='metal_compact' else 24 if typ=='metal_knobby' else 20) if near or master else 16
   if near or master:
    if wood:profile=[(-th/2,R*.82),(-th/2,R*.96),(-th*.32,R),(th*.32,R),(th/2,R*.96),(th/2,R*.82)]
    elif typ=='metal_compact':profile=[(-th*.5,R*.82),(-th*.35,R),(th*.35,R),(th*.5,R*.82)]
    else:profile=[(-th*.45,R*.80),(-th*.5,R*.91),(-th*.30,R),(th*.30,R),(th*.5,R*.91),(th*.45,R*.80)]
    rows=[]
    for y,rr in profile:
     rows.append([c+V(((rr*(1.035 if typ=='metal_knobby' and rr==R and j%2==0 else 1))*math.cos(j*TAU/n),y,(rr*(1.035 if typ=='metal_knobby' and rr==R and j%2==0 else 1))*math.sin(j*TAU/n))) for j in range(n)])
    for k0,p in enumerate(rows):
     q=rows[(k0+1)%len(rows)]
     for j in range(n):
      k=(j+1)%n;m.face([p[j],p[k],q[k],q[j]],(14 if wood and k0 in (1,2,3) else 5 if wood else 4),smooth=True)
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
 if i==0:
  # Long front box, visibly different proportions from the basic safety cycle.
  A=(-.76,0,.35);B=(-.47,0,.80);C=(-.20,0,.36);D=(.22,0,.79)
  for a,b in ((A,B),(B,C),(A,C),(B,D),(C,D)):pole(a,b,.055,12 if used else 8)
  pole(C,(.93,0,.32),.080,14);pole((.93,0,.32),(1.04,0,.23),.065,14)
  tray(.38,.16,.83,.63,.34,6 if used else 5)
  pole(B,(-.47,0,1.02),.048,14);seat((-.47,0,1.05))
  pole(D,(.16,0,1.13),.048,14);handlebar(.16,1.15,.44,14)
  if maint:m.face([(.37,-.325,.51),(.55,-.325,.51),(.55,-.325,.62),(.37,-.325,.62)],10)
 elif i==1:
  # Bold angular frame and bulky tires; no working suspension or brakes.
  A=(-.60,0,.36);B=(-.21,0,.79);C=(.04,0,.39);D=(.40,0,.69);E=(.60,0,.36)
  for j,(a,b) in enumerate(((A,B),(A,C),(B,C),(B,D),(C,D))):pole(a,b,.075 if j==3 else .065,12 if used else 8)
  for sy in (-1,1):pole((.40,sy*.05,.74),(.60,sy*.073,.36),.065,14)
  pole(B,(-.23,0,1.00),.047,14);seat((-.23,0,1.03))
  pole(D,(.36,0,1.10),.052,14);handlebar(.36,1.13,.52,14)
  if near or master:box((.06,0,.40),(.17,.12,.14),14)
  if maint:patch((-.20,-.04,.67),.13,.09,10)
 elif i==2:
  # Thin light frame and unmistakable drop-handlebar outline.
  A=(-.64,0,.35);B=(-.19,0,.80);C=(.02,0,.34);D=(.46,0,.76);E=(.64,0,.35)
  for a,b in ((A,B),(B,C),(A,C),(B,D),(C,D),(D,E)):pole(a,b,.038,12 if used else 2)
  pole(B,(-.20,0,1.01),.036,14);seat((-.20,0,1.03))
  pole(D,(.51,0,.97),.038,14)
  pole((.51,-.20,.97),(.51,.20,.97),.039,14)
  for sy in (-1,1):
   if dam and sy>0:continue
   loop([(.51,sy*.20,.97),(.63,sy*.20,.91),(.65,sy*.20,.79),(.55,sy*.20,.77)],4,.026)
  if maint:patch((.15,-.04,.54),.12,.10,10)
 elif i==3:
  # Low step-through visual frame and inert sealed dark case.
  A=(-.62,0,.34);C=(.02,0,.38);D=(.40,0,.75);E=(.62,0,.34)
  pole(A,(-.22,0,.64),.054,8 if not used else 12)
  loop([(-.22,0,.64),(-.03,0,.42),(.26,0,.42),D],8 if not used else 12,.043)
  pole(A,C,.045,14);pole(D,E,.052,14)
  box((.10,0,.49),(.43,.16,.18),4 if not used else 12)
  pole((-.22,0,.62),(-.26,0,.95),.048,14);seat((-.26,0,.98))
  pole(D,(.40,0,1.08),.047,14);handlebar(.40,1.10,.44,14)
  # decorative rear cargo pad, no mechanical drive internals
  if not dam:box((-.60,0,.71),(.36,.23,.045),14)
  if maint:patch((.12,-.09,.51),.13,.10,10)
 elif i==4:
  # Rear cargo open tray above paired rear wheels and single front wheel.
  tray(.43,-.96,-.10,1.04,.37,8 if not used else 12)
  pole((-.58,-.46,.44),(.09,-.18,.43),.072,14);pole((-.58,.46,.44),(.09,.18,.43),.072,14)
  pole((-.06,0,.45),(.61,0,.34),.073,8 if not used else 12)
  pole((.61,0,.34),(.79,0,.25),.054,14);pole((.61,0,.34),(.61,0,1.15),.054,14)
  handlebar(.61,1.17,.50,14);seat((.10,0,.95));pole((.10,0,.45),(.10,0,.92),.049,14)
  box((.03,0,.55),(.25,.16,.22),4)
  if maint:patch((-.53,-.52,.62),.18,.10,10)
 elif i==5:
  # Low recumbent seating exterior and three wheels, no human or hand drive.
  pole((-.63,-.42,.34),(.77,-.055,.30),.055,12 if used else 8)
  pole((-.63,.42,.34),(.77,.055,.30),.055,12 if used else 8)
  pole((.77,0,.30),(.91,0,.29),.048,14)
  box((-.28,0,.42),(.57,.45,.09),4 if not used else 12)
  # tilted opaque back pad, purely visual
  p=V((-.46,0,.43));q=V((-.70,0,.82));u=V((0,.23,0));m.face([p-u,p+u,q+u,q-u],4)
  m.face([p-u+V((-.03,0,0)),q-u+V((-.03,0,0)),q+u+V((-.03,0,0)),p+u+V((-.03,0,0))],12)
  pole((.34,0,.31),(.24,0,.70),.045,14)
  if not dam:handlebar(.24,.70,.36,14)
  for y in (-.16,.16):pole((.66,y,.31),(.88,y,.34),.041,14)
  if maint:patch((-.35,-.24,.45),.12,.10,10)
 elif i==6:
  # Speculative civilian cargo cycle with dark decorative panel roof, no actual solar power.
  box((-.48,0,.68),(.94,.98,.66),8 if not used else 12)
  box((-.48,-.502,.71),(.78,.028,.47),14)
  pole((-.04,0,.44),(.70,0,.34),.072,14);pole((.70,0,.34),(.85,0,.25),.054,14)
  pole((.70,0,.34),(.70,0,1.15),.054,14);handlebar(.70,1.16,.45,14)
  pole((.12,0,.45),(.12,0,.92),.045,14);seat((.12,0,.95))
  for x in (-.82,.38):
   for y in (-.44,.44):pole((x,y,.98),(x,y,1.55),.057,14)
  # Roof panel is a single painted dark shell, no collector internals, wiring or system.
  box((-.22,0,1.58),(1.43,1.05,.075),4 if used else 8)
  if not dam:box((-.22,0,1.63),(1.35,.96,.025),3 if not used else 12)
  if near or master:
   for x in (-.62,-.18,.26):box((x,0,1.648),(.012,.94,.008),12)
  if maint:patch((-.50,-.53,.69),.17,.10,10)
 elif i==7:
  # Animal-free V-shaped hide-webbing travois silhouette.
  for sy in (-1,1):
   tube([(-1.07,sy*.43,.08),(0,sy*.30,.13),(1.03,sy*.12,.42)],[.050,.048,.043],6 if used else 5,8 if near or master else 5)
  n=9 if near or master else 6
  for j in range(n):
   if dam and j==n//2:continue
   x=-.87+1.55*j/n;xx=-.87+1.55*(j+1)/n;w=.43-.31*(x+1.07)/2.10;ww=.43-.31*(xx+1.07)/2.10
   z=.10+.18*(x+1.07)/2.1;zz=.10+.18*(xx+1.07)/2.1
   m.face([(x,-w,z),(xx,-ww,zz),(xx,ww,zz),(x,w,z)],10 if used else 9)
  for sy in (-1,1):pole((.69,sy*.16,.38),(1.05,sy*.12,.43),.035,6)
  if maint:patch((-.12,-.27,.17),.17,.11,10)
 elif i==8:
  # Standalone accessory on invisible future animal host; no animal anatomy.
  n=10 if near or master else 6
  for j in range(n):
   if dam and j==n//2:continue
   a=-.50+j/n;b=-.50+(j+1)/n
   def h(y):return .53-.15*(abs(y)/.50)**1.6
   m.face([(-.54,a,h(a)),(.54,a,h(a)),(.54,b,h(b)),(-.54,b,h(b))],10 if used else 7)
  for sy in (-1,1):
   # paired woven pannier baskets with rounded visual corners and dark empty tops
   start=len(m.v);cy=sy*.40;n=10 if near or master else 6
   lat((0,cy,.035),[(0,.23),(.07,.26),(.37,.29),(.46,.30),(.48,.27),(.39,.24)],10 if used else 9,s=n,cap1=False)
   m.disk((0,cy,.43),.235,4,n)
   for j in range(start,len(m.v)):
    x,y,z=m.v[j];m.v[j]=(x*1.13,cy+(y-cy)*.65,z)
   for x in (-.20,.20):
    if dam and sy>0 and x>0:continue
    loop([(x,sy*.19,.51),(x,sy*.31,.53),(x,sy*.52,.49),(x,sy*.55,.25)],7,.026)
  if near or master:box((0,0,.55),(.70,.24,.045),6)
  if maint:patch((.22,-.55,.39),.18,.12,10)
 elif i==9:
  # Large high-sided ox cart silhouette, no animal or functional attachment.
  box((-.30,0,.70),(1.62,1.13,.12),6 if used else 5)
  for sy in (-1,1):
   box((-.30,sy*.59,.98),(1.64,.095,.50 if not dam or sy<0 else .33),5 if not used else 6)
   for x in (-1.02,.42):pole((x,sy*.59,.70),(x,sy*.59,1.32),.085,6)
   if near or master:
    for z in (.86,1.06):m.face([(-1.10,sy*.642,z),(.50,sy*.642,z),(.50,sy*.642,z+.026),(-1.10,sy*.642,z+.026)],6)
  for x in (-1.12,.52):box((x,0,.98),(.095,1.10,.50),5)
  # Decorative extended central timber drawbar and crosspiece, no real yoke/harness design.
  pole((.50,0,.67),(1.43,0,.77),.115,6)
  pole((1.40,-.39,.77),(1.40,.39,.77),.084,5)
  for x in (-1.05,.44):box((x,-.66,.76),(.16,.04,.28),14)
  if maint:patch((.15,-.65,1.00),.20,.13,10)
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
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Vehicles_Cycles_AnimalDrawn_002.blend'),compress=True)
for o in bpy.context.selected_objects:o.select_set(False)
for o in export:o.hide_set(False);o.hide_render=False;o.select_set(True)
bpy.context.view_layer.objects.active=export[0];bpy.ops.export_scene.gltf(filepath=str(out/'Vehicles_Cycles_AnimalDrawn_002.glb'),export_format='GLB',use_selection=True,export_apply=False,export_texcoords=True,export_normals=True,export_materials='EXPORT',export_yup=True,export_cameras=False)
(out/'manifest.json').write_text(json.dumps({'pack':'Vehicles Cycles AnimalDrawn 002','records':records,'blender':bpy.app.version_string,'scope':'Civilian vehicle visual exteriors only; no riders, real mechanics, engineering, transport or gameplay.'},indent=2)+'\n')
