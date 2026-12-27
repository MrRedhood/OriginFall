import bpy, math, random, json, os
from mathutils import Vector
from math import sin,cos,pi
O=os.path.dirname(os.path.abspath(__file__))
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
spec=[
('PTE-000001','Horse collar, bridle, reins and draft traces','horse'),
('PTE-000002','Ox yoke, neck padding and hitch fittings','ox'),
('PTE-000003','Donkey/mule cart harness and load straps','donkey'),
('PTE-000004','Camel draft harness and cargo lashings','camel'),
('PTE-000005','Cart wheel repair kit and spare wheel','repair'),
('PTE-000006','Cart brake and wheel chock set','brake'),
('PTE-000007','Rural cart route milestone and road sign','sign'),
('PTE-000008','Farm manure collection cart attachment','manure'),
('PTE-000009','Timber logging cart attachment','logging'),
('PTE-000011','Horse/mule animal trailer loading gate','gate'),
('PTE-000012','Cart loading ramp and cargo scale','scale')]
wood=(.36,.19,.075); pale=(.55,.34,.16); hide=(.24,.10,.047); black=(.075,.058,.045); iron=(.22,.24,.24); brass=(.44,.31,.11); cloth=(.50,.38,.19); stone=(.32,.31,.26); red=(.27,.09,.045); grass=(.24,.31,.14)
m=bpy.data.materials.new('OriginFall warm earth/metal baked palette');m.use_nodes=True
n=m.node_tree.nodes.new('ShaderNodeVertexColor');n.layer_name='Paint';p=m.node_tree.nodes.get('Principled BSDF');m.node_tree.links.new(n.outputs['Color'],p.inputs['Base Color']);p.inputs['Roughness'].default_value=.82
class Build:
 def __init__(self,detail,seed):
  self.v=[];self.f=[]; self.c=[];self.detail=detail;self.r=random.Random(seed)
 def add(self,v,f,col):
  o=len(self.v);self.v+=v;self.f += [tuple(o+i for i in x) for x in f]
  for _ in v:
   k=.91+.16*self.r.random();self.c.append(tuple(min(1,k*x) for x in col)+(1,))
 def box(self,center,size,col,ang=0):
  x,y,z=center;a,b,c=[i/2 for i in size];vs=[]
  for i,j,k in [(-1,-1,-1),(1,-1,-1),(1,1,-1),(-1,1,-1),(-1,-1,1),(1,-1,1),(1,1,1),(-1,1,1)]:
   u=i*a;v=j*b;vs.append((x+u*cos(ang)-v*sin(ang),y+u*sin(ang)+v*cos(ang),z+k*c))
  self.add(vs,[(0,3,2,1),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)],col)
 def beam(self,a,b,rad,col,sides=None):
  sides=sides or max(3,self.detail);a=Vector(a);b=Vector(b);axis=(b-a).normalized();ref=Vector((0,0,1)) if abs(axis.z)<.85 else Vector((1,0,0));u=axis.cross(ref).normalized();v=axis.cross(u)
  vs=[tuple(t+rad*(u*cos(2*pi*j/sides)+v*sin(2*pi*j/sides))) for t in [a,b] for j in range(sides)]
  fs=[tuple(reversed(range(sides))),tuple(range(sides,sides*2))]+[(i,(i+1)%sides,(i+1)%sides+sides,i+sides) for i in range(sides)]
  self.add(vs,fs,col)
 def tube(self,pts,r,col,closed=False,sides=None):
  sides=sides or max(3,self.detail//2);cs=len(pts)
  if closed:seq=pts+[pts[0]]
  else:seq=pts
  vs=[]
  for i,point in enumerate(pts):
   pre=Vector(pts[(i-1)%cs] if closed or i else pts[0]); nxt=Vector(pts[(i+1)%cs] if closed or i<cs-1 else pts[-1]);axis=(nxt-pre).normalized();ref=Vector((0,0,1)) if abs(axis.z)<.92 else Vector((1,0,0));u=axis.cross(ref).normalized();v=axis.cross(u)
   vs += [tuple(Vector(point)+r*(cos(2*pi*j/sides)*u+sin(2*pi*j/sides)*v)) for j in range(sides)]
  f=[]
  for i in range(cs if closed else cs-1):
   j=(i+1)%cs
   for k in range(sides):f.append((i*sides+k,i*sides+(k+1)%sides,j*sides+(k+1)%sides,j*sides+k))
  if not closed:f += [tuple(reversed(range(sides))),tuple(range((cs-1)*sides,cs*sides))]
  self.add(vs,f,col)
 def ring(self,center,a,b,r,col,plane='XZ',start=0,end=2*pi):
  x,y,z=center; N=max(6,self.detail*2);closed=abs(end-start-2*pi)<.01
  pts=[]
  for j in range(N if closed else N+1):
   ang=start+(end-start)*j/N;u=a*cos(ang);v=b*sin(ang)
   pts.append((x+u,y,z+v) if plane=='XZ' else (x+u,y+v,z))
  self.tube(pts,r,col,closed)
 def wedge(self,center,sz,col):
  x,y,z=center;a,b,h=sz;vs=[(x-a/2,y-b/2,z),(x+a/2,y-b/2,z),(x+a/2,y+b/2,z),(x-a/2,y+b/2,z),(x-a/2,y-b/2,z+h),(x-a/2,y+b/2,z+h)]
  self.add(vs,[(0,3,2,1),(0,1,4),(3,5,2),(0,4,5,3),(4,1,2,5)],col)
 def mesh(self,id,tier):
  me=bpy.data.meshes.new(id+'_'+tier);me.from_pydata(self.v,[],self.f);me.update()
  attr=me.color_attributes.new(name='Paint',type='BYTE_COLOR',domain='POINT')
  for a,c in zip(attr.data,self.c):a.color=c
  me.color_attributes.active_color=attr
  ob=bpy.data.objects.new(id+'_'+tier,me);bpy.context.collection.objects.link(ob);ob.data.materials.append(m);ob['id']=id;ob['tier']=tier
  # Keep ground pivots; center horizontal bbox.
  mn=[min(v[i] for v in self.v) for i in range(3)];mx=[max(v[i] for v in self.v) for i in range(3)]
  for v in me.vertices:v.co.x-=(mx[0]+mn[0])/2;v.co.y-=(mx[1]+mn[1])/2;v.co.z-=mn[2]
  me.calc_loop_triangles();return ob
def build(kind,d,seed):
 b=Build(d,seed)
 if kind=='horse':
  b.ring((0,0,.7),.33,.57,.07,hide);b.ring((0,-.055,.7),.30,.51,.036,black)
  for s in [-1,1]:
   b.tube([(s*.28,0,.5),(s*.40,.27,.35),(s*.49,.55,.17)],.022,hide)
   b.ring((s*.33,.035,.69),.05,.068,.012,brass)
  b.ring((0,.48,.13),.21,.30,.016,hide,'XY')
  b.tube([(-.25,.22,.9),(0,.25,.77),(.25,.22,.9)],.035,hide)
  b.beam((-.14,.18,.69),(.14,.18,.69),.014,iron)
 elif kind=='ox':
  b.tube([(-1.05,0,.61),(-.73,0,.72),(-.43,0,.52),(0,0,.5),(.43,0,.52),(.73,0,.72),(1.05,0,.61)],.10,wood,sides=max(6,d))
  for x in [-.53,.53]:
   b.ring((x,0,.39),.25,.36,.035,pale,start=.05,end=pi*1.95)
   b.ring((x,-.04,.38),.20,.28,.045,hide,start=pi,end=2*pi)
   if d>=8:
    b.ring((x,.11,.64),.055,.075,.012,iron)
  b.ring((0,.14,.44),.09,.11,.023,iron)
 elif kind=='donkey':
  b.box((0,0,.46),(.64,.72,.09),cloth);b.tube([(-.34,-.3,.48),(-.24,-.3,.65),(0,-.3,.72),(.24,-.3,.65),(.34,-.3,.48)],.043,pale)
  for s in [-1,1]:
   b.box((s*.38,0,.28),(.24,.56,.37),hide);b.box((s*.38,0,.49),(.28,.58,.055),cloth)
   for y in [-.18,.18]:b.tube([(s*.18,y,.55),(s*.50,y,.48),(s*.5,y,.17)],.025,black)
  b.ring((0,.06,.38),.32,.45,.023,hide)
 elif kind=='camel':
  b.box((0,0,.50),(.72,.91,.13),cloth);b.box((0,0,.56),(.64,.83,.05),red)
  for y in [-.32,.32]:
   b.tube([(-.38,y,.45),(-.27,y,.72),(0,y,.86),(.27,y,.72),(.38,y,.45)],.05,pale)
  for s in [-1,1]:
   b.tube([(s*.28,-.41,.52),(s*.41,-.16,.37),(s*.42,.35,.19)],.022,hide)
   b.ring((s*.37,.17,.36),.09,.11,.012,brass)
  for y in [-.28,0,.28]:b.ring((0,y,.48),.42,.24,.023,hide)
 elif kind=='repair':
  b.ring((0,.08,.48),.45,.45,.045,wood);b.ring((0,.08,.48),.488,.488,.014,iron)
  b.beam((0,.01,.48),(0,.15,.48),.09,pale)
  for i in range(8 if d>4 else 5):
   a=2*pi*i/(8 if d>4 else 5);b.beam((.08*cos(a),.08,.48+.08*sin(a)),(.42*cos(a),.08,.48+.42*sin(a)),.015,pale,4)
  b.box((.40,-.33,.13),(.46,.30,.26),wood);b.box((.40,-.33,.27),(.49,.33,.04),pale);b.beam((-.30,-.4,.045),(-.02,-.35,.045),.024,pale);b.box((-.03,-.35,.055),(.12,.08,.08),iron)
  if d>=8:b.beam((-.28,-.25,.04),(-.05,-.2,.04),.012,iron)
 elif kind=='brake':
  b.wedge((-.32,0,0),(.35,.23,.21),wood);b.wedge((.31,0,0),(.35,.23,.21),wood)
  for x in [-.32,.31]:b.ring((x,-.12,.11),.06,.04,.012,iron)
  b.beam((-.35,.33,.06),(.35,.33,.06),.025,iron);b.beam((.15,.33,.07),(.31,.33,.57),.025,iron);b.beam((.31,.24,.57),(.31,.43,.57),.036,hide);b.box((-.32,.32,.12),(.21,.13,.12),wood)
 elif kind=='sign':
  b.box((0,0,.26),(.41,.31,.52),stone);b.tube([(.42,.08,0),(.42,.08,1.45)],.055,pale,False,max(3,d))
  b.box((.42,.08,1.26),(.78,.07,.20),wood);b.box((.27,.08,1.03),(.63,.07,.16),pale)
  b.box((0,-.161,.33),(.26,.015,.08),black)
  if d>=8:
   for x in [-.75,-.43,-.17]:b.box((x,.24,.06),(.16,.13,.12),stone,.2)
 elif kind=='manure':
  b.box((0,0,.13),(1.28,.94,.11),wood)
  for x in [-.63,.63]:b.box((x,0,.36),(.08,.94,.49),wood)
  for y in [-.46,.46]:b.box((0,y,.36),(1.26,.075,.49),pale)
  for x in [-.53,.53]:
   for y in [-.38,.38]:b.box((x,y,.36),(.07,.07,.55),black)
  if d>=8:
   for i in range(5):b.box((-.48+.24*i,0,.20),(.20,.81,.03),pale)
  for x in [-.4,.4]:b.ring((x,-.49,.47),.035,.045,.012,iron)
 elif kind=='logging':
  for y in [-.64,.64]:
   b.box((0,y,.12),(1.42,.17,.20),wood)
   for s in [-1,1]:
    b.beam((s*.52,y,.16),(s*.68,y,.73),.055,pale)
    b.ring((s*.68,y,.64),.06,.06,.014,iron)
  for s in [-1,1]:b.box((s*.36,0,.10),(.09,1.48,.13),wood)
  b.tube([(-.70,-.64,.68),(-.85,-.2,.22),(-.62,.64,.50)],.025,hide)
 elif kind=='plough':
  b.tube([(0,-1.2,.65),(0,-.55,.45),(0,.4,.28),(0,.65,.13)],.065,pale)
  b.beam((-.44,-1.19,.65),(.44,-1.19,.65),.045,wood)
  b.ring((0,-1.24,.63),.085,.085,.022,iron)
  b.beam((0,.15,.36),(-.27,.65,.80),.035,wood);b.beam((0,.15,.36),(.27,.65,.80),.035,wood)
  b.wedge((0,.53,.02),(.40,.46,.15),iron)
 elif kind=='gate':
  b.box((0,0,.12),(1.55,1.32,.19),wood)
  for s in [-1,1]:
   b.box((s*.73,0,.63),(.07,1.28,.11),iron)
   for y in [-.57,0,.57]:b.box((s*.73,y,.40),(.08,.08,.78),iron)
  for y in [i*.19-.57 for i in range(7 if d>4 else 4)]:b.box((0,y,.23),(1.37,.055,.035),pale)
  b.beam((-.65,-.61,.26),(.65,-.61,.26),.04,iron)
 elif kind=='scale':
  # New cargo weighing platform; place alongside already verified INF-000094 ramp.
  b.box((0,0,.11),(1.09,.94,.18),iron);b.box((0,0,.22),(1.02,.87,.08),pale);b.box((.48,.37,.50),(.10,.12,.67),iron)
  b.box((.48,.37,.82),(.30,.17,.15),iron);b.box((.48,.275,.82),(.24,.025,.095),black)
  for x in ([-.34,.34] if d>=4 else [0]):
   for y in [-.29,.29]:b.box((x,y,.035),(.16,.13,.07),black)
  if d>=8:
   for i in range(4):b.box((-.38+.24*i,0,.27),(.05,.70,.015),iron)
 return b
groups={};meta=[]
for i,(id,name,kind) in enumerate(spec):
 obs=[]
 for tier,d in [('MASTER',20),('R0',10),('R1',6),('R2',3)]:
  ob=build(kind,d,i+101).mesh(id,tier)
  obs.append(ob)
 groups[id]=obs
 meta.append({'id':id,'name':name,'runtime_triangles':{o['tier']:len(o.data.loop_triangles) for o in obs},'bounds_m':list(obs[1].dimensions),'separate_art_only':True,'attachment_fit':'future rig/vehicle scene; no mechanical or load verification'})
scene=bpy.context.scene;scene.render.engine='BLENDER_WORKBENCH';scene.display.shading.light='STUDIO';scene.display.shading.color_type='VERTEX';scene.display.shading.show_cavity=True;scene.display.shading.cavity_type='BOTH';scene.world.color=(.065,.065,.065);scene.render.film_transparent=True;scene.render.image_settings.file_format='PNG'
bpy.ops.object.camera_add();cam=bpy.context.object;cam.data.type='ORTHO';scene.camera=cam
for id,_,kind in spec:
 for aid,obs in groups.items():
  for o in obs:o.hide_render=not(aid==id and o['tier']=='R0')
 ob=groups[id][1];dims=ob.dimensions;scale=max(dims)*1.5;focus=Vector((0,0,dims.z*.44));cam.location=focus+Vector((3,-4,3))*scale;cam.rotation_euler=(focus-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.ortho_scale=scale*1.05
 scene.render.resolution_x=scene.render.resolution_y=420;scene.render.resolution_percentage=100;scene.render.filepath=os.path.join(O,id+'_R0.png');bpy.ops.render.render(write_still=True)
 scene.render.resolution_x=scene.render.resolution_y=128;scene.render.filepath=os.path.join(O,id+'_icon.png');bpy.ops.render.render(write_still=True)
for obs in groups.values():
 for o in obs:o.hide_render=False;o.hide_set(o['tier']!='R0')
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(O,'Priority_Transport_001.blend'),compress=True)
bpy.ops.object.select_all(action='DESELECT')
for obs in groups.values():
 for o in obs:
  if o['tier']!='MASTER':o.hide_set(False);o.select_set(True)
bpy.ops.export_scene.gltf(filepath=os.path.join(O,'Priority_Transport_001.glb'),export_format='GLB',use_selection=True,export_extras=True,export_vertex_color='ACTIVE')
json.dump(meta,open(os.path.join(O,'priority_transport_001_manifest.json'),'w'),indent=2)
