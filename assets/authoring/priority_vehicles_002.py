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
white=(.71,.73,.69);blue=(.14,.29,.36);teal=(.11,.32,.28);gray=(.35,.36,.35);yellow=(.66,.42,.09);glass=(.055,.10,.12);rubber=(.055,.052,.047);silver=(.51,.51,.48);red=(.55,.14,.08)
def wheels(b,width,ylist,r,d,spokes=False):
 for y in ylist:
  for s in [-1,1]:
   x=s*width*.53
   if spokes:
    b.ring((x,y,r),r*.88,r*.88,r*.07,wood,plane='YZ' if False else 'XZ') # replaced below
   # Cylinders along lateral axis, tires with inset hub.
   b.beam((x-.12,y,r),(x+.12,y,r),r,rubber,max(6,d*2))
   b.beam((x-.126,y,r),(x+.126,y,r),r*.62,gray,max(5,d))
   if d>=8:b.beam((x-.135,y,r),(x+.135,y,r),r*.21,silver,max(5,d))
def sloped_cab(b,w,y0,y1,z0,z1,col,d):
 # Closed trapezoid cabin profile follows slope, indicative opaque window surface.
 a=w/2;v=[(-a,y0,z0),(a,y0,z0),(a,y1,z0),(-a,y1,z0),(-a,y0,z1*.79),(a,y0,z1*.79),(a,y1,z1),(-a,y1,z1)]
 b.add(v,[(0,3,2,1),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)],col)
 # closed windshield, dark side glazing.
 b.box((0,y0-.012,z1*.64),(w*.79,.025,z1*.20),glass)
 for s in [-1,1]:b.box((s*(a+.012),(y0+y1)/2,z1*.70),(.025,(y1-y0)*.60,z1*.16),glass)
 b.box((0,y0-.04,z0+.10),(w*1.03,.16,.14),gray)
 for x in [-w*.32,w*.32]:b.box((x,y0-.025,z0+.29),(w*.19,.035,.12),white)
def build(kind,d,seed):
 b=Build(d,seed)
 if kind in ['heavycart','refuse']:
  wide=1.55 if kind=='heavycart' else 1.04;length=2.05 if kind=='heavycart' else 1.35;r=.46 if kind=='heavycart' else .37
  b.box((0,0,r+.14),(wide,length,.17),wood)
  for x in [-wide*.46,wide*.46]:
   b.box((x,0,r+.49),(.10,length,.62 if kind=='heavycart' else .50),pale)
   if d>=8:
    for y in [-length*.38,0,length*.38]:b.box((x,y,r+.43),(.13,.065,.64),wood)
  for y in [-length*.46,length*.46]:b.box((0,y,r+.48),(wide,.09,.58),wood)
  # Rim and spokes simplified for rolling visual, not working axle mechanism.
  for s in [-1,1]:
   x=s*(wide/2+.12);N=max(8,d*2);pts=[(x,r*cos(2*pi*i/N),r+r*sin(2*pi*i/N)) for i in range(N)]
   b.tube(pts,.055,iron,True)
   for j in range(8 if d>=8 else 4):
    t=2*pi*j/(8 if d>=8 else 4);b.beam((x,0,r),(x,r*.86*cos(t),r+r*.86*sin(t)),.025,pale,4)
   b.beam((x-.08,0,r),(x+.08,0,r),.09,wood)
  if kind=='heavycart':
   for x in [-.46,.46]:
    b.beam((x,-length*.35,r+.18),(x,-length*.99,r+.30),.058,pale,6)
    b.beam((x-.15,-length*.99,r+.30),(x+.15,-length*.99,r+.30),.035,hide,6)
   if d>=8:
    for x in [-.36,.30]:
     b.box((x,.21,r+.56),(.46,.58,.52),cloth)
  else:
   b.box((0,0,r+.77),(wide*.96,length*.95,.10),gray)
   b.box((0,.24,r+.87),(wide*.83,length*.39,.12),iron)
   b.beam((-.36,-length*.39,r+.26),(-.36,-length*.94,r+.38),.04,wood)
   b.beam((.36,-length*.39,r+.26),(.36,-length*.94,r+.38),.04,wood)
 elif kind=='hitchstop':
  b.box((0,0,.06),(3.0,1.45,.12),stone)
  for x in [-1.14,1.12]:b.box((x,.41,.65),(.18,.19,1.30),wood);b.ring((x,.26,.90),.08,.10,.017,iron)
  b.beam((-1.14,.42,1.02),(1.12,.42,1.02),.09,pale,6)
  b.box((0,-.26,.18),(1.78,.60,.27),wood)
  for x in [-.83,.83]:b.box((x,-.26,.43),(.10,.60,.43),wood)
  for y in [-.53,.02]:b.box((0,y,.43),(1.68,.10,.43),pale)
  b.box((0,-.26,.34),(1.58,.43,.035),teal)
 elif kind=='ford':
  b.box((0,0,.10),(4.9,2.4,.20),stone)
  b.box((0,0,.28),(4.6,1.5,.24),wood)
  for y in [-.56,.56]:b.box((0,y,.5),(4.5,.13,.13),pale)
  for x in [-2.15,-1.1,0,1.1,2.15]:
   if d>=8 or (d>=4 and x in [-2.15,0,2.15]) or x in [-2.15,2.15]:
    for y in [-.82,.82]:b.box((x,y,.55),(.13,.13,.68),wood)
  for y in [-.82,.82]:b.beam((-2.13,y,.78),(2.13,y,.78),.052,wood,5)
  if d>=8:
   for i in range(12):b.box((-2.0+i*.36,0,.42),(.34,1.48,.055),pale)
 elif kind in ['reefertruck','reefervan','foodtruck','utility','telecom']:
  w=2.12 if kind in ['reefertruck','foodtruck','utility'] else 1.78
  length=6.2 if kind=='reefertruck' else 5.7 if kind=='foodtruck' else 5.4 if kind=='utility' else 4.7
  r=.43 if w>2 else .33;col=white if kind.startswith('reefer') else teal if kind=='foodtruck' else yellow if kind=='utility' else blue
  b.box((0,0,r+.18),(w*.89,length,.34),gray);wheels(b,w,[-length*.35,length*.32],r,d)
  cabFront=-length/2;cabBack=cabFront+(length*.30 if kind in ['reefertruck','utility'] else length*.37)
  if kind=='reefertruck':
   b.box((0,(cabFront+cabBack)/2,1.52),(w,cabBack-cabFront,1.85),col)
   b.box((0,cabFront-.018,1.99),(w*.84,.04,.48),glass)
   for x in [-w*.33,w*.33]:b.box((x,cabFront-.03,.91),(.32,.05,.18),white)
   b.box((0,cabFront-.035,.72),(w*.94,.14,.16),iron)
   for side in [-1,1]:b.box((side*(w/2+.016),(cabFront+cabBack)/2,1.97),(.032,.8,.43),glass)
  elif kind in ['reefervan','telecom']:
   b.box((0,cabFront+.32,.90),(w*.96,.69,.54),col)
   sloped_cab(b,w*.97,cabFront+.63,cabBack,r+.32,1.94,col,d)
   b.box((0,cabFront-.02,1.01),(w*.73,.04,.14),glass)
   if d>=8:
    for x in [-w*.34,w*.34]:b.box((x,cabFront-.033,.97),(.23,.07,.18),white)
  else:sloped_cab(b,w,cabFront,cabBack,r+.32,2.07 if w>2 else 1.87,col,d)
  y0=cabBack+.04;y1=length*.48;yc=(y0+y1)/2;dy=y1-y0
  if kind=='utility':
   b.box((0,yc,r+.47),(w,dy,.58),yellow)
   for s in [-1,1]:
    for y in [y0+.4,yc,y1-.4]:
     b.box((s*(w/2+.015),y,r+.55),(.045,.65,.33),gray)
   b.box((0,y0+.36,1.40),(.87,.65,.31),yellow)
   # folded closed boom silhouette, no operation/joints/controls.
   b.beam((0,y0+.4,1.65),(0,y1-.5,2.12),.11,yellow)
   b.beam((0,y1-.5,2.12),(0,yc-.23,2.25),.085,yellow)
   b.box((0,yc-.23,2.27),(.50,.60,.47),white)
  else:
   h=2.04 if kind=='reefertruck' else 1.66 if w>2 else 1.28
   b.box((0,yc,r+.32+h/2),(w,dy,h),col)
   for y in [y0+.04,y1-.04]:b.box((0,y,r+.34+h/2),(w*1.025,.09,h*1.02),gray)
   if kind.startswith('reefer'):
    roof=r+.32+h
    b.box((0,y0+.44,roof+.17),(w*.62,.65,.32),blue) if kind=='reefertruck' else b.box((0,yc,roof+.08),(w*.52,.53,.16),blue)
    if d>=8 and kind=='reefertruck':
     for i in range(5):b.box((-w*.27+.13*i,y0+.094,roof+.14),(.065,.035,.21),gray)
    b.box((0,y1+.02,r+.32+h*.52),(w*.76,.03,h*.70),white)
    b.box((0,y1+.05,r+.32+h*.52),(.04,.03,h*.72),gray)
    for s in [-1,1]:
     b.box((s*(w/2+.016),yc,r+.32+h*.72),(.025,dy*.78,.11),blue)
     if kind=='reefervan':
      b.box((s*(w/2+.018),yc-.20,r+.42+h*.4),(.027,.055,h*.78),gray)
      b.box((s*(w/2+.025),yc+.20,r+.54+h*.45),(.035,.22,.06),gray)
   if kind=='foodtruck':
    b.box((w/2+.018,yc,r+.32+h*.63),(.035,dy*.61,.62),glass)
    b.box((w/2+.20,yc,r+.32+h*.42),(.42,dy*.66,.09),pale)
    b.box((w/2+.26,yc,r+.32+h*.85),(.57,dy*.74,.10),red)
    if d>=8:
     for y in [y0+.25,y1-.26]:b.beam((w/2+.10,y,r+.70),(w/2+.44,y,r+1.65),.020,iron,4)
    b.box((-.25,y0+.23,r+.32+h+.15),(.67,.48,.27),gray)
   if kind=='telecom':
    b.box((0,yc-.27,r+.32+h+.13),(w*.76,dy*.67,.12),gray)
    for x in [-.56,.56]:b.beam((x,y0+.15,r+.32+h+.19),(x,y1-.2,r+.32+h+.19),.035,silver,5)
    if d>=8:
     for i in range(6):b.beam((-.55,y0+.2+i*.29,r+.32+h+.19),(.55,y0+.2+i*.29,r+.32+h+.19),.018,silver,4)
    for s in [-1,1]:b.box((s*(w/2+.013),yc,r+.32+h*.61),(.022,dy*.76,.14),white)
   for s in [-1,1]:b.box((s*w*.36,y1+.054,r+.43),(.19,.06,.13),red)
 elif kind=='coupling':
  b.beam((0,-1.05,.20),(0,.68,.35),.065,pale)
  b.beam((-.56,-.78,.24),(.56,-.78,.24),.048,wood)
  for s in [-1,1]:b.beam((s*.56,-.78,.24),(0,.64,.35),.044,wood)
  b.ring((0,.79,.34),.12,.10,.025,iron)
 elif kind=='wagonload':
  for x in [-.65,.65]:b.box((x,0,.25),(.13,1.70,.13),wood)
  for y in [-.74,-.25,.25,.74]:b.box((0,y,.20),(1.55,.12,.13),pale)
  for x in [-.65,.65]:
   for y in [-.74,.74]:b.beam((x,y,.28),(x,y,.70),.045,wood)
  b.box((0,.91,.25),(1.42,.12,.12),iron)
 elif kind=='freighthitch':
  for x in [-.44,.44]:
   b.tube([(x,-.88,.13),(x,-.14,.28),(x*.35,.87,.37)],.052,pale)
   b.ring((x,-.87,.23),.07,.09,.017,iron)
  b.beam((-.52,-.10,.28),(.52,-.10,.28),.05,wood)
  b.tube([(-.44,-.48,.28),(0,-.68,.55),(.44,-.48,.28)],.023,hide)
  b.ring((0,.92,.37),.09,.09,.024,iron)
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
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(O,'Priority_Vehicles_002.blend'),compress=True)
bpy.ops.object.select_all(action='DESELECT')
for obs in groups.values():
 for o in obs:
  if o['tier']!='MASTER':o.hide_set(False);o.select_set(True)
bpy.ops.export_scene.gltf(filepath=os.path.join(O,'Priority_Vehicles_002.glb'),export_format='GLB',use_selection=True,export_extras=True,export_vertex_color='ACTIVE')
json.dump(meta,open(os.path.join(O,'priority_vehicles_002_manifest.json'),'w'),indent=2)
