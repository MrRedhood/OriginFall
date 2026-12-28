"""Run in standard Python from repo checkout to verify GLB topology metadata and semantic records.
Optional registry paths permit one species or elder-only isolated payload."""
from pathlib import Path
import json,struct,hashlib,sys,math
root=Path(__file__).resolve().parents[3];regs=sys.argv[1:] or ['docs/assets/citizen_hominins_registry.json','docs/assets/citizen_human_elders_registry.json']
all_records=[];all_hashes=set();total=0
for regrel in regs:
 rp=root/regrel;d=json.loads(rp.read_text());checks=0;hashes=set()
 def ck(x):
  global checks
  assert x
  checks+=1
 for r in d['records']:
  b=(root/r['runtime']).read_bytes();ck(hashlib.sha256(b).hexdigest()==r['sha256']);ln,typ=struct.unpack_from('<II',b,12);g=json.loads(b[20:20+ln]);data=b[28+ln:]
  ck(typ==0x4e4f534a);ck(len(g['skins'])==1 and len(g['skins'][0]['joints'])==18);ck({a['name'] for a in g['animations']}==set(r['clips']))
  ck(not any('uri' in v for v in g['buffers']))
  ck(set(r['material_names'])=={m['name'] for m in g['materials']})
  refined=r.get('refined_head_atlas',[]);body=r.get('body_cloth_maps',[]);practical=r.get('practical_garment_maps',[])
  ck(len(g['images'])==3+(3 if refined else 0)+(2 if body else 0)+(2 if practical else 0) and all(im.get('mimeType')=='image/png' and 'bufferView' in im for im in g['images']))
  if refined:
   ck(len(refined)==3 and r.get('refined_head_atlas_resolution')==512 and r['species_id']=='SPC-000001' and r['stage']=='adult' and r['id'] in {x['appearance_id'] for x in d.get('founder_appearance_bindings',[])})
  if body:
   ck(bool(refined) and len(body)==2 and r.get('body_cloth_map_resolution')==256 and len(r.get('body_cloth_materials',[]))==3 and r['id'] in {x['appearance_id'] for x in d.get('founder_appearance_bindings',[])})
  if practical:
   ck(not refined and not body and len(practical)==2 and r.get('practical_garment_map_resolution')==256 and len(r.get('practical_garment_materials',[]))==3 and r['id'] in {'CIT-SPC-000001-adult-male-02','CIT-SPC-000001-elder-male-01','CIT-SPC-000001-elder-female-01'})
  ck(sum('normalTexture' in m for m in g['materials'])==7+(1 if refined else 0)+(3 if body else 0)+(3 if practical else 0))
  sizes=[]
  for j,im in enumerate(g['images']):
   view=g['bufferViews'][im['bufferView']];start=view.get('byteOffset',0);png=data[start:start+view['byteLength']]
   ck(png.startswith(b'\x89PNG\r\n\x1a\n'));size=struct.unpack_from('>II',png,16)
   ck(size==((256,256) if (body and j>=6) or (practical and j>=3) else (512,512) if refined and j>=3 else (128,128)));sizes.append(view['byteLength'])
   if refined and 3<=j<6:
    m=refined[j-3];ck(m['name']==im['name'] and m['bytes']==len(png) and m['sha256']==hashlib.sha256(png).hexdigest() and m['resolution']==list(size))
   elif body and j>=6:
    m=body[j-6];ck(m['name']==im['name'] and m['bytes']==len(png) and m['sha256']==hashlib.sha256(png).hexdigest() and m['resolution']==list(size))
   elif practical and j>=3:
    m=practical[j-3];ck(m['name']==im['name'] and m['bytes']==len(png) and m['sha256']==hashlib.sha256(png).hexdigest() and m['resolution']==list(size))
  def accessor_rows(index):
   a=g['accessors'][index];v=g['bufferViews'][a['bufferView']]
   comps={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[a['type']]
   fmt={5121:'B',5123:'H',5125:'I',5126:'f'}[a['componentType']]
   f=struct.Struct('<'+fmt*comps);stride=v.get('byteStride',f.size);start=v.get('byteOffset',0)+a.get('byteOffset',0)
   vals=[f.unpack_from(data,start+i*stride) for i in range(a['count'])]
   if a.get('normalized'):
    mx={5121:255,5123:65535,5125:4294967295}[a['componentType']]
    vals=[tuple(x/mx for x in row) for row in vals]
   return vals
  h=hashlib.sha256();verts=[]
  for lod,name in enumerate(r['lod_nodes']):
   model=next(n for n in g['nodes'] if n['name']==name);prims=g['meshes'][model['mesh']]['primitives']
   tris=sum(g['accessors'][q['indices']]['count']//3 for q in prims)
   ck(tris==r['triangles'][lod]);ck(tris<= (10000 if lod==0 else 500))
   verts.append(sum(g['accessors'][q['attributes']['POSITION']]['count'] for q in prims))
   for q in prims:
    ck({'POSITION','NORMAL','TEXCOORD_0','JOINTS_0','WEIGHTS_0'}<=set(q['attributes']))
    pos=accessor_rows(q['attributes']['POSITION']);joints=accessor_rows(q['attributes']['JOINTS_0']);weights=accessor_rows(q['attributes']['WEIGHTS_0']);ix=accessor_rows(q['indices'])
    ck(all(math.isfinite(x) for row in pos for x in row))
    ck(len(pos)==len(joints)==len(weights))
    ck(all(all(0<=j<18 for j in row) for row in joints))
    ck(all(all(math.isfinite(x) and x>=0 for x in row) and abs(sum(row)-1)<.003 for row in weights))
    ck(all(0<=row[0]<len(pos) for row in ix))
    if lod==0:
     a=g['accessors'][q['attributes']['POSITION']];view=g['bufferViews'][a['bufferView']];start=view.get('byteOffset',0)+a.get('byteOffset',0);h.update(data[start:start+a['count']*12])
  geom=h.hexdigest();ck(geom not in all_hashes);all_hashes.add(geom);hashes.add(geom)
  r['r0_position_sha256']=geom;r['lod_visibility_rule']='Use only selected render LOD mesh; both share a single skeleton. R1 hidden by runtime adapter when R0 selected.'
  r['close_only_r0']=True;r['vertex_records_by_lod']=verts;r['normal_maps_embedded_bytes']=sizes;r['normal_maps_resolution']=128
  all_records.append(r)
 if any(r['stage']=='adult' and r['species_id']=='SPC-000001' for r in d['records']):
  d['founder_appearance_bindings']=[{'founder_name':name,'initial_age':age,'species_id':'SPC-000001','appearance_id':f'CIT-SPC-000001-adult-{sex}-{var:02d}'} for name,age,sex,var in [('Om',18,'male',1),('Mira',28,'female',1),('Ananya',23,'female',2),('Kavya',25,'female',3),('Ishita',30,'female',4)]]
 d.setdefault('qa',{}).update({'gltf_static_assertions':checks,'unique_r0_position_payloads':len(hashes),'physical_android_performance_verified':False})
 rp.write_text(json.dumps(d,indent=2)+'\n');total+=checks
 print(regrel,len(d['records']),checks)
print('STATIC_REALISM_QA',len(all_records),total,'passed')
print('R0',min(r['triangles'][0] for r in all_records),max(r['triangles'][0] for r in all_records),'R1',min(r['triangles'][1] for r in all_records),max(r['triangles'][1] for r in all_records))
print('GLB size bytes',sum(r['bytes'] for r in all_records),min(r['bytes'] for r in all_records),max(r['bytes'] for r in all_records))
