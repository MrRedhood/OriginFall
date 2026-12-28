import bpy, json, pathlib, math
root=pathlib.Path(__file__).resolve().parents[3];m=json.loads((root/'docs/assets/profession_equipment_manifest.json').read_text())
bpy.ops.wm.open_mainfile(filepath=str(root/'assets/blender/machinery/Profession_Equipment.blend'))
checks=0
def ck(x,k):
 global checks
 assert x,k;checks+=1
meshes=[o for o in bpy.data.objects if o.type=='MESH'];ck(len(meshes)==70,'source meshes')
for r in m['records']:
 for tier in ('R0','R1'):
  n=r['lod_nodes'][tier][0];o=bpy.data.objects[n];d=o.data;d.calc_loop_triangles()
  ck(len(d.loop_triangles)==r['triangles'][tier],n);ck(o.parent is None and all(abs(x)<1e-5 for x in o.rotation_euler),n)
  ck(abs(min(v.co.z for v in d.vertices))<.0002,n);ck(all(math.isfinite(v) for p in d.vertices for v in p.co),n)
  ck(sorted({m.name for m in d.materials})==r['materials'][tier],n)
  ck(all(m.use_nodes and m.node_tree.nodes.get('Principled BSDF') is not None for m in d.materials),n)
  ck(o['asset_id']==r['id'] and o['visual_only'],n)
print('BLENDER_PROP_PASS',checks,'checks on reopened source')
