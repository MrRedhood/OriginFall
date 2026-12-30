"""Actual GLB geometry, original source bounds, exterior roof and doorway rays."""
import json,struct,hashlib,io
from pathlib import Path
import numpy as np
from PIL import Image
DT={5121:"u1",5123:"<u2",5125:"<u4",5126:"<f4"};W={"SCALAR":1,"VEC2":2,"VEC3":3,"VEC4":4}
DIMS={'BLD-000021':(1.96,2.024642,1.75),'BLD-000118':(4.4788084,3.2045081,4.4793711),'HUT-000101':(.6754671,.8842369,.649175),'VEH-000004':(1.86,.42,.685)}
CAPS={'R0':(22000,512),'R1':(10000,256),'R2':(3200,128)}
def matrix(n):
 if 'matrix' in n:return np.array(n['matrix'],float).reshape(4,4).T
 x,y,z,w=n.get('rotation',[0,0,0,1]);r=np.array([[1-2*(y*y+z*z),2*(x*y-z*w),2*(x*z+y*w)],[2*(x*y+z*w),1-2*(x*x+z*z),2*(y*z-x*w)],[2*(x*z-y*w),2*(y*z+x*w),1-2*(x*x+y*y)]])
 m=np.eye(4);m[:3,:3]=r@np.diag(n.get('scale',[1,1,1]));m[:3,3]=n.get('translation',[0,0,0]);return m
def read(p):
 b=p.read_bytes();assert struct.unpack_from('<4sII',b)==(b'glTF',2,len(b));n,t=struct.unpack_from('<II',b,12);assert t==0x4e4f534a;j=json.loads(b[20:20+n]);start=20+n;bs,bt=struct.unpack_from('<II',b,start);assert bt==0x004e4942;buf=memoryview(b)[start+8:start+8+bs]
 def acc(i):
  a=j['accessors'][i];v=j['bufferViews'][a['bufferView']];dt=np.dtype(DT[a['componentType']]);w=W[a['type']]
  return np.ndarray((a['count'],w),dtype=dt,buffer=buf,offset=v.get('byteOffset',0)+a.get('byteOffset',0),strides=(v.get('byteStride',dt.itemsize*w),dt.itemsize))
 rec=json.loads(p.with_suffix('.json').read_text());primary=rec['id'];tier=rec['tier'];cap,texcap=CAPS[tier]
 tri=deg=nodes=0;lo=np.array([np.inf]*3);hi=-lo;surfaces=[]
 def visit(i,parent):
  nonlocal tri,deg,nodes,lo,hi
  node=j['nodes'][i];m=parent@matrix(node);assert np.isfinite(m).all()
  if 'mesh' in node:
   nodes+=1;extras=node.get('extras',{});assert extras['canonical_visual_id']==primary and extras['exterior_only']
   for pr in j['meshes'][node['mesh']]['primitives']:
    pos=acc(pr['attributes']['POSITION']);idx=acc(pr['indices']).reshape(-1,3).astype(np.int64);assert np.isfinite(pos).all() and idx.min()>=0 and idx.max()<len(pos)
    out=pos@m[:3,:3].T+m[:3,3];lo=np.minimum(lo,out.min(0));hi=np.maximum(hi,out.max(0));d=np.cross(out[idx[:,1]]-out[idx[:,0]],out[idx[:,2]]-out[idx[:,0]]);deg+=np.count_nonzero((d*d).sum(1)<1e-18);tri+=len(idx);surfaces.append(out[idx])
  for q in node.get('children',[]):visit(q,m)
 for i in j['scenes'][j.get('scene',0)]['nodes']:visit(i,np.eye(4))
 assert nodes==1,(p,nodes)
 dims=hi-lo;assert max(abs(dims-np.array(DIMS[primary])))<.005,(p,dims,DIMS[primary]);assert abs(lo[1])<.001 and abs(lo[0]+hi[0])<.002 and abs(lo[2]+hi[2])<.002,(p,lo,hi)
 assert 0<tri<=cap and tri==rec['triangles'] and deg==0,(p,tri,rec['triangles'],deg)
 images=[]
 for im in j.get('images',[]):
  v=j['bufferViews'][im['bufferView']];off=v.get('byteOffset',0);length=v['byteLength'];images.append(Image.open(io.BytesIO(buf[off:off+length])).copy())
 maxpx=max(max(im.size) for im in images);assert maxpx<=texcap
 normals=sum('normalTexture' in t for t in j.get('materials',[]));rough=sum('metallicRoughnessTexture' in t.get('pbrMetallicRoughness',{}) for t in j.get('materials',[]));assert normals==rough and normals>=2
 f=np.concatenate(surfaces)
 def hit(u0,u1,axes):
  i,j,k=axes;a,bv,cv=f[:,0],f[:,1],f[:,2];v=bv-a;w=cv-a;den=v[:,i]*w[:,j]-v[:,j]*w[:,i];valid=np.abs(den)>1e-12
  with np.errstate(divide='ignore',invalid='ignore'):
   u=((u0-a[:,i])*w[:,j]-(u1-a[:,j])*w[:,i])/den;t=(v[:,i]*(u1-a[:,j])-v[:,j]*(u0-a[:,i]))/den
  u=np.where(valid,u,0);t=np.where(valid,t,0);mask=valid&(u>=-1e-6)&(t>=-1e-6)&(u+t<=1.000001);h=a[:,k]+u*v[:,k]+t*w[:,k]
  assert mask.any(),(p,u0,u1,axes);return float(h[mask].max())
 rays={}
 if primary=='BLD-000021':
  # Roof and all six source basket tops beneath it. Restrict rays to actual
  # geometry between raised platform and roof; no counted metadata alone.
  rays['roof_near_far']=[hit(0,.65,(0,2,1)),hit(0,-.65,(0,2,1))]
  assert max(rays['roof_near_far'])>1.8
  f=f[(f[:,:,1].max(1)<1.6)&(f[:,:,1].min(1)>.88)]
  rays['six_lids']=[hit(x,z,(0,2,1)) for x in (-.52,-.01,.50) for z in (.35,-.34)]
  assert min(rays['six_lids'])>1.15 and max(rays['six_lids'])<1.55,(p,rays)
 elif primary=='BLD-000118':
  rays['canopy_apex']=hit(0,0,(0,2,1));assert rays['canopy_apex']>3.
  f=f[f[:,:,1].max(1)<.91]
  rays['four_open_bottoms']=[hit(x,z,(0,2,1)) for x,z in ((.72,1.17),(0,1.37),(-.72,1.17),(-1.22,.62))]
  assert max(rays['four_open_bottoms'])<.18,(p,rays)
 elif primary=='HUT-000101':
  rays['closed_lid']=[hit(x,z,(0,2,1)) for x,z in ((0,0),(.1,0),(-.1,0),(0,.1),(0,-.1))]
  assert min(rays['closed_lid'])>.77,(p,rays)
 else:
  rays['open_tray_floor']=hit(0,0,(0,2,1));rays['upper_rim']=hit(0,.285,(0,2,1))
  assert rays['open_tray_floor']<.23 and rays['upper_rim']>.32,(p,rays)
 return dict(id=primary,tier=tier,triangles=tri,degenerate_triangles=int(deg),bytes=len(b),sha256=hashlib.sha256(b).hexdigest(),dimensions_m=dims.tolist(),bounds_min=lo.tolist(),bounds_max=hi.tolist(),max_texture_px=maxpx,normal_materials=normals,rough_materials=rough,exterior_only=True,physical_basket_count=rec['physical_basket_count'],actual_geometry_rays=rays)
if __name__=='__main__':
 root=Path(__file__).resolve().parent;reports=[read(p) for p in sorted((root/'candidates').glob('*_FP_STORAGE_R?.glb'))];assert len(reports)==12
 for id in DIMS:
  counts=[next(x['triangles'] for x in reports if x['id']==id and x['tier']==t) for t in CAPS];assert counts[0]>counts[1]>counts[2],counts
 (root/'storage_binary_qa.json').write_text(json.dumps(reports,indent=2)+'\n');print('STORAGE_BINARY_QA 12 failures=0')
 for r in reports:print(r['id'],r['tier'],r['triangles'],r['bytes'],r['actual_geometry_rays'])
