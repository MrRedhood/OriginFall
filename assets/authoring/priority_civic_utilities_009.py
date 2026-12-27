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
specs=[('Brick drying and kiln yard', 'brickdry', 'brickdry', 10.1, 8.6, 3.2, 'clay', 'red'), ('Limestone quarry and lime kiln', 'lime', 'limequarry', 12.0, 10.0, 4.1, 'sand', 'steel'), ('Iron bloomery and charcoal yard', 'bloomery', 'bloomery', 8.8, 7.2, 3.0, 'brick', 'dark'), ('Water treatment and distribution works', 'water', 'waterworks', 15.0, 11.2, 4.5, 'cream', 'blue'), ('Sewer lift station', 'sewer', 'lift', 6.8, 5.3, 3.0, 'steel', 'teal'), ('Wastewater treatment and sludge yard', 'sludge', 'wastewater', 14.4, 10.8, 3.9, 'steel', 'green'), ('Grid substation and transformer yard', 'power', 'substation', 11.3, 9.0, 4.2, 'steel', 'blue'), ('Solar farm inverter and maintenance kiosk', 'solar', 'solarkiosk', 8.0, 6.5, 2.9, 'white', 'blue'), ('Hydropower intake and penstock', 'hydro', 'hydro', 12.2, 10.0, 4.8, 'steel', 'teal'), ('Nuclear cooling and spent-fuel service exterior', 'nuclear', 'nuclear', 14.5, 11.5, 6.8, 'cream', 'steel'), ('Refuse cart and sorting bay', 'refuse', 'refuse', 7.1, 5.6, 2.5, 'wood', 'green'), ('Intermodal freight transfer terminal', 'freight', 'freight', 14.8, 11.8, 5.5, 'steel', 'orange'), ('Multi-family courtyard dwelling', 'courtyard', 'courtyard', 13.2, 11.5, 4.2, 'sand', 'red'), ('Rare-earth mineral separation plant', 'rare', 'rare', 13.2, 10.2, 5.0, 'steel', 'teal'), ('Blacksmith tool shop', 'smith', 'smith', 5.8, 4.7, 3.1, 'brick', 'dark'), ('Medicine manufacturing workshop exterior', 'medicine', 'medicine', 7.2, 5.5, 3.3, 'cream', 'teal'), ('Industrial chemical storage tank farm', 'chemical', 'tankfarm', 12.8, 10.2, 4.5, 'steel', 'orange'), ('Brick kiln and clay mixer', 'brickmix', 'brickmix', 9.2, 7.8, 3.0, 'clay', 'brick'), ('Civic election and public assembly plaza', 'plaza', 'plaza', 13.4, 11.4, 3.1, 'sand', 'cream'), ('Disaster evacuation assembly point', 'evac', 'evac', 12.0, 9.5, 2.8, 'steel', 'orange'), ('Wildfire lookout and firebreak access gate', 'lookout', 'lookout', 7.8, 6.8, 5.7, 'wood', 'red'), ('Cemetery and memorial ground module', 'cemetery', 'cemetery', 9.6, 8.2, 2.4, 'sand', 'dark'), ('African and regional food restaurant', 'regional', 'region', 7.4, 6.3, 3.3, 'sand', 'clay'), ('Cattle barn with feed lane', 'cattle', 'cattle', 12.2, 9.6, 4.0, 'wood', 'red'), ('Goat shed and climbing enrichment', 'goat', 'goat', 8.2, 6.6, 2.8, 'wood', 'green'), ('Buffalo shade and bathing pond', 'buffalo', 'buffalo', 10.9, 8.5, 3.1, 'wood', 'teal'), ('Fictional draft-animal care and breeding barn', 'draft', 'draft', 12.4, 10.0, 4.1, 'wood', 'purple')]
ASSET_IDS=[175, 176, 177, 178, 179, 180, 181, 182, 183, 184, 185, 186, 187, 188, 189, 190, 191, 192, 194, 195, 197, 198, 200, 201, 202, 203, 204]
# Exterior-only non-operating art; utilities and industrial facilities are literal inert silhouettes.
# No engineering dimensions, real processes, wiring, fuel-handling internals or mechanisms.
def final_build(self,s):
 name,k,f,w,d,h,wall,trim=s;z=.18;y=-d*.5;near=self.l<=1;mid=self.l<=2
 self.box(0,0,0,w+.23,d+.23,.18,'earth')
 def shell(x,yy,ww,dd,hh,c=wall,r=trim,roof='flat'):
  self.box(x,yy,z,ww,dd,hh,c)
  if roof=='gable':self.gable(x,yy,z+hh,ww+.23,dd+.23,hh*.19,r)
  elif roof=='hip':self.hip(x,yy,z+hh,ww+.23,dd+.23,hh*.17,r)
  else:self.box(x,yy,z+hh,ww+.22,dd+.22,.16,r)
 def door(x,yy,ww,hh,c='wood'):
  self.box(x,yy,z+.02,ww,.12,hh,c)
 def loading(x,yy,ww,hh):
  self.box(x,yy,z+.02,ww,.12,hh,'dark');self.box(x,yy-.07,z+.10,ww*.90,.07,hh*.82,'steel')
  if near:
   for j in range(4):self.box(x,yy-.12,z+.19+j*hh*.17,ww*.85,.03,.05,'dark')
 def canopy(x,yy,ww,dd,hh,c=trim):
  for a in (-1,1):
   for b in (-1,1):self.box(x+a*ww*.43,yy+b*dd*.42,z,.14,.14,hh,'wood')
  self.gable(x,yy,z+hh,ww+.23,dd+.23,.38,c)
 def tank(x,yy,r,hh,c='steel',cap='silver'):
  n=12 if near else 8 if mid else 6
  self.cyl(x,yy,z,r,hh,c,segments=n);self.cyl(x,yy,z+hh,r,.21,cap,r*.71,segments=n)
 def kiln(x,yy,r,hh,c='brick'):
  n=10 if near else 8 if mid else 6
  self.cyl(x,yy,z,r,hh*.72,c,r*.89,segments=n);self.cyl(x,yy,z+hh*.72,r*.89,hh*.29,c,r*.48,segments=n)
  self.box(x,yy-r*.96,z+.06,r*.83,.09,hh*.35,'dark')
 def fence(x,yy,ww,dd,hh,c='wood'):
  for a in (-1,1):
   self.box(x,yy+a*dd*.5,z+hh*.67,ww,.09,.10,c);self.box(x+a*ww*.5,yy,z+hh*.67,.09,dd,.10,c)
  for a in (-1,1):
   for b in (-1,1):self.box(x+a*ww*.5,yy+b*dd*.5,z,.13,.13,hh,c)
  if near:
   for a in (-1,1):
    self.box(x,yy+a*dd*.5,z+hh*.29,ww,.07,.08,c);self.box(x+a*ww*.5,yy,z+hh*.29,.07,dd,.08,c)
    for j in range(1,4):
     self.box(x-ww*.5+j*ww*.25,yy+a*dd*.5,z,.10,.10,hh,c);self.box(x+a*ww*.5,yy-dd*.5+j*dd*.25,z,.10,.10,hh,c)
 def crate(x,yy,ww,dd,hh,c='wood'):
  self.box(x,yy,z,ww,dd,hh,c)
  if near:
   self.box(x-ww*.41,yy,z,.07,dd+.02,hh*.95,'wood');self.box(x+ww*.41,yy,z,.07,dd+.02,hh*.95,'wood')
 def basin(x,yy,ww,dd,c='teal'):
  self.box(x,yy,z,ww,dd,.15,'steel');self.box(x,yy,z+.15,ww*.87,dd*.86,.035,c)
  for a in (-1,1):
   self.box(x+a*ww*.47,yy,z+.15,.14,dd,.16,'sand');self.box(x,yy+a*dd*.47,z+.15,ww,.14,.16,'sand')
 def notice(x,yy,ww,hh,c='cream'):
  self.box(x,yy,z,.12,.12,hh,'wood');self.box(x,yy,z+hh*.64,ww,.14,hh*.27,c)
 if f=='brickdry':
  canopy(-w*.23,d*.22,w*.40,d*.38,h*.73,'clay');kiln(w*.27,d*.18,w*.14,h,'brick')
  for i in range(3):
   xx=-w*.26+i*w*.26;self.box(xx,-d*.21,z,w*.22,d*.36,.12,'wood')
   for j in range(4 if near else 2):self.box(xx,-d*.32+j*d*.065,z+.12,w*.19,.22,.13,'brick')
 elif f=='limequarry':
  kiln(w*.26,.20,w*.15,h,'sand');shell(-w*.25,d*.27,w*.33,d*.28,h*.52,'sand','dark','gable')
  for a in range(3):
   self.hip(-w*.25+a*w*.04,-d*.18+a*d*.05,z,w*(.55-a*.08),d*(.42-a*.08),.38+a*.16,'sand')
  if mid:crate(w*.20,-d*.32,1.22,.82,.45,'cream')
 elif f=='bloomery':
  canopy(-w*.18,d*.20,w*.56,d*.43,h*.77,'dark')
  kiln(w*.29,d*.20,w*.14,h,'brick')
  self.hip(-w*.27,-d*.20,z,w*.32,d*.33,.57,'black')
  self.box(w*.19,-d*.18,z,w*.23,d*.29,.10,'wood')
  if near:
   for i in range(3):self.box(w*.19,-d*.27+i*.42,z+.10,.57,.29,.17,'dark')
 elif f=='waterworks':
  shell(-w*.18,d*.24,w*.52,d*.44,h,'cream','blue','flat')
  shell(w*.29,d*.27,w*.27,d*.41,h*.74,'steel','teal','flat')
  basin(-w*.23,-d*.19,w*.39,d*.31);basin(w*.22,-d*.19,w*.38,d*.31)
  door(-w*.18,d*.02-.05,.98,1.95,'steel')
  if mid:self.window(-w*.30,d*.02-.06,z+.98,1.21,.71,'blue')
 elif f=='lift':
  shell(-w*.10,.20,w*.69,d*.76,h,'steel','teal','flat')
  self.box(w*.35,.10,z,w*.22,d*.64,.18,'steel')
  self.cyl(w*.35,.12,z+.18,.43,.15,'dark',segments=8 if near else 6);self.cyl(w*.35,.12,z+.32,.40,.05,'silver',segments=8 if near else 6)
  door(-w*.10,.20-d*.38-.05,.87,1.9,'steel')
  if mid:self.box(-w*.27,.20-d*.38-.12,z+1.08,.33,.10,.47,'teal')
 elif f=='wastewater':
  shell(-w*.25,d*.24,w*.39,d*.40,h,'steel','green','gable')
  self.cyl(w*.22,d*.17,z,w*.19,.31,'steel',segments=12 if near else 8 if mid else 6)
  self.cyl(w*.22,d*.17,z+.31,w*.17,.04,'teal',segments=12 if near else 8 if mid else 6)
  basin(-w*.23,-d*.25,w*.40,d*.25,'earth');basin(w*.22,-d*.25,w*.40,d*.25,'dark')
  if mid:door(-w*.25,d*.04-.05,.92,1.9,'steel')
 elif f=='substation':
  shell(-w*.22,d*.24,w*.42,d*.34,h*.65,'steel','blue','flat')
  fence(0,0,w*.88,d*.82,h*.42,'steel')
  for j in range(3):
   xx=-w*.24+j*w*.24
   self.box(xx,-d*.14,z,w*.20,d*.30,h*.44,'steel')
   self.box(xx,-d*.14,z+h*.44,w*.20,d*.30,.16,'blue')
   if near:
    for a in range(4):self.box(xx-w*.07+a*w*.046,-d*.29-.02,z+.32,.045,.08,h*.25,'dark')
 elif f=='solarkiosk':
  shell(-w*.23,.27,w*.42,d*.70,h,'white','blue','flat')
  for a in (-1,1):self.box(w*.24+a*.77,.28,z,.13,.13,h*.68,'steel')
  self.ramp(w*.24,.28,z+h*.68,w*.45,d*.65,.55,'glass')
  self.box(w*.27,-d*.24,z,.68,.58,.82,'steel')
  door(-w*.23,.27-d*.35-.05,.81,1.83,'glass')
  if near:
   self.box(-w*.23,.27-d*.35-.12,z+1.95,.82,.12,.12,'teal')
 elif f=='hydro':
  self.box(-w*.12,d*.17,z,w*.65,d*.60,.27,'sand');basin(-w*.23,-d*.22,w*.39,d*.32)
  shell(w*.24,d*.21,w*.34,d*.44,h,'steel','teal','gable')
  # Rounded closed visual conduit block; inert, no real flow/engineering dimensions.
  nn=8 if near else 6;verts=[]
  for yy in (d*.04-d*.19,d*.04+d*.19):
   for j in range(nn):verts.append((-w*.05+.41*cos(j*2*pi/nn),yy,z+.72+.41*sin(j*2*pi/nn)))
  self.poly(verts,[tuple(range(nn))[::-1],tuple(range(nn,2*nn))]+[(j,(j+1)%nn,(j+1)%nn+nn,j+nn) for j in range(nn)],'steel')
  self.box(-w*.05,d*.04,z+.27,w*.16,d*.45,.11,'silver')
  door(w*.24,-d*.01-.05,.91,1.96,'steel')
 elif f=='nuclear':
  # Fictional inert exterior cooling/utility silhouette only. No fuel stores, hazard internals, plant layout or technical systems.
  shell(-w*.13,.35,w*.64,d*.72,h*.52,'cream','steel','flat')
  # Broad abstract cooling-shaped landmark shell, not an engineering model.
  self.cyl(w*.30,.32,z,w*.14,h*.74,'steel',w*.11,segments=10 if near else 6)
  self.cyl(w*.30,.32,z+h*.74,w*.11,h*.21,'steel',w*.15,segments=10 if near else 6)
  self.cyl(w*.30,.32,z+h*.95,w*.15,.14,'steel',segments=10 if near else 6)
  door(-w*.13,.35-d*.36-.05,1.1,2.02,'steel')
  if mid:self.window(-w*.29,.35-d*.36-.06,z+1.12,.86,.62,'steel')
 elif f=='refuse':
  canopy(-w*.13,d*.20,w*.71,d*.42,h,'green')
  fence(0,-d*.10,w*.88,d*.62,h*.37,'wood')
  for j in range(3):crate(-w*.25+j*w*.25,-d*.19,w*.20,d*.25,.48,['wood','green','sand'][j])
  self.box(w*.30,d*.21,z+.28,.85,.51,.55,'wood')
  self.box(w*.30,d*.21,z+.83,1.10,.65,.09,'green')
  for a in (-1,1):
   nn=8 if near else 6;verts=[];xc=w*.30+a*.47
   for xx in (xc-.065,xc+.065):
    for j in range(nn):verts.append((xx,d*.21+.26*cos(j*2*pi/nn),z+.27+.26*sin(j*2*pi/nn)))
   self.poly(verts,[tuple(range(nn))[::-1],tuple(range(nn,2*nn))]+[(j,(j+1)%nn,(j+1)%nn+nn,j+nn) for j in range(nn)],'dark')
  self.box(w*.30,d*.21-.49,z+.38,.11,.51,.09,'wood')
 elif f=='freight':
  shell(-w*.19,d*.25,w*.50,d*.46,h,'steel','orange','gable')
  shell(w*.27,d*.27,w*.34,d*.40,h*.70,'cream','blue','flat')
  for a in (-1,1):loading(-w*.19+a*w*.13,d*.02-.05,1.95,2.1)
  self.box(0,-d*.20,z,w*.83,d*.31,.12,'sand')
  self.box(-w*.28,-d*.20,z+.12,w*.25,.12,.09,'steel');self.box(-w*.28,-d*.32,z+.12,w*.25,.12,.09,'steel')
  for j in range(3):crate(w*.23,-d*.31+j*.58,1.22,.57,.68,['steel','blue','orange'][j])
 elif f=='courtyard':
  shell(0,d*.30,w*.88,d*.30,h,'sand','red','hip')
  for a in (-1,1):
   shell(a*w*.34,-d*.03,w*.22,d*.57,h*.85,'cream','clay','gable')
   shell(a*w*.18,d*.28,w*.19,d*.26,h*.69,'sand','red','flat')
   door(a*w*.34,-d*.315-.05,.75,1.88)
   if mid:self.window(a*w*.34,-d*.315-.07,z+h*.48,.63,.48,'wood')
  self.box(0,-d*.12,z+.02,w*.42,d*.41,.11,'sand')
  self.cyl(0,d*.03,z+.13,.56,.31,'sand',segments=8);self.cyl(0,d*.03,z+.44,.45,.06,'teal',segments=8)
 elif f=='rare':
  shell(-w*.15,.35,w*.63,d*.76,h,'steel','teal','flat')
  shell(w*.30,.4,w*.30,d*.67,h*.74,'cream','silver','flat')
  # sealed industrial housing and inert stock/depot only; no process/equipment detail.
  loading(-w*.17,.35-d*.38-.05,1.95,2.1)
  if mid:
   self.box(w*.30,.4-d*.335-.05,z+.50,w*.22,.12,.71,'glass')
   for j in range(3):crate(w*.28,-d*.31+j*.56,.82,.44,.53,'steel')
 elif f=='smith':
  shell(-w*.13,.24,w*.63,d*.74,h,'brick','dark','gable')
  canopy(w*.30,.23,w*.28,d*.59,h*.67,'dark')
  door(-w*.13,.24-d*.37-.05,.79,1.92)
  self.box(w*.28,-d*.20,z,.65,.43,.67,'wood')
  if mid:
   self.box(w*.28,-d*.20,z+.67,.52,.32,.13,'steel');self.box(w*.28,-d*.20,z+.81,.16,.10,.12,'dark')
   self.cyl(-w*.31,d*.20,z+h*.84,.19,.77,'brick',segments=8)
 elif f=='medicine':
  shell(-w*.10,.22,w*.73,d*.77,h,'cream','teal','hip')
  shell(w*.35,.25,w*.20,d*.62,h*.65,'white','teal','flat')
  door(-w*.10,.22-d*.385-.05,.83,1.84)
  if mid:
   self.window(-w*.27,.22-d*.385-.07,z+1.04,.90,.76,'teal')
   self.box(-w*.10,.22-d*.385-.11,z+h*.75,w*.43,.10,.23,'teal')
 elif f=='tankfarm':
  fence(0,0,w*.90,d*.84,h*.30,'steel')
  for a in (-1,1):
   for b in (-1,1):tank(a*w*.22,b*d*.20,w*.14,h*.73,'steel','orange')
  # Generic closed tank shapes solely for distant game art; no pipework, chemical storage logic or valves.
  if mid:self.box(0,y+.39,z,w*.23,.13,h*.31,'orange')
 elif f=='brickmix':
  kiln(w*.26,d*.20,w*.15,h,'brick')
  canopy(-w*.25,d*.23,w*.38,d*.37,h*.72,'sand')
  self.box(-w*.26,-d*.20,z,w*.39,d*.35,.15,'clay')
  self.cyl(-w*.26,-d*.20,z+.15,.61,.55,'clay',.71,segments=8 if near else 6)
  self.cyl(-w*.26,-d*.20,z+.70,.71,.06,'sand',segments=8 if near else 6)
  if mid:
   for j in range(2):crate(w*.23,-d*.19+j*.64,.62,.49,.39,'brick')
 elif f=='plaza':
  self.box(0,0,z,w*.91,d*.83,.12,'sand')
  self.cyl(0,d*.16,z+.12,w*.20,.26,'cream',segments=12 if near else 8)
  self.cyl(0,d*.16,z+.38,w*.16,.10,'sand',segments=12 if near else 8)
  for a in (-1,1):
   self.box(a*w*.38,0,z+.12,.30,d*.65,.28,'cream')
   self.box(a*w*.30,d*.34,z+.12,.31,.31,h*.57,'cream')
  if mid:notice(0,-d*.35,.97,1.8,'wood')
 elif f=='evac':
  self.box(0,0,z,w*.89,d*.81,.11,'sand')
  for a in (-1,1):
   self.box(a*w*.41,0,z+.11,.11,d*.75,.06,'white')
   self.box(0,a*d*.36,z+.11,w*.81,.11,.06,'white')
  canopy(0,d*.26,w*.49,d*.25,h*.76,'orange')
  notice(w*.30,-d*.32,.74,1.82,'green')
  if near:
   for j in range(3):self.box(-w*.21+j*w*.21,-d*.03,z+.115,.56,.08,.025,'white')
 elif f=='lookout':
  for a in (-1,1):
   for b in (-1,1):self.box(-w*.12+a*.68,.2+b*.60,z,.17,.17,h*.72,'wood')
  self.box(-w*.12,.20,z+h*.69,1.70,1.63,.19,'wood')
  self.box(-w*.12,.20,z+h*.72,1.55,1.48,h*.19,'wood')
  self.gable(-w*.12,.20,z+h*.91,1.82,1.8,.49,'red')
  self.box(w*.24,-d*.19,z+.015,w*.36,d*.48,.07,'sand')
  self.box(w*.34,-d*.20,z,.11,.11,1.35,'wood')
  self.box(w*.34,-d*.20,z+1.16,w*.25,.10,.11,'red')
  if mid:self.window(-w*.12,.2-.74-.06,z+h*.77,.67,.40,'wood',near)
 elif f=='cemetery':
  self.box(0,0,z+.01,w*.89,d*.79,.05,'green')
  self.box(0,0,z+.06,.77,d*.81,.07,'sand')
  self.box(0,d*.26,z+.13,1.24,.92,.18,'sand')
  self.box(0,d*.26,z+.31,.68,.41,h*.52,'cream')
  fence(0,0,w*.91,d*.82,.63,'wood')
  for a in (-1,1):
   for j in range(4 if near else 3 if mid else 2):
    yy=-d*.26+j*d*.16
    self.box(a*w*.23,yy,z+.07,.64,.45,.10,'sand');self.box(a*w*.23,yy+d*.035,z+.17,.37,.15,.36,'cream')
 elif f=='region':
  # Sahel-inspired earth-plaster courtyard restaurant; one geographically grounded visual, not pan-African claim.
  self.cyl(-w*.24,.25,z,w*.19,h*.76,'sand',segments=12 if near else 8)
  self.cyl(-w*.24,.25,z+h*.76,w*.22,.68,'clay',.07,segments=12 if near else 8)
  shell(w*.16,.24,w*.50,d*.64,h*.85,'sand','clay','flat')
  canopy(w*.16,-d*.22,w*.50,d*.26,h*.64,'sand')
  door(w*.16,.24-d*.32-.05,.77,1.77,'wood')
  self.box(w*.16,y+.38,z+.02,w*.52,.63,.11,'sand')
  if near:
   for a in range(5):self.box(-w*.07+a*w*.12,.24-d*.32-.10,z+h*.80,.075,.10,.26,'wood')
   self.box(w*.16,.24-d*.32-.08,z+h*.58,w*.43,.08,.12,'clay')
   for a in (-1,1):self.box(w*.16+a*w*.18,.24-d*.32-.10,z+.30,.10,.11,h*.41,'clay')
  if mid:
   for a in (-1,1):self.cyl(w*.16+a*w*.19,-d*.22,z,.20,.42,'clay',.16,segments=8)
 elif f=='cattle':
  shell(-w*.10,d*.19,w*.70,d*.48,h,'wood','red','gable')
  canopy(w*.31,.15,w*.26,d*.67,h*.69,'sand')
  fence(-w*.10,-d*.16,w*.70,d*.43,h*.41,'wood')
  for a in (-1,1):door(-w*.10+a*w*.17,-d*.05-.05,.90,2.08)
  self.box(w*.31,.15,z,w*.22,d*.59,.27,'wood')
  self.box(w*.31,.15,z+.27,w*.18,d*.54,.07,'gold')
 elif f=='goat':
  shell(-w*.21,d*.22,w*.40,d*.40,h,'wood','green','gable')
  fence(0,-d*.08,w*.88,d*.68,h*.48,'wood')
  self.box(w*.24,-d*.16,z,w*.27,d*.31,.16,'wood')
  self.ramp(w*.24,-d*.16,z+.16,w*.24,d*.29,.84,'sand')
  self.box(w*.08,-d*.16,z,.68,d*.21,.43,'wood')
  door(-w*.21,d*.02-.05,.71,1.64)
 elif f=='buffalo':
  canopy(-w*.23,d*.19,w*.44,d*.48,h,'sand')
  fence(0,0,w*.9,d*.82,h*.42,'wood')
  basin(w*.23,-d*.05,w*.38,d*.52,'teal')
  self.box(-w*.22,-d*.21,z,w*.32,d*.23,.16,'sand')
 elif f=='draft':
  shell(0,d*.25,w*.88,d*.34,h,'wood','purple','gable')
  for a in (-1,1):fence(a*w*.24,-d*.13,w*.45,d*.48,h*.44,'wood')
  self.box(0,-d*.055,z,.70,d*.48,.18,'sand')
  for a in (-1,1):
   door(a*w*.23,d*.08-.05,1.06,2.1,'wood')
   if mid:self.box(a*w*.30,-d*.19,z,1.06,.46,.22,'wood')
 if near:self.box(0,y+.04,z+.015,w*.43,.15,.05,'sand')
 if self.l==2:self.box(0,y+.04,z+.01,w*.31,.10,.035,'sand')
 if self.l==0:
  for i in range(4):self.box(-w*.24+i*w*.16,y+.12,z+.015,w*.10,.12,.03,'sand')
Mesh.build=final_build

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
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT,'Priority_Civic_Utilities_009.blend'),compress=True)
bpy.ops.object.select_all(action='DESELECT')
for obs in groups.values():
 for o in obs:
  if o['tier']!='MASTER':o.hide_set(False);o.select_set(True)
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT,'Priority_Civic_Utilities_009.glb'),export_format='GLB',use_selection=True,export_extras=True,export_vertex_color='ACTIVE')
json.dump({'assets':rows,'asset_count':len(rows),'blender':bpy.app.version_string,'material':'single vertex color opaque, no textures'},open(os.path.join(OUT,'manifest.json'),'w'),indent=2)
