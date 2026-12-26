import bpy,sys
from pathlib import Path
from mathutils import Vector
p=Path(sys.argv[sys.argv.index('--')+1]).resolve();scene=bpy.context.scene
for o in bpy.data.objects:
 if o.type=='MESH':o.hide_render=True
world=scene.world;world.use_nodes=True;world.node_tree.nodes['Background'].inputs[0].default_value=(.43,.55,.70,1);world.node_tree.nodes['Background'].inputs[1].default_value=.8
gm=bpy.data.materials.new('preview ground');gm.diffuse_color=(.18,.21,.18,1)
bpy.ops.mesh.primitive_plane_add(size=100);ground=bpy.context.object;ground.data.materials.append(gm)
def aim(o,p):o.rotation_euler=(Vector(p)-o.location).to_track_quat('-Z','Y').to_euler()
bpy.ops.object.light_add(type='SUN');sun=bpy.context.object;sun.data.energy=1.7;sun.rotation_euler=(.55,-.5,-.4)
bpy.ops.object.camera_add();cam=bpy.context.object;scene.camera=cam;cam.data.type='ORTHO'
scene.render.engine='CYCLES';scene.cycles.samples=8;scene.cycles.use_denoising=False
scene.render.resolution_x=256;scene.render.resolution_y=256;scene.render.resolution_percentage=100;scene.render.image_settings.file_format='PNG';scene.view_settings.view_transform='AgX'
for n in range(181,191):
 master=bpy.data.objects[f'BLD-{n:06}_MASTER'];base=master.location
 for state in ['frame','damaged','ruined']:
  o=bpy.data.objects[f'BLD-{n:06}_{state}'];o.hide_render=False;o.hide_set(False);o.location=base
  span=max(master.dimensions.x,master.dimensions.y,master.dimensions.z)
  pt=base+Vector((0,0,master.dimensions.z*.33))
  cam.location=pt+Vector((12,-16,11));aim(cam,pt);cam.data.ortho_scale=max(5.5,span*1.48);ground.location=(base.x,base.y,-.60 if n in (168,178,182,188) else -.15)
  scene.render.filepath=str(p/f'state_{n:02}_{state}.png');bpy.ops.render.render(write_still=True);o.hide_render=True
print("STATE_RENDER_OK")
