import bpy,sys
from pathlib import Path
from mathutils import Vector
out=Path(sys.argv[sys.argv.index('--')+1]);scene=bpy.context.scene
for o in bpy.data.objects:
 if o.type=='MESH':o.hide_render=True
world=scene.world;world.use_nodes=True;world.node_tree.nodes['Background'].inputs[0].default_value=(.43,.55,.70,1);world.node_tree.nodes['Background'].inputs[1].default_value=.65
ground_mat=bpy.data.materials.new('Preview ground');ground_mat.diffuse_color=(.18,.21,.18,1)
bpy.ops.mesh.primitive_plane_add(size=500);ground=bpy.context.object;ground.data.materials.append(ground_mat)
def aim(obj,pt):obj.rotation_euler=(Vector(pt)-obj.location).to_track_quat('-Z','Y').to_euler()
bpy.ops.object.light_add(type='AREA');key=bpy.context.object;key.data.energy=2900;key.data.shape='DISK';key.data.size=10
bpy.ops.object.light_add(type='AREA');fill=bpy.context.object;fill.data.energy=1200;fill.data.size=7
bpy.ops.object.camera_add();cam=bpy.context.object;scene.camera=cam;cam.data.type='ORTHO';cam.data.clip_end=1000
scene.render.engine='CYCLES';scene.cycles.samples=20;scene.cycles.use_denoising=False;scene.render.resolution_x=450;scene.render.resolution_y=450;scene.render.resolution_percentage=100;scene.render.image_settings.file_format='PNG'
for n in range(261,271):
 master=bpy.data.objects[f'BLD-{n:06}_MASTER'];base=master.location.copy();span=max(master.dimensions.x,master.dimensions.y);pt=base+Vector((0,0,master.dimensions.z*.40))
 ground.location=(base.x,base.y,-.14);key.location=base+Vector((4,-9,13));aim(key,pt);fill.location=base+Vector((-8,8,9));aim(fill,pt)
 cam.data.ortho_scale=max(9,span*1.48);cam.location=base+Vector((12,-16,11))*max(1,span/8);aim(cam,pt)
 for lab,prefix in [('MASTER','preview'),('R0','R0')]:
  o=bpy.data.objects[f'BLD-{n:06}_{lab}'];o.location=base;o.hide_set(False);o.hide_render=False
  scene.render.filepath=str(out/f'{prefix}_{n:02}.png');bpy.ops.render.render(write_still=True);o.hide_render=True
print('INTACT_RENDER_OK')
