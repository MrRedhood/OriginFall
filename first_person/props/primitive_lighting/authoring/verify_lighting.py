"""Actual binary shape, lit/off body equality, emit-only state and texture audit."""
import json,struct,hashlib,io
from pathlib import Path
import numpy as np
from PIL import Image
DT={5121:'u1',5123:'<u2',5125:'<u4',5126:'<f4'};W={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}
CAPS={'R0':(4800,512),'R1':(1550,256),'R2':(650,128)}
EXPECTED={'LGT-000007':([-.162500918,0,-.158],[.162500918,.42397642,.158]),
'LGT-000008':([-.112,0,-.0896],[.112,.07879038,.0896]),
'LGT-000009':([-.105553828,0,-.08588],[.105553828,.056561336,.073707953]),
'LGT-000013':([-.085,0,-.085],[.136381656,.075992894,.085]),
'LGT-000014':([-.135568798,0,-.05822],[.148857504,.152187021,.05822])}
LIT_HI={'LGT-000007':[.162500918,.42397642,.158],'LGT-000008':[.112,.153,.0896],'LGT-000009':[.105553828,.12244,.073707953],'LGT-000013':[.149187729,.1378173534,.085],'LGT-000014':[.169831187,.161605373,.05822]}
def matrix(n):
 if 'matrix' in n:return np.array(n['matrix'],float).reshape(4,4).T
 x,y,z,w=n.get('rotation',[0,0,0,1]);r=np.array([[1-2*(y*y+z*z),2*(x*y-z*w),2*(x*z+y*w)],[2*(x*y+z*w),1-2*(x*x+z*z),2*(y*z-x*w)],[2*(x*z-y*w),2*(y*z+x*w),1-2*(x*x+y*y)]])
 m=np.eye(4);m[:3,:3]=r@np.diag(n.get('scale',[1,1,1]));m[:3,3]=n.get('translation',[0,0,0]);return m
def canonical_tri_hash(tris):
 # Triangle geometry independent of material grouping, export index ordering,
 # duplicated UV seam vertices and face winding.
 q=np.rint(tris.astype(np.float64)*1e7).astype(np.int64)
 rows=[]
 for tri in q:
  flat=np.array(sorted(tuple(v) for v in tri),dtype='<i8').reshape(-1);rows.append(tuple(flat))
 return hashlib.sha256(np.array(sorted(rows),dtype='<i8').tobytes()).hexdigest()
def components(tris):
 p=np.rint(tris.reshape(-1,3)*1e7).astype(np.int64);coords,inv=np.unique(p,axis=0,return_inverse=True);par=np.arange(len(coords))
 def find(a):
  while par[a]!=a:par[a]=par[par[a]];a=par[a]
  return a
 for a,b,c in inv.reshape(-1,3):
  for u,v in ((a,b),(a,c)):
   a0=find(u);b0=find(v)
   if a0!=b0:par[b0]=a0
 return len({find(k) for k in range(len(coords))})
def inspect(p):
 b=p.read_bytes();assert struct.unpack_from('<4sII',b)==(b'glTF',2,len(b));n,t=struct.unpack_from('<II',b,12);assert t==0x4e4f534a;j=json.loads(b[20:20+n]);off=20+n;bs,bt=struct.unpack_from('<II',b,off);assert bt==0x004e4942;buf=memoryview(b)[off+8:off+8+bs]
 rec=json.loads(p.with_suffix('.json').read_text());id,tier,state=rec['id'],rec['tier'],rec['state'];cap,texcap=CAPS[tier]
 assert not j.get('skins') and not j.get('animations') and 'KHR_lights_punctual' not in j.get('extensionsUsed',[])
 def acc(i):
  a=j['accessors'][i];v=j['bufferViews'][a['bufferView']];d=np.dtype(DT[a['componentType']]);w=W[a['type']]
  return np.ndarray((a['count'],w),dtype=d,buffer=buf,offset=v.get('byteOffset',0)+a.get('byteOffset',0),strides=(v.get('byteStride',d.itemsize*w),d.itemsize))
 tri=deg=nodes=0;body=[];alltri=[];emit=[];normals=rough=0
 def visit(idx,parent):
  nonlocal tri,deg,nodes
  node=j['nodes'][idx];M=parent@matrix(node);assert np.isfinite(M).all()
  if 'mesh' in node:
   nodes+=1;ex=node.get('extras',{});assert ex['canonical_visual_id']==id and ex['state']==state and ex['tier']==tier and ex['exterior_only']
   role=ex['role'];assert role in ('body','decorative_flame')
   for pr in j['meshes'][node['mesh']]['primitives']:
    a=pr['attributes'];pos=acc(a['POSITION']);assert 'TEXCOORD_0' in a
    ix=acc(pr['indices']).reshape(-1,3).astype(np.int64);assert ix.min()>=0 and ix.max()<len(pos)
    out=pos.astype(np.float64)@M[:3,:3].T+M[:3,3]
    assert np.isfinite(out).all()
    f=out[ix];d=np.cross(f[:,1]-f[:,0],f[:,2]-f[:,0]);deg+=np.count_nonzero((d*d).sum(1)<1e-20);tri+=len(ix);alltri.append(f)
    if role=='body':body.append(f)
    mat=j['materials'][pr['material']]
    if np.max(mat.get('emissiveFactor',[0,0,0]))>1e-6:
     assert state=='lit';emit.append(f)
  for k in node.get('children',[]):visit(k,M)
 for i in j['scenes'][j.get('scene',0)]['nodes']:visit(i,np.eye(4))
 assert 0<tri<=cap and tri==rec['triangles'] and deg==0,(p,tri,cap,deg,rec)
 assert nodes==(1 if state=='off' or id=='LGT-000007' else 2),(p,nodes)
 bt=np.concatenate(body);f=np.concatenate(alltri);lo=bt.reshape(-1,3).min(0);hi=bt.reshape(-1,3).max(0)
 assert np.max(abs(lo-np.array(EXPECTED[id][0])))<.0008 and np.max(abs(hi-np.array(EXPECTED[id][1])))<.0008,(p,lo,hi)
 all_hi=f.reshape(-1,3).max(0);all_lo=f.reshape(-1,3).min(0)
 if state=='lit':
  assert emit and np.max(abs(all_hi-np.array(LIT_HI[id])))<.0008,(p,all_hi,LIT_HI[id])
 else:assert not emit
 assert abs(all_lo[1])<.0001
 image_sizes=[];imagebytes=0
 for im in j.get('images',[]):
  view=j['bufferViews'][im['bufferView']];o=view.get('byteOffset',0);z=view['byteLength'];pic=Image.open(io.BytesIO(buf[o:o+z]));image_sizes.append(max(pic.size));imagebytes+=z
 assert image_sizes and max(image_sizes)<=texcap
 norms=sum('normalTexture' in m for m in j['materials']);roughs=sum('metallicRoughnessTexture' in m.get('pbrMetallicRoughness',{}) for m in j['materials'])
 assert norms>=2 and roughs>=2,(p,norms,roughs)
 # Actual body-cavity or lid surface check with vertical ray through mesh.
 def top(x,z):
  a,b,c=bt[:,0],bt[:,1],bt[:,2];v=b-a;w=c-a;den=v[:,0]*w[:,2]-v[:,2]*w[:,0];valid=abs(den)>1e-14
  with np.errstate(divide='ignore',invalid='ignore'):
   u=((x-a[:,0])*w[:,2]-(z-a[:,2])*w[:,0])/den;t=(v[:,0]*(z-a[:,2])-v[:,2]*(x-a[:,0]))/den
  u=np.where(valid,u,0);t=np.where(valid,t,0);mask=valid&(u>=-1e-6)&(t>=-1e-6)&(u+t<=1.000001);assert mask.any(),(p,x,z)
  return float((a[:,1]+u*v[:,1]+t*w[:,1])[mask].max())
 rays={}
 if id=='LGT-000007':
  rays['closed_lid_center_m']=top(.02,.02);assert rays['closed_lid_center_m']>.22
  if state=='lit':
   ec=components(np.concatenate(emit));assert 4<=ec<=8,(p,ec);rays['decorative_recess_panel_groups']=ec
 else:
  # Avoid wick overlapping the test center; actual inner cavity rises to rim.
  bcx=-.025 if id=='LGT-000014' else -.025 if id=='LGT-000013' else -.028
  rim_z=EXPECTED[id][1][2]*.80
  rays['cavity_height_m']=top(bcx,0);rays['rim_height_m']=top(bcx,rim_z)
  assert rays['rim_height_m']-rays['cavity_height_m']>.005,(p,rays)
 return dict(id=id,tier=tier,state=state,triangles=tri,degenerate_triangles=int(deg),bytes=len(b),sha256=hashlib.sha256(b).hexdigest(),body_geometry_hash=canonical_tri_hash(bt),body_bounds=[lo.tolist(),hi.tolist()],lit_bounds=[all_lo.tolist(),all_hi.tolist()],max_texture_px=max(image_sizes),embedded_texture_bytes=imagebytes,normal_materials=norms,rough_materials=roughs,emissive_surface_triangles=sum(len(k) for k in emit),dynamic_light_nodes=0,exterior_only=True,actual_geometry_rays=rays)
if __name__=='__main__':
 root=Path(__file__).resolve().parent;rows=[inspect(p) for p in sorted((root/'candidates').glob('*_FP_LIGHT_R?_*.glb'))];assert len(rows)==30
 for id in EXPECTED:
  for tier in CAPS:
   a,b=[next(x for x in rows if x['id']==id and x['tier']==tier and x['state']==s) for s in ('off','lit')]
   assert a['body_geometry_hash']==b['body_geometry_hash'],(id,tier,a['body_geometry_hash'],b['body_geometry_hash'])
   assert a['emissive_surface_triangles']==0 and b['emissive_surface_triangles']>0
  for state in ('off','lit'):
   counts=[next(x['triangles'] for x in rows if x['id']==id and x['tier']==tier and x['state']==state) for tier in CAPS]
   assert counts[0]>counts[1]>counts[2],(id,state,counts)
 (root/'lighting_binary_qa.json').write_text(json.dumps(rows,indent=2)+'\n')
 print('LIGHTING_BINARY_QA 30 files, 15 body geometry pairs, failures=0')
 for r in rows:print(r['id'],r['tier'],r['state'],r['triangles'],r['bytes'],r['actual_geometry_rays'])
