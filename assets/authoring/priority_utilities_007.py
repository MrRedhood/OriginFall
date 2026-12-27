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
specs=[('Fire watch and response station', 'firewatch', 'watch', 7.4, 6.4, 5.6, 'wood', 'red'), ('Cement clinker works', 'cement', 'clinker', 16.5, 11.8, 7.1, 'steel', 'sand'), ('Concrete batching yard', 'concrete', 'batch', 12.0, 9.2, 5.6, 'steel', 'gold'), ('Glass furnace and annealing house', 'glassworks', 'glasshouse', 9.8, 7.4, 4.1, 'brick', 'dark'), ('Blast furnace and steelworks exterior', 'steelworks', 'mill', 16.0, 12.4, 8.2, 'steel', 'brick'), ('Metal scrap sorting yard', 'scrap', 'scrap', 11.4, 9.8, 3.5, 'steel', 'orange'), ('Biogas digester with generator', 'biogas', 'dome', 11.2, 8.8, 4.7, 'steel', 'green'), ('Recycling and material recovery yard', 'recycling', 'recycle', 14.2, 11.4, 5.0, 'cream', 'green'), ('Engineered landfill and leachate treatment exterior', 'landfill', 'landfill', 14.6, 12.0, 3.6, 'earth', 'steel'), ('Industrial hazardous-waste holding area', 'hazwaste', 'contain', 11.1, 9.0, 3.9, 'steel', 'orange'), ('Roadside caravan rest station', 'caravan', 'caravan', 11.4, 9.8, 3.2, 'sand', 'clay'), ('Telecommunications exchange and tower', 'telecom', 'telecom', 9.3, 7.8, 8.6, 'cream', 'steel'), ('Apartment block with service connections', 'apartment', 'apartment', 11.0, 9.0, 13.5, 'cream', 'blue'), ('District heating/cooling utility plant', 'heating', 'district', 15.0, 11.4, 5.7, 'steel', 'blue'), ('Building materials supply yard', 'materials', 'stockyard', 11.4, 9.6, 4.0, 'wood', 'sand'), ('Steel rolling and fabrication works', 'rolling', 'rolling', 15.4, 11.3, 6.2, 'steel', 'red'), ('Copper wire drawing works', 'copper', 'wire', 11.3, 8.7, 4.6, 'brick', 'orange'), ('Fertilizer blending plant', 'fertilizer', 'bulk', 12.9, 9.8, 5.2, 'steel', 'green'), ('Glass bottle and container factory', 'bottle', 'bottle', 13.1, 10.0, 5.2, 'brick', 'teal'), ('Flat glass sheet factory', 'flatglass', 'flatglass', 16.1, 11.8, 5.5, 'steel', 'teal'), ('Reinforced concrete component yard', 'precast', 'precast', 13.0, 10.5, 3.9, 'steel', 'sand'), ('Electronic circuit board assembly factory', 'circuit', 'assembly', 14.0, 10.4, 5.1, 'white', 'blue'), ('Battery cell manufacturing plant', 'battery', 'battery', 13.6, 10.7, 5.4, 'white', 'teal')]
ASSET_IDS=[134, 135, 136, 137, 138, 139, 140, 141, 142, 143, 144, 145, 146, 147, 148, 151, 152, 153, 154, 155, 156, 157, 158]
# Entirely exterior, decorative game infrastructure; no functional engineering plans, dimensions merely game scale.
def facility_build(self,s):
 name,k,f,w,d,h,wall,trim=s;z=.20;y=-d/2;near=self.l<=1;mid=self.l<=2
 self.box(0,0,0,w+.25,d+.25,.2,'earth')
 def shell(x,yy,ww,dd,hh,c=wall,r=trim,roof='flat'):
  self.box(x,yy,z,ww,dd,hh,c)
  if roof=='gable':self.gable(x,yy,z+hh,ww+.22,dd+.22,hh*.21,r)
  elif roof=='hip':self.hip(x,yy,z+hh,ww+.20,dd+.22,hh*.16,r)
  else:self.box(x,yy,z+hh,ww+.20,dd+.20,.16,r)
 def door(x,yy,ww,hh,c='dark'):self.box(x,yy,z,ww,.12,hh,c)
 def loading(x,yy,ww,hh,c='steel'):
  self.box(x,yy,z,ww,.12,hh,'dark');self.box(x,yy-.09,z+.06,ww*.91,.07,hh*.89,c)
  if near:
   for j in range(4):self.box(x,yy-.14,z+.14+j*hh*.18,ww*.88,.026,.05,'dark')
 def vent(x,yy,zz,ww,dd,hh,c='steel'):
  self.box(x,yy,zz,ww,dd,hh,c)
  if near:
   for j in range(4):self.box(x,yy-dd*.5-.025,zz+.05+(j+.5)*hh*.78/4,ww*.82,.05,.028,'dark')
 def windows(x,yy,ww,count,hh,zz):
  if mid:
   for i in range(count if near else max(1,count//2)):
    xx=x-ww*.5+(i+.5)*ww/(count if near else max(1,count//2))
    self.window(xx,yy,z+zz,ww/(count if near else max(1,count//2))*.65,hh,trim,near)
 def cylinder(x,yy,r,hh,c='silver',cap='steel'):
  self.cyl(x,yy,z,r,hh,c,segments=12 if near else 8 if mid else 6)
  self.cyl(x,yy,z+hh,r,.22,cap,r*.67,segments=12 if near else 8 if mid else 6)
 def fence(x,yy,ww,dd,hh,c='wood'):
  for a in (-1,1):
   self.box(x,yy+a*dd*.5,z+hh*.68,ww,.09,.10,c);self.box(x+a*ww*.5,yy,z+hh*.68,.09,dd,.10,c)
   if mid:
    for j in range(4 if near else 2):
     self.box(x-ww*.5+j*ww/(3 if near else 1),yy+a*dd*.5,z,.12,.12,hh,c)
     self.box(x+a*ww*.5,yy-dd*.5+j*dd/(3 if near else 1),z,.12,.12,hh,c)
 def stack(x,yy,hh,r=.17,c='brick'):
  self.cyl(x,yy,z,r,hh,c,r*.89,segments=8 if near else 6)
  self.cyl(x,yy,z+hh,r*1.14,.11,'dark',segments=8 if near else 6)
 def crate(x,yy,ww,dd,hh,c):
  self.box(x,yy,z,ww,dd,hh,c)
  if near:
   self.box(x-ww*.41,yy,z,.08,dd+.03,hh*.88,'dark')
   self.box(x+ww*.41,yy,z,.08,dd+.03,hh*.88,'dark')
 def canopy(x,yy,ww,dd,hh,c):
  for a in (-1,1):
   for b in (-1,1):self.box(x+a*ww*.44,yy+b*dd*.43,z,.14,.14,hh,'wood' if c=='sand' else 'steel')
  self.gable(x,yy,z+hh,ww+.2,dd+.2,.40,c)
 if f=='watch':
  shell(-w*.18,.32,w*.62,d*.68,h*.46,'wood','red','gable')
  for a in (-1,1):
   for b in (-1,1):self.box(w*.32+a*.55,.4+b*.53,z,.16,.16,h*.82,'wood')
  self.box(w*.32,.4,z+h*.78,1.44,1.46,.22,'wood')
  self.gable(w*.32,.4,z+h*.93,1.68,1.69,.45,'red')
  for a in (-1,1):self.box(w*.32+a*.59,.4,z+h*.81,.10,1.22,.10,'wood')
  door(-w*.18,.32-d*.34-.05,.80,1.7)
  if mid:self.cyl(w*.32,.4,z+h*.85,.19,.25,'gold',r2=.13,segments=8)
 elif f=='clinker':
  shell(-w*.18,.50,w*.55,d*.76,h*.67,'steel','sand','flat')
  shell(w*.24,.72,w*.31,d*.65,h,'sand','steel','flat')
  cylinder(w*.40,-d*.26,.69,h*.74,'steel');stack(w*.42,d*.23,h*1.20,.29,'steel')
  # Closed visual drum-like housing; not operational design or transport mechanisms.
  self.box(-w*.18,-d*.28,z,w*.43,d*.20,.27,'steel')
  self.box(-w*.18,-d*.28,z+.27,w*.40,d*.17,1.06,'silver')
  if mid:loading(-w*.18,.5-d*.38-.05,2.4,2.3);windows(-w*.15,.5-d*.38-.06,w*.45,4,.75,h*.43)
 elif f=='batch':
  self.box(-w*.14,.2,z,w*.48,d*.51,h*.42,'steel')
  for a in (-1,1):cylinder(w*.29,a*d*.24,.63,h*.87,'silver');self.box(w*.29,a*d*.24,z,.45,.45,.18,'steel')
  self.box(-w*.14,.2,z+h*.42,w*.51,d*.54,.22,'gold')
  for a in (-1,1):self.box(-w*.14+a*w*.18,-d*.25,z,.19,.22,h*.42,'steel')
  if mid:
   for i in range(3):self.box(-w*.31+i*w*.20,-d*.34,z,w*.17,d*.16,.52,['sand','earth','steel'][i])
 elif f=='glasshouse':
  shell(-w*.19,.25,w*.52,d*.81,h,'brick','dark','gable')
  shell(w*.29,.32,w*.32,d*.70,h*.58,'cream','teal','flat')
  stack(-w*.22,d*.30,h*1.36,.26,'brick')
  if mid:
   loading(w*.29,.32-d*.35-.05,1.65,1.8);windows(-w*.19,.25-d*.405-.05,w*.42,3,.75,.95)
   self.box(w*.31,-d*.20,z+.02,1.41,.48,.45,'glass')
 elif f=='mill':
  shell(-w*.19,.48,w*.52,d*.76,h*.68,'steel','brick','gable')
  shell(w*.17,.62,w*.26,d*.67,h,'brick','dark','flat')
  cylinder(w*.41,d*.19,.72,h*.87,'steel');stack(w*.42,-d*.21,h*1.20,.35,'brick')
  self.box(-w*.21,-d*.30,z,w*.42,d*.17,.33,'steel')
  if mid:
   for i in range(2):loading(-w*.30+i*w*.25,.48-d*.38-.05,2.05,2.7)
   self.vent if False else None
 elif f=='scrap':
  canopy(-w*.25,d*.24,w*.40,d*.32,h,'orange')
  fence(0,0,w*.91,d*.86,h*.45,'steel')
  for j in range(3):
   xx=-w*.27+j*w*.27
   self.box(xx,-d*.11,z,w*.24,d*.38,.19,'steel')
   if mid:
    for a in range(4 if near else 2):
     dx=(a%2-.5)*.8;dy=(a//2-.25)*.46
     self.box(xx+dx,-d*.11+dy,z+.20,.68,.44,.23,'steel' if j!=1 else 'orange',(a+1)*.31)
 elif f=='dome':
  # Decorative sealed biogas-looking exterior, no physical/chemical design details.
  rr=w*.24;x=-w*.18;yy=.25;n=12 if near else 8 if mid else 6
  self.cyl(x,yy,z,rr,h*.32,'steel',segments=n)
  levels=4 if near else 3 if mid else 2
  verts=[];faces=[]
  for i in range(levels+1):
   theta=i*pi/2/(levels+1);r=rr*cos(theta);zz=z+h*.32+h*.59*sin(theta)
   for j in range(n):verts.append((x+r*cos(j*2*pi/n),yy+r*sin(j*2*pi/n),zz))
  for i in range(levels):
   for j in range(n):faces.append((i*n+j,i*n+(j+1)%n,(i+1)*n+(j+1)%n,(i+1)*n+j))
  faces.append(tuple(range(levels*n,(levels+1)*n)))
  self.poly(verts,faces,'green')
  shell(w*.32,.27,w*.27,d*.58,h*.54,'steel','green','gable')
  door(w*.32,.27-d*.29-.04,.95,1.63)
  if mid:vent(w*.32,.24,z+h*.54+.13,.82,.75,.38)
 elif f=='recycle':
  shell(-w*.20,.5,w*.48,d*.74,h,'cream','green','saw' if False else 'gable')
  self.box(w*.31,0,z,w*.33,d*.81,.16,'sand')
  for j,c in enumerate(('green','blue','gold','steel')):
   crate(w*.31,-d*.31+j*d*.21,w*.25,d*.17,.73,c)
  loading(-w*.20,.5-d*.37-.05,2.06,2.3)
 elif f=='landfill':
  self.box(-w*.15,.40,z,w*.61,d*.70,.19,'sand')
  self.hip(-w*.15,.40,z+.19,w*.59,d*.66,h*.64,'earth')
  self.hip(-w*.15,.40,z+.19+h*.12,w*.42,d*.45,h*.56,'soil' if False else 'green')
  shell(w*.35,d*.25,w*.23,d*.31,h*.69,'steel','blue','flat')
  self.box(w*.30,-d*.24,z,w*.27,d*.22,.22,'steel');self.box(w*.30,-d*.24,z+.22,w*.23,d*.18,.06,'teal')
  fence(0,0,w*.88,d*.86,.78,'steel')
 elif f=='contain':
  shell(-w*.16,.34,w*.58,d*.78,h,'steel','orange','flat')
  self.box(w*.32,.21,z,w*.28,d*.73,.19,'sand')
  fence(w*.32,.21,w*.29,d*.74,h*.44,'steel')
  for j in range(3):
   cylinder(w*.32,-d*.24+j*d*.24,.37,h*.43,'steel','orange')
  loading(-w*.15,.34-d*.39-.06,1.82,2.1)
 elif f=='caravan':
  shell(0,d*.28,w*.85,d*.29,h,'sand','clay','hip')
  for a in (-1,1):shell(a*w*.35,0,w*.23,d*.59,h*.82,'sand','clay','gable')
  self.box(0,-d*.12,z+.01,w*.42,d*.35,.07,'sand')
  canopy(0,y+.85,w*.32,1.4,h*.64,'sand')
  if mid:
   self.cyl(0,-d*.08,z+.06,.49,.36,'sand',segments=8);self.cyl(0,-d*.08,z+.42,.38,.07,'teal',segments=8)
   for a in (-1,1):door(a*w*.35,-d*.295-.05,.76,1.72)
 elif f=='telecom':
  shell(-w*.14,.24,w*.62,d*.72,h*.35,'cream','blue','flat')
  # Stylized civilian mast tower exterior; inert silhouette only.
  n=4
  for corner in (-1,1):self.box(w*.32+corner*.45,d*.15,z,.16,.16,h,'steel')
  self.box(w*.32,d*.15,z+h*.86,1.20,.50,.25,'steel')
  self.box(w*.32,d*.15,z,.98,.70,.31,'steel')
  for j in range(3):self.box(w*.32,d*.15,z+h*.20+j*h*.24,1.0,.16,.11,'steel')
  if near:
   self.box(w*.32-.46,d*.15,z+h*.85,.14,.17,.92,'white');self.box(w*.32+.46,d*.15,z+h*.82,.14,.17,.81,'white')
   self.box(w*.32,d*.15,z+h*.55,.15,.15,h*.32,'steel',.3)
  door(-w*.14,.24-d*.36-.05,.95,1.81)
 elif f=='apartment':
  shell(0,.28,w*.83,d*.78,h,'cream','blue','flat')
  self.box(w*.37,.25,z,.85,d*.69,h*.95,'steel')
  n=4 if near else 2
  levels=7 if near else 3 if mid else 1
  fy=.28-d*.39-.04
  for j in range(levels):
   zz=z+.72+j*(h-1.4)/levels
   for i in range(n):
    xx=-w*.32+(i+.5)*w*.64/n;self.window(xx,fy,zz,1.05 if near else 1.8,.93,'blue',near)
   if mid:
    self.box(0,fy-.30,zz-.12,w*.58,.52,.12,'steel')
    self.box(0,fy-.52,zz+.26,w*.58,.09,.10,'steel')
  door(0,fy-.10,1.03,2.1,'glass')
  if near:vent(w*.40,fy+.14,z+.12,.67,.42,.65)
 elif f=='district':
  shell(-w*.14,.41,w*.60,d*.77,h,'steel','blue','flat')
  for j in range(3):vent(w*.35,-d*.25+j*d*.25,z,1.26,1.43,h*.65,'silver')
  for j in range(2):vent(-w*.30+j*w*.28,.11,z+h+.16,1.44,1.13,.55,'steel')
  loading(-w*.14,.41-d*.385-.05,2.13,2.29)
 elif f=='stockyard':
  canopy(-w*.24,d*.21,w*.43,d*.35,h,'sand')
  fence(0,0,w*.90,d*.86,h*.40,'wood')
  for j,c in enumerate(('sand','brick','wood')):
   xx=-w*.25+j*w*.25
   self.box(xx,-d*.18,z,w*.22,d*.39,.19,'wood')
   if mid:
    for a in range(3):self.box(xx,-d*.18,z+.19+a*.19,w*.19,d*.34,.16,c)
 elif f=='rolling':
  shell(0,.32,w*.90,d*.77,h,'steel','red','gable')
  for j in range(3):loading(-w*.28+j*w*.28,.32-d*.385-.05,2.4,2.6,'steel')
  self.box(0,-d*.36,z,w*.84,1.1,.20,'steel')
  if mid:
   for j in range(3):
    self.box(w*.33,-d*.42+j*.25,z+.2,2.12,.21,.15,'silver');self.box(w*.33,-d*.42+j*.25,z+.35,2.10,.20,.14,'dark')
 elif f=='wire':
  shell(-w*.12,.35,w*.66,d*.77,h,'brick','orange','gable')
  shell(w*.34,.42,w*.26,d*.62,h*.61,'steel','dark','flat')
  for j in range(3):self.cyl(w*.33,-d*.43+j*.30,z,.33,.17,'orange',.31,segments=8);self.cyl(w*.33,-d*.43+j*.30,z+.17,.15,.075,'dark',segments=6)
  loading(-w*.10,.35-d*.385-.05,1.83,2.0)
  windows(-w*.14,.35-d*.385-.06,w*.49,4,.72,h*.54)
 elif f=='bulk':
  shell(-w*.12,.37,w*.64,d*.78,h,'steel','green','flat')
  for a in (-1,1):cylinder(w*.34,a*d*.21,.69,h*.82,'steel','green')
  loading(-w*.12,.37-d*.39-.05,2.1,2.3)
  if mid:crate(w*.35,-d*.31,1.0,.78,.62,'green')
 elif f=='bottle':
  shell(-w*.15,.35,w*.65,d*.77,h,'brick','teal','gable')
  shell(w*.32,.43,w*.26,d*.65,h*.66,'steel','teal','flat')
  stack(w*.33,d*.24,h*1.19,.24,'brick')
  loading(-w*.17,.35-d*.385-.05,1.92,2.18)
  if mid:
   for j in range(3):crate(w*.31,-d*.27+j*.55,.82,.47,.5,'teal')
 elif f=='flatglass':
  shell(0,.40,w*.89,d*.72,h,'steel','teal','flat')
  for a in (-1,1):loading(a*w*.25,.4-d*.36-.04,2.32,2.62)
  self.box(0,-d*.30,z,w*.76,1.13,.20,'steel')
  if mid:
   for j in range(3):
    self.box(w*.28,-d*.44+j*.20,z+.28,w*.23,.08,1.22,'glass',.03*j);self.box(w*.28,-d*.44+j*.20,z+.25,w*.24,.13,.08,'silver')
 elif f=='precast':
  canopy(-w*.25,d*.26,w*.41,d*.34,h,'steel')
  fence(0,0,w*.89,d*.85,.8,'steel')
  for j in range(3):
   x=-w*.24+j*w*.24
   for i in range(2 if near else 1):self.box(x,-d*.20,z+.20*i,w*.20,d*.31,.19,'sand')
  if mid:
   self.box(w*.39,d*.22,z,.16,.16,h*.92,'steel');self.box(w*.39,d*.22,z+h*.92,w*.18,.15,.17,'steel')
 elif f=='assembly':
  shell(-w*.14,.34,w*.63,d*.78,h,'white','blue','flat')
  shell(w*.33,.44,w*.28,d*.64,h*.63,'steel','teal','flat')
  fy=.34-d*.39-.05;self.box(-w*.14,fy,z+.45,w*.52,.15,h*.53,'glass')
  if mid:
   for i in range(4 if near else 2):self.box(-w*.35+i*w*.43/(3 if near else 1),fy-.1,z+.45,.09,.06,h*.53,'steel')
   vent(w*.33,.11,z+h*.63+.16,1.04,1.0,.54)
  door(w*.33,.44-d*.32-.05,.91,1.91)
 elif f=='battery':
  shell(0,.35,w*.87,d*.76,h,'white','teal','flat')
  shell(-w*.34,y+.64,w*.24,1.02,h*.50,'steel','teal','flat')
  for j in range(2):loading(-w*.08+j*w*.33,.35-d*.38-.05,1.89,2.25)
  for j in range(3):vent(-w*.29+j*w*.29,d*.13,z+h+.16,1.30,1.1,.49)
 if near:
  self.box(0,y+.06,z+.015,w*.47,.15,.05,'sand')
 if self.l==2:self.box(0,y+.06,z+.01,w*.31,.10,.04,'sand')
 if self.l==0:
  for i in range(4):self.box(-w*.27+i*w*.18,y+.14,z+.02,w*.11,.12,.025,'sand')
Mesh.build=facility_build

mat=bpy.data.materials.new('OriginFall Exterior Facade Palette');mat.use_nodes=True
n=mat.node_tree.nodes.new('ShaderNodeVertexColor');n.layer_name='FacadeTint';p=mat.node_tree.nodes.get('Principled BSDF');mat.node_tree.links.new(n.outputs['Color'],p.inputs['Base Color']);p.inputs['Roughness'].default_value=.8
scene=bpy.context.scene;scene.render.engine='BLENDER_WORKBENCH';scene.display.shading.light='STUDIO';scene.display.shading.color_type='VERTEX';scene.display.shading.show_shadows=True;scene.display.shading.show_cavity=True;scene.display.shading.cavity_type='BOTH';scene.display.shading.background_type='WORLD';scene.world.color=(.09,.09,.09);scene.render.film_transparent=True
scene.render.image_settings.file_format='PNG';scene.render.resolution_percentage=100
bpy.ops.object.camera_add();cam=bpy.context.object;cam.data.type='ORTHO';scene.camera=cam
groups={};rows=[]
for i,s in zip(ASSET_IDS,specs):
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
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT,'Priority_Utilities_007.blend'),compress=True)
bpy.ops.object.select_all(action='DESELECT')
for obs in groups.values():
 for o in obs:
  if o['tier']!='MASTER':o.hide_set(False);o.select_set(True)
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT,'Priority_Utilities_007.glb'),export_format='GLB',use_selection=True,export_extras=True,export_vertex_color='ACTIVE')
json.dump({'assets':rows,'asset_count':len(rows),'blender':bpy.app.version_string,'material':'single vertex color opaque, no textures'},open(os.path.join(OUT,'manifest.json'),'w'),indent=2)
