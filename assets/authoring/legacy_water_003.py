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
spec=[
('VEH-000177','Coracle river skiff','coracle'),
('VEH-000178','Fishing catamaran','catamaran'),
('VEH-000179','Car ferry','carferry'),
('VEH-000180','Harbor tugboat','tugboat'),
('VEH-000181','Dredging vessel','dredger'),
('VEH-000182','Firefighting vessel','fireboat'),
('VEH-000183','Icebreaker ship','icebreaker'),
('VEH-000184','Research oceanographic ship','research'),
('VEH-000185','Sail-powered cargo clipper','clipper'),
('VEH-000186','Floating river ambulance','ambulance'),
('VEH-000187','Tourist observation submarine','sub')]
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
def cabin_windows(b,length,width,z,count,col=glass,side_h=.48):
 for side in [-1,1]:
  for i in range(count):
   y=(-length/2)+(i+.6)*length/count
   b.box((side*width/2,y,z),(.035,length/count*.72,side_h),col)

def hull(b,L,W,H,col,d,x0=0):
 # Closed exterior shell; outer hull only, no buoyancy or hydrostatics.
 pts=[(-L*.50,.07,.09),(-L*.34,W*.36,H*.42),(-L*.12,W*.50,H*.48),(L*.35,W*.48,H*.48),(L*.49,W*.33,H*.39)]
 n=max(6,d*2);v=[]
 for y,rx,rz in pts:
  for j in range(n):
   a=2*pi*j/n
   v.append((x0+rx*cos(a),y,max(.05,H*.52+rz*sin(a))))
 f=[tuple(reversed(range(n))),tuple(range((len(pts)-1)*n,len(pts)*n))]
 for i in range(len(pts)-1):
  for k in range(n):f.append((i*n+k,i*n+(k+1)%n,(i+1)*n+(k+1)%n,(i+1)*n+k))
 b.add(v,f,col)
def cabin(b,l,w,y,z,h,col,d,rows=1):
 b.box((0,y,z+h*.5),(w,l,h),col);b.box((0,y,z+h+.04),(w*1.06,l*1.04,.085),grey)
 b.box((0,y-l/2-.012,z+h*.70),(w*.82,.03,h*.33),glass)
 for side in [-1,1]:
  for row in range(rows):
   count=4 if d>=8 else 2
   for i in range(count):
    b.box((side*(w/2+.015),y-l*.35+i*l*.7/max(1,count-1),z+h*(.58+row*.26)),(.035,l*.14,h*.20),glass)
def deck(b,L,W,H,col):
 prism(b,[(-W*.25,-L*.40),(W*.25,-L*.40),(W*.46,-L*.16),(W*.45,L*.42),(-W*.45,L*.42),(-W*.46,-L*.16)],H,.09,col)
def rails(b,L,W,H,d):
 for s in [-1,1]:
  for y in [-L*.33,-L*.12,L*.10,L*.32] if d>=8 else [-L*.30,L*.30]:b.beam((s*W*.43,y,H),(s*W*.43,y,H+.36),.025,grey,4)
  b.beam((s*W*.43,-L*.33,H+.36),(s*W*.43,L*.33,H+.36),.025,grey,4)
def build(kind,d,seed):
 b=Build(d,seed)
 if kind=='coracle':
  # Round shallow woven exterior bowl with opaque watercraft floor, no cabin interior.
  n=max(10,d*2);rings=[]
  for j,(r,z) in enumerate([(.62,.08),(1.03,.31),(1.12,.51),(1.06,.55),(.94,.46),(.68,.145)]):
   rings.append([(r*cos(2*pi*i/n),r*.83*sin(2*pi*i/n),z) for i in range(n)])
  for j in range(len(rings)-1):
   for i in range(n):
    k=(i+1)%n;b.add([rings[j][i],rings[j][k],rings[j+1][k],rings[j+1][i]],[(0,1,2,3)],pale if j%2 else wood)
  b.add(rings[0]+[(0,0,.08)],[(n,i,(i+1)%n) for i in range(n)],wood);b.add(rings[-1]+[(0,0,.145)],[(n,(i+1)%n,i) for i in range(n)],pale);b.ring((0,0,.55),1.10,.91,.045,wood,plane='XY');b.box((0,0,.38),(1.65,.23,.07),pale)
  b.beam((-.73,-.68,.40),(.76,.62,.62),.035,wood)
 elif kind=='catamaran':
  L=6.6;W=3.1;H=.70
  for x in [-.94,.94]:hull(b,L,1.20,H,teal,d,x)
  b.box((0,.12,H+.1),(W*.96,L*.78,.22),pale);cabin(b,1.72,1.63,-.74,H+.22,1.25,cream,d)
  for x in [-.89,.89]:
   b.box((x,1.52,H+.23),(.58,1.22,.22),wood)
  rails(b,L,W,H+.28,d)
 elif kind=='sub':
  # Civilian decorative observation submarine, no engineering or actual mechanical design.
  L=7.2;W=2.5
  loft(b,[(-L*.5,W*.17,.31,1.12),(-L*.32,W*.44,.79,1.12),(0,W*.5,.90,1.12),(L*.35,W*.42,.75,1.12),(L*.49,W*.15,.31,1.10)],blue,d)
  b.box((0,.40,2.12),(.79,1.1,.36),white)
  for s in [-1,1]:
   for y in [-1.70,-.86,0,.86]:
    b.beam((s*W*.42,y,1.23),(s*W*.48,y,1.23),.25,glass,max(6,d))
  b.beam((0,.26,2.30),(0,.26,2.66),.04,grey)
 else:
  cfg={
    'carferry':(18,6.3,1.8,blue,white),
    'tugboat':(7.8,3.1,1.2,red,cream),
    'dredger':(11.2,4.3,1.3,grey,yellow),
    'fireboat':(10.4,3.5,1.2,red,white),
    'icebreaker':(17,5.5,2.05,red,cream),
    'research':(15,4.6,1.65,blue,white),
    'clipper':(22,5.3,2.05,wood,cream),
    'ambulance':(8.4,3.0,1.10,teal,white)
  };L,W,H,col,shell=cfg[kind]
  hull(b,L,W,H,col,d);deck(b,L,W,H*.91,pale if kind=='clipper' else grey)
  if kind=='carferry':
   b.box((0,0,H+.12),(W*.86,L*.80,.22),grey)
   # Broad vehicle apron and loading edge, no operational loading mechanisms.
   b.box((0,-L*.48,H+.02),(W*.80,L*.13,.12),grey)
   cabin(b,L*.18,W*.73,L*.28,H+.25,1.6,white,d)
   rails(b,L,W,H+.23,d)
  elif kind=='tugboat':
   cabin(b,L*.34,W*.75,-L*.08,H,1.45,cream,d);b.beam((0,L*.16,H),(0,L*.16,H+1.35),.22,grey,max(5,d));rails(b,L,W,H+.10,d)
  elif kind=='dredger':
   cabin(b,L*.25,W*.52,-L*.21,H,1.45,yellow,d)
   # Inert service structure silhouette, no working equipment mechanisms.
   b.box((0,L*.14,H+.31),(W*.71,L*.36,.62),grey);b.beam((0,L*.10,H+.7),(0,L*.43,H+2.45),.14,yellow);b.box((0,L*.38,H+.84),(1.24,1.05,.55),iron);rails(b,L,W,H+.13,d)
  elif kind=='fireboat':
   cabin(b,L*.31,W*.73,-L*.09,H,1.37,white,d);b.box((0,L*.22,H+.35),(W*.72,L*.27,.65),red)
   b.beam((0,L*.20,H+.65),(0,L*.20,H+1.38),.085,grey);b.box((0,L*.20,H+1.4),(.30,.38,.19),red);b.box((0,L*.20,H+.58),(W*.65,L*.17,.45),white);b.box((0,-L*.09,H+1.44),(W*.60,.42,.10),red);rails(b,L,W,H+.06,d)
  elif kind=='icebreaker':
   prism(b,[(-W*.18,-L*.47),(W*.18,-L*.47),(W*.43,-L*.21),(W*.39,-L*.09),(-W*.39,-L*.09),(-W*.43,-L*.21)],H+.32,.48,red)
   cabin(b,L*.31,W*.73,L*.00,H+.34,2.12,cream,d,2);cabin(b,L*.12,W*.44,L*.05,H+2.52,.83,white,d)
   b.beam((0,L*.29,H+.3),(0,L*.29,H+2.15),.19,grey);rails(b,L,W,H+.18,d)
  elif kind=='research':
   cabin(b,L*.30,W*.76,-L*.11,H,1.73,white,d,2)
   b.box((0,L*.28,H+.22),(W*.75,L*.26,.42),grey)
   for x in [-W*.30,W*.30]:b.beam((x,L*.32,H+.44),(x,L*.32,H+1.97),.11,yellow)
   b.beam((-W*.30,L*.32,H+1.97),(W*.30,L*.32,H+1.97),.11,yellow);b.beam((0,-L*.11,H+1.83),(0,-L*.11,H+3.10),.07,grey);rails(b,L,W,H+.13,d)
  elif kind=='clipper':
   for i,y in enumerate([-L*.26,0,L*.26]):
    mastH=H+6.0+(1-i*.25);b.beam((0,y,H),(0,y,mastH),.12,pale,6)
    for z,w in [(mastH-.65,W*.68),(mastH-2.30,W*.90),(mastH-4.08,W*1.04)]:
     b.beam((-w*.51,y,z),(w*.51,y,z),.06,wood,4)
     # Sail cloth convex surface double-sided geometry, decorative form.
     v=[(-w*.50,y,z),(-w*.41,y-.31,z-1.40),(0,y-.46,z-1.60),(w*.41,y-.31,z-1.40),(w*.50,y,z),(0,y+.07,z-.51)]
     b.add(v,[(0,1,5),(1,2,5),(2,3,5),(3,4,5),(4,0,5)],cream)
   cabin(b,L*.16,W*.56,L*.36,H,1.1,wood,d)
  elif kind=='ambulance':
   cabin(b,L*.45,W*.80,-L*.06,H,1.27,white,d)
   for s in [-1,1]:b.box((s*W*.40,L*.10,H+.45),(.06,L*.37,.18),teal)
   b.box((0,L*.30,H+.13),(W*.77,L*.16,.18),grey);rails(b,L,W,H+.10,d)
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
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(O,'Legacy_Water_003.blend'),compress=True)
bpy.ops.object.select_all(action='DESELECT')
for obs in groups.values():
 for ob in obs:
  if ob['tier']!='MASTER':ob.hide_set(False);ob.select_set(True)
bpy.ops.export_scene.gltf(filepath=os.path.join(O,'Legacy_Water_003.glb'),export_format='GLB',use_selection=True,export_extras=True,export_vertex_color='ACTIVE')
json.dump(meta,open(os.path.join(O,'manifest.json'),'w'),indent=2)
