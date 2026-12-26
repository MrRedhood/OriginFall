import bpy,sys
from pathlib import Path
from mathutils import Vector
p=Path(sys.argv[sys.argv.index('--')+1]).resolve();scene=bpy.context.scene
world=scene.world;world.use_nodes=True;world.node_tree.nodes['Background'].inputs[0].default_value=(.54,.65,.76,1);world.node_tree.nodes['Background'].inputs[1].default_value=.03
bpy.ops.object.camera_add(location=(1.10,-1.40,1.05));cam=bpy.context.object;scene.camera=cam;cam.data.type='ORTHO';cam.data.ortho_scale=.88;cam.rotation_euler=(Vector((0,0,.38))-cam.location).to_track_quat('-Z','Y').to_euler()
scene.render.engine='CYCLES';scene.cycles.samples=12;scene.cycles.use_denoising=False;scene.cycles.diffuse_bounces=0;scene.cycles.glossy_bounces=0;scene.render.film_transparent=True;scene.render.resolution_x=300;scene.render.resolution_y=300;scene.render.resolution_percentage=100
for f in (1,13,25,37,49):
 scene.frame_set(f);scene.render.filepath=str(p/f'pose_{f}.png');bpy.ops.render.render(write_still=True)
