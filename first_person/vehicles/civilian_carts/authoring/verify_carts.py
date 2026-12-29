"""Validate actual binary geometry, source dimensions, pivots, cap and usable cargo floor."""
import json,math,struct,hashlib,io
from pathlib import Path
import numpy as np
from PIL import Image
DT={5121:"u1",5123:"<u2",5125:"<u4",5126:"<f4"};W={"SCALAR":1,"VEC2":2,"VEC3":3,"VEC4":4}
DIMS={'VEH-000006':(1.80909628,.98999998,1.29439998),'VEH-000020':(2.60950005,1.31000006,1.51999998)}
CAPS={'R0':(16000,512),'R1':(7500,256),'R2':(1000,128)}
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
 tri=deg=0;lo=np.array([np.inf]*3);hi=-lo;groups={};surfaces=[]
 def visit(i,parent):
  nonlocal tri,deg,lo,hi
  node=j['nodes'][i];m=parent@matrix(node);assert np.isfinite(m).all()
  if 'mesh' in node:
   extras=node.get('extras',{});g=extras['cart_group'];assert extras['canonical_visual_id']==primary and g not in groups
   local=[];world=[]
   for pr in j['meshes'][node['mesh']]['primitives']:
    pos=acc(pr['attributes']['POSITION']);idx=acc(pr['indices']).reshape(-1,3).astype(np.int64)
    assert np.isfinite(pos).all() and idx.min()>=0 and idx.max()<len(pos)
    out=pos@m[:3,:3].T+m[:3,3];lo=np.minimum(lo,out.min(0));hi=np.maximum(hi,out.max(0));local.append(pos);world.append(out)
    d=np.cross(out[idx[:,1]]-out[idx[:,0]],out[idx[:,2]]-out[idx[:,0]]);deg+=np.count_nonzero((d*d).sum(1)<1e-18);tri+=len(idx);surfaces.append(out[idx])
   pts=np.concatenate(world);lp=np.concatenate(local);groups[g]={'pivot':m[:3,3].tolist(),'bounds_min':pts.min(0).tolist(),'bounds_max':pts.max(0).tolist(),'local_min':lp.min(0).tolist(),'local_max':lp.max(0).tolist()}
   if g!='Body':
    assert extras['rotation_axis_gltf']=='Z' and extras['rotation_axis_blender']=='Y'
    v=rec['wheel_centers'][g];expected=np.array([v[0],v[2],-v[1]])
    assert np.max(np.abs(m[:3,3]-expected))<.001,(p,g,m[:3,3],expected)
    # wheel mesh is centered about its axle in X and vertical Y, not about vehicle origin
    assert np.max(np.abs(lp.min(0)[:2]+lp.max(0)[:2]))<.018,(p,g,lp.min(0),lp.max(0))
  for q in node.get('children',[]):visit(q,m)
 for i in j['scenes'][j.get('scene',0)]['nodes']:visit(i,np.eye(4))
 assert set(groups)=={'Body','Wheel_L','Wheel_R'},(p,groups)
 dims=hi-lo;assert max(abs(dims-np.array(DIMS[primary])))<.003,(p,dims,DIMS[primary])
 assert abs(lo[1])<.001 and abs(lo[0]+hi[0])<.002 and abs(lo[2]+hi[2])<.002,(p,lo,hi)
 assert 0<tri<=cap and tri==rec['triangles'] and deg==0,(p,tri,rec['triangles'],deg)
 tex=[]
 for im in j.get('images',[]):
  v=j['bufferViews'][im['bufferView']];off=v.get('byteOffset',0);length=v['byteLength'];pic=Image.open(io.BytesIO(buf[off:off+length]));tex.append(pic.size)
 maxpx=max(max(v) for v in tex);assert maxpx<=texcap
 normals=sum('normalTexture' in t for t in j.get('materials',[]));rough=sum('metallicRoughnessTexture' in t.get('pbrMetallicRoughness',{}) for t in j.get('materials',[]));assert normals==rough==3,(p,normals,rough)
 # Three downward rays show the actual open plank-bed surface below walls. Work in cart X/Z (GLB Y-up).
 f=np.concatenate(surfaces);a,bv,cv=f[:,0],f[:,1],f[:,2];v=bv-a;w=cv-a;den=v[:,0]*w[:,2]-v[:,2]*w[:,0];valid=np.abs(den)>1e-12
 def hit(x,z):
  with np.errstate(divide='ignore',invalid='ignore'):
   u=((x-a[:,0])*w[:,2]-(z-a[:,2])*w[:,0])/den;t=(v[:,0]*(z-a[:,2])-v[:,2]*(x-a[:,0]))/den
  u=np.where(valid,u,0);t=np.where(valid,t,0);mask=valid&(u>=-1e-6)&(t>=-1e-6)&(u+t<=1.000001);h=a[:,1]+u*v[:,1]+t*w[:,1]
  assert mask.any(),(p,x,z);return float(h[mask].max())
 bedx=-.31 if primary=='VEH-000006' else -.40
 rays=[hit(bedx,-.12),hit(bedx+.18,.11),hit(bedx-.17,-.22)]
 assert max(rays)<dims[1]*.77 and min(rays)>dims[1]*.35,(p,rays)
 return dict(id=primary,tier=tier,triangles=tri,degenerate_triangles=int(deg),bytes=len(b),sha256=hashlib.sha256(b).hexdigest(),dimensions_m=dims.tolist(),bounds_min=lo.tolist(),bounds_max=hi.tolist(),groups=groups,cargo_floor_ray_y_m=rays,max_texture_px=maxpx,normal_materials=normals,rough_materials=rough)
if __name__=='__main__':
 root=Path(__file__).resolve().parent;reports=[read(p) for p in sorted((root/'candidates').glob('*_FP_CART_R?.glb'))];assert len(reports)==6
 for id in DIMS:
  counts=[next(x['triangles'] for x in reports if x['id']==id and x['tier']==t) for t in CAPS];assert counts[0]>counts[1]>counts[2],counts
 (root/'cart_binary_qa.json').write_text(json.dumps(reports,indent=2)+'\n');print('CART_BINARY_QA 6 failures=0')
 for r in reports:print(r['id'],r['tier'],r['triangles'],r['bytes'],r['cargo_floor_ray_y_m'])
