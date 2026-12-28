#!/usr/bin/env python3
"""Independent exact GLB, texture, icon and role audit (stdlib + NumPy/Pillow)."""
import hashlib,io,json,struct
from pathlib import Path
from PIL import Image
import numpy as np
from botanical_seed_specs import OUT,QA,SPECS
m=json.loads((OUT/'docs/assets/botanical_seed_stocks_manifest.json').read_text());checks=0;signatures=set();icons=set();map_hashes=set();records=[]
def ck(x,msg):
 global checks
 assert x,msg;checks+=1
def sha(path):return hashlib.sha256(path.read_bytes()).hexdigest()
def read(p):
 raw=p.read_bytes();magic,ver,n=struct.unpack_from('<4sII',raw)
 ck(magic==b'glTF' and ver==2 and n==len(raw),'valid GLB')
 j,ty=struct.unpack_from('<I4s',raw,12);ck(ty==b'JSON','actual GLB JSON')
 g=json.loads(raw[20:20+j]);n,ty=struct.unpack_from('<I4s',raw,20+j);ck(ty==b'BIN\x00','actual GLB binary')
 return g,raw[28+j:28+j+n]
def array(g,b,i):
 a=g['accessors'][i];v=g['bufferViews'][a['bufferView']];count={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[a['type']]
 dtype={5121:'u1',5123:'<u2',5125:'<u4',5126:'<f4'}[a['componentType']];size=np.dtype(dtype).itemsize
 off=a.get('byteOffset',0)+v.get('byteOffset',0);stride=v.get('byteStride',size*count)
 return np.ndarray((a['count'],count),dtype=dtype,buffer=b,offset=off,strides=(stride,size))
ck({r['id'] for r in m['records']}==set(SPECS),'two reserved distinct primary IDs')
for r in m['records']:
 aid=r['id'];s=SPECS[aid];p=OUT/r['pack'];src=OUT/r['source'];icon=OUT/r['icon_pack']['repository_path']
 ck(r['resource_id']==s['resource_id'] and r['source_plant_id']==s['plant_id'],aid+' exact canonical source')
 ck(sha(p)==r['pack_sha256'] and sha(src)==r['source_sha256'] and sha(icon)==r['icon_pack']['sha256'],aid+' exact source/runtime/icon receipts')
 ck(p.stat().st_size==r['pack_bytes'] and p.stat().st_size<=1500000,aid+' compact individual stock pack')
 im=Image.open(icon).convert('RGBA');ck(im.size==(128,128) and im.getchannel('A').getbbox() is not None,aid+' actual exact 128 icon')
 ck(sha(icon) not in icons,aid+' distinct icon');icons.add(sha(icon))
 g,b=read(p);ck(len(g['meshes'])==len(g['nodes'])==3 and len(g['scenes'])==1,aid+' exactly 3 independent nodes')
 ck(set(g['scenes'][0]['nodes'])==set(range(3)) and not g.get('skins') and not g.get('animations'),aid+' independent rigid stock visuals')
 ck(len(g['images'])==len(g['textures'])==3 and len(g['materials'])==1,aid+' compact shared atlas')
 ck(all('uri' not in v for v in g['buffers']) and all('uri' not in x for x in g['images']),aid+' self-contained assets')
 mat=g['materials'][0];ck('baseColorTexture' in mat['pbrMetallicRoughness'] and 'metallicRoughnessTexture' in mat['pbrMetallicRoughness'] and 'normalTexture' in mat,aid+' actual native PBR binding')
 for tx in r['texture_maps']:
  t=next(x for x in g['images'] if x['name']==tx['name']);v=g['bufferViews'][t['bufferView']];raw=b[v.get('byteOffset',0):v.get('byteOffset',0)+v['byteLength']]
  ck(Image.open(io.BytesIO(raw)).size==(512,512) and hashlib.sha256(raw).hexdigest()==tx['sha256'],aid+' exact original embedded texture')
  ck(tx['sha256'] not in map_hashes,aid+' distinct original map payload');map_hashes.add(tx['sha256'])
  if tx['kind']=='roughness':
   im=Image.open(io.BytesIO(raw)).convert('RGB')
   ck(hashlib.sha256(im.getchannel('G').tobytes()).hexdigest()==tx['exact_green_sha256'] and im.getchannel('B').getextrema()==(255,255) and mat['pbrMetallicRoughness']['metallicFactor']==0,aid+' exact authored roughness channel and nonmetallic material')
  else:ck(tx['sha256']==tx['source_sha256'],aid+' byte-exact authored albedo/normal')
 counts=[];dims=[];vcounts=[]
 for j,tier in enumerate(('R0','R1','R2')):
  row=r['lods'][tier];node=next(x for x in g['nodes'] if x['name']==row['mesh'])
  ck(not node.get('children') and 'skin' not in node and node.get('translation',[0,0,0])==[0,0,0] and node.get('rotation',[0,0,0,1])==[0,0,0,1] and node.get('scale',[1,1,1])==[1,1,1],aid+' independent identity transform')
  q=g['meshes'][node['mesh']]['primitives'];ck(len(q)==1 and q[0]['material']==0,aid+' one draw material')
  attrs=q[0]['attributes'];P=array(g,b,attrs['POSITION']);uv=array(g,b,attrs['TEXCOORD_0']);norm=array(g,b,attrs['NORMAL']);ix=array(g,b,q[0]['indices'])
  ck(np.all(np.isfinite(P)) and np.all(np.isfinite(norm)) and len(P)==len(uv)==len(norm),aid+' actual valid geometry and complete UV')
  ck(np.all(ix>=0) and np.all(ix<len(P)) and ix.size%3==0 and ix.size//3==row['triangles'],aid+' exact actual triangle budget')
  ck(ix.size//3<=[1500,450,160][j],aid+' mobile tier triangle ceiling')
  ck(np.all(uv>=-.00001) and np.all(uv<=1.00001),aid+' compact UV atlas')
  ck(abs(P[:,1].min())<.00001,aid+' independently placeable glTF ground pivot')
  ext=np.ptp(P,axis=0)[[0,2,1]];expected=np.array(row['dimensions_m'])
  ck(np.max(np.abs(ext-expected))<.00001,aid+' exact actual size')
  sig=hashlib.sha256(P.tobytes()+ix.tobytes()).hexdigest();ck(sig not in signatures,aid+' unique real mesh');signatures.add(sig)
  dims.append(ext);counts.append(ix.size//3);vcounts.append(len(P))
 ck(counts[0]>counts[1]>counts[2]>0,aid+' actual descending LOD geometry')
 ck(all(np.max(np.abs(d-dims[0])/dims[0])<.10 for d in dims[1:]),aid+' consistent LOD footprint and stock height')
 ck(r['icon']['rect']==[0,0,128,128] and r['icon']['asset_id']==aid,aid+' exact icon binding')
 records.append({'id':aid,'triangles':counts,'gltf_vertex_records':vcounts,'bytes':p.stat().st_size,'source_bytes':src.stat().st_size,'icon_bytes':icon.stat().st_size})
 print('BOTANICAL_SEED_BINARY',aid,'triangles',counts,'GLB vertex records',vcounts,flush=True)
(QA/'binary_verified.json').write_text(json.dumps({'checks':checks,'records':records},indent=2)+'\n')
print('BOTANICAL_SEED_BINARY_QA',checks,'checks')
