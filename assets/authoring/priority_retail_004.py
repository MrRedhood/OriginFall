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
('Butcher and meat retailer','butcher','store',5.0,4.2,2.9,'white','red'),
('Fish and seafood retailer','fish','dockstall',5.5,4.1,2.55,'wood','blue'),
('Bakery and pastry shop','baker','oven',5.8,4.8,3.1,'brick','gold'),
('Noodle and ramen shop','ramen','narrow',3.7,4.6,3.1,'wood','red'),
('Sushi takeaway','sushi','kiosk',4.3,3.4,2.8,'cream','teal'),
('Pizza and pasta restaurant','pizza','piazza',7.3,5.8,3.4,'sand','red'),
('Chinese dim sum shop','dimsum','pagoda',5.7,4.7,4.1,'cream','red'),
('Kebab and shawarma shop','kebab','arched',5.6,4.2,3.0,'brick','gold'),
('Modern supermarket food department','supermarket','super',11.7,8.0,4.3,'white','green'),
('Wholesale food distribution market','wholesale','hall',13.4,10.6,4.9,'steel','blue'),
('Community canteen exterior','canteen','courtyard',9.0,6.9,3.1,'cream','green'),
('Seed and farm-supply shop','seed','shed',6.7,5.6,3.1,'wood','leaf'),
('Village general store','general','porch',6.5,5.1,3.0,'wood','teal'),
('Pottery and ceramic market shop','pottery','terrace',5.4,4.5,2.9,'clay','gold'),
('Modern pharmacy storefront','pharmacy','store',5.1,4.1,2.9,'white','teal'),
('Hardware and equipment shop','hardware','garage',6.8,5.5,3.4,'brick','gold'),
('Electronics and mobile phone store','electronics','glass',6.8,4.7,3.1,'steel','blue'),
('Village cobbler shop exterior','cobbler','porch',4.7,3.4,2.8,'wood','brown' if False else 'clay'),
('Modern shoe retail storefront','shoe','glass',6.5,4.6,3.0,'cream','purple'),
('Rubber tapping and collection shed','rubber','shed',5.8,4.5,2.6,'wood','green'),
('Leather goods merchant shop','leather','arched',5.2,4.0,2.8,'sand','wood'),
('Clothing and footwear department store','department','department',10.3,8.1,5.9,'cream','teal'),
('Protective workwear supply shop','workwear','garage',6.6,4.9,3.4,'steel','orange'),
('Winter clothing outfitter shop','winter','chalet',6.0,4.8,3.3,'wood','red'),
('Travel and hiking equipment shop','hiking','canopy',6.7,4.8,3.0,'sand','green'),
('Tailor and alterations workshop','tailor','narrow',4.5,4.0,3.15,'cream','purple'),
('Silk and fabric merchant stall','silk','silkstall',4.3,3.7,2.8,'wood','purple'),
('Rope and net supply shop','rope','dockstall',5.5,4.3,2.7,'wood','sand'),
('Carpet and rug workshop storefront','carpet','terrace',5.8,4.7,3.1,'brick','red')]
def retail_build(self,s):
 name,kind,form,w,d,h,wall,trim=s;z=.18;y=-d/2;near=self.l<=1;mid=self.l<=2
 self.box(0,0,0,w+.30,d+.30,.18,'earth')
 def shell(x,yy,ww,dd,hh,c=wall,r=trim,roof='flat'):
  self.box(x,yy,z,ww,dd,hh,c)
  if roof=='gable':self.gable(x,yy,z+hh,ww+.27,dd+.27,hh*.22,r)
  elif roof=='hip':self.hip(x,yy,z+hh,ww+.26,dd+.26,hh*.18,r)
  else:self.box(x,yy,z+hh,ww+.22,dd+.22,.17,r)
 def show(x,yy,ww,hh,base=.7):self.window(x,yy,z+base,ww,hh,trim,near)
 def door(x,yy,ww,hh,c='wood'):self.box(x,yy,z+.03,ww,.11,hh,c)
 def awning(x,yy,ww,depth,hh,c=trim):
  self.ramp(x,yy,z+hh,ww,depth,.29,c)
  if near:self.box(x,yy-depth*.48,z+hh-.05,ww,.08,.12,c)
 def display(x,yy,ww,dd,hh,c='wood'):
  self.box(x,yy,z,ww,dd,hh,c);self.box(x,yy,z+hh,ww+.07,dd+.07,.12,trim)
 def cloth(x,yy,zz,wid,height,c):
  self.box(x,yy,zz,wid,.06,height,c)
  if near:self.box(x,yy-.033,zz+.13,wid,.03,.07,'gold')
 if form in ('dockstall','silkstall','canopy'):
  self.box(0,d*.32,z,w*.90,d*.28,h*.85,wall)
  self.box(0,-d*.1,z,w*.89,d*.55,h*.38,'wood')
  for a in (-1,1):
   self.box(a*w*.42,y+.13,z,.15,.15,h,'wood');self.box(a*w*.42,d*.32,z,.15,.15,h,'wood')
  if form=='silkstall':self.hip(0,0,z+h,w+.28,d+.28,.46,'purple')
  else:self.gable(0,0,z+h,w+.24,d+.24,.47,trim)
  fy=y-.10
 elif form=='porch':
  shell(0,.24,w*.87,d*.73,h,roof='gable')
  self.box(0,y+.35,z,w*.9,.75,.14,'wood')
  awning(0,y+.37,w*.89,1.06,h*.68)
  for a in (-1,1):self.box(a*w*.40,y+.02,z,.13,.13,h*.69,'wood')
  fy=.24-d*.365-.05
  door(0,fy,w*.21,1.9);show(-w*.23,fy,w*.25,.85,1.1);show(w*.23,fy,w*.25,.85,1.1)
 elif form=='oven':
  shell(-w*.10,0,w*.73,d*.86,h,roof='gable')
  shell(w*.36,.36,w*.24,d*.68,h*.66,'brick','dark','flat')
  self.box(w*.36,d*.23,z+h*.66,.33,.33,1.0,'brick');self.box(w*.36,d*.23,z+h*.66+1,.42,.42,.11,'dark')
  fy=-d*.43-.06;door(-w*.17,fy,.8,1.9);show(w*.14,fy,1.27,1.25,.64)
  if mid:display(-w*.25,fy-.34,.94,.45,.68)
 elif form=='narrow':
  shell(0,.08,w*.86,d*.84,h,roof='gable' if kind=='ramen' else 'flat')
  fy=.08-d*.42-.05
  door(-w*.20,fy,.73,1.92);show(w*.17,fy,w*.36,1.16,.58)
  awning(0,fy-.28,w*.89,.65,h*.72)
  if kind=='ramen':
   for j in range(3):cloth(-w*.29+j*w*.29,fy-.57,z+h*.51,w*.24,.62,'red' if j%2 else 'cream')
  elif near:
   self.box(-w*.22,fy-.32,z+1.17,.36,.20,.17,'steel')
 elif form=='kiosk':
  shell(0,.19,w*.80,d*.76,h,'cream','teal','hip');fy=.19-d*.38-.05
  self.box(0,fy,z+.54,w*.62,.12,h*.44,'glass');self.box(0,fy-.15,z+.42,w*.70,.41,.13,'wood')
  for a in (-1,1):self.box(a*w*.31,fy-.11,z+.30,.11,.09,h*.70,'wood')
  awning(0,fy-.29,w*.84,.63,h*.75,'teal')
  if near:
   for j in range(2):cloth(-w*.19+j*w*.38,fy-.55,z+h*.56,w*.29,.50,'cream')
 elif form=='piazza':
  shell(0,.36,w*.85,d*.76,h,'sand','red','hip')
  fy=.36-d*.38-.05;door(0,fy,.91,2.05);show(-w*.25,fy,w*.25,1.2,.63);show(w*.25,fy,w*.25,1.2,.63)
  self.box(0,y+.24,z+.015,w*.79,.77,.13,'sand')
  if mid:
   for a in (-1,1):
    self.cyl(a*w*.29,y+.13,z+.14,.26,.55,'clay');self.cyl(a*w*.29,y+.13,z+.69,.25,.13,'leaf')
   self.box(w*.36,d*.30,z+h,.30,.30,.79,'brick')
 elif form=='pagoda':
  shell(0,.25,w*.86,d*.75,h*.66,'cream','red','hip')
  self.box(0,.27,z+h*.68,w*.62,d*.54,h*.27,'red')
  self.hip(0,.27,z+h*.95,w*.76,d*.65,.56,'dark')
  fy=.25-d*.375-.05;door(0,fy,.91,1.72);show(-w*.23,fy,w*.26,1.0,.73);show(w*.23,fy,w*.26,1.0,.73)
  if mid:
   for a in (-1,1):self.cyl(a*w*.37,fy-.13,z+1.83,.14,.31,'red');self.cyl(a*w*.37,fy-.13,z+2.14,.05,.19,'gold')
 elif form=='arched':
  shell(0,.12,w*.86,d*.82,h,roof='flat');fy=.12-d*.41-.05
  door(-w*.22,fy,.80,1.81);show(w*.14,fy,w*.46,1.10,.58)
  self.box(0,fy-.04,z+h*.75,w*.81,.13,.21,'wood')
  if near:
   for j in range(5):
    x=-w*.32+j*w*.16;self.box(x,fy-.10,z+h*.78,.09,.08,.20,trim)
 elif form=='super':
  shell(0,.44,w*.88,d*.78,h,'white','green','flat');fy=.44-d*.39-.05
  self.box(0,fy,z+.46,w*.76,.17,h*.55,'glass');self.box(0,fy-.08,z+h*.77,w*.84,.12,.42,'green')
  for j in range(5 if near else 3):self.box(-w*.37+j*w*.74/(4 if near else 2),fy-.09,z+.45,.09,.07,h*.55,'steel')
  if mid:self.box(0,fy-.35,z+.04,w*.52,.65,.09,'sand')
 elif form=='hall':
  shell(0,.55,w*.89,d*.73,h,'steel','blue','gable');fy=.55-d*.365-.05
  for a in (-1,0,1):
   self.box(a*w*.28,fy,z,w*.18,.12,h*.60,'dark')
   self.box(a*w*.28,fy-.10,z+.06,w*.168,.10,h*.54,'silver')
  self.box(0,fy-.34,z+.05,w*.89,.63,.19,'sand')
  if mid:
   for a in (-1,1):display(a*w*.40,fy-.47,.8,.55,.55,'wood')
 elif form=='courtyard':
  shell(0,d*.22,w*.87,d*.37,h,'cream','green','gable');fy=d*.22-d*.185-.05
  for a in (-1,1):shell(a*w*.34,-d*.05,w*.20,d*.48,h*.72,'cream','green','gable')
  self.box(0,y+.84,z+.02,w*.46,d*.30,.12,'sand')
  awning(0,y+.72,w*.46,1.12,h*.70,'green')
  for a in (-1,1):self.box(a*w*.2,y+.26,z,.16,.16,h*.71,'wood')
  door(0,fy,.91,1.75)
 elif form=='shed':
  if kind=='seed':shell(-w*.09,d*.19,w*.72,d*.56,h,wall,trim,'gable')
  else:
   self.box(0,d*.35,z,w*.87,d*.23,h*.80,'wood')
   for a in (-1,1):self.box(a*w*.40,d*.33,z,.17,.17,h,'wood')
   self.gable(0,d*.1,z+h,w*.91,d*.72,.39,'green')
  fy=-d*.09-.05
  self.box(0,y+.70,z,w*.78,d*.22,.28,'wood')
  awning(0,y+.70,w*.82,d*.28,h*.67)
  for a in (-1,1):self.box(a*w*.38,y+.12,z,.16,.16,h*.68,'wood')
  door(0,fy,.78,1.82)
 elif form=='terrace':
  shell(0,.31,w*.85,d*.73,h,wall,trim,'flat');fy=.31-d*.365-.05
  self.box(0,y+.45,z+.02,w*.85,.91,.14,'sand');awning(0,y+.34,w*.91,1.05,h*.70)
  door(0,fy,.86,1.80)
 elif form=='garage':
  if kind=='hardware':shell(0,.3,w*.88,d*.78,h,wall,trim,'gable')
  else:
   shell(-w*.13,.30,w*.63,d*.78,h,wall,trim,'flat');shell(w*.35,.38,w*.25,d*.69,h*.62,'cream','orange','flat')
  fy=.3-d*.39-.05
  self.box(-w*.17,fy,z,w*.39,.16,2.17,'dark')
  self.box(-w*.17,fy-.10,z+.08,w*.37,.08,2.0,'steel')
  show(w*.27,fy,w*.22,1.08,.76)
  if near:
   for j in range(4):self.box(-w*.17,fy-.15,z+.18+j*.45,w*.36,.05,.055,'dark')
 elif form=='glass':
  if kind=='electronics':
   shell(0,.15,w*.88,d*.82,h,wall,trim,'flat');self.ramp(0,.12,z+h+.18,w*.86,d*.78,.28,'blue')
  else:
   shell(0,.15,w*.88,d*.82,h,wall,trim,'hip');self.box(0,y+.35,z+.25,w*.81,1.03,.35,'cream')
  fy=.15-d*.41-.05
  self.box(0,fy,z+.40,w*.78,.17,h*.58,'glass');door(0,fy-.12,w*.16,2.22,'glass')
  for j in range(4 if near else 2):self.box(-w*.35+j*w*.70/(3 if near else 1),fy-.12,z+.4,.075,.065,h*.58,'steel')
  self.box(0,fy-.13,z+h*.79,w*.82,.15,.27,trim)
 elif form=='department':
  shell(0,.3,w*.86,d*.78,h,wall,trim,'flat');fy=.3-d*.39-.05
  self.box(0,fy,z+.48,w*.75,.15,2.22,'glass')
  self.box(0,fy,z+h*.56,w*.75,.15,1.60,'glass')
  for j in range(5 if near else 3): self.box(-w*.37+j*w*.74/(4 if near else 2),fy-.10,z+.48,.10,.06,h*.77,'steel')
  awning(0,fy-.35,w*.83,.78,h*.50,'teal')
 elif form=='chalet':
  shell(0,.18,w*.87,d*.78,h,'wood','red','gable');fy=.18-d*.39-.05
  self.gable(0,.18,z+h,w*.94,d*.84,h*.36,'dark')
  door(0,fy,.82,1.87);show(-w*.25,fy,w*.25,.96,.90);show(w*.25,fy,w*.25,.96,.90)
  self.box(w*.29,d*.27,z+h,.35,.35,.81,'brick')
 else:
  shell(0,.17,w*.86,d*.81,h,wall,trim,'flat');fy=.17-d*.405-.05;door(-w*.22,fy,.81,1.93);show(w*.18,fy,w*.42,1.25,.63)
 if mid:
  # distinct display cues (external inventory representation, not indoor work).
  if kind=='butcher':
   self.box(w*.22,fy-.16,z+1.0,1.20,.28,.54,'silver');self.box(w*.22,fy-.32,z+1.04,1.03,.07,.39,'fruit')
  if kind=='fish':
   for a in (-1,1):display(a*w*.28,y-.16,w*.28,.58,.60,'blue');self.box(a*w*.28,y-.17,z+.72,w*.22,.42,.08,'silver')
  if kind=='baker':
   for k in range(4 if near else 2):self.cyl(-w*.25+(k-1)*.17,fy-.35,z+.80,.095,.13,'gold',.10)
  if kind=='sushi':self.box(0,fy-.13,z+h*.80,w*.46,.08,.27,'red');self.box(0,fy-.16,z+h*.81,.27,.07,.22,'white')
  if kind=='kebab':self.cyl(w*.33,fy-.35,z+.44,.17,.76,'clay',.08);self.box(w*.33,fy-.34,z+.36,.5,.45,.10,'steel')
  if kind=='seed':
   for k in range(4 if near else 2):self.cyl(-w*.28+k*.54,y+.54,z+.27,.18,.40,'cream',.15)
  if kind=='general':
   for a in (-1,1):display(a*w*.38,y+.08,.62,.52,.44,'wood')
  if kind=='pottery':
   for j in range(5 if near else 3):
    x=-w*.34+j*w*.17;self.cyl(x,y+.35,z+.14,.15,.41,'clay',.20);self.cyl(x,y+.35,z+.55,.12,.10,'clay',.10)
  if kind=='pharmacy':
   self.box(w*.2,fy-.14,z+h*.74,.53,.11,.16,'green');self.box(w*.2,fy-.16,z+h*.55,.16,.10,.52,'green')
  if kind=='hardware':
   self.box(w*.34,fy-.42,z+.06,.56,.48,.68,'wood')
  if kind=='electronics':
   for j in range(3):self.box(-w*.27+j*w*.27,fy-.13,z+.9,.29,.10,.53,'blue')
  if kind=='cobbler':display(-w*.32,y+.13,.64,.41,.52,'wood');self.box(-w*.32,y+.11,z+.67,.37,.30,.11,'dark')
  if kind=='shoe':
   for j in range(3):
    x=-w*.26+j*w*.26;self.box(x,fy-.29,z+.82,.52,.32,.09,'dark');self.box(x,fy-.30,z+.91,.36,.25,.08,'wood');self.box(x+.11,fy-.30,z+.99,.15,.24,.22,'wood')
  if kind=='rubber':
   for a in (-1,1):self.cyl(a*w*.30,y+.59,z+.28,.25,.46,'silver',.20)
   if near:
    for k in range(3):self.cyl(-w*.23+k*.52,d*.05,z+.20,.15,.32,'silver',.12)
  if kind=='leather':
   for j in range(3):cloth(-w*.32+j*w*.28,fy-.16,z+1.03,.26,.53,'wood')
  if kind=='workwear':
   self.box(w*.26,fy-.19,z+.95,.44,.1,.58,'orange')
  if kind=='winter':
   for a in (-1,1):self.box(a*w*.32,fy-.19,z+1.12,.38,.12,.58,'red')
  if kind=='hiking':
   display(0,y+.20,.58,.42,.60,'wood');self.box(0,y+.20,z+.73,.35,.29,.56,'green')
  if kind=='tailor':self.box(w*.14,fy-.16,z+.85,.42,.11,.54,'purple')
  if kind=='silk':
   for j in range(4):cloth(-w*.34+j*w*.22,y+.11,z+h*.50,w*.16,.65,['purple','red','gold','teal'][j])
  if kind=='rope':
   for j in range(3):self.cyl(-w*.28+j*w*.28,y-.03,z+.48,.21,.21,'sand')
  if kind=='carpet':
   for j in range(3):cloth(-w*.27+j*w*.27,y+.12,z+.42,w*.18,1.15,['red','teal','gold'][j])
  if kind not in ('department','supermarket','wholesale','canteen'):
   self.box(0,fy-.07,z+h*.84,w*.46,.1,.24,trim)
 if self.l==2:
  self.box(0,y+.02,z+.015,w*.42,.15,.045,'sand')
 if near:
  # Visible grade detail, source-tier finer storefront trim
  self.box(0,y+.02,z+.01,w*.56,.14,.065,'sand')
  for j in range(4 if self.l==1 else 7):
   self.box(-w*.32+j*w*.64/(3 if self.l==1 else 6),y+.08,z+.12,.045,.095,.15,trim)
 if self.l==0:
  for j in range(4):self.box(-w*.27+j*w*.18,y+.16,z+.02,w*.10,.10,.032,'sand')
Mesh.build=retail_build

mat=bpy.data.materials.new('OriginFall Exterior Facade Palette');mat.use_nodes=True
n=mat.node_tree.nodes.new('ShaderNodeVertexColor');n.layer_name='FacadeTint';p=mat.node_tree.nodes.get('Principled BSDF');mat.node_tree.links.new(n.outputs['Color'],p.inputs['Base Color']);p.inputs['Roughness'].default_value=.8
scene=bpy.context.scene;scene.render.engine='BLENDER_WORKBENCH';scene.display.shading.light='STUDIO';scene.display.shading.color_type='VERTEX';scene.display.shading.show_shadows=True;scene.display.shading.show_cavity=True;scene.display.shading.cavity_type='BOTH';scene.display.shading.background_type='WORLD';scene.world.color=(.09,.09,.09);scene.render.film_transparent=True
scene.render.image_settings.file_format='PNG';scene.render.resolution_percentage=100
bpy.ops.object.camera_add();cam=bpy.context.object;cam.data.type='ORTHO';scene.camera=cam
groups={};rows=[]
for i,s in enumerate(specs,63):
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
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT,'Priority_Retail_004.blend'),compress=True)
bpy.ops.object.select_all(action='DESELECT')
for obs in groups.values():
 for o in obs:
  if o['tier']!='MASTER':o.hide_set(False);o.select_set(True)
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT,'Priority_Retail_004.glb'),export_format='GLB',use_selection=True,export_extras=True,export_vertex_color='ACTIVE')
json.dump({'assets':rows,'asset_count':len(rows),'blender':bpy.app.version_string,'material':'single vertex color opaque, no textures'},open(os.path.join(OUT,'manifest.json'),'w'),indent=2)
