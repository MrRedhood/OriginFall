"""Actual Blender close-up QA for anatomical head, curved ivory tusks and coarse bristled skin."""
import bpy,sys
from pathlib import Path
from mathutils import Vector
out=Path(sys.argv[sys.argv.index('--')+1]);out.mkdir(parents=True,exist_ok=True);scene=bpy.context.scene
aid='FAU-000029';rig=bpy.data.objects.get(aid+'_RIG')
if rig:
 for tr in rig.animation_data.nla_tracks:tr.mute=True
 rig.animation_data.action=None
 for b in rig.pose.bones:b.matrix_basis.identity()
for o in bpy.data.objects:
 if o.type=='MESH':o.hide_render=True
world=scene.world;world.use_nodes=True;world.node_tree.nodes['Background'].inputs[0].default_value=(.40,.46,.52,1);world.node_tree.nodes['Background'].inputs[1].default_value=.48
def aim(o,p):o.rotation_euler=(Vector(p)-o.location).to_track_quat('-Z','Y').to_euler()
for loc,energy,size in [((2.5,-4.2,4.0),800,3.2),((-3.0,-1.2,3.0),320,2.4),((1.1,2.8,3.5),420,2.1)]:
 bpy.ops.object.light_add(type='AREA',location=loc);o=bpy.context.object;o.data.energy=energy;o.data.size=size;aim(o,(0,-1,1.1))
bpy.ops.object.camera_add(location=(4.2,-4.8,2.45));cam=bpy.context.object;scene.camera=cam;cam.data.type='ORTHO'
scene.render.engine='CYCLES';scene.cycles.samples=36;scene.cycles.use_denoising=False;scene.render.resolution_x=760;scene.render.resolution_y=660;scene.render.resolution_percentage=100;scene.render.film_transparent=True;scene.view_settings.view_transform='AgX'
for lod in ('MASTER','HQ','R0'):
 for ob in bpy.data.objects:
  if ob.type=='MESH':ob.hide_render=ob.name!=aid+'_'+lod;ob.hide_set(ob.hide_render)
 for label,loc,target,scale in [('head',(4.0,-5.6,4.0),(0,-.67,.61),1.02),('skin',(5.9,-2.8,4.5),(0,-.08,.60),1.16),('tusk_front',(0,-5.2,1.65),(0,-.77,.51),.90)]:
  cam.location=loc;cam.data.ortho_scale=scale;aim(cam,target);scene.render.filepath=str(out/f'{lod}_{label}.png');bpy.ops.render.render(write_still=True)
print('WILDBOAR_CLOSE_DETAIL_OK')
