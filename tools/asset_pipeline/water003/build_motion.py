"""Decorative water-fixture art motion only, no hydraulic/mechanical simulation."""
from pathlib import Path
import sys,math
from mathutils import Quaternion
src=Path(__file__).with_name('build_water.py').read_text().split('root=scene.collection;')[0]
exec(compile(src,'build_water.py','exec'),globals())
collection=bpy.data.collections.new('Optional exterior visual motions');scene.collection.children.link(collection);scene.render.fps=24;scene.frame_start=1;scene.frame_end=49;rigs=[]
for i,p,title in [(0,(.13,0,.93),'Paddle_Wheel_Decorative_Rotation'),(2,(-.90,0,.24),'Inclined_Ribbon_Decorative_Spin'),(3,(-.90,-.14,0),'Lock_Gate_Visual_Swing'),(4,(0,-.06,.66),'Sluice_Panel_Visual_Lift')]:
 aid=f'WTR-{DATA[i][0]:06}';p=V(p);root=bpy.data.objects.new(aid+'_motion_root',None);collection.objects.link(root)
 b=create(i,'R0','clean',omit_moving=True).obj(aid+'_base',collection,(0,0,0));b.parent=root
 m=create(i,'R0','clean',moving_only=True);m.v=[tuple(V(x)-p) for x in m.v];o=m.obj(aid+'_moving_visual',collection,p);o.parent=root
 if i==2:o.rotation_mode='QUATERNION'
 else:o.rotation_mode='XYZ'
 for frame,val in ([(1,0),(13,90),(25,180),(37,270),(49,360)] if i in (0,2) else [(1,0),(13,-18 if i==3 else .12),(25,-24 if i==3 else .18),(37,-18 if i==3 else .12),(49,0)]):
  if i==0:o.rotation_euler.y=math.radians(val);o.keyframe_insert(data_path='rotation_euler',frame=frame,index=1)
  elif i==2:
   axis=(V((.90,0,1.45))-p).normalized();o.rotation_quaternion=Quaternion(axis,math.radians(val));o.keyframe_insert(data_path='rotation_quaternion',frame=frame)
  elif i==3:o.rotation_euler.z=math.radians(val);o.keyframe_insert(data_path='rotation_euler',frame=frame,index=2)
  else:o.location.z=p.z+val;o.keyframe_insert(data_path='location',frame=frame,index=2)
 o.animation_data.action.name=title
 for fc in o.animation_data.action.fcurves:
  for kp in fc.keyframe_points:kp.interpolation='LINEAR'
 rigs.append((root,b,o))
scene.frame_set(1);bpy.ops.wm.save_as_mainfile(filepath=str(out/'Water_Irrigation_Motion_003.blend'),compress=True)
for ob in bpy.context.selected_objects:ob.select_set(False)
for rig in rigs:
 for ob in rig:ob.select_set(True)
bpy.context.view_layer.objects.active=rigs[0][0];bpy.ops.export_scene.gltf(filepath=str(out/'Water_Irrigation_Motion_003.glb'),export_format='GLB',use_selection=True,export_normals=True,export_animations=True,export_animation_mode='ACTIONS',export_lights=False)
