import bpy,sys
from pathlib import Path
from mathutils import Vector
p=Path(sys.argv[sys.argv.index('--')+1]).resolve();scene=bpy.context.scene
for o in bpy.data.objects:
 if o.type=='MESH':o.hide_render=True
world=scene.world;world.use_nodes=True;world.node_tree.nodes['Background'].inputs[0].default_value=(.43,.55,.70,1);world.node_tree.nodes['Background'].inputs[1].default_value=.95
gm=bpy.data.materials.new('Preview ground');gm.diffuse_color=(.18,.21,.18,1)
bpy.ops.mesh.primitive_plane_add(size=250);ground=bpy.context.object;ground.data.materials.append(gm)
def aim(o,p):o.rotation_euler=(Vector(p)-o.location).to_track_quat('-Z','Y').to_euler()
bpy.ops.object.light_add(type='SUN');sun=bpy.context.object;sun.data.energy=2.0;sun.rotation_euler=(.5,-.45,-.4)
bpy.ops.object.camera_add();cam=bpy.context.object;scene.camera=cam;cam.data.type='ORTHO'
scene.render.engine='CYCLES';scene.cycles.samples=24;scene.cycles.use_denoising=False
scene.render.resolution_x=450;scene.render.resolution_y=450;scene.render.resolution_percentage=100
scene.render.image_settings.file_format='PNG';scene.view_settings.view_transform='AgX'
for n in [36,38]:
 master=bpy.data.objects[f'BLD-{n:06}_MASTER']
 for tag,lod in [('preview','MASTER'),('R0','R0')]:
  o=bpy.data.objects[f'BLD-{n:06}_{lod}'];o.hide_render=False;o.hide_set(False);o.location=master.location
  if n==36:
   pt=o.location+Vector((0,0,3.65));cam.location=pt+Vector((10,-13,9));cam.data.ortho_scale=10.5
  else:
   pt=o.location+Vector((0,0,.1));cam.location=pt+Vector((16,-60,80));cam.data.ortho_scale=105
  ground.location=(o.location.x,o.location.y,-.15);aim(cam,pt);scene.render.filepath=str(p/f'{tag}_{n}.png');bpy.ops.render.render(write_still=True)
  if n==38:
   cam.data.ortho_scale=9.5;cam.location=pt+Vector((6,-8,12));aim(cam,pt);scene.render.filepath=str(p/f'{tag}_{n}_detail.png');bpy.ops.render.render(write_still=True)
  o.hide_render=True
