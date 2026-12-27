"""Actual original vs repaired GLB pose renders, same original species, same
native clip and time fraction. No fabricated before/after images."""
import bpy,sys,json,math
from pathlib import Path
from mathutils import Vector
B=Path(sys.argv[sys.argv.index('--')+1]);P=B/'godotqa';base=B.parent.parent/'life_animals/project/animal_assets';reg=json.load(open(P/'game/data/animal_animation_bindings.json'));ids=json.load(open(B/'spec.json'))['ids'];q=json.load(open(B.parent/'original_motion_audit/actual_original_qa.json'))
out=B/'pose_previews';out.mkdir(exist_ok=True);rows=[]
for aid in ids:
 oldrow=next(z for z in q['mesh_skin_action_rows'] if z['id']==aid)
 candidates=[x for x in oldrow['checks'] if x['over_2x_observations'] and x['source']=='native']
 worst=max(candidates,key=lambda x:x['peak_edge_ratio'])
 semantic=worst['action'];clip=reg['animals'][aid]['actions'][semantic]['clip'];name=Path(reg['animals'][aid]['path']).name
 for stage,file in [('before',base/name),('after',P/'animal_assets'/name)]:
  bpy.ops.wm.read_factory_settings(use_empty=True);bpy.ops.import_scene.gltf(filepath=str(file));sc=bpy.context.scene
  rig=next(o for o in bpy.data.objects if o.type=='ARMATURE');o=bpy.data.objects[aid+'_R0'];other=bpy.data.objects[aid+'_R1'];other.hide_render=True;other.hide_set(True)
  if rig.animation_data:
   rig.animation_data.action=None
   for tr in rig.animation_data.nla_tracks:tr.mute=True
  action=next((a for a in bpy.data.actions if a.name==clip or a.name.startswith(clip+'_')),None)
  if action is None:
   tr=next(t for t in rig.animation_data.nla_tracks if t.name==clip);action=tr.strips[0].action
  assert action is not None,(aid,semantic,clip,[a.name for a in bpy.data.actions])
  rig.animation_data.action=action
  frame=int(round(action.frame_range[0]+(action.frame_range[1]-action.frame_range[0])*.50));sc.frame_set(frame);bpy.context.view_layer.update()
  # Camera scale and target from actual world AABB of original skinned model in pose.
  ev=o.evaluated_get(bpy.context.evaluated_depsgraph_get());me=ev.to_mesh();coords=[ev.matrix_world@v.co for v in me.vertices];ev.to_mesh_clear()
  lo=Vector(tuple(min(v[i] for v in coords) for i in range(3)));hi=Vector(tuple(max(v[i] for v in coords) for i in range(3)));target=(lo+hi)/2;S=max(hi-lo)
  world=bpy.data.worlds.new('Neutral');sc.world=world;world.use_nodes=True;world.node_tree.nodes['Background'].inputs[0].default_value=(.50,.55,.58,1);world.node_tree.nodes['Background'].inputs[1].default_value=.68
  for pos,e,size in [((1.8,-2.4,2.8),140,2),((-1.6,1.7,2.2),115,1.8)]:
   bpy.ops.object.light_add(type='AREA');l=bpy.context.object;l.location=target+Vector(pos)*S;l.data.energy=e*S*S;l.data.size=size*S;l.rotation_euler=(target-l.location).to_track_quat('-Z','Y').to_euler()
  bpy.ops.object.camera_add();cam=bpy.context.object;sc.camera=cam;cam.data.type='ORTHO';cam.data.ortho_scale=1.32*S
  cam.location=target+Vector((2.3,-3.15,1.5))*S;cam.rotation_euler=(target-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.clip_start=.001*S;cam.data.clip_end=20*S
  sc.render.engine='CYCLES';sc.cycles.samples=12;sc.cycles.use_denoising=False;sc.render.resolution_x=480;sc.render.resolution_y=420;sc.render.resolution_percentage=100;sc.render.film_transparent=True;sc.view_settings.view_transform='AgX'
  sc.render.filepath=str(out/f'{aid}_{stage}.png');bpy.ops.render.render(write_still=True);print('ACTUAL_MOTION_POSE_RENDER',aid,stage,clip,frame,flush=True)
  rows.append({'id':aid,'stage':stage,'semantic':semantic,'clip':clip,'frame':frame,'fraction':.5,'actual_source_file':name})
(B/'actual_pose_render_manifest.json').write_text(json.dumps(rows,indent=2))
