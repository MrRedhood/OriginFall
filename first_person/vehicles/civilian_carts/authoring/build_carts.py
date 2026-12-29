"""First-person civilian handcart and ox cart: individual editable masters and
independently authored close/middle/far runtime meshes. Original assets untouched.
All dimensions in metres, Blender Z-up. Runtime groups retain wheel pivots.
"""
import bpy, bmesh, math, sys, json, hashlib
from pathlib import Path
from mathutils import Vector, Matrix
import numpy as np
from PIL import Image
ROOT=Path(__file__).resolve().parent; OUT=ROOT/'candidates'; OUT.mkdir(exist_ok=True)
SPEC={
 'VEH-000006': dict(name='Cargo handcart',source='Vehicles_HumanPowered_001.glb',sha='28e5f1ccd03ca04fa2a89cadfd15563653539c194a7ae479695ddc09f14f725a',dims=(1.80909628,1.29439998,.98999998),source_min=(-.6965,-.6472,.01),source_max=(1.11259628,.6472,1),cx=-.02,z=.4,cy=.58,r=.39,w=.134,box=(-.6965,.6965,.487,.475,1.0),hand=True),
 'VEH-000020': dict(name='Ox cart',source='Vehicles_Cycles_AnimalDrawn_002.glb',sha='9e3a4729ab7e7553146dac6f44aa451f0f776bdf2aff46c104cca5e92a6a2454',dims=(2.60950005,1.51999998,1.31000006),source_min=(-1.1675,-.76,.01),source_max=(1.442,.76,1.32),cx=-.38,z=.56,cy=.68,r=.55,w=.16,box=(-1.1675,.567,.637,.64,1.32),hand=False)}
ID,TIER=sys.argv[sys.argv.index('--')+1:sys.argv.index('--')+3]
S=SPEC[ID]; assert TIER in ('MASTER','R0','R1','R2')
src=ROOT/'source_original'/S['source']; assert hashlib.sha256(src.read_bytes()).hexdigest()==S['sha']
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
for m in list(bpy.data.materials):
 if not m.users:bpy.data.materials.remove(m)
rank={'MASTER':0,'R0':1,'R1':2,'R2':3}[TIER]
N=(96,48,24,12)[rank]; texpx=(1024,512,256,128)[rank]; RNG=np.random.default_rng(int(ID[-6:])+20261230)
objects=[]; wheel_centers={}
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
wood=make_mat('Blond_oak_plank',(174,132,91),'wood')
darkwood=make_mat('Weathered_oak_frame',(144,103,65),'wood')
iron=make_mat('Forged_iron_tire',(102,108,109),'iron')
def add_obj(o,mat,group):
 o.data.materials.append(mat);o['canonical_visual_id']=ID;o['cart_group']=group;objects.append(o);return o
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
hand=S['hand'];x0,x1,width,z0,zmax=S['box'];L=x1-x0;xc=(x0+x1)/2;wall=.058 if hand else .072
# Cargo floor made of actual separate parallel boards; seam gaps are physical but small.
floor_z=z0+.025;floor_thick=.07 if hand else .095
nboards=1 if rank==3 else (6 if hand else 8)
for i in range(nboards):
 y=-width+(i+.5)*2*width/nboards
 box(f'Floor plank {i+1}',(xc,y,floor_z),(L-.025,2*width/nboards-.005,floor_thick),wood,bevel=.005)
# longitudinal frame beams and crossmembers beneath cargo floor
for a in (-1,1):
 box('Chassis longitudinal rail',(xc,a*(width-.125),z0-.035),(L-.015,.105,.105),darkwood,bevel=.006)
for x in ((xc,) if rank==3 else (x0+.14,xc,x1-.14)):
 box('Underside cross member',(x,0,z0-.067),(.095,width*1.76,.095),darkwood,bevel=.004)
# Side walls: distinct slatted handcart, heavier ox cart with broader boards.
bottom=z0+floor_thick*.72;top=zmax-.025
nr=1 if rank==3 else 3
for sign in (-1,1):
 for j in range(nr):
  hh=(top-bottom)/nr;gap=.014 if hand else .004
  box(f'Side board {sign:+d}-{j+1}',(xc,sign*(width-wall/2),bottom+(j+.5)*hh),(L-.015,wall,hh-gap),wood,bevel=.005)
 for xpos in (x0+wall*.58,x1-wall*.58):
  box('Square mortised corner upright',(xpos,sign*(width-wall*.52),(z0+zmax)/2),(wall*1.15,wall*1.22,zmax-z0),darkwood if rank==0 else wood,bevel=.006)
 # iron forged angle brackets, heavier on ox cart
 if not hand and rank<3:
  for xpos in (x0+.10,x1-.10):
   box('Forged side reinforcement plate',(xpos,sign*(width+.011),z0+.125),(.14,.023,.21),iron,bevel=.004)
 for j,xpos in enumerate((x0+.16,x1-.16)):
  if rank<=1:
   for k in range(nr):
    cylinder('Square-head side nail',(xpos,sign*(width+.004),bottom+(k+.5)*(top-bottom)/nr),.009,.014,iron,axis='Y',segments=8)
# End walls, smaller wooden transverse planks; rim corner posts remain visible.
for sign,xpos in ((-1,x0+wall/2),(1,x1-wall/2)):
 for j in range(nr):
  hh=(top-bottom)/nr;gap=.012 if hand else .004
  box(f'End board {sign:+d}-{j+1}',(xpos,0,bottom+(j+.5)*hh),(wall,2*(width-wall*.8),hh-gap),wood,bevel=.005)
 if rank<=1:
  for yy in (-width+.13,width-.13):
   for k in range(nr):cylinder('End board peg nail',(xpos+sign*(wall/2+.004),yy,bottom+(k+.5)*(top-bottom)/nr),.008,.012,iron,axis='X',segments=8)
# Handles vs central yoke. Handcart has two distinct tapered shafts; ox cart single drawbar and cross yoke.
if hand:
 for sign in (1,-1):
  beam('Tapered hand shaft '+str(sign),(x1-.04,sign*.36,.53),(S['source_max'][0]-.02,sign*.235,.58),.065,.068,darkwood)
  if rank<=1:
   # Carved grip end and two functional forged fasteners on the joining rail.
   beam('Rounded grip end',(S['source_max'][0]-.14,sign*.26,.565),(S['source_max'][0]-.014,sign*.235,.585),.061,.061,wood,bevel=.015)
   cylinder('Handle pin',(x1-.023,sign*.35,.58),.016,.016,iron,axis='Z',segments=10)
else:
 beam('Long reinforced central wooden drawbar',(x1-.08,0,.66),(1.395,0,.772),.115,.115,darkwood,bevel=.009)
 box('Transverse yoke', (1.4,0,.77),(.084,.78,.084),wood,bevel=.008)
 if rank<=1:
  box('Drawbar iron keeper',(1.339,0,.77),(.045,.149,.143),iron,bevel=.005)
  cylinder('Yoke cross pin',(1.4,0,.822),.023,.019,iron,axis='Z',segments=12)
# Independent wheels: spoked, real annular wooden felloes plus thin forged iron tires.
cx,cz,cy,r,w=S['cx'],S['z'],S['cy'],S['r'],S['w'];hw=w*.5
cylinder('Continuous axle',(cx,0,cz),.044 if hand else .058,2*(cy+.025),iron,axis='Y')
for sign in (-1,1):
 group='Wheel_L' if sign>0 else 'Wheel_R';center=(cx,sign*cy,cz);wheel_centers[group]=list(center)
 wood_outer=r-.023;wood_inner=r-(.080 if hand else .106);wood_hw=hw-.008
 # bevel the rim profile without zero-area cap polygons
 if rank<=1:
  p=[(wood_inner,-wood_hw+.008),(wood_inner+.007,-wood_hw),(wood_outer-.006,-wood_hw),(wood_outer,-wood_hw+.006),(wood_outer,wood_hw-.006),(wood_outer-.006,wood_hw),(wood_inner+.007,wood_hw),(wood_inner,wood_hw-.008)]
 else:p=[(wood_inner,-wood_hw),(wood_outer,-wood_hw),(wood_outer,wood_hw),(wood_inner,wood_hw)]
 ring('Segmented hardwood wheel rim',center,p,wood,group)
 tire_inner=wood_outer-.002
 if rank<=1:
  p=[(tire_inner,-hw+.004),(r-.004,-hw),(r,-hw+.004),(r,hw-.004),(r-.004,hw),(tire_inner,hw-.004)]
 else:p=[(tire_inner,-hw),(r,-hw),(r,hw),(tire_inner,hw)]
 ring('Hot-fitted forged iron tire',center,p,iron,group)
 hubr=.076 if hand else .103
 cylinder('Carved hardwood hub',center,hubr,w*.90,darkwood,group,segments=(40,24,16,10)[rank])
 for k in range(8):
  a=math.tau*k/8
  beam(f'Hand-fitted spoke {k+1}',(cx+(hubr*.72)*math.cos(a),sign*cy,cz+(hubr*.72)*math.sin(a)),(cx+(wood_inner+.010)*math.cos(a),sign*cy,cz+(wood_inner+.010)*math.sin(a)),.043 if hand else .054,.038 if hand else .047,wood,group,bevel=.004)
  # Radial felloe joints: etched plates and wooden dowels are visible at close detail.
  if rank<=1:
   b=a+math.pi/8
   px=cx+(r-.040)*math.cos(b);pz=cz+(r-.040)*math.sin(b)
   cylinder('Rim wooden dowel',(px,sign*cy+sign*(wood_hw+.001),pz),.007,.009,darkwood,group,segments=8)
 for side in (() if rank==3 else (-1,1)):
  band_y=sign*cy+side*(wood_hw-.009)
  ring('Hub forged washer',(cx,band_y,cz),[(hubr*.57,-.008),(hubr*.95,-.008),(hubr*.95,.008),(hubr*.57,.008)],iron,group,segments=max(12,N//2))
 if rank<=2:
  cylinder('Retained hub pin cap',(cx,sign*cy+sign*(hw-.013),cz),hubr*.43,.026,iron,group,segments=12)
# Match actual reference dimensions exactly and center physical footprint. This is a separate candidate;
# originals and existing gameplay/rig bindings are not modified.
bpy.context.view_layer.update()
V=[o.matrix_world@v.co for o in objects for v in o.data.vertices]
lo=Vector(tuple(min(v[i] for v in V) for i in range(3)));hi=Vector(tuple(max(v[i] for v in V) for i in range(3)))
target=Vector(S['dims']);scale=Vector(tuple(target[i]/(hi[i]-lo[i]) for i in range(3)));mid=(lo+hi)/2
offset=Vector((mid.x,mid.y,lo.z))
def map_p(p):return Vector(tuple((p[i]-offset[i])*scale[i] for i in range(3)))
for o in objects:
 M=o.matrix_world.copy()
 for v in o.data.vertices:v.co=map_p(M@v.co)
 o.matrix_world=Matrix.Identity(4);o.data.update()
for group,p in wheel_centers.items():wheel_centers[group]=list(map_p(Vector(p)))
# R0/R1/R2 join three functional groups, preserving independent wheel pivots.
if rank:
 out=[];grouped={g:[o for o in objects if o['cart_group']==g] for g in ('Body','Wheel_L','Wheel_R')}
 for group in ('Body','Wheel_L','Wheel_R'):
  obs=grouped[group]
  bpy.ops.object.select_all(action='DESELECT')
  for o in obs:o.select_set(True)
  bpy.context.view_layer.objects.active=obs[0];bpy.ops.object.join();o=bpy.context.object;o.name=f'{ID}_FP_CART_{TIER}_{group}'
  # Pivot is exactly at the wheel's geometric axle center. No animation is fabricated.
  pivot=Vector(wheel_centers[group]) if group!='Body' else Vector((0,0,0))
  for v in o.data.vertices:v.co-=pivot
  o.location=pivot;o['canonical_visual_id']=ID;o['cart_group']=group;o['tier']=TIER
  if group!='Body':o['rotation_axis_blender']='Y';o['rotation_axis_gltf']='Z'
  out.append(o)
 objects=out
bpy.context.view_layer.update()
tris=0
for o in objects:o.data.calc_loop_triangles();tris+=len(o.data.loop_triangles)
name=f'{ID}_FP_CART_{TIER}';meta=dict(id=ID,tier=TIER,triangles=tris,dimensions_blender_m=list(S['dims']),source=S['source'],source_sha256=S['sha'],wheel_centers=wheel_centers,texture_cap=texpx,parts=len(objects))
if rank==0:
 bpy.ops.wm.save_as_mainfile(filepath=str(OUT/(name+'.blend')))
else:
 bpy.ops.export_scene.gltf(filepath=str(OUT/(name+'.glb')),export_format='GLB',export_extras=True,export_yup=True,export_animations=False)
 meta['bytes']=(OUT/(name+'.glb')).stat().st_size
(OUT/(name+'.json')).write_text(json.dumps(meta,indent=2)+'\n');print('CART_BUILD',json.dumps(meta),flush=True)
