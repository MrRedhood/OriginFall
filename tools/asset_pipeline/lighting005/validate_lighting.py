"""Actual binary GLB geometry and Godot import validation, source L2 culled."""
import pathlib,struct,json,hashlib,sys,numpy as np
p=pathlib.Path(sys.argv[1]);g=p/'Lighting_Exterior_005.glb';b=g.read_bytes();assert b[:4]==b'glTF' and struct.unpack('<I',b[8:12])[0]==len(b)
l,t=struct.unpack('<II',b[12:20]);d=json.loads(b[20:20+l]);q=20+l;bl,bt=struct.unpack('<II',b[q:q+8]);buf=b[q+8:q+8+bl]
def acc(i):
 a=d['accessors'][i];v=d['bufferViews'][a['bufferView']];typ={5123:'<u2',5125:'<u4',5126:'<f4'}[a['componentType']];n={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[a['type']]
 return np.ndarray((a['count'],n),dtype=typ,buffer=buf,offset=v.get('byteOffset',0)+a.get('byteOffset',0),strides=(v.get('byteStride',n*np.dtype(typ).itemsize),np.dtype(typ).itemsize))
godot=json.loads(pathlib.Path(sys.argv[2]).read_text().split('FLORA_IMPORT: ')[1].splitlines()[0]);m=json.loads((p/'manifest.json').read_text())
assert len(d['nodes'])==len(d['meshes'])==len(godot)==51
assert len(d['materials'])==len(d['images'])==2 and 'KHR_lights_punctual' not in d.get('extensionsUsed',[])
seen=set();res={}
for node in d['nodes']:
 name=node['name'];mesh=d['meshes'][node['mesh']];cnt=0;em=0;h=hashlib.sha256();geo=hashlib.sha256();n_v=0
 for pr in mesh['primitives']:
  pos=acc(pr['attributes']['POSITION']);uv=acc(pr['attributes']['TEXCOORD_0']);norm=acc(pr['attributes']['NORMAL']);idx=acc(pr['indices']).reshape(-1);assert np.isfinite(pos).all() and np.isfinite(uv).all() and np.isfinite(norm).all() and idx.max()<len(pos) and len(idx)%3==0
  tri=pos[idx.reshape(-1,3)];area=np.linalg.norm(np.cross(tri[:,1]-tri[:,0],tri[:,2]-tri[:,0]),axis=1);assert (area<1e-10).sum()==0,name
  cnt+=len(idx)//3;n_v+=len(pos);h.update(pos.tobytes()+idx.tobytes());geo.update(uv.tobytes()+pos.tobytes())
  mat=d['materials'][pr['material']];assert mat.get('alphaMode','OPAQUE')=='OPAQUE'
  if 'emissiveTexture' in mat:em+=1
 assert godot[name]['triangles']==cnt and godot[name]['emission']==em and godot[name]['masked']==godot[name]['unlit']==0 and (em==1)==('lit' in name or 'white' in name or 'red' in name)
 if name.endswith('_R0_lit'):assert h.hexdigest() not in seen;seen.add(h.hexdigest())
 res[name]={'triangles':cnt,'vertices':n_v,'surfaces':len(mesh['primitives']),'emissive_surfaces':em,'mesh_sha256':h.hexdigest(),'uv_pos_sha256':geo.hexdigest(),'degenerate':0}
for r in m['records']:
 aid=r['id'];r['game_ready']={}
 for k,v in r['nodes'].items():
  if k=='MASTER':continue
  x=res[aid+'_'+k];assert x['triangles']==v['triangles'];assert x['triangles']<= {'R0':900,'R1':300,'R2':200}[k[:2]]
  r['game_ready'][k]=x
m['verification']={'actual_godot_import':len(godot),'unique_primary_r0_geometry':len(seen),'zero_degenerate':True,'materials':2,'images':2,'punctual_lights':0,'R0_budget':900,'R1_budget':300,'R2_budget':200,'physical_android_fps':'Unmeasured; gameplay not implemented.'}
(p/'manifest_validated.json').write_text(json.dumps(m,indent=2)+'\n');print('LIGHTING_VALID',m['verification'])
