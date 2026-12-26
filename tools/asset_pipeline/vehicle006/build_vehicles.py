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
(55,'Early petrol automobile','open-top carriage body, upright old-style hood and brass-toned exterior lamps',3.8,1.75),
(56,'Early delivery van','historic squared cargo box, old-style small cab and separated wheel silhouette',4.4,2.38),
(57,'City motorcycle','compact curved body and prominent exposed wheels, sealed exterior casing',2.2,1.20),
(58,'Electric scooter','low open step-through deck and upright slender handlebar silhouette',1.85,1.32),
(59,'Commuter hatchback','compact rounded five-door passenger shell and sloping rear glazing',3.85,1.56),
(60,'Family sedan','long three-volume body, low hood and broad passenger greenhouse',4.6,1.48),
(61,'Utility pickup','civilian double cabin and empty rear open cargo bed',4.85,1.84),
(62,'Off-road utility vehicle','civilian high-clearance squared adventure vehicle and tall glazed cabin',4.3,2.05),
(63,'City bus','long low-floor-like exterior, large passenger doors and repeating side window rhythm',9.8,3.1),
(64,'Intercity coach','tall rounded long-distance passenger shell, darker lower luggage-band exterior',11.8,3.7)]
MOVERS={
0:[((x,y,.45),.44,.11,'wood_compact') for x in (-1.16,1.18) for y in (-.70,.70)],
1:[((x,y,.45),.44,.15,'metal_compact') for x in (-1.31,1.31) for y in (-.73,.73)],
2:[((x,0,.35),.34,.13,'metal_compact') for x in (-.71,.73)],
3:[((x,0,.26),.25,.10,'rubber_solid') for x in (-.61,.63)],
4:[((x,y,.34),.33,.19,'rubber_solid') for x in (-1.14,1.12) for y in (-.78,.78)],
5:[((x,y,.35),.34,.20,'rubber_solid') for x in (-1.37,1.39) for y in (-.82,.82)],
6:[((x,y,.42),.41,.24,'rubber_solid') for x in (-1.53,1.40) for y in (-.86,.86)],
7:[((x,y,.47),.46,.25,'rubber_solid') for x in (-1.30,1.27) for y in (-.92,.92)],
8:[((x,y,.52),.50,.32,'rubber_solid') for x in (-3.08,3.06) for y in (-1.09,1.09)],
9:[((x,y,.58),.56,.34,'rubber_solid') for x in (-3.72,3.75) for y in (-1.16,1.16)]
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
   n=12 if near or master else (6 if i in (0,1,4,5,6,7,8,9) else 8)
   rows=[]
   for y,rr in ((-th/2,R*.91),(-th*.34,R),(th*.34,R),(th/2,R*.91)) if near or master else ((-th/2,R),(th/2,R)):
    rows.append([c+V((rr*math.cos(j*TAU/n),y,rr*math.sin(j*TAU/n))) for j in range(n)])
   for k0,(p,q) in enumerate(zip(rows,rows[1:])):
    for j in range(n):k=(j+1)%n;m.face([p[j],p[k],q[k],q[j]],(6 if wood else 4),smooth=True)
   m.face(list(reversed(rows[0])),5 if wood else 4);m.face(rows[-1],5 if wood else 4)
   if not wood:
    for sy in (-1,1):
     p=c+V((0,sy*(th*.5+.008),0));m.face([p+V((R*.58*math.cos(j*TAU/n),0,R*.58*math.sin(j*TAU/n))) for j in range(n)],15)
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
 if i==0:
  # Historic open carriage-derived body; closed hood casing, no real engine.
  body([(-1.57,1.22,.50,.88),(-.91,1.35,.49,.91),(.42,1.35,.49,.90),(1.63,.75,.53,.85)],8 if not used else 12,lower=6)
  box((.98,0,.99),(1.29,.77,.55),4 if not used else 12)
  box((-.87,0,1.12),(.57,1.10,.12),7)
  box((-.87,0,1.30),(.15,1.10,.35),7)
  box((-.09,0,1.05),(.41,1.0,.11),6)
  quad([(.43,-.45,1.16),(.43,.45,1.16),(.36,.43,1.57),(.36,-.43,1.57)],3)
  if near or master:
   for y in (-.45,.45):box((1.37,y,1.13),(.15,.15,.18),9)
  lamps(1.63,.33,.83,size=.17)
  if maint:doorlabel(-.8,-.681,.72,.33,.15,10)
 elif i==1:
  body([(-2.06,1.43,.59,.78),(2.04,1.43,.59,.78)],12 if used else 8,lower=14)
  # Historic tall cargo box with dark painted rear door seam and closed cabin.
  box((-.77,0,1.49),(2.35,1.45,1.53),6 if used else 11)
  body([(.48,1.33,.85,1.20),(1.40,1.23,.85,1.20),(1.97,.80,.81,1.16)],12 if used else 8,top=8,lower=14)
  glass(.49,1.22,.63,.59,1.19,1.82,count=1,xf0=.52,xf1=1.17)
  box((.84,0,1.85),(.87,1.30,.10),6)
  box((1.55,0,1.18),(.70,.83,.30),4 if not used else 12)
  lamps(1.98,.29,1.03,size=.20)
  if near or master:
   for sy in (-1,1):seam(-1.85,.36,sy*.73,1.10)
  if dam:doorlabel(-1.2,-.74,1.35,.55,.27,12)
  if maint:doorlabel(-.7,-.74,1.15,.38,.24,10)
 elif i==2:
  # Compact city motorcycle with broad curved body and distinct saddle profile.
  A=(-.71,0,.35);B=(-.20,0,.78);C=(.16,0,.38);D=(.49,0,.79);E=(.73,0,.35)
  for a,b in ((A,B),(A,C),(B,C),(C,D),(D,E)):pole(a,b,.063,14)
  body([(-.52,.21,.55,.76),(-.17,.30,.59,.91),(.29,.29,.51,.83),(.49,.15,.46,.71)],12 if used else 8,lower=4,smooth=True)
  box((-.22,0,.50),(.44,.23,.22),4)
  box((-.42,0,.82),(.43,.25,.085),4)
  pole(D,(.38,0,1.11),.047,14);handlebar(.38,1.14,.46,14)
  box((.54,0,.94),(.13,.24,.16),11)
  if maint:doorlabel(-.1,-.16,.68,.20,.11,10)
 elif i==3:
  # Low open step-through civilian scooter, sealed deck shape.
  body([(-.65,.32,.24,.40),(-.31,.36,.26,.44),(.35,.35,.26,.41),(.60,.26,.26,.39)],12 if used else 8,lower=4)
  pole((.46,0,.39),(.53,0,1.19),.060,14);handlebar(.53,1.22,.43,14)
  box((.52,0,1.12),(.12,.16,.13),11)
  # Curved rear fender-like decorative shell, no drive systems.
  n=6 if near or master else 3
  for j in range(n):
   a=.10+PI*j/n;b=.10+PI*(j+1)/n
   quad([(-.61+.27*math.cos(a),-.10,.26+.27*math.sin(a)),(-.61+.27*math.cos(b),-.10,.26+.27*math.sin(b)),(-.61+.27*math.cos(b),.10,.26+.27*math.sin(b)),(-.61+.27*math.cos(a),.10,.26+.27*math.sin(a))],8 if not used else 12)
  if dam:box((-.20,0,.40),(.18,.31,.035),4)
  if maint:doorlabel(.06,-.18,.36,.15,.06,10)
 elif i in (4,5,6,7):
  if i==4:
   secs=[(-1.88,1.42,.38,.79),(-1.52,1.72,.34,1.02),(-.28,1.76,.34,1.04),(1.43,1.69,.36,.91),(1.88,1.38,.43,.66)]
   G=(-1.47,.77,.81,.63,1.00,1.57,-1.18,.42)
   x0,x1=-1.54,1.47;W=.862;t=8 if not used else 12
  elif i==5:
   secs=[(-2.26,1.52,.38,.76),(-1.82,1.83,.35,.90),(-.84,1.84,.35,.94),(1.38,1.84,.36,.89),(2.25,1.50,.43,.66)]
   G=(-1.11,.96,.85,.65,.93,1.45,-.83,.69)
   x0,x1=-1.85,1.83;W=.906;t=2 if not used else 12
  elif i==6:
   secs=[(-2.46,1.73,.49,.83),(-1.99,1.90,.44,1.00),(-.30,1.94,.44,1.05),(1.71,1.92,.48,1.03),(2.38,1.66,.51,.83)]
   G=(-.56,1.44,.90,.70,1.02,1.82,-.27,1.16)
   x0,x1=-1.97,1.80;W=.957;t=8 if not used else 12
  else:
   secs=[(-2.14,1.73,.59,1.00),(-1.80,2.02,.56,1.23),(-.31,2.02,.56,1.28),(1.53,2.00,.58,1.19),(2.14,1.77,.64,1.00)]
   G=(-1.76,.99,.95,.83,1.22,2.04,-1.66,.86)
   x0,x1=-1.81,1.72;W=1.011;t=13 if not used else 12
  body(secs,t,lower=4,smooth=True)
  glass(G[0],G[1],G[2],G[3],G[4],G[5],count=3 if i in (4,6,7) else 2,xf0=G[6],xf1=G[7])
  lamps(secs[-1][0]+.005,secs[-1][1]*.40,secs[-1][3]-.13,size=.30)
  lamps(secs[0][0]-.005,secs[0][1]*.40,secs[0][3]-.12,side=-1,size=.25)
  cartrim(x0,x1,W,secs[1][2]+.15)
  # Painted front grille-like band, no functional air or machinery.
  xn=secs[-1][0]+.010;wid=secs[-1][1]*.34;zz=secs[-1][2]+.125
  quad([(xn,-wid,zz),(xn,wid,zz),(xn,wid,zz+.10),(xn,-wid,zz+.10)],4)
  xn=secs[-1][0]+.013
  for sy in (-1,1):
   y=secs[-1][1]*.38*sy;quad([(xn,y-.13,zz+.12),(xn,y+.13,zz+.12),(xn,y+.13,zz+.23),(xn,y-.13,zz+.23)],15)
  if near or master:
   for sy in (-1,1):
    y=sy*(W+.005);x=G[0]+(G[1]-G[0])*.5
    quad([(x-.011,y,G[4]-.18),(x+.011,y,G[4]-.18),(x+.011,y,secs[1][2]+.17),(x-.011,y,secs[1][2]+.17)],14)

  if i==6:
   # Open cargo bed has no interior cabin; opaque simple tray exterior.
   for sy in (-1,1):quad([(-2.3,sy*.92,1.00),(-.60,sy*.92,1.00),(-.60,sy*.92,1.36),(-2.3,sy*.92,1.36)],t)
   quad([(-2.29,-.92,1.00),(-2.29,.92,1.00),(-2.29,.92,1.36),(-2.29,-.92,1.36)],t)
   quad([(-2.25,-.82,1.02),(-.59,-.82,1.02),(-.59,.82,1.02),(-2.25,.82,1.02)],6)
  if near or master:
   for sy in (-1,1):
    for j in range(2):doorlabel(G[0]+(G[1]-G[0])*(j+.50)/2,sy*W,G[4]-.10,.20,.035,14)
  if dam:doorlabel(-.75,-W,secs[1][2]+.27,.43,.15,12)
  if maint:doorlabel(-.04,-W,secs[1][2]+.32,.36,.16,10)
 else:
  L=9.7 if i==8 else 11.7;W=2.40 if i==8 else 2.54;H=2.96 if i==8 else 3.55;t=8 if i==8 and not used else 11 if i==9 and not used else 12
  z=.58 if i==8 else .64
  body([(-L/2,W*.89,z,H*.90),(-L*.42,W,z,H),(L*.39,W,z,H),(L/2,W*.86,z+.12,H*.92)],t,top=11 if i==8 else 12,lower=4,smooth=True)
  n=(7 if i==8 else 8) if near or master else 4
  for sy in (-1,1):
   y=sy*(W*.5+.012)
   for j in range(n):
    a=-L*.405+L*.77*j/n;b=-L*.405+L*.77*(j+1)/n-.10
    if dam and sy==1 and j==1:tile=12
    else:tile=3
    quad([(a,y,H*.57),(b,y,H*.57),(b,y,H*.79),(a,y,H*.79)],tile)
  for x in (-L/2-.012,L/2+.012):
   quad([(x,-W*.32,H*.49),(x,W*.32,H*.49),(x,W*.32,H*.81),(x,-W*.32,H*.81)],3)
  for sy in (-1,1):
   y=sy*(W*.5+.005)
   quad([(-L*.41,y,z+.45),(L*.41,y,z+.45),(L*.41,y,z+.59),(-L*.41,y,z+.59)],14 if i==9 else 11)
   if i==8:
    quad([(L*.25,y,z+.25),(L*.39,y,z+.25),(L*.39,y,H*.87),(L*.25,y,H*.87)],3)
   else:
    for j in range(3 if near or master else 2):
     a=-L*.38+L*.65*j/3;b=a+L*.18
     quad([(a,y,z+.23),(b,y,z+.23),(b,y,z+.70),(a,y,z+.70)],12)
  lamps(L/2+.005,W*.33,z+.39,size=.43)
  lamps(-L/2-.005,W*.33,z+.39,side=-1,size=.36)
  if near or master:
   quad([(L/2+.015,-W*.30,H*.44),(L/2+.015,W*.30,H*.44),(L/2+.015,W*.30,H*.46),(L/2+.015,-W*.30,H*.46)],14)
  if dam:doorlabel(-L*.18,-W*.5-.012,z+.27,.80,.26,4)
  if maint:doorlabel(L*.10,-W*.5-.012,z+.30,.72,.25,10)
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
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Vehicles_Civilian_Road_006.blend'),compress=True)
for o in bpy.context.selected_objects:o.select_set(False)
for o in export:o.hide_set(False);o.hide_render=False;o.select_set(True)
bpy.context.view_layer.objects.active=export[0];bpy.ops.export_scene.gltf(filepath=str(out/'Vehicles_Civilian_Road_006.glb'),export_format='GLB',use_selection=True,export_apply=False,export_texcoords=True,export_normals=True,export_materials='EXPORT',export_yup=True,export_cameras=False)
(out/'manifest.json').write_text(json.dumps({'pack':'Vehicles Civilian Road 006','records':records,'blender':bpy.app.version_string,'scope':'Civilian vehicle visual exteriors only; no riders, real mechanics, engineering, transport or gameplay.'},indent=2)+'\n')
