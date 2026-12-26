import bpy,sys
from pathlib import Path
from mathutils import Vector
p=Path(sys.argv[sys.argv.index('--')+1]).resolve();scene=bpy.context.scene
world=scene.world;world.use_nodes=True;world.node_tree.nodes['Background'].inputs[0].default_value=(.54,.65,.76,1);world.node_tree.nodes['Background'].inputs[1].default_value=.9
bpy.ops.object.light_add(type='SUN');sun=bpy.context.object;sun.data.energy=2.4;sun.rotation_euler=(.45,-.5,-.65)
bpy.ops.object.camera_add();cam=bpy.context.object;scene.camera=cam;cam.data.type='ORTHO';scene.render.engine='CYCLES';scene.cycles.samples=12;scene.cycles.use_denoising=False;scene.render.film_transparent=True;scene.render.resolution_x=320;scene.render.resolution_y=320;scene.render.resolution_percentage=100
for aid,z,span in [('WTR-000070',.90,2.65),('WTR-000072',.80,2.60),('WTR-000084',.62,3.10),('WTR-000085',.82,2.50)]:
 for o in bpy.data.objects:
  if o.type=='MESH':o.hide_render=not o.name.startswith(aid)
 pt=Vector((0,0,z));cam.location=pt+Vector((span*.62,-span,span*.83));cam.data.ortho_scale=span*1.12;cam.rotation_euler=(pt-cam.location).to_track_quat('-Z','Y').to_euler()
 for f in (1,8,13,25,49):
  scene.frame_set(f);scene.render.filepath=str(p/f'{aid}_{f}.png');bpy.ops.render.render(write_still=True)
