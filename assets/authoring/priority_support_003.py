import bpy, math, random, json, os
from mathutils import Vector
from math import sin,cos,pi
O=os.path.dirname(os.path.abspath(__file__))
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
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
spec=[
('PVT-000001','Two-person hand-pulled heavy freight cart','heavycart'),
('PVT-000002','Early town refuse collection handcart','refuse'),
('PVT-000003','Animal hitching post and watering stop','hitchstop'),
('PVT-000004','Pack-animal bridge / narrow ford module','ford'),
('PVT-000005','Cold storage refrigerated truck','reefertruck'),
('PVT-000006','Food delivery refrigerated van','reefervan'),
('PVT-000007','Food truck mobile kitchen','foodtruck'),
('PVT-000008','Electric utility line repair truck','utility'),
('PVT-000009','Telecom maintenance van','telecom'),
('PVT-000010','Animal-drawn crop cart coupling','coupling'),
('PVT-000011','Ox-drawn crop wagon loading attachment','wagonload'),
('PVT-000012','Horse-drawn field freight hitch','freighthitch'),
]
spec=[
('PST-000001','Tractor with agricultural hitch','tractorhitch'),
('PST-000002','Flood early-warning siren and gauge post','siren'),
('PST-000003','Water pipe repair trench and valve access module','trench'),
]
white=(.71,.73,.69);blue=(.14,.29,.36);teal=(.11,.32,.28);gray=(.35,.36,.35);yellow=(.66,.42,.09);red=(.55,.14,.08);water=(.035,.18,.21)
def build(kind,d,seed):
 b=Build(d,seed)
 if kind=='tractorhitch':
  # Standalone decorative linkage art, attach visually to existing checked row-crop tractor.
  b.box((0,0,.34),(.86,.24,.30),iron)
  for s in [-1,1]:
   b.beam((s*.36,-.08,.37),(s*.47,.66,.24),.054,gray)
   b.beam((s*.47,.66,.24),(s*.30,.79,.21),.050,gray)
   b.ring((s*.42,.71,.24),.052,.053,.015,iron)
   if d>=8:b.box((s*.39,-.02,.34),(.15,.18,.21),silver if False else gray)
  b.beam((0,-.04,.65),(0,.57,.31),.045,iron)
  b.beam((-.32,.76,.22),(.32,.76,.22),.047,iron)
  b.ring((0,.81,.22),.08,.08,.015,gray)
 elif kind=='siren':
  b.box((0,0,.1),(.66,.66,.20),stone);b.beam((0,0,.19),(0,0,2.6),.065,gray,max(5,d))
  b.box((0,0,.91),(.31,.22,.45),gray);b.box((0,-.122,.99),(.21,.015,.29),yellow)
  b.beam((0,0,2.44),(0,0,2.62),.12,iron,max(5,d))
  # Inert warning horn silhouette and rain cap, no electrical or acoustic function.
  dst=max(6,d*2);vv=[]
  for y,r,z in [(0,.11,2.62),(-.21,.22,2.62),(-.30,.22,2.62),(-.30,.17,2.62),(-.12,.09,2.62)]:
   for i in range(dst):t=2*pi*i/dst;vv.append((r*cos(t),y,z+r*sin(t)))
  ff=[]
  for j in range(4):
   for i in range(dst):ff.append((j*dst+i,j*dst+(i+1)%dst,(j+1)*dst+(i+1)%dst,(j+1)*dst+i))
  ff +=[tuple(range(4*dst,5*dst))]
  b.add(vv,ff,red)
  b.box((.49,0,.7),(.16,.18,1.4),white)
  if d>=8:
   for i in range(6):b.box((.49,-.101,.25+i*.18),(.10,.012,.026),black)
 elif kind=='trench':
  b.box((0,0,.08),(3.8,2.6,.16),stone)
  for s in [-1,1]:
   b.box((0,s*.92,.35),(3.62,.57,.54),wood)
   b.box((0,s*1.10,.65),(3.65,.20,.12),grass)
   if d>=8:
    for x in [-1.52,-.76,0,.76,1.52]:b.box((x,s*.62,.38),(.10,.12,.56),wood)
  b.beam((-1.5,0,.22),(1.5,0,.22),.16,blue,max(6,d))
  b.beam((-.34,0,.22),(.34,0,.22),.22,gray,max(6,d))
  b.beam((0,0,.23),(0,0,.65),.065,gray)
  b.ring((0,0,.69),.18,.18,.025,red,plane='XY')
  b.beam((-.13,0,.69),(.13,0,.69),.025,red)
  if d>=8:
   for s in [-1,1]:b.box((s*1.53,0,.22),(.20,.44,.17),gray)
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
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(O,'Priority_Support_003.blend'),compress=True)
bpy.ops.object.select_all(action='DESELECT')
for obs in groups.values():
 for o in obs:
  if o['tier']!='MASTER':o.hide_set(False);o.select_set(True)
bpy.ops.export_scene.gltf(filepath=os.path.join(O,'Priority_Support_003.glb'),export_format='GLB',use_selection=True,export_extras=True,export_vertex_color='ACTIVE')
json.dump(meta,open(os.path.join(O,'priority_support_003_manifest.json'),'w'),indent=2)
