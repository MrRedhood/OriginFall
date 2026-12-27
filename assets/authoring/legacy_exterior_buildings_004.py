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

specs=[('Telegraph office exterior', 'telegraph', 'telegraph', 8.0, 7.0, 3.6, 'brick', 'teal'), ('Radio broadcast station exterior', 'radio', 'radio', 11.2, 9.2, 7.2, 'cream', 'blue'), ('Satellite ground station', 'satellite', 'satellite', 12.1, 11.6, 6.8, 'steel', 'blue'), ('Deep-space communications array', 'deepspace', 'deepspace', 15.2, 14.2, 6.0, 'cream', 'teal'), ('Craft exhibition pavilion', 'craft', 'craft', 11.7, 10.5, 3.4, 'wood', 'red'), ('Village open-air theatre', 'theatre', 'theatre', 12.8, 11.9, 4.0, 'sand', 'wood'), ('Public bathhouse exterior', 'bath', 'bath', 10.5, 9.6, 4.5, 'sand', 'teal'), ('Museum exterior', 'museum', 'museum', 14.6, 11.7, 5.4, 'cream', 'steel'), ('Open civic sports arena', 'arena', 'arena', 18.2, 14.6, 4.3, 'steel', 'green'), ('Digital media studio exterior', 'media', 'media', 12.2, 9.8, 4.9, 'steel', 'blue'), ('Immersive culture pavilion', 'immersive', 'immersive', 11.8, 11.1, 5.6, 'silver', 'teal'), ('Riverbank restoration depot', 'riverrest', 'riverrest', 11.1, 10.5, 2.7, 'wood', 'green'), ('Wetland rehabilitation station', 'wetlandrest', 'wetlandrest', 13.6, 11.6, 3.3, 'wood', 'teal'), ('Soil remediation facility exterior', 'soilremed', 'soilremed', 14.0, 11.9, 3.6, 'steel', 'green'), ('Coral restoration shore station', 'coral', 'coral', 11.2, 10.4, 3.3, 'cream', 'teal'), ('Electromechanical computing hall exterior', 'compute', 'compute', 11.4, 9.3, 5.2, 'brick', 'steel'), ('Edge computing station exterior', 'edge', 'edge', 6.3, 5.4, 3.0, 'steel', 'teal'), ('Space greenhouse exterior', 'spacegreen', 'spacegreen', 13.0, 10.7, 4.5, 'silver', 'teal'), ('Regolith-shielded habitat exterior', 'regolith', 'regolith', 12.9, 11.0, 3.9, 'earth', 'silver'), ('Rotating space settlement exterior', 'torus', 'torus', 18.0, 18.0, 7.5, 'silver', 'blue')]
ASSET_IDS=[6976, 6981, 6991, 6996, 7006, 7011, 7016, 7021, 7026, 7031, 7036, 7051, 7056, 7066, 7071, 7086, 7106, 7126, 7131, 7151]
Mesh.loading=loading
Mesh.crate=crate
Mesh.tank=tank
Mesh.beam=beam
# All dimensions are model-space art dimensions only, not engineering specifications.
# Sealed exterior silhouettes and decorative non-operating products, no process or interiors.
def legacy(self,s):
 name,k,f,w,d,h,wall,trim=s;z=.18;near=self.l<=1;mid=self.l<=2
 if f!='torus':self.box(0,0,0,w+.2,d+.2,.18,'earth')
 else:self.cyl(0,0,0,.16,z,'silver',segments=8 if near else 6)
 def shell(x,y,ww,dd,hh,c=wall,r=trim,roof='flat',doors=1,wins=0):
  self.box(x,y,z,ww,dd,hh,c)
  if roof=='gable':self.gable(x,y,z+hh,ww+.18,dd+.20,hh*.21,r)
  elif roof=='hip':self.hip(x,y,z+hh,ww+.20,dd+.20,hh*.20,r)
  elif roof=='saw':
   for j in range(3 if mid else 2):
    nn=3 if mid else 2;xx=x-ww*.5+(j+.5)*ww/nn
    self.gable(xx,y,z+hh,ww/nn+.08,dd+.12,hh*.19,r)
  else:self.box(x,y,z+hh,ww+.18,dd+.18,.15,r)
  for j in range(doors):
   xx=x+(j-(doors-1)/2)*ww/max(doors+1,3);self.loading(xx,y-dd*.5-.045,z,min(ww*.25,1.7),min(hh*.57,2.45),trim)
  for j in range(wins if near else min(2,wins) if mid else 0):
   nn=wins if near else min(2,wins)
   self.window(x+(j-(nn-1)/2)*ww/(nn+1),y-dd*.5-.065,z+hh*.65,min(.9,ww/(nn+1)*.72),hh*.18,trim,near)
  if near:
   # Decorative structural rhythm and shallow brick/panel bands, not load-bearing claims.
   for a in (-1,1):
    self.box(x+a*ww*.46,y-dd*.5-.075,z,.12,.12,hh*.97,trim)
    self.box(x+a*ww*.5,y,z+hh*.40,.10,dd*.98,.12,trim)
   self.box(x,y-dd*.5-.095,z+hh*.91,ww*.98,.10,.10,r)
 def porch(x,y,ww,dd,hh,c=trim,roof='gable'):
  for a in (-1,1):
   for b in (-1,1):self.box(x+a*ww*.45,y+b*dd*.44,z,.14,.14,hh,'wood')
  if roof=='gable':self.gable(x,y,z+hh,ww+.19,dd+.19,.36,c)
  else:self.box(x,y,z+hh,ww+.19,dd+.19,.15,c)
  self.box(x,y,z,ww,dd,.07,'sand')
 def crate(x,y,ww,dd,hh,c='wood'):
  self.crate(x,y,z+.02,ww,dd,hh,c)
 def silo(x,y,r,hh,c='silver'):
  self.tank(x,y,z,r,hh,c,trim)
 def bands(x,y,ww,dd,hh,c='steel'):
  self.box(x,y,z,ww,dd,.11,'sand')
  for a in range(3 if near else 2):
   self.box(x,y-dd*.32+a*dd*.32,z+.11,ww*.9,dd*.24,hh,c)
 def ring(x,y,zz,rad,rim,depth,c,segments=None,vertical=False):
  n=segments or (12 if near else 8 if mid else 6);v=[]
  for offset in (-depth/2,depth/2):
   for rr in (rad,rad-rim):
    for j in range(n):
     a=j*2*pi/n
     v.append((x+rr*cos(a),y+offset,zz+rr*sin(a)) if vertical else (x+rr*cos(a),y+rr*sin(a),zz+offset))
  fs=[]
  for j in range(n):
   b=(j+1)%n
   fs.extend([(j,b,n+b,n+j),(2*n+j,3*n+j,3*n+b,2*n+b),(j,2*n+j,2*n+b,b),(n+j,n+b,3*n+b,3*n+j)])
  self.poly(v,fs,c)
 def patch(x,y,ww,dd,c='green'):
  self.box(x,y,z+.005,ww,dd,.06,c)
 def yard(x,y,ww,dd,hh,cols):
  self.box(x,y,z,ww,dd,.09,'sand')
  n=len(cols)
  for j,c in enumerate(cols):
   xx=x+(j-(n-1)/2)*ww/n
   self.hip(xx,y,z+.09,ww/n*.78,dd*.77,hh*(.73+.12*(j%3)),c)
   if mid:self.box(xx+ww/n*.44,y,z+.09,.13,dd*.96,hh*.82,'steel')
 def basin(x,y,ww,dd,c='teal'):
  self.box(x,y,z,ww,dd,.07,'sand');self.box(x,y,z+.07,ww*.89,dd*.88,.035,c)
  for a in (-1,1):
   self.box(x+a*ww*.47,y,z+.07,.12,dd,.18,'sand');self.box(x,y+a*dd*.47,z+.07,ww,.12,.18,'sand')
 def poles(x,y,ww,dd,hh,c='wood'):
  for a in (-1,1):
   self.box(x+a*ww*.46,y,z,.13,.13,hh,c)
   self.box(x,y+a*dd*.46,z,.13,.13,hh,c)
  self.box(x,y,z+hh*.72,ww,.13,.11,c)
 def sacks(x,y,ww,dd,n=4,c='sand'):
  for j in range(n if near else max(2,n//2)):
   nn=n if near else max(2,n//2)
   xx=x+(j-(nn-1)/2)*ww/nn
   self.cyl(xx,y,z+.03,min(ww/nn*.37,.34),.45,c,r2=min(ww/nn*.21,.18),segments=8 if near else 6)
 def roofvent(x,y,zz,ww,dd):
  self.box(x,y,zz,ww,dd,.25,'steel')
  if near:
   for j in range(3): self.box(x-ww*.3+j*ww*.3,y,zz+.25,.08,dd*.88,.045,'dark')
 def sign(x,y,ww,hh,c='cream'):
  self.box(x,y,z,.12,.12,hh,'wood');self.box(x,y,z+hh*.70,ww,.12,hh*.23,c)
 def stack(x,y,rr,hh,c='brick'):
  self.cyl(x,y,z,rr,hh,c,r2=rr*.73);self.cyl(x,y,z+hh,rr*.87,.12,'dark',rr*.87)
 def dome(x,y,zz,r,hh,c=trim):
  n=16 if near else 12 if mid else 8
  for j in range(3 if near else 2):
   nlev=3 if near else 2;a=j/nlev*pi*.49;b=(j+1)/nlev*pi*.49
   self.cyl(x,y,zz+sin(a)*hh,r*cos(a),(sin(b)-sin(a))*hh,c,r*cos(b),segments=n)
 # Actual art branches use distinct massing, cargo, scale and silhouette. 
 if f=='smelt':
  shell(-w*.06,d*.15,w*.75,d*.62,h,'silver','blue','saw',3,4)
  porch(w*.36,-d*.13,w*.17,d*.66,h*.58,'blue','flat')
  shell(-w*.40,d*.26,w*.14,d*.36,h*.52,'steel','dark','flat',1,0)
  for j in range(3 if near else 2):crate(-w*.30+j*w*.24,-d*.30,w*.19,d*.19,.7,'silver')
 elif f=='titan':
  shell(-w*.19,d*.20,w*.56,d*.49,h*.90,'cream','teal','flat',2,3)
  shell(w*.31,d*.17,w*.32,d*.43,h*.58,'steel','teal','hip',1,2)
  for j in range(3 if near else 2):
   crate(-w*.25+j*w*.23,-d*.22,w*.19,d*.20,.34,'silver')
  roofvent(-w*.19,d*.21,z+h*.9+.15,2.1,1.5)
 elif f=='lathe':
  shell(-w*.07,d*.19,w*.78,d*.50,h,'brick','dark','saw',2,4)
  porch(-w*.28,-d*.18,w*.36,d*.25,h*.62,'dark')
  bands(w*.27,-d*.22,w*.32,d*.26,.32,'steel')
 elif f=='bearing':
  shell(-w*.22,d*.20,w*.45,d*.57,h*.83,'steel','blue','gable',1,2)
  shell(w*.24,d*.15,w*.42,d*.65,h,'cream','blue','flat',2,3)
  for j in range(3 if mid else 2):
   ring(-w*.24+j*w*.23,-d*.25,z+.43,.40,.12,.24,'silver',vertical=True)
   crate(-w*.24+j*w*.23,-d*.25,.89,.60,.10,'wood')
 elif f=='fastener':
  shell(-w*.15,d*.18,w*.62,d*.57,h,'brick','steel','gable',3,3)
  shell(w*.31,d*.08,w*.25,d*.36,h*.68,'cream','steel','flat',1,1)
  for j in range(4 if near else 2):crate(-w*.31+j*w*.17,-d*.25,.76,.79,.56,'steel')
 elif f=='hydraulic':
  shell(0,d*.23,w*.84,d*.43,h,'cream','teal','flat',2,3)
  porch(w*.26,-d*.12,w*.34,d*.46,h*.68,'teal','flat')
  ring(-w*.27,-d*.22,z+.31,.64,.18,.16,'dark',vertical=False)
  ring(-w*.09,-d*.22,z+.30,.50,.14,.15,'dark',vertical=False)
  crate(-w*.24,-d*.36,.85,.65,.37,'wood')
 elif f=='cnc':
  shell(-w*.23,d*.17,w*.42,d*.61,h*.86,'steel','orange','saw',2,3)
  shell(w*.23,d*.13,w*.45,d*.68,h,'steel','dark','flat',2,5)
  roofvent(w*.24,d*.12,z+h+.15,2.0,1.2)
  porch(w*.22,-d*.30,w*.44,d*.16,h*.55,'orange','flat')
 elif f=='ceramicpipe':
  shell(-w*.12,d*.23,w*.65,d*.36,h,'brick','clay','gable',2,3)
  stack(w*.32,d*.23,.42,h*1.17,'brick')
  for j in range(3 if near else 2):
   for a in range(2):
    ring(-w*.27+j*w*.245,-d*.24+a*d*.19,z+.66,.58,.10,1.2,'clay',vertical=True)
 elif f=='optical':
  shell(-w*.13,d*.13,w*.57,d*.66,h,'cream','glass','hip',1,3)
  shell(w*.29,d*.15,w*.25,d*.46,h*.63,'steel','teal','flat',1,2)
  self.box(-w*.14,-d*.20,z+.86,w*.49,.13,h*.36,'glass')
  if near:
   for j in range(4):self.box(-w*.34+j*w*.13,-d*.22,z+.86,.07,.10,h*.36,'steel')
  patch(0,-d*.36,w*.50,d*.13,'sand')
 elif f=='glassfiber':
  shell(0,d*.19,w*.84,d*.48,h,'steel','teal','saw',2,3)
  shell(w*.28,-d*.12,w*.28,d*.26,h*.66,'cream','teal','flat',1,2)
  for j in range(3 if near else 2):crate(-w*.30+j*w*.19,-d*.27,w*.16,.8,.62,'white')
  roofvent(-w*.24,d*.16,z+h+.38,1.5,1.2)
 elif f=='mirror':
  shell(0,d*.24,w*.82,d*.39,h,'silver','blue','flat',2,4)
  porch(-w*.25,-d*.14,w*.34,d*.35,h*.77,'blue','flat')
  for j in range(3 if near else 2):
   xx=w*.16+j*.65
   self.box(xx,-d*.22,z+.10,.45,.10,2.04,'glass',.10)
   self.box(xx,-d*.22,z+.04,.61,.83,.10,'wood')
 elif f=='grinding':
  shell(-w*.24,.15,w*.34,d*.58,h*.64,'cream','steel','gable',2,2)
  for j in range(3 if near else 2): silo(w*.06+j*w*.15,d*.23,.72,h*(.84+.06*j),'cream')
  porch(w*.16,-d*.27,w*.54,d*.26,h*.51,'steel','flat')
  bands(-w*.28,-d*.29,w*.25,d*.20,.30,'silver')
 elif f=='concretepipe':
  shell(-w*.14,d*.23,w*.61,d*.37,h,'steel','dark','flat',2,3)
  porch(w*.31,d*.22,w*.24,d*.42,h*.70,'steel','flat')
  for j in range(3 if near else 2):
   for a in range(2):
    ring(-w*.24+j*w*.23,-d*.28+a*d*.19,z+.92,.86,.13,1.4,'silver',vertical=True)
 elif f=='concreterec':
  shell(-w*.30,d*.25,w*.29,d*.31,h*.65,'steel','orange','gable',1,2)
  yard(.09,-d*.12,w*.82,d*.60,.92,['silver','sand','earth'])
  porch(w*.29,d*.24,w*.27,d*.33,h*.78,'steel','flat')
 elif f=='cottonmill':
  shell(-w*.07,d*.14,w*.86,d*.60,h,'brick','dark','saw',2,6)
  stack(w*.30,d*.36,.37,h*1.25)
  if mid:
   for j in range(4 if near else 2):self.window(-w*.31+j*w*.19,-d*.16-.08,z+h*.36,1.05,1.11,'cream',near)
  for j in range(3 if near else 2):crate(-w*.31+j*w*.24,-d*.29,1.1,.88,.74,'white')
 elif f=='silk':
  shell(-w*.14,d*.16,w*.57,d*.55,h,'sand','red','gable',1,3)
  porch(-w*.12,-d*.23,w*.61,d*.25,h*.69,'red')
  for j in range(3 if near else 2):sacks(-w*.24+j*w*.20,-d*.24,.64,.56,3,'cream')
  shell(w*.29,d*.19,w*.22,d*.37,h*.66,'wood','red','hip',1,1)
 elif f=='dye':
  shell(-w*.12,d*.19,w*.72,d*.58,h,'brick','teal','gable',2,4)
  silo(w*.32,d*.24,.65,h*.72,'silver');silo(w*.32,-d*.02,.60,h*.58,'steel')
  for j,c in enumerate(('red','teal','yellow','purple')):
   crate(-w*.29+j*w*.17,-d*.27,w*.14,d*.18,.36,c)
 elif f=='canning':
  shell(-w*.17,d*.17,w*.56,d*.61,h,'cream','blue','flat',2,4)
  shell(w*.28,d*.14,w*.30,d*.55,h*.69,'silver','blue','saw',1,2)
  for j in range(3 if near else 2):
   crate(-w*.31+j*w*.24,-d*.27,1.15,.89,.43,'wood')
   for a in range(3 if near else 2):self.cyl(-w*.31+j*w*.24+(a-1)*.27,-d*.27,z+.46,.12,.25,'silver',segments=8 if near else 6)
 elif f=='freeze':
  shell(0,d*.18,w*.86,d*.52,h,'white','blue','flat',2,3)
  porch(-w*.25,-d*.21,w*.34,d*.28,h*.72,'blue','flat')
  roofvent(-w*.22,d*.20,z+h+.15,1.70,1.2);roofvent(w*.22,d*.20,z+h+.15,1.70,1.2)
  crate(w*.25,-d*.25,1,.8,.55,'white')
 elif f=='animalmill':
  rr=min(w,d)*.32
  for j in range(8 if near else 6):
   a=j*2*pi/(8 if near else 6);self.box(rr*.90*cos(a),rr*.90*sin(a),z,.18,.18,h*.73,'wood')
  self.cyl(0,0,z+h*.72,rr,h*.27,'sand',.22,segments=12 if near else 8)
  ring(0,0,z+.10,rr*.83,.28,.10,'sand')
  self.cyl(0,0,z,.67,.55,'sand',segments=12 if near else 8)
  crate(w*.36,-d*.24,.88,.77,.50,'wood')
 elif f=='watermill':
  shell(-w*.10,d*.12,w*.58,d*.63,h,'sand','wood','gable',1,4)
  patch(w*.32,0,w*.31,d*.95,'teal')
  ring(w*.30,-d*.06,z+1.40,1.26,.18,.25,'wood',vertical=True)
  for j in range(6 if near else 4):
   a=j*2*pi/(6 if near else 4)
   self.beam(w*.30,-d*.06,z+1.4,w*.30+1.20*cos(a),-d*.06,z+1.4+1.20*sin(a),.105,'wood') if hasattr(self,'beam') else beam(self,w*.30,-d*.06,z+1.4,w*.30+1.20*cos(a),-d*.06,z+1.4+1.20*sin(a),.105,'wood')
  sacks(-w*.27,-d*.28,w*.40,.6,4)
 elif f=='windmill':
  self.cyl(0,.11,z,1.62,h*.76,'cream',1.16,segments=12 if near else 8 if mid else 6)
  self.cyl(0,.11,z+h*.76,1.27,h*.22,'wood',.12,segments=12 if near else 8)
  self.loading(0,-1.54,z,.68,1.82,'wood')
  cy=-1.43;cz=z+h*.73
  for a in (pi/4,pi*.75,pi*1.25,pi*1.75):
   x=cos(a);zz=sin(a)
   beam(self,.14*x,cy,cz+.14*zz,h*.45*x,cy,cz+h*.45*zz,.12,'wood')
   for j in range(4 if near else 2 if mid else 1):
    t=h*(.18+.065*j);beam(self,t*x,cy,cz+t*zz,t*x-.48*zz,cy,cz+t*zz+.48*x,.10,'wood')
  porch(-w*.28,-d*.18,w*.30,d*.24,h*.29,'red');sacks(-w*.28,-d*.18,w*.23,.6,4)
 elif f=='steammill':
  shell(-w*.12,d*.16,w*.68,d*.59,h,'brick','dark','gable',2,5)
  stack(w*.30,d*.27,.40,h*1.23)
  shell(w*.26,-d*.03,w*.28,d*.36,h*.45,'brick','dark','flat',1,1)
  sacks(-w*.25,-d*.27,w*.42,.6,5,'sand')
 elif f=='bread':
  shell(0,d*.17,w*.85,d*.58,h,'cream','red','saw',3,5)
  porch(-w*.23,-d*.24,w*.33,d*.21,h*.67,'red','flat')
  for j in range(3 if near else 2):crate(w*.13+j*.70,-d*.29,.59,.73,.53,'wood')
 elif f=='cheesecellar':
  self.hip(0,d*.17,z,w*.88,d*.69,h*.64,'green')
  shell(0,-d*.10,w*.56,d*.20,h*.75,'sand','wood','gable',1,1)
  self.box(0,-d*.24,z,w*.53,d*.21,.13,'sand')
  porch(w*.29,-d*.20,w*.28,d*.24,h*.62,'red')
  for j in range(3 if near else 2):self.cyl(w*.29+(j-1)*.55,-d*.22,z+.09,.24,.24,'gold',segments=10 if near else 6)
 elif f=='bonemeal':
  shell(-w*.14,d*.20,w*.56,d*.49,h,'clay','dark','gable',1,2)
  shell(w*.27,d*.18,w*.25,d*.42,h*.79,'cream','steel','flat',1,1)
  porch(-w*.18,-d*.19,w*.42,d*.24,h*.65,'dark','flat')
  sacks(w*.26,-d*.25,w*.28,.6,4,'white')
 elif f=='feather':
  shell(-w*.19,d*.18,w*.48,d*.51,h,'cream','blue','saw',1,3)
  porch(w*.24,d*.08,w*.37,d*.65,h*.69,'blue','flat')
  for j in range(3 if near else 2):crate(-w*.24+j*w*.21,-d*.25,.83,.80,.55,'white')
 elif f=='seaweed':
  patch(0,0,w*.99,d*.99,'teal');self.box(-w*.39,0,z+.10,w*.12,d*.90,.16,'wood')
  for j in range(4 if near else 3 if mid else 2):
   nn=4 if near else 3 if mid else 2;x=-w*.22+j*w*.61/(nn-1)
   for a in range(4 if near else 3):
    yy=-d*.34+a*d*.22
    self.cyl(x,yy,z+.065,.23,.17,'gold',segments=8 if near else 6)
    self.box(x,yy,z+.07,.05,d*.20,.06,'wood')
    if mid:
     for b in (-1,1):self.box(x+b*.10,yy,z+.07,.15,.36,.11,'green',b*.36)
  porch(-w*.39,d*.35,w*.17,d*.20,h*.66,'sand','flat')
 elif f=='shellfish':
  patch(0,0,w*.99,d*.99,'blue');self.box(0,d*.36,z+.10,w*.91,d*.13,.15,'wood')
  for j in range(3 if near else 2 if mid else 1):
   for a in range(2):
    x=-w*.26+j*w*.26;y=-d*.16+a*d*.30
    self.box(x,y,z+.09,w*.20,d*.22,.12,'wood')
    self.box(x,y,z+.21,w*.16,d*.18,.07,'dark')
    for b in (-1,1):self.box(x+b*w*.088,y,z+.21,.10,d*.19,.19,'wood')
  porch(0,d*.36,w*.28,d*.17,h*.67,'teal','flat')
 elif f=='pulp':
  shell(-w*.18,d*.18,w*.54,d*.56,h,'steel','green','gable',2,3)
  for j in range(2):silo(w*.23+j*.94,d*.27,.80,h*.94,'silver')
  porch(w*.25,-d*.15,w*.32,d*.34,h*.64,'green','flat')
  for j in range(3 if near else 2):crate(-w*.31+j*w*.19,-d*.29,.99,.83,.56,'wood')
 elif f=='paper':
  shell(0,d*.19,w*.87,d*.45,h,'cream','teal','saw',3,4)
  porch(w*.24,-d*.18,w*.39,d*.26,h*.67,'teal','flat')
  for j in range(3 if near else 2):
   self.cyl(-w*.30+j*w*.19,-d*.27,z+.09,.48,.78,'white',segments=12 if near else 8)
 elif f=='ropeway':
  self.hip(-w*.17,d*.06,z,w*.64,d*.89,1.05,'sand')
  shell(-w*.20,d*.21,w*.53,d*.40,h*.67,'sand','dark','gable',1,3)
  self.box(w*.23,-d*.04,z+.15,w*.35,d*.44,.24,'steel')
  for a in (-1,1):self.box(w*.23+a*.7,-d*.01,z+.39,.17,.17,h*.84,'steel')
  self.box(w*.23,-d*.01,z+h*.84+.39,1.75,.18,.22,'steel')
  ring(w*.23,-d*.03,z+h*.69,.50,.10,.18,'dark',vertical=True)
 elif f=='avalanche':
  self.ramp(0,d*.10,z,w*.89,d*.73,h*.74,'sand')
  shell(0,-d*.12,w*.62,d*.28,h*.74,'steel','orange','flat',1,2)
  self.box(0,-d*.28,z+.08,w*.50,.25,.07,'orange')
  self.box(-w*.35,-d*.17,z+.03,.20,.18,1.15,'orange')
 elif f=='desal':
  patch(0,-d*.28,w*.96,d*.39,'blue')
  shell(-w*.16,d*.24,w*.61,d*.40,h,'cream','teal','flat',2,3)
  shell(w*.30,d*.20,w*.25,d*.42,h*.72,'steel','teal','gable',1,1)
  self.box(w*.28,-d*.08,z,w*.28,d*.32,.15,'steel')
  if mid:
   for j in range(2):silo(-w*.32+j*.85,d*.01,.40,1.02,'white')
 elif f=='pontoon':
  patch(0,0,w*.99,d*.98,'teal')
  self.box(0,0,z+.08,w*.81,d*.70,.18,'wood')
  shell(-w*.17,d*.18,w*.49,d*.27,h*.82,'wood','blue','gable',1,2)
  porch(w*.25,d*.06,w*.26,d*.36,h*.66,'blue','flat')
  for a in (-1,1):
   for b in (-1,1):self.cyl(a*w*.37,b*d*.31,z+.26,.13,.45,'wood',segments=8 if near else 6)
 elif f=='floodref':
  for a in (-1,1):
   for b in (-1,1):self.box(a*w*.33,b*d*.27,z,.32,.32,h*.50,'wood')
  self.box(0,0,z+h*.49,w*.79,d*.66,.24,'wood')
  self.box(0,0,z+h*.5+.24,w*.75,d*.61,h*.37,'wood')
  self.gable(0,0,z+h*.87+.24,w*.80,d*.67,h*.19,'red')
  self.ramp(0,-d*.38,z,w*.18,d*.25,h*.50,'wood')
  if mid:
   for a in (-1,1):self.box(a*w*.35,-d*.31,z+h*.50+.63,.13,.13,.47,'wood')
  if near:
   for j in range(5):self.window(-w*.28+j*w*.14,-d*.31-.06,z+h*.62,.75,.72,'wood',True)
 elif f=='permafrost':
  for a in (-1,1):
   for b in (-1,1):self.box(a*w*.30,b*d*.24,z,.19,.19,h*.27,'steel')
  self.box(0,0,z+h*.27,w*.78,d*.68,.23,'steel')
  self.box(0,.10,z+h*.27+.23,w*.71,d*.56,h*.60,'white')
  self.gable(0,.1,z+h*.87+.23,w*.77,d*.62,h*.15,'orange')
  self.box(w*.31,d*.17,z,.13,.13,h*1.19,'steel')
  self.box(w*.31,d*.17,z+h*1.16,.75,.09,.11,'orange')
  if mid:self.window(0,-d*.28-.06,z+h*.55,1.10,.72,'steel',near)
 elif f=='rainforest':
  for a in (-1,1):
   for b in (-1,1):self.box(a*w*.28,b*d*.26,z,.20,.20,h*.46,'wood')
  self.box(0,.08,z+h*.45,w*.86,d*.66,.19,'wood')
  self.box(-w*.22,d*.12,z+h*.45+.19,w*.37,d*.40,h*.36,'wood')
  self.gable(-w*.22,d*.12,z+h*.81+.19,w*.41,d*.44,h*.20,'green')
  for a in (-1,1):self.box(w*.17,a*d*.24,z+h*.46+.42,w*.45,.10,.11,'wood')
  self.box(w*.31,d*.17,z+.04,.13,.13,h*1.07,'wood')
  self.box(0,-d*.37,z+h*.20,w*.16,d*.22,.10,'wood')
  if mid:self.window(-w*.22,d*.12-d*.20-.06,z+h*.57,.78,.58,'wood',near)
  if near:
   for j in range(4):self.box(w*.02+j*w*.11,-d*.24,z+h*.46,.09,.09,.48,'wood')
 elif f=='volcano':
  self.hip(0,d*.17,z,w*.91,d*.62,.53,'earth')
  shell(-w*.13,-d*.08,w*.53,d*.37,h,'steel','orange','hip',1,2)
  self.box(w*.26,d*.23,z,.17,.17,h*1.27,'steel')
  self.box(w*.26,d*.23,z+h*1.18,1.11,.12,.12,'orange')
  dome(w*.29,-d*.20,z+.10,.73,.59,'orange')
 elif f=='sandfilter':
  shell(-w*.29,d*.24,w*.28,d*.31,h,'sand','wood','gable',1,1)
  basin(-w*.22,-d*.17,w*.38,d*.52,'sand');basin(w*.24,-d*.17,w*.38,d*.52,'silver')
  self.box(w*.24,d*.26,z,w*.42,d*.29,.14,'sand')
  if near:
   for j in range(4):self.box(w*.24,-d*.33+j*d*.11,z+.12,w*.32,.07,.035,'dark')
 elif f=='reedbed':
  basin(-w*.22,-d*.05,w*.39,d*.68,'teal');basin(w*.23,-d*.05,w*.39,d*.68,'green')
  for j in range(4 if near else 3):
   for a in range(3 if near else 2):
    xx=-w*.35+j*w*.08;yy=-d*.24+a*d*.20
    self.box(xx,yy,z+.12,.07,.07,.34,'leaf',.27)
  shell(0,d*.38,w*.37,d*.17,h,'sand','green','gable',1,1)
  self.box(0,-d*.04,z+.18,.58,d*.68,.07,'wood')
 elif f=='nutrient':
  shell(-w*.15,d*.20,w*.61,d*.47,h,'cream','green','flat',2,3)
  shell(w*.29,d*.21,w*.26,d*.41,h*.69,'steel','green','gable',1,1)
  porch(-w*.24,-d*.20,w*.36,d*.28,h*.62,'green','flat')
  sacks(w*.25,-d*.25,w*.30,.6,5,'sand')
 elif f=='reclaim':
  for j in range(3):
   shell(-w*.30+j*w*.30,d*.13,w*.25,d*.67,h*(.79+.10*j),'white','teal','flat',1,3)
   roofvent(-w*.30+j*w*.30,d*.10,z+h*(.79+.10*j)+.15,.95,.76)
  self.box(0,-d*.30,z,w*.85,d*.19,.10,'steel')
 elif f=='glassrec':
  yard(0,-d*.07,w*.86,d*.65,.64,['green','teal','silver'])
  porch(0,d*.32,w*.74,d*.24,h*.70,'steel','flat')
  shell(-w*.33,d*.23,w*.22,d*.31,h,'steel','teal','gable',1,1)
 elif f=='paperrec':
  shell(-w*.10,d*.19,w*.65,d*.47,h,'cream','blue','saw',2,3)
  porch(w*.31,d*.04,w*.22,d*.50,h*.73,'blue','flat')
  for j in range(3 if near else 2):
   for a in range(2):crate(-w*.30+j*w*.24,-d*.31+a*d*.16,.89,.70,.52,'sand' if a==0 else 'white')
 elif f=='plasticrec':
  shell(-w*.23,d*.18,w*.39,d*.55,h,'steel','orange','gable',1,2)
  porch(w*.22,d*.20,w*.39,d*.34,h*.63,'steel','flat')
  yard(w*.14,-d*.20,w*.61,d*.40,.57,['blue','green','orange'])
 elif f=='batteryrec':
  shell(0,d*.22,w*.86,d*.43,h,'cream','orange','flat',2,3)
  for a in (-1,1): self.box(a*w*.42,-d*.14,z,.14,d*.60,.93,'steel')
  porch(-w*.21,-d*.17,w*.35,d*.31,h*.72,'orange','flat')
  for j in range(3 if near else 2):crate(w*.15+j*.78,-d*.23,.64,.69,.46,'dark')
 elif f=='ewaste':
  shell(-w*.19,d*.20,w*.49,d*.49,h,'silver','blue','saw',1,2)
  porch(w*.27,d*.12,w*.32,d*.52,h*.63,'blue','flat')
  for j in range(3 if near else 2):
   crate(-w*.26+j*w*.23,-d*.25,1.03,.87,.55,'steel')
   if mid:self.box(-w*.26+j*w*.23,-d*.25,z+.60,.39,.40,.23,'dark')
 elif f=='flywheel':
  self.cyl(-w*.10,d*.10,z,w*.29,h*.46,'silver',segments=16 if near else 10)
  dome(-w*.10,d*.10,z+h*.46,w*.29,h*.46,'blue')
  shell(w*.32,d*.14,w*.25,d*.36,h*.64,'steel','blue','flat',1,2)
  porch(0,-d*.33,w*.40,d*.20,h*.47,'blue','flat')
 elif f=='thermal':
  silo(-w*.22,d*.16,w*.17,h*.90,'steel');silo(w*.17,d*.16,w*.16,h*.76,'orange')
  shell(w*.28,-d*.14,w*.33,d*.29,h*.47,'cream','orange','flat',1,2)
  shell(-w*.25,-d*.22,w*.29,d*.24,h*.38,'steel','silver','flat',1,0)
 elif f=='airesearch':
  shell(-w*.26,d*.19,w*.35,d*.54,h*.88,'cream','teal','flat',1,4)
  shell(w*.25,d*.19,w*.35,d*.54,h,'cream','teal','flat',1,4)
  self.box(0,.10,z+h*.30,w*.31,d*.39,h*.42,'glass')
  self.box(0,.10,z+h*.72,w*.35,d*.45,.22,'steel')
  porch(0,-d*.24,w*.37,d*.24,h*.55,'teal','flat')
  patch(-w*.29,-d*.29,w*.31,d*.16,'green');patch(w*.29,-d*.29,w*.31,d*.16,'green')
 elif f=='census':
  shell(-w*.10,d*.15,w*.70,d*.49,h,'sand','red','hip',1,3)
  shell(w*.30,d*.15,w*.23,d*.37,h*.64,'cream','red','gable',1,2)
  porch(-w*.12,-d*.23,w*.47,d*.25,h*.61,'sand')
  self.box(-w*.12,-d*.31,z,.92,.39,.14,'sand')
  sign(-w*.36,-d*.24,.60,1.48,'cream')
 elif f=='court':
  shell(0,d*.17,w*.79,d*.48,h*.79,'cream','steel','hip',1,4)
  self.box(0,-d*.11,z,w*.66,d*.22,.21,'sand')
  self.box(0,-d*.19,z+.21,w*.60,d*.17,.16,'cream')
  for j in range(5 if near else 3):
   nn=5 if near else 3;self.cyl((j-(nn-1)/2)*w*.53/(nn-1),-d*.14,z+.37,.16,h*.57,'cream',segments=10 if near else 6)
  self.gable(0,-d*.14,z+h*.64,w*.68,d*.24,h*.19,'steel')
 elif f=='disaster':
  shell(-w*.12,d*.18,w*.60,d*.56,h,'cream','orange','flat',2,4)
  self.box(w*.30,d*.26,z,.18,.18,h*1.35,'steel')
  ring(w*.30,d*.26,z+h*1.22,.42,.055,.08,'steel')
  self.box(w*.30,d*.26,z+h*1.18,.98,.13,.11,'orange')
  porch(w*.27,-d*.17,w*.33,d*.34,h*.65,'orange','flat')
  sign(-w*.35,-d*.32,.68,1.28,'orange')
 elif f=='rescue':
  shell(-w*.14,d*.20,w*.64,d*.50,h,'wood','red','gable',2,3)
  porch(w*.28,d*.00,w*.30,d*.54,h*.71,'red')
  stack(-w*.34,d*.32,.20,h*1.22,'sand')
  self.box(0,-d*.26,z,w*.63,d*.20,.12,'sand');sign(-w*.32,-d*.22,.59,1.41,'white')
 elif f=='barter':
  patch(0,0,w*.92,d*.92,'sand')
  for a in (-1,1):
   for j in range(3 if near else 2 if mid else 1):
    yy=-d*.26+j*d*.26
    porch(a*w*.36,yy,w*.22,d*.20,h*.65,'clay' if j%2 else 'sand')
    crate(a*w*.36,yy,.99,.57,.65,'wood')
  self.cyl(0,d*.20,z,.67,.20,'sand',segments=12 if near else 8)
 elif f=='bazaar':
  shell(0,d*.23,w*.83,d*.32,h,'sand','teal','gable',3,3)
  self.box(0,-d*.10,z,w*.84,d*.37,.09,'sand')
  for j in range(5 if near else 3):
   nn=5 if near else 3;x=-w*.36+j*w*.72/(nn-1)
   self.cyl(x,-d*.24,z,.14,h*.70,'sand',segments=8 if near else 6)
   if j<nn-1:
    self.gable(x+w*.36/(nn-1),-d*.24,z+h*.68,w*.70/(nn-1),.25,.31,'sand')
  self.box(0,-d*.15,z+h*.75,w*.88,d*.33,.17,'teal')
 elif f=='exchange':
  shell(0,d*.12,w*.85,d*.58,h*.86,'cream','red','hip',1,4)
  self.box(0,-d*.18,z,w*.64,d*.20,.31,'sand')
  porch(0,-d*.24,w*.62,d*.25,h*.64,'red')
  self.cyl(0,d*.15,z+h*.91,.87,.70,'cream',segments=12 if near else 8)
  dome(0,d*.15,z+h*.91+.70,.91,.52,'red')
 elif f=='relay':
  shell(-w*.16,d*.14,w*.56,d*.51,h,'sand','wood','gable',1,2)
  porch(w*.27,d*.09,w*.36,d*.55,h*.62,'wood')
  self.box(w*.27,-d*.19,z,w*.29,.32,.21,'wood')
  sign(-w*.28,-d*.25,.55,1.37,'sand')
 elif f=='print':
  shell(-w*.10,d*.13,w*.68,d*.63,h,'brick','wood','saw',1,4)
  porch(w*.29,-d*.16,w*.25,d*.30,h*.67,'wood','flat')
  for j in range(3 if near else 2):crate(-w*.29+j*w*.18,-d*.27,.58,.65,.29,'white')
 elif f=='telegraph':
  shell(-w*.16,d*.16,w*.58,d*.48,h,'brick','teal','hip',1,3)
  for j in range(2):
   x=w*.23+j*.95
   self.box(x,.11,z,.11,.11,h*1.2,'wood')
   self.box(x,.11,z+h*1.05,.76,.13,.10,'wood')
   if near:
    for a in (-1,1):self.cyl(x+a*.24,.11,z+h*1.05+.10,.08,.15,'cream',segments=6)
  self.box(w*.23+.475,.11,z+h*1.05,.95,.04,.04,'dark')
 elif f=='radio':
  shell(-w*.22,d*.17,w*.47,d*.50,h*.46,'cream','blue','flat',1,4)
  x=w*.26;y=d*.19
  for a,b in ((-1,-1),(1,-1),(0,1)):
   beam(self,x+a*.62,y+b*.52,z,x+a*.09,y+b*.09,z+h,.10,'steel')
  for j in range(5 if near else 3):
   t=(j+1)/(6 if near else 4);rr=.62*(1-t)+.10*t
   self.box(x,y,z+h*t,rr*2,.12,.10,'steel')
  self.cyl(x,y,z+h,.16,.18,'red',segments=8 if near else 6)
  porch(-w*.20,-d*.20,w*.40,d*.23,h*.29,'blue','flat')
 elif f in ('satellite','deepspace'):
  # Deliberately inert artistic dish shapes; no engineering or antenna layout specifications.
  def dish(x,y,rr,hh):
   self.cyl(x,y,z,.32,hh*.61,'steel',segments=10 if near else 6)
   self.cyl(x,y,z+hh*.61,.54,hh*.21,'silver',.35,segments=10 if near else 6)
   n=16 if near else 12 if mid else 8
   # Stylized shallow concave dish, oriented toward viewer for recognition.
   v=[];fac=[];center=Vector((x,y,z+hh*.82));u=Vector((1,0,0));vdir=Vector((0,.56,.83));normal=Vector((0,-.83,.56))
   for scale,offset in ((.20,-.12),(.58,.0),(1,.40)):
    for j in range(n):
     a=j*2*pi/n;v.append(tuple(center+rr*scale*(u*cos(a)+vdir*sin(a))+normal*offset))
   for r in range(2):
    for j in range(n):fac.append((r*n+j,r*n+(j+1)%n,(r+1)*n+(j+1)%n,(r+1)*n+j))
   fac.append(tuple(range(n-1,-1,-1)));self.poly(v,fac,'silver')
   self.box(x,y-.20,z+hh*.82,.15,.15,.40,'blue')
  if f=='satellite':
   dish(w*.22,d*.11,w*.28,h*.83);shell(-w*.26,d*.19,w*.30,d*.33,h*.43,'steel','blue','flat',1,2)
  else:
   for j in range(3 if near else 2):
    nn=3 if near else 2;x=-w*.29+j*w*.58/(nn-1);dish(x,d*.18,w*.16,h*(.69+.06*(j%2)))
   shell(0,-d*.26,w*.57,d*.20,h*.34,'cream','teal','flat',2,2)
 elif f=='craft':
  porch(0,d*.20,w*.84,d*.40,h,'red')
  patch(0,-d*.18,w*.80,d*.35,'sand')
  for j in range(4 if near else 2):
   xx=-w*.29+j*w*.19;crate(xx,-d*.07,1.05,.75,.43,'wood');self.cyl(xx,-d*.07,z+.48,.22,.31,'clay',.17,segments=10 if near else 6)
 elif f=='theatre':
  porch(0,d*.30,w*.64,d*.25,h*.79,'wood')
  self.box(0,d*.17,z,w*.60,d*.32,.28,'sand')
  for j in range(4 if near else 3 if mid else 2):
   yy=-d*.34+j*d*.10;self.box(0,yy,z,w*(.86-j*.06),d*.10,.22*(4-j),'sand')
  for a in (-1,1):self.box(a*w*.46,-d*.13,z,.14,d*.63,.45,'wood')
 elif f=='bath':
  shell(0,d*.15,w*.77,d*.58,h*.71,'sand','teal','flat',1,3)
  dome(-w*.20,d*.14,z+h*.71+.15,w*.17,h*.32,'teal')
  dome(w*.20,d*.14,z+h*.71+.15,w*.14,h*.25,'teal')
  porch(0,-d*.23,w*.45,d*.21,h*.52,'sand','flat')
  basin(w*.34,-d*.26,w*.20,d*.23,'teal')
 elif f=='museum':
  shell(0,d*.18,w*.53,d*.52,h,'cream','steel','hip',1,3)
  for a in (-1,1):shell(a*w*.35,d*.09,w*.25,d*.63,h*.68,'sand','steel','flat',1,3)
  self.box(0,-d*.17,z,w*.55,d*.27,.24,'sand')
  for j in range(5 if near else 3):
   nn=5 if near else 3;self.cyl((j-(nn-1)/2)*w*.40/(nn-1),-d*.27,z+.24,.13,h*.58,'cream',segments=8 if near else 6)
  self.box(0,-d*.27,z+h*.58+.24,w*.52,d*.16,.18,'steel')
 elif f=='arena':
  patch(0,0,w*.59,d*.52,'green')
  self.box(0,0,z+.08,w*.045,d*.51,.03,'cream')
  self.box(0,0,z+.08,w*.58,.045,.03,'cream')
  for a in (-1,1):
   for j in range(3 if near else 2):
    off=.31+j*.039
    self.box(a*w*off,0,z,w*.078,d*.74,.27*(j+1),'sand')
    self.box(0,a*d*off,z,w*.62,d*.078,.27*(j+1),'sand')
  porch(0,d*.40,w*.30,d*.16,h*.72,'steel','flat')
  for a in (-1,1):
   self.box(a*w*.44,-d*.36,z,.13,.13,h,'steel');self.box(a*w*.44,-d*.36,z+h,.77,.13,.18,'white')
 elif f=='media':
  shell(-w*.23,d*.12,w*.41,d*.62,h,'steel','dark','flat',1,1)
  shell(w*.23,d*.17,w*.43,d*.52,h*.68,'cream','blue','flat',2,4)
  self.box(w*.23,-d*.12,z+.29,w*.34,.16,h*.26,'glass')
  porch(w*.24,-d*.25,w*.40,d*.20,h*.48,'blue','flat')
 elif f=='immersive':
  self.cyl(0,.07,z,w*.36,h*.52,'silver',segments=16 if near else 10)
  dome(0,.07,z+h*.52,w*.36,h*.45,'teal')
  self.box(0,-d*.31,z,w*.41,d*.20,h*.42,'glass')
  porch(0,-d*.35,w*.45,d*.13,h*.48,'silver','flat')
  patch(-w*.35,-d*.30,w*.17,d*.20,'green')
 elif f=='riverrest':
  patch(0,-d*.31,w*.95,d*.32,'teal')
  shell(-w*.25,d*.23,w*.36,d*.30,h,'wood','green','gable',1,2)
  for j in range(3 if near else 2):
   x=-w*.23+j*w*.27;patch(x,-d*.06,w*.21,d*.19,'green')
   for a in range(3 if near else 2):self.box(x-.46+a*.45,-d*.06,z+.07,.07,.07,.35,'leaf',.12)
  crate(w*.32,d*.20,1.15,.90,.55,'wood')
 elif f=='wetlandrest':
  basin(-w*.22,-d*.09,w*.42,d*.64,'green');basin(w*.23,-d*.09,w*.41,d*.64,'teal')
  self.box(0,0,z+.16,.62,d*.84,.09,'wood')
  shell(0,d*.34,w*.45,d*.23,h,'wood','teal','gable',1,2)
  if mid:
   for j in range(4 if near else 3):self.box(-w*.32+j*w*.09,-d*.09,z+.13,.10,.10,.43,'leaf',.25)
 elif f=='soilremed':
  shell(-w*.24,d*.28,w*.39,d*.29,h,'steel','green','gable',1,2)
  yard(0,-d*.10,w*.86,d*.62,.43,['earth','sand','green'])
  porch(w*.27,d*.25,w*.29,d*.25,h*.65,'green','flat')
 elif f=='coral':
  patch(0,-d*.29,w*.96,d*.39,'blue')
  shell(-w*.19,d*.23,w*.50,d*.35,h,'cream','teal','flat',1,3)
  porch(w*.28,d*.16,w*.32,d*.34,h*.72,'teal','flat')
  for j in range(3 if near else 2):
   xx=-w*.27+j*w*.26;basin(xx,-d*.19,w*.20,d*.21,'teal')
   if near:
    for a in range(3):self.box(xx-.23+a*.23,-d*.19,z+.18,.07,.07,.17,'clay',.22)
 elif f=='compute':
  shell(-w*.12,d*.14,w*.71,d*.62,h,'brick','steel','hip',1,5)
  shell(w*.29,d*.17,w*.23,d*.45,h*.59,'brick','steel','flat',1,2)
  if mid:
   for j in range(3 if near else 2):
    self.vent(-w*.28+j*w*.19,-d*.18,z+.56,.71,.13,.88,'steel') if hasattr(self,'vent') else vent(self,-w*.28+j*w*.19,-d*.18,z+.56,.71,.13,.88,'steel')
  roofvent(w*.28,d*.15,z+h*.59+.15,.90,.77)
 elif f=='edge':
  shell(-w*.10,d*.10,w*.63,d*.58,h,'steel','teal','flat',1,1)
  self.box(w*.27,d*.08,z,w*.19,d*.44,h*.57,'dark')
  if near:
   for j in range(4):self.box(w*.27,-d*.15,z+.24+j*.31,w*.16,.07,.07,'silver')
  self.box(0,-d*.26,z,w*.70,d*.15,.10,'silver')
 elif f=='spacegreen':
  for j in (-1,1):
   x=j*w*.23;self.box(x,.10,z,w*.36,d*.70,h*.39,'silver')
   # Opaque tinted glass-like external greenhouse shells, closed panels.
   self.gable(x,.10,z+h*.39,w*.37,d*.72,h*.52,'glass')
   if mid:
    for a in range(4 if near else 2):self.box(x,-d*.26+a*d*.17,z+h*.37,w*.38,.10,.12,'silver')
  shell(0,-d*.22,w*.27,d*.24,h*.49,'silver','teal','flat',1,1)
 elif f=='regolith':
  for a in (-1,1):
   x=a*w*.23;self.hip(x,d*.11,z,w*.47,d*.71,h*.82,'earth')
   self.box(x,-d*.19,z,w*.26,d*.25,h*.44,'silver')
   self.loading(x,-d*.32,z,w*.16,h*.35,'blue')
   if mid:self.box(x,-d*.34,z+h*.42,w*.22,.14,.15,'silver')
  self.box(0,-d*.31,z,w*.14,d*.20,.15,'silver')
 elif f=='torus':
  # Speculative artistic landmark, not spacecraft engineering.
  n=24 if near else 16 if mid else 12;crossn=8 if near else 6 if mid else 4;rad=w*.31;small=w*.089;v=[]
  for j in range(n):
   a=j*2*pi/n
   for k in range(crossn):
    b=k*2*pi/crossn;rr=rad+small*cos(b);v.append((rr*cos(a),rr*sin(a),z+h*.39+small*sin(b)))
  fs=[]
  for j in range(n):
   for k in range(crossn):fs.append((j*crossn+k,((j+1)%n)*crossn+k,((j+1)%n)*crossn+(k+1)%crossn,j*crossn+(k+1)%crossn))
  self.poly(v,fs,'silver')
  self.cyl(0,0,z+h*.13,1.03,h*.56,'blue',segments=12 if near else 8)
  for a in (0,pi/2,pi,pi*1.5):beam(self,0,0,z+h*.39,rad*cos(a),rad*sin(a),z+h*.39,.31,'silver')
  if mid:
   for j in range(12 if near else 8):
    a=j*2*pi/(12 if near else 8);self.box(rad*cos(a),rad*sin(a),z+h*.39+small*.72,.42,.19,.11,'glass',a)
 else: raise ValueError(f)
 # Ground-level small scale/massing marks are omitted for ocean or space silhouettes.
 if f not in ('torus','seaweed','shellfish','pontoon','regolith','spacegreen'):
  if self.l<=2:self.box(0,-d*.43,z+.015,w*.29,.10,.035,'sand')
  if near:
   self.box(-w*.35,-d*.42,z+.018,.18,.15,.06,'silver')
   self.box(w*.35,-d*.42,z+.018,.18,.15,.06,'silver')

Mesh.build=legacy
mat=bpy.data.materials.new('OriginFall Exterior Facade Palette');mat.use_nodes=True
n=mat.node_tree.nodes.new('ShaderNodeVertexColor');n.layer_name='FacadeTint';p=mat.node_tree.nodes.get('Principled BSDF');mat.node_tree.links.new(n.outputs['Color'],p.inputs['Base Color']);p.inputs['Roughness'].default_value=.8
scene=bpy.context.scene;scene.render.engine='BLENDER_WORKBENCH';scene.display.shading.light='STUDIO';scene.display.shading.color_type='VERTEX';scene.display.shading.show_shadows=True;scene.display.shading.show_cavity=True;scene.display.shading.cavity_type='BOTH';scene.display.shading.background_type='WORLD';scene.world.color=(.09,.09,.09);scene.render.film_transparent=True
scene.render.image_settings.file_format='PNG';scene.render.resolution_percentage=100
bpy.ops.object.camera_add();cam=bpy.context.object;cam.data.type='ORTHO';scene.camera=cam
groups={};rows=[]
for i,s in zip(ASSET_IDS,specs):
 id=f'BLD-{i:06d}';obs=[]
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
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT,'Legacy_Exterior_Buildings_004.blend'),compress=True)
bpy.ops.object.select_all(action='DESELECT')
for obs in groups.values():
 for o in obs:
  if o['tier']!='MASTER':o.hide_set(False);o.select_set(True)
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT,'Legacy_Exterior_Buildings_004.glb'),export_format='GLB',use_selection=True,export_extras=True,export_vertex_color='ACTIVE')
json.dump({'assets':rows,'asset_count':len(rows),'blender':bpy.app.version_string,'material':'single vertex color opaque, no textures'},open(os.path.join(OUT,'manifest.json'),'w'),indent=2)
