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
('General hospital exterior','hospital','hospital',20,15,8,'white','teal'),
('Ambulance dispatch depot','ambulance','depot',11.2,8.5,4.3,'cream','red'),
('Garbage truck loading and transfer depot','garbage','transfer',15,11,5.2,'steel','green'),
('Emergency service vehicle depot','emergency','station',13,10,4.9,'brick','red'),
('Electric fleet charging depot','charging','charge',15,10,3.6,'steel','blue'),
('Council gathering shelter','council','circle',8,8,3.2,'wood','sand'),
('Schoolhouse with exterior yard','school','school',11.3,10,4.0,'cream','red'),
('Technical college campus exterior','college','college',18,14,7.7,'brick','blue'),
('University research campus exterior','university','university',20,16,7.3,'sand','red'),
('Bank and trade-finance office exterior','bank','bank',10.8,8.8,5.4,'sand','dark'),
('Mixed-use commercial and residential tower','mixed','tower',9.3,8.4,17.5,'cream','teal'),
('Advanced mega-skyscraper exterior','megatower','mega',13.4,12.5,27,'steel','blue'),
('High-rise emergency access and utility core exterior','utility','core',7.2,8.9,15.2,'steel','red'),
('Astronomical observation platform','astronomy','observatory',9.6,9.3,4.0,'sand','gold'),
('Data center exterior with cooling plant','data','data',17,12,5.5,'steel','blue'),
('Quantum research facility exterior','quantum','quantum',15,13,6.8,'white','teal'),
('Robotics maintenance and automation depot','robot','garage',13.5,10.4,5.5,'steel','orange'),
('Advanced materials research plant exterior','materials','materials',16.2,12.1,6.0,'white','blue'),
('Rural postal and courier sorting office','postal','postal',7.8,6.7,3.6,'brick','red'),
('Bonded customs warehouse exterior','customs','customs',14.7,10.6,5.2,'brick','blue'),
('Municipal road maintenance yard','roads','roads',13.7,10.2,4.2,'steel','orange'),
('Industrial calibration and metrology laboratory exterior','metrology','metrology',10.4,8.7,4.1,'cream','steel'),
('Automated warehouse robot charging depot','robotcharge','robotcharge',12.4,9.2,4.5,'steel','teal'),
('Fictional veterinary and ecology research station','ecology','ecology',14.0,12,5.5,'sand','green')]
def civic_build(self,s):
 name,kind,form,w,d,h,wall,trim=s;z=.24;y=-d*.5;near=self.l<=1;mid=self.l<=2
 self.box(0,0,0,w+.30,d+.30,.24,'earth')
 def shell(x,y0,ww,dd,hh,roof='flat',c=wall,rc=trim,base=z):
  self.box(x,y0,base,ww,dd,hh,c)
  if roof=='gable':self.gable(x,y0,base+hh,ww+.25,dd+.25,hh*.19,rc)
  elif roof=='hip':self.hip(x,y0,base+hh,ww+.25,dd+.25,hh*.14,rc)
  else:self.box(x,y0,base+hh,ww+.22,dd+.22,.18,rc)
 def windowgrid(x,y0,span,hh,n,m,bottom,fr=trim):
  if not mid:return
  nn=n if near else max(2,n//2);mm=m if near else max(1,m//2)
  for j in range(mm):
   for k in range(nn):
    self.window(x-span*.5+(k+.5)*span/nn,y0,bottom+(j+.12)*hh/mm,span/nn*.62,hh/mm*.48,fr,near)
 def cross(x,y0,zz,size):
  self.box(x,y0,zz,size,.13,size*.28,'red');self.box(x,y0-.015,zz-size*.36,size*.28,.15,size,'red')
 def door(x,y0,ww,hh,col='wood'):
  self.box(x,y0,z+.04,ww,.15,hh,col)
 def porch(x,y0,ww,dd,hh,roof='flat'):
  self.box(x,y0,z+.04,ww,dd,.19,'sand')
  for a in (-1,1):self.box(x+a*ww*.41,y0-dd*.36,z+.21,.21,.22,hh,'cream')
  if roof=='gable':self.gable(x,y0,z+hh,ww+.18,dd+.18,.39,trim)
  else:self.box(x,y0,z+hh,ww+.15,dd+.16,.18,trim)
 def yardposts(ww,yy,end=1):
  if mid:
   for i in range(5 if near else 3): self.box(-ww*.45+i*ww*.90/(4 if near else 2),yy,z,.12,.13,1.1,'wood')
 if form=='hospital':
  shell(-w*.20,.38,w*.43,d*.81,h*.63)
  shell(w*.24,.70,w*.43,d*.66,h)
  shell(0,y+.92,w*.30,1.65,h*.36,'flat','cream','teal')
  porch(0,y+.05,w*.38,1.55,h*.36)
  door(0,y+.38,w*.17,2.3,'glass');cross(0,y+.05,z+h*.39,.78)
  windowgrid(-w*.20,.38-d*.405-.06,w*.37,h*.59,4,3,z+1.1);windowgrid(w*.24,.70-d*.33-.06,w*.35,h*.84,4,5,z+.91)
  if mid:
   for a in (-1,1):self.vent(w*.24+a*w*.11, d*.18,z+h+.18,1.25,1.02,.7)
 elif form=='depot':
  shell(-w*.18,.3,w*.55,d*.82,h,'flat','cream','red')
  shell(w*.29,.48,w*.38,d*.75,h*.68,'flat','steel','red')
  for a in (-1,1):self.loading(-w*.18+a*w*.15,.3-d*.41-.05,z,w*.21,h*.72,'silver')
  cross(w*.28,.48-d*.375-.10,z+h*.52,.70)
  if mid:self.window(w*.27,.48-d*.375-.06,z+.6,1.2,1.25,'red')
 elif form=='transfer':
  shell(-w*.15,.55,w*.62,d*.72,h,'gable')
  self.box(w*.30,0,z,w*.28,d*.82,.22,'sand')
  self.box(w*.44,.07,z,.18,d*.84,1.8,'steel')
  for j in range(3 if near else 2):self.crate(w*.29,y+.75+j*d*.28,z+.23,w*.22,d*.23,.88,'green')
  self.loading(-w*.15,.55-d*.36-.06,z,2.5,2.3,'steel')
  if mid:self.vent(-w*.29,d*.20,z+h*1.08,1.25,1.1,.6)
 elif form=='station':
  shell(-w*.05,.3,w*.84,d*.81,h*.75,'gable','brick','red')
  shell(w*.30,d*.26,w*.23,d*.24,h*1.32,'flat','brick','dark')
  for k in range(3):self.loading(-w*.30+k*w*.28,.30-d*.405-.07,z,w*.21,h*.52,'red')
  if mid:windowgrid(w*.30,d*.14,w*.18,h*.48,2,2,z+h*.76)
 elif form=='charge':
  shell(0,d*.26,w*.91,d*.36,h*.7,'flat','steel','blue')
  self.box(0,y+.72,z+h*.83,w*.89,d*.23,.18,'blue')
  for k in range(4):
   x=-w*.37+k*w*.245;self.box(x,y+.72,z,.16,.16,h*.83,'steel')
   if mid:self.box(x+.28,y+.92,z,.4,.38,.83,'blue');self.box(x+.28,y+.7,z+.57,.25,.06,.19,'black')
  if near:
   for k in range(3):self.box(-w*.27+k*w*.27,y+.55,z+.025,w*.19,.08,.015,'white')
 elif form=='circle':
  self.cyl(0,0,z,w*.46,.19,'wood',segments=10)
  n=8 if near else 6 if mid else 5
  for i in range(n):
   theta=2*pi*i/n
   self.box(cos(theta)*w*.38,sin(theta)*w*.38,z+.19,.18,.18,h*.76-.19,'wood')
  self.cyl(0,0,z+h*.76,w*.48,.82,'sand',r2=.30,segments=n)
  self.cyl(0,0,z+h*.76+.82,.28,.2,'wood',segments=n)
  if near:
   for i in range(n):
    a=2*pi*i/n;self.beam(cos(a)*w*.45,sin(a)*w*.45,z+h*.74,0,0,z+h*.76+.82,.08,'wood')
 elif form=='school':
  shell(0,d*.19,w*.80,d*.53,h,'gable','cream','red')
  porch(0,-d*.14,w*.29,.9,h*.58,'gable');door(0,-d*.125,w*.19,2.03)
  windowgrid(-w*.23,-d*.075,w*.28,h*.49,2,1,z+1.25)
  windowgrid(w*.23,-d*.075,w*.28,h*.49,2,1,z+1.25)
  self.box(0,y+.7,z+.011,w*.73,d*.18,.08,'sand')
  if mid:yardposts(w,y+.18);self.box(-w*.31,y+.63,z,.13,.13,2.85,'wood');self.box(-w*.13,y+.63,z+2.34,w*.29,.04,.48,'red')
 elif form=='college':
  shell(-w*.20,.28,w*.47,d*.78,h*.76,'flat','brick','blue')
  shell(w*.26,d*.13,w*.40,d*.67,h,'flat','cream','blue')
  shell(0,y+.88,w*.27,1.45,h*.36,'flat','steel','blue')
  windowgrid(-w*.20,.28-d*.39-.06,w*.40,h*.60,4,3,z+1.1);windowgrid(w*.26,d*.13-d*.335-.06,w*.34,h*.86,4,4,z+.82)
  door(0,y+.19,w*.18,2.3,'glass')
 elif form=='university':
  shell(0,d*.23,w*.89,d*.37,h*.70,'gable','sand','red')
  for a in (-1,1):
   shell(a*w*.35,-d*.05,w*.24,d*.61,h*.51,'hip','cream','red')
   windowgrid(a*w*.35,-d*.355-.06,w*.21,h*.44,3,2,z+.8)
  shell(0,d*.05,w*.25,d*.25,h*.89,'hip','sand','dark')
  porch(0,-d*.09,w*.27,1.15,h*.34,'gable')
  self.box(0,y+d*.25,z+.02,w*.31,d*.18,.075,'sand')
  if mid:self.cyl(0,y+d*.20,z+.1,.71,.3,'sand');self.cyl(0,y+d*.20,z+.4,.58,.06,'teal')
 elif form=='bank':
  shell(0,.35,w*.86,d*.74,h,'hip','sand','dark')
  self.box(0,y+.35,z+.02,w*.70,1.02,.21,'sand');self.gable(0,y+.35,z+h*.79,w*.78,1.35,.78,'cream')
  n=5 if near else 3
  for i in range(n):self.cyl(-w*.32+i*w*.64/(n-1),y+.22,z+.20,.15,h*.77,'cream')
  door(0,y+.75,w*.22,2.45,'dark')
  if mid:
   for a in (-1,1):self.window(a*w*.29,y+.56,z+1.45,.83,1.37,'dark')
 elif form=='tower':
  shell(0,.15,w*.89,d*.82,h*.20,'flat','steel','teal')
  shell(-w*.03,.35,w*.69,d*.67,h*.78,'flat','cream','glass',base=z+h*.20)
  self.box(0,.15-d*.41-.06,z+.12,w*.80,.17,2.7,'glass')
  windowgrid(0,.35-d*.335-.06,w*.62,h*.70,4,10,z+h*.23,'teal')
  if mid:
   for k in range(8 if near else 4):
    zz=z+h*.24+(k+.40)*h*.70/(8 if near else 4);self.box(w*.322,.35,zz,.16,d*.57,.19,'glass')
  if near:
   for i in range(5):self.box(-w*.31+i*w*.155,(.15-d*.41-.15),z+.1,.105,.10,2.83,'steel')
 elif form=='mega':
  shell(0,.1,w*.90,d*.81,h*.12,'flat','steel','blue')
  shell(0,.25,w*.72,d*.66,h*.42,'flat','glass','silver',base=z+h*.12)
  shell(-w*.08,.4,w*.49,d*.47,h*.26,'flat','glass','steel',base=z+h*.54)
  shell(-w*.15,.5,w*.27,d*.31,h*.14,'flat','steel','blue',base=z+h*.80)
  self.box(-w*.15,.5,z+h*.94,.12,.12,h*.08,'steel')
  if mid:
   for k in range(8 if near else 4):
    zz=z+h*.14+(k+.5)*h*.39/(8 if near else 4);self.box(0,.25,zz,w*.73,d*.67,.10,'silver')
   for k in range(5 if near else 3):
    zz=z+h*.55+(k+.5)*h*.24/(5 if near else 3);self.box(-w*.08,.4,zz,w*.50,d*.48,.10,'silver')
 elif form=='core':
  shell(-w*.03,.3,w*.63,d*.78,h,'flat','steel','red')
  shell(w*.35,.47,w*.27,d*.59,h*.89,'flat','dark','red')
  for j in range(4):
   zz=z+h*.10+j*h*.20;self.box(w*.34,.20,zz,w*.23,d*.60,.23,'red')
  if mid:windowgrid(-w*.1,.3-d*.39-.06,w*.44,h*.81,2,7,z+1.0,'steel')
 elif form=='observatory':
  self.cyl(0,0,z,w*.43,.36,'sand',segments=12 if near else 8 if mid else 6)
  self.cyl(0,0,z+.36,w*.32,h*.66,'sand',segments=12 if near else 8 if mid else 6)
  self.cyl(0,0,z+h*.66+.36,w*.34,.16,'gold',segments=12 if near else 8 if mid else 6)
  self.cyl(0,0,z+h*.66+.52,w*.34,h*.31,'cream',r2=.18,segments=12 if near else 8 if mid else 6)
  self.box(.1,y+.78,z+.10,w*.29,1.26,.13,'sand')
  self.box(0,-w*.32,z+.37,w*.12,.11,1.28,'wood')
  if mid:
   for a in (-1,1):self.box(a*w*.26,-w*.28,z+.1,.12,.12,.72,'wood')
 elif form=='data':
  shell(-w*.11,.32,w*.71,d*.80,h,'flat','steel','blue')
  shell(w*.35,.36,w*.24,d*.69,h*.64,'flat','white','silver')
  for j in range(3):self.vent(-w*.30+j*w*.24,d*.05,z+h+.18,w*.14,d*.27,.56)
  self.loading(-w*.16,.32-d*.40-.06,z,2.15,2.25,'steel')
  if mid:
   for j in range(4 if near else 2):self.vent(w*.35,y+.78+j*d*.19,z,.98,.85,h*.48,'white')
 elif form=='quantum':
  self.cyl(-w*.09,.35,z,w*.33,h*.68,'white',segments=12 if near else 8 if mid else 6)
  self.cyl(-w*.09,.35,z+h*.68,w*.35,.32,'teal',segments=12 if near else 8 if mid else 6)
  self.cyl(-w*.09,.35,z+h*.68+.32,w*.31,h*.29,'glass',.55,segments=12 if near else 8 if mid else 6)
  shell(w*.34,.55,w*.24,d*.54,h*.62,'flat','steel','teal')
  shell(-w*.09,-d*.28,w*.32,d*.21,h*.31,'flat','cream','teal')
  if mid:
   self.box(-w*.09,-d*.39,z+.05,w*.19,.12,h*.26,'glass')
   for a in (-1,1):self.vent(w*.34,a*d*.11,z+h*.62+.18,.98,.78,.54)
 elif form=='garage':
  shell(0,.40,w*.87,d*.76,h,'flat','steel','orange')
  shell(w*.34,y+.72,w*.24,1.3,h*.56,'flat','cream','orange')
  for a in (-1,0):self.loading(a*w*.28,.4-d*.38-.06,z,2.35,2.7,'steel')
  self.box(-w*.20,.4-d*.38-.08,z+h*.75,w*.61,.11,.38,'orange')
  if mid:
   for j in range(3):self.box(-w*.30+j*w*.20,y+.19,z+.04,.24,.35,.65,'steel')
 elif form=='materials':
  shell(-w*.18,.3,w*.54,d*.80,h*.75,'flat','white','blue')
  shell(w*.24,.42,w*.33,d*.76,h,'flat','steel','teal')
  self.cyl(w*.43,d*.26,z,.51,h*.93,'silver')
  if mid:
   windowgrid(-w*.18,.3-d*.40-.06,w*.46,h*.58,4,2,z+.6,'teal')
   self.loading(w*.24,.42-d*.38-.06,z,2.05,2.3,'steel')
   self.vent(w*.24,d*.16,z+h+.18,1.35,1.12,.65)
 elif form=='postal':
  shell(0,.4,w*.86,d*.74,h,'gable','brick','red')
  porch(0,y+.7,w*.37,1.0,h*.61)
  door(0,y+.8,w*.19,1.9)
  if mid:
   for a in (-1,1):self.window(a*w*.27,.4-d*.37-.06,z+1.2,1.1,.85,'red')
   self.box(-w*.31,y+.21,z,.42,.44,.85,'red');self.box(-w*.31,y+.21,z+.82,.45,.47,.11,'dark')
 elif form=='customs':
  shell(0,.45,w*.87,d*.76,h,'hip','brick','blue')
  shell(-w*.35,y+.65,w*.21,1.3,h*.57,'flat','cream','blue')
  for i in range(2):self.loading(-w*.12+i*w*.35,.45-d*.38-.06,z,2.15,2.18,'steel')
  if mid:
   self.box(w*.46,y+.20,z,.17,.17,1.79,'steel');self.box(w*.36,y+.20,z+1.60,w*.26,.09,.11,'red')
 elif form=='roads':
  shell(-w*.16,d*.22,w*.56,d*.53,h,'gable','steel','orange')
  self.loading(-w*.16,-d*.04,z,2.15,2.5,'steel')
  self.box(w*.29,0,z,w*.29,d*.73,.18,'sand')
  if mid:
   for j in range(3):self.hip(w*.30,y+.8+j*d*.25,z+.18,w*.21,d*.18,.58,'earth' if j==0 else 'sand')
   self.box(-w*.35,y+.55,z,.18,.18,1.3,'orange')
 elif form=='metrology':
  shell(-w*.12,.35,w*.66,d*.79,h,'flat','cream','steel')
  shell(w*.33,.5,w*.26,d*.67,h*.70,'flat','steel','teal')
  windowgrid(-w*.12,.35-d*.395-.06,w*.55,h*.65,4,2,z+.54,'steel')
  if mid:self.box(w*.33,.50-d*.335-.06,z,.90,.18,2.0,'steel');self.vent(-w*.28,.45,z+h+.18,1.08,.96,.52)
 elif form=='robotcharge':
  shell(0,.4,w*.88,d*.78,h,'flat','steel','teal')
  self.box(0,.4-d*.39-.47,z+h*.54,w*.81,1.1,.18,'teal')
  for i in range(4):
   x=-w*.33+i*w*.22;self.loading(x,.4-d*.39-.06,z,1.15,h*.48,'silver')
   if mid:self.box(x,y+.08,z,.27,.29,.79,'teal')
  if near:
   for i in range(4):self.box(-w*.33+i*w*.22,y-.01,z+.02,.68,.075,.03,'white')
 elif form=='ecology':
  shell(-w*.17,.37,w*.58,d*.76,h,'hip','sand','green')
  shell(w*.31,.36,w*.29,d*.68,h*.56,'flat','wood','green')
  self.box(w*.32,y+.66,z,w*.32,.90,.2,'sand')
  if mid:
   self.window(-w*.18,.37-d*.38-.06,z+1.22,1.9,1.3,'wood')
   for a in (-1,1):self.box(w*.31+a*w*.12,y+.58,z+.2,.14,.14,.86,'wood')
   for i in range(3):self.cyl(-w*.37+i*.6,y+.30,z,.24,.40,'clay',.19);self.cyl(-w*.37+i*.6,y+.30,z+.40,.19,.16,'leaf',.10)
  else:self.box(-w*.17,y+.6,z,.73,.12,1.9,'wood')
 if near and form not in ('circle','observatory'):
  self.box(0,y+.12,z+.02,w*.41,.17,.06,'sand')
 if self.l==0:
  for i in range(4):self.box(-w*.26+i*w*.17,y+.15,z+.02,.065,.25,.045,'sand')
Mesh.beam=beam;Mesh.vent=vent;Mesh.tank=tank;Mesh.loading=loading;Mesh.crate=crate;Mesh.build=civic_build

mat=bpy.data.materials.new('OriginFall Exterior Facade Palette');mat.use_nodes=True
n=mat.node_tree.nodes.new('ShaderNodeVertexColor');n.layer_name='FacadeTint';p=mat.node_tree.nodes.get('Principled BSDF');mat.node_tree.links.new(n.outputs['Color'],p.inputs['Base Color']);p.inputs['Roughness'].default_value=.8
scene=bpy.context.scene;scene.render.engine='BLENDER_WORKBENCH';scene.display.shading.light='STUDIO';scene.display.shading.color_type='VERTEX';scene.display.shading.show_shadows=True;scene.display.shading.show_cavity=True;scene.display.shading.cavity_type='BOTH';scene.display.shading.background_type='WORLD';scene.world.color=(.09,.09,.09);scene.render.film_transparent=True
scene.render.image_settings.file_format='PNG';scene.render.resolution_percentage=100
bpy.ops.object.camera_add();cam=bpy.context.object;cam.data.type='ORTHO';scene.camera=cam
groups={};rows=[]
for i,s in enumerate(specs,39):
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
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT,'Priority_Civic_003.blend'),compress=True)
bpy.ops.object.select_all(action='DESELECT')
for obs in groups.values():
 for o in obs:
  if o['tier']!='MASTER':o.hide_set(False);o.select_set(True)
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT,'Priority_Civic_003.glb'),export_format='GLB',use_selection=True,export_extras=True,export_vertex_color='ACTIVE')
json.dump({'assets':rows,'asset_count':len(rows),'blender':bpy.app.version_string,'material':'single vertex color opaque, no textures'},open(os.path.join(OUT,'manifest.json'),'w'),indent=2)
