"""Validate exact juvenile mobile GLBs against their original adult skin/clip lineage.
No external art, no physical-device benchmark claim.
"""
from pathlib import Path
import sys,json,struct,hashlib,shutil
import numpy as np
ROOT=Path(__file__).resolve().parent
CAT={
'cattle':('PAN-000026','Cattle','CattleCalf'),'waterbuffalo':('PAN-000027','WaterBuffalo','BuffaloCalf'),
'sheep':('PAN-000051','Sheep','Lamb'),'domesticgoat':('PAN-000052','DomesticGoat','GoatKid'),
'pig':('PAN-000053','Pig','Piglet'),'horse':('PAN-000023','Horse','Foal'),'donkey':('PAN-000024','Donkey','DonkeyFoal'),
'dog':('PAN-000049','DomesticDog','Puppy'),'cat':('PAN-000050','DomesticCat','Kitten')}
def parse(path):
 b=path.read_bytes();assert b[:4]==b'glTF' and struct.unpack_from('<I',b,8)[0]==len(b)
 n,t=struct.unpack_from('<II',b,12);assert t==0x4E4F534A
 d=json.loads(b[20:20+n]);o=20+n;l,t=struct.unpack_from('<II',b,o);assert t==0x004E4942;buf=b[o+8:o+8+l];assert len(buf)==l
 def access(i):
  a=d['accessors'][i];v=d['bufferViews'][a['bufferView']];offset=v.get('byteOffset',0)+a.get('byteOffset',0)
  typ={5120:'i1',5121:'u1',5122:'<i2',5123:'<u2',5125:'<u4',5126:'<f4'}[a['componentType']]
  n={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[a['type']]
  return np.ndarray((a['count'],n),dtype=typ,buffer=buf,offset=offset,strides=(v.get('byteStride',n*np.dtype(typ).itemsize),np.dtype(typ).itemsize))
 return d,access
def h(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def validate(key):
 adult,title,stem=CAT[key];aid='JUV-'+adult
 src=ROOT.parent/'priority_animals'/key/'rigged'/(title+'_mobile.glb')
 dest=ROOT/'delivery'/'assets'/'runtime'/'fauna'/(stem+'_mobile.glb')
 au,aa=parse(src); d,ac=parse(dest)
 assert len(au['skins'])==len(d['skins'])==1
 aj=au['skins'][0]['joints'];dj=d['skins'][0]['joints']
 assert len(aj)==len(dj)<=35
 an={au['nodes'][i]['name']:i for i in aj};dn={d['nodes'][i]['name']:i for i in dj};assert an.keys()==dn.keys()
 def parent(data,j):
  names={i:data['nodes'][i]['name'] for i in j}; rel={name:None for name in names.values()}
  for i in j:
   for c in data['nodes'][i].get('children',[]):
    if c in names:rel[names[c]]=names[i]
  return rel
 assert parent(au,aj)==parent(d,dj)
 src_ibm=aa(au['skins'][0]['inverseBindMatrices']);dst_ibm=ac(d['skins'][0]['inverseBindMatrices'])
 assert np.isfinite(dst_ibm).all() and not np.allclose(src_ibm,dst_ibm)
 # Inverse-bind matrices encode the actual exported rest skeleton. Compare
 # named parent/child joint offsets independently of overall bounding boxes.
 def joint_positions(nodes,joints,matrices):
  return {nodes[i]['name']:np.linalg.inv(matrices[n].reshape(4,4,order='F'))[:3,3] for n,i in enumerate(joints)}
 old_j=joint_positions(au['nodes'],aj,src_ibm);new_j=joint_positions(d['nodes'],dj,dst_ibm)
 segment_ratios={}
 for child,par in parent(au,aj).items():
  if par is None:continue
  a=float(np.linalg.norm(old_j[child]-old_j[par])); b=float(np.linalg.norm(new_j[child]-new_j[par]))
  if a>1e-5:segment_ratios[child]=b/a
 assert len(segment_ratios)>=10 and max(segment_ratios.values())-min(segment_ratios.values())>.075,segment_ratios
 am={n['name'].split('_')[-1]:n for n in au['nodes'] if 'mesh' in n};dm={n['name'].split('_')[-1]:n for n in d['nodes'] if 'mesh' in n}
 assert set(am)==set(dm)=={'R0','R1'}
 tier=[]
 for lod in ['R0','R1']:
  n=dm[lod];assert n['name']==aid+'_'+lod and n.get('skin')==0
  m=d['meshes'][n['mesh']];assert len(m['primitives'])==1
  pr=m['primitives'][0];a=pr['attributes'];pos=ac(a['POSITION']);idx=ac(pr['indices']).reshape(-1);w=ac(a['WEIGHTS_0']);joint=ac(a['JOINTS_0']);normal=ac(a['NORMAL']);uv=ac(a['TEXCOORD_0'])
  assert all(np.isfinite(x).all() for x in [pos,w,normal,uv]);assert idx.size%3==0 and idx.max()<len(pos) and joint.max()<len(dj)
  if d['accessors'][a['WEIGHTS_0']]['componentType']!=5126:w=w/(255 if w.dtype==np.uint8 else 65535)
  assert np.allclose(w.sum(1),1,atol=.003)
  tris=pos[idx.reshape(-1,3)];areas=np.linalg.norm(np.cross(tris[:,1]-tris[:,0],tris[:,2]-tris[:,0]),axis=1)
  assert float(areas.min())>1e-12,(key,lod,'degenerate triangle',float(areas.min()))
  ntri=len(idx)//3;assert ntri<= (1500 if lod=='R0' else 500),ntri
  amesh=au['meshes'][am[lod]['mesh']]['primitives'][0];ap=aa(amesh['attributes']['POSITION'])
  # independent axis ratios distinguish actual anatomical reproportioning from
  # a scaled adult. Skin bind matrices also changed; no object-scale trick.
  ratio=(np.ptp(pos,axis=0)/np.ptp(ap,axis=0))
  assert np.all(ratio<.92),(key,lod,ratio)
  # Similar overall box ratios may occur when shortening horns while keeping
  # disproportionately long limbs. Compare both normalized geometry point
  # sets, independent of exporter index order or split UV/normal vertices.
  def normalize(v):
   return (v-(v.min(0)+v.max(0))/2)/np.ptp(v,axis=0).max()
  oldp=normalize(ap);newp=normalize(pos)
  def distances(a,b):
   return np.concatenate([np.sqrt(np.min(np.sum((a[i:i+64,None,:]-b[None,:,:])**2,axis=2),axis=1)) for i in range(0,len(a),64)])
  diff=np.hstack([distances(oldp,newp),distances(newp,oldp)])
  assert float(diff.max())>.025 and float(diff.mean())>.004,(key,lod,float(diff.max()),float(diff.mean()))
  assert np.isclose(np.array(n.get('scale',[1,1,1])),1).all()
  tier.append({'node':n['name'],'triangles':ntri,'vertices':int(len(pos)),'min_double_triangle_area':float(areas.min()),'bounds_m':[pos.min(0).tolist(),pos.max(0).tolist()],
               'juvenile_adult_extent_ratio_xyz':ratio.tolist(),'normalized_shape_distance_mean':float(diff.mean()),'normalized_shape_distance_max':float(diff.max()),'mesh_sha256':hashlib.sha256(pos.tobytes()+idx.tobytes()).hexdigest()})
 aclips={x['name'] for x in au['animations']};clips={}
 for anim in d['animations']:
  duration=0;moving=0
  assert anim['channels']
  for s in anim['samplers']:
   t=ac(s['input']);v=ac(s['output']);assert np.isfinite(t).all() and np.isfinite(v).all() and np.all(np.diff(t.reshape(-1))>0)
   duration=max(duration,float(t.max()))
   if len(v)>1:moving+=int(np.any(np.ptp(v,axis=0)>1e-5))
  assert duration>0 and moving>0,(key,anim['name']);clips[anim['name']]={'duration_seconds':duration,'moving_tracks':moving}
 assert set(clips)==aclips,(key,aclips-set(clips),set(clips)-aclips)
 assert len(d['materials'])==2 and len(d['images'])==4
 assert all('bufferView' in image for image in d['images'])
 report={'id':aid,'adult_id':adult,'runtime_path':'assets/runtime/fauna/'+dest.name,'sha256':h(dest),'adult_runtime_sha256':h(src),
   'lods':tier,'bone_names':list(dn),'bone_parents':parent(d,dj),'bone_count':len(dj),'bone_segment_length_ratios':segment_ratios,'clips':clips,
   'materials':len(d['materials']),'embedded_images':len(d['images']),'runtime_bytes':dest.stat().st_size,
   'status':'GLB_VALIDATED','limits':'Static geometry and animation channel integrity, not physical Android FPS.'}
 (ROOT/'reports'/key/'geometry_qa.json').write_text(json.dumps(report,indent=2))
 print('JUVENILE_GLB_PASS',key,[(x['node'],x['triangles']) for x in tier],len(dj),len(clips),flush=True)
 return report
if __name__=='__main__':
 for k in sys.argv[1:] or CAT: validate(k)

