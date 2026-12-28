"""Actual Blender source reopening for the two exact stock models."""
import bpy,sys,json,math,hashlib
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parent));from botanical_seed_specs import OUT,SPECS
m=json.loads((OUT/'docs/assets/botanical_seed_stocks_manifest.json').read_text());checks=0
def ck(x,msg):
 global checks
 assert x,msg;checks+=1
ck({r['id'] for r in m['records']}==set(SPECS),'exact two source identities')
for r in m['records']:
 p=OUT/r['source'];ck(hashlib.sha256(p.read_bytes()).hexdigest()==r['source_sha256'],r['id']+' exact source SHA')
 bpy.ops.wm.open_mainfile(filepath=str(p));bpy.context.view_layer.update()
 objects=list(bpy.context.scene.objects)
 ck(len(objects)==3 and all(o.type=='MESH' for o in objects),r['id']+' only three independent editable mesh tiers')
 ck(set(o.name for o in objects)=={v['mesh'] for v in r['lods'].values()},r['id']+' exact role names')
 mats=set()
 for tier,v in r['lods'].items():
  o=bpy.data.objects[v['mesh']];me=o.data;me.calc_loop_triangles()
  ck(o['asset_id']==r['id'] and o['resource_id']==r['resource_id'] and o['source_plant_id']==r['source_plant_id'] and o['visual_only'],r['id']+' exact source identity fields')
  ck(len(me.loop_triangles)==v['triangles'] and len(me.vertices)==v['vertices'],r['id']+' actual authored source topology')
  ck(all(math.isfinite(n) for p in me.vertices for n in p.co),r['id']+' finite source points')
  ck(abs(min(p.co.z for p in me.vertices))<.00001,r['id']+' actual local ground pivot')
  ck(all(abs(float(a)-float(b))<.00001 for a,b in zip(o.dimensions,v['dimensions_m'])),r['id']+' exact authored dimensions')
  ck(len(me.materials)==1 and me.materials[0].use_nodes,r['id']+' one atlas material');mats.add(me.materials[0].name)
  ck(me.uv_layers.active is not None and len(me.uv_layers.active.data)==len(me.loops),r['id']+' complete source UVs')
  ck(all(math.isfinite(x) and -.0001<=x<=1.0001 for u in me.uv_layers.active.data for x in u.uv),r['id']+' bounded source coordinates')
  ck(o.hide_render==(tier!='R0'),r['id']+' source only R0 visible by default')
 ck(len(mats)==1,r['id']+' shared source atlas across LODs')
 mat=objects[0].data.materials[0];expected={x['kind']:x for x in r['texture_maps']}
 imgs=[n.image for n in mat.node_tree.nodes if n.type=='TEX_IMAGE']
 ck(len(imgs)==3 and len({im.name for im in imgs})==3,r['id']+' three original packed maps')
 for im in imgs:
  k=im.name.rsplit('_',1)[-1]
  ck(k in expected and im.packed_file and tuple(im.size)==(512,512),r['id']+' actual packed compact map')
  ck(hashlib.sha256(im.packed_file.data).hexdigest()==expected[k]['source_sha256'],r['id']+' exact authored packed source map bytes')
 ck(len([im for im in bpy.data.images if im.packed_file])==3,r['id']+' no unrelated packed image payloads')
 print('BOTANICAL_SEED_SOURCE',r['id'],'three exact editable meshes, shared packed PBR',flush=True)
print('BOTANICAL_SEED_SOURCE_QA',checks,'checks')
