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
(65,'Delivery box truck','modern compact flat-nose cab and tall rectangular urban freight box',6.3,3.1),
(66,'Heavy articulated truck','elongated freight trailer and separately silhouetted tall cab, three paired wheel groups',12.9,3.8),
(67,'Fuel road tanker','long civilian sealed rounded cylindrical trailer exterior, separated pale cab',11.9,3.5),
(68,'Water tanker truck','short broad turquoise oval tank shell on compact civilian rigid truck silhouette',6.7,3.0),
(69,'Fire engine','bright red civilian rescue vehicle, opaque exterior cabinet markings and rooftop light-like blocks',7.9,3.2),
(70,'Ambulance','tall closed pale patient-transport van with teal side stripe and orange marker graphics',5.8,2.6),
(71,'Electric compact car','smooth grille-free compact curved passenger shell and tall rounded window line',3.85,1.64),
(72,'Hydrogen fuel-cell bus','long pale civilian bus and isolated broad roof cover silhouette; no fuel system',10.9,3.5),
(73,'Autonomous electric shuttle','symmetric rounded small passenger pod, dark wraparound window graphics',4.2,2.25),
(74,'Modular freight convoy pod','compact smooth rectangular cargo pod with rounded corners and wide shadow seals',4.4,2.18)]
MOVERS={
0:[((x,y,.50),.48,.24,'rubber_solid') for x in (-1.89,2.00) for y in (-.96,.96)],
1:[((x,y,.56),.53,.28,'rubber_solid') for x in (-4.02,-1.75,5.0) for y in (-1.09,1.09)],
2:[((x,y,.54),.52,.28,'rubber_solid') for x in (-3.82,-1.72,4.65) for y in (-1.05,1.05)],
3:[((x,y,.49),.47,.24,'rubber_solid') for x in (-1.96,2.02) for y in (-.95,.95)],
4:[((x,y,.53),.51,.29,'rubber_solid') for x in (-2.62,2.42) for y in (-1.08,1.08)],
5:[((x,y,.43),.41,.22,'rubber_solid') for x in (-1.67,1.68) for y in (-.91,.91)],
6:[((x,y,.35),.33,.19,'rubber_solid') for x in (-1.09,1.11) for y in (-.77,.77)],
7:[((x,y,.52),.50,.30,'rubber_solid') for x in (-3.34,3.32) for y in (-1.12,1.12)],
8:[((x,y,.37),.35,.21,'rubber_solid') for x in (-1.25,1.25) for y in (-.82,.82)],
9:[((x,y,.39),.37,.22,'rubber_solid') for x in (-1.29,1.29) for y in (-.84,.84)]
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
    l=(k+1)%sides;self.face([rr[j][k],rr[j][l],rr[j+1][l],rr[j+1][k]],tile,[(k/sides,j/(len(rr)-1)),((k+1)/sides,j/(len(rr)-1)),((k+1)/sides,(j+1)/(len(rr)-1)),(k/sides,(j+1)/(len(rr)-1))],smooth=True)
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
   n=12 if near or master else 6
   # Rough closed log roller exterior: round timber face and end grain.
   rows=[]
   for y,rr in ((-th/2,R*.94),(-th/2+.018,R),(th/2-.018,R),(th/2,R*.95)) if near or master else ((-th/2,R),(th/2,R)):
    rows.append([c+V((rr*math.cos(j*TAU/n),y,rr*math.sin(j*TAU/n))) for j in range(n)])
   for p,q in zip(rows,rows[1:]):
    for j in range(n):k=(j+1)%n;m.face([p[j],p[k],q[k],q[j]],6,smooth=True)
   m.face(list(reversed(rows[0])),5);m.face(rows[-1],5);return
  solid='solid' in typ;wood=typ.startswith('wood');rubber=typ.startswith('rubber') or typ.startswith('metal')
  if solid:
   n=10 if near or master else 6
   rows=[]
   for y,rr in ((-th/2,R*.90),(-th*.32,R),(th*.32,R),(th/2,R*.90)) if near or master else ((-th/2,R),(th/2,R)):
    rows.append([c+V((rr*math.cos(j*TAU/n),y,rr*math.sin(j*TAU/n))) for j in range(n)])
   for k0,(p,q) in enumerate(zip(rows,rows[1:])):
    for j in range(n):k=(j+1)%n;m.face([p[j],p[k],q[k],q[j]],4,smooth=True)
   m.face(list(reversed(rows[0])),4);m.face(rows[-1],4)
   for sy in (-1,1):
    p=c+V((0,sy*(th*.5+.008),0));m.face([p+V((R*.60*math.cos(j*TAU/n),0,R*.60*math.sin(j*TAU/n))) for j in range(n)],15)
   # Small painted cap detail only; no mechanisms.
   if near or master:
    for sy in (-1,1):
     p=c+V((0,sy*(th*.5+.013),0));m.face([p+V((R*.16*math.cos(j*TAU/6),0,R*.16*math.sin(j*TAU/6))) for j in range(6)],14)
   return
  else:
   n=(12 if typ in ('wood_compact','metal_compact') else 20) if near or master else (8 if i in (0,1,4,5,6,7,8,9) else 10)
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
      k=(j+1)%n;m.face([p[j],p[k],q[k],q[j]],(14 if wood and k0==1 else 14 if wood and i in (0,1) else 5 if wood else 4),smooth=True)
   else:
    for j in range(n):
     a=j*TAU/n;b=(j+1)*TAU/n;u=V((math.cos(a),0,math.sin(a)));v=V((math.cos(b),0,math.sin(b)))
     m.face([c+u*R,c+v*R,c+v*R*.82,c+u*R*.82],14 if wood else 4,smooth=True)
   count=8 if (wood or typ=='metal_compact') and (near or master) else 14 if near or master else (4 if i in (0,1,4,5,6,7,8,9) else 5)
   for j in range(count):
    if dam and j==count//3:continue
    a=j*TAU/count;u=V((math.cos(a),0,math.sin(a)));v=V((-math.sin(a),0,math.cos(a)))
    ww=R*(.022 if wood else .010)
    m.face([c-v*ww,c+v*ww,c+u*R*.86+v*ww,c+u*R*.86-v*ww],14 if wood and i in (0,1) else 5 if wood else 14)
  # Opaque center cap (appearance only, not an axle mechanism).
  tube([c+V((0,-th*.64,0)),c+V((0,th*.64,0))],[R*.13,R*.13],14 if not wood else 6,8 if near or master else 4)
 def pole(a,b,w=.05,t=5):
  if not near and not master and i in (4,5,6,8):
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
 def hull(L,W,H,t,deck=5,blunt=.10,flare=.17):
  n=10 if near or master else 6
  def row(j):
   q=-1+2*j/n;w=W*.5*(blunt+(1-blunt)*max(0,1-q*q)**.45)
   # Artistic outer profile; no transport geometry or engineering data.
   return [(q*L/2,-w,H*(1+flare*abs(q)**4)),(q*L/2,-w*.84,H*.44),(q*L/2,-w*.42,H*.08),(q*L/2,w*.42,H*.08),(q*L/2,w*.84,H*.44),(q*L/2,w,H*(1+flare*abs(q)**4))]
  for j in range(n):
   A=row(j);B=row(j+1)
   for k in range(5):
    if (near or master) and k in (0,4):
     # Painted timber/metal side stripe and rub-rail appearance only.
     a,b,c,d=map(V,(A[k],B[k],B[k+1],A[k+1]))
     if k==0:
      aa=a.lerp(d,.14);bb=b.lerp(c,.14);quad([a,b,bb,aa],6 if t in (5,6) else 11);quad([aa,bb,c,d],t)
     else:
      aa=d.lerp(a,.14);bb=c.lerp(b,.14);quad([a,b,bb,aa],t);quad([aa,bb,c,d],6 if t in (5,6) else 11)
    else:quad([A[k],B[k],B[k+1],A[k+1]],t if k in (0,4) else 6 if t in (5,6) else 14)
   quad([A[0],B[0],B[5],A[5]],deck)
  for j in (0,n):m.face(row(j),t)
 def deckhouse(x,z,L,W,H,t=11,n=4):
  box((x,0,z+H/2),(L,W,H),t)
  for sy in (-1,1):
   for j in range(n):
    if dam and j==1 and sy==1:continue
    a=x-L*.42+L*.84*j/n;b=x-L*.42+L*.84*(j+1)/n-L*.065;y=sy*(W*.5+.007)
    quad([(a,y,z+H*.47),(b,y,z+H*.47),(b,y,z+H*.84),(a,y,z+H*.84)],3)
  # Front glazing, roof edge graphics.
  for xx in (x-L*.5-.008,x+L*.5+.008):
   quad([(xx,-W*.36,z+H*.51),(xx,W*.36,z+H*.51),(xx,W*.36,z+H*.89),(xx,-W*.36,z+H*.89)],3)
  box((x,0,z+H),(L*1.06,W*1.08,.10*H),6 if used else t)
 def rails(x0,x1,w,z,t=6):
  for sy in (-1,1):
   if dam and sy==1:continue
   quad([(x0,sy*w,z),(x1,sy*w,z),(x1,sy*w,z+.13),(x0,sy*w,z+.13)],t)
 def stack(x,z,h,r=.32,t=4):
  lat((x,0,z),[(0,r),(h*.85,r),(h,r*.96)],t,s=10 if near or master else (5 if i==8 else 6))
 def mast(x,z,h,span,t=11):
  pole((x,0,z),(x,0,z+h),.12,6)
  for j in range(2 if near or master else 1):
   zz=z+h*(.57+.33*j);wid=span*(1 if j==0 else .80);pole((x,-wid/2,zz),(x,wid/2,zz),.09,5)
   n=5 if near or master else 2
   for k in range(n):
    a=-wid/2+wid*k/n;b=-wid/2+wid*(k+1)/n
    if dam and k==n//2:continue
    def xx(y):return x+.27*math.cos(y/wid*PI)
    quad([(x,a,zz-.03),(x,b,zz-.03),(xx(b),b,zz-h*.30),(xx(a),a,zz-h*.30)],t if not used else 10)
 def patchside(x,y,z,w=.8,h=.35):
  quad([(x-w/2,y,z),(x+w/2,y,z),(x+w/2,y,z+h),(x-w/2,y,z+h)],10)
 def twin(L,W,H,gap,t=8,deck=6):
  for sy in (-1,1):
   start=len(m.v);hull(L,W,H,t,deck=deck,blunt=.12,flare=.14)
   for k in range(start,len(m.v)):
    x,y,z=m.v[k];m.v[k]=(x,y+sy*gap,z)
 def capsule(c,L,ry,rz,t,ends=.10):
  c=V(c);n=14 if near or master else 8
  rings=[(-.5,ends),(-.43,.73),(-.27,1),(0,1),(.27,1),(.43,.73),(.5,ends)] if near or master else [(-.5,ends),(-.31,.94),(.31,.94),(.5,ends)]
  rows=[[c+V((L*x,ry*f*math.cos(j*TAU/n),rz*f*math.sin(j*TAU/n))) for j in range(n)] for x,f in rings]
  for q,(A,B) in enumerate(zip(rows,rows[1:])):
   for j in range(n):k=(j+1)%n;m.face([A[j],A[k],B[k],B[j]],t if q%3 else (12 if used else t),smooth=True)
  m.face(list(reversed(rows[0])),t);m.face(rows[-1],t)
 def lens(c,R,t=3):
  # Flat painted viewport silhouette without glass engineering.
  x,y,z=c;n=12 if near or master else 7
  m.face([(x+R*math.cos(j*TAU/n),y,z+R*math.sin(j*TAU/n)) for j in range(n)],t)
 def body(sections,t,top=None,lower=None,smooth=False):
  # Artwork loft of broad octagonal exterior cross-sections; no chassis or real
  # vehicle geometry/functional systems. Width/height are visual artwork coordinates.
  def row(s):
   x,w,z0,z1=s;v=w*.5;h=z1-z0
   return [(x,-v*.72,z0),(x,-v,z0+h*.20),(x,-v,z1-h*.15),(x,-v*.74,z1),(x,v*.74,z1),(x,v,z1-h*.15),(x,v,z0+h*.20),(x,v*.72,z0)]
  rows=[row(s) for s in sections]
  for A,B in zip(rows,rows[1:]):
   for k in range(8):
    q=(k+1)%8;tile=top if k==3 and top is not None else lower if k in (0,6,7) and lower is not None else t
    m.face([A[k],A[q],B[q],B[k]],tile,smooth=smooth)
  m.face(list(reversed(rows[0])),t);m.face(rows[-1],t)
 def glass(x0,x1,wb,wt,z0,z1,t=3,count=2,xf0=None,xf1=None):
  # Opaque painted passenger greenhouse, not true interiors.
  a=xf0 if xf0 is not None else x0+.25;b=xf1 if xf1 is not None else x1-.25
  pts=[(x0,-wb,z0),(x1,-wb,z0),(x1,wb,z0),(x0,wb,z0),(a,-wt,z1),(b,-wt,z1),(b,wt,z1),(a,wt,z1)]
  m.face([pts[j] for j in (4,5,6,7)],t if used else 12 if i in (4,5) else 11)
  for sy in (-1,1):
   yb=sy*wb;yt=sy*wt
   # Closed opaque body under the decorative window graphics, no interior.
   quad([(x0,yb-sy*.009,z0),(x1,yb-sy*.009,z0),(b,yt-sy*.009,z1),(a,yt-sy*.009,z1)],12 if used else 8 if i in (4,6) else 11)
   for j in range(count):
    A=j/count+.018;B=(j+1)/count-.018
    q=lambda f,g:((x0+(x1-x0)*f)*(1-g)+(a+(b-a)*f)*g,(yb*(1-g)+yt*g),z0+(z1-z0)*g)
    if dam and sy==1 and j==0:tile=12
    else:tile=3
    quad([q(A,.07),q(B,.07),q(B,.94),q(A,.94)],tile)
  for k in (0,1):
   if k==0:quad([(x0,-wb,z0),(x0,wb,z0),(a,wt,z1),(a,-wt,z1)],3)
   else:quad([(x1,-wb,z0),(x1,wb,z0),(b,wt,z1),(b,-wt,z1)],3)
 def lamps(x,w,z,side=1,size=.21):
  for sy in (-1,1):
   m.face([(x,sy*w-size*.5,z-size*.27),(x,sy*w+size*.5,z-size*.27),(x,sy*w+size*.5,z+size*.27),(x,sy*w-size*.5,z+size*.27)],11 if side==1 else 13)
 def seam(x0,x1,y,z):
  quad([(x0,y,z),(x1,y,z),(x1,y,z+.017),(x0,y,z+.017)],12)
 def doorlabel(x,y,z,w=.28,h=.08,t=14):
  quad([(x-w/2,y,z),(x+w/2,y,z),(x+w/2,y,z+h),(x-w/2,y,z+h)],t)
 def cartrim(x0,x1,W,z,t=14):
  for sy in (-1,1):quad([(x0,sy*W,z),(x1,sy*W,z),(x1,sy*W,z+.045),(x0,sy*W,z+.045)],t)
 def cab(x0,x1,w,z,h,t):
  # Closed exterior loft and opaque glazing. No real cabin interior or vehicle systems.
  sections=[(x0,w*.89,z,z+h*.95),(x0+.20,w,z,z+h),(x1-.21,w,z,z+h*.95),(x1,w*.87,z+.08,z+h*.89)]
  if i==2 and not near and not master:sections=[sections[0],sections[1],sections[3]]
  body(sections,t,top=t,lower=4,smooth=True)
  for sy in (-1,1):
   y=sy*(w*.5+.009);a=x0+.23;b=x1-.24
   if not(dam and sy==1):quad([(a,y,z+h*.49),(b,y,z+h*.49),(b,y,z+h*.82),(a,y,z+h*.82)],3)
   if near or master:doorlabel((a+b)/2,y,z+h*.37,.16,.04,14)
  x=x1+.01;quad([(x,-w*.32,z+h*.47),(x,w*.32,z+h*.47),(x,w*.32,z+h*.77),(x,-w*.32,z+h*.77)],3)
  quad([(x,-w*.28,z+h*.23),(x,w*.28,z+h*.23),(x,w*.28,z+h*.32),(x,-w*.28,z+h*.32)],14)
  lamps(x+.008,w*.36,z+h*.22,size=.28)
  if maint:doorlabel((x0+x1)/2,-w*.51,z+h*.19,.35,.18,10)
 def freightbox(x0,x1,w,z,h,t,mark=12):
  box(((x0+x1)/2,0,z+h/2),(x1-x0,w,h),t)
  for sy in (-1,1):
   y=sy*(w*.5+.005);quad([(x0+.07,y,z+.12),(x1-.07,y,z+.12),(x1-.07,y,z+.19),(x0+.07,y,z+.19)],mark)
   if near or master:
    for x in (x0+.07,x1-.07):quad([(x,y,z+.20),(x+.035,y,z+.20),(x+.035,y,z+h-.14),(x,y,z+h-.14)],mark)
  for x in (x0-.006,):quad([(x,-w*.011,z+.10),(x,w*.011,z+.10),(x,w*.011,z+h-.09),(x,-w*.011,z+h-.09)],14)
  if dam:doorlabel(x0+.55,-w*.501,z+.40,.53,.23,12 if t!=12 else 4)
  if maint:doorlabel(x0+.72,-w*.501,z+.55,.50,.21,10)
 def under(x0,x1,w,z,t=14):
  if i==2 and not near and not master:
   quad([(x0,-w*.5,z),(x1,-w*.5,z),(x1,w*.5,z),(x0,w*.5,z)],t)
  else:box(((x0+x1)/2,0,z),(x1-x0,w,.17),t)
 def paintline(x0,x1,w,z,h,t):
  for sy in (-1,1):
   y=sy*(w*.50+.01);quad([(x0,y,z),(x1,y,z),(x1,y,z+h),(x0,y,z+h)],t)
 if i==0:
  under(-3.08,3.08,1.90,.65)
  freightbox(-3.04,.95,2.11,.72,2.25,11 if not used else 12,8)
  cab(1.02,3.05,1.96,.68,1.99,8 if not used else 12)
  if near or master:box((2.54,0,2.71),(1.03,1.58,.08),11)
 elif i==1:
  under(-6.34,3.96,2.14,.71)
  freightbox(-6.30,3.28,2.34,.82,2.65,11 if not used else 12,8)
  cab(3.73,6.27,2.20,.72,2.63,8 if not used else 12)
  if near or master:box((4.05,0,3.39),(.72,1.91,.19),8)
  if maint:doorlabel(-2.2,-1.18,1.48,1.05,.24,10)
 elif i==2:
  under(-5.85,3.69,2.10,.69)
  # Smooth opaque cylindrical trailer appearance only. No actual tank, fuel
  # transport equipment, containment, access design, piping or technical details.
  capsule((-1.18,0,1.83),9.16,1.10,.99,12 if used else 11,ends=.30)
  paintline(-4.1,1.8,2.18,1.73,.18,8)
  cab(3.52,5.82,2.05,.68,2.49,8 if not used else 12)
  if dam:doorlabel(-2.0,-1.112,1.38,.72,.26,4)
  if maint:doorlabel(-.3,-1.113,1.35,.64,.24,10)
 elif i==3:
  under(-3.23,3.30,1.89,.65)
  # Short broad oval opaque water-color shell, no hoses, pumps or plumbing.
  capsule((-.94,0,1.62),4.40,.99,.87,12 if used else 8,ends=.40)
  box((-.94,0,.81),(3.70,1.82,.19),14)
  for sy in (-1,1):doorlabel(-.50,sy*1.007,1.55,1.00,.25,11)
  cab(1.33,3.25,1.92,.68,1.94,11 if not used else 12)
  if dam:doorlabel(-.8,-1.010,1.21,.70,.25,4)
  if maint:doorlabel(-.36,-1.012,1.19,.58,.20,10)
 elif i==4:
  under(-3.82,3.82,2.12,.70)
  freightbox(-3.74,1.24,2.27,.75,2.28,0 if not used else 12,11)
  cab(1.30,3.78,2.15,.73,2.22,0 if not used else 12)
  for sy in (-1,1):
   y=sy*1.142
   for j in range(3 if near or master else 2):
    a=-3.40+1.4*j;b=a+1.15;quad([(a,y,1.00),(b,y,1.00),(b,y,2.37),(a,y,2.37)],14)
  # Decorative opaque emergency color blocks, no flashing pattern or systems.
  box((2.33,0,3.05),(.59,1.30,.16),11)
  box((-.96,0,3.07),(3.28,1.39,.11),14)
  if maint:doorlabel(-1.5,-1.145,1.15,.56,.25,10)
 elif i==5:
  body([(-2.84,1.80,.49,2.21),(-2.45,2.02,.45,2.52),(.68,2.01,.47,2.50),(1.65,1.96,.47,2.14),(2.84,1.60,.53,1.49)],11 if not used else 12,top=11,lower=4,smooth=True)
  for sy in (-1,1):
   y=sy*1.016;quad([(-2.36,y,1.09),(1.23,y,1.09),(1.23,y,1.32),(-2.36,y,1.32)],8)
   quad([(-.08,y,1.70),(1.30,y,1.70),(1.19,y,2.09),(-.08,y,2.12)],3)
   if near or master:doorlabel(-1.43,y,1.53,.50,.33,13)
  # Painted sloping windscreen follows upper shell silhouette; no interior.
  quad([(1.72,-.56,2.114),(1.72,.56,2.114),(2.58,.52,1.645),(2.58,-.52,1.645)],3)
  x=2.855;quad([(x,-.55,1.06),(x,.55,1.06),(x,.55,1.35),(x,-.55,1.35)],14)
  lamps(x+.006,.64,.89,size=.24)
  box((1.05,0,2.53),(.48,1.23,.12),13)
  if dam:doorlabel(-1.5,-1.019,1.10,.53,.18,12)
  if maint:doorlabel(-.78,-1.020,.83,.49,.19,10)
 elif i==6:
  body([(-1.86,1.30,.39,.82),(-1.57,1.72,.35,1.01),(-.43,1.77,.35,1.08),(1.20,1.70,.37,1.01),(1.84,1.40,.44,.70)],11 if used else 8,lower=4,smooth=True)
  glass(-1.51,1.25,.80,.61,1.02,1.62,3,xf0=-1.18,xf1=.73)
  # Grille-free painted closed nose and narrow pale lamps.
  lamps(1.848,.48,.62,size=.35)
  quad([(1.849,-.37,.60),(1.849,.37,.60),(1.849,.37,.63),(1.849,-.37,.63)],15)
  lamps(-1.868,.48,.72,side=-1,size=.24)
  cartrim(-1.35,1.30,.866,.50)
  if near or master:
   for sy in (-1,1):doorlabel(-.24,sy*.873,.93,.20,.035,11)
  if dam:doorlabel(-.72,-.873,.77,.38,.17,12)
  if maint:doorlabel(.08,-.873,.66,.33,.16,10)
 elif i==7:
  L=10.8;W=2.46;H=2.93;z=.59
  body([(-L/2,W*.90,z,H*.94),(-L*.42,W,z,H),(L*.40,W,z,H),(L/2,W*.90,z+.11,H*.94)],11 if not used else 12,top=12,lower=4,smooth=True)
  for sy in (-1,1):
   y=sy*(W*.5+.014)
   for j in range(7 if near or master else 4):
    a=-L*.405+L*.77*j/(7 if near or master else 4);b=a+L*.77/(7 if near or master else 4)-.12
    quad([(a,y,H*.57),(b,y,H*.57),(b,y,H*.80),(a,y,H*.80)],3 if not(dam and j==1) else 12)
   quad([(L*.24,y,z+.2),(L*.38,y,z+.2),(L*.38,y,H*.81),(L*.24,y,H*.81)],3)
  for xx in (-L/2-.012,L/2+.012):quad([(xx,-W*.32,H*.49),(xx,W*.32,H*.49),(xx,W*.32,H*.81),(xx,-W*.32,H*.81)],3)
  # Broad sealed rooftop cover graphic only; no actual tanks, hydrogen fuel or cells.
  body([(-3.12,1.45,H+.02,H+.20),(-2.85,1.62,H+.02,H+.50),(2.65,1.62,H+.02,H+.50),(2.96,1.45,H+.02,H+.20)],8 if not used else 12,lower=12,smooth=True)
  lamps(L/2+.016,W*.33,z+.39,size=.42)
  if maint:doorlabel(-.4,-W*.506,z+.27,.63,.23,10)
 elif i==8:
  body([(-2.04,1.32,.46,1.84),(-1.72,1.89,.40,2.19),(0,1.95,.40,2.21),(1.72,1.89,.40,2.19),(2.04,1.32,.46,1.84)],11 if not used else 12,top=12,lower=4,smooth=True)
  for sy in (-1,1):
   y=sy*.982
   for j in range(3):
    a=-1.55+1.04*j;b=a+.94
    quad([(a,y,1.10),(b,y,1.10),(b,y,1.78),(a,y,1.78)],3 if not(dam and j==1) else 12)
  for x in (-2.05,2.05):quad([(x,-.50,1.08),(x,.50,1.08),(x,.50,1.64),(x,-.50,1.64)],3)
  if near or master:
   for x in (-2.056,2.056):lamps(x,.40,.83,size=.23)
  if maint:doorlabel(-.03,-.987,.87,.29,.15,10)
 elif i==9:
  body([(-2.17,1.40,.47,1.84),(-1.84,1.88,.42,2.13),(1.84,1.88,.42,2.13),(2.17,1.40,.47,1.84)],12 if used else 8,top=11,lower=4,smooth=True)
  for sy in (-1,1):
   y=sy*.951;quad([(-1.60,y,.76),(1.60,y,.76),(1.60,y,1.71),(-1.60,y,1.71)],11 if not used else 12)
   for x in (-1.4,1.34):quad([(x,y+.001*sy,.83),(x+.04,y+.001*sy,.83),(x+.04,y+.001*sy,1.66),(x,y+.001*sy,1.66)],14)
  for x in (-2.18,2.18):
   quad([(x,-.49,.76),(x,.49,.76),(x,.49,1.55),(x,-.49,1.55)],12)
  if dam:doorlabel(-.55,-.954,1.02,.42,.25,4)
  if maint:doorlabel(.34,-.954,.93,.44,.19,10)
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
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Vehicles_Civilian_Freight_007.blend'),compress=True)
for o in bpy.context.selected_objects:o.select_set(False)
for o in export:o.hide_set(False);o.hide_render=False;o.select_set(True)
bpy.context.view_layer.objects.active=export[0];bpy.ops.export_scene.gltf(filepath=str(out/'Vehicles_Civilian_Freight_007.glb'),export_format='GLB',use_selection=True,export_apply=False,export_texcoords=True,export_normals=True,export_materials='EXPORT',export_yup=True,export_cameras=False)
(out/'manifest.json').write_text(json.dumps({'pack':'Vehicles Civilian Freight 007','records':records,'blender':bpy.app.version_string,'scope':'Civilian vehicle visual exteriors only; no riders, real mechanics, engineering, transport or gameplay.'},indent=2)+'\n')
