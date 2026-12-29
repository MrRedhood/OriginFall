"""Render a reusable original jacaranda panicle material from actual modeled flowers."""
import bpy,math,numpy as np
from pathlib import Path
from mathutils import Vector
root=Path(__file__).resolve().parent
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
rng=np.random.default_rng(201)
mats=[]
for i,col in enumerate(((.23,.105,.49,1),(.31,.145,.62,1),(.39,.20,.71,1),(.49,.27,.78,1),(.13,.048,.32,1),(.18,.095,.055,1))):
 m=bpy.data.materials.new('Panicle tone '+str(i));m.use_nodes=True;p=m.node_tree.nodes['Principled BSDF'];p.inputs['Base Color'].default_value=col;p.inputs['Roughness'].default_value=.72;mats.append(m)
verts=[];faces=[];mis=[]
def stem(a,b,r):
 d=(b-a).normalized();u=d.cross(Vector((0,0,1))).normalized()
 if u.length<.01:u=Vector((1,0,0))
 v=d.cross(u).normalized();base=len(verts)
 for c,radius in [(a,r),(b,r*.6)]:
  for k in range(6):
   t=k*math.tau/6;verts.append(tuple(c+radius*(u*math.cos(t)+v*math.sin(t))))
 for k in range(6):faces.append((base+k,base+(k+1)%6,base+6+(k+1)%6,base+6+k));mis.append(5)
def flower(pos,d,size,shade):
 d=d.normalized();u=d.cross(Vector((0,0,1))).normalized()
 if u.length<.01:u=Vector((1,0,0))
 v=d.cross(u).normalized();base=len(verts);ang=float(rng.uniform(0,math.tau))
 steps=30
 for h,rad in [(0,.005),(.012,.007),(.027,.009),(.037,.013),(.045,.019),(.051,.025),(.055,.030),(.057,.031)]:
  for k in range(steps):
   a=k*math.tau/steps+ang;wave=math.cos(5*(a-ang));f=max(0,h-.041)/.016;r=rad*(1+.12*f*wave);edge=h+.004*f*wave
   verts.append(tuple(pos+d*edge*size+size*r*(u*math.cos(a)+v*math.sin(a))))
 for j in range(7):
  for k in range(steps):faces.append((base+j*steps+k,base+j*steps+(k+1)%steps,base+(j+1)*steps+(k+1)%steps,base+(j+1)*steps+k));mis.append(4 if j==0 else shade)
# Dense branched panicle, tapering toward its tip.
for tier in range(5):
 z=-.16+tier*.073; radius=.15*(1-0.13*tier)
 stem(Vector((0,0,z)),Vector((0,0,z+.08)),.005)
 for k in range(6):
  a=k*math.tau/6+tier*.61;rad=radius*float(rng.uniform(.6,1.1));pos=Vector((math.cos(a)*rad,math.sin(a)*rad,z+float(rng.uniform(-.022,.030))))
  stem(Vector((0,0,z-.018)),pos,.003)
  for i in range(2):
   v=Vector((math.cos(a)*float(rng.uniform(.55,1)), math.sin(a)*float(rng.uniform(.55,1)),float(rng.uniform(-.3,.9))))
   flower(pos+Vector(rng.uniform(-.024,.024,3)),v,float(rng.uniform(.8,1.25)),int(rng.integers(0,4)))
mesh=bpy.data.meshes.new('Panicle');mesh.from_pydata(verts,[],faces);mesh.update()
o=bpy.data.objects.new('Jacaranda flowers',mesh);bpy.context.collection.objects.link(o)
for m in mats:mesh.materials.append(m)
mesh.polygons.foreach_set('material_index',np.array(mis,np.int32))
for p in mesh.polygons:p.use_smooth=True
scene=bpy.context.scene
def aim(ob,target):ob.rotation_euler=(Vector(target)-ob.location).to_track_quat('-Z','Y').to_euler()
bpy.ops.object.camera_add(location=(.5,-1.7,.35));cam=bpy.context.object;aim(cam,(0,0,.01));cam.data.type='ORTHO';cam.data.ortho_scale=.48;scene.camera=cam
for xyz,power,sz in [((.55,-.8,.9),28,.75),((-.7,-.3,.7),12,.6),((.4,.5,.5),18,.6)]:
 bpy.ops.object.light_add(type='AREA',location=xyz);l=bpy.context.object;l.data.energy=power;l.data.size=sz;aim(l,(0,0,0))
scene.world.use_nodes=True;scene.world.node_tree.nodes['Background'].inputs['Color'].default_value=(.45,.45,.45,1);scene.world.node_tree.nodes['Background'].inputs['Strength'].default_value=.45
scene.render.engine='CYCLES';scene.cycles.samples=32;scene.cycles.use_denoising=True;scene.render.film_transparent=True
scene.render.resolution_x=512;scene.render.resolution_y=512;scene.render.resolution_percentage=100;scene.render.image_settings.file_format='PNG';scene.render.image_settings.color_mode='RGBA';scene.render.filepath=str(root/'candidates/jacaranda_panicle_atlas.png')
scene.view_settings.view_transform='Standard';scene.view_settings.look='Medium High Contrast';scene.view_settings.exposure=-.2
bpy.ops.wm.save_as_mainfile(filepath=str(root/'candidates/jacaranda_panicle_authoring.blend'))
bpy.ops.render.render(write_still=True)
