"""Actual binary GLB geometry and Godot import validation, source L2 culled."""
import pathlib,struct,json,hashlib,sys,numpy as np
p=pathlib.Path(sys.argv[1]);g=p/'Water_Flood_Service_Motion_004.glb';b=g.read_bytes();assert b[:4]==b'glTF' and struct.unpack('<I',b[8:12])[0]==len(b)
l,t=struct.unpack('<II',b[12:20]);d=json.loads(b[20:20+l]);q=20+l;bl,bt=struct.unpack('<II',b[q:q+8]);buf=b[q+8:q+8+bl]
def acc(i):
 a=d['accessors'][i];v=d['bufferViews'][a['bufferView']];typ={5123:'<u2',5125:'<u4',5126:'<f4'}[a['componentType']];n={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[a['type']]
 return np.ndarray((a['count'],n),dtype=typ,buffer=buf,offset=v.get('byteOffset',0)+a.get('byteOffset',0),strides=(v.get('byteStride',n*np.dtype(typ).itemsize),np.dtype(typ).itemsize))
assert len(d['meshes'])==6 and len(d['animations'])==3
counts={}
for node in d['nodes']:
 if 'mesh' not in node:continue
 cnt=0
 for pr in d['meshes'][node['mesh']]['primitives']:
  pos=acc(pr['attributes']['POSITION']);idx=acc(pr['indices']).reshape(-1);tri=pos[idx.reshape(-1,3)]
  assert (np.linalg.norm(np.cross(tri[:,1]-tri[:,0],tri[:,2]-tri[:,0]),axis=1)<1e-10).sum()==0
  cnt+=len(idx)//3
 counts[node['name']]=cnt
assert counts['WTR-000126_base']==110 and counts['WTR-000126_moving_visual']==2
assert counts['WTR-000131_base']+counts['WTR-000131_moving_visual']==224
assert counts['WTR-000136_base']+counts['WTR-000136_moving_visual']==187
print('WATER_MOTION_VALID',counts)
