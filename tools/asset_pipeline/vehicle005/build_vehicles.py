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
(42,'Hydrofoil commuter','sleek swept cabin exterior and inert stylized underside silhouette',11,3.8),
(43,'Electric river ferry','low broad twin hull with long glazed rectangular passenger cabin',16,3.8),
(44,'Autonomous survey vessel','small twin-hull civilian survey craft, sealed exterior mast shape',4.2,2),
(45,'Diving bell','rounded brass-toned hanging bell shell with dark base rim',2.8,3.2),
(46,'Hand-cranked submersible','historically inspired rounded rivet-like sealed capsule and small circular window',3.3,1.75),
(49,'Scientific research submersible','spherical pale research capsule, broad observation viewport',3.5,2.2),
(50,'Remotely operated underwater vehicle','small bright square art frame with opaque enclosed box and decorative lamp lenses',1.85,1.55),
(52,'Undersea cargo pod','wide squat closed cargo capsule with broad pale ring bands and rounded ends',3.6,1.65),
(53,'Steam road tractor','large exposed decorative iron wheel silhouette under dark cylindrical exterior body',4.1,2.67),
(54,'Early petrol motorcycle','historic bicycle-like open frame with dark wheels and sealed small body casing',2.35,1.30)]
MOVERS={8:[((-.90,y,.78),.76,.19,'wood_compact') for y in (-.82,.82)]+[((1.10,y,.43),.41,.14,'wood_compact') for y in (-.69,.69)],9:[((-.77,0,.40),.39,.10,'metal_spoke'),((.80,0,.40),.39,.10,'metal_spoke')]}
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
   n=12 if near or master else 8
   rows=[]
   for y,rr in ((-th/2,R*.91),(-th*.34,R),(th*.34,R),(th/2,R*.91)) if near or master else ((-th/2,R),(th/2,R)):
    rows.append([c+V((rr*math.cos(j*TAU/n),y,rr*math.sin(j*TAU/n))) for j in range(n)])
   for k0,(p,q) in enumerate(zip(rows,rows[1:])):
    for j in range(n):k=(j+1)%n;m.face([p[j],p[k],q[k],q[j]],(6 if wood else 4),smooth=True)
   m.face(list(reversed(rows[0])),5 if wood else 14);m.face(rows[-1],14 if wood and i==8 else 5 if wood else 14)
  else:
   n=(12 if typ in ('wood_compact','metal_compact') else 20) if near or master else (8 if i==8 else 10)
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
      k=(j+1)%n;m.face([p[j],p[k],q[k],q[j]],(14 if wood and k0==1 else 14 if wood and i==8 else 5 if wood else 4),smooth=True)
   else:
    for j in range(n):
     a=j*TAU/n;b=(j+1)*TAU/n;u=V((math.cos(a),0,math.sin(a)));v=V((math.cos(b),0,math.sin(b)))
     m.face([c+u*R,c+v*R,c+v*R*.82,c+u*R*.82],14 if wood else 4,smooth=True)
   count=8 if (wood or typ=='metal_compact') and (near or master) else 14 if near or master else (4 if i==8 else 5)
   for j in range(count):
    if dam and j==count//3:continue
    a=j*TAU/count;u=V((math.cos(a),0,math.sin(a)));v=V((-math.sin(a),0,math.cos(a)))
    ww=R*(.022 if wood else .010)
    m.face([c-v*ww,c+v*ww,c+u*R*.86+v*ww,c+u*R*.86-v*ww],14 if wood and i==8 else 5 if wood else 14)
  # Opaque center cap (appearance only, not an axle mechanism).
  tube([c+V((0,-th*.64,0)),c+V((0,th*.64,0))],[R*.13,R*.13],14 if not wood else 6,8 if near or master else (4 if i==8 else 5))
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
 if i==0:
  hull(10.8,2.9,1.00,12 if used else 8,deck=11,blunt=.09,flare=.20)
  # Sleek exterior wedge profile; no real foil arrangement, dimensions or hydrodynamics.
  cabin(-3.65,3.12,2.1,1.0,1.23,12 if used else 11,5 if near or master else 3,3)
  for sy in (-1,1):
   # Completely inert simplified opaque graphic underneath, no functional wing sections.
   quad([(-1.3,sy*.36,.21),(-.8,sy*.72,-.45),(1.35,sy*.72,-.45),(1.95,sy*.36,.21)],14)
  if maint:patchside(-.3,-1.06,1.25,.67,.24)
 elif i==1:
  twin(15.7,1.72,1.15,1.24,12 if used else 8,11)
  box((-.15,0,1.13),(13.8,4.02,.30),12)
  deckhouse(0,1.28,11.6,3.38,1.85,11 if not used else 12,7 if near or master else 4)
  box((-.4,0,3.21),(10.50,3.28,.17),3 if not used else 12)
  if maint:patchside(-.5,-1.70,1.55,.95,.27)
 elif i==2:
  twin(3.95,.69,.36,.56,12 if used else 8,11)
  box((0,0,.40),(2.80,1.67,.18),12)
  box((-.26,0,.72),(1.32,1.12,.48),11 if not used else 12)
  box((-.48,0,.99),(.68,.85,.11),14)
  pole((.29,0,.83),(.29,0,1.79),.10,14)
  # Sealed decorative cap only; no sensing or communications design.
  box((.29,0,1.80),(.33,.31,.16),3)
  if dam:box((-.26,-.58,.76),(.55,.03,.15),4)
  if maint:patchside(-.15,-.57,.55,.50,.16)
 elif i==3:
  lat((0,0,.20),[(0,1.06),(.17,1.12),(.32,1.02),(1.43,.93),(1.96,.70),(2.31,.43),(2.38,.23)],7 if used else 5,s=16 if near or master else 9,cap0=True,cap1=True)
  lat((0,0,.12),[(0,1.06),(.12,1.15),(.23,1.05)],14,s=14 if near or master else 8)
  lens((0,-1.065,1.09),.34,14);lens((0,-1.072,1.09),.265,3)
  if near or master:lens((0,1.065,1.09),.34,14);lens((0,1.072,1.09),.265,3)
  # Decorative hanging loop silhouette; no pressure, cable ratings or suspension instructions.
  if not dam:loop([(-.19,0,2.57),(-.14,0,2.86),(0,0,2.98),(.14,0,2.86),(.19,0,2.57)],6,.045)
  if maint:patchside(.0,-.98,.48,.48,.20)
 elif i==4:
  capsule((0,0,.78),3.1,.63,.69,12 if used else 7,.20)
  box((-.18,0,1.44),(.63,.45,.17),6)
  lens((.15,-.65,.81),.26,3)
  if near or master:
   for x in (-.68,.75):
    for j in range(8):
     a=j*TAU/8;z=.78+.66*math.sin(a);y=.66*math.cos(a);stone((x,y,z),.025,.025,.025,14,s=5,n=2)
  if dam:box((-.41,-.63,.66),(.34,.04,.20),6)
  if maint:patchside(.5,-.66,.52,.35,.14)
 elif i==5:
  # Distinct near-spherical scientific shell, broad painted view disk, no pressure vessel internals.
  lat((0,0,1.07),[(-.94,.15),(-.72,.63),(-.35,.89),(0,.94),(.35,.89),(.72,.63),(.94,.15)],12 if used else 11,s=16 if near or master else 9)
  lens((0,-.952,1.12),.51,14);lens((0,-.960,1.12),.435,3)
  if near or master:
   lens((.03,.95,1.16),.34,3)
   for x in (-.69,.69):box((x,-.67,.75),(.27,.17,.21),13)
  # Small flattened inert decorative lower exterior platform.
  box((0,0,.16),(1.90,1.39,.16),8)
  if dam:box((-.25,-.95,.84),(.28,.06,.18),12)
  if maint:patchside(.37,-.94,.60,.28,.18)
 elif i==6:
  # Civilian inspection artwork: open-looking silhouette around closed opaque casing;
  # no real actuator, propulsion, control, sensor, or engineering.
  box((0,0,.60),(1.30,1.02,.66),12 if used else 13)
  box((.68,0,.65),(.08,.76,.36),3)
  n=10 if near or master else 6;m.face([(.725,.15*math.cos(j*TAU/n),.64+.15*math.sin(j*TAU/n)) for j in range(n)],15)
  for y in (-.56,.56):
   for z in (.25,.97):pole((-.78,y,z),(.79,y,z),.07,14)
   for x in (-.78,.79):pole((x,y,.25),(x,y,.97),.07,14)
  for x in (-.78,.79):
   for z in (.25,.97):pole((x,-.56,z),(x,.56,z),.07,14)
  if near or master:
   for y in (-.37,.37):box((.73,y,.91),(.14,.14,.14),11)
  if dam:box((-.1,-.52,.66),(.31,.04,.14),4)
  if maint:patchside(-.15,-.53,.58,.30,.15)
 elif i==7:
  capsule((0,0,.80),3.5,.79,.77,12 if used else 8,.52)
  # Broad band graphic on a squat civilian sealed cargo pod. No guidance, control,
  # pressure handling, propulsion, weapons or operational details.
  for x in (-.78,.78):
   n=14 if near or master else 8
   for j in range(n):
    a=j*TAU/n;b=(j+1)*TAU/n
    quad([(x-.11,.805*math.cos(a),.80+.785*math.sin(a)),(x+.11,.805*math.cos(a),.80+.785*math.sin(a)),(x+.11,.805*math.cos(b),.80+.785*math.sin(b)),(x-.11,.805*math.cos(b),.80+.785*math.sin(b))],11 if not used else 6)
  # Squat freight shell with distinctive non-projectile, broad cargo-cradle silhouette.
  # Opaque art shapes, no actual cargo or handling engineering.
  for y in (-.60,.60):box((0,y,.13),(2.67,.38,.22),12)
  box((0,0,1.56),(1.37,.77,.13),12)
  for sy in (-1,1):
   box((0,sy*.80,.78),(.98,.09,.40),11 if not used else 6)
  if dam:box((-.25,-.87,.88),(.40,.04,.18),4)
  if maint:patchside(.19,-.81,.54,.43,.20)
 elif i==8:
  box((-.05,0,.80),(2.55,1.23,.33),14)
  capsule((.35,0,1.36),2.45,.48,.48,12 if used else 4,.46)
  stack(1.15,1.64,.84,.16,14)
  box((-1.03,0,1.18),(.85,1.16,.61),6 if used else 8)
  box((-1.04,0,1.53),(.36,.55,.09),7)
  for y in (-.60,.60):pole((-.97,y,1.39),(-.97,y,2.18),.068,14)
  box((-.97,0,2.22),(1.05,1.35,.11),6)
  if maint:patchside(-.8,-.59,1.10,.35,.19)
 elif i==9:
  A=(-.77,0,.40);B=(-.27,0,.87);C=(.08,0,.41);D=(.52,0,.87);E=(.80,0,.40)
  for a,b in ((A,B),(A,C),(B,C),(B,D),(C,D),(D,E)):pole(a,b,.057,12 if used else 8)
  box((.02,0,.58),(.39,.19,.30),14)
  box((.18,0,.89),(.53,.20,.14),6 if used else 8)
  pole(B,(-.29,0,1.05),.047,14);seat((-.29,0,1.08))
  pole(D,(.48,0,1.20),.047,14);handlebar(.48,1.22,.48,14)
  if maint:patchside(.08,-.10,.54,.19,.12)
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
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Vehicles_Civilian_Transition_005.blend'),compress=True)
for o in bpy.context.selected_objects:o.select_set(False)
for o in export:o.hide_set(False);o.hide_render=False;o.select_set(True)
bpy.context.view_layer.objects.active=export[0];bpy.ops.export_scene.gltf(filepath=str(out/'Vehicles_Civilian_Transition_005.glb'),export_format='GLB',use_selection=True,export_apply=False,export_texcoords=True,export_normals=True,export_materials='EXPORT',export_yup=True,export_cameras=False)
(out/'manifest.json').write_text(json.dumps({'pack':'Vehicles Civilian Transition 005','records':records,'blender':bpy.app.version_string,'scope':'Civilian vehicle visual exteriors only; no riders, real mechanics, engineering, transport or gameplay.'},indent=2)+'\n')
