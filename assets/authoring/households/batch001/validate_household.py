"""Actual binary GLB geometry and Godot import validation, source L2 culled."""
import pathlib,struct,json,hashlib,sys,numpy as np
p=pathlib.Path(sys.argv[1]);g=p/'Household_Exterior_Hygiene_001.glb';b=g.read_bytes();assert b[:4]==b'glTF' and struct.unpack('<I',b[8:12])[0]==len(b)
l,t=struct.unpack('<II',b[12:20]);d=json.loads(b[20:20+l]);q=20+l;bl,bt=struct.unpack('<II',b[q:q+8]);buf=b[q+8:q+8+bl]
def acc(i):
 a=d['accessors'][i];v=d['bufferViews'][a['bufferView']];typ={5123:'<u2',5125:'<u4',5126:'<f4'}[a['componentType']];n={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[a['type']]
 return np.ndarray((a['count'],n),dtype=typ,buffer=buf,offset=v.get('byteOffset',0)+a.get('byteOffset',0),strides=(v.get('byteStride',n*np.dtype(typ).itemsize),np.dtype(typ).itemsize))
godot=json.loads(pathlib.Path(sys.argv[2]).read_text().split('FLORA_IMPORT: ')[1].splitlines()[0]);m=json.loads((p/'manifest.json').read_text())
assert len(d['nodes'])==len(d['meshes'])==len(godot)==60
assert len(d['materials'])==len(d['images'])==1
assert d['materials'][0].get('alphaMode','OPAQUE')=='OPAQUE'
seen=set();res={}
for node in d['nodes']:
 name=node['name'];mesh=d['meshes'][node['mesh']];assert len(mesh['primitives'])==1
 pr=mesh['primitives'][0];pos=acc(pr['attributes']['POSITION']);uv=acc(pr['attributes']['TEXCOORD_0']);norm=acc(pr['attributes']['NORMAL']);idx=acc(pr['indices']).reshape(-1)
 assert np.isfinite(pos).all() and np.isfinite(uv).all() and np.isfinite(norm).all() and idx.max()<len(pos) and len(idx)%3==0
 tri=pos[idx.reshape(-1,3)];area=np.linalg.norm(np.cross(tri[:,1]-tri[:,0],tri[:,2]-tri[:,0]),axis=1);bad=int((area<1e-10).sum());assert bad==0,(name,bad)
 cnt=len(idx)//3;assert godot[name]['triangles']==cnt and godot[name]['surfaces']==1 and godot[name]['masked']==0 and godot[name]['unlit']==0 and godot[name]['emission']==0
 h=hashlib.sha256(pos.tobytes()+idx.tobytes()).hexdigest()
 if name.endswith('_R0'):assert h not in seen;seen.add(h)
 res[name]={'triangles':cnt,'vertices':len(pos),'surfaces':1,'mesh_sha256':h,'uv_and_position_sha256':hashlib.sha256(uv.tobytes()+pos.tobytes()).hexdigest(),'degenerate':bad,'bounds_min':pos.min(axis=0).tolist(),'bounds_max':pos.max(axis=0).tolist()}
for r in m['records']:
 aid=r['id'];a,b,c=map(lambda l:res[aid+'_'+l],('R0','R1','R2'))
 assert a['triangles']<=900 and b['triangles']<=300 and c['triangles']<=200 and a['triangles']>=b['triangles']>=c['triangles'],(aid,a['triangles'],b['triangles'],c['triangles'])
 ah=np.array(a['bounds_max'])-np.array(a['bounds_min']);bh=np.array(b['bounds_max'])-np.array(b['bounds_min']);ch=np.array(c['bounds_max'])-np.array(c['bounds_min']);assert np.all(ah>0) and np.all(bh/ah>.65) and np.all(bh/ah<1.4) and np.all(ch/ah>.60) and np.all(ch/ah<1.45),(aid,ah,bh,ch)
 r['game_ready']={'R0':a,'R1':b,'R2':c}
 for st in ('used','damaged','maintenance'):
  v=res[aid+'_'+st];assert v['triangles']<=300,(aid,st,v['triangles']);r['game_ready'][st]=v
m['verification']={'actual_godot_import':len(godot),'unique_primary_r0_geometry':len(seen),'zero_degenerate':True,'materials':1,'images':1,'R0_budget':900,'R1_budget':300,'R2_budget':200,'state_mesh_budget':300,'physical_android_fps':'Unmeasured; gameplay not implemented.'}
(p/'manifest_validated.json').write_text(json.dumps(m,indent=2)+'\n');print('HOUSEHOLD_VALID',m['verification'])
