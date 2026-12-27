"""Measure actual existing flora mesh horizontal footprints from their authorized GLBs.
No asset generation, plant stocks, physical engineering, or scene import at runtime.
"""
from pathlib import Path
import hashlib,json,struct,sys
import numpy as np
P=Path(__file__).resolve().parents[1]
ROOT=Path(sys.argv[1]).resolve() if len(sys.argv)>1 else (P if (P/'natural_assets').exists() else P.parent/'planet_work/world_generation')
bindings=json.loads((ROOT/'data/natural_asset_bindings.json').read_text())
profiles=json.loads((ROOT/'data/plant_ecology_profiles.json').read_text())
motion=json.loads((ROOT/'data/vegetation_motion_bindings.json').read_text())
def sha(path):return hashlib.sha256(path.read_bytes()).hexdigest()
packs={};models={}
def load_pack(filename):
 p=ROOT/'natural_assets'/filename
 b=p.read_bytes()
 assert b[:4]==b'glTF' and struct.unpack_from('<I',b,8)[0]==len(b)
 n=struct.unpack_from('<I',b,12)[0];j=json.loads(b[20:20+n]);size,_=struct.unpack_from('<II',b,20+n);buf=b[28+n:28+n+size]
 # Renderer _collect() uses the mesh geometry, not authored node transforms.
 return j,buf,hashlib.sha256(b).hexdigest()
def acc(j,buf,i):
 a=j['accessors'][i];bv=j['bufferViews'][a['bufferView']];assert a['componentType']==5126 and a['type']=='VEC3'
 off=bv.get('byteOffset',0)+a.get('byteOffset',0)
 return np.ndarray((a['count'],3),dtype='<f4',buffer=buf,offset=off,strides=(bv.get('byteStride',12),4))
for r in bindings:
 id=r['id']
 if not id.startswith('PLT-'):continue
 assert id in profiles and id in motion
 fn=Path(r['path']).name
 if fn not in packs:packs[fn]=load_pack(fn)
 j,buf,digest=packs[fn];states={}
 for node in j['nodes']:
  name=node.get('name','')
  if not name.startswith(id+'_') or 'mesh' not in node:continue
  stage=name.removeprefix(id+'_')
  if stage not in ('R1','seedling','harvested','dead','stressed'):continue
  positions=np.concatenate([acc(j,buf,pr['attributes']['POSITION']) for pr in j['meshes'][node['mesh']]['primitives']],axis=0).astype(np.float64)
  assert len(positions)>0 and np.isfinite(positions).all()
  radius=float(np.max(np.hypot(positions[:,0],positions[:,2])))
  height=float(np.ptp(positions[:,1]));assert radius>0 and height>0
  states[stage]={'radius_m':round(radius,6),'height_m':round(height,6),'vertices':len(positions)}
 assert 'R1' in states,(id,fn)
 models[id]={'name':r['name'],'kind':motion[id]['kind'],'pack':fn,'pack_sha256':digest,'states':states}
assert set(models)=={id for id in profiles if id.startswith('PLT-')}
worst=0.;max_id=''
for id,m in models.items():
 b=m['states']['R1']['height_m']
 for stage,v in m['states'].items():
  # Actual visual scale clamp in planet_preview._process_decorations.
  s=max(1,min(6,b/max(.01,v['height_m']))) if stage!='R1' else 1
  radius=v['radius_m']*s*1.3+.25
  if radius>worst:worst=radius;max_id=id+'_'+stage
result={'schema':1,'source':'Exact existing authorized GLB positions of R1 and lifecycle variant meshes; renderer uses same mesh transforms. No new plant or resource definitions.','natural_binding_sha256':sha(ROOT/'data/natural_asset_bindings.json'),'motion_binding_sha256':sha(ROOT/'data/vegetation_motion_bindings.json'),'plant_profiles_sha256':sha(ROOT/'data/plant_ecology_profiles.json'),'geo_scale_max':1.3,'clearance_padding_m':.25,'maximum_standing_radius_m':round(worst+.001,6),'max_radius_source':max_id,'plant_count':len(models),'pack_count':len(packs),'models':models}
(P/'data/site_vegetation_bounds.json').write_text(json.dumps(result,ensure_ascii=False,separators=(',',':')))
print('MEASURED',len(models),'flora records',len(packs),'packs','max scaled horizontal extent',worst,max_id)
