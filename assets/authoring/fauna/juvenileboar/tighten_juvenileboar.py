"""Reduce only actual final near and HQ geometry to Android-safe budgets, preserving source and IDs."""
import bpy,sys
from pathlib import Path
out=Path(sys.argv[sys.argv.index('--')+1]);out.mkdir(parents=True,exist_ok=True)
for lod,target in [('HQ',7350),('R0',1370),('R1',340)]:
 o=bpy.data.objects['PAN-000054_'+lod];o.hide_set(False);o.hide_render=False
 o.data.calc_loop_triangles();old=len(o.data.loop_triangles)
 if old>target:
  bpy.ops.object.select_all(action='DESELECT');o.select_set(True);bpy.context.view_layer.objects.active=o
  mod=o.modifiers.new('Measured mobile budget correction','DECIMATE');mod.ratio=target/old*.995;bpy.ops.object.modifier_apply(modifier=mod.name)
 o.data.calc_loop_triangles();o.data.validate(verbose=False,clean_customdata=False);print(lod,old,len(o.data.loop_triangles),flush=True)
 o.hide_set(True);o.hide_render=True
bpy.ops.wm.save_as_mainfile(filepath=str(out/'JuvenileBoar_working.blend'),compress=True)

