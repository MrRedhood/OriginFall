#!/usr/bin/env python3
"""Graft standalone livestock close mesh/material to exact original native rig."""
from pathlib import Path
import sys,json,copy,hashlib,numpy as np
from PIL import Image
ROOT=Path(__file__).resolve().parents[4]
IDS={'PAN-000023':'Horse','FAU-000001':'African_Elephant','FAU-000004':'Bengal_Tiger'}
def main():
 baseline=Path(sys.argv[1]).resolve();sys.path.insert(0,str(baseline/'assets/authoring/fauna/close_coat'))
 from package_close_coats import read,array,names,write,sha
 reg=json.loads((baseline/'world_generation/game/data/animal_animation_bindings.json').read_text())['animals'];entries=[]
 for aid,sp in IDS.items():
  r=reg[aid];original=baseline/r['repository_path'];oh=sha(original);assert oh==r['sha256']
  o,ob=read(original);c,cb=read(ROOT/'qa'/f'{aid}_candidate.glb')
  oldidx=next(i for i,n in enumerate(o['nodes']) if n.get('name')==r['mesh']);oldnode=o['nodes'][oldidx]
  cnode=next(n for n in c['nodes'] if n.get('name')==aid+'_R0C')
  assert names(c,cnode['skin'])==names(o,oldnode['skin'])==r['bones']
  bind_error=float(np.max(np.abs(array(o,ob,o['skins'][0]['inverseBindMatrices'])-array(c,cb,c['skins'][0]['inverseBindMatrices']))));assert bind_error<.002
  assert all(cnode.get(k)==oldnode.get(k) for k in ('matrix','translation','rotation','scale'))
  d={'asset':{'version':'2.0','generator':'OriginFall large-animal close-only native rig packer'},'scene':o.get('scene',0),'scenes':copy.deepcopy(o['scenes']),'nodes':[],'skins':copy.deepcopy(o['skins']),'animations':copy.deepcopy(o['animations']),'accessors':[],'bufferViews':[],'meshes':[],'materials':[],'images':[],'textures':[],'samplers':[{'magFilter':9729,'minFilter':9987,'wrapS':33071,'wrapT':33071}]}
  b=bytearray();views={};accs={}
  def raw_view(raw,extra=None):
   while len(b)%4:b.append(0)
   v=dict(extra or {});v.update({'buffer':0,'byteOffset':len(b),'byteLength':len(raw)});b.extend(raw);j=len(d['bufferViews']);d['bufferViews'].append(v);return j
  def cv(tag,i):
   key=(tag,i)
   if key in views:return views[key]
   src,bin=(o,ob) if tag=='o' else (c,cb);v=src['bufferViews'][i];p=v.get('byteOffset',0);raw=bin[p:p+v['byteLength']];assert len(raw)==v['byteLength']
   j=raw_view(raw,{k:v[k] for k in ('byteStride','target','name') if k in v});views[key]=j;return j
  def ca(tag,i):
   key=(tag,i)
   if key in accs:return accs[key]
   src=o if tag=='o' else c;a=copy.deepcopy(src['accessors'][i]);assert not a.get('sparse');a['bufferView']=cv(tag,a['bufferView']);j=len(d['accessors']);d['accessors'].append(a);accs[key]=j;return j
  keep=[i for i,n in enumerate(o['nodes']) if 'mesh' not in n or i==oldidx];remap={old:i for i,old in enumerate(keep)}
  for i in keep:
   n=copy.deepcopy(o['nodes'][i])
   if i==oldidx:n.update({'name':aid+'_R0C','mesh':0,'extras':{'asset_id':aid,'lod':'R0C','visual_only':True}})
   if 'children' in n:n['children']=[remap[j] for j in n['children'] if j in remap]
   d['nodes'].append(n)
  for sc in d['scenes']:sc['nodes']=[remap[i] for i in sc['nodes'] if i in remap]
  for sk in d['skins']:
   sk['joints']=[remap[j] for j in sk['joints']]
   if 'skeleton' in sk:sk['skeleton']=remap[sk['skeleton']]
   sk['inverseBindMatrices']=ca('o',sk['inverseBindMatrices'])
  for anim in d['animations']:
   for ch in anim['channels']:ch['target']['node']=remap[ch['target']['node']]
   for s in anim['samplers']:
    s['input']=ca('o',s['input']);s['output']=ca('o',s['output'])
  assert len(c['meshes'][cnode['mesh']]['primitives'])==1
  pr=copy.deepcopy(c['meshes'][cnode['mesh']]['primitives'][0])
  for k,i in pr['attributes'].items():pr['attributes'][k]=ca('c',i)
  pr['indices']=ca('c',pr['indices']);pr['material']=0;d['meshes']=[{'name':aid+'_R0C','primitives':[pr]}]
  assert set(pr['attributes'])==set(o['meshes'][oldnode['mesh']]['primitives'][0]['attributes'])
  texroot=ROOT/'qa/coat'/aid;tex_records=[]
  for kind in ('albedo','normal','roughness'):
   f=texroot/f'close_{kind}.png';raw=f.read_bytes();i=len(d['images']);v=raw_view(raw)
   d['images'].append({'name':sp+'_close_'+kind,'mimeType':'image/png','bufferView':v});d['textures'].append({'sampler':0,'source':i,'name':sp+'_close_'+kind})
   im=Image.open(f);w,h=im.size;tex_records.append({'kind':kind,'width':w,'height':h,'embedded_bytes':len(raw),'sha256':sha(f),'mipmapped_sampler':True,'color_space':'sRGB' if kind=='albedo' else 'linear'})
  d['materials']=[{'name':sp+' close coat PBR','doubleSided':True,'pbrMetallicRoughness':{'baseColorTexture':{'index':0},'metallicRoughnessTexture':{'index':2},'metallicFactor':0.0,'roughnessFactor':1.0},'normalTexture':{'index':1,'scale':1.0}}]
  dest=ROOT/'assets/runtime/fauna/close'/f'{sp}_close.glb';write(dest,d,b);f,fb=read(dest)
  # Exact native clip values and inverse binds; no reconstruction of motion.
  assert len(f['animations'])==len(o['animations'])==15 and len(f['meshes'])==1 and len(f['skins'][0]['joints'])==len(r['bones'])
  channels=0
  for x,y in zip(o['animations'],f['animations']):
   assert x['name']==y['name'] and len(x['channels'])==len(y['channels'])
   for xch,ych in zip(x['channels'],y['channels']):
    assert o['nodes'][xch['target']['node']]['name']==f['nodes'][ych['target']['node']]['name'] and xch['target']['path']==ych['target']['path']
    xx=x['samplers'][xch['sampler']];yy=y['samplers'][ych['sampler']];assert xx.get('interpolation')==yy.get('interpolation')
    for k in ('input','output'):assert array(o,ob,xx[k]).tobytes()==array(f,fb,yy[k]).tobytes()
    channels+=1
  assert names(o,0)==names(f,0) and array(o,ob,o['skins'][0]['inverseBindMatrices']).tobytes()==array(f,fb,f['skins'][0]['inverseBindMatrices']).tobytes() and sha(original)==oh
  P=array(f,fb,pr['attributes']['POSITION']);j=array(f,fb,pr['attributes']['JOINTS_0']);w=array(f,fb,pr['attributes']['WEIGHTS_0'])
  assert np.all(np.isfinite(P)) and np.all(j<len(r['bones'])) and np.max(abs(w.sum(1)-1))<.001
  tris=f['accessors'][pr['indices']]['count']//3;assert 0<tris<=8500 and dest.stat().st_size<=3*1024**2
  source=ROOT/'assets/blender/fauna/overrides'/f'{aid}_CLOSE_COAT.blend'
  e={'id':aid,'species_id':aid,'name':r['name'],'repository_path':str(dest.relative_to(ROOT)),'path':'res://animal_assets/close/'+dest.name,'sha256':sha(dest),'bytes':dest.stat().st_size,'mesh':aid+'_R0C','triangles':tris,'vertices':len(P),'godot_imported_vertices':None,'bones':r['bones'],'native_clips':r['native_clips'],'original_repository_path':r['repository_path'],'original_sha256':oh,'source':str(source.relative_to(ROOT)),'source_sha256':sha(source),'texture_maps':tex_records,'candidate_skin_rest_error':bind_error,'exact_native_sample_channels':channels,'mesh_attribute_payload_bytes':sum(f['bufferViews'][f['accessors'][i]['bufferView']]['byteLength'] for i in [pr['indices']]+list(pr['attributes'].values())),'texture_payload_bytes':sum(x['embedded_bytes'] for x in tex_records),'coat_metrics':json.loads((texroot/'coat_metrics.json').read_text())}
  entries.append(e);print(aid,tris,'tris',len(P),'vertices',e['bytes'],'bytes',channels,'exact channels',flush=True)
 (ROOT/'docs/assets/large_animal_close_manifest.json').write_text(json.dumps({'schema':1,'records':entries,'selection_policy':'optional selected nearby adult only; unchanged standard R0/R1; one bounded close actor; no new biological simulation or primary count','baseline_commit':'a4027e6372844aae4081d9ff256312b8c3ba3b89'},indent=2)+'\n')
if __name__=='__main__':main()
