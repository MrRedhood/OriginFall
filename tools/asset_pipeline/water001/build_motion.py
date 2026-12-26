"""Exterior decorative wheel/rotor animation, not hydraulic mechanisms."""
from pathlib import Path
import sys,math
src=Path(__file__).with_name('build_water.py').read_text().split('root=scene.collection;')[0]
exec(compile(src,'build_water.py','exec'),globals())
collection=bpy.data.collections.new('Optional visual rotary fixtures');scene.collection.children.link(collection);scene.render.fps=24;scene.frame_start=1;scene.frame_end=49;rigs=[]
for i,p,title in [(0,(.37,-.15,.96),'Animal_Lift_Decorative_Wheel'),(1,(0,-.23,2.41),'Wind_Pump_Decorative_Rotor')]:
 aid=f'WTR-{DATA[i][0]:06}';p=V(p);root=bpy.data.objects.new(aid+'_motion_root',None);collection.objects.link(root)
 b=create(i,'R0','clean',omit_moving=True).obj(aid+'_base',collection,(0,0,0));b.parent=root
 m=create(i,'R0','clean',moving_only=True);m.v=[tuple(V(x)-p) for x in m.v];o=m.obj(aid+'_moving_rotor',collection,p);o.parent=root;o.rotation_mode='XYZ'
 if i==0:
  import bmesh;bm=bmesh.new();bm.from_mesh(o.data);bmesh.ops.triangulate(bm,faces=list(bm.faces));bm.to_mesh(o.data);bm.free();o.data.update()
 # Explicit decoration only; no calculation of output, energy, or operational speed.
 for frame,theta in [(1,0),(13,90),(25,180),(37,270),(49,360)]:
  o.rotation_euler.y=math.radians(theta);o.keyframe_insert(data_path='rotation_euler',frame=frame,index=1)
 o.animation_data.action.name=title
 for fc in o.animation_data.action.fcurves:
  for kp in fc.keyframe_points:kp.interpolation='LINEAR'
 rigs.append((root,b,o))
scene.frame_set(1);bpy.ops.wm.save_as_mainfile(filepath=str(out/'Water_Rotary_Motion_001.blend'),compress=True)
for ob in bpy.context.selected_objects:ob.select_set(False)
for rig in rigs:
 for ob in rig:ob.select_set(True)
bpy.context.view_layer.objects.active=rigs[0][0]
bpy.ops.export_scene.gltf(filepath=str(out/'Water_Rotary_Motion_001.glb'),export_format='GLB',use_selection=True,export_normals=True,export_animations=True,export_animation_mode='ACTIONS',export_lights=False)
