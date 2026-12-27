import bpy,sys,json
from pathlib import Path
from mathutils import Vector
out=Path(sys.argv[sys.argv.index('--')+1]);id=sys.argv[sys.argv.index('--')+2];out.mkdir(parents=True,exist_ok=True)
scene=bpy.context.scene;rig=bpy.data.objects[id+'_RIG']
for o in bpy.data.objects:
 if o.type in ('LIGHT','CAMERA'):bpy.data.objects.remove(o,do_unlink=True)
for tr in rig.animation_data.nla_tracks:tr.mute=True
rig.animation_data.action=None
for b in rig.pose.bones:b.location=(0,0,0);b.rotation_euler=(0,0,0);b.rotation_quaternion=(1,0,0,0)
scene.frame_set(1);bpy.context.view_layer.update()
scene.render.engine='CYCLES';scene.cycles.samples=15;scene.cycles.use_denoising=False;scene.render.resolution_x=580;scene.render.resolution_y=580;scene.render.resolution_percentage=100;scene.render.film_transparent=True;scene.render.image_settings.file_format='PNG';scene.view_settings.view_transform='AgX'
scene.world.use_nodes=True;scene.world.node_tree.nodes['Background'].inputs[0].default_value=(.62,.68,.76,1);scene.world.node_tree.nodes['Background'].inputs[1].default_value=.58
bpy.ops.object.light_add(type='AREA');key=bpy.context.object;bpy.ops.object.light_add(type='AREA');rim=bpy.context.object;bpy.ops.object.camera_add();cam=bpy.context.object;scene.camera=cam;cam.data.type='ORTHO'
def render(tier,label,icon=False):
 for t in ('MASTER','HQ','R0','R1'):
  ob=bpy.data.objects[id+'_'+t];ob.hide_render=(t!=tier);ob.hide_set(t!=tier)
 ob=bpy.data.objects[id+'_'+tier];bpy.context.view_layer.update();ev=ob.evaluated_get(bpy.context.evaluated_depsgraph_get());me=ev.to_mesh();vs=[ev.matrix_world@v.co for v in me.vertices];ev.to_mesh_clear()
 mn=Vector(tuple(min(p[i] for p in vs) for i in range(3)));mx=Vector(tuple(max(p[i] for p in vs) for i in range(3)));c=(mn+mx)*.5;size=max(mx-mn)
 cam.location=c+Vector((1.75,-2.4,1.60))*size;cam.rotation_euler=(c-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.ortho_scale=1.18*size
 for la,dd,en,sz in [(key,Vector((1.8,-1.5,2.4)),145,1.5),(rim,Vector((-1.5,1.5,1.6)),105,1.3)]:
  la.location=c+dd*size;la.rotation_euler=(c-la.location).to_track_quat('-Z','Y').to_euler();la.data.energy=en*size*size;la.data.size=sz*size
 scene.render.resolution_x=160 if icon else 580;scene.render.resolution_y=scene.render.resolution_x;scene.render.filepath=str(out/(label+'.png'));bpy.ops.render.render(write_still=True)
 return {'minimum':list(mn),'maximum':list(mx)}
rows={}
for t in ('MASTER','HQ','R0','R1'):rows[t]=render(t,t)
rows['icon']=render('R1','map',True)
for clip in ('walk','alert','drink'):
 ac=bpy.data.actions.get(clip)
 if ac:
  rig.animation_data.action=ac;f=int(sum(ac.frame_range)*.5);scene.frame_set(f);rows[clip]=render('R0',clip)
rig.animation_data.action=None
(out/'pose_bounds.json').write_text(json.dumps(rows,indent=2))
print('VISUAL_RENDER_COMPLETE',id)
