#!/usr/bin/env python3
"""Apply reviewed founder mesh updates only; no ID/age/species/behavior changes."""
from pathlib import Path
import sys,json,hashlib,struct
root=Path(sys.argv[1]);manifest=Path(sys.argv[2]) if len(sys.argv)>2 else root/'docs/assets/founder_refinement_manifest.json'
updates=json.loads(manifest.read_text())['records'];regpath=root/'docs/assets/citizen_hominins_registry.json';reg=json.loads(regpath.read_text());rows={r['id']:r for r in reg['records']}
founders={v['founder_name'].lower():v['appearance_id'] for v in reg['founder_appearance_bindings']}
assert {u['founder']:u['id'] for u in updates}==founders
for u in updates:
 r=rows[u['id']];assert r['runtime']==u['repository_path'] and r['sha256'] in (u['original_sha256'],u['sha256'])
 f=root/r['runtime'];raw=f.read_bytes();assert hashlib.sha256(raw).hexdigest()==u['sha256']
 source=root/u['source'];assert hashlib.sha256(source.read_bytes()).hexdigest()==u['source_sha256']
 n=struct.unpack_from('<I',raw,12)[0];d=json.loads(raw[20:20+n])
 for k in ('sha256','bytes','material_names','material_count','r0_position_sha256','source','source_sha256','refined_head_atlas'):r[k]=u[k]
 r['triangles']=[u['triangles']['R0'],u['triangles']['R1']]
 r['vertex_records_by_lod']=[u['vertex_records_by_lod']['R0'],u['vertex_records_by_lod']['R1']]
 r['normal_maps_embedded_bytes']=[d['bufferViews'][x['bufferView']]['byteLength'] for x in d['images']]
 r['normal_maps_resolution']=128
 r['refined_head_atlas_resolution']=512
 r['base_source']='assets/blender/citizens/SPC-000001.blend'
 r['material_semantics']['face_hair_atlas']=[r['id']+'_refined_face_hair_atlas']
 r['close_revision']='original individually sculpted continuous neck/head and head-specific PBR atlas; original R1 and native clip arrays unchanged'
regpath.write_text(json.dumps(reg,indent=2)+'\n')
print('FOUNDER_REGISTRY_UPDATE_OK',len(updates))
