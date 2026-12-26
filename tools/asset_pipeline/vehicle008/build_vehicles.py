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
(75,'Animal-drawn ard plow','simple long angular ancient timber implement, blunt broad dark share-like exterior',2.7,1.3),
(76,'Horse-drawn reaper','wide low timber platform and broad inert metal-like bar, old-style open wheel silhouette',3.4,1.52),
(77,'Steam traction plow engine','large dark cylindrical exterior, enclosed rear cab and broad iron wheel silhouette',5.6,3.16),
(78,'Small utility tractor','compact civilian open operator silhouette, short rounded hood and modest back wheels',3.2,2.1),
(79,'Row-crop tractor','tall rear wheel silhouette, narrow high hood and slim front wheels',4.0,2.6),
(80,'Heavy field tractor','wide high enclosed operator shell, oversized paired wheels and broad front/rear housings',6.0,3.5),
(81,'Combine harvester','wide rectangular front header cover and tall closed grain-bin-like rear silhouette',6.8,3.8),
(82,'Forage harvester','tall closed body, slender raised capped spout-like art and broad low pickup cover',6.0,4.3),
(83,'Rice transplanter','light small narrow wheel silhouette, sloped raised green seedling-like tray graphics',3.0,1.8),
(84,'Seed drill','wide low hopper exterior, blunt repeated lower tab shapes and two visible wheels',3.2,1.8)]
MOVERS={
1:[((-.73,y,.56),.55,.12,'wood_compact') for y in (-.78,.78)],
2:[((x,y,z),z-.025,.21 if x<0 else .15,'wood_compact') for x,z in ((-1.42,.85),(1.60,.53)) for y in (-.93,.93)],
3:[((x,y,z),z-.02,.26 if x<0 else .19,'rubber_solid') for x,z in ((-.92,.58),(.98,.34)) for y in (-.70,.70)],
4:[((x,y,z),z-.02,.29 if x<0 else .14,'rubber_solid') for x,z in ((-1.22,.85),(1.27,.42)) for y in (-.80,.80)],
5:[((x,y,.83),.80,.53,'rubber_solid') for x in (-1.68,1.62) for y in (-1.14,1.14)],
6:[((x,y,z),z-.02,.34 if x>0 else .22,'rubber_solid') for x,z in ((-1.70,.49),(1.11,.76)) for y in (-1.13,1.13)],
7:[((x,y,z),z-.02,.32 if x>0 else .21,'rubber_solid') for x,z in ((-1.62,.51),(1.01,.72)) for y in (-1.04,1.04)],
8:[((x,y,.38),.36,.13,'wood_compact') for x in (-.86,.71) for y in (-.55,.55)],
9:[((-.41,y,.43),.41,.15,'rubber_solid') for y in (-1.26,1.26)]}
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
    for j in range(n):k=(j+1)%n;m.face([p[j],p[k],q[k],q[j]],3 if near and k0==1 and j%2==0 else 4,smooth=True)
   m.face(list(reversed(rows[0])),4);m.face(rows[-1],4)
   for sy in (-1,1):
    p=c+V((0,sy*(th*.5+.008),0));m.face([p+V((R*.60*math.cos(j*TAU/n),0,R*.60*math.sin(j*TAU/n))) for j in range(n)],15)
   # Small painted cap detail only; no mechanisms.
   if near or master:
    for sy in (-1,1):
     p=c+V((0,sy*(th*.5+.013),0));m.face([p+V((R*.16*math.cos(j*TAU/6),0,R*.16*math.sin(j*TAU/6))) for j in range(6)],14)
   return
  else:
   n=(12 if typ in ('wood_compact','metal_compact') else 20) if near or master else (6 if i==2 else 8 if i in (0,1,4,5,6,7,8,9) else 10)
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
      k=(j+1)%n;m.face([p[j],p[k],q[k],q[j]],(14 if wood and k0==1 else 14 if wood and i in (2,8) else 5 if wood else 4),smooth=True)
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
  lat((x,0,z),[(0,r),(h*.85,r),(h,r*.96)],t,s=10 if near or master else (5 if i in (2,8) else 6))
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
  c=V(c);n=(12 if i==2 else 14) if near or master else (6 if i==2 else 8)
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
  if i in (2,5,6,7) and not near and not master:sections=[sections[0],sections[1],sections[3]]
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
 def hood(x0,x1,w,z,h,t=8):
  sec=[(x0,w*.89,z,z+h*.86),(x0+.15,w,z,z+h),(x1-.19,w,z,z+h*.91),(x1,w*.77,z+.06,z+h*.78)]
  if i==5 and not near and not master:sec=[sec[0],sec[1],sec[3]]
  body(sec,t,top=t,lower=14,smooth=True)
  # Painted decorative front grille strip, not a functional mechanism.
  x=x1+.011;quad([(x,-w*.30,z+h*.23),(x,w*.30,z+h*.23),(x,w*.30,z+h*.65),(x,-w*.30,z+h*.65)],14)
  if near or master:lamps(x+.003,w*.30,z+h*.75,size=.14)
 def chair(x,z):
  box((x,0,z),(.43,.45,.10),4)
  quad([(x-.24,-.22,z),(x-.24,.22,z),(x-.37,.22,z+.43),(x-.37,-.22,z+.43)],7)
 def shade(x,z,w=1.25,L=.99,t=6):
  for sy in (-1,1):pole((x-.33,sy*w*.37,z-.67),(x-.33,sy*w*.37,z),.064,14)
  box((x,0,z),(L,w,.10),t)
 def header(x,w,z,h,t):
  # Closed broad exterior cover only, no cutter teeth, blades, moving parts or mechanism.
  sec=[(x-.41,w*.90,z,z+h*.87),(x,w,z,z+h),(x+.34,w*.91,z+.03,z+h*.84)]
  if i==7 and not near and not master:sec=[sec[0],sec[2]]
  body(sec,t,top=t,lower=14,smooth=True)
  if near or master:
   for sy in (-1,1):box((x,sy*w*.45,z+h*.43),(.45,.10,.45*h),14)
  if maint:doorlabel(x-.05,-w*.46,z+.13,.30,.12,10)
 if i==0:
  # Inert wooden agricultural implement, no real assembly/functional design.
  tube([(-1.15,0,.90),(-.48,0,.76),(.31,0,.84),(1.37,0,.97)],[.09,.075,.065,.045],6 if used else 5,7 if near or master else 5)
  pole((-.46,0,.77),(-.84,-.03,.18),.15,6)
  pole((-.43,0,.81),(-.90,0,.18),.085,5)
  # Broad blunt dark share-shaped cover, intentionally not a cutting geometry.
  m.face([(-1.09,-.14,.14),(-.47,-.14,.14),(-.33,0,.30),(-.47,.14,.14),(-1.09,.14,.14)],14)
  if not dam:loop([(-.70,-.03,.61),(-1.00,-.02,1.18),(-1.03,0,1.30)],5,.044)
  if maint:box((-.68,0,.53),(.12,.17,.14),10)
 elif i==1:
  box((-.30,0,.68),(1.65,1.65,.14),6 if used else 5)
  chair((-.51),.91)
  # Low wide closed bar and exposed decorative plank edges only.
  header(1.06,2.08,.20,.26,14)
  for sy in (-1,1):
   pole((.23,sy*.53,.70),(1.07,sy*.53,.45),.063,6)
  for x in (-.92,.34):
   box((x,0,.87),(.13,1.57,.10),5)
  if dam:box((-.31,-.84,.78),(.33,.06,.18),12)
  if maint:doorlabel(-.43,-.84,.79,.33,.13,10)
 elif i==2:
  under(-2.50,2.53,1.83,.85)
  # Distinct large cylindrical steam-era casing and enclosed rear weather cab.
  # No boiler, cable, heating, drive components or engineering.
  capsule((.62,0,1.74),3.54,.59,.61,12 if used else 4,ends=.48)
  cab(-2.37,-.98,1.59,.92,1.78,8 if not used else 12)
  stack(1.67,2.12,.93,.18,14)
  box((-.14,0,2.20),(.55,.62,.11),14)
  if dam:box((-.6,-.62,1.74),(.31,.07,.23),12)
  if maint:doorlabel(.31,-.61,1.58,.38,.16,10)
 elif i==3:
  under(-1.40,1.42,1.27,.48)
  hood(-.04,1.40,.84,.52,.71,8 if not used else 12)
  chair(-.62,.83)
  pole((-.34,0,.67),(-.16,0,1.29),.051,14);handlebar(-.16,1.31,.35,14)
  shade(-.62,2.05,1.22,.95,11 if not used else 12)
  if dam:doorlabel(.36,-.42,.74,.28,.14,4)
  if maint:doorlabel(.39,-.43,.73,.25,.14,10)
 elif i==4:
  under(-1.79,1.76,1.41,.61)
  hood(-.18,1.77,.69,.66,.96,0 if not used else 12)
  chair(-.80,1.08)
  pole((-.41,0,.79),(-.23,0,1.60),.055,14);handlebar(-.23,1.63,.32,14)
  shade(-.84,2.51,1.30,1.04,6)
  for sy in (-1,1):
   # Broad visual rear wheel arch color panels, no mechanism.
   quad([(-1.77,sy*.58,1.23),(-.55,sy*.58,1.23),(-.55,sy*.58,1.47),(-1.77,sy*.58,1.47)],0)
  if dam:doorlabel(.79,-.35,1.22,.34,.19,4)
  if maint:doorlabel(.62,-.36,1.02,.32,.18,10)
 elif i==5:
  under(-2.89,2.89,2.16,.89)
  hood(.54,2.78,1.46,.94,1.28,8 if not used else 12)
  cab(-.74,.52,1.52,1.00,2.08,11 if not used else 12)
  hood(-2.77,-.75,1.71,.94,1.12,8 if not used else 12)
  if near or master:box((-.03,0,3.12),(1.55,1.55,.13),14)
  if dam:doorlabel(1.36,-.73,1.27,.38,.24,4)
  if maint:doorlabel(-1.43,-.86,1.30,.40,.23,10)
 elif i==6:
  under(-3.20,2.50,2.11,.73)
  # Tall sealed bin-like exterior and wheelhouse, no crop processing internals.
  body([(-2.83,2.10,.93,2.88),(-2.42,2.30,.89,3.20),(.17,2.30,.89,3.19),(.55,2.12,.93,2.85)],8 if not used else 12,top=11,lower=14,smooth=True)
  cab(.57,2.29,1.82,1.05,2.15,11 if not used else 12)
  header(2.95,4.12,.22,.62,0 if not used else 12)
  # Continuous opaque artwork surface between front cover and body; no attachment
  # mechanism or engineering detail.
  if near or master:box((2.42,0,.66),(.74,1.65,.44),14)
  else:
   for sy in (-1,1):quad([(2.04,sy*.80,.82),(2.81,sy*.80,.50),(2.81,sy*.80,.76),(2.04,sy*.80,1.03)],14)
  paintline(-2.31,.02,2.29,1.31,.12,11)
  if dam:doorlabel(-1.25,-1.16,1.64,.58,.29,4)
  if maint:doorlabel(-1.04,-1.16,1.20,.48,.24,10)
 elif i==7:
  under(-2.76,2.35,1.97,.74)
  sec=[(-2.66,1.94,.91,2.78),(-2.30,2.13,.91,3.00),(.25,2.13,.91,3.14),(.54,1.97,.91,2.88)]
  if not near and not master:sec=[sec[0],sec[1],sec[3]]
  body(sec,11 if not used else 12,top=8,lower=14,smooth=True)
  cab(.45,2.09,1.65,1.01,2.02,11 if not used else 12)
  header(2.54,3.15,.28,.48,8 if not used else 12)
  if near or master:box((2.16,0,.68),(.70,1.39,.35),14)
  else:
   for sy in (-1,1):quad([(1.84,sy*.68,.82),(2.54,sy*.68,.48),(2.54,sy*.68,.73),(1.84,sy*.68,1.02)],14)
  # Sealed decorative raised hooked silhouette; no actual transfer or discharge system.
  tube([(-.36,0,2.97),(-.41,0,3.66),(-.72,0,4.01),(-1.76,0,3.84)], [.15,.14,.14,.15],8 if not used else 12,7 if near or master else 4)
  if dam:doorlabel(-1.01,-1.08,1.55,.38,.22,4)
  if maint:doorlabel(-1.02,-1.08,1.20,.38,.22,10)
 elif i==8:
  under(-1.36,1.41,1.06,.42)
  hood(.20,1.35,.67,.45,.62,11 if not used else 12)
  chair(-.18,.73)
  pole((.12,0,.49),(.21,0,1.26),.04,14);handlebar(.21,1.29,.37,14)
  # Two broad sloped opaque green tray shapes, seedling graphics as art only.
  for sy in (-1,1):
   n=4 if near or master else 2
   for j in range(n):
    a=-1.29+1.22*j/n;b=-1.29+1.22*(j+1)/n
    za=.77+.38*(a+1.29)/1.22;zb=.77+.38*(b+1.29)/1.22
    quad([(a,sy*.12,za),(b,sy*.12,zb),(b,sy*.79,zb),(a,sy*.79,za)],6 if not used else 12)
    if near or master:
     for y in (.27,.52,.72):
      x=(a+b)*.5;z=(za+zb)*.5
      quad([(x-.025,sy*y,z),(x+.025,sy*y,z),(x+.025,sy*y,z+.18),(x-.025,sy*y,z+.15)],8)
  if dam:box((-.71,-.52,.90),(.26,.18,.07),6)
  if maint:doorlabel(-.53,-.80,.72,.25,.11,10)
 elif i==9:
  under(-1.54,1.48,2.04,.54)
  body([(-1.24,2.29,.59,1.26),(-.97,2.55,.59,1.71),(.77,2.55,.59,1.71),(1.06,2.20,.59,1.30)],0 if not used else 12,top=11,lower=14,smooth=True)
  # Repeated broad blunt exterior plate tabs; no functional sowing arrangement.
  count=7 if near or master else 4
  for j in range(count):
   y=-1.01+2.02*j/(count-1)
   if dam and j==0:continue
   quad([(1.12,y-.065,.59),(1.12,y+.065,.59),(.91,y+.065,.23),(.82,y-.065,.23)],14)
  for sy in (-1,1):pole((1.08,sy*.52,.61),(1.52,sy*.39,.62),.075,6)
  if maint:doorlabel(-.25,-1.29,1.04,.40,.19,10)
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
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Vehicles_Civilian_Farm_008.blend'),compress=True)
for o in bpy.context.selected_objects:o.select_set(False)
for o in export:o.hide_set(False);o.hide_render=False;o.select_set(True)
bpy.context.view_layer.objects.active=export[0];bpy.ops.export_scene.gltf(filepath=str(out/'Vehicles_Civilian_Farm_008.glb'),export_format='GLB',use_selection=True,export_apply=False,export_texcoords=True,export_normals=True,export_materials='EXPORT',export_yup=True,export_cameras=False)
(out/'manifest.json').write_text(json.dumps({'pack':'Vehicles Civilian Farm 008','records':records,'blender':bpy.app.version_string,'scope':'Civilian vehicle visual exteriors only; no riders, real mechanics, engineering, transport or gameplay.'},indent=2)+'\n')
