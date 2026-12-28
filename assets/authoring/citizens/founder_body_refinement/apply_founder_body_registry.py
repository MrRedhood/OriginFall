#!/usr/bin/env python3
"""Update exactly the five existing founder visual records, preserving face-pass receipt."""
from pathlib import Path
import sys,json,hashlib,struct
root=Path(sys.argv[1]);p=Path(sys.argv[2]) if len(sys.argv)>2 else root/'docs/assets/founder_body_refinement_manifest.json'
m=json.loads(p.read_text());facepath=root/'docs/assets/founder_refinement_manifest.json'
assert hashlib.sha256(facepath.read_bytes()).hexdigest()==m['baseline_face_manifest_sha256']
face={r['id']:r for r in json.loads(facepath.read_text())['records']}
regpath=root/'docs/assets/citizen_hominins_registry.json';reg=json.loads(regpath.read_text());rows={r['id']:r for r in reg['records']}
assert {u['id'] for u in m['records']}==set(face)=={r['appearance_id'] for r in reg['founder_appearance_bindings']}
for u in m['records']:
 r=rows[u['id']];prior=face[u['id']]
 assert r['runtime']==u['repository_path'] and r['sha256'] in (u['baseline_face_sha256'],u['sha256']) and u['baseline_face_sha256']==prior['sha256']
 assert u['baseline_face_source']==prior['source'] and hashlib.sha256((root/prior['source']).read_bytes()).hexdigest()==prior['source_sha256']
 raw=(root/r['runtime']).read_bytes();assert hashlib.sha256(raw).hexdigest()==u['sha256'];assert hashlib.sha256((root/u['source']).read_bytes()).hexdigest()==u['source_sha256']
 n=struct.unpack_from('<I',raw,12)[0];d=json.loads(raw[20:20+n])
 for k in ('sha256','bytes','material_names','material_count','r0_position_sha256','source','source_sha256','body_cloth_maps','body_cloth_materials'):r[k]=u[k]
 r['triangles']=[u['triangles']['R0'],u['triangles']['R1']];r['vertex_records_by_lod']=[u['vertex_records_by_lod']['R0'],u['vertex_records_by_lod']['R1']]
 r['normal_maps_embedded_bytes']=[d['bufferViews'][im['bufferView']]['byteLength'] for im in d['images']]
 r['body_cloth_map_resolution']=256;r['face_pass_runtime_sha256']=prior['sha256'];r['face_pass_source']=prior['source'];r['face_pass_source_sha256']=prior['source_sha256'];r['body_baseline_face_commit']=m['baseline_face_commit']
 assert r['refined_head_atlas']==prior['refined_head_atlas'] and r['refined_head_atlas_resolution']==512
 r['material_semantics']['cloth']=list(dict.fromkeys(r['material_semantics']['cloth']+u['body_cloth_materials']))
 assert len(r['material_semantics']['cloth'])<=8
 r['body_close_revision']='Original fitted adult body silhouette, textile drape and connected sleeve fairing; exact published face atlas, face primitive, R1 and native animation arrays retained.'
regpath.write_text(json.dumps(reg,indent=2)+'\n')
print('FOUNDER_BODY_REGISTRY_UPDATE_OK',len(m['records']))
