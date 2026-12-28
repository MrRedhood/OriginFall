#!/usr/bin/env python3
"""Verify actual GLB roots, budget and combined source-authored transform channels."""
import pathlib,struct,json,math,hashlib
root=pathlib.Path(__file__).resolve().parents[3];doc=json.loads((root/'docs/assets/magic_visuals_manifest.json').read_text());checks=0;signatures=set()
def ck(x,k):
 global checks
 assert x,k;checks+=1
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def glb(f):
 b=f.read_bytes();magic,v,n=struct.unpack_from('<4sII',b);ck(magic==b'glTF' and v==2 and n==len(b),f.name);l,t=struct.unpack_from('<II',b,12);ck(t==0x4e4f534a,f.name)
 d=json.loads(b[20:20+l]);k=20+l;ln,t2=struct.unpack_from('<II',b,k);ck(t2==0x004e4942 and ln+k+8==len(b),f.name);return d,b[k+8:]
def acc(d,b,j):
 a=d['accessors'][j];v=d['bufferViews'][a['bufferView']];o=v.get('byteOffset',0)+a.get('byteOffset',0);n=a['count'];w={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[a['type']];t={5126:'f',5125:'I',5123:'H',5121:'B'}[a['componentType']];sz=struct.calcsize(t)*w;step=v.get('byteStride',sz)
 return [struct.unpack_from('<'+t*w,b,o+i*step) for i in range(n)]
def mesh(d,b,n,em=False):
 total=0;pos_all=[];sig=hashlib.sha256()
 for pr in d['meshes'][n['mesh']]['primitives']:
  pos=acc(d,b,pr['attributes']['POSITION']);idx=acc(d,b,pr['indices'])
  ck(pr.get('mode',4)==4 and len(idx)%3==0 and max(x[0] for x in idx)<len(pos),n['name']);ck(all(math.isfinite(v) for xyz in pos for v in xyz),n['name'])
  ck('NORMAL' in pr['attributes'],n['name'])
  m=d['materials'][pr['material']];ck('pbrMetallicRoughness' in m,n['name'])
  if em:ck(any(x>0 for x in m.get('emissiveFactor',[])),n['name']+' emissive')
  sig.update(repr((pos,idx)).encode());pos_all+=pos;total+=len(idx)//3
 return total,pos_all,sig.digest()
for r in doc['records']:
 e=r['effect'];p=root/e['pack'];d,b=glb(p);ck(sha(p)==e['sha256'],e['id']);ck(sha(root/r['source'])==r['source_sha256'],r['queue_id'])
 roots=d['scenes'][d.get('scene',0)]['nodes'];ck(len(roots)==1,e['id']);rn=d['nodes'][roots[0]];ck(rn['name']==e['root'] and len(rn['children'])==len(e['mesh_nodes']),e['id']);ck(not rn.get('translation') or all(abs(x)<1e-6 for x in rn['translation']),e['id']+' origin')
 tris=0;sigs=[];nodenames=[]
 for c in rn['children']:
  n=d['nodes'][c];ck('mesh' in n and not n.get('skin'),n['name']);nodenames.append(n['name']);t,_,sig=mesh(d,b,n,True);tris+=t;sigs.append(sig)
 ck(set(nodenames)==set(e['mesh_nodes']),e['id']+' independent mesh tree');ck(tris==e['triangles'] and 0<tris<=450,e['id']+' budget');ck(len(d['materials'])<=4,e['id']+' palette')
 sig=hashlib.sha256(b''.join(sorted(sigs))).digest();ck(sig not in signatures,e['id']+' full spatial geometry distinct');signatures.add(sig)
 ck(len(d['animations'])==1,e['id']);a=d['animations'][0];ck(a['name']==e['clip'] and len(a['channels'])==e['channel_count'],e['id']+' clip')
 target=set();seen=set()
 for ch in a['channels']:
  s=a['samplers'][ch['sampler']];t=acc(d,b,s['input']);vals=acc(d,b,s['output'])
  ck(len(t)==len(vals)>1,e['id']+' actual animation samples');ck(abs(t[0][0])<.05 and abs(t[-1][0]-2)<.05,e['id']+' duration');ck(all(math.isfinite(x) for v in vals for x in v),e['id']+' finite')
  ck(any(any(abs(vv-ff)>1e-4 for vv,ff in zip(v,vals[0])) for v in vals[1:]),e['id']+' nonconstant channel')
  n=d['nodes'][ch['target']['node']]['name'];target.add(n);k=(n,ch['target']['path']);ck(k not in seen,e['id']+' no duplicate channel');seen.add(k)
 ck(target==set(e['animated_nodes']),e['id']+' complete transform coverage')
 if 'primary' in r:
  pp=r['primary'];d,b=glb(root/pp['pack']);ck(sha(root/pp['pack'])==pp['sha256'],pp['id'])
  ck(len(d['scenes'][0]['nodes'])==2 and not d.get('animations'),pp['id'])
  for tier in ('R0','R1'):
   n=next(n for n in d['nodes'] if n.get('name')==pp['lod_nodes'][tier][0]);num,pos,_=mesh(d,b,n)
   ck(num==pp['triangles'][tier] and num<=(700 if tier=='R0' else 220),n['name']);ck(abs(min(x[1] for x in pos)-.0025)<.003,n['name']+' near-ground')
 if 'verified_reuse' in r:
  rr=r['verified_reuse'];f=root/rr['pack']
  if not f.exists():f=root/'qa'/({'PRS-000104':'crystal','PMC-000116':'tools','APE-000026':'rack'}[rr['id']]+'.glb')
  d,b=glb(f);ck(sha(f)==rr['sha256'],rr['id'])
  for v in rr['lod_nodes'].values():ck(sum(n.get('name')==v[0] and 'mesh' in n for n in d['nodes'])==1,v[0])
ck(len(doc['records'])==10 and len(signatures)==10,'exact 10 named rows')
print('MAGIC_BINARY_PASS',checks)
