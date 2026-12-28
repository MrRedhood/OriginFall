#!/usr/bin/env python3
"""Independent raw exact baseline/new citizen mesh and animation audit."""
from pathlib import Path
import sys,json,hashlib,io
import numpy as np
from PIL import Image
base=Path(sys.argv[1]);sys.path.insert(0,str(base/'assets/authoring/citizens/founder_refinement'))
from package_founder_refined import read,array,img,sha
from garment_specs import SPECS,OUT,QA
m=json.loads((OUT/'docs/assets/practical_garment_manifest.json').read_text());assert {r['id'] for r in m['records']}=={'CIT-SPC-000001-'+k for k in SPECS};checks=0;results=[]
def ck(c,msg):
 global checks
 assert c,msg;checks+=1
for r in m['records']:
 aid=r['id'];spec=SPECS[aid.removeprefix('CIT-SPC-000001-')];old=base/r['baseline_repository_path'];new=OUT/r['repository_path'];ck(sha(old)==r['baseline_sha256']==spec['baseline_runtime_sha256'] and sha(new)==r['sha256'],aid+' exact provenance')
 ck(sha(base/r['baseline_source'])==r['baseline_source_sha256']==spec['baseline_source_sha256'] and sha(OUT/r['source'])==r['source_sha256'],aid+' source provenance')
 a,ab=read(old);b,bb=read(new)
 ck(a['nodes']==b['nodes'] and a['scenes']==b['scenes'],aid+' exact nodes')
 ck(a['materials']==b['materials'][:len(a['materials'])],aid+' exact original material properties')
 ck(len(b['images'])==5 and len(a['images'])==3,aid+' only two new maps')
 for i in range(3):ck(img(a,ab,i)==img(b,bb,i),aid+' old texture bytes')
 for i,map in enumerate(r['practical_garment_maps'],3):
  raw=img(b,bb,i);im=Image.open(io.BytesIO(raw));ck(im.size==(256,256) and hashlib.sha256(raw).hexdigest()==map['sha256'],aid+' exact compact texture')
  tx=[t for t in b['textures'] if t.get('source')==i];ck(len(tx)==1,aid+' shared new map texture')
  s=b['samplers'][tx[0]['sampler']];ck(s['wrapS']==s['wrapT']==10497 and s['minFilter']==9987,aid+' repeat and mipmapped sampler')
 ck(a['skins'][0]['joints']==b['skins'][0]['joints'] and array(a,ab,a['skins'][0]['inverseBindMatrices']).tobytes()==array(b,bb,b['skins'][0]['inverseBindMatrices']).tobytes(),aid+' exact authoritative rig')
 old_surfaces={a['materials'][q['material']]['name']:q for q in a['meshes'][0]['primitives']}
 new_surfaces={b['materials'][q['material']]['name']:q for q in b['meshes'][0]['primitives']}
 preserved=[(q,new_surfaces[k]) for k,q in old_surfaces.items() if not k.endswith(('_woven_overgarment','_cloth_seam'))]
 ck(len(preserved)==9,aid+' all nine base non-tunic surfaces intact')
 for p,q in preserved+list(zip(a['meshes'][1]['primitives'],b['meshes'][1]['primitives'])):
  ck(p['material']==q['material'] and p['attributes'].keys()==q['attributes'].keys(),aid+' old primitive materials')
  for k in p['attributes']:ck(array(a,ab,p['attributes'][k]).tobytes()==array(b,bb,q['attributes'][k]).tobytes(),aid+' exact original array')
  ck(array(a,ab,p['indices']).tobytes()==array(b,bb,q['indices']).tobytes(),aid+' original index')
 for p,q in zip(a['animations'],b['animations']):
  ck(p['name']==q['name'] and p['channels']==q['channels'],aid+' animation layout')
  for x,y in zip(p['samplers'],q['samplers']):
   ck(x.get('interpolation')==y.get('interpolation'),aid+' interpolation')
   for k in ('input','output'):ck(array(a,ab,x[k]).tobytes()==array(b,bb,y[k]).tobytes(),aid+' exact sample')
 counts=[];layer=[]
 for i,mesh in enumerate(b['meshes']):
  n=0
  for p in mesh['primitives']:
   nm=b['materials'][p['material']]['name'];at=p['attributes'];idx=array(b,bb,p['indices']);v=array(b,bb,at['POSITION']);j=array(b,bb,at['JOINTS_0']);w=array(b,bb,at['WEIGHTS_0'])
   ck(np.all(np.isfinite(v)) and np.all(idx>=0) and np.all(idx<len(v)),aid+' finite valid mesh')
   ck(np.all(j<18) and np.max(np.abs(w.sum(1)-1))<.003,aid+' finite valid skin')
   count=idx.size//3;n+=count
   if nm.endswith(('_practical_outer_close','_practical_bound_edge_close')):
    ck(i==0 and count>0,aid+' additional garment is R0 only')
    layer.append(count)
  counts.append(n)
 ck(counts==r['triangles'] and counts[1]==500 and counts[0]<=10000,aid+' actual budgets')
 ck(len(layer)==2 and sum(layer)==counts[0]-r['old_triangles'][0]==r['new_layer_triangles'] and 500<=sum(layer)<=1600,aid+' shaped exterior layer, not recolor')
 results.append({'id':aid,'actual_additional_layer_triangles':sum(layer),'triangles':counts,'bytes':r['bytes'],'old_bytes':r['old_bytes']})
 print('PRACTICAL_BINARY',aid,'preserved old noncloth surfaces',len(preserved),'new layer triangles',sum(layer),flush=True)
(QA/'practical_binary_qa.json').write_text(json.dumps({'checks':checks,'records':results},indent=2)+'\n')
print('PRACTICAL_BINARY_QA',checks,'checks')
