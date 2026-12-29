"""Verify real GLB topology, dimensions, independent pieces, mineral PBR maps."""
import json,struct,hashlib,io
from pathlib import Path
import numpy as np
from PIL import Image
DT={5121:"u1",5123:"<u2",5125:"<u4",5126:"<f4"};W={"SCALAR":1,"VEC2":2,"VEC3":3,"VEC4":4}
DIMS={'PRS-000122':(1.05208188,.41864401,1.01188758),'PRS-000129':(1.13639861,.39999999,1.00538647),'PRS-000130':(.83796322,.42252787,.76567611),'PRS-000131':(.98946965,.21658599,.63114464)}
PIECES={'PRS-000122':7,'PRS-000129':5,'PRS-000130':5,'PRS-000131':6}
CAPS={'R0':(9000,512),'R1':(3000,256),'R2':(1200,128)}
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
 tri=deg=nodes=0;lo=np.array([np.inf]*3);hi=-lo;surfaces=[]
 def visit(i,parent):
  nonlocal tri,deg,nodes,lo,hi
  node=j['nodes'][i];m=parent@matrix(node);assert np.isfinite(m).all()
  if 'mesh' in node:
   nodes+=1;extras=node.get('extras',{});assert extras['canonical_visual_id']==primary
   for pr in j['meshes'][node['mesh']]['primitives']:
    pos=acc(pr['attributes']['POSITION']);idx=acc(pr['indices']).reshape(-1,3).astype(np.int64)
    assert np.isfinite(pos).all() and idx.min()>=0 and idx.max()<len(pos)
    out=pos@m[:3,:3].T+m[:3,3];lo=np.minimum(lo,out.min(0));hi=np.maximum(hi,out.max(0));d=np.cross(out[idx[:,1]]-out[idx[:,0]],out[idx[:,2]]-out[idx[:,0]]);deg+=np.count_nonzero((d*d).sum(1)<1e-18);tri+=len(idx);surfaces.append(out[idx])
  for q in node.get('children',[]):visit(q,m)
 for i in j['scenes'][j.get('scene',0)]['nodes']:visit(i,np.eye(4))
 assert nodes==1,(p,nodes)
 dims=hi-lo;assert max(abs(dims-np.array(DIMS[primary])))<.003,(p,dims,DIMS[primary])
 assert abs(lo[1])<.001 and abs(lo[0]+hi[0])<.002 and abs(lo[2]+hi[2])<.002,(p,lo,hi)
 assert 0<tri<=cap and tri==rec['triangles'] and deg==0,(p,tri,rec['triangles'],deg)
 # Reconnect actual exported vertices across normal/UV seams, not just authoring metadata.
 f=np.concatenate(surfaces);key=np.round(f.reshape(-1,3)*1e5).astype(np.int64);unique,inv=np.unique(key,axis=0,return_inverse=True);parent=list(range(len(unique)))
 def find(k):
  while parent[k]!=k:parent[k]=parent[parent[k]];k=parent[k]
  return k
 for a,c,d in inv.reshape(-1,3):
  a=int(a);c=int(c);d=int(d);parent[find(c)]=find(a);parent[find(d)]=find(a)
 counts={}
 for a in range(len(parent)):
  k=find(a);counts[k]=counts.get(k,0)+1
 assert len(counts)==PIECES[primary],(p,len(counts),sorted(counts.values()))
 images=[]
 for im in j.get('images',[]):
  v=j['bufferViews'][im['bufferView']];off=v.get('byteOffset',0);length=v['byteLength'];pic=Image.open(io.BytesIO(buf[off:off+length]));images.append(pic.copy())
 maxpx=max(max(im.size) for im in images);assert maxpx<=texcap
 mats=j['materials'];assert len(mats)==1 and 'normalTexture' in mats[0] and 'metallicRoughnessTexture' in mats[0]['pbrMetallicRoughness']
 pbr=mats[0]['pbrMetallicRoughness'];assert pbr.get('metallicFactor',1)==0
 def tex(t):return np.asarray(images[j['textures'][t['index']]['source']].convert('RGB'),dtype=float)
 albedo=tex(pbr['baseColorTexture']);rough=tex(pbr['metallicRoughnessTexture'])[:,:,1];assert albedo.std()>4 and rough.std()>1
 normal=tex(mats[0]['normalTexture']);assert normal[:,:,0].std()>.6 and normal[:,:,1].std()>.6
 return dict(id=primary,tier=tier,triangles=tri,degenerate_triangles=int(deg),bytes=len(b),sha256=hashlib.sha256(b).hexdigest(),dimensions_m=dims.tolist(),bounds_min=lo.tolist(),bounds_max=hi.tolist(),actual_connected_pieces=len(counts),piece_vertex_counts=sorted(counts.values()),max_texture_px=maxpx,albedo_rgb_mean=albedo.mean(axis=(0,1)).tolist(),albedo_std=float(albedo.std()),roughness_mean=float(rough.mean()/255),normal_xy_std=[float(normal[:,:,i].std()) for i in range(2)])
if __name__=='__main__':
 root=Path(__file__).resolve().parent;reports=[read(p) for p in sorted((root/'candidates').glob('*_FP_GEO_R?.glb'))];assert len(reports)==12
 for id in DIMS:
  counts=[next(x['triangles'] for x in reports if x['id']==id and x['tier']==t) for t in CAPS];assert counts[0]>counts[1]>counts[2],counts
 for tier in CAPS:
  a=[next(x for x in reports if x['id']==id and x['tier']==tier) for id in DIMS]
  lum=[sum(x['albedo_rgb_mean'])/3 for x in a];assert lum[0]>lum[1]>lum[2]>lum[3],lum
  assert a[3]['roughness_mean']+.25<min(x['roughness_mean'] for x in a[:3]),a
 (root/'geology_binary_qa.json').write_text(json.dumps(reports,indent=2)+'\n');print('GEO_BINARY_QA 12 failures=0')
 for r in reports:print(r['id'],r['tier'],r['triangles'],r['bytes'],r['actual_connected_pieces'],[round(x,1) for x in r['albedo_rgb_mean']],round(r['roughness_mean'],3))
