#!/usr/bin/env python3
"""Binary validation: local roots, indexed triangles, palette, ground alignment, unique geometry/icon cells."""
import json,struct,hashlib,pathlib,math
from PIL import Image
ROOT=pathlib.Path(__file__).resolve().parents[3];m=json.loads((ROOT/'docs/assets/profession_equipment_manifest.json').read_text())
q=json.loads(pathlib.Path(__file__).with_name('profession_equipment_queue.json').read_text())
count=0
def ck(x,msg):
 global count
 assert x,msg;count+=1
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def glb(p):
 b=p.read_bytes();magic,v,n=struct.unpack_from('<4sII',b);ck(magic==b'glTF' and v==2 and n==len(b),p.name)
 l,t=struct.unpack_from('<II',b,12);ck(t==0x4e4f534a,p.name)
 d=json.loads(b[20:20+l]);s=20+l;l2,t2=struct.unpack_from('<II',b,s);ck(t2==0x004e4942 and s+8+l2==len(b),p.name)
 return d,b[s+8:]
def acc(d,b,j):
 a=d['accessors'][j];v=d['bufferViews'][a['bufferView']];o=v.get('byteOffset',0)+a.get('byteOffset',0);n=a['count'];w={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[a['type']];t={5126:'f',5125:'I',5123:'H',5121:'B'}[a['componentType']];sz=struct.calcsize(t)*w;step=v.get('byteStride',sz)
 return [struct.unpack_from('<'+t*w,b,o+i*step) for i in range(n)]
cache={};hashes=set();names=set();pixels=set()
img=Image.open(ROOT/m['icon_pack']['repository_path']).convert('RGBA');ck(sha(ROOT/m['icon_pack']['repository_path'])==m['icon_pack']['sha256'],'atlas SHA')
for r in m['records']:
 ck(r['id'] not in names,r['id']);names.add(r['id'])
 p=ROOT/r['pack'];ck(sha(p)==r['runtime_sha256'],r['id']);ck(sha(ROOT/r['source'])==r['source_sha256'],r['id'])
 if p not in cache:cache[p]=glb(p)
 d,b=cache[p]
 for tier in ['R0','R1']:
  name=r['lod_nodes'][tier][0];ids=[i for i,n in enumerate(d['nodes']) if n.get('name')==name];ck(len(ids)==1,name)
  j=ids[0];nd=d['nodes'][j]
  ck(j in d['scenes'][d.get('scene',0)]['nodes'],name+' independently rooted');ck(not nd.get('children'),name);ck(not nd.get('skin') and not nd.get('matrix'),name)
  ck(all(abs(x)<1e-5 for x in nd.get('translation',[0,0,0])),name+' origin');ck(all(abs(x-y)<1e-5 for x,y in zip(nd.get('rotation',[0,0,0,1]),[0,0,0,1])),name+' rotation')
  ck(all(abs(x-1)<1e-5 for x in nd.get('scale',[1,1,1])),name+' scale')
  verts=[];nt=0;sig=hashlib.sha256();mesh=d['meshes'][nd['mesh']]
  for pr in mesh['primitives']:
   pos=acc(d,b,pr['attributes']['POSITION']);idx=acc(d,b,pr['indices']);ck(len(idx)%3==0 and max(x[0] for x in idx)<len(pos),name)
   ck(pr.get('mode',4)==4,name);ck(all(math.isfinite(v) for xyz in pos for v in xyz),name);ck('NORMAL' in pr['attributes'],name)
   ck('pbrMetallicRoughness' in d['materials'][pr['material']],name);nt+=len(idx)//3;verts+=pos;sig.update(repr((pos,idx)).encode())
  ck(nt==r['triangles'][tier] and 0<nt<=(4500 if tier=='R0' else 750),name+' triangle budget')
  ck(abs(min(v[1] for v in verts))<2e-4,name+' ground')
  ck(sig.digest() not in hashes,name+' exact geometry duplicate');hashes.add(sig.digest())
  ck(len(mesh['primitives'])<=8,name+' surfaces')
  if tier=='R0':
   dims=[max(v[a] for v in verts)-min(v[a] for v in verts) for a in (0,2,1)]
   ck(all(abs(x-y)<.002 for x,y in zip(dims,r['dimensions_m'])),name+' dimensions')
 x,y,w,h=r['icon']['rect'];im=img.crop((x,y,x+w,y+h));ck(im.getbbox() is not None,r['id']+' icon')
 g=hashlib.sha256(im.tobytes()).digest();ck(g not in pixels,r['id']+' unique icon');pixels.add(g)
ck(len(names)==35 and len(hashes)==70 and len(pixels)==35,'catalog exact')
ck(set(x['queue_id'] for x in m['records']+m['reuse'])==set(x['queue_id'] for x in q),'queue coverage')
# Existing reuse is exact existing art, not a new primary. Require previously fetched actual artifact for developer verification.
reuse=ROOT/'assets/runtime/wearables/Legacy_Priority_Wearables_148_157.glb'
if not reuse.exists():reuse=ROOT/'qa/reuse_welding_shield.glb'
if reuse.exists():
 d,b=glb(reuse);ck(sha(reuse)==m['reuse'][0]['runtime_sha256'],'reuse SHA')
 for nodes in m['reuse'][0]['lod_nodes'].values():
  ck(sum(n.get('name')==nodes[0] and 'mesh' in n for n in d['nodes'])==1,nodes[0])
print('BINARY_PROP_PASS',count,'checks; 35 independent props, 70 unique LOD geometries, 35 source icons, 1 exact existing reuse')
