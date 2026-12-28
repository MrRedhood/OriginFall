#!/usr/bin/env python3
"""Graft fully skinned new close cloth onto exact original citizen packs.
Keep old non-garment R0 primitive arrays, all R1, rig and animations byte-identical.
"""
from pathlib import Path
import sys,json,copy,hashlib
import numpy as np
from PIL import Image
base=Path(sys.argv[1]).resolve()
sys.path.insert(0,str(base/'assets/authoring/citizens/founder_refinement'))
from package_founder_refined import read,array,img,write,sha
from garment_specs import SPECS,BASE_COMMIT,OUT,QA
regpaths=['docs/assets/citizen_hominins_registry.json','docs/assets/citizen_human_elders_registry.json']
rows={r['id']:(r,rel) for rel in regpaths for r in json.loads((base/rel).read_text())['records']}
records=[]
for suffix,spec in SPECS.items():
 aid='CIT-SPC-000001-'+suffix;r,regpath=rows[aid];src=base/r['runtime'];assert sha(src)==r['sha256']==spec['baseline_runtime_sha256'] and sha(base/r['source'])==spec['baseline_source_sha256']
 old,ob=read(src);c,cb=read(QA/f'{suffix}_candidate.glb')
 assert len(old['meshes'])==2 and len(c['meshes'])==1
 assert [old['nodes'][j]['name'] for j in old['skins'][0]['joints']]==[c['nodes'][j]['name'] for j in c['skins'][0]['joints']]
 binderr=float(np.max(np.abs(array(old,ob,old['skins'][0]['inverseBindMatrices'])-array(c,cb,c['skins'][0]['inverseBindMatrices']))));assert binderr<.002
 d=copy.deepcopy(old);d['asset']['generator']='OriginFall skinned fitted practical garment R0 graft';d['accessors']=[];d['bufferViews']=[];b=bytearray();views={};accs={}
 def rawview(raw,v=None):
  while len(b)%4:b.append(0)
  z=copy.deepcopy(v or {});z.update({'buffer':0,'byteOffset':len(b),'byteLength':len(raw)});b.extend(raw);j=len(d['bufferViews']);d['bufferViews'].append(z);return j
 def cv(tag,i):
  key=(tag,i)
  if key in views:return views[key]
  g,bin=(old,ob) if tag=='old' else (c,cb);v=g['bufferViews'][i];p=v.get('byteOffset',0);raw=bin[p:p+v['byteLength']];assert len(raw)==v['byteLength']
  j=rawview(raw,v);views[key]=j;return j
 def ca(tag,i):
  key=(tag,i)
  if key in accs:return accs[key]
  g=old if tag=='old' else c;a=copy.deepcopy(g['accessors'][i]);assert not a.get('sparse')
  a['bufferView']=cv(tag,a['bufferView']);j=len(d['accessors']);d['accessors'].append(a);accs[key]=j;return j
 for im in d['images']:im['bufferView']=cv('old',im['bufferView'])
 for sk in d['skins']:sk['inverseBindMatrices']=ca('old',sk['inverseBindMatrices'])
 for anim in d['animations']:
  for s in anim['samplers']:
   for k in ('input','output'):s[k]=ca('old',s[k])
 sampler={'magFilter':9729,'minFilter':9987,'wrapS':10497,'wrapT':10497}
 if sampler not in d['samplers']:d['samplers'].append(sampler)
 si=d['samplers'].index(sampler);tex={};maps=[]
 for kind in ('albedo','normal'):
  path=QA/'weave'/suffix/(kind+'.png');raw=path.read_bytes();size=Image.open(path).size;assert size==(256,256)
  nm=suffix+'_practical_weave_'+kind;ii=len(d['images']);d['images'].append({'name':nm,'mimeType':'image/png','bufferView':rawview(raw)});tex[kind]=len(d['textures']);d['textures'].append({'name':nm,'source':ii,'sampler':si})
  maps.append({'name':nm,'resolution':list(size),'bytes':len(raw),'sha256':sha(path),'kind':kind,'repeat':True,'mipmapped_sampler':True})
 mats={m['name']:i for i,m in enumerate(d['materials'])};newmat=[]
 original_cloth=d['materials'][mats[aid+'_woven_overgarment']]
 for label,color,strength in [('base',original_cloth['pbrMetallicRoughness']['baseColorFactor'],.44),('outer',list(spec['outer_color'])+[1],.58),('bound_edge',list(spec['binding_color'])+[1],.42)]:
  m=copy.deepcopy(original_cloth);nm=aid+'_practical_'+label+'_close';m['name']=nm
  m['pbrMetallicRoughness']['baseColorFactor']=color;m['pbrMetallicRoughness']['baseColorTexture']={'index':tex['albedo']};m['pbrMetallicRoughness']['roughnessFactor']=.91;m['normalTexture']={'index':tex['normal'],'scale':strength}
  mats[nm]=len(d['materials']);d['materials'].append(m);newmat.append(nm)
 def prim(p,tag,mi):
  q=copy.deepcopy(p)
  for k,v in q['attributes'].items():q['attributes'][k]=ca(tag,v)
  q['indices']=ca(tag,q['indices']);q['material']=mi;return q
 original_by_name={old['materials'][p['material']]['name']:p for p in old['meshes'][0]['primitives']}
 candidate_by_name={c['materials'][p['material']]['name']:p for p in c['meshes'][0]['primitives']}
 rewritten={aid+'_practical_base_close',aid+'_practical_outer_close',aid+'_practical_bound_edge_close',aid+'_cloth_seam'}
 ps=[]
 for name,p in candidate_by_name.items():
  if name in rewritten:ps.append(prim(p,'candidate',mats[name]))
  else:ps.append(prim(original_by_name[name],'old',mats[name]))
 d['meshes']=[{'name':old['meshes'][0]['name'],'primitives':ps},{'name':old['meshes'][1]['name'],'primitives':[prim(p,'old',p['material']) for p in old['meshes'][1]['primitives']]}]
 dest=OUT/r['runtime'];write(dest,d,b);f,fb=read(dest);checks=0
 def ck(x,msg):
  global checks
  assert x,msg;checks+=1
 ck(f['nodes']==old['nodes'] and f['scenes']==old['scenes'],aid+' node/rig layout')
 ck(f['materials'][:len(old['materials'])]==old['materials'],aid+' exact all original material factors')
 for i in range(len(old['images'])):ck(img(old,ob,i)==img(f,fb,i),aid+' exact old texture')
 ck(array(old,ob,old['skins'][0]['inverseBindMatrices']).tobytes()==array(f,fb,f['skins'][0]['inverseBindMatrices']).tobytes(),aid+' exact inverse bind matrices')
 final_by_name={f['materials'][p['material']]['name']:p for p in f['meshes'][0]['primitives']}
 preserved=[(p,final_by_name[name]) for name,p in original_by_name.items() if name not in (aid+'_woven_overgarment',aid+'_cloth_seam')]
 preserved+=list(zip(old['meshes'][1]['primitives'],f['meshes'][1]['primitives']))
 for p,q in preserved:
  ck(p['material']==q['material'] and set(p['attributes'])==set(q['attributes']),aid+' original primitive layout')
  for k in p['attributes']:ck(array(old,ob,p['attributes'][k]).tobytes()==array(f,fb,q['attributes'][k]).tobytes(),aid+' exact original primitive array '+k)
  ck(array(old,ob,p['indices']).tobytes()==array(f,fb,q['indices']).tobytes(),aid+' exact triangle indices')
 for p,q in zip(old['animations'],f['animations']):
  ck(p['name']==q['name'] and p['channels']==q['channels'],aid+' clips unchanged')
  for s,t in zip(p['samplers'],q['samplers']):
   ck(s.get('interpolation')==t.get('interpolation'),aid+' interpolation unchanged')
   for k in ('input','output'):ck(array(old,ob,s[k]).tobytes()==array(f,fb,t[k]).tobytes(),aid+' exact animation sample')
 poshash=hashlib.sha256();tri=[];vert=[]
 for i,mesh in enumerate(f['meshes']):
  tri.append(sum(f['accessors'][p['indices']]['count']//3 for p in mesh['primitives']));vert.append(sum(f['accessors'][p['attributes']['POSITION']]['count'] for p in mesh['primitives']))
  for p in mesh['primitives']:
   attrs=p['attributes'];pos=array(f,fb,attrs['POSITION']);j=array(f,fb,attrs['JOINTS_0']);w=array(f,fb,attrs['WEIGHTS_0'])
   ck(np.all(np.isfinite(pos)),aid+' finite mesh')
   ck(np.all(j<18) and np.max(np.abs(w.sum(1)-1))<.003,aid+' valid skin weights')
   if i==0:poshash.update(pos.tobytes())
 ck(tri[0]>r['triangles'][0] and tri[0]<=10000 and tri[1]==r['triangles'][1]==500,aid+' budgets')
 source=OUT/'assets/blender/citizens/overrides'/f'{aid}_PRACTICAL_WOVEN.blend'
 records.append({'id':aid,'stage':r['stage'],'visual_style':spec['style'],'baseline_repository_path':r['runtime'],'baseline_sha256':sha(src),'baseline_source':r['source'],'baseline_source_sha256':sha(base/r['source']),'registry_path':regpath,'repository_path':r['runtime'],'sha256':sha(dest),'bytes':dest.stat().st_size,'old_bytes':src.stat().st_size,'triangles':tri,'old_triangles':r['triangles'],'new_layer_triangles':tri[0]-r['triangles'][0],'vertex_records_by_lod':vert,'material_names':[m['name'] for m in f['materials']],'material_count':len(f['materials']),'r0_position_sha256':poshash.hexdigest(),'practical_garment_maps':maps,'practical_garment_materials':newmat,'source':str(source.relative_to(OUT)),'source_sha256':sha(source),'bind_max_error':binderr,'native_old_noncloth_r0_and_r1_arrays_exact':True,'package_assertions':checks})
 print('PRACTICAL_PACKAGE',aid,tri,vert,'added bytes',dest.stat().st_size-src.stat().st_size,'checks',checks,flush=True)
(OUT/'docs/assets/practical_garment_manifest.json').write_text(json.dumps({'schema':1,'baseline_commit':BASE_COMMIT,'records':records},indent=2)+'\n')
