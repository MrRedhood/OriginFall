"""Calibrate real native action excursion after actual engine surface-strain
tests. Retain exact duration, phase, tracks, identity and skeleton hierarchy.
Do not remove actions or merely relabel a static pose."""
import bpy,sys,json
from pathlib import Path
args=sys.argv[sys.argv.index('--')+1:];rules=json.loads(args[0]);scene=bpy.context.scene
for action in bpy.data.actions:
 if action.name not in rules:continue
 f=float(rules[action.name])
 for fc in action.fcurves:
  if fc.data_path.endswith('.rotation_euler') or fc.data_path.endswith('.location'):
   for k in fc.keyframe_points:
    k.co.y*=f;k.handle_left.y*=f;k.handle_right.y*=f
   fc.update()
 print('NATIVE_EXCURSION_RECALIBRATED',action.name,f,flush=True)
bpy.ops.wm.save_as_mainfile(filepath=bpy.data.filepath,compress=True)
