"""Optional purely visual leaf open/close of fictional bridge art; no mechanism or engineering."""
from pathlib import Path
import sys,math
src=Path(__file__).with_name('build_infrastructure.py').read_text().split('root=scene.collection;')[0]
exec(compile(src,'build_infrastructure.py','exec'),globals())
collection=bpy.data.collections.new('Decorative exterior leaf pose replacement');scene.collection.children.link(collection)
scene.render.fps=24;scene.frame_start=1;scene.frame_end=49
aid='INF-000033';i=8;root=bpy.data.objects.new(aid+'_motion_root',None);collection.objects.link(root)
base=create(i,'R0','clean',omit_moving=True).obj(aid+'_base',collection,(0,0,0));base.parent=root
leaves=[]
for sy,label in ((-1,'south_visual'),(1,'north_visual')):
 p=V((0,sy*1.81,.56));m=create(i,'R0','clean',moving_only=True,moving_side=sy);m.v=[tuple(V(x)-p) for x in m.v]
 o=m.obj(aid+'_'+label,collection,p);o.parent=root;o.rotation_mode='XYZ'
 for frame,val in [(1,0),(13,-sy*.82),(37,-sy*.82),(49,0)]:
  o.rotation_euler.x=val;o.keyframe_insert(data_path='rotation_euler',frame=frame,index=0)
 action=o.animation_data.action;action.name=aid+'_'+label+'_decorative'
 for fc in action.fcurves:
  for kp in fc.keyframe_points:kp.interpolation='LINEAR'
 track=o.animation_data.nla_tracks.new();track.name='Bascule_Exterior_Visual_Open_Close';track.strips.new(label,1,action);o.animation_data.action=None
 leaves.append(o)
scene.frame_set(1);bpy.ops.wm.save_as_mainfile(filepath=str(out/'Infrastructure_Bridge_Motion_002.blend'),compress=True)
for ob in bpy.context.selected_objects:ob.select_set(False)
for ob in [root,base,*leaves]:ob.select_set(True)
bpy.context.view_layer.objects.active=root
bpy.ops.export_scene.gltf(filepath=str(out/'Infrastructure_Bridge_Motion_002.glb'),export_format='GLB',use_selection=True,export_normals=True,export_animations=True,export_animation_mode='NLA_TRACKS',export_lights=False)
