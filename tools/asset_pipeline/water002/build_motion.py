"""Decorative exterior trailer wheel and water-surface visual motion. No hydraulics."""
from pathlib import Path
import sys,math
src=Path(__file__).with_name('build_water.py').read_text().split('root=scene.collection;')[0]
exec(compile(src,'build_water.py','exec'),globals())
collection=bpy.data.collections.new('Optional exterior water visuals');scene.collection.children.link(collection);scene.render.fps=24;scene.frame_start=1;scene.frame_end=49;rigs=[]
for i,p,title in [(1,(.44,0,.34),'Tanker_Wheel_Decorative_Spin'),(8,(0,0,2.12),'Aqueduct_Surface_Visual'),(9,(0,0,1.25),'Flume_Surface_Visual')]:
 aid=f'WTR-{DATA[i][0]:06}';p=V(p);root=bpy.data.objects.new(aid+'_motion_root',None);collection.objects.link(root)
 b=create(i,'R0','clean',omit_moving=True).obj(aid+'_base',collection,(0,0,0));b.parent=root
 m=create(i,'R0','clean',moving_only=True);m.v=[tuple(V(x)-p) for x in m.v];o=m.obj(aid+'_moving_visual',collection,p);o.parent=root;o.rotation_mode='XYZ'
 for frame,val in ([(1,0),(13,90),(25,180),(37,270),(49,360)] if i==1 else [(1,0),(13,.025),(25,.04),(37,.025),(49,0)]):
  if i==1:o.rotation_euler.y=math.radians(val);o.keyframe_insert(data_path='rotation_euler',frame=frame,index=1)
  else:o.location.z=p.z+val;o.keyframe_insert(data_path='location',frame=frame,index=2)
 o.animation_data.action.name=title
 for fc in o.animation_data.action.fcurves:
  for kp in fc.keyframe_points:kp.interpolation='LINEAR'
 rigs.append((root,b,o))
scene.frame_set(1);bpy.ops.wm.save_as_mainfile(filepath=str(out/'Water_Reservoirs_Motion_002.blend'),compress=True)
for ob in bpy.context.selected_objects:ob.select_set(False)
for rig in rigs:
 for ob in rig:ob.select_set(True)
bpy.context.view_layer.objects.active=rigs[0][0];bpy.ops.export_scene.gltf(filepath=str(out/'Water_Reservoirs_Motion_002.glb'),export_format='GLB',use_selection=True,export_normals=True,export_animations=True,export_animation_mode='ACTIONS',export_lights=False)
