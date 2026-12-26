"""Actual rigged Blender rest-state, map, and selected animated pose renders."""
import bpy,sys,json
from pathlib import Path
from mathutils import Vector
out=Path(sys.argv[sys.argv.index('--')+1]);out.mkdir(parents=True,exist_ok=True)
scene=bpy.context.scene;aid=next(o.name.split('_')[0] for o in bpy.data.objects if o.name.endswith('_MASTER'));rig=bpy.data.objects[aid+'_RIG'];meshes=[bpy.data.objects[aid+'_'+l] for l in ('MASTER','HQ','R0','R1')]
for t in rig.animation_data.nla_tracks:t.mute=True
for b in rig.pose.bones:b.rotation_euler=(0,0,0);b.location=(0,0,0)
rig.animation_data.action=None;scene.frame_set(1)
world=scene.world;world.use_nodes=True;world.node_tree.nodes['Background'].inputs[0].default_value=(.48,.57,.67,1);world.node_tree.nodes['Background'].inputs[1].default_value=.7
gm=bpy.data.materials.new('ground');gm.diffuse_color=(.28,.24,.18,1);bpy.ops.mesh.primitive_plane_add(size=60);ground=bpy.context.object;ground.data.materials.append(gm)
def aim(o,p):o.rotation_euler=(Vector(p)-o.location).to_track_quat('-Z','Y').to_euler()
for loc,energy,size in [((1.3,-1.7,2.4),185,1.3),((-1.2,.4,1.6),76,1.0)]:
 bpy.ops.object.light_add(type='AREA',location=loc);o=bpy.context.object;o.data.energy=energy;o.data.shape='DISK';o.data.size=size;aim(o,(0,-.03,.23))
bpy.ops.object.camera_add(location=(6,-7,3.7));cam=bpy.context.object;scene.camera=cam;cam.data.type='ORTHO';cam.data.ortho_scale=1.02;aim(cam,(0,-.03,.23))
scene.render.engine='CYCLES';scene.cycles.samples=16;scene.cycles.use_denoising=False;scene.render.resolution_x=640;scene.render.resolution_y=534;scene.render.resolution_percentage=100;scene.render.image_settings.file_format='PNG';scene.view_settings.view_transform='AgX'
for lod in ('MASTER','HQ','R0','R1'):
 for o in meshes:o.hide_render=not o.name.endswith(lod);o.hide_set(not o.name.endswith(lod))
 scene.render.filepath=str(out/(lod+'.png'));bpy.ops.render.render(write_still=True)
for o in meshes:o.hide_render=not o.name.endswith('R0');o.hide_set(not o.name.endswith('R0'))
ground.hide_render=True;scene.render.film_transparent=True;scene.render.resolution_x=128;scene.render.resolution_y=128;scene.render.filepath=str(out/'map.png');bpy.ops.render.render(write_still=True)
ground.hide_render=False;scene.render.film_transparent=False;scene.render.resolution_x=420;scene.render.resolution_y=350;scene.cycles.samples=10
body=bpy.data.objects[aid+'_R0'];log=[]
for clip,f in [('idle',1),('lope',9),('lope',17),('lope',25),('long_bound',13),('forage',37),('alert',37),('ear_scan',37),('freeze',37),('groom',37),('sniff',37),('sprint',11),('crouch',73),('zigzag',15),('death',73)]:
 for b in rig.pose.bones:b.rotation_euler=(0,0,0);b.location=(0,0,0)
 rig.animation_data.action=bpy.data.actions[clip];scene.frame_set(f);bpy.context.view_layer.update()
 ev=body.evaluated_get(bpy.context.evaluated_depsgraph_get());me=ev.to_mesh();v=[ev.matrix_world@v.co for v in me.vertices];coords=[[min(p[i] for p in v),max(p[i] for p in v)] for i in range(3)];ev.to_mesh_clear();log.append({'clip':clip,'frame':f,'bounds':coords})
 cam.data.ortho_scale=1.18 if clip in ('death','lope','long_bound','sprint') else 1.02
 aim(cam,(.04,-.02,.16) if clip=='death' else (0,-.03,.26) if clip in ('lope','long_bound','sprint') else (0,-.03,.23))
 scene.render.filepath=str(out/f'{clip}_{f}.png');bpy.ops.render.render(write_still=True)
(out/'pose_bounds.json').write_text(json.dumps(log,indent=2));print('FAUNA_QA_RENDER_OK',aid,flush=True)
