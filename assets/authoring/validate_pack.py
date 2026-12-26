"""Offline asset-only QA: compare glTF geometry against real Godot scene import results."""
import pathlib,struct,json,hashlib,sys
import numpy as np
p=pathlib.Path(sys.argv[1]);g=pathlib.Path(sys.argv[2]);log=pathlib.Path(sys.argv[3])
b=g.read_bytes();assert b[:4]==b'glTF' and struct.unpack('<I',b[4:8])[0]==2 and struct.unpack('<I',b[8:12])[0]==len(b)
l,t=struct.unpack('<II',b[12:20]);j=json.loads(b[20:20+l]);q=20+l;blen,btype=struct.unpack('<II',b[q:q+8]);buf=b[q+8:q+8+blen]
def acc(i):
 a=j['accessors'][i];v=j['bufferViews'][a['bufferView']];offset=v.get('byteOffset',0)+a.get('byteOffset',0)
 typ={5123:'<u2',5125:'<u4',5126:'<f4'}[a['componentType']];n={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[a['type']]
 return np.ndarray((a['count'],n),dtype=typ,buffer=buf,offset=offset,strides=(v.get('byteStride',n*np.dtype(typ).itemsize),np.dtype(typ).itemsize))
manifest=json.loads((p/'manifest.json').read_text());godot=json.loads(log.read_text().split('GODOT IMPORT: ')[1].splitlines()[0])
expected=sum(3+len(r['states']) for r in manifest['records']);assert len(j['nodes'])==expected and len(j['meshes'])==expected and len(j['materials'])==1 and len(j['images'])==2
results={};digests=set();degenerate=0
for node in j['nodes']:
 name=node['name'];m=j['meshes'][node['mesh']];assert len(m['primitives'])==1
 pr=m['primitives'][0];assert pr.get('mode',4)==4 and 'NORMAL' in pr['attributes'] and 'TEXCOORD_0' in pr['attributes']
 pos=acc(pr['attributes']['POSITION']);uv=acc(pr['attributes']['TEXCOORD_0']);idx=acc(pr['indices']).reshape(-1)
 assert np.isfinite(pos).all() and np.isfinite(uv).all() and idx.max()<len(pos) and len(idx)%3==0
 tri=pos[idx.reshape(-1,3)];areas=np.linalg.norm(np.cross(tri[:,1]-tri[:,0],tri[:,2]-tri[:,0]),axis=1)
 d=int((areas<1e-9).sum());degenerate+=d
 assert godot[name]==len(idx)//3,(name,godot[name],len(idx)//3)
 digest=hashlib.sha256(pos.tobytes()+idx.tobytes()).hexdigest();assert digest not in digests,(name,'Duplicate raw geometry');digests.add(digest)
 results[name]={'triangles':len(idx)//3,'vertices':len(pos),'materials':1,'min_meters':pos.min(axis=0).tolist(),'max_meters':pos.max(axis=0).tolist(),'degenerate_triangles':d,'mesh_sha256':digest}
for item in manifest['records']:
 aid=item['id'];r=[results[aid+'_'+x]['triangles'] for x in ('R0','R1','R2')];assert r[0]>=r[1]>=r[2],(aid,r);assert r[0]<=2500,(aid,r)
 bounds=results[aid+'_R0']; assert all(b-a>.035 for a,b in zip(bounds['min_meters'],bounds['max_meters'])), (aid,bounds)
 item['game_ready']={x:results[aid+'_'+x] for x in ['R0','R1','R2']+list(item['states'])}
assert degenerate==0,degenerate
manifest['asset_validation']={'glb_format':f'valid glTF2, {expected} named meshes; 1 shared material, 2 atlas textures','godot_import':f'Godot 4.8.stable headless GL Compatibility project; all {expected} mesh triangle counts match GLB','unique_mesh_digests':len(digests),'degenerate_triangles':degenerate,'visual_review':'actual source MASTER and Android R0 previews reviewed for distinct silhouettes and same color; static models only','android_performance':'No physical Android device FPS measured. Mesh and material budget validated only.'}
print('validated',len(results),'unique',len(digests),'degenerate',degenerate,'R0 range',min(i['game_ready']['R0']['triangles'] for i in manifest['records']),max(i['game_ready']['R0']['triangles'] for i in manifest['records']))
(p/'manifest_validated.json').write_text(json.dumps(manifest,indent=2))
