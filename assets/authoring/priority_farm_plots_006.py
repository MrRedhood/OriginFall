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
('Sugarcane irrigated field module','cane','cane',12,12,2.3,'earth','green'),
('Rice paddy field module','rice','paddy',12,12,1.1,'earth','green'),
('Wheat dryland field module','wheat','dry',12,12,1.0,'earth','gold'),
('Maize row-crop field module','maize','row',12,12,2.0,'earth','green'),
('Millet and sorghum dryland field module','millet','dry',12,12,1.5,'earth','gold'),
('Pulse and legume rotation field','pulse','rotation',12,12,.7,'earth','leaf'),
('Mustard and oilseed field','mustard','flower',12,12,.9,'earth','gold'),
('Vegetable market-garden beds','veg','beds',12,12,.65,'earth','green'),
('Potato ridge field','potato','ridges',12,12,.5,'earth','leaf'),
('Onion and garlic field','onion','rows',12,12,.53,'earth','green'),
('Spice and herb nursery','spice','nursery',12,12,.9,'earth','leaf'),
('Banana plantation module','banana','orchard',12,12,3.5,'earth','leaf'),
('Coconut grove module','coconut','grove',12,12,4.9,'earth','green'),
('Mango orchard module','mango','orchard',12,12,3.8,'earth','leaf'),
('Tea estate field module','tea','hedge',12,12,1.1,'earth','green'),
('Coffee plantation module','coffee','shade',12,12,2.2,'earth','green'),
('Cocoa plantation module','cocoa','shade',12,12,2.4,'earth','leaf'),
('Olive grove module','olive','grove',12,12,3.0,'earth','green'),
('Grape vineyard module','grape','vineyard',12,12,1.6,'earth','green'),
('Sugar beet field module','beet','ridges',12,12,.65,'earth','green')]
# Semantic field-cover meshes, not new independently counted botanical species.
# Mature species exact models reference already checked PLT IDs at integration;
# use compact plant cluster silhouettes in this field HLOD pack only.
PAL.update({'soil':(.38,.25,.13),'damp':(.23,.19,.12),'water':(.14,.30,.32),'grass':(.29,.39,.16),'straw':(.76,.51,.15),'olive':(.27,.35,.17),'pale':(.42,.51,.20),'berry':(.54,.15,.11),'shade':(.17,.31,.12)})
def leaf(self,x,y,z,dx,dy,dz,ww,c):
 # folded curved wide leaf silhouette with four corners and crease; opaque double triangles, varied orientation
 ln=(dx*dx+dy*dy)**.5
 if ln<.0001:ln=.0001
 px=-dy/ln*ww;py=dx/ln*ww
 verts=[(x,y,z),(x+dx*.40+px,y+dy*.40+py,z+dz*.44),(x+dx,y+dy,z+dz),(x+dx*.40-px,y+dy*.40-py,z+dz*.44),(x+dx*.48,y+dy*.48,z+dz*.65+.03)]
 self.poly(verts,[(0,1,4),(1,2,4),(2,3,4),(3,0,4)],c)
def bunch(self,x,y,z,kind,h,seed):
 r=random.Random(seed);near=self.l<=1
 if kind in ('cane','maize','rice','wheat','millet','mustard','onion'):
  n=2 if near and kind in ('rice','wheat','millet') else 1
  for j in range(n):
   xx=x+(j-.5)*.13;yy=y;hh=h*r.uniform(.81,1.10)
   self.cyl(xx,yy,z,.026 if kind in ('cane','maize') else .014,hh,'leaf' if kind not in ('wheat','millet') else 'straw',segments=4)
   if kind in ('cane','maize','onion'):
    for k in range(3 if near else 2):
     a=r.uniform(0,pi*2);ln=.43 if kind in ('cane','maize') else .21
     self.leaf(xx,yy,z+hh*(.30+.23*k),cos(a)*ln,sin(a)*ln,.06,.075 if kind!='onion' else .035,'leaf')
   else:
    a=r.uniform(0,pi*2);self.leaf(xx,yy,z+hh*.40,cos(a)*.22,sin(a)*.22,.11,.045,'leaf' if kind=='rice' else 'straw')
   if kind in ('maize','wheat','rice','millet','mustard'):
    self.cyl(xx,yy,z+hh,.040 if kind!='maize' else .06,.10 if kind!='millet' else .14,'gold',.018,segments=4)
 if kind in ('potato','beet','pulse','veg','spice'):
  self.cyl(x,y,z,.026,h*.61,'green',segments=4)
  for k in range(4 if near else 3):
   a=2*pi*k/(4 if near else 3)+r.random()*.4
   self.leaf(x,y,z+h*.38,cos(a)*(.40 if kind=='beet' else .31),sin(a)*(.34 if kind=='beet' else .30),h*(.55 if kind=='beet' else .45),.15 if kind=='beet' else .12,'leaf' if k%2 else 'green')
  if kind=='beet':self.cyl(x,y,z,.08,.12,'purple',.03,segments=5)
 if kind in ('banana','coconut','mango','olive','coffee','cocoa','tea'):
  if kind in ('banana','coconut'):
   self.cyl(x,y,z,.105 if kind=='coconut' else .12,h*.73,'wood' if kind=='coconut' else 'leaf',.06,segments=6)
   for k in range(8 if self.l==0 else 6 if near else 4):
    a=2*pi*k/(8 if self.l==0 else 6 if near else 4);ln=h*.36
    self.leaf(x,y,z+h*.73,cos(a)*ln,sin(a)*ln,-h*.08,.23 if kind=='banana' else .16,'leaf' if k%2 else 'green')
   if kind=='banana' and near:self.cyl(x+.13,y,z+h*.50,.17,.35,'gold',.11,segments=5)
  elif kind=='tea':
   self.cyl(x,y,z,.08,h*.45,'wood',segments=4);self.cyl(x,y,z+h*.26,.47,h*.52,'green',.30,segments=6)
   if near:self.cyl(x,y,z+h*.56,.39,h*.30,'leaf',.25,segments=5)
  else:
   self.cyl(x,y,z,.12,h*.48,'wood',.065,segments=5)
   leafcolor='olive' if kind=='olive' else 'shade'
   self.cyl(x,y,z+h*.32,h*.34,h*.37,leafcolor,h*.19,segments=6)
   if near:
    for k in range(6 if self.l==0 else 4):
     a=2*pi*k/(6 if self.l==0 else 4);self.cyl(x+cos(a)*h*.20,y+sin(a)*h*.20,z+h*.4,h*.18,h*.26,leafcolor,h*.09,segments=5)
    self.cyl(x,y,z+h*.60,h*.22,h*.26,'leaf' if kind!='olive' else 'pale',.04,segments=5)
   if kind in ('coffee','cocoa','mango') and near:self.cyl(x+h*.20,y,z+h*.47,.09,.13,'berry' if kind=='coffee' else 'gold',.05,segments=5)
def field_build(self,s):
 name,kind,form,w,d,h,wall,trim=s;z=.10;near=self.l<=1;mid=self.l<=2
 self.box(0,0,0,w,d,.10,'grass' if form in ('orchard','grove','shade','vineyard') else 'soil')
 if form=='paddy':
  self.box(0,0,z,w*.93,d*.92,.04,'water')
  for a in (-1,1):
   self.box(a*w*.47,0,z,.50,d,.18,'damp');self.box(0,a*d*.47,z,w,.50,.18,'damp')
  self.box(0,0,z,w*.90,.31,.15,'damp');self.box(0,0,z,.31,d*.9,.15,'damp')
  for a in (-1,1):
   for i in range(3 if near else 2):
    cx=a*w*(.18+.10*i);
    for b in (-1,1):self.box(cx,b*d*.25,z+.04,.13,d*.38,.03,'green')
 if form in ('cane','row','dry','rows','ridges','flower','rotation','beds','nursery','hedge'):
  nr=6 if near else 4 if mid else 2
  for i in range(nr):
   x=-w*.40+(i+.5)*w*.8/nr
   if form=='rotation' and i%2: self.box(x,0,z,w*.66/nr,d*.80,.11,'straw')
   elif form in ('ridges','beds','nursery','rows','row','hedge'):
    self.box(x,0,z,w*(.60 if form=='ridges' else .66)/nr,d*.83,.20 if form=='ridges' else .15,'damp' if form=='nursery' else 'earth')
   elif form=='cane':
    self.box(x,0,z,w*.67/nr,d*.83,.08,'damp')
    self.box(x+w*.42/nr,0,z,.12,d*.80,.02,'water')
  if form=='cane':self.box(0,-d*.46,z,w*.89,.24,.045,'water')
  if form=='beds':self.box(0,0,z+.16,w*.82,.34,.03,'sand')
  # Dense baked canopy swath: separate low-height colored volume, not extra individual primary plants.
  # Dry grain stands and rows remain legible at strategy camera distance on low-end hardware.
  if kind in ('wheat','millet','mustard','cane','maize','onion','pulse','veg','potato','beet','spice'):
   swatch={'wheat':'straw','millet':'gold','mustard':'yellow','cane':'leaf','maize':'green','onion':'green','pulse':'leaf','veg':'green','potato':'leaf','beet':'green','spice':'leaf'}[kind]
   for i in range(nr):
    cx=-w*.40+(i+.5)*w*.8/nr;sw=w*(.50 if kind in ('cane','maize','onion') else .65)/nr
    segments=7 if self.l==0 else 6 if near else 4 if mid else 2
    sh=h*(.26 if kind in ('wheat','millet','mustard') else .15)
    base=z+(.20 if form=='ridges' else .15 if form in ('beds','nursery','rows','row') else .08 if kind=='cane' else .03)
    verts=[];rr=random.Random(45+i*17)
    for j in range(segments+1):
     cy=-d*.37+j*d*.74/segments;scale=.85+rr.random()*.24
     height=sh*(.72+rr.random()*.50)
     if kind=='millet' and (i+j)%5==0:height*=.42
     if kind=='pulse' and (i+j)%3==0:height*=.38
     verts.extend([(cx-sw*.50*scale,cy,base),(cx-sw*.43*scale,cy,base+height*.68),(cx,cy,base+height),(cx+sw*.43*scale,cy,base+height*.67),(cx+sw*.50*scale,cy,base)])
    fac=[]
    for j in range(segments):
     for i2 in range(4):fac.append((j*5+i2,j*5+i2+1,(j+1)*5+i2+1,(j+1)*5+i2))
    self.poly(verts,fac,swatch)
 if form in ('orchard','grove','shade'):
  n=3 if near else 2 if mid else 1
  for i in range(n):
   for j in range(n):
    x=(-w*.32+i*w*.64/(n-1)) if n>1 else 0;yy=(-d*.32+j*d*.64/(n-1)) if n>1 else 0
    if form=='shade' and near and (i+j)%2==0:
     self.bunch(x+.65,yy+.48,z,'mango',h*1.25,81+i*9+j)
    self.box(x,yy,z,.77,.77,.045,'soil');self.bunch(x,yy,z+.045,kind,h,31+i*7+j)
 elif form=='vineyard':
  n=5 if near else 3 if mid else 2
  for i in range(n):
   x=-w*.40+(i+.5)*w*.80/n
   for a in (-1,1):self.box(x,a*d*.40,z,.11,.11,h,'wood')
   self.box(x,0,z+h*.73,.08,d*.82,.08,'wood')
   self.box(x,0,z+h*.53,.60,d*.80,h*.32,'green')
   if near:
    for j in range(5):
     yy=-d*.31+j*d*.155;self.leaf(x,yy,z+h*.58,.50,.05,.14,.18,'leaf');self.cyl(x+.22,yy,z+h*.37,.08,.14,'purple',.055,segments=5)
 else:
  nr=6 if near else 4 if mid else 2;nc=6 if near else 4 if mid else 2
  if self.l==0:nr=7;nc=7
  for i in range(nr):
   for j in range(nc):
    x=-w*.40+(i+.5)*w*.8/nr;yy=-d*.40+(j+.5)*d*.8/nc
    if form=='paddy' and self.l<=1 and abs(x)<.25:continue
    if form=='rotation' and (i+j)%4==0:continue
    self.bunch(x,yy,z+(.16 if form in ('ridges','beds','nursery','rows','row','hedge') else .045),kind,h,133+i*17+j)
 if form=='nursery':
  # Small supports and distinct lined nursery beds
  for a in (-1,1):self.box(a*w*.42,0,z,.12,d*.85,.26,'wood')
 if self.l==1:self.box(0,-d*.46,z+.015,w*.36,.12,.03,'sand')
 if self.l==0:self.box(0,-d*.46,z+.015,w*.44,.12,.03,'sand')
Mesh.leaf=leaf;Mesh.bunch=bunch;Mesh.build=field_build

mat=bpy.data.materials.new('OriginFall Exterior Facade Palette');mat.use_nodes=True
n=mat.node_tree.nodes.new('ShaderNodeVertexColor');n.layer_name='FacadeTint';p=mat.node_tree.nodes.get('Principled BSDF');mat.node_tree.links.new(n.outputs['Color'],p.inputs['Base Color']);p.inputs['Roughness'].default_value=.8
scene=bpy.context.scene;scene.render.engine='BLENDER_WORKBENCH';scene.display.shading.light='STUDIO';scene.display.shading.color_type='VERTEX';scene.display.shading.show_shadows=True;scene.display.shading.show_cavity=True;scene.display.shading.cavity_type='BOTH';scene.display.shading.background_type='WORLD';scene.world.color=(.09,.09,.09);scene.render.film_transparent=True
scene.render.image_settings.file_format='PNG';scene.render.resolution_percentage=100
bpy.ops.object.camera_add();cam=bpy.context.object;cam.data.type='ORTHO';scene.camera=cam
groups={};rows=[]
for i,s in enumerate(specs,113):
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
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT,'Priority_Farm_Plots_006.blend'),compress=True)
bpy.ops.object.select_all(action='DESELECT')
for obs in groups.values():
 for o in obs:
  if o['tier']!='MASTER':o.hide_set(False);o.select_set(True)
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT,'Priority_Farm_Plots_006.glb'),export_format='GLB',use_selection=True,export_extras=True,export_vertex_color='ACTIVE')
json.dump({'assets':rows,'asset_count':len(rows),'blender':bpy.app.version_string,'material':'single vertex color opaque, no textures'},open(os.path.join(OUT,'manifest.json'),'w'),indent=2)
