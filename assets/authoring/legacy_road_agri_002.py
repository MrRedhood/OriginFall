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
white=(.72,.74,.70); blue=(.10,.25,.40); teal=(.09,.35,.29); grey=(.34,.38,.39); yellow=(.68,.44,.12); glass=(.045,.10,.15); rubber=(.05,.05,.047); silver=(.55,.57,.56); red=(.56,.13,.08); cream=(.65,.59,.45); brass=(.61,.46,.16)
gray=grey
spec=[
('VEH-000146','Recumbent touring tricycle','recumbent'),
('VEH-000153','Three-wheeled passenger taxi','taxi'),
('VEH-000156','Accessible low-floor van','accessible'),
('VEH-000158','Livestock transport truck','livestock'),
('VEH-000159','Cement mixer truck','mixer'),
('VEH-000160','Waste collection truck','waste'),
('VEH-000161','Mobile crane truck','crane'),
('VEH-000162','Road grader','grader'),
('VEH-000163','Tracked bulldozer','dozer'),
('VEH-000164','Hydraulic excavator','excavator'),
('VEH-000165','Forklift loader','forklift'),
('VEH-000166','Electric warehouse tug','tug'),
('VEH-000167','Rotary tiller attachment','tiller'),
('VEH-000169','Disc harrow attachment','harrow'),
('VEH-000172','Cotton picker','cotton'),
('VEH-000173','Olive shaker harvester','olive'),
('VEH-000176','Irrigation reel trailer','reel'),
('VEH-000218','Self-driving municipal snowplow','snowplow')]
def prism(b,poly,z,thick,col):
 # 2D convex polygon, extruded for the distinct exterior silhouette.
 n=len(poly);vs=[(x,y,z+dz) for dz in [-thick/2,thick/2] for x,y in poly]
 fs=[tuple(reversed(range(n))),tuple(range(n,2*n))]+[(i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n)]
 b.add(vs,fs,col)
def loft(b,stations,col,d,axis='y',faceted=False):
 # stations (along-axis coordinate, lateral radius, vertical radius, vertical center).
 n=max(6,d*2 if not faceted else d)
 vs=[]
 for t,rx,rz,zc in stations:
  for j in range(n):
   a=2*pi*j/n
   vs.append((rx*cos(a),t,zc+rz*sin(a)) if axis=='y' else (rx*cos(a),rz*sin(a),t))
 fs=[tuple(reversed(range(n))),tuple(range((len(stations)-1)*n,len(stations)*n))]
 for i in range(len(stations)-1):
  for j in range(n):fs.append((i*n+j,i*n+(j+1)%n,(i+1)*n+(j+1)%n,(i+1)*n+j))
 b.add(vs,fs,col)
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

def track(b,x,yc,L,z,col,d):
 b.box((x,yc,z+.23),(.43,L,.46),rubber)
 for i in range(5 if d>=6 else 3):
  y=yc-L*.37+i*L*.74/(4 if d>=6 else 2)
  b.beam((x-.23,y,z+.23),(x+.23,y,z+.23),.19,grey,max(5,d))
 if d>=8:
  for i in range(9):b.box((x,yc-L*.43+i*L*.86/8,z+.47),(.47,.09,.06),grey)
def build(kind,d,seed):
 b=Build(d,seed)
 if kind=='recumbent':
  for x,y,r in [(-.54,.43,.33),(.54,.43,.33),(0,-1.05,.38)]:
   b.beam((x-.06,y,r),(x+.06,y,r),r,rubber,max(8,d*2));b.beam((x-.065,y,r),(x+.065,y,r),r*.54,grey,max(5,d))
  b.tube([(0,-1.05,.38),(0,-.42,.31),(0,.40,.34),(0,.83,.45)],.045,blue);b.beam((-.54,.43,.33),(.54,.43,.33),.045,iron)
  b.box((0,.1,.58),(.38,.60,.09),hide);b.tube([(0,.27,.54),(0,.48,.84)],.06,black)
  b.beam((-.42,-.22,.72),(.42,-.22,.72),.026,grey)
 elif kind=='taxi':
  r=.27;b.box((0,.18,.50),(1.40,2.15,.25),yellow)
  for x,y in [(0,-1.03),(-.78,.59),(.78,.59)]:b.beam((x-.08,y,r),(x+.08,y,r),r,rubber,max(6,d*2))
  b.box((0,.23,1.04),(1.31,1.30,.88),teal);b.box((0,.11,1.57),(1.45,1.70,.14),yellow)
  b.box((0,-.63,1.12),(.96,.06,.45),glass)
  for s in [-1,1]:b.box((s*.665,.26,1.10),(.035,.91,.43),glass)
  b.box((0,-.91,.66),(.71,.33,.36),yellow)
 elif kind in ['accessible','livestock','mixer','waste','crane','snowplow']:
  W=1.9 if kind=='accessible' else 2.30;L={'accessible':4.8,'livestock':6.2,'mixer':6.5,'waste':6.0,'crane':6.5,'snowplow':5.5}[kind];r=.35 if kind=='accessible' else .45
  col={'accessible':white,'livestock':cream,'mixer':grey,'waste':teal,'crane':yellow,'snowplow':red}[kind];b.box((0,0,r+.19),(W*.91,L,.30),grey);wheels(b,W,[-L*.35,L*.31],r,d)
  yf=-L/2;yb=yf+L*.32;sloped_cab(b,W,yf,yb,r+.31,1.9 if kind=='accessible' else 2.12,col,d)
  y0=yb+.04;y1=L*.48;Y=(y0+y1)/2;dy=y1-y0
  if kind=='accessible':
   b.box((0,Y,1.38),(W,dy,1.72),blue);b.box((0,Y,2.28),(W,dy,.12),white)
   for s in [-1,1]:b.box((s*(W/2+.018),Y,1.73),(.035,dy*.83,.51),glass)
   b.box((W/2+.15,Y-.32,.63),(.34,.88,.10),grey)
  if kind=='livestock':
   b.box((0,Y,.78),(W,dy,.21),wood);b.box((0,Y,2.15),(W,dy,.13),cream)
   for s in [-1,1]:
    for y in [y0+.07,Y,y1-.07]:b.box((s*W/2,y,1.47),(.07,.08,1.40),iron)
    for z in [.92,1.18,1.44,1.70,1.96] if d>=8 else [1.1,1.7]:b.box((s*W/2,Y,z),(.065,dy,.09),pale)
   b.box((0,y1,1.39),(W,.09,1.34),wood)
  if kind=='mixer':
   # Encapsulated tilted drum visual, no working mixing or mechanical instructions.
   loft(b,[(y0,.32,.37,1.40),(y0+.58,1.01,.94,1.76),(y1-.6,.93,.87,1.55),(y1,.38,.44,1.35)],grey,d)
   for y in [y0+.53,y1-.63]: b.beam((-W*.40,y,.80),(-W*.40,y,1.36),.10,red)
   b.box((0,y1+.02,.91),(.60,.28,.25),red)
  if kind=='waste':
   b.box((0,Y,1.50),(W,dy,1.74),teal);b.box((0,y1+.07,1.35),(W*.94,.34,1.36),grey)
   b.box((0,y1-.20,2.35),(W*.90,.62,.25),silver);b.box((0,y1+.251,1.09),(W*.80,.035,.12),yellow)
  if kind=='crane':
   b.box((0,Y,.82),(W,dy,.42),yellow);b.beam((0,y0+.42,1.03),(0,y0+.42,1.45),.44,grey,max(6,d))
   b.box((0,y0+.42,1.55),(1.22,.88,.59),yellow);b.beam((0,y0+.50,1.90),(0,y1-.15,3.04),.14,yellow,max(5,d));b.beam((0,y1-.15,3.04),(0,Y+.23,3.46),.10,grey)
   b.box((0,Y+.23,3.32),(.18,.18,.28),iron)
   for s in [-1,1]:b.box((s*W*.48,Y,1.11),(.16,dy*.75,.24),grey)
  if kind=='snowplow':
   b.box((0,Y,1.25),(W,dy,1.17),red);b.box((0,Y,1.9),(W*.96,dy*.87,.15),white)
   # Broad curved-looking wedge silhouette at front; inert municipal snow-clearing art.
   prism(b,[(-1.52,yf-.73),(1.31,yf-.31),(1.32,yf-.13),(-1.53,yf-.54)],.53,.55,grey)
   b.box((0,yf-.42,.26),(2.74,.12,.10),iron)
 elif kind=='grader':
  W=2.1;r=.43;L=5.7;b.box((0,0,.92),(.74,L,.30),yellow);wheels(b,W,[-L*.38,L*.32,L*.44],r,d)
  b.box((0,1.60,1.52),(1.5,1.75,1.18),yellow);b.box((0,.97,1.83),(1.19,.04,.48),glass)
  prism(b,[(-1.45,-.5),(1.33,.0),(1.42,.18),(-1.38,-.30)],.35,.39,grey)
 elif kind in ['dozer','excavator']:
  W=2.50;L=3.50 if kind=='dozer' else 3.80
  for x in [-1.04,1.04]:track(b,x,0,L,0,yellow,d)
  b.box((0,0,.66),(W*.73,L*.88,.26),grey)
  if kind=='dozer':
   b.box((0,-.52,1.15),(1.49,1.85,.91),yellow);b.box((0,.95,1.46),(1.47,1.12,1.35),yellow);b.box((0,.37,1.68),(1.21,.04,.65),glass)
   b.box((0,-L*.58,.62),(2.85,.18,.92),grey)
   for s in [-1,1]:b.beam((s*.80,-.85,.67),(s*1.04,-L*.57,.60),.09,yellow)
  else:
   b.beam((0,0,.79),(0,0,.96),.66,grey,max(6,d));b.box((0,0,1.46),(1.82,2.72,1.0),yellow)
   b.box((.47,-.61,1.91),(.83,1.0,1.11),yellow);b.box((.47,-1.13,2.08),(.72,.05,.62),glass)
   b.beam((-.52,-.93,1.67),(-.52,-2.47,3.14),.15,yellow);b.beam((-.52,-2.47,3.14),(-.52,-3.47,1.11),.11,yellow)
   b.box((-.52,-3.70,.76),(.98,.70,.85),grey)
 elif kind=='forklift':
  W=1.2;L=2.65;r=.27;b.box((0,.20,.45),(W,L,.45),yellow);wheels(b,W,[-.75,.98],r,d)
  b.box((0,.60,.81),(W,.91,.78),yellow);b.box((0,.25,1.01),(.65,.42,.08),hide)
  for s in [-1,1]:
   b.box((s*.47,.10,1.49),(.06,.06,1.48),iron)
   b.box((s*.45,-1.07,1.35),(.09,.12,2.16),grey)
   b.box((s*.40,-1.78,.21),(.13,1.21,.11),iron)
  b.box((0,.10,2.20),(1.14,1.23,.12),grey);b.box((0,-1.09,.32),(1.1,.13,.18),grey)
 elif kind=='tug':
  b.box((0,0,.39),(1.0,1.86,.45),blue);wheels(b,1.0,[-.58,.62],.19,d);b.box((0,.32,.82),(.89,.79,.42),blue)
  b.box((0,-.24,.68),(.58,.40,.13),black);b.beam((0,-.70,.64),(0,-.46,1.02),.035,grey);b.ring((0,-.46,1.07),.12,.12,.02,grey,plane='XY');b.ring((0,1.05,.46),.12,.12,.02,iron)
 elif kind in ['tiller','harrow']:
  W=2.05
  b.box((0,0,.53),(W,.56,.19),grey);b.beam((0,-.27,.55),(0,-1.11,.51),.055,yellow)
  if kind=='tiller':
   b.box((0,0,.32),(W*.96,.60,.29),red)
   for x in [-.8,0,.8]:b.beam((x,-.32,.30),(x,.32,.30),.135,grey,max(5,d))
  else:
   for y in [-.31,.31]:
    for x in [-.83,-.41,0,.41,.83] if d>=8 else [-.71,0,.71]:b.beam((x-.07,y,.22),(x+.07,y+.04,.22),.207,iron,max(5,d*2))
 elif kind=='cotton':
  W=2.50;L=4.3;r=.63;b.box((0,0,.99),(W,L,.31),grey);wheels(b,W,[-1.36,1.24],r,d)
  b.box((0,.69,1.94),(W,2.59,1.55),white);b.box((0,-1.36,1.78),(1.50,1.03,1.30),teal);b.box((0,-1.89,1.94),(1.14,.05,.56),glass)
  b.box((0,-2.4,.76),(W*1.15,1.01,.57),teal)
  for x in [-.8,0,.8]:b.box((x,-2.97,.76),(.43,.14,.47),grey)
 elif kind=='olive':
  W=2.15;L=3.44;r=.48;b.box((0,0,.75),(W,L,.30),grey);wheels(b,W,[-1.18,1.10],r,d)
  b.box((0,.68,1.48),(W*.92,1.60,1.23),teal);b.box((0,-.30,1.65),(1.26,1.19,1.25),teal);b.box((0,-.91,1.86),(1.08,.04,.59),glass)
  b.beam((0,-.70,1.40),(0,-2.45,1.61),.12,grey);b.ring((0,-2.64,1.61),.42,.27,.075,teal,plane='XY',start=pi*.16,end=pi*1.84)
 elif kind=='reel':
  W=1.92;L=2.2;r=.40;b.box((0,0,.55),(W,L,.21),grey);wheels(b,W,[0],r,d)
  b.beam((-.65,0,1.16),(.65,0,1.16),.62,blue,max(6,d*2))
  for s in [-1,1]:b.beam((s*.66-.08,0,1.16),(s*.66+.08,0,1.16),.76,grey,max(6,d*2))
  b.beam((0,-1.02,.51),(0,-1.96,.46),.06,grey);b.ring((0,-2,.46),.085,.085,.02,iron,plane='XY')
 return b
# Shared authoring and QA metadata. All assets are non-operating art.
groups={};meta=[]
for i,(id,name,kind) in enumerate(spec):
 obs=[]
 for tier,d in [('MASTER',20),('R0',10),('R1',6),('R2',3)]:
  ob=build(kind,d,i+2100).mesh(id,tier);obs.append(ob)
 groups[id]=obs;meta.append({'id':id,'name':name,'runtime_triangles':{o['tier']:len(o.data.loop_triangles) for o in obs},'bounds_m_visual_only':list(obs[1].dimensions),'independent_nodes':True})
scene=bpy.context.scene;scene.render.engine='BLENDER_WORKBENCH';scene.display.shading.light='STUDIO';scene.display.shading.color_type='VERTEX';scene.display.shading.show_cavity=True;scene.display.shading.cavity_type='BOTH';scene.world.color=(.055,.055,.055);scene.render.film_transparent=True;scene.render.image_settings.file_format='PNG'
bpy.ops.object.camera_add();cam=bpy.context.object;cam.data.type='ORTHO';scene.camera=cam
for id,_,kind in spec:
 for aid,obs in groups.items():
  for ob in obs:ob.hide_render=not(aid==id and ob['tier']=='R0')
 ob=groups[id][1];dims=ob.dimensions;scale=max(dims)*1.52;focus=Vector((0,0,dims.z*.46));cam.location=focus+Vector((3,-4,3))*scale;cam.rotation_euler=(focus-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.ortho_scale=scale
 scene.render.resolution_x=scene.render.resolution_y=380;scene.render.resolution_percentage=100;scene.render.filepath=os.path.join(O,id+'_R0.png');bpy.ops.render.render(write_still=True)
 scene.render.resolution_x=scene.render.resolution_y=128;scene.render.filepath=os.path.join(O,id+'_icon.png');bpy.ops.render.render(write_still=True)
for obs in groups.values():
 for ob in obs:ob.hide_render=False;ob.hide_set(ob['tier']!='R0')
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(O,'Legacy_Road_Agri_002.blend'),compress=True)
bpy.ops.object.select_all(action='DESELECT')
for obs in groups.values():
 for ob in obs:
  if ob['tier']!='MASTER':ob.hide_set(False);ob.select_set(True)
bpy.ops.export_scene.gltf(filepath=os.path.join(O,'Legacy_Road_Agri_002.glb'),export_format='GLB',use_selection=True,export_extras=True,export_vertex_color='ACTIVE')
json.dump(meta,open(os.path.join(O,'manifest.json'),'w'),indent=2)
