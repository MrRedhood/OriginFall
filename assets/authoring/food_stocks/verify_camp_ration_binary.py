#!/usr/bin/env python3
"""Exact primary root/texture/LOD/ground/identity and icon validations."""
import json,pathlib,struct,hashlib,io,math
import numpy as np
from PIL import Image
root=pathlib.Path(__file__).resolve().parents[3];m=json.loads((root/'docs/assets/camp_fruit_nut_ration_manifest.json').read_text());checks=0
def ck(v,k):
 global checks
 assert v,k;checks+=1
def sha(f):return hashlib.sha256(f.read_bytes()).hexdigest()
b=(root/m['pack']).read_bytes();magic,ver,total=struct.unpack_from('<4sII',b);ck(magic==b'glTF' and ver==2 and len(b)==total,'GLB header');l,typ=struct.unpack_from('<II',b,12);ck(typ==0x4e4f534a,'GLB JSON');d=json.loads(b[20:20+l]);k=20+l;n,typ=struct.unpack_from('<II',b,k);ck(typ==0x004e4942 and k+8+n==len(b),'GLB BIN');raw=b[k+8:]
def arr(i):
 a=d['accessors'][i];v=d['bufferViews'][a['bufferView']];w={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[a['type']];t={5126:'<f4',5123:'<u2',5125:'<u4',5121:'u1'}[a['componentType']];dt=np.dtype(t);return np.ndarray((a['count'],w),dtype=dt,buffer=raw,offset=v.get('byteOffset',0)+a.get('byteOffset',0),strides=(v.get('byteStride',dt.itemsize*w),dt.itemsize)).copy()
ck(sha(root/m['pack'])==m['pack_sha256'] and sha(root/m['source'])==m['source_sha256'],'artifact SHA')
ck(len(d['nodes'])==3 and len(d['meshes'])==3 and len(d['scenes'][0]['nodes'])==3,'three independent tiers')
ck(len(d['materials'])==1 and len(d['images'])==3 and len(d['textures'])==3,'single PBR atlas material')
ck(len(d.get('animations',[]))==0,'no fabricated behavior')
ck(d['samplers'][0]['minFilter']==9987,'trilinear mipmap sampler')
sig=set()
for tier,rec in m['lods'].items():
 j=next(i for i,x in enumerate(d['nodes']) if x.get('name')==rec['mesh']);node=d['nodes'][j];ck(j in d['scenes'][0]['nodes'] and not node.get('skin') and not node.get('children'),'independent root '+tier)
 ck(not any(k in node for k in ('translation','rotation','scale','matrix')),tier+' local identity')
 pr=d['meshes'][node['mesh']]['primitives'];ck(len(pr)==1,tier);q=pr[0]
 pos=arr(q['attributes']['POSITION']);nor=arr(q['attributes']['NORMAL']);uv=arr(q['attributes']['TEXCOORD_0']);idx=arr(q['indices'])
 ck(len(idx)%3==0 and idx.max()<len(pos) and len(idx)//3==rec['triangles']<=dict(R0=2800,R1=700,R2=200)[tier],tier+' triangle budget')
 ck(len(pos)==len(nor)==len(uv) and np.all(np.isfinite(pos)) and np.all(np.isfinite(nor)),tier+' finite mesh')
 ck(np.min(uv)>=0 and np.max(uv)<=1,tier+' atlas bounds')
 ck(abs(float(np.min(pos[:,1])))<1e-5,tier+' exact ground contact')
 dim=np.ptp(pos,axis=0)[[0,2,1]]
 ck(np.max(np.abs(dim-rec['dimensions_m']))<.002,tier+' dimensions')
 h=hashlib.sha256(pos.tobytes()+idx.tobytes()).digest();ck(h not in sig,tier+' distinct quality geometry');sig.add(h)
mat=d['materials'][0]
ck(mat['pbrMetallicRoughness']['metallicFactor']==0 and 'metallicRoughnessTexture' in mat['pbrMetallicRoughness'] and 'normalTexture' in mat,'real nonmetal PBR maps')
for img in d['images']:
 v=d['bufferViews'][img['bufferView']];p=v.get('byteOffset',0);im=Image.open(io.BytesIO(raw[p:p+v['byteLength']]));im.load();ck(im.size==(512,512),'bounded atlas 512²')
 tex=np.asarray(im.convert('RGB'),np.float32)/255
 ck(np.std(tex)>.02,'nonconstant original atlas texture')
 if 'normal' in img['name']:
  lengths=np.linalg.norm(tex*2-1,axis=2);ck(np.mean((lengths>.98)&(lengths<1.02))>.99,'normalized atlas relief')
 if 'roughness' in img['name']:ck(np.max(tex[:,:,2]*mat['pbrMetallicRoughness']['metallicFactor'])==0 and np.min(tex[:,:,1])>.40 and np.max(tex[:,:,1])<.98,'nonmetal roughness')
png=root/m['icon_pack']['repository_path'];ck(sha(png)==m['icon_pack']['sha256'],'exact icon SHA')
i=Image.open(png);ck(i.size==(128,128) and i.mode=='RGBA' and i.getbbox() is not None,'actual source icon');ck(m['icon']['rect']==[0,0,128,128],'canonical 128-pixel icon region')
bind=json.loads((root/'docs/assets/camp_fruit_nut_ration_icon_addition.json').read_text())
ck(bind['resources']=={'camp_fruit_nut_ration':m['icon']} and bind['assets']=={'PFS-000104':m['icon']},'one exact resource/asset identity no alias')
print('RATION_BINARY_PASS',checks,'checks')
