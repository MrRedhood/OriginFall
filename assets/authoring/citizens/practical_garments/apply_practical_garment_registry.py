#!/usr/bin/env python3
"""Exact additive update to the three existing non-founder registry rows.
This does not introduce new actor/appearance identities or profession assignment.
"""
from pathlib import Path
import sys,json,hashlib,struct
root=Path(sys.argv[1]);manifest=Path(sys.argv[2]) if len(sys.argv)>2 else root/'docs/assets/practical_garment_manifest.json'
m=json.loads(manifest.read_text())
assert m['baseline_commit']=='f49028e3a350750c6c8eaf2e11d22bc92e618d4f'
allowed={'CIT-SPC-000001-adult-male-02','CIT-SPC-000001-elder-male-01','CIT-SPC-000001-elder-female-01'}
assert {r['id'] for r in m['records']}==allowed
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
for path in {u['registry_path'] for u in m['records']}:
 p=root/path;reg=json.loads(p.read_text());rows={r['id']:r for r in reg['records']}
 for u in m['records']:
  if u['registry_path']!=path:continue
  r=rows[u['id']]
  assert u['id'] not in {x['appearance_id'] for x in reg.get('founder_appearance_bindings',[])}
  assert r['runtime']==u['repository_path'] and r['sha256'] in (u['baseline_sha256'],u['sha256'])
  assert sha(root/u['baseline_source'])==u['baseline_source_sha256'] and sha(root/u['source'])==u['source_sha256']
  assert sha(root/u['repository_path'])==u['sha256']
  for k in ('sha256','bytes','triangles','vertex_records_by_lod','material_names','material_count','r0_position_sha256','source','source_sha256','practical_garment_maps','practical_garment_materials'):r[k]=u[k]
  r['practical_garment_map_resolution']=256;r['practical_garment_style']=u['visual_style'];r['practical_garment_baseline_commit']=m['baseline_commit'];r['practical_garment_baseline_sha256']=u['baseline_sha256'];r['practical_garment_baseline_source']=u['baseline_source'];r['practical_garment_baseline_source_sha256']=u['baseline_source_sha256']
  r['material_semantics']['cloth']=list(dict.fromkeys(r['material_semantics']['cloth']+u['practical_garment_materials']))
  assert len(r['material_semantics']['cloth'])<=8
  raw=(root/u['repository_path']).read_bytes();j=struct.unpack_from('<I',raw,12)[0];d=json.loads(raw[20:20+j]);r['normal_maps_embedded_bytes']=[d['bufferViews'][im['bufferView']]['byteLength'] for im in d['images']]
 p.write_text(json.dumps(reg,indent=2)+'\n')
print('PRACTICAL_GARMENT_REGISTRY_UPDATE_OK',len(m['records']))
