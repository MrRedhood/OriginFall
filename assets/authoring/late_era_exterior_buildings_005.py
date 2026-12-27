import bpy, math, random, json, os, sys
from mathutils import Vector
from math import sin,cos,pi
OUT=os.path.dirname(os.path.abspath(__file__))
bpy.ops.object.select_all(action='SELECT'); bpy.ops.object.delete(use_global=False)
# Colors authored in linear space, shared baked vertex color material; no runtime texture cost.
PAL={'sand':(.56,.42,.27),'cream':(.76,.70,.51),'red':(.43,.17,.11),'brick':(.46,.22,.15),'clay':(.5,.25,.10),'dark':(.08,.062,.04),'wood':(.27,.135,.055),'black':(.06,.075,.065),'glass':(.047,.15,.18),'steel':(.28,.32,.30),'silver':(.52,.54,.49),'green':(.14,.27,.10),'leaf':(.28,.46,.10),'gold':(.69,.40,.09),'white':(.82,.81,.70),'teal':(.08,.31,.28),'blue':(.08,.17,.24),'orange':(.65,.28,.09),'earth':(.24,.15,.10),'fruit':(.53,.075,.04),'purple':(.29,.09,.24),'yellow':(.75,.57,.10)}
class Mesh:
 def __init__(self,seed,level):
  self.v=[];self.f=[];self.c=[];self.r=random.Random(seed);self.l=level
 def poly(self,verts,fac,col):
  b=len(self.v);self.v.extend(verts)
  for f in fac:
   self.f.append(tuple(b+i for i in f)); c=PAL.get(col,col);d=self.r.uniform(.94,1.06) if self.l<=1 else 1;self.c.append(tuple(min(1,max(0,i*d)) for i in c)+(1,))
 def box(self,x,y,z,w,d,h,c,angle=0):
  if min(w,d,h)<=0: return
  verts=[]
  for dz in (0,h):
   for dx,dy in ((-w/2,-d/2),(w/2,-d/2),(w/2,d/2),(-w/2,d/2)):
    verts.append((x+dx*cos(angle)-dy*sin(angle),y+dx*sin(angle)+dy*cos(angle),z+dz))
  self.poly(verts,[(3,2,1,0),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)],c)
 def cyl(self,x,y,z,r,h,c,r2=None,segments=None):
  n=segments or (12 if self.l==0 else 8 if self.l==1 else 6 if self.l==2 else 4);rr=r if r2 is None else r2
  v=[(x+rad*cos(i*2*pi/n),y+rad*sin(i*2*pi/n),z+height) for rad,height in ((r,0),(rr,h)) for i in range(n)]
  fs=[tuple(range(n-1,-1,-1)),tuple(range(n,2*n))]+[(i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n)]
  self.poly(v,fs,c)
 def gable(self,x,y,z,w,d,h,c):
  v=[(x-w/2,y-d/2,z),(x+w/2,y-d/2,z),(x,y-d/2,z+h),(x-w/2,y+d/2,z),(x+w/2,y+d/2,z),(x,y+d/2,z+h)]
  self.poly(v,[(0,1,2),(5,4,3),(0,3,4,1),(0,2,5,3),(2,1,4,5)],c)
 def hip(self,x,y,z,w,d,h,c):
  v=[(x-w/2,y-d/2,z),(x+w/2,y-d/2,z),(x+w/2,y+d/2,z),(x-w/2,y+d/2,z),(x-w*.24,y,z+h),(x+w*.24,y,z+h)]
  self.poly(v,[(3,2,1,0),(0,1,5,4),(1,2,5),(2,3,4,5),(3,0,4)],c)
 def ramp(self,x,y,z,w,d,h,c):
  v=[(x-w/2,y-d/2,z),(x+w/2,y-d/2,z),(x+w/2,y+d/2,z),(x-w/2,y+d/2,z),(x-w/2,y+d/2,z+h),(x+w/2,y+d/2,z+h)]
  self.poly(v,[(0,3,2,1),(0,1,5,4),(4,5,2,3),(0,4,3),(1,2,5)],c)
 def window(self,x,y,z,w,h,fr='wood',div=True):
  self.box(x,y,z,w+.1,.12,h+.1,fr);self.box(x,y-.08,z+.05,w,.06,h,'glass')
  if self.l<=2 and div:self.box(x,y-.12,z,.06,.045,h+.1,fr);self.box(x,y-.12,z+h*.5,w,.045,.06,fr)
 def mark(self,x,y,z,kind,scale=1):
  # Icon, not lettering. Deliberately real visible silhouette rather than skin swap.
  if kind=='thali':
   self.cyl(x,y,z,.20*scale,.06,'gold');self.box(x,y-.13,z+.03,.55*scale,.08,.25*scale,'gold')
  elif kind in ('tiffin','chai','dairy'):
   self.box(x,y,z,.27*scale,.07,.29*scale,'white');self.box(x+.18*scale,y,z+.09,.1*scale,.07,.14*scale,'white')
  elif kind=='samosa': self.gable(x,y,z,.55*scale,.10,.38*scale,'gold')
  elif kind=='sugarcane':
   for k in range(3):self.box(x+(k-1)*.13*scale,y,z,.075*scale,.08,.38*scale,'leaf',0)
  elif kind in ('grain','spice','greengrocer'):
   for k in range(3):self.box(x+(k-1)*.17*scale,y,z+(.04 if k==1 else 0),.13*scale,.08,.26*scale,'gold' if kind!='greengrocer' else 'green')
  elif kind=='icecream':self.gable(x,y,z,.27*scale,.07,-0.0+0.22*scale,'gold');self.box(x,y,z+.22*scale,.36*scale,.09,.13*scale,'purple')
  else:
   self.box(x,y,z,.52*scale,.09,.18*scale,'gold')
 def object(self,name,mat):
  me=bpy.data.meshes.new(name+'_mesh');me.from_pydata(self.v,[],self.f);me.update();a=me.color_attributes.new(name='FacadeTint',type='BYTE_COLOR',domain='CORNER')
  for p,c in zip(me.polygons,self.c):
   for i in p.loop_indices:a.data[i].color=c
  me.color_attributes.active_color=a
  # World-space triplanar face projection for shared seamless micro-surface atlas.
  uv=me.uv_layers.new(name='SurfaceTile')
  for p in me.polygons:
   ax=max(range(3),key=lambda k:abs(p.normal[k]));dims=[k for k in range(3) if k!=ax]
   for li in p.loop_indices:
    q=me.vertices[me.loops[li].vertex_index].co;uv.data[li].uv=(q[dims[0]]*.38,q[dims[1]]*.38)
  ob=bpy.data.objects.new(name,me);bpy.context.collection.objects.link(ob);ob.data.materials.append(mat)
  return ob
def beam(self,x1,y1,z1,x2,y2,z2,width,col):
 # Horizontal cross-section or sloping rectangular member.
 vx=x2-x1;vy=y2-y1;vz=z2-z1;length=(vx*vx+vy*vy+vz*vz)**.5
 if length<.001:return
 a=Vector((vx,vy,vz)).normalized();b=a.cross(Vector((0,0,1)))
 if b.length<.001:b=a.cross(Vector((0,1,0)))
 b.normalize();c=a.cross(b);verts=[]
 for t in (0,length):
  for u,v in ((-1,-1),(1,-1),(1,1),(-1,1)):
   q=Vector((x1,y1,z1))+a*t+(b*u+c*v)*width/2;verts.append(tuple(q))
 self.poly(verts,[(3,2,1,0),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)],col)
def vent(self,x,y,z,w,d,h,col='steel'):
 self.box(x,y,z,w,d,h,col)
 if self.l<=1:
  for i in range(4):self.box(x,y-d/2-.015,z+.1+i*(h-.1)/4,w*.8,.05,.032,'dark')
def tank(self,x,y,z,r,h,col='silver',cap='steel'):
 self.cyl(x,y,z,r,h,col);self.cyl(x,y,z+h,r,.35,cap,r2=r*.6)
 if self.l<=1:self.cyl(x,y,z+h+.35,r*.24,.32,cap)
def loading(self,x,y,z,w,h,col='steel'):
 self.box(x,y,z,w,.13,h,'dark');self.box(x,y-.11,z+.03,w*.92,.09,h*.88,col)
 if self.l<=1:
  for k in range(4):self.box(x,y-.18,z+.12+k*h*.18,w*.89,.06,.075,'dark')
def crate(self,x,y,z,w,d,h,col='wood'):
 self.box(x,y,z,w,d,h,col)
 if self.l<=1:
  for a in (-1,1):self.box(x+a*w*.42,y,z+.03,.10,d+.025,h*.95,'dark')

specs=[('Climate adaptation planning institute', 'adaptation', 24, 17, 7, 'concrete', 'sage'), ('Air quality monitoring station', 'airquality', 12, 10, 5, 'whitewash', 'teal'), ('Interplanetary transit terminal', 'spacepassenger', 25, 20, 9, 'navy', 'silver'), ('Advanced biomedical research hospital', 'biomed', 27, 22, 12, 'whitewash', 'lightglass'), ('Planetary impact monitoring center', 'impact', 23, 19, 9, 'coolgray', 'orange'), ('Arid climate research lodge', 'aridlodge', 17, 15, 5, 'sand', 'teal'), ('Public housing maintenance yard', 'housingyard', 19, 16, 5, 'warmgray', 'yellow'), ('Closed-loop biosphere laboratory', 'biosphere', 24, 20, 10, 'creamgray', 'sage')]
ASSET_IDS=[3796, 3831, 3946, 6756, 3896, 6116, 3761, 3971]
"""Original civilian architecture exterior silhouettes; no real engineering details."""
Mesh.loading=loading; Mesh.vent=vent; Mesh.crate=crate; Mesh.beam=beam
PAL.update({'warmgray':(.36,.35,.31),'concrete':(.43,.43,.39),'whitewash':(.77,.76,.72),'copper':(.43,.22,.12),'lightglass':(.055,.20,.25),'coolgray':(.34,.40,.43),'asphalt':(.11,.12,.115),'sage':(.20,.27,.20),'creamgray':(.61,.61,.51),'navy':(.045,.09,.15),'linen':(.65,.58,.43),'stone':(.46,.41,.36),'road':(.19,.19,.17),'seaglass':(.06,.26,.27)})
def chamfer(self,x,y,z,w,d,h,c,cut=.14):
 a=w/2;b=d/2;q=min(w,d)*cut;ring=[(-a+q,-b),(a-q,-b),(a,-b+q),(a,b-q),(a-q,b),(-a+q,b),(-a,b-q),(-a,-b+q)]
 v=[(x+u,y+v,z+zz) for zz in (0,h) for u,v in ring];f=[tuple(range(7,-1,-1)),tuple(range(8,16))]+[(i,(i+1)%8,(i+1)%8+8,i+8) for i in range(8)];self.poly(v,f,c)
def ellipse(self,x,y,z,rx,ry,h,c,segments=None):
 n=segments or (24 if self.l<=1 else 16 if self.l==2 else 10)
 v=[(x+rx*cos(2*pi*i/n),y+ry*sin(2*pi*i/n),z+z0) for z0 in (0,h) for i in range(n)]
 f=[tuple(range(n-1,-1,-1)),tuple(range(n,2*n))]+[(j,(j+1)%n,(j+1)%n+n,j+n) for j in range(n)];self.poly(v,f,c)
def dome(self,x,y,z,rx,ry,h,c,band='glass'):
 # Solid inert roof form, visible shell only. No transparency or room interior.
 n=20 if self.l<=1 else 12 if self.l==2 else 8;rings=5 if self.l<=1 else 3 if self.l==2 else 2
 v=[];fac=[];colors=[]
 for j in range(rings):
  t=(pi/2)*(j/rings);r=cos(t);zz=h*sin(t)
  v.extend([(x+rx*r*cos(2*pi*i/n),y+ry*r*sin(2*pi*i/n),z+zz) for i in range(n)])
 v.append((x,y,z+h));top=len(v)-1
 fac.append(tuple(range(n-1,-1,-1))); colors.append(c)
 for j in range(rings-1):
  for i in range(n):
   fac.append((j*n+i,j*n+(i+1)%n,(j+1)*n+(i+1)%n,(j+1)*n+i)); colors.append(c if i%5==0 or j==0 else band)
 for i in range(n):fac.append(((rings-1)*n+i,(rings-1)*n+(i+1)%n,top));colors.append(band if i%5 else c)
 # Per-face material tint using compact shared vertex buffer for whole primitive.
 base=len(self.v);self.v.extend(v)
 for f,k in zip(fac,colors):
  self.f.append(tuple(base+i for i in f)); rgb=PAL.get(k,k);self.c.append(tuple(rgb)+(1,))
def vault(self,x,y,z,w,d,h,c):
 n=12 if self.l<=1 else 8 if self.l==2 else 5
 a=[(-w/2,0)]+[(w/2*cos(pi-j*pi/n),h*sin(pi-j*pi/n)) for j in range(1,n)]+[(w/2,0)]
 v=[(x+u,y+yy,z+v) for yy in (-d/2,d/2) for u,v in a];k=len(a);f=[tuple(range(k-1,-1,-1)),tuple(range(k,2*k))]+[(j,(j+1)%k,(j+1)%k+k,j+k) for j in range(k)];self.poly(v,f,c)
Mesh.chamfer=chamfer;Mesh.ellipse=ellipse;Mesh.dome=dome;Mesh.vault=vault

def civic(self,s):
 name,k,w,d,h,wall,trim=s;z=.18;near=self.l<=1;mid=self.l<=2;master=self.l==0
 self.box(0,0,0,w,d,z,'concrete' if k!='aridlodge' else 'sand')
 def block(x,y,ww,dd,hh,c=wall,roof=trim,ch=False,pz=z):
  if ch:self.chamfer(x,y,pz,ww,dd,hh,c);self.chamfer(x,y,pz+hh,ww+.16,dd+.16,.13,roof)
  else:self.box(x,y,pz,ww,dd,hh,c);self.box(x,y,pz+hh,ww+.18,dd+.18,.14,roof)
  # narrow base plinth, independent from the actual facade no interior.
  if mid and not ch:
   tone=PAL.get(c,c); shade=tuple(v*.67 for v in tone)
   for side in (-1,1):self.box(x+side*ww*.5005,y,pz+.025,.035,dd*.95,.09,shade)
 def strip(x,y,zz,ww,hh,n=5,c='glass',frame='steel'):
  self.box(x,y,zz,ww+.07,.075,hh+.07,frame);self.box(x,y-.05,zz+.035,ww,.045,hh,c)
  if mid:
   for j in range(1,n if near else max(2,n//2)):
    num=n if near else max(2,n//2)
    self.box(x+ww*(j/num-.5),y-.077,zz,.035,.045,hh+.04,frame)
 def side_strip(x,y,zz,dd,hh,n=4,c='glass'):
  self.box(x,y,zz,.08,dd+.075,hh+.075,'steel');self.box(x-.055,y,zz+.035,.06,dd,hh,c)
  if near:
   for j in range(1,n):self.box(x-.09,y+dd*(j/n-.5),zz,.06,.035,hh+.04,'steel')
 def entry(x,y,zz,ww,hh,c='glass'):
  self.box(x,y,zz,ww+.15,.09,hh+.12,'dark');self.box(x,y-.065,zz+.035,ww,.06,hh,c)
  if mid:self.box(x,y-.106,zz+.035,.05,.035,hh,'silver')
 def rows(x,y,ww,hh,n,levels,pz=z,c='glass'):
  # Whole exterior windows in facade elevations, no interiors.
  if mid:
   for l in range(levels if near else max(1,levels-1)):
    for j in range(n if near else max(2,n//2)):
     nn=n if near else max(2,n//2)
     self.window(x+ww*((j+.5)/nn-.5),y,pz+hh*(l+.22)/levels,ww/nn*.63,hh/levels*.48,'steel',div=False)
  else:strip(x,y,pz+hh*.27,ww*.89,hh*.44,1,c)
 def pave(x,y,ww,dd,c='warmgray'):
  self.box(x,y,z+.005,ww,dd,.035,c)
 def canopy(x,y,ww,dd,baseh,col=trim,n=3):
  self.box(x,y,z+baseh,ww,dd,.14,col)
  if mid:
   for j in range(n if near else 2):
    nn=n if near else 2; xx=x+ww*.86*(j/max(1,nn-1)-.5)
    self.box(xx,y-dd*.43,z,.12,.12,baseh,col)
 def tree(x,y,scale):
  if not mid:return
  self.cyl(x,y,z,.075*scale,scale*.48,'wood',segments=6)
  self.cyl(x,y,z+scale*.36,scale*.29,scale*.50,'green',r2=scale*.12,segments=8 if near else 6)
 def path(x,y,ww,dd):pave(x,y,ww,dd,'stone')
 def posts(x,y,ww,n=4):
  if not near:return
  for j in range(n):self.cyl(x+ww*(j/max(1,n-1)-.5),y,z,.075,.42,'steel',segments=6)
 def fins(x,y,zz,ww,hh,n,col='steel'):
  if mid:
   nn=n if near else max(2,n//2)
   for j in range(nn):self.box(x+ww*(j/max(1,nn-1)-.5),y,zz,.07,.22,hh,col)
 def signage(x,y,zz,ww,hh,col=trim):
  self.box(x,y,zz,ww,.09,hh,col)
  if near:self.box(x,y-.06,zz+hh*.25,ww*.6,.045,hh*.5,'whitewash')
 def roof_light(x,y,zz,ww,dd,col='glass'):
  self.box(x,y,zz,ww,dd,.09,'silver');self.box(x,y,zz+.065,ww*.92,dd*.91,.06,col)
 if k=='dispatch':
  block(-w*.08,d*.06,w*.70,d*.61,h*.72,'warmgray','steel',True)
  block(w*.30,d*.13,w*.25,d*.43,h*.94,'coolgray','orange',True)
  strip(-w*.10,-d*.25,z+h*.41,w*.58,h*.16,6,'lightglass')
  rows(w*.30,-d*.087,w*.15,h*.77,3,3)
  canopy(-w*.13,-d*.32,w*.37,d*.15,h*.35,'orange')
  entry(-w*.13,-d*.248,z,w*.18,h*.27)
  signage(-w*.13,-d*.252,z+h*.57,w*.18,h*.12,'orange')
  roof_light(-w*.07,d*.08,z+h*.72+.14,w*.35,d*.24)
  path(-w*.11,-d*.41,w*.52,d*.14);posts(-w*.1,-d*.45,w*.62,5)
  for x in [-w*.42,w*.43]:tree(x,-d*.36,h*.48)
 elif k=='maternity':
  block(-w*.19,d*.08,w*.47,d*.54,h*.58,'creamgray','sage')
  block(w*.25,d*.12,w*.35,d*.47,h*.66,'whitewash','sage',True)
  block(-w*.02,d*.30,w*.72,d*.23,h*.44,'whitewash','sage')
  block(-w*.11,-d*.18,w*.23,d*.22,h*.37,'whitewash','sage',True)
  rows(-w*.19,-d*.19,w*.43,h*.58,6,2);rows(w*.25,-d*.115,w*.27,h*.65,4,3)
  strip(-w*.105,-d*.292,z+h*.15,w*.14,h*.13,2,'lightglass')
  canopy(-w*.10,-d*.35,w*.31,d*.14,h*.26,'sage')
  entry(-w*.11,-d*.292,z,w*.10,h*.20)
  pave(-w*.04,-d*.41,w*.73,d*.13,'sage')
  for x in [-w*.40,w*.40]: tree(x,-d*.37,h*.32)
  if near:
   self.box(-w*.25,-d*.41,z+.045,w*.12,.24,.20,'wood'); self.box(w*.18,-d*.41,z+.045,w*.12,.24,.20,'wood')
 elif k=='bus':
  block(0,d*.24,w*.82,d*.31,h*.63,'creamgray','red',True)
  strip(0,d*.084,z+h*.20,w*.70,h*.28,8,'lightglass')
  entry(0,d*.082,z,w*.14,h*.20)
  # Five/three stepped roof canopies; no vehicles or driving system.
  for j in range(5 if near else 3):
   nn=5 if near else 3;x=w*.78*(j/max(1,nn-1)-.5)
   self.box(x,-d*.125,z+h*.40,w*.78/nn+.16,d*.34,.16,'silver')
   self.box(x,-d*.125,z+h*.56,w*.70/nn,d*.34,.065,'red')
   if mid:
    self.beam(x,-d*.28,z,x,-d*.10,z+h*.40,.15,'steel')
    self.beam(x,d*.04,z,x,-d*.10,z+h*.40,.15,'steel')
    self.box(x,-d*.285,z+.047,w*.60/nn,d*.08,.05,'warmgray')
  pave(0,-d*.35,w*.88,d*.22,'asphalt')
  if near:
   for j in range(6):self.box(w*.77*(j/5-.5),-d*.35,z+.047,.065,d*.18,.018,'whitewash')
  signage(-w*.25,d*.082,z+h*.51,w*.21,h*.08,'red')
  posts(0,-d*.46,w*.76,6)
 elif k=='ferry':
  # Bank-side passenger shelter plus inert narrow pier silhouette.
  self.box(0,-d*.12,z,w*.79,d*.73,.15,'wood')
  block(-w*.13,d*.17,w*.51,d*.35,h*.53,'creamgray','teal',True,pz=z+.15)
  strip(-w*.13,-d*.006,z+.15+h*.18,w*.42,h*.22,5,'seaglass')
  entry(-w*.13,-d*.008,z+.15,w*.13,h*.23)
  self.box(w*.26,-d*.14,z+.15,w*.22,d*.56,.12,'wood')
  canopy(w*.24,-d*.09,w*.27,d*.42,h*.43,'teal')
  if mid:
   for yy in (-d*.40,-d*.13,d*.07):
    for xx in (w*.16,w*.37):self.box(xx,yy,z+.15,.10,.10,h*.27,'wood')
   for xx in (w*.16,w*.37):self.box(xx,-d*.17,z+h*.27+.15,.07,d*.52,.075,'wood')
  pave(-w*.30,-d*.24,w*.18,d*.24,'stone')
  signage(-w*.13,-d*.01,z+h*.47,w*.18,h*.10,'teal')
 elif k=='boarding':
  # Two residence wings flank a compact separate school hall, open exterior courtyard.
  for x in (-w*.27,w*.27):
   block(x,d*.06,w*.32,d*.66,h*.61,'brick','cream')
   self.gable(x,d*.06,z+h*.61+.14,w*.34,d*.68,h*.19,'dark')
   rows(x,-d*.272,w*.29,h*.60,4,3)
   side_strip(x-w*.1605,d*.08,z+h*.18,d*.55,h*.18,6,'glass')
  block(0,d*.26,w*.23,d*.29,h*.45,'creamgray','brick')
  self.hip(0,d*.26,z+h*.45+.14,w*.25,d*.32,h*.18,'red')
  entry(0,d*.113,z,w*.12,h*.25)
  pave(0,-d*.16,w*.17,d*.37,'stone')
  canopy(0,d*.055,w*.24,d*.12,h*.32,'cream')
  for y in (-d*.34,-d*.09):tree(0,y,h*.37)
  if near:
   for xx in (-w*.10,w*.10):self.box(xx,-d*.18,z+.05,.15,d*.24,.18,'stone')
 elif k=='teachers':
  # Distinct terraced institutional teaching block, curved central porch and two attached classrooms.
  block(0,d*.10,w*.49,d*.57,h*.83,'cream','blue',True)
  block(-w*.32,d*.08,w*.23,d*.49,h*.43,'brick','cream')
  block(w*.32,d*.10,w*.24,d*.54,h*.52,'creamgray','navy')
  strip(0,-d*.187,z+h*.47,w*.35,h*.21,6,'lightglass')
  for x in (-w*.32,w*.32):rows(x,-d*.168,w*.19,h*.42,3,2)
  self.ellipse(0,-d*.25,z+h*.34,w*.16,d*.15,.16,'blue')
  if mid:
   for x in (-w*.105,w*.105):self.box(x,-d*.36,z,.18,.18,h*.34,'cream')
  entry(0,-d*.188,z,w*.11,h*.25)
  pave(0,-d*.40,w*.46,d*.15,'stone')
  roof_light(0,d*.10,z+h*.83+.14,w*.29,d*.34)
  for x in (-w*.43,w*.43):tree(x,-d*.33,h*.40)
 elif k=='library':
  block(-w*.13,d*.04,w*.60,d*.65,h*.57,'creamgray','navy')
  # Reading pavilion extension with glass exterior bands and a low vault roof.
  block(w*.29,-d*.08,w*.29,d*.57,h*.46,'navy','silver',True)
  self.vault(w*.29,-d*.08,z+h*.46+.14,w*.30,d*.58,h*.20,'silver')
  strip(w*.29,-d*.366,z+h*.16,w*.18,h*.20,5,'lightglass')
  side_strip(w*.143,d*.01,z+h*.16,d*.46,h*.20,6)
  strip(-w*.13,-d*.286,z+h*.29,w*.49,h*.16,7)
  fins(-w*.13,-d*.35,z+h*.27,w*.50,h*.21,9,'cream')
  entry(-w*.16,-d*.286,z,w*.17,h*.21)
  canopy(-w*.16,-d*.356,w*.29,d*.12,h*.29,'navy')
  signage(-w*.13,-d*.286,z+h*.48,w*.21,h*.08,'navy')
  path(-w*.11,-d*.45,w*.52,d*.09)
 elif k=='repository':
  # Monumental three-tier elliptical archive with inset external fins and sealed pane motifs.
  self.ellipse(0,0,z,w*.43,d*.41,h*.26,'coolgray')
  self.ellipse(0,0,z+h*.26,w*.36,d*.34,h*.27,'navy')
  self.ellipse(0,0,z+h*.53,w*.265,d*.26,h*.28,'coolgray')
  self.dome(0,0,z+h*.81,w*.23,d*.21,h*.14,'silver','teal')
  n=12 if near else 6 if mid else 4
  for j in range(n):
   a=2*pi*j/n
   self.box(w*.365*cos(a),d*.345*sin(a),z+h*.27,.14,.22,h*.25,'silver',angle=a)
  self.chamfer(0,-d*.35,z,w*.25,d*.26,h*.20,'navy')
  entry(0,-d*.48,z,w*.12,h*.15,'lightglass')
  self.box(0,-d*.42,z+h*.20,w*.26,d*.13,.08,'teal')
 elif k=='adaptation':
  # Three sloped roof masses garden courtyard and planning wing.
  block(-w*.17,d*.16,w*.51,d*.42,h*.57,'concrete','sage')
  block(w*.30,d*.09,w*.26,d*.62,h*.43,'sage','concrete')
  block(-w*.20,-d*.14,w*.33,d*.22,h*.37,'creamgray','sage',True)
  self.hip(-w*.17,d*.16,z+h*.57+.14,w*.53,d*.44,h*.13,'sage')
  strip(-w*.17,-d*.052,z+h*.24,w*.39,h*.22,5,'lightglass')
  strip(w*.3,-d*.222,z+h*.16,w*.18,h*.17,4,'lightglass')
  entry(-w*.20,-d*.25,z,w*.13,h*.20)
  pave(.0,-d*.34,w*.29,d*.27,'sage')
  for x in (-w*.12,w*.02,w*.12):tree(x,-d*.30,h*.37)
  if near:
   for y in (-d*.42,-d*.20):self.box(0,y,z+.055,w*.30,.10,.105,'concrete')
 elif k=='airquality':
  block(-w*.06,d*.07,w*.50,d*.46,h*.51,'whitewash','teal',True)
  self.chamfer(w*.28,d*.20,z,w*.17,d*.27,h*.81,'coolgray')
  self.chamfer(w*.28,d*.20,z+h*.81,w*.18,d*.28,.11,'teal')
  strip(-w*.06,-d*.165,z+h*.22,w*.33,h*.17,4)
  entry(-w*.06,-d*.163,z,w*.11,h*.20)
  canopy(-w*.06,-d*.25,w*.27,d*.15,h*.26,'teal',2)
  if mid:
   self.cyl(-w*.29,d*.22,z+h*.50,.12,h*.24,'silver',segments=8)
   self.cyl(-w*.29,d*.22,z+h*.74,.20,.10,'silver',segments=8)
   self.box(-w*.29,d*.22,z+h*.84,.30,.30,.08,'teal')
  path(-w*.1,-d*.40,w*.42,d*.14)
  tree(-w*.35,-d*.30,h*.45)
 elif k=='spacepassenger':
  # Fictional civilian passenger terminal art: broad ellipse and overhanging abstract arms.
  self.ellipse(0,d*.07,z,w*.43,d*.35,h*.31,'navy')
  self.ellipse(0,d*.07,z+h*.31,w*.39,d*.31,h*.23,'silver')
  self.vault(0,d*.07,z+h*.54,w*.70,d*.46,h*.18,'coolgray')
  strip(0,-d*.279,z+h*.12,w*.56,h*.14,8,'seaglass')
  for x in (-w*.38,w*.38):
   self.chamfer(x,-d*.05,z+h*.11,w*.16,d*.49,h*.22,'coolgray')
   self.box(x,-d*.05,z+h*.33,w*.17,d*.50,.08,'silver')
  canopy(0,-d*.35,w*.34,d*.17,h*.29,'silver')
  entry(0,-d*.28,z,w*.14,h*.23,'lightglass')
  fins(0,-d*.28,z+h*.32,w*.52,h*.18,9,'navy')
  path(0,-d*.43,w*.57,d*.13)
 elif k=='biomed':
  block(-w*.21,d*.10,w*.45,d*.52,h*.64,'whitewash','lightglass',True)
  block(w*.24,d*.12,w*.40,d*.52,h*.87,'coolgray','silver',True)
  block(0,d*.31,w*.65,d*.22,h*.53,'creamgray','sage')
  block(-w*.02,-d*.18,w*.30,d*.24,h*.32,'whitewash','sage',True)
  rows(-w*.21,-d*.16,w*.34,h*.61,5,4)
  rows(w*.24,-d*.14,w*.29,h*.83,5,5)
  strip(-w*.02,-d*.30,z+h*.12,w*.22,h*.12,4,'seaglass')
  entry(-w*.02,-d*.30,z,w*.10,h*.19)
  canopy(-w*.02,-d*.36,w*.28,d*.13,h*.25,'sage')
  pave(-w*.04,-d*.43,w*.78,d*.10,'stone')
  for x in (-w*.43,w*.43):tree(x,-d*.30,h*.24)
 elif k=='impact':
  # Fictional public planetary observation campus. No optics, arrays, aiming or engineering internals.
  block(-w*.20,d*.06,w*.46,d*.57,h*.54,'coolgray','orange',True)
  self.ellipse(w*.23,d*.10,z,w*.20,d*.23,h*.43,'creamgray')
  self.dome(w*.23,d*.10,z+h*.43,w*.19,d*.22,h*.34,'silver','coolgray')
  strip(-w*.20,-d*.226,z+h*.20,w*.35,h*.18,5,'lightglass')
  entry(-w*.20,-d*.227,z,w*.13,h*.21)
  canopy(-w*.20,-d*.31,w*.26,d*.17,h*.29,'orange')
  path(-w*.17,-d*.41,w*.39,d*.13)
  if mid:
   self.box(w*.23,-d*.145,z+h*.20,w*.27,.08,h*.10,'navy')
   for i in range(4 if near else 2):self.box(w*.12+i*w*.07,-d*.18,z+h*.20,.055,.07,h*.10,'orange')
 elif k=='aridlodge':
  # Deeply shaded, low mass, pale rendered earth architecture and private enclosed blocks.
  block(-w*.18,d*.12,w*.51,d*.48,h*.57,'sand','cream')
  block(w*.29,d*.18,w*.27,d*.36,h*.40,'linen','teal')
  block(w*.19,-d*.13,w*.37,d*.22,h*.27,'sand','cream')
  self.hip(-w*.18,d*.12,z+h*.57+.14,w*.54,d*.51,h*.16,'cream')
  canopy(-w*.18,-d*.20,w*.55,d*.22,h*.38,'wood')
  entry(-w*.18,-d*.121,z,w*.14,h*.27,'wood')
  rows(-w*.18,-d*.122,w*.46,h*.54,4,1)
  strip(w*.29,-d*.002,z+h*.14,w*.19,h*.12,3)
  pave(0,-d*.38,w*.71,d*.12,'sand')
  if near:
   for x in (-w*.38,w*.38):
    self.cyl(x,-d*.32,z,.10,.45,'wood',segments=8)
    self.cyl(x,-d*.32,z+.43,.25,.24,'sage',r2=.12,segments=8)
 elif k=='housingyard':
  block(-w*.24,d*.19,w*.67,d*.32,h*.56,'warmgray','yellow')
  self.gable(-w*.24,d*.19,z+h*.56+.14,w*.69,d*.34,h*.18,'steel')
  block(w*.31,d*.18,w*.26,d*.39,h*.48,'creamgray','warmgray')
  strip(w*.31,-d*.017,z+h*.17,w*.20,h*.16,4)
  entry(w*.31,-d*.018,z,w*.10,h*.26)
  self.loading(-w*.34,d*.027,z,w*.18,h*.37,'steel')
  self.loading(-w*.13,d*.027,z,w*.15,h*.37,'steel')
  pave(-w*.06,-d*.26,w*.80,d*.43,'road')
  canopy(-w*.25,-d*.07,w*.63,d*.14,h*.38,'yellow')
  if mid:
   for i in range(3 if near else 2):
    nn=3 if near else 2
    self.crate(-w*.27+i*w*.17,-d*.25,z+.07,w*.11,d*.13,h*.1,'wood')
  posts(0,-d*.46,w*.71,5)
 elif k=='biosphere':
  # Fictional closed exterior lab shell: two opaque tinted domes + linear connector. No life-support engineering.
  self.ellipse(-w*.21,d*.02,z,w*.23,d*.33,h*.17,'creamgray')
  self.dome(-w*.21,d*.02,z+h*.17,w*.22,d*.31,h*.55,'silver','seaglass')
  self.ellipse(w*.24,d*.11,z,w*.19,d*.26,h*.20,'creamgray')
  self.dome(w*.24,d*.11,z+h*.20,w*.18,d*.25,h*.39,'silver','glass')
  self.chamfer(0,-d*.14,z,w*.28,d*.28,h*.24,'coolgray')
  self.chamfer(0,-d*.14,z+h*.24,w*.29,d*.29,.10,'sage')
  self.chamfer(0,-d*.34,z,w*.23,d*.16,h*.18,'sage')
  entry(0,-d*.419,z,w*.12,h*.14)
  strip(0,-d*.28,z+h*.10,w*.23,h*.09,4)
  path(0,-d*.44,w*.32,d*.10)
 else:raise ValueError(k)
 # Exterior detail on exposed side elevations, street approach and roof edges.
 # These visual-only repeated panel details improve material cues at city-camera distance.
 def right_windows(x,y,ww,dd,hh,n=4,levels=1,col='glass',pz=z):
  if not mid:return
  nn=n if near else max(2,n//2);ll=levels if near else max(1,levels-1)
  for l in range(ll):
   for j in range(nn):
    yy=y+dd*.76*((j+.5)/nn-.5);zz=pz+hh*(.25+l)/levels;sy=dd*.76/nn*.68;sh=hh/levels*.40
    self.box(x+ww*.50+.02,yy,zz,.08,sy+.07,sh+.07,'steel')
    self.box(x+ww*.50+.075,yy,zz+.03,.05,sy,sh,col)
 def panel_seams_right(x,y,ww,dd,hh,col='steel',n=5,pz=z):
  if not near:return
  for i in range(1,n):
   yy=y+dd*.84*(i/n-.5);self.box(x+ww*.501+.015,yy,pz+.10,.035,.038,hh*.83,col)
 def edge_roof(x,y,ww,dd,zz,c='steel',h0=.11):
  if not mid:return
  for a in (-1,1):self.box(x+a*ww*.47,y,zz,.060,dd*.98,h0,c)
  for a in (-1,1):self.box(x,y+a*dd*.47,zz,ww*.96,.060,h0,c)
 def basebelt(x,y,ww,dd,zz,c='steel'):
  if not mid:return
  self.box(x+ww*.502,y,zz,.045,dd*.85,.095,c)
  self.box(x,y+dd*.502,zz,ww*.85,.045,.095,c)
 if k=='dispatch':
  right_windows(w*.30,d*.13,w*.25,d*.43,h*.88,3,3,'lightglass')
  basebelt(w*.30,d*.13,w*.25,d*.43,z+h*.32,'orange')
  basebelt(w*.30,d*.13,w*.25,d*.43,z+h*.60,'steel')
  panel_seams_right(-w*.08,d*.06,w*.70,d*.61,h*.60,'steel',4)
  if near:
   for yy in (-d*.35,-d*.39):self.box(-w*.10,yy,z+.047,w*.38,.045,.022,'whitewash')
 elif k=='maternity':
  right_windows(w*.25,d*.12,w*.35,d*.47,h*.64,4,3,'lightglass')
  edge_roof(-w*.19,d*.08,w*.47,d*.54,z+h*.58+.14,'sage',.15)
  basebelt(w*.25,d*.12,w*.35,d*.47,z+h*.30,'sage')
  if near:
   roof_light(-w*.19,d*.13,z+h*.58+.14,w*.23,d*.24,'sage')
   for yy in (-d*.35,-d*.42):self.box(-w*.08,yy,z+.043,w*.18,.035,.017,'whitewash')
 elif k=='bus':
  right_windows(0,d*.24,w*.82,d*.31,h*.60,4,1,'lightglass')
  if near:
   for x in (-w*.40,-w*.20,0,w*.20,w*.40):
    self.box(x,-d*.29,z+.050,w*.055,.06,.022,'whitewash')
    self.box(x,d*.03,z+h*.41,.34,.10,.16,'red')
  edge_roof(0,d*.24,w*.82,d*.31,z+h*.63+.14,'red',.12)
 elif k=='ferry':
  right_windows(-w*.13,d*.17,w*.51,d*.35,h*.50,3,1,'seaglass',pz=z+.15)
  if near:
   for j in range(7):
    self.box(w*.26,-d*.40+j*d*.078,z+.275,w*.205,.050,.020,'dark')
   for yy in (-d*.28,-d*.14,d*.00):
    self.box(-w*.36,yy,z+.18,.13,.13,.45,'wood')
   self.box(-w*.36,-d*.145,z+.61,.08,d*.30,.08,'wood')
   for yy in (-d*.36,-d*.24):self.cyl(w*.35,yy,z+.27,.060,.25,'steel',segments=6)
 elif k=='boarding':
  right_windows(w*.27,d*.06,w*.32,d*.66,h*.60,4,3)
  if mid:
   for xx in (-w*.27,w*.27):
    self.box(xx,d*.06,z+h*.61+.14+h*.19,.11,d*.68,.075,'dark')
  if near:
   for yy in (-d*.34,-d*.24,-d*.14,-d*.04):
    self.box(0,yy,z+.05,w*.16,.035,.025,'creamgray')
 elif k=='teachers':
  right_windows(w*.32,d*.10,w*.24,d*.54,h*.49,4,2)
  right_windows(0,d*.10,w*.49,d*.57,h*.80,3,3,'lightglass')
  edge_roof(w*.32,d*.10,w*.24,d*.54,z+h*.52+.14,'navy',.12)
  if near:
   for x in (-w*.13,w*.13):self.box(x,-d*.43,z+.045,w*.08,.04,.021,'whitewash')
 elif k=='library':
  right_windows(w*.29,-d*.08,w*.29,d*.57,h*.43,6,1,'lightglass')
  edge_roof(-w*.13,d*.04,w*.60,d*.65,z+h*.57+.14,'navy',.14)
  if near:roof_light(-w*.13,d*.09,z+h*.57+.14,w*.37,d*.20,'lightglass')
 elif k=='repository':
  if mid:
   self.ellipse(0,0,z+h*.12,w*.431,d*.411,.12,'silver')
   self.ellipse(0,0,z+h*.49,w*.365,d*.345,.08,'teal')
   nn=16 if near else 8
   for j in range(nn):
    a=(2*pi)*j/nn
    self.box(w*.433*cos(a),d*.413*sin(a),z+h*.15,.15,.80,h*.06,'navy',angle=a)
 elif k=='adaptation':
  right_windows(w*.30,d*.09,w*.26,d*.62,h*.42,5,2,'seaglass')
  edge_roof(w*.30,d*.09,w*.26,d*.62,z+h*.43+.14,'concrete')
  if near:
   for yy in (-d*.07,d*.09,d*.25):
    self.box(w*.30,yy,z+h*.43+.14,w*.17,d*.09,.06,'sage')
    self.box(w*.30,yy,z+h*.43+.20,w*.15,d*.076,.04,'lightglass')
   for x in (-w*.30,w*.30):self.box(x,-d*.43,z+.05,w*.21,.06,.04,'cream')
 elif k=='airquality':
  right_windows(-w*.06,d*.07,w*.50,d*.46,h*.48,4,1)
  basebelt(w*.28,d*.20,w*.17,d*.27,z+h*.25,'teal')
  basebelt(w*.28,d*.20,w*.17,d*.27,z+h*.55,'silver')
  panel_seams_right(w*.28,d*.20,w*.17,d*.27,h*.79,'steel',3)
  if near:roof_light(-w*.06,d*.08,z+h*.51+.14,w*.23,d*.21)
 elif k=='spacepassenger':
  if mid:
   for x in (-w*.38,w*.38):
    self.box(x,-d*.303,z+h*.17,w*.13,.075,h*.08,'seaglass')
   self.ellipse(0,d*.07,z+h*.43,w*.393,d*.313,.08,'navy')
   self.box(0,d*.07,z+h*.70,w*.42,d*.34,.07,'silver')
  if near:
   for x in (-w*.22,-w*.11,0,w*.11,w*.22):
    self.box(x,d*.07,z+h*.77,w*.075,d*.21,.07,'coolgray')
 elif k=='biomed':
  right_windows(w*.24,d*.12,w*.40,d*.52,h*.84,4,4,'glass')
  basebelt(w*.24,d*.12,w*.40,d*.52,z+h*.22,'silver')
  basebelt(w*.24,d*.12,w*.40,d*.52,z+h*.42,'silver')
  if near:
   roof_light(-w*.21,d*.10,z+h*.64+.14,w*.24,d*.23,'seaglass')
   roof_light(w*.24,d*.12,z+h*.87+.14,w*.25,d*.24,'lightglass')
 elif k=='impact':
  right_windows(-w*.20,d*.06,w*.46,d*.57,h*.53,4,2)
  edge_roof(-w*.20,d*.06,w*.46,d*.57,z+h*.54+.14,'orange')
  if mid:
   self.ellipse(w*.23,d*.10,z+h*.17,w*.201,d*.231,.10,'orange')
   self.ellipse(w*.23,d*.10,z+h*.38,w*.204,d*.234,.08,'steel')
 elif k=='aridlodge':
  right_windows(w*.29,d*.18,w*.27,d*.36,h*.38,3,1,'glass')
  basebelt(w*.29,d*.18,w*.27,d*.36,z+h*.08,'teal')
  if near:
   for xx in (-w*.34,-w*.13,w*.08):
    self.box(xx,-d*.32,z+h*.15,.15,d*.13,.10,'wood')
   for j in range(5):self.box(w*.34,-d*.14+j*d*.09,z+.07,.035,.18,h*.18,'creamgray')
 elif k=='housingyard':
  right_windows(w*.31,d*.18,w*.26,d*.39,h*.43,3,1)
  panel_seams_right(w*.31,d*.18,w*.26,d*.39,h*.44,'cream',4)
  if near:
   for x in (-w*.24,-w*.07,w*.10):self.box(x,-d*.43,z+.047,w*.11,.05,.022,'yellow')
   self.box(-w*.24,d*.19,z+h*.56+.14+h*.18,.11,d*.34,.075,'steel')
 elif k=='biosphere':
  if mid:
   self.ellipse(-w*.21,d*.02,z+h*.07,w*.231,d*.331,.11,'sage')
   self.ellipse(w*.24,d*.11,z+h*.10,w*.191,d*.261,.10,'steel')
   if near:
    for xx,yy,rx,ry,zz in [(-w*.21,d*.02,w*.231,d*.331,h*.037),(w*.24,d*.11,w*.191,d*.261,h*.06)]:
     for j in range(12):
      a=2*pi*j/12;self.box(xx+rx*cos(a),yy+ry*sin(a),z+zz,.11,.48,.14,'navy',angle=a)
 # Carefully authored scale marks and low visual trim; optional decorative detail only at near tier.
 if master:
  for xx in (-w*.47,w*.47):
   self.box(xx,d*.43,z+.03,.12,.12,.11,'steel')
Mesh.build=civic

mat=bpy.data.materials.new('OriginFall Late Buildings • Shared Exterior Palette');mat.use_nodes=True
n=mat.node_tree.nodes.new('ShaderNodeVertexColor');n.layer_name='FacadeTint';p=mat.node_tree.nodes.get('Principled BSDF')
# Original deterministic seamless grayscale micro-surface atlas, shared by every building.
# Texture plus per-face color preserves inexpensive one-material exterior rendering and subtle real-world wear.
import numpy as np
N=512;u,v=np.meshgrid(np.arange(N)/N,np.arange(N)/N);rng=np.random.default_rng(41270)
wave=np.zeros((N,N),dtype=np.float32)
for fu,fv,amp in [(3,5,.012),(8,13,.010),(21,17,.014),(33,47,.011),(81,29,.006),(105,173,.006),(187,89,.005)]:
 wave+=amp*np.sin(2*np.pi*(fu*u+fv*v)+rng.uniform(0,2*np.pi))
 micro=np.clip(.86+wave+rng.normal(0,.018,(N,N)),.76,.97)
rgba=np.ones((N,N,4),dtype=np.float32);rgba[:,:,:3]=micro[:,:,None];tex=mat.node_tree.nodes.new('ShaderNodeTexImage');im=bpy.data.images.new('OriginFall_Exterior_SurfaceTile_512',width=N,height=N,alpha=False)
im.pixels.foreach_set(rgba.ravel());im.update();im.pack();tex.image=im;tex.extension='REPEAT';tex.interpolation='Linear'
mix=mat.node_tree.nodes.new('ShaderNodeMixRGB');mix.blend_type='MULTIPLY';mix.inputs[0].default_value=1.;links=mat.node_tree.links;links.new(n.outputs['Color'],mix.inputs[1]);links.new(tex.outputs['Color'],mix.inputs[2]);links.new(mix.outputs[0],p.inputs['Base Color']);p.inputs['Roughness'].default_value=.78
scene=bpy.context.scene;scene.render.engine='CYCLES';scene.cycles.samples=24;scene.cycles.use_denoising=False;scene.render.film_transparent=True
scene.world.use_nodes=True;scene.world.node_tree.nodes.get('Background').inputs[0].default_value=(.54,.61,.70,1);scene.world.node_tree.nodes.get('Background').inputs[1].default_value=.16
scene.render.image_settings.file_format='PNG';scene.render.resolution_percentage=100;scene.view_settings.view_transform='AgX';scene.view_settings.look='AgX - Medium High Contrast';scene.view_settings.exposure=-.25
bpy.ops.object.camera_add();cam=bpy.context.object;cam.data.type='ORTHO';scene.camera=cam
groups={};rows=[]
for i,s in zip(ASSET_IDS,specs):
 id=f'BLD-{i:06d}';obs=[]
 for l,t in enumerate(('MASTER','R0','R1','R2')):
  m=Mesh(i*137,l);m.build(s);o=m.object(id+'_'+t,mat);o['stable_id']=id;o['name']=s[0];o['tier']=t;o['exterior_only']=True;o['pivot']='center at ground';o['collision']='visual art only; gameplay collision/placement not integrated';o['role']=s[1];obs.append(o);o.hide_render=True
  assert not o.data.validate(verbose=False,clean_customdata=False),o.name;o.data.calc_loop_triangles()
 groups[id]=obs
 rows.append({'id':id,'name':s[0],'triangle_counts':{o['tier']:len(o.data.loop_triangles) for o in obs},'nominal_width_depth_m':[s[2],s[3]],'materials':1,'independent_nodes':True,'collision':'visual only; game integration pending'})
for id,obs in groups.items():
 o=obs[1];o.hide_render=False;o.hide_set(False);size=max(o.dimensions.x,o.dimensions.y,o.dimensions.z);center=Vector((0,0,o.dimensions.z*.40))
 cam.location=center+Vector((1,-1.5,1.16))*size*1.35;cam.rotation_euler=(center-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.ortho_scale=size*1.43
 lamps=[]
 for vec,pow,sz in [((1,-1,2.2),65,1.7),((-1.1,.4,1.5),30,1.8),((.4,1.3,1.8),20,1.8)]:
  bpy.ops.object.light_add(type='AREA',location=center+Vector(vec)*size);l=bpy.context.object;l.data.energy=pow*size*size;l.data.size=sz*size;l.rotation_euler=(center-l.location).to_track_quat('-Z','Y').to_euler();lamps.append(l)
 scene.render.resolution_x=384;scene.render.resolution_y=384;scene.render.filepath=os.path.join(OUT,id+'_R0.png');bpy.ops.render.render(write_still=True);o.hide_render=True
 for l in lamps:bpy.data.objects.remove(l,do_unlink=True)
for obs in groups.values():
 for o in obs:o.hide_set(o['tier']!='R0');o.hide_render=o['tier']!='R0'
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT,'Late_Era_Exterior_Buildings_005.blend'),compress=True)
bpy.ops.object.select_all(action='DESELECT')
for obs in groups.values():
 for o in obs:
  if o['tier']!='MASTER':o.hide_set(False);o.select_set(True)
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT,'Late_Era_Exterior_Buildings_005.glb'),export_format='GLB',use_selection=True,export_extras=True,export_vertex_color='ACTIVE')
json.dump({'assets':rows,'asset_count':len(rows),'blender':bpy.app.version_string,'material':'single shared 512² original seamless surface atlas × vertex color; one material per building','art_scope':'Distinct inert civilian exterior visual shells; no operational designs, processes, interiors, or real-world engineering. Physical Android not measured.'},open(os.path.join(OUT,'manifest.json'),'w'),indent=2)
