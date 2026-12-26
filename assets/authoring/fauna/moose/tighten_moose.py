"""Reduce only actual final near and HQ geometry to Android-safe budgets, preserving source and IDs."""
import bpy,sys
from pathlib import Path
out=Path(sys.argv[sys.argv.index('--')+1]);out.mkdir(parents=True,exist_ok=True)
# Keep the mature bull antler spread within approximately 2.2m while keeping seated pedicles fixed.
for lod in ('MASTER','HQ','R0','R1'):
 o=bpy.data.objects['FAU-000027_'+lod]
 region=o.vertex_groups.get('_region_horn')
 assert region is not None
 for v in o.data.vertices:
  if not any(g.group==region.index and g.weight>.5 for g in v.groups):continue
  x=v.co.x
  if abs(x)>.15:
   v.co.x=(1 if x>0 else -1)*(.15+(abs(x)-.15)*.68)
 o.data.update()
for lod,target in [('HQ',7350),('R0',1370),('R1',340)]:
 o=bpy.data.objects['FAU-000027_'+lod];o.hide_set(False);o.hide_render=False
 o.data.calc_loop_triangles();old=len(o.data.loop_triangles)
 if old>target:
  bpy.ops.object.select_all(action='DESELECT');o.select_set(True);bpy.context.view_layer.objects.active=o
  mod=o.modifiers.new('Measured mobile budget correction','DECIMATE');mod.ratio=target/old*.995;bpy.ops.object.modifier_apply(modifier=mod.name)
 o.data.calc_loop_triangles();o.data.validate(verbose=False,clean_customdata=False);print(lod,old,len(o.data.loop_triangles),flush=True)
 o.hide_set(True);o.hide_render=True
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Moose_working.blend'),compress=True)
