import bpy,json,sys,math
from pathlib import Path
from mathutils import Quaternion
for path in sys.argv[sys.argv.index('--')+1:]:
 p=Path(path);d=json.loads(p.with_name('manifest.json').read_text());m=json.loads(p.with_name('pose_checks.json').read_text());changes={a:min(1,max(.22,1.20/(v['max_edge_stretch']-1))) for a,v in m['clips'].items() if v['max_edge_stretch']>2.5}
 if not changes:continue
 bpy.ops.wm.open_mainfile(filepath=str(p));arm=next(o for o in bpy.data.objects if o.type=='ARMATURE')
 for a in bpy.data.actions:
  if a.name not in changes:continue
  f=changes[a.name];groups={}
  for cur in a.fcurves:
   if cur.data_path.endswith('.rotation_quaternion'):groups.setdefault(cur.data_path,{})[cur.array_index]=cur
   elif cur.data_path.endswith('.location') or cur.data_path.endswith('.scale'):
    anchor=1 if cur.data_path.endswith('.scale') else 0
    for k in cur.keyframe_points:k.co.y=anchor+(k.co.y-anchor)*f;k.handle_left.y=anchor+(k.handle_left.y-anchor)*f;k.handle_right.y=anchor+(k.handle_right.y-anchor)*f
  for path0,curves in groups.items():
   if set(curves)!=set(range(4)):continue
   # Sample quaternion as a unit, preserving rotation sign and action key times.
   frames=sorted({float(k.co.x) for c in curves.values() for k in c.keyframe_points})
   values={}
   for frame in frames:
    q=Quaternion([curves[j].evaluate(frame) for j in range(4)]);q.normalize()
    if q.w<0:q.negate()
    v=Quaternion().slerp(q,f);values[frame]=v
   for j,c in curves.items():
    for k in c.keyframe_points:
     v=values[float(k.co.x)][j];delta=v-k.co.y;k.co.y=v;k.handle_left.y+=delta;k.handle_right.y+=delta
    c.update()
 d['motion_amplitude_adaptations']=changes;d['pose_qa_before_adaptation']=m
 p.with_name('manifest.json').write_text(json.dumps(d,indent=2))
 arm.animation_data.action=None
 for b in arm.pose.bones:b.matrix_basis.identity()
 bpy.context.view_layer.update()
 bpy.ops.object.select_all(action='DESELECT')
 for o in bpy.data.objects:
  if o.type in ('ARMATURE','MESH'):o.hide_set(False);o.select_set(True)
 bpy.context.view_layer.objects.active=arm
 bpy.ops.wm.save_as_mainfile(filepath=str(p),compress=True)
 bpy.ops.export_scene.gltf(filepath=str(p.with_name(d['runtime_glb'])),export_format='GLB',use_selection=True,export_extras=True,export_animations=True,export_animation_mode='NLA_TRACKS',export_force_sampling=True)
 print('ADAPTED',d['id'],changes,flush=True)
