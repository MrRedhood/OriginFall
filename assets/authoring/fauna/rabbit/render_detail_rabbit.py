"""Actual Blender close-up QA for anatomical head, keratin horns and thick folded skin."""
import bpy,sys
from pathlib import Path
from mathutils import Vector
out=Path(sys.argv[sys.argv.index('--')+1]);out.mkdir(parents=True,exist_ok=True);scene=bpy.context.scene
aid='FAU-000031';rig=bpy.data.objects.get(aid+'_RIG')
if rig:
 for tr in rig.animation_data.nla_tracks:tr.mute=True
 rig.animation_data.action=None
 for b in rig.pose.bones:b.matrix_basis.identity()
for o in bpy.data.objects:
 if o.type=='MESH':o.hide_render=True
world=scene.world;world.use_nodes=True;world.node_tree.nodes['Background'].inputs[0].default_value=(.40,.46,.52,1);world.node_tree.nodes['Background'].inputs[1].default_value=.48
def aim(o,p):o.rotation_euler=(Vector(p)-o.location).to_track_quat('-Z','Y').to_euler()
for loc,energy,size in [((1.1,-1.5,1.5),140,1.1),((-1.1,-.45,1.1),62,.9),((.45,1.0,1.2),66,.8)]:
 bpy.ops.object.light_add(type='AREA',location=loc);o=bpy.context.object;o.data.energy=energy;o.data.size=size;aim(o,(0,-1,1.1))
bpy.ops.object.camera_add(location=(4.2,-4.8,2.45));cam=bpy.context.object;scene.camera=cam;cam.data.type='ORTHO'
scene.render.engine='CYCLES';scene.cycles.samples=36;scene.cycles.use_denoising=False;scene.render.resolution_x=760;scene.render.resolution_y=660;scene.render.resolution_percentage=100;scene.render.film_transparent=True;scene.view_settings.view_transform='AgX'
for lod in ('MASTER','HQ','R0'):
 for ob in bpy.data.objects:
  if ob.type=='MESH':ob.hide_render=ob.name!=aid+'_'+lod;ob.hide_set(ob.hide_render)
 for label,loc,target,scale in [('head',(1.2,-1.8,1.0),(0,-.19,.25),.34),('skin',(1.7,-.60,1.1),(0,.00,.16),.48),('ear_front',(0,-1.8,.55),(0,-.17,.27),.27)]:
  cam.location=loc;cam.data.ortho_scale=scale;aim(cam,target);scene.render.filepath=str(out/f'{lod}_{label}.png');bpy.ops.render.render(write_still=True)
print('RABBIT_CLOSE_DETAIL_OK')
