import bpy,sys
from pathlib import Path
from mathutils import Vector
p=Path(sys.argv[sys.argv.index('--')+1]).resolve();scene=bpy.context.scene
world=scene.world;world.use_nodes=True;world.node_tree.nodes['Background'].inputs[0].default_value=(.54,.65,.76,1);world.node_tree.nodes['Background'].inputs[1].default_value=.9
def aim(o,p):o.rotation_euler=(Vector(p)-o.location).to_track_quat('-Z','Y').to_euler()
bpy.ops.object.light_add(type='SUN');sun=bpy.context.object;sun.data.energy=2.4;sun.rotation_euler=(.45,-.5,-.65)
bpy.ops.object.camera_add();cam=bpy.context.object;scene.camera=cam;cam.data.type='ORTHO';cam.location=(5,-6,5);aim(cam,(0,0,1.35));cam.data.ortho_scale=4.8;scene.render.engine='CYCLES';scene.cycles.samples=16;scene.cycles.use_denoising=False;scene.render.resolution_percentage=100;scene.render.resolution_x=400;scene.render.resolution_y=400;scene.render.image_settings.file_format='PNG';scene.render.film_transparent=True;scene.view_settings.view_transform='AgX'
for n in (1,13,25,49):
 scene.frame_set(n);scene.render.filepath=str(p/f'frame{n}.png');bpy.ops.render.render(write_still=True)
