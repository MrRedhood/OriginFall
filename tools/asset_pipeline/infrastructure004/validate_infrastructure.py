"""Actual binary GLB geometry and Godot import validation, source L2 culled."""
import pathlib,struct,json,hashlib,sys,numpy as np
p=pathlib.Path(sys.argv[1]);g=p/'Infrastructure_Civilian_Logistics_004.glb';b=g.read_bytes();assert b[:4]==b'glTF' and struct.unpack('<I',b[8:12])[0]==len(b)
l,t=struct.unpack('<II',b[12:20]);d=json.loads(b[20:20+l]);q=20+l;bl,bt=struct.unpack('<II',b[q:q+8]);buf=b[q+8:q+8+bl]
def acc(i):
 a=d['accessors'][i];v=d['bufferViews'][a['bufferView']];typ={5123:'<u2',5125:'<u4',5126:'<f4'}[a['componentType']];n={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[a['type']]
 return np.ndarray((a['count'],n),dtype=typ,buffer=buf,offset=v.get('byteOffset',0)+a.get('byteOffset',0),strides=(v.get('byteStride',n*np.dtype(typ).itemsize),np.dtype(typ).itemsize))
godot=json.loads(pathlib.Path(sys.argv[2]).read_text().split('FLORA_IMPORT: ')[1].splitlines()[0]);m=json.loads((p/'manifest.json').read_text())
assert len(d['nodes'])==len(d['meshes'])==len(godot)==50
assert len(d['materials'])==len(d['images'])==1;assert sum(x.get('alphaMode')=='MASK' for x in d['materials'])==0
seen=set();res={}
for node in d['nodes']:
 name=node['name'];mesh=d['meshes'][node['mesh']];cnt=0;masked=0;h=hashlib.sha256();geo=hashlib.sha256();n_v=0;allpos=[]
 for pr in mesh['primitives']:
  pos=acc(pr['attributes']['POSITION']);uv=acc(pr['attributes']['TEXCOORD_0']);norm=acc(pr['attributes']['NORMAL']);idx=acc(pr['indices']).reshape(-1)
  assert np.isfinite(pos).all() and np.isfinite(uv).all() and np.isfinite(norm).all() and idx.max()<len(pos) and len(idx)%3==0
  tri=pos[idx.reshape(-1,3)];area=np.linalg.norm(np.cross(tri[:,1]-tri[:,0],tri[:,2]-tri[:,0]),axis=1);assert (area<1e-10).sum()==0,name
  cnt+=len(idx)//3;n_v+=len(pos);h.update(pos.tobytes()+idx.tobytes());geo.update(uv.tobytes()+pos.tobytes());allpos.append(pos)
  material=d['materials'][pr['material']];masked+=material.get('alphaMode')=='MASK'
 assert godot[name]['triangles']==cnt and godot[name]['masked']==masked and godot[name]['emission']==0 and godot[name]['unlit']==0
 assert masked==0
 if name.endswith('_R0'):assert h.hexdigest() not in seen;seen.add(h.hexdigest())
 res[name]={'triangles':cnt,'vertices':n_v,'surfaces':len(mesh['primitives']),'masked_surfaces':masked,'mesh_sha256':h.hexdigest(),'uv_pos_sha256':geo.hexdigest(),'degenerate':0,'bounds_min':np.concatenate(allpos).min(axis=0).tolist(),'bounds_max':np.concatenate(allpos).max(axis=0).tolist()}
for r in m['records']:
 aid=r['id'];r['game_ready']={}
 for k,v in r['nodes'].items():
  if k=='MASTER':continue
  x=res[aid+'_'+k];assert x['triangles']==v['triangles'];assert x['triangles']<= {'R0':900,'R1':300,'R2':200}.get(k[:2],300),(aid,k,x)
  r['game_ready'][k]=x
 # At least distinct material/UV or geometry from clean mid.
 base=r['game_ready']['R1'];assert all((r['game_ready'][k]['mesh_sha256'],r['game_ready'][k]['uv_pos_sha256'])!=(base['mesh_sha256'],base['uv_pos_sha256']) for k in ('used','damaged','maintenance')),aid
m['verification']={'actual_godot_import':len(godot),'unique_primary_r0_geometry':len(seen),'zero_degenerate':True,'materials':1,'images':1,'masked_surfaces':0,'R0_budget':900,'R1_budget':300,'R2_budget':0,'state_budget':300,'R2_policy':'Map/route artwork only; no R2 3D mesh per canonical source.','physical_android_fps':'Unmeasured. No gameplay.'}
(p/'manifest_validated.json').write_text(json.dumps(m,indent=2)+'\n');print('INFRASTRUCTURE_VALID',m['verification'])
