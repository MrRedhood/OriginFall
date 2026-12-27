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
specs=[('Emergency food and water distribution depot', 'emergency', 'depot', 10.4, 8.8, 3.5, 'cream', 'red'), ('Earthquake-resistant emergency shelter exterior', 'quake', 'shelter', 9.1, 7.6, 3.3, 'cream', 'orange'), ('Community public notice board', 'notice', 'board', 2.8, 1.6, 2.6, 'wood', 'sand'), ('Fishing harbor ice house', 'ice', 'icehouse', 6.7, 5.6, 3.2, 'white', 'blue'), ('Construction equipment rental yard', 'rental', 'rental', 11.4, 9.0, 3.9, 'steel', 'orange'), ('Forest ranger patrol outpost', 'ranger', 'ranger', 5.9, 5.2, 4.6, 'wood', 'green'), ('Public charging and device repair kiosk', 'charge', 'charge', 4.9, 3.7, 2.7, 'steel', 'blue'), ('Advanced disaster-resistant microgrid shelter', 'grid', 'grid', 8.5, 6.8, 3.1, 'steel', 'teal'), ('Animal fodder silo and mixing station', 'fodder', 'fodder', 9.1, 7.4, 4.5, 'steel', 'green'), ('Fictional silkwing moth rearing house', 'moth', 'moth', 7.2, 5.4, 3.0, 'wood', 'purple'), ('Fictional luminous beetle habitat enclosure', 'beetle', 'beetle', 6.5, 5.5, 2.8, 'wood', 'green'), ('Coconut coir collection yard', 'coir', 'coir', 8.9, 6.8, 2.7, 'wood', 'sand'), ('Waterfowl pond filtration module', 'pond', 'pond', 8.8, 6.9, 2.4, 'wood', 'teal')]
ASSET_IDS=[159, 160, 161, 162, 163, 164, 168, 169, 170, 171, 172, 173, 174]
def site_build(self,s):
 name,k,f,w,d,h,wall,trim=s;z=.18;y=-d/2;near=self.l<=1;mid=self.l<=2
 self.box(0,0,0,w+.2,d+.2,.18,'earth')
 def shell(x,yy,ww,dd,hh,c=wall,r=trim,roof='flat'):
  self.box(x,yy,z,ww,dd,hh,c)
  if roof=='gable':self.gable(x,yy,z+hh,ww+.23,dd+.23,hh*.2,r)
  elif roof=='hip':self.hip(x,yy,z+hh,ww+.24,dd+.24,hh*.16,r)
  else:self.box(x,yy,z+hh,ww+.24,dd+.24,.16,r)
 def canopy(x,yy,ww,dd,hh,c=trim):
  for a in (-1,1):
   for b in (-1,1):self.box(x+a*ww*.43,yy+b*dd*.40,z,.13,.13,hh,'wood')
  self.gable(x,yy,z+hh,ww+.20,dd+.20,.35,c)
 def door(x,yy,ww,hh,c='wood'):self.box(x,yy,z,ww,.10,hh,c)
 def crate(x,yy,ww,dd,hh,c='wood'):
  self.box(x,yy,z,ww,dd,hh,c)
  if near:
   self.box(x-ww*.40,yy,z,.065,dd+.01,hh*.92,'wood');self.box(x+ww*.40,yy,z,.065,dd+.01,hh*.92,'wood')
 def fence(x,yy,ww,dd,hh,col='wood'):
  for a in (-1,1):
   self.box(x,yy+a*dd*.5,z+hh*.68,ww,.09,.10,col);self.box(x+a*ww*.5,yy,z+hh*.68,.09,dd,.10,col)
   if mid:
    for j in range(4 if near else 2):
     self.box(x-ww*.5+j*ww/(3 if near else 1),yy+a*dd*.5,z,.12,.12,hh,col)
     self.box(x+a*ww*.5,yy-dd*.5+j*dd/(3 if near else 1),z,.12,.12,hh,col)
 def cross(x,yy,zz,sz):
  self.box(x,yy,zz,sz,.07,sz*.24,'red');self.box(x,yy-.025,zz-sz*.36,sz*.24,.10,sz,'red')
 if f=='depot':
  shell(0,d*.24,w*.87,d*.40,h,'cream','red','flat')
  canopy(0,y+.74,w*.83,d*.29,h*.64,'red')
  for a in (-1,1):crate(a*w*.23,-d*.14,w*.27,d*.17,.64,'wood')
  door(0,d*.04-.05,1.1,1.92,'steel');cross(0,d*.04-.08,z+h*.75,.58)
  if mid:
   for j in range(3):self.cyl(-w*.19+j*.72,y+.33,z,.18,.46,'blue',.16,segments=6)
 elif f=='shelter':
  # Decorative modern reinforced-looking geometry; no structural load or earthquake-resistance claims.
  shell(0,.25,w*.83,d*.72,h,'cream','orange','flat')
  self.box(0,.25,z+h+.16,w*.78,d*.68,.16,'steel')
  self.box(0,y+.43,z,w*.78,.61,.18,'sand')
  for a in (-1,1):
   self.box(a*w*.40,.19,z,.28,d*.72,h*.95,'steel')
   self.box(a*w*.27,.25-d*.36-.06,z+h*.45,w*.18,.11,.72,'glass')
  door(0,.25-d*.36-.05,1.22,2.2,'steel')
  if mid:cross(0,.25-d*.36-.09,z+h*.79,.5)
 elif f=='board':
  for a in (-1,1):self.box(a*w*.34,0,z,.12,.13,h*.76,'wood')
  self.box(0,0,z+h*.40,w*.79,.18,h*.36,'wood')
  self.box(0,-.105,z+h*.42,w*.73,.065,h*.30,'sand')
  self.gable(0,0,z+h*.77,w*.84,d*.52,.36,'wood')
  if near:
   for j in range(4):
    xx=-w*.27+j*w*.18;self.box(xx,-.15,z+h*(.46+.04*(j%2)),.29,.035,.35,'cream')
 elif f=='icehouse':
  shell(0,.19,w*.86,d*.79,h,'white','blue','hip')
  self.box(0,y+.26,z,w*.55,.52,.18,'sand')
  self.box(0,.19-d*.395-.06,z,.97,.17,1.92,'steel');self.box(0,.19-d*.395-.17,z+.16,.075,.06,1.57,'blue')
  if mid:
   for a in (-1,1):crate(a*w*.28,y+.32,.61,.49,.44,'blue')
   self.box(w*.32,d*.20,z+h*.95,.55,.53,.31,'silver')
 elif f=='rental':
  shell(-w*.23,d*.19,w*.42,d*.60,h,'steel','orange','gable')
  fence(0,0,w*.90,d*.86,h*.35,'steel')
  self.box(w*.29,.0,z,w*.35,d*.77,.12,'sand')
  if mid:
   for j in range(3):
    self.box(w*.29,y+.9+j*d*.27,z+.12,1.12,.75,.49,'orange')
    self.box(w*.29,y+.9+j*d*.27,z+.61,.66,.53,.35,'steel')
  door(-w*.23,d*.19-d*.30-.05,1.67,2.02,'steel')
 elif f=='ranger':
  for a in (-1,1):
    for b in (-1,1):self.box(a*w*.27,b*d*.24,z,.19,.19,h*.35,'wood')
  self.box(0,0,z+h*.35,w*.74,d*.70,h*.47,'wood')
  self.gable(0,0,z+h*.82,w*.81,d*.77,.62,'green')
  self.box(0,y+.61,z+h*.33,w*.75,.62,.17,'wood')
  if mid:
   for a in (-1,1):self.window(a*w*.18,-d*.35-.06,z+h*.55,.68,.72,'green')
   self.ramp(0,y+.17,z,w*.24,1.5,h*.35,'wood')
 elif f=='charge':
  shell(0,.14,w*.83,d*.77,h,'steel','blue','flat')
  self.box(0,.14-d*.385-.05,z+.64,w*.71,.14,h*.46,'glass')
  self.box(0,.14-d*.385-.22,z+.58,w*.77,.45,.15,'steel')
  if mid:
   for a in (-1,1):self.box(a*w*.29,y+.29,z,.28,.29,.85,'blue');self.box(a*w*.29,y+.12,z+.54,.19,.05,.18,'black')
  self.box(0,y+.08,z+h*.76,w*.5,.18,.19,'teal')
 elif f=='grid':
  # Inert appearance, fictional enhanced shelter. No verified disaster resistance or electrical designs.
  shell(-w*.12,.3,w*.62,d*.71,h,'steel','teal','hip')
  shell(w*.31,.3,w*.26,d*.65,h*.75,'white','teal','flat')
  self.ramp(-w*.12,.30,z+h,w*.59,d*.68,.36,'glass')
  door(-w*.12,.3-d*.355-.05,.90,1.91,'steel')
  if mid:
   for i in range(2):self.box(w*.33,-d*.23+i*.81,z,.62,.60,1.18,'teal')
 elif f=='fodder':
  shell(-w*.16,.23,w*.53,d*.69,h*.61,'steel','green','gable')
  for a in (-1,1):
   self.cyl(w*.30,a*d*.23,z,.67,h*.86,'silver',segments=10 if near else 6);self.cyl(w*.30,a*d*.23,z+h*.86,.67,.29,'green',.25,segments=10 if near else 6)
  door(-w*.16,.23-d*.345-.05,1.65,1.88,'steel')
  if mid:crate(-w*.24,y+.24,1.2,.72,.53,'gold')
 elif f=='moth':
  shell(0,.22,w*.83,d*.74,h,'wood','purple','hip')
  # covered screened exterior bays, not insect breeding instructions
  for a in (-1,1):
   self.box(a*w*.23,.22-d*.37-.06,z+.81,w*.31,.12,1.10,'dark')
   if near:
    for j in range(5):self.box(a*w*.23-w*.12+j*w*.06,.22-d*.37-.13,z+.84,.04,.06,1.03,'wood')
  door(0,.22-d*.37-.06,.73,1.82)
  self.box(0,.22-d*.37-.15,z+h*.77,w*.63,.09,.14,'purple')
 elif f=='beetle':
  shell(0,.3,w*.83,d*.70,h,'wood','green','gable')
  self.box(0,.3-d*.35-.06,z+.64,w*.70,.13,h*.46,'dark')
  if mid:
   for a in (-1,1):self.box(a*w*.22,.3-d*.35-.14,z+.86,.36,.10,.27,'teal')
   self.box(0,.3-d*.35-.15,z+.51,w*.78,.27,.11,'wood')
 elif f=='coir':
  canopy(0,d*.21,w*.84,d*.34,h,'sand')
  for a in (-1,1):
   self.box(a*w*.22,-d*.18,z,w*.35,d*.38,.19,'wood')
   if mid:
    for i in range(4 if near else 2):self.cyl(a*w*.22+w*.06*(i%2-.5),-d*.18+(i//2-.5)*.39,z+.19,.19,.24,'clay',.14,segments=6)
 elif f=='pond':
  self.box(-w*.12,.10,z,w*.66,d*.74,.10,'teal')
  for a in (-1,1):
   self.box(-w*.12+a*w*.34,.10,z,.19,d*.77,.21,'sand')
   self.box(-w*.12,.10+a*d*.38,z,w*.68,.19,.21,'sand')
  shell(w*.36,d*.20,w*.24,d*.34,h,'wood','teal','gable')
  self.box(w*.36,-d*.17,z,w*.23,d*.28,.22,'steel')
  self.box(w*.36,-d*.17,z+.22,w*.19,d*.24,.09,'teal')
  if mid:self.box(w*.05,0,z+.15,.48,d*.73,.11,'wood')
 if near:self.box(0,y+.06,z+.015,w*.45,.14,.05,'sand')
 if self.l==2:self.box(0,y+.06,z+.01,w*.31,.10,.035,'sand')
 if self.l==0:
  for i in range(4):self.box(-w*.24+i*w*.16,y+.14,z+.015,w*.10,.14,.03,'sand')
Mesh.build=site_build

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
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT,'Priority_Resilience_008.blend'),compress=True)
bpy.ops.object.select_all(action='DESELECT')
for obs in groups.values():
 for o in obs:
  if o['tier']!='MASTER':o.hide_set(False);o.select_set(True)
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT,'Priority_Resilience_008.glb'),export_format='GLB',use_selection=True,export_extras=True,export_vertex_color='ACTIVE')
json.dump({'assets':rows,'asset_count':len(rows),'blender':bpy.app.version_string,'material':'single vertex color opaque, no textures'},open(os.path.join(OUT,'manifest.json'),'w'),indent=2)
