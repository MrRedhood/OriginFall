"""Actual Blender close-up QA for anatomical head, keratin horns and thick folded skin."""
import bpy,sys
from pathlib import Path
from mathutils import Vector
out=Path(sys.argv[sys.argv.index('--')+1]);out.mkdir(parents=True,exist_ok=True);scene=bpy.context.scene
aid='FAU-000036';rig=bpy.data.objects.get(aid+'_RIG')
if rig:
 for tr in rig.animation_data.nla_tracks:tr.mute=True
 rig.animation_data.action=None
 for b in rig.pose.bones:b.matrix_basis.identity()
for o in bpy.data.objects:
 if o.type=='MESH':o.hide_render=True
world=scene.world;world.use_nodes=True;world.node_tree.nodes['Background'].inputs[0].default_value=(.40,.46,.52,1);world.node_tree.nodes['Background'].inputs[1].default_value=.48
def aim(o,p):o.rotation_euler=(Vector(p)-o.location).to_track_quat('-Z','Y').to_euler()
for loc,energy,size in [((3.2,-4.3,3.8),410,2.6),((-3.4,-1.3,3.6),210,2.0),((1.8,3.3,2.7),190,2.0)]:
 bpy.ops.object.light_add(type='AREA',location=loc);o=bpy.context.object;o.data.energy=energy;o.data.size=size;aim(o,(0,-1,1.1))
bpy.ops.object.camera_add(location=(4.2,-4.8,2.45));cam=bpy.context.object;scene.camera=cam;cam.data.type='ORTHO'
scene.render.engine='CYCLES';scene.cycles.samples=36;scene.cycles.use_denoising=False;scene.render.resolution_x=760;scene.render.resolution_y=660;scene.render.resolution_percentage=100;scene.render.film_transparent=True;scene.view_settings.view_transform='AgX'
for lod in ('MASTER','HQ','R0'):
 for ob in bpy.data.objects:
  if ob.type=='MESH':ob.hide_render=ob.name!=aid+'_'+lod;ob.hide_set(ob.hide_render)
 for label,loc,target,scale in [('head',(3.5,-5.5,2.2),(0,-1.42,.43),1.65),('skin',(3.7,-.8,2.6),(0,.08,.48),2.10),('tail_detail',(0,5.0,3.7),(0,1.85,.29),2.35)]:
  cam.location=loc;cam.data.ortho_scale=scale;aim(cam,target);scene.render.filepath=str(out/f'{lod}_{label}.png');bpy.ops.render.render(write_still=True)
print('BEAVER_CLOSE_DETAIL_OK')

