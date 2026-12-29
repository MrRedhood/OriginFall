"""Binary verification for functional water exterior visual candidates."""
import json,math,struct,hashlib,io
from pathlib import Path
import numpy as np
from PIL import Image
DT={5121:"u1",5123:"<u2",5125:"<u4",5126:"<f4"};W={"SCALAR":1,"VEC2":2,"VEC3":3,"VEC4":4}
DIMS={'BLD-000033':(2.44373274,2.19609289,2.29999995),'WTR-000069':(3.11999989,1.46500002,.53500003),'WTR-000070':(1.98000002,1.85854371,1.006)}
GROUPS={'BLD-000033':{'Body','Bucket'},'WTR-000069':{'Body'},'WTR-000070':{'Body','Rotor'}}
CAPS={'R0':(16000,512),'R1':(7500,256),'R2':(2400,128)}
def matrix(n):
 if 'matrix' in n:return np.array(n['matrix'],float).reshape(4,4).T
 x,y,z,w=n.get('rotation',[0,0,0,1]);r=np.array([[1-2*(y*y+z*z),2*(x*y-z*w),2*(x*z+y*w)],[2*(x*y+z*w),1-2*(x*x+z*z),2*(y*z-x*w)],[2*(x*z-y*w),2*(y*z+x*w),1-2*(x*x+y*y)]])
 m=np.eye(4);m[:3,:3]=r@np.diag(n.get('scale',[1,1,1]));m[:3,3]=n.get('translation',[0,0,0]);return m
def read(p):
 b=p.read_bytes();assert struct.unpack_from('<4sII',b)==(b'glTF',2,len(b))
 n,t=struct.unpack_from('<II',b,12);assert t==0x4e4f534a;j=json.loads(b[20:20+n]);start=20+n;bs,bt=struct.unpack_from('<II',b,start);assert bt==0x004e4942;buf=memoryview(b)[start+8:start+8+bs]
 def acc(i):
  a=j['accessors'][i];v=j['bufferViews'][a['bufferView']];dt=np.dtype(DT[a['componentType']]);w=W[a['type']]
  return np.ndarray((a['count'],w),dtype=dt,buffer=buf,offset=v.get('byteOffset',0)+a.get('byteOffset',0),strides=(v.get('byteStride',dt.itemsize*w),dt.itemsize))
 rec=json.loads(p.with_suffix('.json').read_text());primary=rec['id'];tier=rec['tier'];cap,texcap=CAPS[tier]
 tri=deg=0;lo=np.array([np.inf]*3);hi=-lo;groups={};surfaces={}
 def visit(i,parent):
  nonlocal tri,deg,lo,hi
  node=j['nodes'][i];m=parent@matrix(node);assert np.isfinite(m).all()
  if 'mesh' in node:
   extras=node.get('extras',{});g=extras['asset_group'];assert extras['canonical_visual_id']==primary and g not in groups
   local=[];world=[];surfaces[g]=[]
   for pr in j['meshes'][node['mesh']]['primitives']:
    pos=acc(pr['attributes']['POSITION']);idx=acc(pr['indices']).reshape(-1,3).astype(np.int64)
    assert np.isfinite(pos).all() and idx.min()>=0 and idx.max()<len(pos)
    out=pos@m[:3,:3].T+m[:3,3];lo=np.minimum(lo,out.min(0));hi=np.maximum(hi,out.max(0));local.append(pos);world.append(out)
    d=np.cross(out[idx[:,1]]-out[idx[:,0]],out[idx[:,2]]-out[idx[:,0]]);deg+=np.count_nonzero((d*d).sum(1)<1e-18);tri+=len(idx);surfaces[g].append(out[idx])
   pts=np.concatenate(world);lp=np.concatenate(local);groups[g]={'pivot':m[:3,3].tolist(),'bounds_min':pts.min(0).tolist(),'bounds_max':pts.max(0).tolist(),'local_min':lp.min(0).tolist(),'local_max':lp.max(0).tolist()}
   if g in rec['mechanism_centers']:
    v=rec['mechanism_centers'][g];expected=np.array([v[0],v[2],-v[1]])
    assert np.max(np.abs(m[:3,3]-expected))<.001,(p,g,m[:3,3],expected)
   if g=='Rotor':
    assert extras['rotation_axis_gltf']=='Z'
    assert max(abs(lp.min(0)[:2]+lp.max(0)[:2]))<.035,(p,g,lp.min(0),lp.max(0))
  for q in node.get('children',[]):visit(q,m)
 for i in j['scenes'][j.get('scene',0)]['nodes']:visit(i,np.eye(4))
 assert set(groups)==GROUPS[primary],(p,groups)
 dims=hi-lo;assert max(abs(dims-np.array(DIMS[primary])))<.004,(p,dims,DIMS[primary])
 assert abs(lo[1])<.001 and abs(lo[0]+hi[0])<.002 and abs(lo[2]+hi[2])<.002,(p,lo,hi)
 assert 0<tri<=cap and tri==rec['triangles'] and deg==0,(p,tri,rec['triangles'],deg)
 tex=[]
 for im in j.get('images',[]):
  v=j['bufferViews'][im['bufferView']];off=v.get('byteOffset',0);length=v['byteLength'];pic=Image.open(io.BytesIO(buf[off:off+length]));tex.append(pic.size)
 maxpx=max(max(v) for v in tex);assert maxpx<=texcap
 normals=sum('normalTexture' in t for t in j.get('materials',[]));rough=sum('metallicRoughnessTexture' in t.get('pbrMetallicRoughness',{}) for t in j.get('materials',[]));assert normals==rough and normals>=2
 def hit(x,z,g):
  f=np.concatenate(surfaces[g]);a,bv,cv=f[:,0],f[:,1],f[:,2];v=bv-a;w=cv-a;den=v[:,0]*w[:,2]-v[:,2]*w[:,0];valid=np.abs(den)>1e-12
  with np.errstate(divide='ignore',invalid='ignore'):
   u=((x-a[:,0])*w[:,2]-(z-a[:,2])*w[:,0])/den;t=(v[:,0]*(z-a[:,2])-v[:,2]*(x-a[:,0]))/den
  u=np.where(valid,u,0);t=np.where(valid,t,0);mask=valid&(u>=-1e-6)&(t>=-1e-6)&(u+t<=1.000001);h=a[:,1]+u*v[:,1]+t*w[:,1]
  assert mask.any(),(p,x,z);return float(h[mask].max())
 rays={}
 if primary=='BLD-000033':
  # Deep open central well, separate physical rim, and actual hollow bucket.
  rays['open_cavity']=[hit(.3,.32,'Body'),hit(-.3,-.30,'Body')]
  assert max(rays['open_cavity'])<.18,(p,rays)
  rays['coping']=[hit(.50,.71,'Body'),hit(-.62,-.61,'Body')]
  assert min(rays['coping'])>.65,(p,rays)
  cp=groups['Bucket']['pivot'];rays['bucket_floor']=[hit(cp[0]+.065,cp[2]+.04,'Bucket'),hit(cp[0]-.05,cp[2]-.045,'Bucket')]
  assert max(rays['bucket_floor'])<cp[1]+.14,(p,rays)
 elif primary=='WTR-000069':
  rays['open_flume_channel']=[hit(x,0,'Body') for x in (-1.2,-.3,1.2)]
  assert min(rays['open_flume_channel'])>1.13 and max(rays['open_flume_channel'])<1.40,(p,rays)
 else:
  # water trough only, no consumption, physics or animated generation fabricated
  rays['open_trough']=[hit(x,.30,'Body') for x in (-.4,0,.40)]
  assert max(rays['open_trough'])<.30,(p,rays)
 return dict(id=primary,tier=tier,triangles=tri,degenerate_triangles=int(deg),bytes=len(b),sha256=hashlib.sha256(b).hexdigest(),dimensions_m=dims.tolist(),bounds_min=lo.tolist(),bounds_max=hi.tolist(),groups=groups,vertical_ray_heights_m=rays,max_texture_px=maxpx,normal_materials=normals,rough_materials=rough)
if __name__=='__main__':
 root=Path(__file__).resolve().parent;reports=[read(p) for p in sorted((root/'candidates').glob('*_FP_WATER_R?.glb'))];assert len(reports)==9
 for id in DIMS:
  counts=[next(x['triangles'] for x in reports if x['id']==id and x['tier']==t) for t in CAPS];assert counts[0]>counts[1]>counts[2],counts
 (root/'water_binary_qa.json').write_text(json.dumps(reports,indent=2)+'\n');print('WATER_BINARY_QA 9 failures=0')
 for r in reports:print(r['id'],r['tier'],r['triangles'],r['bytes'],r['vertical_ray_heights_m'])
