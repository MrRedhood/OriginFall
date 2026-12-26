"""Decorative wheel/roller rotation clips for civilian exterior assets only."""
from pathlib import Path
import sys,math,bmesh
src=Path(__file__).with_name('build_vehicles.py').read_text().split('root=scene.collection;')[0]
exec(compile(src,'build_vehicles.py','exec'),globals())
collection=bpy.data.collections.new('Decorative wheel visual replacements');scene.collection.children.link(collection)
scene.render.fps=24;scene.frame_start=1;scene.frame_end=49
allobs=[]
for i,parts in sorted(MOVERS.items()):
 aid=f'VEH-{DATA[i][0]:06}';root=bpy.data.objects.new(aid+'_motion_root',None);collection.objects.link(root)
 base=create(i,'R0','clean',omit_moving=True).obj(aid+'_base',collection,(0,0,0));base.parent=root;obs=[root,base]
 title=aid+'_Visual_Roll'
 for j,(c,R,th,typ) in enumerate(parts):
  p=V(c);m=create(i,'R0','clean',moving_only=True,moving_index=j);m.v=[tuple(V(x)-p) for x in m.v]
  o=m.obj(aid+f'_wheel_visual_{j+1}',collection,p);o.parent=root;o.rotation_mode='XYZ';obs.append(o)
  for frame,val in [(1,0),(13,90),(25,180),(37,270),(49,360)]:
   o.rotation_euler.y=math.radians(val);o.keyframe_insert(data_path='rotation_euler',frame=frame,index=1)
  action=o.animation_data.action;action.name=aid+f'_roll_{j+1}'
  for fc in action.fcurves:
   for kp in fc.keyframe_points:kp.interpolation='LINEAR'
  track=o.animation_data.nla_tracks.new();track.name=title;track.strips.new(action.name,1,action);o.animation_data.action=None
 for ob in obs:
  if ob.type=='MESH':
   bm=bmesh.new();bm.from_mesh(ob.data);bmesh.ops.triangulate(bm,faces=list(bm.faces));bm.to_mesh(ob.data);bm.free();ob.data.update()
 allobs.extend(obs)
for i in range(0,10):
 aid=f'VEH-{DATA[i][0]:06}';root=bpy.data.objects.new(aid+'_motion_root',None);collection.objects.link(root)
 o=create(i,'R0','clean').obj(aid+'_base',collection,(0,0,0));o.parent=root
 bm=bmesh.new();bm.from_mesh(o.data);bmesh.ops.triangulate(bm,faces=list(bm.faces));bm.to_mesh(o.data);bm.free();o.data.update()
 root.rotation_mode='XYZ'
 for frame,v in ((1,0),(13,3.0),(25,0),(37,-3.0),(49,0)):
  root.rotation_euler.x=math.radians(v);root.keyframe_insert(data_path='rotation_euler',frame=frame,index=0)
  root.location.z=math.sin((frame-1)/48*math.tau)*.035;root.keyframe_insert(data_path='location',frame=frame,index=2)
 action=root.animation_data.action;action.name=aid+'_rock_pose'
 track=root.animation_data.nla_tracks.new();track.name=aid+'_Visual_Rock';track.strips.new(action.name,1,action);root.animation_data.action=None
 allobs.extend([root,o])
scene.frame_set(1);bpy.ops.wm.save_as_mainfile(filepath=str(out/'Vehicles_Civilian_Watercraft_Motion_004.blend'),compress=True)
for ob in bpy.context.selected_objects:ob.select_set(False)
for ob in allobs:ob.select_set(True)
bpy.context.view_layer.objects.active=allobs[0]
bpy.ops.export_scene.gltf(filepath=str(out/'Vehicles_Civilian_Watercraft_Motion_004.glb'),export_format='GLB',use_selection=True,export_normals=True,export_animations=True,export_animation_mode='NLA_TRACKS',export_lights=False)
