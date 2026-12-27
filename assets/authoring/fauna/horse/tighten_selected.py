import bpy,sys
from pathlib import Path
out=Path(sys.argv[sys.argv.index('--')+1]);id=sys.argv[sys.argv.index('--')+2];title=sys.argv[sys.argv.index('--')+3]
for tier,target in [('HQ',7900),('R0',1480),('R1',480)]:
 o=bpy.data.objects[id+'_'+tier];o.hide_set(False);o.hide_render=False;o.data.calc_loop_triangles();old=len(o.data.loop_triangles)
 if old>target:
  bpy.context.view_layer.objects.active=o;o.select_set(True)
  mod=o.modifiers.new('Measured Android budget correction','DECIMATE');mod.ratio=target/old*.995;bpy.ops.object.modifier_apply(modifier=mod.name)
 o.data.calc_loop_triangles();print(tier,old,len(o.data.loop_triangles));o.hide_set(True);o.hide_render=True
bpy.ops.wm.save_as_mainfile(filepath=str(out/(title+'_working.blend')),compress=True)
