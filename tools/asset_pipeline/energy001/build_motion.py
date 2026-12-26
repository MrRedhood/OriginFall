"""Inert exterior decorative rotations. No energy behavior or functional mechanisms."""
from pathlib import Path
import sys,math
src=Path(__file__).with_name('build_energy.py').read_text().split('root=scene.collection;')[0]
exec(compile(src,'build_energy.py','exec'),globals())
collection=bpy.data.collections.new('Optional exterior decorative rotor art');scene.collection.children.link(collection);scene.render.fps=24;scene.frame_start=1;scene.frame_end=49;rigs=[]
for i,p,title in [(1,(0,0,.99),'Treadwheel_Visual_Rotation'),(2,(0,-.17,3.48),'Wind_Rotor_Visual_Rotation'),(4,(0,-.14,.78),'Tidal_Rotor_Visual_Rotation')]:
 aid=f'ENG-{DATA[i][0]:06}';p=V(p);root=bpy.data.objects.new(aid+'_motion_root',None);collection.objects.link(root)
 b=create(i,'R0','clean',omit_moving=True).obj(aid+'_base',collection,(0,0,0));b.parent=root
 m=create(i,'R0','clean',moving_only=True);m.v=[tuple(V(x)-p) for x in m.v];o=m.obj(aid+'_moving_visual',collection,p);o.parent=root;o.rotation_mode='XYZ'
 for frame,val in [(1,0),(13,90),(25,180),(37,270),(49,360)]:
  o.rotation_euler.y=math.radians(val);o.keyframe_insert(data_path='rotation_euler',frame=frame,index=1)
 o.animation_data.action.name=title
 for fc in o.animation_data.action.fcurves:
  for kp in fc.keyframe_points:kp.interpolation='LINEAR'
 rigs.append((root,b,o))
scene.frame_set(1);bpy.ops.wm.save_as_mainfile(filepath=str(out/'Energy_Exterior_Motion_001.blend'),compress=True)
for ob in bpy.context.selected_objects:ob.select_set(False)
for rig in rigs:
 for ob in rig:ob.select_set(True)
bpy.context.view_layer.objects.active=rigs[0][0];bpy.ops.export_scene.gltf(filepath=str(out/'Energy_Exterior_Motion_001.glb'),export_format='GLB',use_selection=True,export_normals=True,export_animations=True,export_animation_mode='ACTIONS',export_lights=False)
