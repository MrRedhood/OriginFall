"""First-person hand-dug well, timber flume and paddled waterwheel: individual editable masters and
independently authored close/middle/far runtime meshes. Original assets untouched.
All dimensions in metres, Blender Z-up. Runtime groups retain functional pivot where appropriate.
"""
import bpy, bmesh, math, sys, json, hashlib
from pathlib import Path
from mathutils import Vector, Matrix
import numpy as np
from PIL import Image
ROOT=Path(__file__).resolve().parent; OUT=ROOT/'candidates'; OUT.mkdir(exist_ok=True)
SPEC={
 'BLD-000033':dict(name='Hand-dug well',source='Settlement_Infrastructure_004.glb',sha='7fa9bd44aa3bee10baa9ad347f345653e6effdde5141b527abca29573c888333',dims=(2.44373274,2.29999995,2.19609289)),
 'WTR-000069':dict(name='Timber flume',source='Water_Reservoirs_002.glb',sha='2e138facfe6611b32d97e1f1f4e68e6ca2aa7bb6edd1b0ed7d2a7679e097cbbb',dims=(3.11999989,.53500003,1.46500002)),
 'WTR-000070':dict(name='Paddled water wheel',source='Water_Irrigation_003.glb',sha='177c73d6b7a5b855cf149d3f7024ddac49c16957c3ce33d0d9265d5118ecda3e',dims=(1.98000002,1.006,1.85854371))}
ID,TIER=sys.argv[sys.argv.index('--')+1:sys.argv.index('--')+3]
S=SPEC[ID]; assert TIER in ('MASTER','R0','R1','R2')
src=ROOT/'source_original'/S['source']; assert hashlib.sha256(src.read_bytes()).hexdigest()==S['sha']
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
for m in list(bpy.data.materials):
 if not m.users:bpy.data.materials.remove(m)
rank={'MASTER':0,'R0':1,'R1':2,'R2':3}[TIER]
N=(96,48,24,12)[rank]; texpx=(1024,512,256,128)[rank]; RNG=np.random.default_rng(int(ID[-6:])+20261230)
objects=[]; mechanism_centers={}
def make_mat(name,palette,kind):
 n=texpx;r=np.random.default_rng(int(ID[-6:])+2026+sum(map(ord,name))); y,x=np.indices((n,n),dtype=np.float32);u=x/n;v=y/n
 def noise(rows,cols):
  a=r.normal(0,1,(rows,cols)).astype(np.float32)
  a=np.asarray(Image.fromarray(a,'F').resize((n,n),Image.Resampling.BICUBIC),dtype=np.float32)
  return a/max(.01,a.std())
 grain=noise(170,12); broad=noise(16,7); fine=noise(250,45); speck=r.normal(0,1,(n,n)).astype(np.float32)
 if kind=='wood':
  bend=v+.011*np.sin(u*math.tau*2.3)+.004*np.sin(u*math.tau*7.4)+.006*broad
  field=1.35*np.sin(bend*math.tau*43)+.7*np.sin(bend*math.tau*98)+grain+fine*.3
  # Subtle, irregular knots and growth-ring deflections in real timber grain.
  for a,b in ((.22,.31),(.73,.69)):
   dist=np.sqrt(((u-a)/.105)**2+((v-b)/.034)**2)
   field+=np.exp(-dist*1.65)*(-5+2*np.cos(dist*math.tau*2.6))
  delta=field*5.4+broad*7+speck*.7; rough=np.clip(.78+field*.025,.52,.95);metal=0.;strength=.18
 elif kind=='iron':
  field=noise(20,22)*.6+noise(85,90)*.75+speck*.23
  oxidation=np.clip(noise(45,46)-.4,0,2)
  delta=field*9-oxidation*6;rough=np.clip(.64+field*.055+oxidation*.06,.4,.91);metal=.83;strength=.20
 elif kind=='stone':
  broad=noise(23,25);micro=noise(190,190);field=broad*1.6+noise(65,70)*1.0+micro*.6+speck*.22
  delta=field*12-np.clip(-micro-1.0,0,3)*7;rough=np.clip(.86+field*.02,.66,.98);metal=0.;strength=.24
 elif kind=='fiber':
  field=np.sin((v+u*.4)*math.tau*65)*1.2+noise(65,16)*.4+speck*.2
  delta=field*5;rough=np.clip(.82+field*.03,.6,.96);metal=0.;strength=.21
 else:raise ValueError(kind)
 color=np.clip(np.array(palette)[None,None,:]+delta[:,:,None],0,255).astype(np.uint8)
 if kind=='iron':
  color=np.clip(color.astype(np.float32)+oxidation[:,:,None]*np.array((5,0,-5)),0,255).astype(np.uint8)
 dy,dx=np.gradient(field); normals=np.stack((-dx*strength,-dy*strength,np.ones_like(field)),axis=-1);normals/=np.linalg.norm(normals,axis=2,keepdims=True)
 paths=[]
 for suffix,data,fmt in [('albedo',color,'jpg'),('normal',np.clip(normals*127.5+127.5,0,255).astype(np.uint8),'png'),('roughness',np.clip(rough*255,0,255).astype(np.uint8),'jpg')]:
  p=OUT/f'{ID}_{TIER}_{name}_{suffix}.{fmt}'
  im=Image.fromarray(data);im.save(p,quality=94,subsampling=0) if fmt=='jpg' else im.save(p,optimize=True);paths.append(p)
 m=bpy.data.materials.new(name);m.use_nodes=True;nt=m.node_tree;bs=nt.nodes.get('Principled BSDF');bs.inputs['Metallic'].default_value=metal
 for p,role,cs in zip(paths,('Base Color','Normal','Roughness'),('sRGB','Non-Color','Non-Color')):
  t=nt.nodes.new('ShaderNodeTexImage');t.image=bpy.data.images.load(str(p));t.image.colorspace_settings.name=cs;t.extension='REPEAT';t.image.pack()
  if role=='Normal':
   nm=nt.nodes.new('ShaderNodeNormalMap');nm.inputs['Strength'].default_value=.65;nt.links.new(t.outputs['Color'],nm.inputs['Color']);nt.links.new(nm.outputs['Normal'],bs.inputs['Normal'])
  else:nt.links.new(t.outputs['Color'],bs.inputs[role])
 return m
wood=make_mat('Hand_hewn_timber',(162,116,78),'wood')
darkwood=make_mat('Weathered_timber',(135,92,58),'wood')
iron=make_mat('Forged_iron_fasteners',(100,106,107),'iron')
stone=make_mat('Weathered_gray_fieldstone',(126,130,129),'stone') if ID=='BLD-000033' else None
stone_dark=make_mat('Deep_gray_masonry',(85,91,91),'stone') if ID=='BLD-000033' else None
fiber=make_mat('Twisted_plant_rope',(144,120,75),'fiber') if ID=='BLD-000033' else None
def add_obj(o,mat,group):
 o.data.materials.append(mat);o['canonical_visual_id']=ID;o['asset_group']=group;objects.append(o);return o
def uv_box(o,long_axis,shift=0):
 mesh=o.data;uv=mesh.uv_layers.new(name='UVMap') if not mesh.uv_layers else mesh.uv_layers.active
 for p in mesh.polygons:
  normal=p.normal; na=max(range(3),key=lambda k:abs(normal[k]))
  axes=[k for k in range(3) if k!=na]
  a=long_axis if long_axis in axes else axes[0];b=next(k for k in axes if k!=a)
  for li in p.loop_indices:
   pt=mesh.vertices[mesh.loops[li].vertex_index].co
   uv.data[li].uv=(float(pt[a])*1.42+shift,float(pt[b])*2.7+shift*.61)
def box(name,center,size,mat=wood,group='Body',rotation=None,bevel=.006,long_axis=None):
 bpy.ops.mesh.primitive_cube_add(size=1,location=center);o=bpy.context.object;o.name=name;o.dimensions=size
 bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
 if rank<3 and bevel:
  b=o.modifiers.new('Hand-planed edges','BEVEL');b.width=min(bevel,min(size)*.23);b.segments=(3,2,1)[rank];b.affect='EDGES'
  bpy.ops.object.modifier_apply(modifier=b.name)
 if long_axis is None:long_axis=max(range(3),key=lambda k:size[k])
 uv_box(o,long_axis,float(RNG.uniform(0,1)))
 if rotation is not None:o.rotation_euler=rotation
 return add_obj(o,mat,group)
def beam(name,a,b,width,depth,mat=darkwood,group='Body',bevel=.005):
 a,b=Vector(a),Vector(b);d=b-a;o=box(name,(a+b)/2,(width,depth,d.length),mat,group,bevel=bevel,long_axis=2);o.rotation_mode='QUATERNION';o.rotation_quaternion=d.to_track_quat('Z','Y');return o
def mesh_obj(name,v,f,uvs,mat,group,smooth=True):
 mesh=bpy.data.meshes.new(name);mesh.from_pydata(v,[],f);mesh.update();obj=bpy.data.objects.new(name,mesh);bpy.context.collection.objects.link(obj);uv=mesh.uv_layers.new(name='UVMap')
 for p in mesh.polygons:
  p.use_smooth=smooth
  for j,li in enumerate(p.loop_indices):uv.data[li].uv=uvs[p.index][j]
 bm=bmesh.new();bm.from_mesh(mesh);bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces));bm.to_mesh(mesh);bm.free();mesh.update()
 return add_obj(obj,mat,group)
def ring(name,center,profile,mat,group,segments=N):
 # profile=(radius,y offset), closed ring; angular UV seams assigned per face.
 cx,cy,cz=center;v=[];f=[];uv=[];pN=len(profile)
 for rr,yy in profile:
  for k in range(segments):
   a=math.tau*k/segments;v.append((cx+rr*math.cos(a),cy+yy,cz+rr*math.sin(a)))
 for j in range(pN):
  j2=(j+1)%pN
  for k in range(segments):
   k2=(k+1)%segments
   f.append((j*segments+k,j*segments+k2,j2*segments+k2,j2*segments+k))
   u0=k/segments*3.;u1=(k+1)/segments*3.;v0=j/pN;v1=(j+1)/pN
   uv.append(((u0,v0),(u1,v0),(u1,v1),(u0,v1)))
 return mesh_obj(name,v,f,uv,mat,group)
def cylinder(name,center,radius,depth,mat=iron,group='Body',axis='Y',segments=None):
 bpy.ops.mesh.primitive_cylinder_add(vertices=segments or (24,16,10,6)[rank],radius=radius,depth=depth,location=center)
 o=bpy.context.object;o.name=name
 if axis=='Y':o.rotation_euler=(math.pi/2,0,0)
 elif axis=='X':o.rotation_euler=(0,math.pi/2,0)
 for p in o.data.polygons:p.use_smooth=len(p.vertices)==4
 return add_obj(o,mat,group)
def ring_z(name,center,profile,mat,group='Body',segments=N):
 cx,cy,cz=center;v=[];f=[];uv=[];count=len(profile)
 for rr,zz in profile:
  for k in range(segments):
   a=math.tau*k/segments;v.append((cx+rr*math.cos(a),cy+rr*math.sin(a),cz+zz))
 for j in range(count):
  j2=(j+1)%count
  for k in range(segments):
   k2=(k+1)%segments;f.append((j*segments+k,j*segments+k2,j2*segments+k2,j2*segments+k))
   uv.append(((k/segments*3,j/count),((k+1)/segments*3,j/count),((k+1)/segments*3,(j+1)/count),(k/segments*3,(j+1)/count)))
 return mesh_obj(name,v,f,uv,mat,group)
def masonry_block(label,a0,a1,ri,ro,z0,z1,mat):
 # Four nonuniform angular samples; every individual block has real stone faces and mortar separation.
 count=3 if rank<=1 else 2
 angles=np.linspace(a0,a1,count)
 outer=[];inner=[]
 for a in angles:
  dr=RNG.uniform(-.014,.014) if rank<=1 else RNG.uniform(-.005,.005)
  outer.append((math.cos(a)*(ro+dr),math.sin(a)*(ro+dr)))
  inner.append((math.cos(a)*(ri-dr*.4),math.sin(a)*(ri-dr*.4)))
 pts=outer+inner[::-1];k=len(pts);v=[]
 for z in (z0,z1):
  for x,y in pts:v.append((x,y,z+float(RNG.uniform(-.008,.008)) if rank<=1 else z))
 # polygon ends and sides
 fs=[tuple(reversed(range(k))),tuple(range(k,k*2))]
 fs += [(i,(i+1)%k,(i+1)%k+k,i+k) for i in range(k)]
 uv=[];su=float(RNG.uniform(0,1));sv=float(RNG.uniform(0,1))
 for f in fs:
  a,b,c=(Vector(v[i]) for i in f[:3]);normal=(b-a).cross(c-a).normalized()
  if abs(normal.z)>.7:ua=Vector((1,0,0));va=Vector((0,1,0))
  else:
   ua=Vector((normal.y,-normal.x,0)).normalized();va=Vector((0,0,1))
  uv.append(tuple((Vector(v[i]).dot(ua)*2.6+su,Vector(v[i]).dot(va)*2.6+sv) for i in f))
 obj=mesh_obj(label,v,fs,uv,mat,'Body',smooth=False)
 if rank<=1:
  bpy.context.view_layer.objects.active=obj;mod=obj.modifiers.new('Worn stone corners','BEVEL');mod.width=.012 if rank==0 else .008;mod.segments=2 if rank==0 else 1
  bpy.ops.object.modifier_apply(modifier=mod.name)
 return obj
def rope(name,a,b,radius=.014,group='Body'):
 a,b=Vector(a),Vector(b);o=cylinder(name,(a+b)/2,radius,(b-a).length,fiber,group,axis='Z',segments=(20,12,8,6)[rank]);o.rotation_mode='QUATERNION';o.rotation_quaternion=(b-a).to_track_quat('Z','Y');return o
if ID=='BLD-000033':
 # Actual exterior rim, not an explorable underground room; no invented water inventory.
 ring_z('Continuous dark mortar and inner lining',(0,0,0),[(.635,.015),(.99,.015),(.99,.63),(.635,.63)],stone_dark,segments=max(N,16))
 # Staggered courses, variable thickness, slightly uneven gray fieldstone.
 courses=4 if rank<=2 else 3
 for j in range(courses):
  m=(15,14,12,10)[rank];h=.61/courses
  spans=RNG.uniform(.82,1.18,m);spans=spans/math.fsum(spans)*math.tau
  a=math.tau*((j%2)*.5)/m
  for i,span in enumerate(spans):
   gap=.014;ro=1.10+float(RNG.uniform(-.026,.035));ri=.68+float(RNG.uniform(-.015,.015))
   masonry_block('Rough fieldstone course %d block %d'%(j+1,i+1),a+gap,a+span-gap,ri,ro,.014+j*h+.009,.014+(j+1)*h-.006,stone)
   a+=span
 # coping has slightly wider and visibly individual capstones
 n=(16,14,12,10)[rank]
 for i in range(n):
  a=math.tau*(i+.22)/n
  masonry_block('Dressed rim capstone %02d'%i,a+.009,a+math.tau/n-.009,.615,1.15,.625,.716,stone)
 # Recessed stone base, kept only above ground as a visual surface.
 cylinder('Recessed dark stone well floor',(0,0,.035),.637,.07,stone_dark,axis='Z',segments=max(N,12))
 # Crossbeam and upright wooden frame.
 for side in (-1,1):
  x=1.121*side
  box('Squared timber upright '+str(side),(x,0,1.085),(.142,.150,2.14),darkwood,bevel=.014)
  if rank<=1:
   # exposed pegged joinery at the top of the upright
   cylinder('Wooden joinery peg',(x,-.081,2.075),.024,.018,wood,axis='Y',segments=12)
 box('Top hand-hewn cross beam',(0,0,2.119),(2.4437,.184,.185),wood,bevel=.016)
 # Overhead rope and a physically hollow bound bucket.
 bucket=(0,-.04,.47);br=.172;h=.333
 ring_z('Hollow wooden bucket wall',bucket,[(.124,0),(.151,0),(br,h),(.145,h),(.122,.035),(.120,.015)],wood,'Bucket',segments=max(N//2,12))
 cylinder('Bucket bottom',(0,-.04,.489),.126,.038,darkwood,'Bucket',axis='Z',segments=max(N//2,12))
 for z,rr in ((.52,.155),(.759,.173)):
  ring_z('Forged bucket hoop',(0,-.04,z),[(rr-.005,-.015),(rr+.005,-.015),(rr+.005,.015),(rr-.005,.015)],iron,'Bucket',segments=max(N//2,12))
 if rank<=1:
  for k in range(10):
   a=math.tau*k/10
   # Each stave seam is a shallow narrow recessed visual joint, not a solid line outside silhouette.
   r=.156
   beam('Bucket stave join seam %d'%k,(.143*math.cos(a),-.04+.143*math.sin(a),.509),(.164*math.cos(a),-.04+.164*math.sin(a),.782),.004,.003,darkwood,'Bucket',bevel=0)
  for k in range(3):
   a=math.tau*k/3
   rope('Bucket sling '+str(k),(.145*math.cos(a),-.04+.145*math.sin(a),.795),(0,-.04,.957),.010,'Bucket')
 else:
  for a in (0,math.pi):rope('Bucket sling',(.145*math.cos(a),-.04,.79),(0,-.04,.957),.01,'Bucket')
 rope('Vertical plant-fiber lifting cord',(0,-.04,.957),(0,-.04,2.04),.014,'Bucket')
 mechanism_centers['Bucket']=[0.,-.04,.47]
elif ID=='WTR-000069':
 # Long open U channel, actual 3-pair timber supports with diagonal bracing.
 box('Flume bed long plank',(0,0,1.2),(3.12,.52,.08),wood,bevel=.009)
 for side in (-1,1):
  yy=side*.234
  box('Raised channel side plank '+str(side),(0,yy,1.34),(3.12,.065,.28),wood,bevel=.007)
  if rank<=1:
   box('Longitudinal outside reinforcing batten '+str(side),(0,yy+side*.027,1.195),(3.08,.020,.045),darkwood,bevel=.004)
   for x in (-1.33,-.65,0,.65,1.33):
    cylinder('Hand-forged side pin',(x,yy+side*.033,1.245),.011,.012,iron,axis='Y',segments=8)
 for x in (-1.30,0,1.30):
  for side in (-1,1):
   box('Supporting upright',(x,side*.230,.567),(.075,.075,1.105),darkwood,bevel=.007)
  box('Transverse saddle beam',(x,0,1.07),(.065,.46,.065),wood,bevel=.004)
  if rank<=1:
   box('Mortised longitudinal saddle',(x,0,1.135),(.115,.47,.08),darkwood,bevel=.008)
 for side in (-1,1):
  beam('Diagonal lower longitudinal brace',(-1.28,side*.23,.15),(0,side*.23,1.115),.058,.055,darkwood,bevel=.005)
  if rank<=1:
   for x,z in ((-1.28,.16),(0,1.09)):
    cylinder('Brace pin',(x,side*.268,z),.014,.013,iron,axis='Y',segments=8)
elif ID=='WTR-000070':
 # Separate frame and rotor. Original open trough extends toward front of wheel.
 box('Trough lower planked base',(0,-.42,.052),(1.98,.68,.075),darkwood,bevel=.008)
 for sign in (-1,1):
  x=sign*.9625
  box('Trough end timber',(x,-.42,.155),(.055,.625,.20),wood,bevel=.008)
 for side in (-1,1):
  y=-.42+side*.3125
  box('Trough length rim timber',(0,y,.155),(1.98,.055,.20),wood,bevel=.008)
 if rank<=1:
  for sign in (-1,1):
   for x in (-.83,-.35,.35,.83):
    cylinder('Trough iron nail',(x,-.42+sign*.342,.17),.009,.012,iron,axis='Y',segments=8)
 # Original inclined support and upright behind rotor.
 for sign in (-1,1):
  beam('Inclined forward post',(sign*.755,-.553,.027),(sign*.755,-.270,1.81),.092,.092,wood,bevel=.01)
  beam('Top side frame tie',(sign*.755,-.270,1.81),(sign*.755,.225,1.81),.09,.09,wood,bevel=.008)
  box('Rear upright support',(sign*.75,.225,.92),(.093,.040,1.79),darkwood,bevel=.006)
  if rank<=1:
   cylinder('Cross-frame pegged joint',(sign*.74,.149,1.775),.018,.014,iron,axis='Y',segments=10)
 box('Top cross lintel',(0,.20,1.82),(1.50,.09,.09),wood,bevel=.008)
 # Added realistic bearing cross timber behind rotor, inside original footprint, supplies a continuous visual load path.
 box('Rear bearing cross timber',(0,.225,.93),(1.48,.035,.112),darkwood,bevel=.01)
 box('Axle bearing housing',(.13,.224,.93),(.19,.040,.20),wood,bevel=.009)
 c=(.13,0,.93);rr=.78;rw=.112
 ring('Outer wooden felloe of rotor',c,[(.615,-rw),(.77,-rw),(.78,-rw+.011),(.78,rw-.011),(.77,rw),(.615,rw)],wood,'Rotor',segments=N)
 cylinder('Central forged axle',(c[0],.022,c[2]),.075,.416,iron,'Rotor',axis='Y',segments=max(12,N//2))
 cylinder('Hardwood central hub',c,.098,.22,darkwood,'Rotor',axis='Y',segments=max(12,N//2))
 for k in range(8):
  a=math.tau*k/8
  beam('Radial wheel spoke '+str(k),(c[0]+.07*math.cos(a),0,c[2]+.07*math.sin(a)),(c[0]+.68*math.cos(a),0,c[2]+.68*math.sin(a)),.060,.060,wood,'Rotor',bevel=.008)
  # Radial broad paddle, spans across actual wheel width.
  z=c[2]+.71*math.sin(a);x=c[0]+.71*math.cos(a)
  o=box('Broad wooden water paddle '+str(k),(x,0,z),(.195,.40,.048),darkwood,'Rotor',rotation=(0,-a,0),bevel=.006,long_axis=1)
  if rank<=1:
   for sign in (-1,1):
    cylinder('Paddle forged pin',(x,sign*.16,z),.010,.014,iron,'Rotor',axis='Z',segments=8)
 mechanism_centers['Rotor']=list(c)
else:raise ValueError(ID)
# Exact source overall dimensions, grounded bounding base and centered horizontal footprint.
bpy.context.view_layer.update()
V=[o.matrix_world@v.co for o in objects for v in o.data.vertices]
lo=Vector(tuple(min(v[i] for v in V) for i in range(3)));hi=Vector(tuple(max(v[i] for v in V) for i in range(3)))
target=Vector(S['dims']);scale=Vector(tuple(target[i]/(hi[i]-lo[i]) for i in range(3)));mid=(lo+hi)/2;offset=Vector((mid.x,mid.y,lo.z))
def map_p(p):return Vector(tuple((p[i]-offset[i])*scale[i] for i in range(3)))
for o in objects:
 M=o.matrix_world.copy()
 for v in o.data.vertices:v.co=map_p(M@v.co)
 o.matrix_world=Matrix.Identity(4);o.data.update()
for group,p in mechanism_centers.items():mechanism_centers[group]=list(map_p(Vector(p)))
if rank:
 groups=sorted({o['asset_group'] for o in objects});by={g:[o for o in objects if o['asset_group']==g] for g in groups};out=[]
 for group in groups:
  obs=by[group];bpy.ops.object.select_all(action='DESELECT')
  for o in obs:o.select_set(True)
  bpy.context.view_layer.objects.active=obs[0];bpy.ops.object.join();o=bpy.context.object;o.name=f'{ID}_FP_WATER_{TIER}_{group}'
  pivot=Vector(mechanism_centers[group]) if group in mechanism_centers else Vector((0,0,0))
  for v in o.data.vertices:v.co-=pivot
  o.location=pivot;o['canonical_visual_id']=ID;o['asset_group']=group;o['tier']=TIER
  if group=='Rotor':o['rotation_axis_blender']='Y';o['rotation_axis_gltf']='Z'
  out.append(o)
 objects=out
bpy.context.view_layer.update();tris=0
for o in objects:o.data.calc_loop_triangles();tris+=len(o.data.loop_triangles)
name=f'{ID}_FP_WATER_{TIER}';meta=dict(id=ID,tier=TIER,triangles=tris,dimensions_blender_m=list(S['dims']),source=S['source'],source_sha256=S['sha'],mechanism_centers=mechanism_centers,texture_cap=texpx,parts=len(objects))
if rank==0:bpy.ops.wm.save_as_mainfile(filepath=str(OUT/(name+'.blend')))
else:
 bpy.ops.export_scene.gltf(filepath=str(OUT/(name+'.glb')),export_format='GLB',export_extras=True,export_yup=True,export_animations=False);meta['bytes']=(OUT/(name+'.glb')).stat().st_size
(OUT/(name+'.json')).write_text(json.dumps(meta,indent=2)+'\n');print('WATER_BUILD',json.dumps(meta),flush=True)
