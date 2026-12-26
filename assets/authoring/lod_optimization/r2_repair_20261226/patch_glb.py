"""Replace only chosen named mesh(s) in exact GLB. Preserve all unrelated bytes by overwriting the existing target buffer slots."""
import json,struct,sys,hashlib,copy
from pathlib import Path
import numpy as np
orig,candidate,out=map(Path,sys.argv[1:4])
def load(p):
 b=p.read_bytes();assert b[:4]==b'glTF' and struct.unpack('<I',b[4:8])[0]==2
 n=struct.unpack('<I',b[12:16])[0];j=json.loads(b[20:20+n]);k=20+n;sz=struct.unpack('<I',b[k:k+4])[0];buf=b[k+8:k+8+sz];return j,buf
def payload(j,b,i):
 a=j['accessors'][i];v=j['bufferViews'][a['bufferView']]
 assert not a.get('byteOffset',0) and not v.get('byteStride')
 return b[v.get('byteOffset',0):v.get('byteOffset',0)+v['byteLength']]
def primitives(j):
 return {n['name']:j['meshes'][n['mesh']]['primitives'][0] for n in j['nodes'] if 'mesh'in n}
def allstreams(pr):
 return dict(pr['attributes'],indices=pr['indices'])
j,b=load(orig);k,c=load(candidate);old=copy.deepcopy(j);raw=bytearray(b)
origp=primitives(j);candp=primitives(k);names=set(candp);assert names<=set(origp)
before={n:{a:hashlib.sha256(payload(j,b,i)).hexdigest() for a,i in allstreams(pr).items()} for n,pr in origp.items()}
for n in names:
 pr=origp[n];pnew=candp[n];assert set(allstreams(pr))==set(allstreams(pnew))
 for a,oi in allstreams(pr).items():
  ni=allstreams(pnew)[a];oa=j['accessors'][oi];na=k['accessors'][ni];ov=j['bufferViews'][oa['bufferView']];nv=k['bufferViews'][na['bufferView']]
  assert sum(x.get('bufferView')==oa['bufferView'] for x in j['accessors'])==1
  assert sum(i==oi for q in origp.values() for i in allstreams(q).values())==1
  dat=payload(k,c,ni);assert len(dat)<=ov['byteLength'],(n,a,len(dat),ov['byteLength'])
  off=ov.get('byteOffset',0);slot=ov['byteLength'];raw[off:off+slot]=dat+b'\0'*(slot-len(dat))
  oldview=oa['bufferView'];j['accessors'][oi]=dict(na,bufferView=oldview);ov['byteLength']=len(dat)
 assert pr['material']==0
after={n:{a:hashlib.sha256(payload(j,raw,i)).hexdigest() for a,i in allstreams(pr).items()} for n,pr in origp.items()}
assert set(before)==set(after)
assert all(before[n]==after[n] for n in set(before)-names)
assert all(before[n]!=after[n] for n in names)
assert all(old[k]==j[k] for k in old if k not in ('accessors','bufferViews'))
# Atlas image stream bytes identical.
for im in old['images']:
 v=old['bufferViews'][im['bufferView']];off=v.get('byteOffset',0);sz=v['byteLength'];assert b[off:off+sz]==raw[off:off+sz]
js=json.dumps(j,separators=(',',':'),ensure_ascii=False).encode();js+=b' '*(-len(js)%4);raw+=b'\0'*(-len(raw)%4)
out.write_bytes(struct.pack('<4sII',b'glTF',2,12+8+len(js)+8+len(raw))+struct.pack('<I4s',len(js),b'JSON')+js+struct.pack('<I4s',len(raw),b'BIN\0')+raw)
print('PATCHED',sorted(names),'untouched exact all POSITION/NORMAL/TEXCOORD/indices streams',len(before)-len(names),'atlas/material exact')
