"""Independent exported GLB verification for skinned wildlife."""
import pathlib,struct,json,hashlib,sys
import numpy as np
p=pathlib.Path(sys.argv[1]);b=p.read_bytes();assert b[:4]==b'glTF' and struct.unpack('<I',b[8:12])[0]==len(b)
l,t=struct.unpack('<II',b[12:20]);j=json.loads(b[20:20+l]);q=20+l;blen,_=struct.unpack('<II',b[q:q+8]);buf=b[q+8:q+8+blen]
def acc(i):
 a=j['accessors'][i];v=j['bufferViews'][a['bufferView']];offset=v.get('byteOffset',0)+a.get('byteOffset',0);typ={5121:'u1',5123:'<u2',5125:'<u4',5126:'<f4'}[a['componentType']];n={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[a['type']]
 return np.ndarray((a['count'],n),dtype=typ,buffer=buf,offset=offset,strides=(v.get('byteStride',n*np.dtype(typ).itemsize),np.dtype(typ).itemsize))
res=[];clips={};assert len(j['skins'])==1 and len(j['skins'][0]['joints'])<=35
for node in j['nodes']:
 if 'mesh' not in node:continue
 m=j['meshes'][node['mesh']];assert len(m['primitives'])==1
 pr=m['primitives'][0];a=pr['attributes'];pos=acc(a['POSITION']);idx=acc(pr['indices']).reshape(-1);w=acc(a['WEIGHTS_0']);joint=acc(a['JOINTS_0']);normal=acc(a['NORMAL']);uv=acc(a['TEXCOORD_0'])
 assert np.isfinite(pos).all() and np.isfinite(normal).all() and np.isfinite(uv).all() and np.isfinite(w).all()
 assert len(idx)%3==0 and idx.max()<len(pos) and joint.max()<len(j['skins'][0]['joints'])
 if j['accessors'][a['WEIGHTS_0']]['componentType']!=5126:w=w/(255 if w.dtype==np.uint8 else 65535)
 assert np.allclose(w.sum(1),1,atol=.003)
 tri=pos[idx.reshape(-1,3)];areas=np.linalg.norm(np.cross(tri[:,1]-tri[:,0],tri[:,2]-tri[:,0]),axis=1);deg=int((areas<1e-12).sum());assert deg==0,(node['name'],deg)
 n=len(idx)//3;assert n<=1500 if node['name'].endswith('_R0') else n<=500 if node['name'].endswith('_R1') else n<=8000
 res.append(dict(name=node['name'],triangles=n,vertices=len(pos),degenerate=deg,mesh_sha256=hashlib.sha256(pos.tobytes()+idx.tobytes()).hexdigest()))
for a in j['animations']:
 assert len(a['channels'])>0
 duration=0;motion=0
 for s in a['samplers']:
  ts=acc(s['input']);vs=acc(s['output']);assert np.isfinite(ts).all() and np.isfinite(vs).all() and np.all(np.diff(ts.reshape(-1))>0);duration=max(duration,float(ts.max()))
  if len(vs)>1:motion+=int(np.any(np.ptp(vs,axis=0)>1e-5))
 assert duration>0 and motion>0,(a['name'],duration,motion);clips[a['name']]={'duration_seconds':duration,'moving_tracks':motion}
expected=json.loads(p.with_name('manifest.json').read_text());assert set(clips)==set(expected['clips']) and len(clips)>=5 and 'idle' in clips and 'walk' in clips;assert not any(any(k in c for k in ('court','rut','display','antler','guard','threat','defen','attack','death','hurt','fight','roar','pounce')) for c in clips);assert {r['name'].split('_')[-1]:r['triangles'] for r in res}==expected['triangle_counts']
result={'meshes':res,'bones':len(j['skins'][0]['joints']),'materials':len(j['materials']),'images':len(j['images']),'clips':clips,'physical_android_fps':'not measured'}
pathlib.Path(sys.argv[2]).write_text(json.dumps(result,indent=2));print('FAUNA GLB PASS',[(r['name'],r['triangles']) for r in res],len(clips))

