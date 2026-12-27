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
specs=[
('Turkey range shelter','turkey','range',8.2,6.0,2.7,'wood','green'),
('Turkey breeding and nesting paddock','turkeynest','nest',9.3,7.0,2.4,'wood','clay'),
('Quail multi-tier rearing enclosure','quail','quail',5.0,4.0,2.4,'wood','steel'),
('Guinea fowl roost and shelter','guinea','roost',5.5,4.3,2.7,'wood','sand'),
('Pigeon loft and nesting tower','pigeon','loft',3.8,3.6,3.5,'wood','red'),
('Peafowl aviary and display habitat','peafowl','aviary',8.2,6.8,3.6,'wood','teal'),
('Ostrich fenced paddock and shade','ostrich','largepen',12.0,10,3.0,'wood','sand'),
('Mobile pasture poultry tractor coop','tractor','mobile',4.0,3.0,2.1,'wood','green'),
('Chick brooder heat shelter','chick','brooder',4.6,3.9,2.1,'wood','orange'),
('Poultry quarantine isolation pen','quarantine','isolation',6.8,5.8,2.3,'wood','white'),
('Predator-resistant run and mesh fencing','predator','secure',7.2,5.8,2.4,'wood','steel'),
('Poultry dust-bath and enrichment station','dust','dust',4.9,4.3,1.8,'wood','sand'),
('Rotational grazing paddock','rotation','rotational',12.2,10.2,1.8,'wood','green'),
('Shearing and wool sorting yard','shearing','sorting',8.5,6.5,2.7,'wood','cream'),
('Veterinary field clinic exterior','vet','clinic',7.1,5.6,3.1,'cream','teal'),
('Livestock market pen and inspection gate','marketpen','inspection',9.8,7.9,2.6,'wood','red'),
('Greenhouse exterior','greenhouse','greenhouse',8.5,5.9,3.3,'steel','glass'),
('Protected vegetable polytunnel','polytunnel','tunnel',7.3,4.4,2.5,'steel','cream'),
('Orchard nursery','orchard','nursery',8.8,6.8,2.1,'wood','leaf'),
('Threshing and winnowing yard','thresh','thresh',8.8,7.6,2.5,'wood','sand'),
('Lumber seasoning yard','lumber','lumber',9.4,7.0,2.7,'wood','dark')]
def farm_build(self,s):
 name,kind,form,w,d,h,wall,trim=s;z=.16;y=-d/2;near=self.l<=1;mid=self.l<=2
 self.box(0,0,0,w+.25,d+.25,.16,'green' if form in ('range','largepen','rotational','aviary','isolation') else 'earth')
 def shelter(x,yy,ww,dd,hh,c='wood',rc=trim,roof='gable',openfront=False):
  if openfront:
   self.box(x,yy+dd*.40,z,ww,dd*.2,hh,c)
   for a in (-1,1):self.box(x+a*ww*.43,yy-dd*.44,z,.14,.16,hh,c)
  else:self.box(x,yy,z,ww,dd,hh,c)
  if roof=='gable':self.gable(x,yy,z+hh,ww+.25,dd+.28,hh*.31,rc)
  elif roof=='hip':self.hip(x,yy,z+hh,ww+.25,dd+.28,hh*.23,rc)
  else:self.box(x,yy,z+hh,ww+.25,dd+.28,.17,rc)
 def fence(x,yy,ww,dd,hh,n=5,mesh=False,c='wood'):
  N=n if near else max(2,n//2)
  for a in (-1,1):
   self.box(x,yy+a*dd*.5,z+hh*.65,ww,.12,.14,c)
   self.box(x+a*ww*.5,yy,z+hh*.65,.12,dd,.14,c)
   if near:
    self.box(x,yy+a*dd*.5,z+hh*.24,ww,.07,.09,c);self.box(x+a*ww*.5,yy,z+hh*.24,.07,dd,.09,c)
   for i in range(N):
    self.box(x-ww*.5+i*ww/(N-1),yy+a*dd*.5,z,.14,.14,hh,c)
    self.box(x+a*ww*.5,yy-dd*.5+i*dd/(N-1),z,.14,.14,hh,c)
   if mesh and near:
    nn=max(6,int(ww*1.3))
    for i in range(nn):
     self.box(x-ww*.48+i*ww*.96/(nn-1),yy+a*dd*.5,z+.1,.024,.04,hh*.80,'steel')
    for i in range(max(6,int(dd))):
     self.box(x+a*ww*.5,yy-dd*.48+i*dd*.96/(max(6,int(dd))-1),z+.1,.04,.024,hh*.80,'steel')
 def feeder(x,yy,ww=.9,dd=.4):
  self.box(x,yy,z,ww,dd,.15,'wood');self.box(x,yy,z+.15,ww*.87,dd*.8,.06,'gold')
 def nest(x,yy,ww=.65,dd=.50):
  self.box(x,yy,z,ww,dd,.22,'wood');self.box(x,yy+dd*.23,z+.22,ww,dd*.13,.37,'wood')
  self.box(x,yy,z+.22,ww*.77,dd*.70,.05,'sand')
 def gdoor(x,yy,ww,hh):self.box(x,yy,z,ww,.11,hh,'dark')
 if form=='range':
  shelter(0,d*.21,w*.84,d*.41,h,'wood','green',openfront=True)
  fence(0,-d*.10,w*.90,d*.66,h*.38,5)
  if mid:
   for a in (-1,1):feeder(a*w*.23,y+.59)
 elif form=='nest':
  shelter(-w*.23,d*.21,w*.39,d*.39,h,'wood','clay')
  shelter(w*.23,d*.21,w*.39,d*.39,h*.83,'wood','sand')
  for a in (-1,1):self.box(a*w*.23,d*.015-.05,z+.02,.43,.11,.64,'dark')
  for a in (-1,1):
   fence(a*w*.24,-d*.13,w*.44,d*.48,h*.43,4)
   if mid:nest(a*w*.24,-d*.06)
 elif form=='quail':
  self.box(0,.15,z,w*.80,d*.70,.25,'wood')
  for a in (-1,1):
   for j in range(3):
    self.box(a*w*.22,.2,z+.30+j*.58,w*.39,d*.61,.10,'wood')
    self.box(a*w*.22,-d*.10,z+.40+j*.58,w*.39,.11,.46,'dark')
    if near:
     for k in range(5):self.box(a*w*.22-w*.17+k*w*.085,-d*.17,z+.40+j*.58,.035,.065,.46,'steel')
  for a in (-1,1):self.box(a*w*.41,.17,z,.13,.14,h,'wood')
  self.gable(0,.15,z+h,w*.90,d*.78,.56,'steel')
 elif form=='roost':
  shelter(0,d*.24,w*.52,d*.42,h,'wood','sand',openfront=True)
  fence(0,-d*.08,w*.87,d*.70,h*.46,4)
  if mid:
   for a in (-1,1):
    self.box(a*w*.25,-d*.12,z,.14,.14,h*.65,'wood')
   self.box(0,-d*.12,z+h*.49,w*.58,.12,.11,'wood')
   self.box(0,-d*.12,z+h*.66,w*.58,.12,.11,'wood')
 elif form=='loft':
  for a in (-1,1):
   for b in (-1,1):self.box(a*w*.23,b*d*.22,z,.18,.18,h*.60,'wood')
  self.box(0,0,z+h*.59,w*.54,d*.58,h*.34,'wood');self.gable(0,0,z+h*.93,w*.67,d*.70,.53,'red')
  if mid:
   for i in range(3 if near else 2):self.box(-w*.16+i*w*.16,-d*.30,z+h*.66,.16,.08,.22,'dark')
   self.box(0,-d*.32,z+h*.62,w*.51,.29,.12,'wood')
 elif form=='aviary':
  shelter(-w*.25,d*.22,w*.33,d*.36,h*.69,'wood','teal')
  fence(0,0,w*.89,d*.83,h*.86,6,True,'steel')
  self.hip(0,0,z+h*.86,w*.92,d*.86,.82,'teal')
  if mid:
   for a in (-1,1):self.box(a*w*.40,0,z+h*.45,.10,d*.79,.10,'steel')
  if mid:self.box(w*.19,-d*.07,z,.13,.13,h*.54,'wood');self.box(w*.19,-d*.07,z+h*.54,w*.35,.10,.12,'wood')
 elif form=='largepen':
  shelter(w*.20,d*.24,w*.45,d*.38,h,'wood','sand',openfront=True)
  fence(0,0,w*.90,d*.86,h*.63,6)
  if mid:
   self.box(-w*.22,-d*.14,z,.22,.22,.95,'wood');feeder(-w*.22,-d*.28,1.5,.55)
 elif form=='mobile':
  self.box(0,0,z+.25,w*.78,d*.76,.16,'wood')
  shelter(-w*.24,.15,w*.36,d*.64,h*.73,'wood','green')
  fence(w*.16,0,w*.48,d*.71,h*.60,4,True)
  self.gable(w*.13,0,z+h*.6,w*.51,d*.75,.46,'green')
  # Axle/wheel visual is abstract: wheels are upright rectangular-sided disks in xz plane.
  for a in (-1,1):
   n=8 if near else 6;r=.25;verts=[]
   for yy in (a*d*.37-.08,a*d*.37+.08):
    for i in range(n):verts.append((-w*.29+r*cos(i*2*pi/n),yy,z+.25+r*sin(i*2*pi/n)))
   self.poly(verts,[tuple(range(n)),tuple(range(n,2*n))[::-1]]+[(i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n)],'black')
 elif form=='brooder':
  shelter(0,.3,w*.82,d*.74,h,'wood','orange',roof='hip')
  gdoor(0,.3-d*.37-.06,.63,1.27)
  if mid:
   self.window(-w*.23,.3-d*.37-.05,z+.75,.75,.61,'wood')
   self.box(w*.23,.3-d*.37-.17,z+.69,.37,.19,.48,'orange')
 elif form=='isolation':
  shelter(0,d*.19,w*.58,d*.43,h,'wood','white',roof='flat')
  fence(0,-d*.14,w*.90,d*.58,h*.70,5,True)
  self.box(0,y+.19,z,w*.32,.10,h*.67,'white')
  if near:self.box(0,y+.12,z+h*.52,.48,.05,.10,'green');self.box(0,y+.10,z+h*.44,.10,.06,.48,'green')
 elif form=='secure':
  fence(0,0,w*.90,d*.84,h*.87,6,True,'steel')
  self.gable(0,0,z+h*.87,w*.93,d*.88,.58,'steel')
  shelter(-w*.28,d*.20,w*.30,d*.33,h*.54,'wood','dark')
  if mid:self.box(0,y+.33,z,w*.27,.09,h*.85,'steel')
 elif form=='dust':
  self.box(0,-d*.12,z,w*.74,d*.48,.20,'sand')
  self.box(0,-d*.12,z+.20,w*.66,d*.40,.075,'clay')
  shelter(0,d*.22,w*.86,d*.35,h,'wood','sand',openfront=True)
  if near:
   for a in (-1,1):self.box(a*w*.22,y+.14,z,.12,.12,.68,'wood')
 elif form=='rotational':
  for j in range(2):
   fence((-1 if j==0 else 1)*w*.24,0,w*.44,d*.86,h*.74,5)
   self.box((-1 if j==0 else 1)*w*.24,0,z+.01,w*.42,d*.83,.03,'leaf' if j==0 else 'green')
  shelter(w*.24,d*.22,w*.30,d*.30,h,'wood','green',openfront=True)
  if mid:feeder(-w*.25,-d*.16,1.18,.49)
 elif form=='sorting':
  shelter(-w*.09,d*.21,w*.66,d*.40,h,'wood','cream',openfront=True)
  fence(w*.20,-d*.13,w*.48,d*.54,h*.48,4)
  if mid:
   for j in range(3):self.box(-w*.32,y+.58+j*.62,z,.70,.56,.48,'wood');self.box(-w*.32,y+.58+j*.62,z+.48,.63,.49,.15,'cream')
 elif form=='clinic':
  shelter(0,.27,w*.82,d*.73,h,'cream','teal',roof='hip')
  gdoor(-w*.11,.27-d*.365-.04,.83,1.95)
  if mid:
   self.window(w*.27,.27-d*.365-.05,z+1.10,.91,.71,'teal')
   self.box(w*.27,.27-d*.365-.17,z+h*.68,.52,.10,.12,'green');self.box(w*.27,.27-d*.365-.18,z+h*.52,.12,.09,.45,'green')
   fence(-w*.31,y+.35,w*.30,.79,.83,3)
 elif form=='inspection':
  shelter(w*.29,d*.23,w*.32,d*.35,h,'wood','red',openfront=True)
  for a in (-1,1):fence(a*w*.24,-d*.10,w*.44,d*.65,h*.50,4)
  self.box(0,y+.35,z,.17,.17,h*.75,'wood')
  if mid:self.box(0,y+.35,z+h*.73,w*.40,.12,.13,'red')
 elif form=='greenhouse':
  self.box(0,0,z,w*.88,d*.85,h*.65,(.26,.41,.42))
  self.gable(0,0,z+h*.65,w*.92,d*.88,h*.35,(.31,.43,.44))
  if mid:
   self.box(0,0,z+h-.02,.10,d*.89,.09,'steel')
   for i in range(4 if near else 2):
    yy=-d*.37+i*d*.74/(3 if near else 1)
    # narrow roof rib, not transparent geometry or indoor detail
    for a in (-1,1):
     for j in range(3):self.box(a*w*.14*(j+.5),yy,z+h-(j+.5)*h*.105,.09,.10,.09,'steel')
  for a in (-1,1):
   self.box(a*w*.45,0,z+h*.65,.12,d*.88,.12,'steel')
   for k in range(5 if near else 3):self.box(a*w*.45,-d*.4+k*d*.8/(4 if near else 2),z,.08,.08,h*.66,'steel')
  if mid:
   self.box(0,-d*.425-.08,z+.05,w*.23,.12,h*.59,'teal')
   for j in range(3 if near else 2):self.box(-w*.36+j*w*.36,-d*.43,z+.13,.08,.08,h*.53,'steel')
 elif form=='tunnel':
  n=10 if near else 6 if mid else 4;r=w*.43;v=[]
  for yy in (-d*.42,d*.42):
   for i in range(n+1):
    a=pi*i/n;v.append((r*cos(a),yy,z+h*.92*sin(a)))
  faces=[(i,i+1,i+n+2,i+n+1) for i in range(n)]
  faces += [tuple(range(n+1))[::-1],tuple(range(n+1,2*n+2))]
  self.poly(v,faces,'cream')
  if mid:
   self.box(0,-d*.43-.04,z,w*.23,.12,h*.65,'teal')
   for a in (-1,1):self.box(a*r,0,z,.08,d*.85,.12,'steel')
 elif form=='nursery':
  for a in (-1,1):
   self.box(a*w*.24,0,z,w*.36,d*.70,.21,'wood');self.box(a*w*.24,0,z+.21,w*.33,d*.65,.06,'earth')
   if mid:
    for j in range(4 if near else 2):
     self.cyl(a*w*.24,-d*.25+j*d*.16,z+.27,.11,.27,'clay',.14)
     self.cyl(a*w*.24,-d*.25+j*d*.16,z+.54,.05,.46,'wood',.025)
     self.cyl(a*w*.24,-d*.25+j*d*.16,z+.76,.16,.22,'leaf',.04)
     if near:
      for a2 in (-1,1):
       self.box(a*w*.24+a2*.10,-d*.25+j*d*.16,z+.73,.27,.08,.055,'leaf',a2*.5)
       self.box(a*w*.24,-d*.25+j*d*.16+a2*.10,z+.83,.08,.26,.055,'green',a2*.3)
  shelter(0,d*.32,w*.90,d*.26,h,'wood','leaf',openfront=True)
 elif form=='thresh':
  shelter(-w*.21,d*.24,w*.40,d*.36,h,'wood','sand',openfront=True)
  self.cyl(w*.18,-d*.12,z,w*.265,.10,'sand',segments=12 if near else 8)
  if mid:
   for j in range(3):
    self.box(w*.04+j*.54,-d*.15,z+.11,.53,.32,.08,'gold')
    if near:
     for k in range(4):self.box(w*.04+j*.54,-d*.28+k*.08,z+.19,.57,.035,.055,'sand')
   self.box(-w*.31,y+.52,z,w*.23,.42,.35,'wood')
 elif form=='lumber':
  shelter(0,d*.18,w*.82,d*.41,h,'wood','dark',openfront=True)
  for a in (-1,1):
   for j in range(4 if near else 2):self.box(a*w*.25,-d*.18,z+.13+j*.19,w*.35,d*.35,.15,'wood');self.box(a*w*.25,-d*.18,z+.29+j*.19,w*.39,.07,.04,'dark')
 if self.l<=2:self.box(0,y+.04,z+.01,w*.41,.14,.045,'sand')
 if self.l<=1:
  for j in range(4 if self.l==1 else 6):self.box(-w*.30+j*w*.6/(3 if self.l==1 else 5),y+.09,z+.05,.05,.12,.10,'wood')
 if self.l==0:
  for j in range(4):self.box(-w*.27+j*w*.18,y+.12,z+.015,.12,.10,.03,'sand')
Mesh.build=farm_build

mat=bpy.data.materials.new('OriginFall Exterior Facade Palette');mat.use_nodes=True
n=mat.node_tree.nodes.new('ShaderNodeVertexColor');n.layer_name='FacadeTint';p=mat.node_tree.nodes.get('Principled BSDF');mat.node_tree.links.new(n.outputs['Color'],p.inputs['Base Color']);p.inputs['Roughness'].default_value=.8
scene=bpy.context.scene;scene.render.engine='BLENDER_WORKBENCH';scene.display.shading.light='STUDIO';scene.display.shading.color_type='VERTEX';scene.display.shading.show_shadows=True;scene.display.shading.show_cavity=True;scene.display.shading.cavity_type='BOTH';scene.display.shading.background_type='WORLD';scene.world.color=(.09,.09,.09);scene.render.film_transparent=True
scene.render.image_settings.file_format='PNG';scene.render.resolution_percentage=100
bpy.ops.object.camera_add();cam=bpy.context.object;cam.data.type='ORTHO';scene.camera=cam
groups={};rows=[]
for i,s in enumerate(specs,92):
 id=f'PBL-{i:06d}';obs=[]
 for l,t in enumerate(('MASTER','R0','R1','R2')):
  m=Mesh(i*137,l);m.build(s);o=m.object(id+'_'+t,mat);o['stable_id']=id;o['name']=s[0];o['tier']=t;o['exterior_only']=True;o['pivot']='center at ground';o['collision']='visual art; simple collision proxy candidate, integration pending';obs.append(o)
  o.hide_render=True
 groups[id]=obs
 for o in obs:o.data.calc_loop_triangles()
 rows.append({'id':id,'name':s[0],'triangle_counts':{o['tier']:len(o.data.loop_triangles) for o in obs},'nominal_width_depth_m':[s[3],s[4]],'materials':1,'independent_nodes':True,'collision':'visual only; game integration pending'})
for id,obs in groups.items():
 o=obs[1];o.hide_render=False;o.hide_set(False)
 size=max(o.dimensions.x,o.dimensions.y,o.dimensions.z);center=Vector((0,0,o.dimensions.z*.40))
 cam.location=center+Vector((1,-1.5,1.2))*size*1.3;cam.rotation_euler=(center-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.ortho_scale=size*1.6
 scene.render.resolution_x=384;scene.render.resolution_y=384;scene.render.filepath=os.path.join(OUT,id+'_R0.png');bpy.ops.render.render(write_still=True);o.hide_render=True
for obs in groups.values():
 for o in obs:o.hide_set(o['tier']!='R0');o.hide_render=o['tier']!='R0'
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT,'Priority_Husbandry_005.blend'),compress=True)
bpy.ops.object.select_all(action='DESELECT')
for obs in groups.values():
 for o in obs:
  if o['tier']!='MASTER':o.hide_set(False);o.select_set(True)
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT,'Priority_Husbandry_005.glb'),export_format='GLB',use_selection=True,export_extras=True,export_vertex_color='ACTIVE')
json.dump({'assets':rows,'asset_count':len(rows),'blender':bpy.app.version_string,'material':'single vertex color opaque, no textures'},open(os.path.join(OUT,'manifest.json'),'w'),indent=2)
