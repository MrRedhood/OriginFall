"""Optional exterior-only visual animation companion. Static primaries unchanged.
No physical control, pumping, water, laundry or gameplay simulation."""
from pathlib import Path
import sys,math
src=Path(__file__).with_name('build_household.py').read_text().split('root=scene.collection;')[0]
exec(compile(src,'build_household.py','exec'),globals())
collection=bpy.data.collections.new('Household optional moving exterior variants');scene.collection.children.link(collection)
scene.render.fps=24;scene.frame_start=1;scene.frame_end=49
rigs=[]
for i in (5,8):
 n=DATA[i][0];aid=f'HUT-{n:06}'
 root=bpy.data.objects.new(aid+'_motion_root',None);collection.objects.link(root)
 b=create(i,'R0','clean',omit_moving=True).obj(aid+'_animated_base',collection,(0,0,0));b.parent=root
 W,H=DATA[i][3:5];m=Mesh(10843+i*111)
 if i==5:
  X=W*.77;Y=W*.65;z=.16;p=V((-X*.29,-Y*.25,z+.22));m.tube([(0,0,0),(X*.24,0,.12),(X*.39,0,.12)],[.018,.018,.027],5,6);axis=1;angles=[-18,18,-18,18,-18];title='Pump_Handle_Visual_Cycle';frames=[1,13,25,37,49]
 else:
  X=W*.75;h=H*.47;z=h+.12;p=V((X*.39,0,z+.12));m.tube([(0,0,0),(X*.12,0,0),(X*.12,.12,.09),(X*.19,.12,.09)],[.020,.020,.016,.028],14,6);axis=0;angles=[0,90,180,270,360];title='Laundry_Crank_Visual_Cycle';frames=[1,13,25,37,49]
 o=m.obj(aid+'_moving_handle',collection,p);o.parent=root;o.rotation_mode='XYZ'
 for frame,angle in zip(frames,angles):
  o.rotation_euler[axis]=math.radians(angle);o.keyframe_insert(data_path='rotation_euler',frame=frame,index=axis)
 o.animation_data.action.name=title
 for fc in o.animation_data.action.fcurves:
  for kp in fc.keyframe_points:kp.interpolation='LINEAR'
 rigs.append((root,b,o))
scene.frame_set(1)
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Household_Exterior_Motion_001.blend'),compress=True)
for ob in bpy.context.selected_objects:ob.select_set(False)
for rig in rigs:
 for ob in rig:ob.select_set(True)
bpy.context.view_layer.objects.active=rigs[0][0]
bpy.ops.export_scene.gltf(filepath=str(out/'Household_Exterior_Motion_001.glb'),export_format='GLB',use_selection=True,export_apply=False,export_texcoords=True,export_normals=True,export_materials='EXPORT',export_animations=True,export_animation_mode='ACTIONS',export_yup=True,export_cameras=False)
# Simple source animation review frames, actual Godot track playback independently verified.
world=scene.world;world.use_nodes=True;world.node_tree.nodes['Background'].inputs[0].default_value=(.54,.65,.76,1);world.node_tree.nodes['Background'].inputs[1].default_value=.9
def aim(o,p):o.rotation_euler=(V(p)-o.location).to_track_quat('-Z','Y').to_euler()
bpy.ops.object.light_add(type='SUN');sun=bpy.context.object;sun.data.energy=2.4;sun.rotation_euler=(.45,-.5,-.65)
bpy.ops.object.camera_add();cam=bpy.context.object;scene.camera=cam;cam.data.type='ORTHO';scene.render.engine='CYCLES';scene.cycles.samples=12;scene.cycles.use_denoising=False;scene.render.resolution_x=360;scene.render.resolution_y=360;scene.render.resolution_percentage=100;scene.render.image_settings.file_format='PNG';scene.render.film_transparent=True;scene.view_settings.view_transform='AgX'
for root,base,moving in rigs:
 for q in rigs:
  q[1].hide_render=True;q[2].hide_render=True
 base.hide_render=False;moving.hide_render=False
 if root.name.startswith('HUT-000023'):pt=V((0,-.12,.44));span=.92
 else:pt=V((.05,.03,.63));span=.88
 cam.location=pt+V((span*.60,-span,span*.56));aim(cam,pt);cam.data.ortho_scale=span*1.25
 for frame in (1,13,25,37):
  scene.frame_set(frame);scene.render.filepath=str(out/f'{root.name}_{frame:02}.png');bpy.ops.render.render(write_still=True)
print('HOUSEHOLD_MOTION_EXPORTED')
