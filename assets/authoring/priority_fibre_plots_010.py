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
('Mulberry plantation field','mulberry','orchard',12,12,1.9,'earth','green'),
('Tussar host tree grove','host','grove',12,12,3.4,'earth','green'),
('Eri castor host plantation','castor','row',12,12,1.5,'earth','leaf'),
('Cotton crop field module','cotton','row',12,12,1.12,'earth','white'),
('Flax fibre field module','flax','flax',12,12,.87,'earth','blue'),
('Jute waterlogged field module','jute','waterlog',12,12,1.8,'earth','leaf'),
('Industrial hemp fibre field module','hemp','row',12,12,1.65,'earth','green'),
('Sisal plantation module','sisal','rosette',12,12,.89,'earth','teal'),
('Pineapple fibre plantation','pineapple','rosette',12,12,.66,'earth','leaf')]
PAL.update({'soil':(.38,.25,.13),'damp':(.23,.19,.12),'water':(.14,.30,.32),'grass':(.29,.39,.16),'straw':(.76,.51,.15),'olive':(.27,.35,.17),'pale':(.42,.51,.20),'berry':(.54,.15,.11),'shade':(.17,.31,.12),'flowerblue':(.24,.40,.69),'cottonwhite':(.79,.76,.69),'huskyellow':(.65,.44,.09)})
def leaf(self,x,y,z,dx,dy,dz,ww,col):
 ln=max(.0001,(dx*dx+dy*dy)**.5);px=-dy/ln*ww;py=dx/ln*ww
 verts=[(x,y,z),(x+dx*.40+px,y+dy*.40+py,z+dz*.44),(x+dx,y+dy,z+dz),(x+dx*.40-px,y+dy*.40-py,z+dz*.44),(x+dx*.48,y+dy*.48,z+dz*.65+.03)]
 self.poly(verts,[(0,1,4),(1,2,4),(2,3,4),(3,0,4)],col)
def plant(self,x,y,z,kind,h,seed):
 rng=random.Random(seed);near=self.l<=1;mid=self.l<=2;hh=h*rng.uniform(.82,1.11)
 if kind in ('mulberry','host'):
  self.cyl(x,y,z,.08 if kind=='mulberry' else .16,hh*(.29 if kind=='mulberry' else .47),'wood',.045,segments=5)
  self.cyl(x,y,z+hh*(.22 if kind=='mulberry' else .32),hh*(.38 if kind=='mulberry' else .28),hh*.36,'green' if kind=='mulberry' else 'shade',hh*.17,segments=6)
  if near:
   nn=6 if self.l==0 else 4
   for j in range(nn):
    a=j*2*pi/nn;self.cyl(x+hh*.18*cos(a),y+hh*.18*sin(a),z+hh*.38,hh*.17,hh*.30,'leaf' if j%2 else 'green',hh*.07,segments=5)
   self.cyl(x,y,z+hh*.59,hh*.19,hh*.22,'leaf',hh*.04,segments=5)
 elif kind in ('castor','cotton'):
  self.cyl(x,y,z,.035,hh*.85,'wood' if kind=='cotton' else 'green',.016,segments=4)
  n=(3 if near else 2) if kind=='cotton' else (4 if near else 3)
  for j in range(n):
   a=j*2*pi/n+rng.random()*.27;length=.35 if kind=='cotton' else .43
   self.leaf(x,y,z+hh*.4,cos(a)*length,sin(a)*length,.17,.13 if kind=='castor' else .10,'green' if j%2 else 'leaf')
   if kind=='cotton':
    cx=x+cos(a)*.22;cy=y+sin(a)*.22;zz=z+hh*.65;r=.085
    self.poly([(cx-r,cy,zz),(cx,cy-r,zz),(cx+r,cy,zz),(cx,cy+r,zz),(cx,cy,zz+r),(cx,cy,zz-r*.45)],[(0,1,4),(1,2,4),(2,3,4),(3,0,4),(1,0,5),(2,1,5),(3,2,5),(0,3,5)],'cottonwhite')
   elif near:self.leaf(x,y,z+hh*.62,cos(a+.37)*.34,sin(a+.37)*.34,.10,.10,'leaf')
 elif kind in ('flax','jute','hemp'):
  self.cyl(x,y,z,.015 if kind=='flax' else .027,hh,'green',.01,segments=4)
  nn=4 if near and kind=='hemp' else 3 if near else 2
  for j in range(nn):
   a=rng.random()*2*pi;ln=.20 if kind=='flax' else .32 if kind=='jute' else .38
   self.leaf(x,y,z+hh*(.30+j*.13),cos(a)*ln,sin(a)*ln,.10,.046 if kind=='flax' else .09,'leaf')
  if kind=='flax':
   self.cyl(x,y,z+hh,.055,.045,'flowerblue',.04,segments=5)
  elif kind=='jute':self.cyl(x,y,z+hh,.045,.055,'gold',.018,segments=5)
 elif kind in ('sisal','pineapple'):
  nn=8 if self.l==0 else 6 if near else 4 if mid else 3
  for j in range(nn):
   a=j*2*pi/nn+rng.random()*.18;ln=.70 if kind=='sisal' else .48
   self.leaf(x,y,z+.07,cos(a)*ln,sin(a)*ln,hh*.57,.10 if kind=='sisal' else .12,'teal' if kind=='sisal' else 'leaf')
  if kind=='pineapple':
   self.cyl(x,y,z+.13,.105,.22,'huskyellow',.086,segments=6)
   self.cyl(x,y,z+.34,.10,.14,'green',.02,segments=5)
def field_build(self,s):
 name,kind,form,w,d,h,wall,trim=s;z=.12;near=self.l<=1;mid=self.l<=2
 self.box(0,0,0,w,d,.12,'grass' if form in ('orchard','grove') else 'damp' if form=='waterlog' else 'soil')
 if form in ('orchard','grove'):
  n=3 if near else 2 if mid else 1
  for i in range(n):
   for j in range(n):
    if kind=='host' and near and (i+j)%4==0:continue
    x=-w*.34+i*w*.68/(n-1) if n>1 else 0;yy=-d*.34+j*d*.68/(n-1) if n>1 else 0
    if kind=='host' and near:
     r=random.Random(i*23+j*47);x+=r.uniform(-.5,.5);yy+=r.uniform(-.5,.5)
    self.box(x,yy,z,.78,.78,.045,'earth');self.plant(x,yy,z+.045,kind,h,77+i*19+j)
  if kind=='mulberry' and near:
   self.box(0,-d*.43,z,w*.79,.28,.04,'sand')
 elif form=='waterlog':
  self.box(0,0,z,w*.93,d*.88,.07,'water')
  self.box(0,-d*.46,z,w,.45,.17,'damp');self.box(0,d*.46,z,w,.45,.17,'damp')
  n=6 if near else 4 if mid else 2
  for i in range(n):
   xx=-w*.39+(i+.5)*w*.78/n
   self.box(xx,0,z+.07,w*.45/n,d*.84,.15,'damp')
   rown=6 if near else 4 if mid else 2
   for j in range(rown):self.plant(xx,-d*.39+(j+.5)*d*.78/rown,z+.22,kind,h,31+i*23+j)
 elif form in ('row','flax','rosette'):
  n=6 if near else 4 if mid else 2
  if kind in ('sisal','pineapple','cotton'):n=5 if near else 3 if mid else 2
  for i in range(n):
   xx=-w*.40+(i+.5)*w*.80/n
   if form=='rosette':self.box(xx,0,z,w*.55/n,d*.82,.11,'earth')
   elif form=='row':self.box(xx,0,z,w*.70/n,d*.84,.12,'damp')
   elif form=='flax':self.box(xx,0,z,w*.71/n,d*.84,.07,'green')
   m=n
   for j in range(m):
    yy=-d*.40+(j+.5)*d*.80/m;self.plant(xx,yy,z+(.12 if form=='row' else .11 if form=='rosette' else .07),kind,h,133+i*17+j)
   if form=='flax':
    self.box(xx,0,z+.07,w*.48/n,d*.82,h*.10,'green')
    if near:
     for j in range(6):self.cyl(xx-.15 if j%2 else xx+.13,-d*.35+j*d*.14,z+.07+h*.10,.064,.075,'flowerblue',.036,segments=4)
 if self.l<=2:self.box(0,-d*.46,z+.01,w*.32,.11,.032,'sand')
 if self.l==1:self.box(0,-d*.46,z+.02,w*.40,.15,.04,'sand')
 if self.l==0:
  self.box(0,-d*.46,z+.02,w*.46,.16,.04,'sand')
  for i in range(3):self.box(-w*.2+i*w*.2,-d*.46,z+.06,.14,.12,.06,'wood')
Mesh.leaf=leaf;Mesh.plant=plant;Mesh.build=field_build

mat=bpy.data.materials.new('OriginFall Exterior Facade Palette');mat.use_nodes=True
n=mat.node_tree.nodes.new('ShaderNodeVertexColor');n.layer_name='FacadeTint';p=mat.node_tree.nodes.get('Principled BSDF');mat.node_tree.links.new(n.outputs['Color'],p.inputs['Base Color']);p.inputs['Roughness'].default_value=.8
scene=bpy.context.scene;scene.render.engine='BLENDER_WORKBENCH';scene.display.shading.light='STUDIO';scene.display.shading.color_type='VERTEX';scene.display.shading.show_shadows=True;scene.display.shading.show_cavity=True;scene.display.shading.cavity_type='BOTH';scene.display.shading.background_type='WORLD';scene.world.color=(.09,.09,.09);scene.render.film_transparent=True
scene.render.image_settings.file_format='PNG';scene.render.resolution_percentage=100
bpy.ops.object.camera_add();cam=bpy.context.object;cam.data.type='ORTHO';scene.camera=cam
groups={};rows=[]
for i,s in enumerate(specs,205):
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
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT,'Priority_Fibre_Plots_010.blend'),compress=True)
bpy.ops.object.select_all(action='DESELECT')
for obs in groups.values():
 for o in obs:
  if o['tier']!='MASTER':o.hide_set(False);o.select_set(True)
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT,'Priority_Fibre_Plots_010.glb'),export_format='GLB',use_selection=True,export_extras=True,export_vertex_color='ACTIVE')
json.dump({'assets':rows,'asset_count':len(rows),'blender':bpy.app.version_string,'material':'single vertex color opaque, no textures'},open(os.path.join(OUT,'manifest.json'),'w'),indent=2)
