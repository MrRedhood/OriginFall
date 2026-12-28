#!/usr/bin/env python3
"""Independent actual GLB body/face-chain, palette, geometry and identity verification."""
from pathlib import Path
import sys,json,hashlib,io
import numpy as np
from PIL import Image
ROOT=Path(__file__).resolve().parents[4];base=Path(sys.argv[1]).resolve()
sys.path.insert(0,str(base/'assets/authoring/citizens/founder_refinement'));from package_founder_refined import read,array,img,sha
m=json.loads((ROOT/'docs/assets/founder_body_refinement_manifest.json').read_text());reg=json.loads((base/'world_generation/game/data/citizen_visual_registry.json').read_text());R={r['id']:r for r in reg['archetypes']}
checks=0
def ck(x,msg):
 global checks
 assert x,msg;checks+=1
def shape(g,bin,aid,h,refined):
 # Geometry measurements are at supplied canonical metre height, not
 # normalized rendered thumbnails. Only the garment torso/hem, excluding arms.
 names=[g['nodes'][i]['name'] for i in g['skins'][0]['joints']]
 allowed={aid+'_body_woven_close',aid+'_body_seam_close'} if refined else {aid+'_woven_overgarment',aid+'_cloth_seam'}
 vs=[]
 for p in g['meshes'][0]['primitives']:
  if g['materials'][p['material']]['name'] not in allowed:continue
  at=p['attributes'];v=array(g,bin,at['POSITION'])[:,[0,2,1]]*np.array([1,-1,1]);j=array(g,bin,at['JOINTS_0']);w=array(g,bin,at['WEIGHTS_0'])
  body=(np.isin(j,[names.index(n) for n in ['pelvis','spine','chest','neck','thigh.L','thigh.R']])*w).sum(1)>.65
  vs.append(v[body & (v[:,2]>.31*h)])
 v=np.concatenate(vs);metrics={}
 for label,z in [('shoulder',.788),('chest',.72),('waist',.565),('hip',.49)]:
  q=v[np.abs(v[:,2]/h-z)<.025];ck(len(q)>10,aid+' available geometric band')
  metrics[label]={'width_m':float(np.ptp(q[:,0])),'depth_m':float(np.ptp(q[:,1]))}
 metrics['hem_height_m']=float(v[:,2].min());return metrics
res=[];sigs=set()
for u in m['records']:
 aid=u['id'];h=R[aid]['height_m'];o=base/u['repository_path'];f=ROOT/u['repository_path']
 ck(sha(o)==u['baseline_face_sha256'] and sha(f)==u['sha256'],aid+' exact chain')
 ck(sha(ROOT/u['source'])==u['source_sha256'],aid+' new editable source')
 a,ab=read(o);d,b=read(f)
 ck(a['nodes']==d['nodes'] and a['scenes']==d['scenes'],aid+' exact native node layout')
 ck(len(d['images'])==len(a['images'])+2 and len(d['materials'])==len(a['materials'])+3,aid+' bounded new maps/materials')
 ck(d['materials'][:len(a['materials'])]==a['materials'],aid+' exact preserved legacy palette/materials')
 for i in range(len(a['images'])):ck(img(a,ab,i)==img(d,b,i),aid+' exact old texture bytes')
 ck(array(a,ab,a['skins'][0]['inverseBindMatrices']).tobytes()==array(d,b,d['skins'][0]['inverseBindMatrices']).tobytes(),aid+' exact inverse binds')
 head0=next(p for p in a['meshes'][0]['primitives'] if a['materials'][p['material']]['name']==aid+'_refined_face_hair_atlas')
 head1=next(p for p in d['meshes'][0]['primitives'] if d['materials'][p['material']]['name']==aid+'_refined_face_hair_atlas')
 for x,y in [(head0,head1)]+list(zip(a['meshes'][1]['primitives'],d['meshes'][1]['primitives'])):
  ck(x['material']==y['material'] and x['attributes'].keys()==y['attributes'].keys(),aid+' exact face/low material and attributes')
  for k in x['attributes']:ck(array(a,ab,x['attributes'][k]).tobytes()==array(d,b,y['attributes'][k]).tobytes(),aid+' exact native unchanged mesh array')
  ck(array(a,ab,x['indices']).tobytes()==array(d,b,y['indices']).tobytes(),aid+' exact native unchanged triangle indices')
 for x,y in zip(a['animations'],d['animations']):
  ck(x['name']==y['name'] and x['channels']==y['channels'],aid+' exact animation layout')
  for p,q in zip(x['samplers'],y['samplers']):
   ck(p.get('interpolation')==q.get('interpolation'),aid+' exact interpolation')
   for k in ('input','output'):ck(array(a,ab,p[k]).tobytes()==array(d,b,q[k]).tobytes(),aid+' exact native sample')
 for i,mp in enumerate(u['body_cloth_maps'],len(a['images'])):
  raw=img(d,b,i);im=Image.open(io.BytesIO(raw));ck(hashlib.sha256(raw).hexdigest()==mp['sha256'] and im.size==(256,256),aid+' exact repeat weave map')
  T=np.asarray(im.convert('RGB'),np.float32)/255
  if mp['kind']=='normal':
   length=np.linalg.norm(T*2-1,axis=2);ck(np.mean((length>.98)&(length<1.02))>.99,aid+' valid tangent relief')
  else:ck(np.std(T)>.012,aid+' genuine textile variation')
 for label,oldlabel in [('woven','woven_overgarment'),('trouser','trouser'),('seam','cloth_seam')]:
  mat=next(x for x in d['materials'] if x['name']==aid+'_body_'+label+'_close');old=next(x for x in a['materials'] if x['name']==aid+'_'+oldlabel)
  cf=np.array(mat['pbrMetallicRoughness']['baseColorFactor'][:3])/np.array(old['pbrMetallicRoughness']['baseColorFactor'][:3])
  ck(np.max(cf)-np.min(cf)<1e-5 and (.75<=cf.mean()<=1.01 if label=='seam' else abs(cf.mean()-1)<1e-6),aid+' exact same-hue palette and trim')
  for key in (mat['pbrMetallicRoughness']['baseColorTexture'],mat['normalTexture']):
   sm=d['samplers'][d['textures'][key['index']]['sampler']];ck(sm.get('wrapS')==10497 and sm.get('wrapT')==10497 and sm.get('minFilter')==9987,aid+' repeat and mipmapped cloth texture')
 old=shape(a,ab,aid,h,False);new=shape(d,b,aid,h,True)
 metric=np.array([new[k][v] for k in ('shoulder','chest','waist','hip') for v in ('width_m','depth_m')]+[new['hem_height_m']])
 prev=np.array([old[k][v] for k in ('shoulder','chest','waist','hip') for v in ('width_m','depth_m')]+[old['hem_height_m']])
 ck(np.linalg.norm(metric-prev)>.018,aid+' meaningful actual silhouette change')
 sig=tuple((metric/h).round(4));ck(sig not in sigs,aid+' distinct normalized body silhouette');sigs.add(sig)
 res.append({'id':aid,'height_m':h,'before':old,'after':new})
 print('BODY_BINARY',aid,'actual silhouette delta m',float(np.linalg.norm(metric-prev)),flush=True)
(Path(ROOT/'qa/body_geometry_metrics.json')).write_text(json.dumps({'checks':checks,'records':res},indent=2)+'\n')
print('FOUNDER_BODY_BINARY_QA',checks,'checks',flush=True)
