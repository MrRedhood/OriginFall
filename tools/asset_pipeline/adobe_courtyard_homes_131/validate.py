import numpy as np,struct,json,hashlib
from pathlib import Path
p=Path('result1')
raw=next(p.glob('*.glb')).read_bytes()
size=struct.unpack_from('<I',raw,12)[0]
g=json.loads(raw[20:20+size]);buf=raw[28+size:]
def read(i):
 a=g['accessors'][i];v=g['bufferViews'][a['bufferView']]
 return np.frombuffer(buf,dtype={5123:'<u2',5125:'<u4',5126:'<f4',5121:'u1'}[a['componentType']],count=a['count']*(3 if a['type']=='VEC3' else 1),offset=v.get('byteOffset',0)+a.get('byteOffset',0))
assert len(g['meshes'])==60 and len(g['materials'])==1 and len(g['images'])==2
meshes={}
for n in g['nodes']:
 if 'mesh' not in n:continue
 a,=g['meshes'][n['mesh']]['primitives']
 assert a['material']==0 and 'TEXCOORD_0' in a['attributes']
 pos=read(a['attributes']['POSITION']).reshape(-1,3)
 tri=pos[read(a['indices']).reshape(-1,3)]
 u,v,w=tri.transpose(1,0,2)
 assert np.isfinite(pos).all() and np.all(np.linalg.norm(np.cross(v-u,w-u),axis=1)>1e-9),n['name']
 meshes[n['name']]=dict(triangles=len(tri),vertices=len(pos),materials=1,min_meters=pos.min(0).tolist(),max_meters=pos.max(0).tolist(),degenerate_triangles=0,mesh_sha256=hashlib.sha256(tri.tobytes()).hexdigest())
assert len(set(v['mesh_sha256'] for v in meshes.values()))==60
print('60 unique valid meshes')
assert all(abs(v["min_meters"][1])<1e-5 for v in meshes.values())
assert "PASS 10 buildings, 60 isolated meshes" in Path("isolated.log").read_text()
counts=json.loads(next(l for l in Path('counts').read_text().splitlines() if l.startswith('{')))
assert counts=={k:v['triangles'] for k,v in meshes.items()}
m=json.loads((p/'manifest.json').read_text())
for r in m['records']:
 r['game_ready']={k:meshes[r['id']+'_'+k] for k in ['R0','R1','R2','frame','damaged','ruined']}
 for k,v in r['game_ready'].items():assert v['triangles']==(r['lods']|r['states'])[k]['triangles']
m['asset_validation']=dict(placement='60 isolated meshes, ground Y=0, no terrain or vegetation',glb_format='glTF2, 60 named meshes, 1 shared material and 2 atlas textures',godot_import='Godot 4.8 stable headless GL Compatibility, all 60 triangle counts match',unique_mesh_digests=60,degenerate_triangles=0,android_performance='Asset budgets only. No device measurements.')
(p/'manifest_validated.json').write_text(json.dumps(m,indent=2))
