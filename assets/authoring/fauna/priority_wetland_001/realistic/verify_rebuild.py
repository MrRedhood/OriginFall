"""Independent geometry, catalog identity, bind/rest and native animation QA."""
import sys,struct,json,hashlib,math
from pathlib import Path
import numpy as np
before,after,hq,output=map(Path,sys.argv[1:5])
def read(path):
 b=path.read_bytes();magic,v,total=struct.unpack_from('<4sII',b);assert magic==b'glTF' and total==len(b) and v==2
 n,typ=struct.unpack_from('<II',b,12);g=json.loads(b[20:20+n]);bn,bt=struct.unpack_from('<II',b,20+n);return g,b[28+n:28+n+bn],hashlib.sha256(b).hexdigest(),len(b)
def a_data(g,b,i):
 a=g['accessors'][i];v=g['bufferViews'][a['bufferView']];fmt={5126:'<f4',5125:'<u4',5123:'<u2',5121:'u1'}[a['componentType']];num={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[a['type']];size=np.dtype(fmt).itemsize;stride=v.get('byteStride',size*num);start=v.get('byteOffset',0)+a.get('byteOffset',0)
 return np.ndarray((a['count'],num),np.dtype(fmt),buffer=b,offset=start,strides=(stride,size)).copy()
def info(path):
 g,b,sha,size=read(path);rows={};hashes=set()
 for n in g['nodes']:
  if 'mesh' not in n:continue
  allpos=[];alltri=[];count=0;deg=0
  for p in g['meshes'][n['mesh']]['primitives']:
   vs=a_data(g,b,p['attributes']['POSITION']).astype(np.float64);ix=a_data(g,b,p['indices']).reshape(-1);assert len(ix)%3==0 and min(ix)>=0 and max(ix)<len(vs)
   assert np.isfinite(vs).all()
   tri=vs[ix.reshape(-1,3)];area=np.linalg.norm(np.cross(tri[:,1]-tri[:,0],tri[:,2]-tri[:,0]),axis=1);span=max(np.ptp(vs,axis=0))
   deg+=int(np.sum(area<=max(1e-12*span**2,1e-18)))
   assert 'TEXCOORD_0' in p['attributes'] and 'NORMAL' in p['attributes']
   if 'skin'in n:
    assert 'JOINTS_0'in p['attributes'] and 'WEIGHTS_0'in p['attributes']
    w=a_data(g,b,p['attributes']['WEIGHTS_0']);assert np.max(np.abs(w.sum(axis=1)-1))<.001
   allpos.append(vs.tobytes());alltri.append(ix.tobytes());count+=len(ix)//3
  h=hashlib.sha256(b''.join(allpos+alltri)).hexdigest()
  assert h not in hashes;hashes.add(h)
  assert not deg,(path,n['name'],deg)
  row={'triangles':count,'geometry_sha256':h,'zero_degenerate':True,'skin':n.get('skin',None)}
  if 'skin'in n:
   j=g['skins'][n['skin']]['joints'];row['bones']=[g['nodes'][i]['name'] for i in j]
   row['bind']={g['nodes'][i]['name']:{k:g['nodes'][i].get(k) for k in ('translation','rotation','scale','matrix')} for i in j}
  rows[n['name']]=row
 return g,rows,sha,size
g0,m0,s0,z0=info(before);g1,m1,s1,z1=info(after);gh,mh,sh,zh=info(hq)
assert set(m0)==set(m1),(set(m0)-set(m1),set(m1)-set(m0))
ids={n[:-3] for n in m1 if n.endswith('_R0')};assert set(mh)=={i+'_HQ' for i in ids}
manifest=output.parent/'manifest.json'
upgrades=json.loads(manifest.read_text()).get('added_gait_joints_and_native_actions',{}) if manifest.exists() else {}
oldclips={a['name'] for a in g0['animations']}; newclips={a['name'] for a in g1['animations']}; hqclips={a['name'] for a in gh['animations']}
assert oldclips<=newclips==hqclips
if not upgrades: assert oldclips==newclips
else: assert newclips-oldclips=={v for u in upgrades.values() for v in u['native_clips']},(newclips-oldclips,upgrades)
assert len(g1['images'])==2 and len(gh['images'])==2 and len(g1['materials']) in (1,2,3) and len(gh['materials']) in (1,2,3)
if any(m.get('alphaMode')=='BLEND' for m in g1['materials']):assert any(m.get('alphaMode')=='BLEND' for m in g1['materials']) and any(m.get('alphaMode')=='BLEND' for m in gh['materials'])
def equal(x,y):
 if x is None or y is None:return x is y
 return np.allclose(x,y,atol=1e-5,rtol=1e-5) or (len(x)==4 and np.allclose(np.array(x),-np.array(y),atol=1e-5,rtol=1e-5))
for aid in ids:
 old,new,h=m0[aid+'_R0'],m1[aid+'_R0'],mh[aid+'_HQ']
 assert new['bones']==h['bones'],aid
 assert set(new['bones'])-set(old['bones'])==set(upgrades.get(aid,{}).get('added_bones',[])),(aid,old['bones'],new['bones'])
 assert set(old['bones'])<=set(new['bones']),aid
 for bn in old['bones']:
  for k in old['bind'][bn]:
   assert equal(old['bind'][bn][k],new['bind'][bn][k]),(aid,bn,k,old['bind'][bn][k],new['bind'][bn][k])
 assert new['triangles']<=1510,(aid,new['triangles'])
 assert h['triangles']<=8510,(aid,h['triangles'])
 assert m1[aid+'_R1']['triangles']<=470 and m1[aid+'_R2']['triangles']<=195
 # Geometry is a true revision, not identical recolor.
 assert old['geometry_sha256']!=new['geometry_sha256']
results={'ids':sorted(ids),'original_sha256':s0,'mobile_sha256':s1,'HQ_sha256':sh,'mobile_bytes':z1,'HQ_bytes':zh,'native_clips':sorted(a['name'] for a in g1['animations']),'mobile_meshes':m1,'hq_meshes':mh,'canonical_bind_rest_unchanged':True,'two_shared_textures_per_tier':True,'rig_upgrades':upgrades,'native_clip_names_unchanged':oldclips==newclips}
output.write_text(json.dumps(results,indent=2));print('WILDLIFE_REBUILD_GEOMETRY_OK',len(ids),len(m1),len(mh),s1,sh)
