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
# Distinct factory typologies with service and equipment cues; no operational systems or design calculations.
specs=[
('Jaggery boiling and moulding workshop','jaggery','workshop',7.4,6.0,3.1,'clay','gold'),
('Sugar mill factory exterior','sugarmill','mill',16,12,7,'brick','green'),
('Sugar refinery exterior','refinery','tower',15,12,8,'cream','steel'),
('Ethanol distillery exterior','distillery','tanks',12.0,8.5,5.4,'brick','silver'),
('Sugarcane residue composting yard','compost','yard',10,8,2.2,'wood','green'),
('Spice grinding and packing workshop','spice','shed',6.2,4.8,3.0,'clay','orange'),
('Fruit juice extraction and bottling plant','juice','bottling',12.8,9.2,4.4,'cream','orange'),
('Fruit jam and preserves workshop','jam','workshop',8.5,5.8,3.5,'brick','fruit'),
('Vegetable dehydration plant','dehydrate','drying',11,8,4.2,'sand','leaf'),
('Potato chips processing factory','chips','line',12.5,8.2,4.2,'cream','gold'),
('Noodle and pasta processing factory','noodle','sawtooth',12.2,9.0,4.8,'cream','red'),
('Dairy pasteurization and bottling plant','dairy','tanks',11.8,8.2,4.3,'white','blue'),
('Cheese and yogurt production house','cheese','gabled',8.8,6.7,3.8,'cream','teal'),
('Meat cold processing and packing plant','meat','cold',12.0,8.0,4.0,'white','red'),
('Fish cleaning and freezing plant','fish','dock',12.8,8.5,4.0,'white','blue'),
('Tea leaf drying and grading factory','tea','drying',12.1,8.8,4.8,'wood','green'),
('Coffee roasting and grinding plant','coffee','roast',11,8,4.8,'brick','dark'),
('Cocoa bean roasting and chocolate factory','cocoa','line',13.5,9.0,5.1,'brick','cream'),
('Fermentation and pickle production house','pickle','barrels',8.8,6.4,3.6,'clay','green'),
('Food quality testing laboratory exterior','lab','lab',12.5,8.4,4.6,'white','teal'),
('Food packaging and labelling factory','pack','warehouse',14,10.0,4.5,'steel','gold'),
('Cold-chain distribution warehouse','coldchain','coldchain',15.5,11,5.2,'white','blue'),
('Seed bank exterior facility','seed','bunker',12.8,9.1,3.7,'sand','leaf'),
('Industrial footwear factory exterior','shoes','sawtooth',15,11,5.0,'brick','teal'),
('Rubber processing factory exterior','rubber','roast',14,10,5.4,'steel','black'),
('Textile and leather recycling depot','recycle','depot',13.5,11,5.2,'brick','green')]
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
def fac_build(self,s):
 name,kind,form,w,d,h,wall,trim=s
 near=self.l<=1; mid=self.l<=2; z=.22;y=-d*.5
 self.box(0,0,0,w+.35,d+.35,.22,'earth')
 def shell(x,y0,ww,dd,hh,roof='flat',c=wall,rc=trim):
  self.box(x,y0,z,ww,dd,hh,c)
  if roof=='gable':self.gable(x,y0,z+hh,ww+.3,dd+.3,hh*.19,rc)
  elif roof=='hip':self.hip(x,y0,z+hh,ww+.3,dd+.3,hh*.17,rc)
  else:self.box(x,y0,z+hh,ww+.24,dd+.24,.18,rc)
 def rowwindows(x,y0,span,count,height,ww=.7,hh=.7):
  if mid:
   for k in range(count if near else max(1,count-2)):self.window(x-span*.5+(k+.5)*span/(count if near else max(1,count-2)),y0,z+height,ww,hh,trim,near)
 def chimney(x,y0,hh,wide=.35,c='brick'):
  self.box(x,y0,z,wide,wide,hh,c);self.box(x,y0,z+hh,wide*1.3,wide*1.3,.14,'dark')
 if form=='yard':
  self.box(0,d*.25,z,w*.92,d*.4,h*.9,'wood');self.gable(0,d*.26,z+h*.9,w*.94,d*.44,.54,'green')
  for a in (-1,1):
   self.box(a*w*.29,-d*.20,z,w*.33,d*.50,.27,'sand')
   self.hip(a*w*.29,-d*.20,z+.27,w*.31,d*.46,1.0,'earth')
  if mid:
   for k in range(5 if near else 3): self.box(-w*.45+k*w*.9/(4 if near else 2),y+.17,z,.13,.13,.95,'wood')
 elif form=='workshop':
  shell(-w*.16,.3,w*.68,d*.82,h,'gable')
  shell(w*.36,.36,w*.24,d*.72,h*.66,'flat','brick','dark')
  chimney(w*.35,d*.20,h*1.33)
  if mid:
   self.box(0,y+.4,z+.09,w*.76,.66,.09,'sand')
   self.window(-w*.27,y+.5,z+h*.39,1,.7,'wood')
   self.box(w*.12,y+.5,z,.8,.12,1.95,'wood')
   self.loading(w*.36,y+.65,z,.70,1.48,'dark')
 elif form=='mill':
  shell(-w*.21,.35,w*.57,d*.82,h,'gable')
  shell(w*.21,.15,w*.22,d*.68,h*1.23,'flat','cream','green')
  chimney(w*.43,d*.25,h*1.58,.64)
  if mid:
   for a in (-1,1):self.tank(w*.39,a*d*.25,z,.69,h*.57,'steel','silver')
   self.loading(-w*.22,y+.58,z,2.1,2.3);rowwindows(-w*.2,y+.58,w*.48,5,h*.55)
   self.beam(-w*.32,-d*.25,h*.9,w*.31,d*.18,h*1.25,.24,'green')
 elif form=='tower':
  shell(-w*.18,.2,w*.60,d*.78,h*.55,'flat')
  shell(w*.24,.8,w*.31,d*.70,h,'flat','steel','silver')
  for a in (-1,1):self.tank(w*.40,a*d*.25,z,.65,h*.5,'silver')
  if mid:self.loading(-w*.15,y+.48,z,2.3,2.1);rowwindows(-w*.18,y+.48,w*.49,4,h*.31);self.vent(w*.3,.1,z+h+.18,1.1,1.2,.65)
 elif form=='tanks':
  shell(-w*.16,.2,w*.66,d*.8,h,'gable' if kind=='distillery' else 'hip')
  if kind=='distillery':
   for a in (-1,1):self.tank(w*.35,a*d*.23,z,w*.105,h*.90,'steel','silver')
  else:
   for a in (-1,0,1):self.tank(w*.39,a*d*.28,z,w*.072,h*.55,'white','silver')
   self.box(w*.39,0,z+h*.82,.98,d*.89,.16,'blue')
   for a in (-1,1):self.box(w*.42,a*d*.40,z,.13,.13,h*.82,'steel')
  if mid:self.loading(-w*.22,y+.45,z,1.85,2.0);rowwindows(-w*.15,y+.45,w*.53,4,h*.57);self.vent(w*.05,d*.23,z+h+.18,1.1,.9,.6)
 elif form=='shed':
  shell(0,.3,w*.91,d*.82,h,'hip')
  self.box(0,y+.04,z,w*.76,.72,h*.56,'wood')
  self.box(0,y+.04,z+h*.62,w*.8,.88,.15,'orange')
  if mid:
   for i in range(4 if near else 2):self.crate(-w*.25+i*w*.14,y-.02,z,.4,.4,.45,'wood')
   self.window(-w*.23,y+.4,z+1.2,1.2,.75,'wood')
 elif form=='bottling':
  shell(-w*.18,.24,w*.62,d*.84,h,'flat')
  shell(w*.30,.46,w*.30,d*.79,h*.55,'flat','steel','orange')
  if mid:
   self.tank(w*.33,-d*.31,z,.65,h*.73,'silver','steel');self.loading(-w*.20,y+.44,z,2.2,2.45)
   rowwindows(-w*.18,y+.44,w*.54,4,h*.61);self.vent(-w*.3,d*.24,z+h+.18,1.33,.8,.52)
   self.crate(w*.19,y+.29,z,.72,.58,.65,'orange')
 elif form=='drying':
  shell(0,d*.14,w*.91,d*.61,h,'gable' if kind=='tea' else 'flat')
  if kind=='tea':
   self.box(0,y+.58,z,w*.83,.31,h*.26,'wood');self.box(0,y+.58,z+h*.59,w*.88,1.32,.16,trim)
   self.gable(0,d*.18,z+h*1.14,w*.65,d*.4,.35,'dark')
  else:
   self.box(0,y+.58,z,w*.83,1.14,h*.59,'steel');self.box(0,y+.58,z+h*.59,w*.88,1.32,.16,trim)
  if mid:
   n=6 if near else 3
   for k in range(n):
    x=-w*.40+(k+.5)*w*.8/n;self.box(x,y-.01,z+.22,.18,.18,h*.59,'wood')
    self.box(x,y-.02,z+.69,w*.65/n,.78,.09,'leaf' if kind=='tea' else 'green')
    if kind=='tea':self.box(x,y-.02,z+1.17,w*.65/n,.78,.09,'leaf')
    if kind=='dehydrate':self.vent(x,y+.015,z+.83,w*.65/n,.14,h*.32,'steel')
   chimney(w*.40,d*.29,h*1.17,.26,'steel')
 elif form=='line':
  shell(-w*.03,.37,w*.91,d*.69,h,'flat')
  shell(-w*.31,y*.48,w*.35,d*.24,h*.62,'flat','brick' if kind=='cocoa' else 'cream','dark')
  shell(w*.25,y*.52,w*.36,d*.21,h*.52,'flat','steel',trim)
  if mid:
   self.loading(w*.25,y+.33,z,1.8,1.88);rowwindows(-w*.31,y+.4,w*.26,2,h*.3)
   chimney(-w*.36,d*.27,h*1.32,.38,'steel' if kind=='chips' else 'brick')
   self.vent(w*.31,d*.25,z+h+.18,1.15,1,.62)
 elif form=='sawtooth':
  shell(0,.30,w*.91,d*.81,h*.76,'flat')
  nn=4 if kind=='shoes' else 3
  for k in range(nn):
   x=-w*.44+(k+.5)*w*.88/nn
   a=w*.90/nn;b=d*.85;zz=z+h*.76;rise=h*.26
   v=[(x-a/2,.3-b/2,zz),(x+a/2,.3-b/2,zz),(x+a/2,.3+b/2,zz),(x-a/2,.3+b/2,zz),(x+a/2,.3-b/2,zz+rise),(x+a/2,.3+b/2,zz+rise)]
   self.poly(v,[(0,3,2,1),(0,1,4),(0,4,5,3),(3,5,2)],trim);self.poly(v,[(1,2,5,4)],'glass')
  shell(-w*.28,y+.72,w*.26,1.25,h*.48,'flat','cream','trim' if False else trim)
  if mid:self.loading(w*.21,y+.36,z,2.0,2.0);rowwindows(w*.18,y+.36,w*.51,4,h*.45)
 elif form=='gabled':
  shell(0,.3,w*.84,d*.78,h,'hip')
  shell(w*.30,-d*.19,w*.28,d*.39,h*.60,'gable','white','teal')
  if mid:self.tank(-w*.35,-d*.25,z,.56,h*.48,'silver');self.box(-w*.1,y+.2,z,.97,.42,.68,'white');self.window(-w*.15,y+.5,z+1.35,1.15,.8,'wood')
 elif form in ('cold','coldchain'):
  if form=='coldchain':
   shell(0,.4,w*.91,d*.77,h,'flat','white','blue')
   shell(-w*.34,y+.8,w*.24,1.4,h*.53,'flat','steel','blue')
   bays=3
  else:
   shell(-w*.09,.3,w*.78,d*.77,h,'flat','white','red')
   shell(w*.38,.35,w*.20,d*.65,h*.78,'flat','steel','silver')
   bays=2
  if mid:
   for i in range(bays):
    x=-w*.22+i*w*.31;self.loading(x,y+.55,z,w*.18,2.12,'silver')
    self.box(x,y+.19,z,w*.21,.82,.20,'sand')
   for i in range(2 if form=='cold' else 3):self.vent(-w*.25+i*w*.26,d*.16,z+h+.18,w*.16,.9,.56)
 elif form=='dock':
  shell(-w*.12,.4,w*.68,d*.70,h,'gable','white','blue')
  shell(w*.32,.3,w*.28,d*.61,h*.76,'flat','steel','blue')
  self.box(0,y+.30,z,w*.90,1.55,.3,'wood')
  if mid:
   for a in (-1,1):self.box(a*w*.4,y+.30,z+.2,.15,.15,.75,'wood')
   for k in range(3):self.crate(-w*.25+k*w*.25,y+.46,z+.3,1.0,.83,.47,'blue')
   self.loading(-w*.20,y+.63,z+.30,1.8,1.89);self.vent(w*.32,d*.2,z+h*.76+.19,1.25,.82,.55)
 elif form=='roast':
  shell(-w*.15,.23,w*.68,d*.81,h,'gable' if kind=='coffee' else 'flat')
  shell(w*.30,.26,w*.28,d*.70,h*.68,'flat','steel','dark')
  if kind=='rubber':
   self.box(-w*.12,.38,z+h+.18,w*.53,d*.44,.34,'steel');self.gable(-w*.12,.38,z+h+.52,w*.54,d*.46,.43,'dark')
   for i in range(3 if near else 2):self.box(-w*.27+i*w*.18,y+.14,z,w*.14,.49,.34,'black')
  chimney(w*.36,d*.24,h*1.40,.5,'brick' if kind=='coffee' else 'steel')
  if mid:self.loading(-w*.22,y+.46,z,1.7,1.9);self.vent(w*.3,0,z+h*.68+.18,1.0,.9,.54);self.tank(w*.35,-d*.29,z,.60,h*.45,'steel')
 elif form=='barrels':
  shell(-w*.15,.21,w*.65,d*.80,h,'hip')
  self.box(w*.35,.1,z,w*.26,d*.66,h*.48,'wood');self.gable(w*.35,.1,z+h*.70,w*.29,d*.71,.38,'green')
  for a in (-1,1):
   for j in range(3 if near else 2):self.cyl(w*.36+a*.35,y+.08+j*.50,z,.25,.6,'wood');self.cyl(w*.36+a*.35,y+.08+j*.50,z+.60,.26,.08,'dark')
  if mid:self.loading(-w*.16,y+.48,z,1.41,1.65,'wood')
 elif form=='lab':
  shell(-w*.12,.23,w*.65,d*.81,h,'flat','white','teal')
  shell(w*.32,.57,w*.29,d*.68,h*.74,'flat','cream','blue')
  self.box(-w*.17,y+.62,z+.3,w*.55,.1,h*.59,'glass')
  if mid:
   for i in range(5 if near else 3):self.box(-w*.42+i*w*.5/(4 if near else 2),y+.53,z+.3,.08,.08,h*.59,'teal')
   self.box(w*.2,y+.6,z,.87,.12,1.8,'glass');self.vent(-w*.3,d*.25,z+h+.18,1.21,1.0,.58)
 elif form=='warehouse':
  shell(0,.5,w*.90,d*.77,h,'gable','steel','gold')
  if mid:
   for a in (-1,0,1):self.loading(a*w*.27,y+.58,z,2.1,2.0);self.box(a*w*.27,y+.19,z,2.45,.7,.23,'sand')
   rowwindows(0,y+.58,w*.80,6,h*.65)
 elif form=='bunker':
  # visible aboveground secure storage, no interior or special medical/science details
  shell(0,.4,w*.87,d*.72,h,'flat','sand','green')
  self.hip(0,.4,z+h+.18,w*.91,d*.76,.94,'leaf')
  self.box(0,y+.55,z,w*.28,.4,2.3,'dark')
  if mid:self.box(0,y+.18,z,w*.31,1.22,.23,'sand');self.vent(w*.32,y+.80,z+h+.15,1.2,1.0,.54)
 elif form=='depot':
  shell(-w*.14,.5,w*.70,d*.76,h,'gable')
  self.box(w*.34,.00,z,w*.27,d*.82,.20,'sand')
  for j in range(3 if near else 2):
   self.crate(w*.34,-d*.29+j*d*.27,z+.21,w*.23,d*.21,1.0,'green' if j%2 else 'wood')
  if mid:self.loading(-w*.2,y+.52,z,2.25,2.15);self.box(w*.48,.0,z,.12,d*.84,1.65,'steel')
 # Different functional product/storage cue where visible; no detailed indoor machinery.
 if kind=='jaggery' and mid:self.cyl(w*.22,y+.27,z,.60,.58,'steel',.70);self.cyl(w*.22,y+.27,z+.58,.70,.07,'gold')
 if kind=='jam' and mid:
  self.box(-w*.18,y+.30,z+1.38,w*.57,.48,.12,'red');self.box(-w*.18,y+.27,z+.52,w*.57,.42,.12,'wood')
  for j in range(5 if near else 3):
   self.cyl(-w*.39+j*.61,y+.2,z+.64,.16,.35,'fruit',.13);self.cyl(-w*.39+j*.61,y+.2,z+.99,.15,.08,'gold')
 if kind=='noodle' and mid:self.box(w*.29,y+.02,z,.86,.48,.88,'cream')
 if kind=='shoes' and mid:self.box(-w*.28,y-.08,z+.92,1.0,.13,.48,'teal')
 if near and form in ('bottling','line','roast','mill','tower','cold','coldchain','warehouse','sawtooth','lab'):
  for j in range(4 if self.l==1 else 7):
   x=-w*.31+j*w*.55/(3 if self.l==1 else 6);self.box(x,y+.60,z+.16,.075,.10,.22,'steel')
 if near and form not in ('yard','dock','drying','bunker'):
  # wall cladding bays, plinth and roof/eave detail
  for a in (-1,1):
   for k in range(3 if self.l==1 else 6):
    dy=(-.30+.60*(k+.5)/(3 if self.l==1 else 6))*d
    # only applied to central exterior edge when existing shell reaches there; no floating trim
    if form in ('warehouse','sawtooth','lab') and a==1 and form=='lab':continue
    if form in ('warehouse','sawtooth','coldchain','drying'): self.box(a*(w*.45),dy,z+.16,.075,.13,h*.60,trim)
  if self.l==0:
   for k in range(6):self.box(-w*.30+k*w*.12,y+.56,z+.12,.05,.08,.32,wall)
 # Name-aware exterior art, all geometry tiers are distinct even for small props.
 if self.l==1:self.box(0,y+.20,z+.022,w*.54,.28,.05,'sand')
 if self.l==0:
  for j in range(3):self.box(-w*.18+j*w*.18,y+.1,z+.025,w*.12,.25,.036,'sand')
Mesh.beam=beam;Mesh.vent=vent;Mesh.tank=tank;Mesh.loading=loading;Mesh.crate=crate;Mesh.build=fac_build

mat=bpy.data.materials.new('OriginFall Exterior Facade Palette');mat.use_nodes=True
n=mat.node_tree.nodes.new('ShaderNodeVertexColor');n.layer_name='FacadeTint';p=mat.node_tree.nodes.get('Principled BSDF');mat.node_tree.links.new(n.outputs['Color'],p.inputs['Base Color']);p.inputs['Roughness'].default_value=.8
scene=bpy.context.scene;scene.render.engine='BLENDER_WORKBENCH';scene.display.shading.light='STUDIO';scene.display.shading.color_type='VERTEX';scene.display.shading.show_shadows=True;scene.display.shading.show_cavity=True;scene.display.shading.cavity_type='BOTH';scene.display.shading.background_type='WORLD';scene.world.color=(.09,.09,.09);scene.render.film_transparent=True
scene.render.image_settings.file_format='PNG';scene.render.resolution_percentage=100
bpy.ops.object.camera_add();cam=bpy.context.object;cam.data.type='ORTHO';scene.camera=cam
groups={};rows=[]
for i,s in enumerate(specs,13):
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
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT,'Priority_Industrial_002.blend'),compress=True)
bpy.ops.object.select_all(action='DESELECT')
for obs in groups.values():
 for o in obs:
  if o['tier']!='MASTER':o.hide_set(False);o.select_set(True)
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT,'Priority_Industrial_002.glb'),export_format='GLB',use_selection=True,export_extras=True,export_vertex_color='ACTIVE')
json.dump({'assets':rows,'asset_count':len(rows),'blender':bpy.app.version_string,'material':'single vertex color opaque, no textures'},open(os.path.join(OUT,'manifest.json'),'w'),indent=2)
