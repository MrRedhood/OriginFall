"""Decorative pivot of exterior searchlight shell, no navigational logic."""
from pathlib import Path
import sys,math
src=Path(__file__).with_name('build_lighting.py').read_text().split('root=scene.collection;')[0]
exec(compile(src,'build_lighting.py','exec'),globals())
collection=bpy.data.collections.new('Optional decorative beacon cap');scene.collection.children.link(collection);scene.render.fps=24;scene.frame_start=1;scene.frame_end=49
aid='LGT-000099';root=bpy.data.objects.new(aid+'_motion_root',None);collection.objects.link(root);p=V((0,0,.46))
b=create(4,'R0',True,color='amber',head_mode='base').obj(aid+'_base',collection,(0,0,0));b.parent=root
m=create(4,'R0',True,color='amber',head_mode='head');m.v=[tuple(V(x)-p) for x in m.v];o=m.obj(aid+'_moving_cap',collection,p);o.parent=root;o.rotation_mode='XYZ'
for frame,theta in [(1,0),(13,15),(25,0),(37,-10),(49,0)]:
 o.rotation_euler.x=math.radians(theta);o.keyframe_insert(data_path='rotation_euler',frame=frame,index=0)
o.animation_data.action.name='Rescue_Searchlight_Decorative_Tilt'
for fc in o.animation_data.action.fcurves:
 for kp in fc.keyframe_points:kp.interpolation='LINEAR'
scene.frame_set(1);bpy.ops.wm.save_as_mainfile(filepath=str(out/'Lighting_Future_Motion_006.blend'),compress=True)
for ob in bpy.context.selected_objects:ob.select_set(False)
for ob in (root,b,o):ob.select_set(True)
bpy.context.view_layer.objects.active=root;bpy.ops.export_scene.gltf(filepath=str(out/'Lighting_Future_Motion_006.glb'),export_format='GLB',use_selection=True,export_normals=True,export_animations=True,export_animation_mode='ACTIONS',export_lights=False)
