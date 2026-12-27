import bpy,sys,json
from pathlib import Path
for p0 in sys.argv[sys.argv.index('--')+1:]:
 p=Path(p0);bpy.ops.wm.open_mainfile(filepath=str(p));d=json.loads(p.with_name('manifest.json').read_text());rig=next(o for o in bpy.data.objects if o.type=='ARMATURE');meshes=[o for o in bpy.data.objects if o.type=='MESH'];assert len(rig.data.bones)==d['bones'] and len(meshes)==3;assert set(a.name for a in bpy.data.actions)==set(d['clips'])
 for o in meshes:
  assert not o.data.validate(verbose=False,clean_customdata=False),(d['id'],o.name,'invalid source mesh')
  o.data.calc_loop_triangles();assert len(o.data.loop_triangles)==d['triangle_counts'][o.name.split('_')[-1]]
  for m in o.data.materials:
   assert m and m.node_tree
   for n in m.node_tree.nodes:
    if n.type=='TEX_IMAGE':assert n.image and n.image.packed_file,(d['id'],o.name,n.name)
 print('REOPEN_OK',d['id'],len(rig.data.bones),len(meshes),len(bpy.data.actions),flush=True)
