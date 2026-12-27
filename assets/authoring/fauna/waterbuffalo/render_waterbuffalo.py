import bpy,sys
from pathlib import Path
from mathutils import Vector
out=Path(sys.argv[sys.argv.index('--')+1]);scene=bpy.context.scene
for o in bpy.data.objects:
 if o.type=='MESH':o.hide_render=True
world=scene.world;world.use_nodes=True;world.node_tree.nodes['Background'].inputs[0].default_value=(.55,.66,.81,1);world.node_tree.nodes['Background'].inputs[1].default_value=.75
m=bpy.data.materials.new('Neutral ground');m.diffuse_color=(.19,.22,.18,1)
bpy.ops.mesh.primitive_plane_add(size=100);plane=bpy.context.object;plane.location.z=-.025;plane.data.materials.append(m)
def aim(o,t):o.rotation_euler=(Vector(t)-o.location).to_track_quat('-Z','Y').to_euler()
bpy.ops.object.light_add(type='AREA');key=bpy.context.object;key.data.energy=1050;key.data.size=4;key.location=(3,-4,6);aim(key,(0,0,.90))
bpy.ops.object.light_add(type='AREA');fill=bpy.context.object;fill.data.energy=480;fill.data.size=3;fill.location=(-3,1,4);aim(fill,(0,0,.90))
bpy.ops.object.camera_add();cam=bpy.context.object;scene.camera=cam;cam.data.type='ORTHO';cam.data.ortho_scale=3.75
scene.render.engine='CYCLES';scene.cycles.samples=12;scene.cycles.use_denoising=False;scene.render.resolution_x=580;scene.render.resolution_y=580;scene.render.image_settings.file_format='PNG';scene.view_settings.view_transform='AgX'
for tier in ('MASTER','HQ','R0','R1'):
 ob=bpy.data.objects['PAN-000027_'+tier];ob.hide_render=False;ob.hide_set(False)
 for label,loc,target,scale in [('side',(7,-3,3.9),(0,-.12,.99),3.75),('front',(4,-7,3.7),(0,-.25,.99),3.75)]:
  cam.location=loc;aim(cam,target);cam.data.ortho_scale=scale;scene.render.filepath=str(out/f'{tier}_{label}.png');bpy.ops.render.render(write_still=True)
 ob.hide_render=True
print('CAPEBUFFALO_VISUAL_OK')

