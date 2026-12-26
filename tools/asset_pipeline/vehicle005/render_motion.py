import bpy,sys
from pathlib import Path
from mathutils import Vector
p=Path(sys.argv[sys.argv.index('--')+1]).resolve();scene=bpy.context.scene
world=scene.world;world.use_nodes=True;world.node_tree.nodes['Background'].inputs[0].default_value=(.54,.65,.76,1);world.node_tree.nodes['Background'].inputs[1].default_value=.9
def aim(o,p):o.rotation_euler=(Vector(p)-o.location).to_track_quat('-Z','Y').to_euler()
bpy.ops.object.light_add(type='SUN');sun=bpy.context.object;sun.data.energy=2.4;sun.rotation_euler=(.45,-.5,-.65)
bpy.ops.object.camera_add();cam=bpy.context.object;scene.camera=cam;cam.data.type='ORTHO';scene.render.engine='CYCLES';scene.cycles.samples=16;scene.cycles.use_denoising=False;scene.render.resolution_percentage=100;scene.render.resolution_x=320;scene.render.resolution_y=320;scene.render.image_settings.file_format='PNG';scene.render.film_transparent=True;scene.view_settings.view_transform='AgX'
for n in (42,43,44,45,46,49,50,52,53,54):
 aid=f'VEH-{n:06}';scene.frame_set(1)
 for o in bpy.data.objects:
  if o.type=='MESH':o.hide_render=not o.name.startswith(aid+'_')
 points=[o.matrix_world@Vector(v) for o in bpy.data.objects if o.type=='MESH' and not o.hide_render for v in o.bound_box]
 lo=Vector(tuple(min(v[j] for v in points) for j in range(3)));hi=Vector(tuple(max(v[j] for v in points) for j in range(3)))
 center=(lo+hi)*.5;span=max(hi-lo);cam.location=center+Vector((span*.55,-span*1.2,span*.46));aim(cam,center);cam.data.ortho_scale=span*1.43
 for frame in (1,6,18,49):
  scene.frame_set(frame);scene.render.filepath=str(p/f'{aid}_frame{frame}.png');bpy.ops.render.render(write_still=True)
