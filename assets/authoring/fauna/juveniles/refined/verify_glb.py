import pathlib,struct,json,hashlib,sys,numpy as np
from PIL import Image
from io import BytesIO
p=pathlib.Path(sys.argv[1]);d=json.loads(p.with_name('manifest.json').read_text());b=p.read_bytes();assert b[:4]==b'glTF' and struct.unpack_from('<I',b,8)[0]==len(b)
l=struct.unpack_from('<I',b,12)[0];j=json.loads(b[20:20+l]);q=20+l;blen,_=struct.unpack_from('<II',b,q);buf=b[q+8:q+8+blen]
def acc(i):
 a=j['accessors'][i];v=j['bufferViews'][a['bufferView']];off=v.get('byteOffset',0)+a.get('byteOffset',0);t={5121:'u1',5123:'<u2',5125:'<u4',5126:'<f4'}[a['componentType']];n={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[a['type']]
 return np.ndarray((a['count'],n),dtype=t,buffer=buf,offset=off,strides=(v.get('byteStride',n*np.dtype(t).itemsize),np.dtype(t).itemsize))
assert len(j['skins'])==1 and len(j['skins'][0]['joints'])==d['bones']
res=[];clips={};degenerates=[]
for node in j['nodes']:
 if 'mesh' not in node:continue
 tier=node['name'].split('_')[-1];assert tier in ('R0','R1','HQ')
 m=j['meshes'][node['mesh']];assert len(m['primitives'])==1
 pr=m['primitives'][0];a=pr['attributes'];pos=acc(a['POSITION']);idx=acc(pr['indices']).reshape(-1);w=acc(a['WEIGHTS_0']);joint=acc(a['JOINTS_0']);normal=acc(a['NORMAL']);uv=acc(a['TEXCOORD_0'])
 assert all(np.isfinite(v).all() for v in (pos,normal,uv,w))
 assert len(idx)%3==0 and idx.max()<len(pos) and joint.max()<len(j['skins'][0]['joints'])
 if j['accessors'][a['WEIGHTS_0']]['componentType']!=5126:w=w/(255 if w.dtype==np.uint8 else 65535)
 assert np.allclose(w.sum(1),1,atol=.003),(node['name'],np.max(abs(w.sum(1)-1)))
 tri=pos[idx.reshape(-1,3)];areas=np.linalg.norm(np.cross(tri[:,1]-tri[:,0],tri[:,2]-tri[:,0]),axis=1);deg=int((areas<1e-12).sum());assert deg==0,(node['name'],deg)
 n=len(idx)//3;assert n<={'R0':3100,'R1':650,'HQ':9000}[tier];assert n==d['triangle_counts'][tier]
 res.append({'name':node['name'],'triangles':n,'vertices':len(pos),'degenerate':deg,'mesh_sha256':hashlib.sha256(pos.tobytes()+idx.tobytes()).hexdigest(),'bounds':[[float(np.min(pos[:,i])),float(np.max(pos[:,i]))] for i in range(3)]})
for a in j['animations']:
 motion=0;duration=0
 for s in a['samplers']:
  ts=acc(s['input']);val=acc(s['output']);assert np.isfinite(ts).all() and np.isfinite(val).all() and np.all(np.diff(ts.reshape(-1))>0);duration=max(duration,float(ts.max()));motion+=int(len(val)>1 and np.any(np.ptp(val,axis=0)>1e-6))
 assert motion>0 and duration>0,(a['name'],motion,duration)
 clips[a['name']]={'duration':duration,'moving_tracks':motion}
 assert a['name'] not in ('RESET','')
assert set(clips)==set(d['clips']),(p,set(clips),set(d['clips']))
expected={'HQ'} if p.name==d['hq_glb'] else {'R0','R1'};assert {x['name'].split('_')[-1] for x in res}==expected
images=[]
for im in j.get('images',[]):
 v=j['bufferViews'][im['bufferView']];a=v.get('byteOffset',0);data=buf[a:a+v['byteLength']];img=Image.open(BytesIO(data));images.append({'name':im.get('name',''),'size':img.size,'bytes':len(data),'resident_rgba8_bytes':img.size[0]*img.size[1]*4})
result={'id':d['id'],'path':p.name,'sha256':hashlib.sha256(b).hexdigest(),'bytes':len(b),'meshes':res,'bones':[j['nodes'][n]['name'] for n in j['skins'][0]['joints']],'clips':clips,'materials':len(j['materials']),'images':images,'resident_rgba8_bytes':sum(x['resident_rgba8_bytes'] for x in images),'physical_android':'unverified'}
path=p.with_name('geometry_HQ.json' if expected=={'HQ'} else 'geometry_mobile.json');path.write_text(json.dumps(result,indent=2));print('GLB_VERIFIED',d['id'],p.name,len(res),len(clips),'triangles',[(r['name'],r['triangles']) for r in res],flush=True)
