"""Purely decorative near flame flicker. No runtime light, terrain irradiation, or game logic."""
from pathlib import Path
import sys,math
src=Path(__file__).with_name('build_lighting.py').read_text().split('root=scene.collection;')[0]
exec(compile(src,'build_lighting.py','exec'),globals())
collection=bpy.data.collections.new('Optional replacement near flame flicker');scene.collection.children.link(collection)
scene.render.fps=24;scene.frame_start=1;scene.frame_end=37;rigs=[]
for i,p,title in [(0,(0,0,.10),'Hanging_Pottery_Flicker'),(3,(0,0,.88),'Temple_Urn_Flicker'),(4,(0,0,.75),'Tripod_Lamp_Flicker')]:
 n=DATA[i][0];aid=f'LGT-{n:06}';p=V(p);root=bpy.data.objects.new(aid+'_motion_root',None);collection.objects.link(root)
 b=create(i,'R0',False).obj(aid+'_base',collection,(0,0,0));b.parent=root
 lit=create(i,'R0',True);e=Mesh(0)
 for f,uv,k in zip(lit.f,lit.uv,lit.m):
  if k==1:
   start=len(e.v);e.v.extend(tuple(V(lit.v[j])-p) for j in f);e.f.append(tuple(range(start,start+len(f))));e.uv.append(uv);e.m.append(k)
 o=e.obj(aid+'_moving_flame',collection,p);o.parent=root;o.rotation_mode='XYZ'
 for frame,scale,tilt in [(1,(1,1,1),0),(7,(.93,.99,1.09),4),(13,(1.07,1.02,.94),-3),(19,(.99,.93,1.04),2),(25,(.96,1.06,.91),-4),(31,(1.04,.97,1.06),1),(37,(1,1,1),0)]:
  o.scale=scale;o.rotation_euler.y=math.radians(tilt);o.keyframe_insert(data_path='scale',frame=frame);o.keyframe_insert(data_path='rotation_euler',frame=frame)
 o.animation_data.action.name=title
 for fc in o.animation_data.action.fcurves:
  for kp in fc.keyframe_points:kp.interpolation='LINEAR'
 rigs.append((root,b,o))
scene.frame_set(1);bpy.ops.wm.save_as_mainfile(filepath=str(out/'Lighting_Classical_Motion_002.blend'),compress=True)
for ob in bpy.context.selected_objects:ob.select_set(False)
for rig in rigs:
 for ob in rig:ob.select_set(True)
bpy.context.view_layer.objects.active=rigs[0][0]
bpy.ops.export_scene.gltf(filepath=str(out/'Lighting_Classical_Motion_002.glb'),export_format='GLB',use_selection=True,export_normals=True,export_materials='EXPORT',export_animations=True,export_animation_mode='ACTIONS',export_lights=False)
print('LIGHTING_MOTION_EXPORTED')
