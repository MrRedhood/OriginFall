import bpy,sys
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parent))
from repair_domestic import render
p=Path(sys.argv[-1]);bpy.ops.wm.open_mainfile(filepath=str(p));ms=[o for o in bpy.data.objects if o.type=='MESH'];r0=next(o for o in ms if o.name.endswith('_R0'));hq=next(o for o in ms if o.name.endswith('_HQ'))
for o in ms:
 for mat in o.data.materials:
  bs=next(n for n in mat.node_tree.nodes if n.type=='BSDF_PRINCIPLED');n=next((n for n in mat.node_tree.nodes if n.type=='NORMAL_MAP'),None)
  if n:
   n.inputs['Strength'].default_value=.24
   if not bs.inputs['Normal'].is_linked:mat.node_tree.links.new(n.outputs['Normal'],bs.inputs['Normal'])
render(hq,ms,p.with_name('after_HQ.png'));render(r0,ms,p.with_name('after_R0.png'));render(r0,ms,p.with_name('front_R0.png'),(1,-1.8,.40))
for o in ms:o.hide_set(o!=r0);o.hide_render=o!=r0
bpy.ops.file.pack_all();bpy.ops.wm.save_as_mainfile(filepath=str(p),compress=True)
