"""Validate optional animation companion geometry and actual Godot playback log."""
from pathlib import Path
import json,struct,hashlib,numpy as np
p=Path('motion1/Household_Waste_Vent_Motion_003.glb');b=p.read_bytes();l=struct.unpack('<I',b[12:16])[0];d=json.loads(b[20:20+l]);buf=b[20+l+8:]
assert len(d['meshes'])==6 and len(d['animations'])==3 and len(d['images'])==1
def acc(i):
 a=d['accessors'][i];v=d['bufferViews'][a['bufferView']];typ={5123:'<u2',5125:'<u4',5126:'<f4'}[a['componentType']];n={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[a['type']]
 return np.ndarray((a['count'],n),dtype=typ,buffer=buf,offset=v.get('byteOffset',0)+a.get('byteOffset',0),strides=(v.get('byteStride',n*np.dtype(typ).itemsize),np.dtype(typ).itemsize))
meshes={}
for o in d['nodes']:
 if 'mesh' not in o:continue
 m=d['meshes'][o['mesh']];assert len(m['primitives'])==1
 pr=m['primitives'][0];pos=acc(pr['attributes']['POSITION']);idx=acc(pr['indices']).reshape(-1);tri=pos[idx.reshape(-1,3)];area=np.linalg.norm(np.cross(tri[:,1]-tri[:,0],tri[:,2]-tri[:,0]),axis=1)
 assert np.isfinite(pos).all() and idx.max()<len(pos) and not (area<1e-10).any()
 meshes[o['name']]=len(idx)//3
s=Path('motion1-test.log').read_text()
g=json.loads(s.split('HOUSEHOLD_MOTION_IMPORT: ')[1].splitlines()[0]);t=json.loads(s.split('HOUSEHOLD_MOTION_MESHES: ')[1].splitlines()[0]);assert t==meshes
assert len(g)==3 and all(x['playback_changes_transform'] for x in g.values())
r={'actual_godot_playback':g,'actual_godot_triangles':t,'mesh_triangles':meshes,'zero_degenerate':True,'primary_count_added':0,'scope':'Optional replacement R0 exterior art for three already-counted primaries, no gameplay, flow, or resource simulation; avoid simultaneous duplicate static/animated variants. Actual service operation, waste contents, air, power and safety logic deferred.','glb_sha256':hashlib.sha256(b).hexdigest(),'blend_sha256':hashlib.sha256(Path('motion1/Household_Waste_Vent_Motion_003.blend').read_bytes()).hexdigest()}
Path('motion1/manifest_validated.json').write_text(json.dumps(r,indent=2)+'\n');print(json.dumps(r,indent=2))
