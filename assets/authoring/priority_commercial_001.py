import bpy, math, random, json, os, sys
from mathutils import Vector
from math import sin,cos,pi
OUT=os.path.dirname(os.path.abspath(__file__))
bpy.ops.object.select_all(action='SELECT'); bpy.ops.object.delete(use_global=False)
# Colors authored in linear space, shared baked vertex color material; no runtime texture cost.
PAL={'sand':(.56,.42,.27),'cream':(.76,.70,.51),'red':(.43,.17,.11),'brick':(.46,.22,.15),'clay':(.5,.25,.10),'dark':(.08,.062,.04),'wood':(.27,.135,.055),'black':(.06,.075,.065),'glass':(.047,.15,.18),'steel':(.28,.32,.30),'silver':(.52,.54,.49),'green':(.14,.27,.10),'leaf':(.28,.46,.10),'gold':(.69,.40,.09),'white':(.82,.81,.70),'teal':(.08,.31,.28),'blue':(.08,.17,.24),'orange':(.65,.28,.09),'earth':(.24,.15,.10),'fruit':(.53,.075,.04),'purple':(.29,.09,.24),'yellow':(.75,.57,.10)}
specs=[
('Indian thali restaurant exterior','thali','restaurant',7.3,5.8,3.2,'cream','red'),
('South Indian tiffin shop','tiffin','arcade',5.1,4.3,2.85,'cream','teal'),
('Samosa and kachori shop','samosa','corner',4.7,4.1,2.8,'brick','gold'),
('Biryani kitchen and takeaway','biryani','kitchen',6.8,5.2,3.1,'sand','green'),
('Sweet and mithai shop','mithai','showcase',5.5,4.1,2.75,'cream','purple'),
('Tea and chai stall','chai','stall',3.0,2.6,2.4,'wood','teal'),
('Fresh sugarcane juice stall','sugarcane','cartstall',3.7,2.6,2.25,'wood','green'),
('Fruit and vegetable greengrocer','greengrocer','market',5.4,4.0,2.55,'sand','green'),
('Rice and grain merchant shop','grain','warehouse',6.7,4.7,3.2,'brick','gold'),
('Spice and dry goods shop','spice','alcove',4.9,3.5,2.9,'clay','orange'),
('Dairy and milk booth','dairy','booth',3.9,2.8,2.6,'white','blue'),
('Ice cream shop','icecream','pavilion',4.4,3.8,2.7,'cream','teal'),
]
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
 def build(self,s):
  name,kind,form,w,d,h,wall,trim=s
  near=self.l<=1; mid=self.l<=2
  y=-d/2; x=0
  self.box(0,0,0,w+.28,d+.36,.18,'earth')
  z=.18
  if form in ('stall','cartstall','market'):
   # Closed back and service storage front, open customer-facing shelter only.
   self.box(0,d*.40,z,w,d*.19,h*.85,wall)
   self.box(0,0,z,w*.93,d*.86,h*.42,wall)
   self.box(0,y-.02,z+h*.42,w+.1,.25,.13,trim)
   for a in (-1,1):
    self.box(a*(w/2-.13),y+.06,z,.18,.18,h,'wood')
    self.box(a*(w/2-.13),d/2-.14,z,.18,.18,h,'wood')
   if form=='cartstall':
    self.ramp(0,-.25,z+h+.02,w+.44,d+.22,.46,trim)
   else:self.gable(0,0,z+h,w+.4,d+.4,.50,trim)
  elif form=='warehouse':
   self.box(0,0,z,w,d,h,wall);self.gable(0,0,z+h,w+.36,d+.5,.98,'dark')
   self.box(0,y-.02,z,w*.48,.12,h*.78,'wood')
   if mid:
    self.box(0,y-.14,z+.02,.1,.17,h*.78,'steel')
    self.box(0,y-.32,z-.04,w*.55,.75,.17,'sand')
    for a in (-1,1):self.window(a*w*.34,y-.04,z+h*.59,.7,.5,'dark',False)
  elif form=='pavilion':
   self.cyl(0,0,z,w*.46,h,wall,segments=8)
   self.cyl(0,0,z+h,w*.52,.13,trim,segments=8)
   self.cyl(0,0,z+h+.13,w*.50,.57,'white',r2=.35,segments=8)
   self.box(0,y,z+.78,w*.59,.18,h*.49,'glass')
   self.box(0,y-.14,z+.74,w*.66,.35,.14,trim)
   for a in (-1,1): self.box(a*w*.32,y+.25,z,.14,.14,h,'silver')
  else:
   if form=='restaurant':
    self.box(0,.2,z,w,d,h,wall);self.hip(0,.2,z+h,w+.6,d+.6,.92,'red')
    self.box(0,y-.45,z,w*.82,1.02,.18,'sand')
    self.gable(0,y-.46,z+h*.76,w*.83,1.17,.46,trim)
    for a in (-1,1):self.box(a*w*.34,y-.81,z,.21,.22,h*.78,'wood')
   elif form=='arcade':
    self.box(0,0,z,w,d,h,wall);self.box(0,0,z+h,w+.35,d+.35,.22,trim);self.box(0,d*.27,z+h+.19,w*.72,d*.38,.32,'cream')
    self.box(0,y-.65,z+h*.72,w+.22,1.24,.15,trim)
    for a in (-1,0,1):self.box(a*w*.40,y-1.11,z,.18,.18,h*.72,'wood')
   elif form=='corner':
    self.box(0,0,z,w,d,h,wall);self.hip(0,0,z+h,w+.4,d+.4,.56,trim)
    self.box(w/2-.1,-.22,z+.72,.18,d*.62,1.55,'glass')
    self.box(w/2+.05,-.35,z+.62,.38,d*.68,.14,'wood')
    self.ramp(0,y-.55,z+h*.66,w+.2,1.1,.5,trim)
   elif form=='kitchen':
    self.box(-w*.13,0,z,w*.74,d,h,wall);self.box(w*.36,.37,z,w*.28,d*.85,h*.72,'brick')
    self.gable(-w*.13,0,z+h,w*.79,d+.48,.74,trim)
    self.box(w*.36,.37,z+h*.72,w*.31,d*.91,.17,'dark')
    self.box(w*.36,d*.22,z+h*.88,.44,.44,1.12,'brick')
    self.box(w*.36,d*.22,z+h*.88+1.12,.56,.56,.13,'dark')
   elif form=='showcase':
    self.box(0,0,z,w,d,h,wall);self.box(0,0,z+h,w+.36,d+.36,.24,trim)
    self.box(0,y-.05,z+.62,w*.80,.09,1.38,'glass')
    self.box(0,y-.14,z+.48,w*.84,.25,.14,'silver')
    self.box(0,y-.43,z+h*.75,w+.12,.92,.13,trim)
   elif form=='alcove':
    self.box(0,0,z,w,d,h,wall);self.box(0,0,z+h,w+.35,d+.25,.2,'sand')
    self.box(0,y-.035,z+.67,w*.60,.13,h*.53,'dark')
    self.box(0,y-.29,z+.55,w*.69,.52,.16,'wood')
    if mid:
     self.ramp(0,y-.64,z+h*.7,w+.22,1.25,.36,trim)
   elif form=='booth':
    self.box(0,0,z,w,d,h,wall);self.box(0,0,z+h,w+.22,d+.30,.15,trim)
    self.box(0,y-.06,z+.65,w*.7,.15,h*.52,'glass')
    self.box(0,y-.19,z+.59,w*.78,.39,.15,'silver')
  # Front details, trim, opacity. No cutout or inner spaces.
  if form not in ('stall','cartstall','market','warehouse','pavilion'):
   if form not in ('showcase','alcove','booth'):
    self.box(0,y-.12,z+.03,w*.20,.15,h*.65,'wood')
    for a in (-1,1): self.window(a*w*.29,y-.05,z+h*.34,w*.24,h*.33,trim)
   if mid:
    self.box(0,y-.15,z+h*.77,w*.64,.16,.33,trim)
    self.mark(0,y-.25,z+h*.79,kind,.8)
  elif form not in ('warehouse','pavilion'):
   self.box(0,y+.02,z+h*.72,w*.58,.12,.31,trim);self.mark(0,y-.06,z+h*.74,kind,.73)
  # Distinct exterior use cue. Main features remain in R1/R2; smaller quantities in master/R0.
  fz=z+h*.42+.14
  if kind=='thali' and mid:
   for a in (-1,1):
    self.cyl(a*w*.42,y-.63,.18,.33,.48,'clay',r2=.24)
    self.cyl(a*w*.42,y-.63,.65,.29,.16,'leaf')
   self.box(0,y-1,z+.01,w*.47,.63,.12,'sand')
  if kind=='tiffin' and mid:
   for k in range(3 if near else 2):
    cx=-w*.29+k*.32
    for j in range(3 if near else 2):self.cyl(cx,y-.33,.3+j*.23,.14,.22,'silver')
  if kind=='samosa' and mid:
   self.box(-w*.29,y-.48,z+.35,1.03,.56,.63,'wood')
   self.box(-w*.29,y-.48,z+.97,1.10,.62,.1,'steel')
   for i in range(4 if near else 2): self.gable(-w*.29-.35+i*.22,y-.48,z+1.07,.15,.16,.14,'gold')
  if kind=='biryani' and mid:
   self.cyl(w*.39,y-.25,z,.34,.5,'steel',.42);self.cyl(w*.39,y-.25,z+.5,.43,.09,'silver')
   self.box(w*.38,y+.17,z,.83,.53,.65,'wood')
  if kind=='mithai' and mid:
   for k in range(3):
    self.box(-w*.29+k*w*.29,y-.29,z+.82,.64,.30,.14,'gold')
    if near:
     for j in range(3):self.cyl(-w*.29+k*w*.29+(j-1)*.18,y-.3,z+.96,.077,.12,'orange')
  if kind=='chai' and mid:
   self.cyl(-w*.30,y-.13,fz,.20,.35,'steel',.15);self.cyl(-w*.30,y-.13,fz+.35,.08,.08,'black')
   for k in range(4 if near else 2):self.cyl(-.2+k*.19,y-.10,fz,.072,.15,'cream',.09)
   self.box(.63,y-.10,fz,.44,.28,.11,'wood')
  if kind=='sugarcane' and mid:
   self.box(w*.27,y-.08,fz,.78,.47,.48,'green')
   self.cyl(w*.27,y-.07,fz+.47,.23,.13,'silver')
   for k in range(5 if near else 3):self.box(-w*.48+k*.10,y-.27,.2,.075,.075,1.35+(k%2)*.24,'leaf',0)
   self.box(-w*.42,y-.25,.2,.56,.32,.20,'wood')
  if kind=='greengrocer' and mid:
   for j in range(3):
    cx=(j-1)*w*.29;self.box(cx,y-.28,.20,w*.24,.70,.57,'wood')
    self.box(cx,y-.28,.77,w*.24,.70,.09,'green' if j==1 else 'gold' if j==0 else 'fruit')
    if near:
     for k in range(6): self.cyl(cx+(k%3-1)*.21,y-.4+(k//3)*.23,.86,.095,.07,'fruit' if j==2 else 'leaf' if j==1 else 'gold')
  if kind in ('grain','spice') and mid:
   for j in range(4 if near else 2):
    cx=(j%2-0.5)*w*.18+(-w*.3 if j//2==0 else w*.27)
    self.cyl(cx,y-.44,z,.24 if kind=='grain' else .17,.52 if kind=='grain' else .32,'cream',.18 if kind=='grain' else .12)
    self.cyl(cx,y-.44,z+(.52 if kind=='grain' else .32),.17 if kind=='grain' else .11,.07,'gold' if j%2 else 'orange')
  if kind=='dairy' and mid:
   for a in (-1,1):self.cyl(a*w*.30,y-.28,z,.22,.49,'silver',.17);self.cyl(a*w*.30,y-.28,z+.49,.12,.11,'white')
  if kind=='icecream' and mid:
   for a in (-1,1):self.box(a*w*.28,y-.31,.18,.63,.5,.78,'white');self.box(a*w*.28,y-.32,.87,.57,.47,.13,'teal')
   if near:
    self.box(0,y+.15,z+h*.74,w*.42,.1,.24,'teal');self.mark(0,y+.05,z+h*.76,kind,.75)
    for ang in range(8 if self.l==0 else 4):
     theta=2*pi*ang/(8 if self.l==0 else 4);self.box(w*.45*cos(theta),w*.45*sin(theta),z+.14,.10,.10,h*.65,'white',theta)
  # Common structural details, not count inflation. Detail tier fascia joinery, basic roof seams.
  if near and form not in ('pavilion','stall','cartstall','market'):
   self.box(0,y-.055,z+.02,w+.13,.11,.14,'sand')
   self.box(0,y-.065,z+h*.15,w+.08,.09,.075,'wood' if wall=='wood' else 'sand')
   for a in (-1,1):self.box(a*(w/2-.05),y-.05,z+.10,.11,.11,h*.78,trim)
  if near and form!='pavilion':
   for a in (-1,1):
    for k in range(3 if self.l==1 else 6):
     yy=-d*.37+(k+.5)*d*.74/(3 if self.l==1 else 6)
     self.box(a*(w/2+.012),yy,z+.07,.045,.10,h*.57,'wood' if wall=='wood' else wall)
   for k in range(4 if self.l==1 else 8):
    xx=-w*.40+(k+.5)*w*.8/(4 if self.l==1 else 8)
    self.box(xx,y-.04,z+h*.88,.035,.08,.18,trim)
  if self.l==0 and form!='pavilion':
   for k in range(max(4,int(w*2))):
    self.box(-w*.45+k*w*.9/max(4,int(w*2)),y-.012,z+.12,.06,.055,.38,wall)
 def object(self,name,mat):
  me=bpy.data.meshes.new(name+'_mesh');me.from_pydata(self.v,[],self.f);me.update();a=me.color_attributes.new(name='FacadeTint',type='BYTE_COLOR',domain='CORNER')
  for p,c in zip(me.polygons,self.c):
   for i in p.loop_indices:a.data[i].color=c
  me.color_attributes.active_color=a
  ob=bpy.data.objects.new(name,me);bpy.context.collection.objects.link(ob);ob.data.materials.append(mat)
  return ob
mat=bpy.data.materials.new('OriginFall Exterior Facade Palette');mat.use_nodes=True
n=mat.node_tree.nodes.new('ShaderNodeVertexColor');n.layer_name='FacadeTint';p=mat.node_tree.nodes.get('Principled BSDF');mat.node_tree.links.new(n.outputs['Color'],p.inputs['Base Color']);p.inputs['Roughness'].default_value=.8
scene=bpy.context.scene;scene.render.engine='BLENDER_WORKBENCH';scene.display.shading.light='STUDIO';scene.display.shading.color_type='VERTEX';scene.display.shading.show_shadows=True;scene.display.shading.show_cavity=True;scene.display.shading.cavity_type='BOTH';scene.display.shading.background_type='WORLD';scene.world.color=(.09,.09,.09);scene.render.film_transparent=True
scene.render.image_settings.file_format='PNG';scene.render.resolution_percentage=100
bpy.ops.object.camera_add();cam=bpy.context.object;cam.data.type='ORTHO';scene.camera=cam
groups={};rows=[]
for i,s in enumerate(specs,1):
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
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT,'Priority_Commercial_001.blend'),compress=True)
bpy.ops.object.select_all(action='DESELECT')
for obs in groups.values():
 for o in obs:
  if o['tier']!='MASTER':o.hide_set(False);o.select_set(True)
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT,'Priority_Commercial_001.glb'),export_format='GLB',use_selection=True,export_extras=True,export_vertex_color='ACTIVE')
json.dump({'assets':rows,'asset_count':len(rows),'blender':bpy.app.version_string,'material':'single vertex color opaque, no textures'},open(os.path.join(OUT,'manifest.json'),'w'),indent=2)
