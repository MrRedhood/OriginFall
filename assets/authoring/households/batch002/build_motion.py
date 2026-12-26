"""Optional exterior art motion variants. No water, heat, service or resource simulation."""
from pathlib import Path
import sys,math
src=Path(__file__).with_name('build_household.py').read_text().split('root=scene.collection;')[0]
exec(compile(src,'build_household.py','exec'),globals())
collection=bpy.data.collections.new('Optional household water/utility moving exterior variants');scene.collection.children.link(collection)
scene.render.fps=24;scene.frame_start=1;scene.frame_end=49
rigs=[]
for i in (1,5,7):
 n=DATA[i][0];aid=f'HUT-{n:06}'
 root=bpy.data.objects.new(aid+'_motion_root',None);collection.objects.link(root)
 b=create(i,'R0','clean',omit_moving=True).obj(aid+'_animated_base',collection,(0,0,0));b.parent=root
 W,H=DATA[i][3:5];m=Mesh(398603+i*117)
 if i==1:
  R=W*.45;h=H*.83;p=V((0,-R*1.12,h*.20));m.tube([(0,0,0),(.08,0,.005)],[.017,.020],14,6)
  axis=1;angles=[0,38,38,0,0];title='Rain_Tap_Visual_Cycle';frames=[1,13,25,37,49];name='moving_handle'
 elif i==5:
  p=V((-.02,0,H*.77));m.tube([(0,0,0),(-W*.27,0,H*.10),(-W*.43,0,-H*.11)],[.020,.023,.030],14,6)
  axis=1;angles=[-16,16,-16,16,-16];title='Manual_Pump_Visual_Cycle';frames=[1,13,25,37,49];name='moving_handle'
 else:
  X=W*.52;Y=W*.50;z=.10;hh=H*.47;R=X*.33;p=V((-.22,-Y*.5-.059,z+hh*.53))
  for j in range(5):
   a=j*TAU/5;u=V((math.cos(a),0,math.sin(a)));v=V((-math.sin(a),0,math.cos(a)));m.face([u*R*.15-v*R*.06,u*R*.84-v*R*.14,u*R*.67+v*R*.16,u*R*.18+v*R*.07],12)
  axis=1;angles=[0,90,180,270,360];title='Heat_Pump_Rotor_Visual_Cycle';frames=[1,13,25,37,49];name='moving_rotor'
 o=m.obj(aid+'_'+name,collection,p);o.parent=root;o.rotation_mode='XYZ'
 for frame,angle in zip(frames,angles):
  o.rotation_euler[axis]=math.radians(angle);o.keyframe_insert(data_path='rotation_euler',frame=frame,index=axis)
 o.animation_data.action.name=title
 for fc in o.animation_data.action.fcurves:
  for kp in fc.keyframe_points:kp.interpolation='LINEAR'
 rigs.append((root,b,o))
scene.frame_set(1)
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Household_Water_Motion_002.blend'),compress=True)
for ob in bpy.context.selected_objects:ob.select_set(False)
for rig in rigs:
 for ob in rig:ob.select_set(True)
bpy.context.view_layer.objects.active=rigs[0][0]
bpy.ops.export_scene.gltf(filepath=str(out/'Household_Water_Motion_002.glb'),export_format='GLB',use_selection=True,export_apply=False,export_texcoords=True,export_normals=True,export_materials='EXPORT',export_animations=True,export_animation_mode='ACTIONS',export_yup=True,export_cameras=False)
world=scene.world;world.use_nodes=True;world.node_tree.nodes['Background'].inputs[0].default_value=(.54,.65,.76,1);world.node_tree.nodes['Background'].inputs[1].default_value=.9
def aim(o,p):o.rotation_euler=(V(p)-o.location).to_track_quat('-Z','Y').to_euler()
bpy.ops.object.light_add(type='SUN');sun=bpy.context.object;sun.data.energy=2.4;sun.rotation_euler=(.45,-.5,-.65)
bpy.ops.object.camera_add();cam=bpy.context.object;scene.camera=cam;cam.data.type='ORTHO';scene.render.engine='CYCLES';scene.cycles.samples=12;scene.cycles.use_denoising=False;scene.render.resolution_x=340;scene.render.resolution_y=340;scene.render.resolution_percentage=100;scene.render.image_settings.file_format='PNG';scene.render.film_transparent=True;scene.view_settings.view_transform='AgX'
for root,base,moving in rigs:
 for q in rigs:q[1].hide_render=True;q[2].hide_render=True
 base.hide_render=False;moving.hide_render=False
 if root.name.startswith('HUT-000039'):pt=V((0,-.35,.20));span=.48
 elif root.name.startswith('HUT-000060'):pt=V((-.03,0,.77));span=.63
 else:pt=V((-.22,-.38,.52));span=.67
 cam.location=pt+V((span*.37,-span,span*.35));aim(cam,pt);cam.data.ortho_scale=span*1.28
 for frame in (1,13,25,37):
  scene.frame_set(frame);scene.render.filepath=str(out/f'{root.name}_{frame:02}.png');bpy.ops.render.render(write_still=True)
print('HOUSEHOLD_MOTION_EXPORTED')
