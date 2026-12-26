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
(1,'Foot courier litter','paired weathered timber poles supporting sagged woven hide sling and lash wraps',2.16,.72),
(2,'Drag sledge','two rough timber runners with raised noses, cross slats and decorative rope loop',2.05,.88),
(3,'Log roller hauler','rough-hewn timber platform above three visible rounded log rollers and long lever-like beam',2.25,1.15),
(4,'Hand barrow','woven open basket tray on two long timber carrying handles, no wheels',1.82,.90),
(5,'Wheelbarrow','wooden tapering tray with one iron-rimmed spoked wheel and paired handles',1.70,.86),
(6,'Cargo handcart','open slatted timber cargo box and two large iron-rimmed spoked wheels',2.20,1.20),
(7,'Kick scooter','slender dark deck, tall neutral T-bar exterior and two small rubber-looking wheels',1.22,1.15),
(8,'Wooden balance bicycle','thick timber frame beam, wooden solid wheels and simple dark saddle',1.65,1.04),
(9,'High-wheel pedal cycle','large spoked front wheel, small rear wheel, tall slender curved frame and saddle',1.90,1.84),
(10,'Safety bicycle','equal dark wheels, slender diamond-shaped frame, saddle and neutral handlebar',1.86,1.14)]
# Visual wheel/roller centers only for exterior animation poses, not engineering dimensions.
MOVERS={
 2:[((-0.68,0,.25),.21,.88,'roller'),((0,0,.25),.21,.88,'roller'),((.68,0,.25),.21,.88,'roller')],
 4:[((.87,0,.26),.25,.10,'wood_spoke')],
 5:[((-.02,-.58,.40),.39,.105,'wood_spoke'),((-.02,.58,.40),.39,.105,'wood_spoke')],
 6:[((-.46,0,.15),.14,.080,'rubber_solid'),((.46,0,.15),.14,.080,'rubber_solid')],
 7:[((-.60,0,.32),.31,.105,'wood_solid'),((.60,0,.32),.31,.105,'wood_solid')],
 8:[((.43,0,.70),.69,.075,'metal_spoke'),((-.68,0,.25),.24,.06,'metal_spoke')],
 9:[((-.59,0,.34),.33,.066,'metal_spoke'),((.59,0,.34),.33,.066,'metal_spoke')]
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
   n=20 if near or master else 16
   if near or master:
    if wood:profile=[(-th/2,R*.82),(-th/2,R*.96),(-th*.32,R),(th*.32,R),(th/2,R*.96),(th/2,R*.82)]
    else:profile=[(-th*.45,R*.80),(-th*.5,R*.91),(-th*.30,R),(th*.30,R),(th*.5,R*.91),(th*.45,R*.80)]
    rows=[]
    for y,rr in profile:rows.append([c+V((rr*math.cos(j*TAU/n),y,rr*math.sin(j*TAU/n))) for j in range(n)])
    for k0,p in enumerate(rows):
     q=rows[(k0+1)%len(rows)]
     for j in range(n):
      k=(j+1)%n;m.face([p[j],p[k],q[k],q[j]],(14 if wood and k0 in (1,2,3) else 5 if wood else 4),smooth=True)
   else:
    for j in range(n):
     a=j*TAU/n;b=(j+1)*TAU/n;u=V((math.cos(a),0,math.sin(a)));v=V((math.cos(b),0,math.sin(b)))
     m.face([c+u*R,c+v*R,c+v*R*.82,c+u*R*.82],14 if wood else 4,smooth=True)
   count=8 if wood and (near or master) else 14 if near or master else 5
   for j in range(count):
    if dam and j==count//3:continue
    a=j*TAU/count;u=V((math.cos(a),0,math.sin(a)));v=V((-math.sin(a),0,math.cos(a)))
    ww=R*(.022 if wood else .010)
    m.face([c-v*ww,c+v*ww,c+u*R*.86+v*ww,c+u*R*.86-v*ww],5 if wood else 14)
  # Opaque center cap (appearance only, not an axle mechanism).
  tube([c+V((0,-th*.64,0)),c+V((0,th*.64,0))],[R*.13,R*.13],14 if not wood else 6,8 if near or master else 5)
 def pole(a,b,w=.05,t=5):beam(a,b,w,t)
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
  # Empty courier sling exterior; no riders or human forms.
  for y in (-.30,.30):tube([(-1.08,y,.20),(1.08,y,.20)],[.038,.038],6 if used else 5,9 if near or master else 5)
  n=12 if near or master else 7
  for j in range(n):
   if dam and j==n//2:continue
   x=-.74+1.48*j/n;xx=-.74+1.48*(j+1)/n
   for k in range(4):
    y=-.30+.60*k/4;yy=-.30+.60*(k+1)/4;z=.20-.13*(1-(y/.30)**2);zz=.20-.13*(1-(yy/.30)**2)
    m.face([(x,y,z),(xx,y,z),(xx,yy,zz),(x,yy,zz)],10 if used else 9)
  for sy in (-1,1):
   for x in (-.67,-.25,.25,.67):
    if dam and x==.25:continue
    loop([(x,sy*.30,.16),(x,sy*.34,.21),(x,sy*.30,.25),(x,sy*.26,.20)],6,.024)
  if maint:patch((.20,-.30,.22),.21,.09,10)
 elif i==1:
  for y in (-.33,.33):
   loop([(-.99,y,.08),(.55,y,.08),(.86,y,.12),(1.02,y,.27)],6 if used else 5,.075)
  n=8
  for j in range(n):
   x=-.78+1.55*j/(n-1)
   if dam and j==n//2:continue
   box((x,0,.19),(.14,.80,.065),5 if j%2 else 6)
  for y in (-.34,.34):
   loop([(.86,y,.14),(1.15,y*.5,.22),(1.30,0,.26)],6,.026)
  if maint:patch((.16,-.36,.20),.20,.08,10)
 elif i==2:
  box((0,0,.48),(1.91,.87,.13),6 if used else 5)
  for y in (-.39,.39):pole((-.97,y,.55),(.97,y,.55),.11,5)
  for x in (-.67,0,.67):
   if dam and x==0:continue
   box((x,0,.59),(.22,.90,.065),6)
  for y in (-.39,.39):pole((-.10,y,.60),(1.15,y*.85,.78),.064,6)
  if maint:patch((.34,-.44,.54),.21,.10,10)
 elif i==3:
  for sy in (-1,1):pole((-.93,sy*.30,.23),(.93,sy*.30,.23),.064,6 if used else 5)
  tray(.24,-.57,.58,.65,.31,10 if used else 9,True)
  for x in (-.50,.50):pole((x,-.31,.18),(x,.31,.18),.06,5)
  if near or master:
   for sy in (-1,1):
    for j in range(7):
     x=-.50+j*.166;pole((x,sy*.25,.26),(x,sy*.32,.53),.015,6)
  if maint:patch((.25,-.32,.39),.20,.12,10)
 elif i==4:
  tray(.32,-.39,.62,.66,.28,6 if used else 5)
  for y in (-.24,.24):pole((-.87,y,.33),(.87,y*.23,.26),.07,6)
  for sy in (-1,1):
   pole((-.33,sy*.23,.32),(-.43,sy*.25,.06),.055,5)
  if near or master:
   for y in (-.24,.24):pole((-.88,y,.33),(-.73,y,.33),.084,6)
  if maint:patch((.17,-.33,.43),.18,.11,10)
 elif i==5:
  box((0,0,.52),(1.31,.84,.09),5 if not used else 6)
  for sy in (-1,1):
   if near or master:
    for j,z in enumerate((.65,.79,.93)):
     if dam and j==1 and sy>0:continue
     box((0,sy*.45,z),(1.33,.075,.105),6 if j%2 else 5)
   else:
    h=.24 if dam and sy>0 else .39;zc=.60+h*.50
    box((0,sy*.45,zc),(1.33,.075,h),6 if used else 5)
    for z in (.73,.86):
     if z>.60+h:continue
     m.face([(-.65,sy*.489,z),(.65,sy*.489,z),(.65,sy*.489,z+.018),(-.65,sy*.489,z+.018)],6)
   for x in (-.61,.61):pole((x,sy*.45,.49),(x,sy*.45,1.00),.067,6)
  for x in (-.66,.66):
   if near or master:
    for z in (.65,.81,.94):box((x,0,z),(.073,.84,.105),5)
   else:
    box((x,0,.795),(.073,.84,.39),5)
    for z in (.73,.86):m.face([(x*1.060,-.41,z),(x*1.060,.41,z),(x*1.060,.41,z+.018),(x*1.060,-.41,z+.018)],6)
  for sy in (-1,1):pole((.67,sy*.36,.53),(1.10,sy*.24,.58),.067,6)
  if maint:patch((.21,-.49,.73),.18,.11,10)
 elif i==6:
  box((0,0,.24),(.78,.22,.085),12 if used else 14)
  box((0,0,.29),(.72,.18,.025),4)
  pole((.37,0,.24),(.45,0,.38),.055,14)
  pole((.45,0,.36),(.46,0,1.02),.052,8 if not used else 12)
  handlebar(.46,1.04,.40,14)
  pole((-.38,0,.24),(-.46,0,.15),.054,14)
  if near or master:box((-.35,0,.29),(.16,.20,.05),8)
  if maint:patch((.44,-.035,.55),.12,.14,10)
 elif i==7:
  # Early wooden beam bicycle without pedal mechanism.
  pole((-.52,0,.40),(.48,0,.65),.12,6 if used else 5)
  for sy in (-1,1):pole((.50,sy*.075,.68),(.60,sy*.063,.32),.065,5)
  for sy in (-1,1):pole((-.51,sy*.06,.42),(-.60,sy*.063,.32),.058,6)
  pole((-.23,0,.57),(-.23,0,.76),.055,14);seat((-.23,0,.79))
  pole((.48,0,.66),(.45,0,1.01),.055,5);handlebar(.45,1.03,.40,5)
  if maint:patch((.15,-.07,.58),.12,.10,10)
 elif i==8:
  # Large front wheel and tall curved frame silhouette, no functional drive.
  pole((.43,0,.70),(.34,0,1.40),.056,14 if not used else 12)
  loop([(.30,0,1.42),(.02,0,1.34),(-.30,0,.82),(-.68,0,.25)],14,.044)
  pole((.25,0,1.38),(.22,0,1.64),.049,14);seat((.18,0,1.66))
  pole((.33,0,1.39),(.34,0,1.55),.045,14);handlebar(.34,1.55,.43,14)
  if near or master:box((.43,-.09,.70),(.16,.045,.065),12)
  if maint:patch((-.13,-.045,1.13),.12,.10,10)
 elif i==9:
  # Iconic equal-wheel diamond exterior. No chain, brakes, gearing or moving rider.
  A=V((-.59,0,.34));B=V((-.18,0,.84));C=V((.03,0,.34));D=V((.42,0,.79));E=V((.59,0,.34))
  for a,b in ((A,B),(B,C),(A,C),(B,D),(D,C),(D,E)):pole(a,b,.046,12 if used else 8)
  pole(B,(-.20,0,.98),.041,14);seat((-.20,0,1.00))
  pole(D,(.40,0,1.06),.041,14);handlebar(.40,1.08,.42,14)
  if near or master:
   box((.03,0,.34),(.17,.12,.17),14);pole((.03,-.10,.34),(.14,-.10,.30),.035,14)
  if dam:patch((.22,-.035,.53),.14,.08,6)
  if maint:patch((-.20,-.035,.68),.12,.10,10)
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
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Vehicles_HumanPowered_001.blend'),compress=True)
for o in bpy.context.selected_objects:o.select_set(False)
for o in export:o.hide_set(False);o.hide_render=False;o.select_set(True)
bpy.context.view_layer.objects.active=export[0];bpy.ops.export_scene.gltf(filepath=str(out/'Vehicles_HumanPowered_001.glb'),export_format='GLB',use_selection=True,export_apply=False,export_texcoords=True,export_normals=True,export_materials='EXPORT',export_yup=True,export_cameras=False)
(out/'manifest.json').write_text(json.dumps({'pack':'Vehicles HumanPowered 001','records':records,'blender':bpy.app.version_string,'scope':'Civilian vehicle visual exteriors only; no riders, real mechanics, engineering, transport or gameplay.'},indent=2)+'\n')
