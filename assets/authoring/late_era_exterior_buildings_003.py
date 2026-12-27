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

specs=[('Regional airport passenger terminal', 'airport', 31, 20, 9.2, 'whitewash', 'blue'), ('Cold chain food terminal', 'coldchain', 22, 16, 6.3, 'whitewash', 'teal')]
ASSET_IDS=[2681, 3286]
"""Original distinct civilian exterior forms. Model dimensions represent artwork, not engineering specifications."""
Mesh.loading=loading;Mesh.tank=tank;Mesh.vent=vent;Mesh.crate=crate;Mesh.beam=beam
PAL.update({'warmgray':(.36,.35,.31),'concrete':(.43,.43,.39),'whitewash':(.77,.76,.72),'copper':(.43,.22,.12),'lightglass':(.055,.20,.25),'coolgray':(.34,.40,.43),'asphalt':(.11,.12,.115),'sage':(.20,.27,.20),'creamgray':(.61,.61,.51),'navy':(.045,.09,.15)})
def chamfer(self,x,y,z,w,d,h,c,cut=.14):
 a=w/2;b=d/2;q=min(w,d)*cut;ring=[(-a+q,-b),(a-q,-b),(a,-b+q),(a,b-q),(a-q,b),(-a+q,b),(-a,b-q),(-a,-b+q)];v=[(x+u,y+v,z+zz) for zz in (0,h) for u,v in ring];f=[tuple(range(7,-1,-1)),tuple(range(8,16))]+[(i,(i+1)%8,(i+1)%8+8,i+8) for i in range(8)];self.poly(v,f,c)
def vault(self,x,y,z,w,d,h,c):
 # Closed shallow curved roof profile, no interiors or working apparatus.
 n=12 if self.l<=1 else 8 if self.l==2 else 5
 a=[(-w/2,0)]+[(w/2*cos(pi-j*pi/n),h*sin(pi-j*pi/n)) for j in range(1,n)]+[(w/2,0)]
 v=[(x+u,y+yy,z+v) for yy in (-d/2,d/2) for u,v in a];k=len(a);faces=[tuple(range(k-1,-1,-1)),tuple(range(k,2*k))]+[(j,(j+1)%k,(j+1)%k+k,j+k) for j in range(k)];self.poly(v,faces,c)
def ring_deck(self,x,y,z,r,h,c):
 # Solid polygonal civic platform rather than functional spacecraft hardware.
 self.cyl(x,y,z,r,h,c,segments=24 if self.l<=1 else 16 if self.l==2 else 10)
def slab(self,x,y,z,w,d,h,c,dir=1):
 v=[(x-w/2,y-d/2,z),(x+w/2,y-d/2,z),(x+w/2,y+d/2,z),(x-w/2,y+d/2,z),(x-w/2,y-d/2,z+h*.38),(x+w/2,y-d/2,z+h if dir==1 else z+h*.38),(x+w/2,y+d/2,z+h if dir==1 else z+h*.38),(x-w/2,y+d/2,z+h if dir==-1 else z+h*.38)];self.poly(v,[(3,2,1,0),(4,5,6),(4,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)],c)
Mesh.chamfer=chamfer;Mesh.vault=vault;Mesh.ring_deck=ring_deck;Mesh.slab=slab
def late(self,s):
 name,k,w,d,h,wall,trim=s;z=.18;near=self.l<=1;mid=self.l<=2;master=self.l==0
 self.box(0,0,0,w,d,z,'concrete' if k not in ('lunar','rescue') else 'warmgray')
 def block(x,y,ww,dd,hh,c=wall,roof=trim,ch=False):
  if ch:self.chamfer(x,y,z,ww,dd,hh,c);self.chamfer(x,y,z+hh,ww+.18,dd+.18,.13,roof)
  else:self.box(x,y,z,ww,dd,hh,c);self.box(x,y,z+hh,ww+.22,dd+.22,.17,roof)
  if mid:
   # Narrow siding grooves and muted skirting on side elevations, useful visual detail without textures.
   color=PAL.get(c,c);shade=tuple(v*.72 for v in color);light=tuple(min(1,v*1.11) for v in color)
   span=dd*(.63 if ch else .94);nn=min(7,max(3,int(dd/2))) if near else 2
   for side in (-1,1):
    xx=x+side*ww*.501
    self.box(xx,y,z+.08,.045,span,.12,shade)
    for j in range(nn):
     yy=y+(j-(nn-1)/2)*span/max(1,nn-1)
     self.box(xx,yy,z+.19,.035,.045,hh*.86,shade)
    if near:self.box(xx,y,z+hh*.78,.048,span,.069,light)
   if near:
    # Thin roof panel seams stay subtle, with no mechanical equipment.
    for j in range(max(2,min(5,int(ww/3)))):
     n=max(2,min(5,int(ww/3)));xx=x+(j-(n-1)/2)*ww*.68/(n-1)
     self.box(xx,y,z+hh+.171,.045,dd*(.63 if ch else .91),.031,tuple(v*.84 for v in PAL.get(roof,roof)))
 def glazing(x,y,zz,ww,hh,n=4):
  nn=n if near else max(1,n//2) if mid else 1
  self.box(x,y,zz,ww,.105,hh,'navy');self.box(x,y-.065,zz+.075,ww*.982,.075,hh-.15,'lightglass')
  if mid:
   for j in range(1,nn):self.box(x-ww*.5+j*ww/nn,y-.13,zz,.067,.055,hh,'silver')
   if near:self.box(x,y-.13,zz+hh*.50,ww,.055,.055,'silver')
 def door(x,y,ww,hh,c='steel'):self.loading(x,y,z+.035,ww,hh,c)
 def fascia(x,y,zz,ww,hh,c):
  self.box(x,y,zz,ww,.13,hh,c)
  if near:
   for a in (-1,1):self.box(x+a*ww*.47,y-.074,zz+.04,.1,.06,hh-.08,'silver')
 def bays(x,y,ww,n,zz,hh,c='coolgray'):
  nn=n if near else max(2,n//2) if mid else 0
  if nn:
   for j in range(nn):glazing(x+(j-(nn-1)/2)*ww/nn,y,zz,ww/nn*.72,hh,3 if near else 1)
 def seamroof(x,y,ww,dd,zz,n=6):
  if mid:
   for j in range(n if near else 3):
    nn=n if near else 3;self.box(x-ww*.47+j*ww*.94/(nn-1),y,zz,.09,dd*.94,.06,'silver')
 def ventblock(x,y,ww,dd,zz,hh=.55):
  self.box(x,y,zz,ww,dd,hh,'coolgray');self.box(x,y,zz+hh,ww+.12,dd+.12,.10,'silver')
  if near:
   for j in range(4):self.box(x,y-dd*.5-.035,zz+.10+j*hh*.17,ww*.78,.05,.045,'dark')
 def bollards(x,y,ww,n):
  if mid:
   for j in range(n if near else 2):
    nn=n if near else 2;xx=x+(j-(nn-1)/2)*ww/max(1,nn-1);self.cyl(xx,y,z,.065,.54,'yellow',segments=6);self.cyl(xx,y,z+.40,.069,.085,'dark',segments=6)
 def plinth(x,y,ww,dd,c='asphalt'):self.box(x,y,z,ww,dd,.045,c)
 def steps(x,y,ww,dd,n=3):
  for j in range(n if mid else 1):
   nn=n if mid else 1;self.box(x,y+(j-(nn-1)/2)*dd/nn,z,ww,dd/nn+.02,.09*(j+1),'warmgray')
 def tree(x,y,hh):
  self.cyl(x,y,z,.09,hh*.50,'wood',segments=6);self.cyl(x,y,z+hh*.34,hh*.24,hh*.58,'sage',r2=hh*.10,segments=8 if near else 6)
 def sign(x,y,zz,ww,c=trim):self.box(x,y,zz,ww,.16,.28,c)
 # Art silhouettes intentionally distinct beyond palettes.
 if k=='ceramic':
  block(-w*.10,d*.11,w*.67,d*.65,h*.65,'creamgray','teal')
  self.vault(-w*.10,d*.11,z+h*.65,w*.69,d*.67,h*.18,'coolgray')
  block(w*.33,d*.19,w*.22,d*.45,h*.90,'whitewash','silver',True)
  self.chamfer(w*.33,d*.19,z+h*.9,w*.19,d*.36,h*.095,'teal')
  door(-w*.23,-d*.22,w*.19,h*.38,'teal');door(w*.01,-d*.22,w*.18,h*.38,'coolgray')
  bays(-w*.10,-d*.23,w*.56,5,z+h*.47,h*.12)
  plinth(-w*.12,-d*.37,w*.57,d*.16)
  if mid:
   for j in range(4 if near else 2):
    x=-w*.32+j*w*.135;self.box(x,-d*.38,z+.05,w*.09,d*.09,h*.045,'cream')
  # Decorative opaque mineral slab stacks around receiving area.
  sign(w*.33,-d*.043,z+h*.65,w*.16);bollards(-w*.1,-d*.46,w*.56,5)
 elif k=='robot':
  block(0,d*.12,w*.72,d*.65,h*.58,'coolgray','silver')
  self.vault(0,d*.12,z+h*.58,w*.75,d*.68,h*.19,'silver')
  block(-w*.37,-d*.12,w*.19,d*.44,h*.40,'navy','blue')
  block(w*.37,-d*.03,w*.19,d*.52,h*.48,'silver','blue')
  self.box(0,-d*.20,z+h*.37,w*.45,d*.11,h*.07,'blue')
  for x in (-w*.20,0,w*.20):door(x,-d*.21,w*.17,h*.33,'coolgray')
  bays(0,-d*.22,w*.65,7,z+h*.46,h*.07)
  if mid:
   for x in (-w*.25,w*.25):ventblock(x,d*.15,w*.19,d*.18,z+h*.73,h*.06)
  plinth(0,-d*.38,w*.74,d*.19);bollards(0,-d*.45,w*.62,6)
 elif k=='semi':
  self.chamfer(0,d*.08,z,w*.73,d*.67,h*.62,'whitewash');self.chamfer(0,d*.08,z+h*.62,w*.76,d*.70,.15,'coolgray')
  self.chamfer(-w*.10,-d*.13,z+h*.62,w*.43,d*.34,h*.33,'creamgray')
  self.chamfer(-w*.10,-d*.13,z+h*.95,w*.45,d*.36,.13,'blue')
  glazing(-w*.10,-d*.31,z+h*.70,w*.31,h*.15,6)
  glazing(0,-d*.27,z+h*.23,w*.58,h*.18,8)
  block(w*.34,d*.25,w*.21,d*.36,h*.48,'coolgray','silver')
  fascia(0,-d*.28,z+h*.11,w*.65,.13,'blue')
  door(-w*.27,-d*.29,w*.12,h*.23,'silver')
  if mid:
   for x in (w*.13,w*.30):ventblock(x,d*.22,w*.14,d*.19,z+h*.65,h*.09)
  steps(0,-d*.37,w*.24,d*.14);bollards(0,-d*.46,w*.60,5)
 elif k=='micro':
  # Compact studio with chamfered front wing, angular glazed roof monitor and setback.
  block(-w*.15,d*.095,w*.58,d*.62,h*.47,'teal','silver',True)
  block(w*.27,-d*.08,w*.30,d*.46,h*.32,'silver','navy',True)
  self.vault(-w*.15,d*.095,z+h*.47,w*.61,d*.65,h*.21,'coolgray')
  glazing(-w*.15,-d*.22,z+h*.15,w*.41,h*.18,5)
  glazing(w*.27,-d*.32,z+h*.10,w*.19,h*.15,3)
  self.box(w*.10,-d*.23,z+h*.27,w*.19,d*.18,.18,'silver')
  door(w*.09,-d*.29,w*.10,h*.25,'navy')
  if mid:ventblock(w*.26,d*.06,w*.19,d*.15,z+h*.35,.35)
  sign(-w*.15,-d*.23,z+h*.385,w*.40,'silver')
  steps(w*.08,-d*.38,w*.23,d*.12);bollards(0,-d*.45,w*.45,4)
 elif k=='geo':
  block(-w*.20,d*.18,w*.53,d*.58,h*.59,'sand','steel')
  self.gable(-w*.20,d*.18,z+h*.59,w*.55,d*.60,h*.16,'warmgray')
  block(w*.25,d*.17,w*.30,d*.52,h*.45,'concrete','orange',True)
  self.cyl(w*.32,-d*.12,z,w*.09,h*.63,'silver',segments=12 if near else 8 if mid else 6)
  self.cyl(w*.32,-d*.12,z+h*.63,w*.095,h*.10,'steel',r2=w*.062,segments=12 if near else 8 if mid else 6)
  door(-w*.25,-d*.115,w*.20,h*.30,'steel')
  bays(-w*.20,-d*.12,w*.42,4,z+h*.43,h*.09)
  plinth(-w*.10,-d*.30,w*.62,d*.28,'asphalt')
  if mid:
   for j in range(3 if near else 2):
    x=-w*.34+j*w*.19;self.box(x,-d*.31,z+.08,w*.13,d*.14,h*.13,'concrete' if j%2 else 'creamgray')
    if near:self.box(x,-d*.31,z+.08+h*.13,w*.132,d*.142,.062,'sand')
  bollards(-w*.1,-d*.46,w*.58,4)
 elif k=='hsr':
  # Dedicated streamlined passenger fleet depot with closed bay doors and sweeping roof.
  block(0,d*.13,w*.85,d*.50,h*.54,'coolgray','silver')
  self.vault(0,d*.13,z+h*.54,w*.87,d*.53,h*.23,'silver')
  for i,x in enumerate((-w*.27,0,w*.27)):
   door(x,-d*.13,w*.235,h*.44,'navy')
   if mid:self.box(x,-d*.14,z+h*.45,w*.25,.13,.11,'blue')
  block(-w*.40,-d*.29,w*.16,d*.26,h*.33,'whitewash','blue')
  glazing(-w*.40,-d*.43,z+h*.10,w*.12,h*.16,3)
  plinth(0,-d*.32,w*.74,d*.30)
  if mid:
   for x in (-w*.27,0,w*.27):
    self.box(x,-d*.33,z+.05,w*.115,d*.27,.035,'warmgray')
    if near:
     for off in (-.032,.032):self.box(x+w*off,-d*.33,z+.085,.10,d*.28,.07,'silver')
  fascia(0,-d*.14,z+h*.49,w*.82,.16,'blue')
 elif k=='maritime':
  # Generic civil freight waterfront scenery: opaque closed storage and inert decorative portal only.
  self.box(0,d*.375,z,w*.95,d*.23,.12,'lightglass');self.box(0,d*.01,z,w*.94,d*.51,.10,'concrete')
  block(-w*.26,-d*.06,w*.38,d*.45,h*.44,'coolgray','orange')
  self.gable(-w*.26,-d*.06,z+h*.44,w*.40,d*.47,h*.14,'silver')
  block(w*.30,-d*.14,w*.24,d*.32,h*.58,'whitewash','teal',True)
  glazing(w*.30,-d*.31,z+h*.40,w*.18,h*.11,4)
  for x in (-w*.31,-w*.12):door(x,-d*.29,w*.15,h*.30,'steel')
  # Distinct opaque container-like silhouettes and a decorative tall gantry portal, no functional machinery.
  for j in range(3 if mid else 2):
   x=w*.03+j*w*.13;self.box(x,d*.05,z+.10,w*.11,d*.18,h*.16,('blue','red','sand')[j])
   if near:self.box(x,d*.05,z+.1+h*.16,w*.112,d*.182,.08,'steel')
  for x in (-w*.09,w*.39):self.box(x,d*.24,z+.10,w*.025,d*.035,h*.83,'orange')
  self.box(w*.15,d*.24,z+h*.91,w*.52,d*.052,.30,'orange')
  if mid:
   for x in (-w*.09,w*.39):self.box(x,d*.24,z+h*.11,w*.075,d*.08,.09,'steel')
  plinth(-w*.22,-d*.40,w*.46,d*.14)
 elif k=='forum':
  self.ring_deck(0,d*.04,z,w*.37,.25,'creamgray')
  self.ring_deck(0,d*.04,z+.25,w*.29,h*.49,'whitewash')
  self.ring_deck(0,d*.04,z+.25+h*.49,w*.31,.17,'silver')
  # Closed domed civic rotunda, radial columns and open ornamental plaza.
  self.cyl(0,d*.04,z+h*.53,w*.28,h*.30,'teal',r2=w*.18,segments=20 if near else 12 if mid else 8)
  self.cyl(0,d*.04,z+h*.83,w*.18,h*.11,'silver',r2=w*.075,segments=20 if near else 12 if mid else 8)
  self.cyl(0,d*.04,z+h*.94,w*.075,.15,'cream',segments=12 if near else 8)
  # Radial window panels on the curved civic facade, subtle roof ribs on MASTER and R0.
  if mid:
   nn=14 if near else 8
   for j in range(nn):
    a=2*pi*j/nn;rad=w*.294
    self.box(rad*cos(a),d*.04+rad*sin(a),z+.25+h*.11,w*.072,.12,h*.28,'lightglass',a+pi/2)
    if near:self.box(rad*cos(a),d*.04+rad*sin(a),z+.25+h*.26,w*.073,.14,.07,'silver',a+pi/2)
   if near:
    for j in range(12):
     a=2*pi*j/12;r=w*.29;self.box(r*cos(a),d*.04+r*sin(a),z+h*.56,w*.035,.10,.16,'silver',a)
  n=10 if near else 6 if mid else 4
  for j in range(n):
   a=2*pi*j/n;self.cyl(w*.32*cos(a),d*.04+w*.32*sin(a),z+.25,w*.016,h*.43,'cream',segments=6)
  self.box(0,-d*.30,z,w*.41,d*.15,.18,'creamgray');self.box(0,-d*.23,z+.18,w*.31,d*.13,h*.25,'whitewash')
  glazing(0,-d*.305,z+.24,w*.24,h*.20,5)
  steps(0,-d*.385,w*.47,d*.15,4)
  if mid:
   for x in (-w*.36,w*.36):tree(x,-d*.34,1.30)
 elif k=='rescue':
  # Fictional civil emergency coordination exterior, recognisable sealed raised base.
  self.chamfer(0,d*.02,z,w*.70,d*.64,h*.35,'silver',.20)
  self.chamfer(0,d*.02,z+h*.35,w*.73,d*.67,.15,'navy',.20)
  self.chamfer(-w*.09,d*.10,z+h*.37,w*.41,d*.40,h*.30,'whitewash',.25)
  self.chamfer(-w*.09,d*.10,z+h*.67,w*.44,d*.43,.13,'red',.25)
  self.cyl(-w*.09,d*.10,z+h*.70,w*.125,h*.07,'navy',segments=12 if near else 8)
  self.cyl(-w*.09,d*.10,z+h*.77,w*.125,h*.08,'whitewash',r2=w*.055,segments=12 if near else 8)
  glazing(-w*.09,-d*.077,z+h*.43,w*.23,h*.13,4)
  block(w*.30,-d*.14,w*.30,d*.34,h*.22,'coolgray','red',True)
  door(w*.30,-d*.30,w*.13,h*.16,'silver')
  # abstract emergency stripe on front, no emblems or mechanisms
  fascia(0,-d*.305,z+h*.22,w*.52,.18,'red')
  steps(0,-d*.37,w*.17,d*.16)
 elif k=='eco':
  # Earth-facing ecology campus, green stepped roofs and distinct glass façade.
  self.chamfer(0,d*.13,z,w*.66,d*.55,h*.57,'creamgray',.10)
  self.chamfer(0,d*.13,z+h*.57,w*.68,d*.57,.15,'sage',.10)
  block(-w*.30,-d*.10,w*.29,d*.48,h*.33,'green','leaf',True)
  block(w*.30,-d*.02,w*.29,d*.46,h*.40,'green','leaf',True)
  self.hip(-w*.30,-d*.10,z+h*.35,w*.30,d*.48,h*.11,'sage')
  self.hip(w*.30,-d*.02,z+h*.42,w*.30,d*.46,h*.12,'sage')
  glazing(0,-d*.16,z+h*.19,w*.37,h*.28,8);glazing(-w*.30,-d*.35,z+h*.10,w*.20,h*.16,4)
  glazing(w*.30,-d*.26,z+h*.13,w*.20,h*.19,4)
  plinth(0,-d*.35,w*.38,d*.24,'creamgray')
  if mid:
   for x,y in ((-.37,-.39),(.39,-.38),(-.38,.38),(.39,.36)):tree(x*w,y*d,h*.26)
   for x in (-w*.13,w*.13):self.box(x,d*.17,z+h*.60,w*.18,d*.24,.06,'leaf')
  steps(0,-d*.35,w*.20,d*.12)
 elif k=='lunar':
  # Abstract pressure-habitat exterior; inert sealed cylinders with external bands, no plumbing or process engineering.
  self.chamfer(-w*.17,d*.10,z,w*.52,d*.54,h*.36,'silver',.24)
  self.chamfer(-w*.17,d*.10,z+h*.36,w*.54,d*.56,.16,'blue',.24)
  self.cyl(w*.24,d*.13,z,w*.14,h*.56,'whitewash',segments=16 if near else 10 if mid else 8)
  self.cyl(w*.24,d*.13,z+h*.56,w*.14,h*.12,'silver',r2=w*.085,segments=16 if near else 10 if mid else 8)
  self.cyl(w*.24,-d*.14,z,w*.11,h*.46,'coolgray',segments=14 if near else 10 if mid else 6)
  self.cyl(w*.24,-d*.14,z+h*.46,w*.11,h*.11,'silver',r2=w*.06,segments=14 if near else 10 if mid else 6)
  self.chamfer(-w*.18,-d*.15,z,w*.23,d*.24,h*.28,'whitewash',.25)
  door(-w*.18,-d*.28,w*.14,h*.22,'navy')
  glazing(-w*.17,-d*.18,z+h*.22,w*.31,h*.08,3)
  if mid:
   for x,y,r,h0 in ((w*.24,d*.13,w*.141,h*.40),(w*.24,-d*.14,w*.112,h*.34)):self.cyl(x,y,z+h0,r,.11,'blue',segments=12 if near else 8)
  self.box(0,-d*.34,z,w*.28,d*.15,.10,'warmgray')
 elif k=='super':
  # Sloped angular closed laboratory with roof glazing and identifiable strong visual identity.
  block(-w*.09,d*.05,w*.62,d*.58,h*.51,'navy','silver',True)
  self.slab(-w*.09,d*.05,z+h*.52,w*.65,d*.60,h*.24,'coolgray',dir=1)
  block(w*.32,d*.11,w*.22,d*.51,h*.45,'silver','blue',True)
  glazing(-w*.09,-d*.25,z+h*.21,w*.46,h*.22,6)
  self.box(-w*.09,-d*.26,z+h*.12,w*.52,.10,.13,'teal')
  door(w*.32,-d*.15,w*.13,h*.29,'blue')
  if mid:
   for j in range(4 if near else 2):
    n=4 if near else 2;x=-w*.29+j*w*.42/(n-1);self.box(x,d*.04,z+h*.76,.09,d*.52,.07,'silver')
  plinth(0,-d*.37,w*.59,d*.20);bollards(0,-d*.45,w*.54,4)
 elif k=='battery':
  # Distinct terraced industrial campus: long flat receiving hall, two stepped rear volumes and separate closed dispatch wing.
  # Inert opaque visual masses only; no material chemistry, operating systems or technical specification.
  block(-w*.10,-d*.045,w*.74,d*.45,h*.44,'steel','teal')
  block(-w*.21,d*.27,w*.43,d*.32,h*.79,'coolgray','silver',True)
  block(w*.18,d*.30,w*.30,d*.25,h*.63,'navy','silver',True)
  self.chamfer(-w*.21,d*.27,z+h*.79,w*.44,d*.33,.18,'teal',.10)
  block(w*.36,-d*.16,w*.21,d*.32,h*.31,'silver','teal',True)
  for x in (-w*.35,-w*.12,w*.11):door(x,-d*.275,w*.17,h*.30,'teal')
  bays(-w*.10,-d*.28,w*.65,6,z+h*.34,h*.075)
  glazing(-w*.21,d*.097,z+h*.58,w*.28,h*.12,5)
  fascia(-w*.10,-d*.28,z+h*.42,w*.72,.12,'teal')
  plinth(-w*.10,-d*.39,w*.72,d*.18)
  if mid:
   for j in range(4 if near else 2):
    nn=4 if near else 2;self.box(-w*.37+j*w*.62/(nn-1),-d*.39,z+.06,w*.11,d*.085,h*.09,'coolgray' if j%2 else 'silver')
  bollards(0,-d*.46,w*.70,6)
 elif k=='meta':
  # Far-future civilian material lab distinguished by faceted hex-like central volume and low satellite wings.
  self.chamfer(0,d*.09,z,w*.56,d*.60,h*.72,'whitewash',.26)
  self.chamfer(0,d*.09,z+h*.72,w*.58,d*.62,.14,'purple',.26)
  self.chamfer(0,d*.09,z+h*.76,w*.46,d*.47,h*.15,'coolgray',.26)
  self.chamfer(0,d*.09,z+h*.91,w*.35,d*.36,.14,'silver',.26)
  for a in (-1,1):
   x=a*w*.33;block(x,-d*.04,w*.27,d*.42,h*.35,'creamgray','purple',True);glazing(x,-d*.25,z+h*.10,w*.18,h*.14,3)
  glazing(0,-d*.22,z+h*.30,w*.31,h*.26,5)
  fascia(0,-d*.23,z+h*.61,w*.34,.15,'purple')
  steps(0,-d*.37,w*.23,d*.18)
  if near:
   for x in (-w*.14,w*.14):self.box(x,-d*.31,z+.12,.12,.12,h*.25,'silver')
 elif k=='airport':
  # Original civilian passenger concourse facade; no flight or security infrastructure, controls or functional engineering.
  self.chamfer(0,d*.12,z,w*.61,d*.60,h*.57,'whitewash',.15)
  self.chamfer(0,d*.12,z+h*.57,w*.64,d*.63,.16,'silver',.15)
  self.vault(0,d*.12,z+h*.60,w*.64,d*.63,h*.18,'coolgray')
  # Two separate angled-looking stepped concourse wings and broad entrance canopy.
  block(-w*.36,d*.05,w*.24,d*.38,h*.39,'silver','blue',True)
  block(w*.36,d*.05,w*.24,d*.38,h*.39,'silver','blue',True)
  glazing(0,-d*.19,z+h*.13,w*.53,h*.34,12)
  for a in (-1,1):
   x=a*w*.36;glazing(x,-d*.15,z+h*.10,w*.17,h*.23,5)
   self.box(x,-d*.20,z+h*.28,w*.22,d*.20,.20,'silver')
   if near:
    for dx in (-.08,.08):self.box(x+w*dx,-d*.28,z,.17,.17,h*.28,'coolgray')
  self.box(0,-d*.28,z+h*.29,w*.42,d*.23,.22,'blue')
  self.box(0,-d*.28,z+h*.31,w*.44,d*.25,.13,'silver')
  if mid:
   for x in (-w*.185,-w*.065,w*.065,w*.185):self.box(x,-d*.36,z,.21,.21,h*.29,'coolgray')
  glazing(0,-d*.196,z+h*.46,w*.34,h*.09,6)
  plinth(0,-d*.385,w*.77,d*.19,'asphalt')
  if near:
   for x in (-w*.37,-w*.20,0,w*.20,w*.37):self.box(x,-d*.395,z+.05,w*.10,.075,.029,'white')
   for x in (-w*.44,w*.44):tree(x,-d*.35,h*.18)
  steps(0,-d*.29,w*.27,d*.09);bollards(0,-d*.45,w*.72,6)
 elif k=='coldchain':
  # Large elongated insulating facade, sawtooth-like roof silhouette and covered dispatch bays.
  block(-w*.07,d*.10,w*.81,d*.64,h*.48,'whitewash','teal')
  self.box(-w*.07,d*.10,z+h*.48,w*.83,d*.66,.18,'silver')
  # Tall recessed center clerestory and offset cold storage volume are distinct from ordinary factories.
  block(-w*.10,d*.25,w*.60,d*.27,h*.70,'creamgray','coolgray',True)
  glazing(-w*.10,d*.104,z+h*.57,w*.45,h*.09,6)
  self.box(-w*.08,-d*.22,z+h*.33,w*.74,d*.18,.18,'teal')
  self.box(-w*.08,-d*.22,z+h*.35,w*.75,d*.19,.13,'silver')
  for j in range(4 if mid else 2):
   nn=4 if mid else 2;x=-w*.36+j*w*.59/max(1,nn-1);door(x,-d*.225,w*.125,h*.26,'coolgray')
   if near:
    self.box(x,-d*.32,z,.14,.14,h*.34,'silver');self.box(x,-d*.38,z+.045,w*.105,d*.13,.045,'warmgray')
  # Administrative entrance sits away from loading facade.
  block(w*.385,-d*.14,w*.17,d*.27,h*.33,'navy','teal',True)
  glazing(w*.385,-d*.28,z+h*.11,w*.12,h*.16,3)
  plinth(-w*.09,-d*.40,w*.78,d*.17,'asphalt')
  if mid:
   for x in (-w*.30,-w*.10,w*.10):ventblock(x,d*.15,w*.12,d*.15,z+h*.72,.35)
  bollards(-w*.08,-d*.465,w*.70,5)
 else:raise ValueError(k)
 # Scale cues and facade weathering, reduced deliberately with LOD. No duplicate decorative mesh materials.
 if k not in ('maritime','lunar','forum') and mid:
  self.box(0,-d*.475,z+.005,w*.66,.065,.023,'warmgray')
  if near:
   for x in (-w*.43,w*.43):self.box(x,-d*.46,z+.055,.16,.16,.10,'silver')
Mesh.build=late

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
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT,'Late_Era_Exterior_Buildings_003.blend'),compress=True)
bpy.ops.object.select_all(action='DESELECT')
for obs in groups.values():
 for o in obs:
  if o['tier']!='MASTER':o.hide_set(False);o.select_set(True)
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT,'Late_Era_Exterior_Buildings_003.glb'),export_format='GLB',use_selection=True,export_extras=True,export_vertex_color='ACTIVE')
json.dump({'assets':rows,'asset_count':len(rows),'blender':bpy.app.version_string,'material':'single shared 512² original seamless surface atlas × vertex color; one material per building','art_scope':'Distinct inert civilian exterior visual shells; no operational designs, processes, interiors, or real-world engineering. Physical Android not measured.'},open(os.path.join(OUT,'manifest.json'),'w'),indent=2)
