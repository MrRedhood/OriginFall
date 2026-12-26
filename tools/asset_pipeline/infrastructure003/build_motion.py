"""Optional isolated decorative arm pose; no traffic control, timing or road safety logic."""
from pathlib import Path
import sys,math
src=Path(__file__).with_name('build_infrastructure.py').read_text().split('root=scene.collection;')[0]
exec(compile(src,'build_infrastructure.py','exec'),globals())
collection=bpy.data.collections.new('Decorative arm visual replacement');scene.collection.children.link(collection)
scene.render.fps=24;scene.frame_start=1;scene.frame_end=49
aid='INF-000045';i=2;root=bpy.data.objects.new(aid+'_motion_root',None);collection.objects.link(root)
base=create(i,'R0','clean',omit_moving=True).obj(aid+'_base',collection,(0,0,0));base.parent=root
p=V((-.98,0,.91));m=create(i,'R0','clean',moving_only=True);m.v=[tuple(V(x)-p) for x in m.v]
o=m.obj(aid+'_arm_visual',collection,p);o.parent=root;o.rotation_mode='XYZ'
for frame,val in [(1,0),(13,-1.05),(37,-1.05),(49,0)]:
 o.rotation_euler.y=val;o.keyframe_insert(data_path='rotation_euler',frame=frame,index=1)
import bmesh
for ob in (base,o):
 bm=bmesh.new();bm.from_mesh(ob.data);bmesh.ops.triangulate(bm,faces=list(bm.faces));bm.to_mesh(ob.data);bm.free();ob.data.update()
action=o.animation_data.action;action.name='Crossing_Arm_Visual_Rise_Return'
for fc in action.fcurves:
 for kp in fc.keyframe_points:kp.interpolation='LINEAR'
scene.frame_set(1);bpy.ops.wm.save_as_mainfile(filepath=str(out/'Infrastructure_Crossing_Motion_003.blend'),compress=True)
for ob in bpy.context.selected_objects:ob.select_set(False)
for ob in [root,base,o]:ob.select_set(True)
bpy.context.view_layer.objects.active=root
bpy.ops.export_scene.gltf(filepath=str(out/'Infrastructure_Crossing_Motion_003.glb'),export_format='GLB',use_selection=True,export_normals=True,export_animations=True,export_animation_mode='ACTIONS',export_lights=False)
