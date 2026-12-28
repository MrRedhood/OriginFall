import bpy,pathlib,json,hashlib
root=pathlib.Path(__file__).resolve().parents[3];m=json.loads((root/'docs/assets/camp_fruit_nut_ration_manifest.json').read_text())
bpy.ops.wm.open_mainfile(filepath=str(root/m['source']));checks=0
def ck(x,k):
 global checks
 assert x,k;checks+=1
for tier,r in m['lods'].items():
 o=bpy.data.objects[r['mesh']];d=o.data;d.calc_loop_triangles()
 ck(len(d.loop_triangles)==r['triangles'] and len(d.vertices)==r['vertices'],tier+' exact source geometry')
 ck(not d.validate(verbose=False,clean_customdata=False),tier+' valid source mesh')
 ck(abs(min(v.co.z for v in d.vertices))<1e-5,tier+' local ground')
 ck(o.parent is None and len(d.materials)==1 and d.uv_layers.active is not None,tier+' independent source UV/material')
 ck(o['resource_id']=='camp_fruit_nut_ration' and o['asset_id']=='PFS-000104',tier+' source identity')
 mat=d.materials[0];p=mat.node_tree.nodes['Principled BSDF'];ck(p.inputs['Metallic'].default_value==0 and p.inputs['Base Color'].is_linked and p.inputs['Normal'].is_linked and p.inputs['Roughness'].is_linked,tier+' physical material')
 for im in [n.image for n in mat.node_tree.nodes if n.type=='TEX_IMAGE']:
  ck(im.packed_file is not None and tuple(im.size)==(512,512),im.name+' packed compact atlas')
  f=root/'qa/atlas'/(im.name+'.png')
  ck(hashlib.sha256(im.packed_file.data).digest()==hashlib.sha256(f.read_bytes()).digest(),im.name+' exact source texture')
print('RATION_SOURCE_PASS',checks,'checks')
