from pathlib import Path
import bpy,json
P=Path(__file__).resolve().parent;summary={}
for d in sorted(P.glob('pack_*')):
 rows=json.loads((d/'rows.json').read_text());b=next(d.glob('*.blend'));g=next(d.glob('*.glb'))
 bpy.ops.wm.open_mainfile(filepath=str(b))
 meshes=[o for o in bpy.data.objects if o.type=='MESH'];assert len(meshes)==len(rows)*4
 corrected=[]
 for o in meshes:
  if o.data.validate(verbose=False,clean_customdata=False):corrected.append(o.name);o.data.update()
  assert o.data.color_attributes.get('FoodTint') is not None
  assert not o.data.validate(verbose=False,clean_customdata=False),o.name
  o.hide_set(o['lod']!='R0');o.select_set(False)
 if corrected:
  bpy.ops.wm.save_as_mainfile(filepath=str(b),compress=True)
 for o in bpy.data.objects:o.select_set(False)
 for o in meshes:
  if o['lod']!='MASTER':o.hide_set(False);o.select_set(True)
 bpy.ops.export_scene.gltf(filepath=str(g),export_format='GLB',use_selection=True,export_extras=True,export_vertex_color='ACTIVE')
 summary[d.name]={'source_mesh_count':len(meshes),'cleaned_invalid_source_meshes':corrected}
(P/'blender_reopen.json').write_text(json.dumps(summary,indent=2))
print('Reopen validated',sum(x['source_mesh_count'] for x in summary.values()))
