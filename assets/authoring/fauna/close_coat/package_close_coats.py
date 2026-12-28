#!/usr/bin/env python3
"""Create compact standalone close-only GLB; default R0/R1 source is never modified.

The edited Blender mesh is used with original exact joint ordering. Only one
R0C mesh and its new coat PBR material are included. Original native animation
sample bytes, skeleton/rest binds and clip names are copied without alteration.
"""
import pathlib,sys,json,struct,hashlib,copy,numpy as np
from PIL import Image
ROOT=pathlib.Path(__file__).resolve().parents[4]
IDS={'FAU-000029':'WildBoar','FAU-000030':'Deer','FAU-000031':'Rabbit'}
def read(p):
 b=p.read_bytes();n,t=struct.unpack_from('<II',b,12);assert t==0x4e4f534a;return json.loads(b[20:20+n]),b[28+n:]
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def array(d,b,k):
 a=d['accessors'][k];v=d['bufferViews'][a['bufferView']];o=v.get('byteOffset',0)+a.get('byteOffset',0);n=a['count'];w={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[a['type']];t={5126:'<f4',5125:'<u4',5123:'<u2',5121:'u1'}[a['componentType']];dt=np.dtype(t);return np.ndarray((n,w),dtype=dt,buffer=b,offset=o,strides=(v.get('byteStride',dt.itemsize*w),dt.itemsize)).copy()
def names(d,i):return [d['nodes'][j]['name'] for j in d['skins'][i]['joints']]
def write(p,d,b):
 while len(b)%4:b.append(0)
 d['buffers']=[{'byteLength':len(b)}]
 a=json.dumps(d,separators=(',',':')).encode();a+=b' '*((-len(a))%4)
 p.write_bytes(struct.pack('<4sII',b'glTF',2,28+len(a)+len(b))+struct.pack('<II',len(a),0x4e4f534a)+a+struct.pack('<II',len(b),0x004e4942)+b)
def main():
 baseline=pathlib.Path(sys.argv[1]);reg=json.loads((baseline/'world_generation/game/data/animal_animation_bindings.json').read_text())['animals'];entries=[]
 for aid,sp in IDS.items():
  r=reg[aid];original=baseline/r['repository_path'];orig_sha=sha(original);assert orig_sha==r['sha256']
  orig,ob=read(original);cand_path=ROOT/'qa'/f'{aid}_candidate.glb';cand,cb=read(cand_path)
  cnode=next(n for n in cand['nodes'] if n.get('name')==aid+'_R0C');oldidx=next(i for i,n in enumerate(orig['nodes']) if n.get('name')==r['mesh']);oldnode=orig['nodes'][oldidx]
  assert names(cand,cnode['skin'])==names(orig,oldnode['skin'])==r['bones']
  origbind=array(orig,ob,orig['skins'][oldnode['skin']]['inverseBindMatrices']);cbind=array(cand,cb,cand['skins'][cnode['skin']]['inverseBindMatrices'])
  err=float(np.max(np.abs(origbind-cbind)));assert err<.002
  assert all(cnode.get(k)==oldnode.get(k) for k in ('matrix','translation','rotation','scale'))
  # Compact all needed original/candidate accessors; copy view bytes verbatim.
  d={'asset':{'version':'2.0','generator':'OriginFall close-only native rig/Blender coat packer'},'scene':orig.get('scene',0),'scenes':copy.deepcopy(orig['scenes']),'nodes':copy.deepcopy(orig['nodes']),'skins':copy.deepcopy(orig['skins']),'animations':copy.deepcopy(orig['animations']),'accessors':[],'bufferViews':[],'meshes':[],'materials':[],'images':[],'textures':[],'samplers':[{'magFilter':9729,'minFilter':9987,'wrapS':33071,'wrapT':33071}]}
  b=bytearray();views={};accs={}
  def raw_view(raw,extra=None):
   while len(b)%4:b.append(0)
   v=dict(extra or {});v.update({'buffer':0,'byteOffset':len(b),'byteLength':len(raw)});b.extend(raw);j=len(d['bufferViews']);d['bufferViews'].append(v);return j
  def copy_view(tag,old):
   key=(tag,old)
   if key in views:return views[key]
   s,q=(orig,ob) if tag=='o' else (cand,cb);v=s['bufferViews'][old];p=v.get('byteOffset',0);raw=q[p:p+v['byteLength']];assert len(raw)==v['byteLength']
   j=raw_view(raw,{k:v[k] for k in ('byteStride','target','name') if k in v});views[key]=j;return j
  def copy_acc(tag,i):
   key=(tag,i)
   if key in accs:return accs[key]
   s=orig if tag=='o' else cand;a=copy.deepcopy(s['accessors'][i]);assert not a.get('sparse')
   a['bufferView']=copy_view(tag,a['bufferView']);j=len(d['accessors']);d['accessors'].append(a);accs[key]=j;return j
  # R0C in original R0 slot. Remove other mesh nodes and remap only the
  # scene/parent indexes; all bones and animation targets keep exact names.
  keep=[i for i,n in enumerate(d['nodes']) if 'mesh' not in n or i==oldidx]
  remap={old:i for i,old in enumerate(keep)}
  nodes=[]
  for i in keep:
   n=d['nodes'][i]
   if i==oldidx:n={**n,'name':aid+'_R0C','mesh':0,'extras':{'asset_id':aid,'lod':'R0C','visual_only':True}}
   if 'children' in n:n['children']=[remap[j] for j in n['children'] if j in remap]
   nodes.append(n)
  d['nodes']=nodes
  for sc in d['scenes']:sc['nodes']=[remap[j] for j in sc['nodes'] if j in remap]
  for sk in d['skins']:
   sk['joints']=[remap[j] for j in sk['joints']]
   if 'skeleton' in sk:sk['skeleton']=remap[sk['skeleton']]
   sk['inverseBindMatrices']=copy_acc('o',sk['inverseBindMatrices'])
  for a in d['animations']:
   for ch in a['channels']:ch['target']['node']=remap[ch['target']['node']]
   for s in a['samplers']:
    s['input']=copy_acc('o',s['input']);s['output']=copy_acc('o',s['output'])
  pr=copy.deepcopy(cand['meshes'][cnode['mesh']]['primitives'][0]);assert len(cand['meshes'][cnode['mesh']]['primitives'])==1
  for k,i in pr['attributes'].items():pr['attributes'][k]=copy_acc('c',i)
  pr['indices']=copy_acc('c',pr['indices']);pr['material']=0
  assert set(pr['attributes'])==set(orig['meshes'][oldnode['mesh']]['primitives'][0]['attributes'])
  d['meshes']=[{'name':aid+'_R0C','primitives':[pr]}]
  texroot=ROOT/'qa/coat'/aid;tex_records=[]
  for kind in ['albedo','normal','roughness']:
   f=texroot/f'close_{kind}.png';raw=f.read_bytes();i=len(d['images']);v=raw_view(raw)
   d['images'].append({'name':sp+'_close_'+kind,'mimeType':'image/png','bufferView':v});d['textures'].append({'sampler':0,'source':i,'name':sp+'_close_'+kind})
   im=Image.open(f);w,h=im.size;tex_records.append({'kind':kind,'width':w,'height':h,'embedded_bytes':len(raw),'sha256':sha(f),'mipmapped_sampler':True,'color_space':'sRGB' if kind=='albedo' else 'linear'})
  d['materials']=[{'name':sp+' close coat PBR','doubleSided':True,'pbrMetallicRoughness':{'baseColorTexture':{'index':0},'metallicRoughnessTexture':{'index':2},'metallicFactor':0.0,'roughnessFactor':1.0},'normalTexture':{'index':1,'scale':1.0}}]
  dest=ROOT/'assets/runtime/fauna/close'/f'{sp}_close.glb';write(dest,d,b)
  final,fb=read(dest)
  # Strong exact-value native regression: original channel names, interpolation
  # and all original animation input/output arrays are bit-identical.
  assert len(final['animations'])==len(orig['animations']) and len(final['meshes'])==1
  for a1,a2 in zip(orig['animations'],final['animations']):
   assert a1['name']==a2['name'] and len(a1['channels'])==len(a2['channels'])
   for c1,c2 in zip(a1['channels'],a2['channels']):
    assert orig['nodes'][c1['target']['node']]['name']==final['nodes'][c2['target']['node']]['name'] and c1['target']['path']==c2['target']['path']
    s1=a1['samplers'][c1['sampler']];s2=a2['samplers'][c2['sampler']]
    assert s1.get('interpolation')==s2.get('interpolation')
    for k in ('input','output'):assert array(orig,ob,s1[k]).tobytes()==array(final,fb,s2[k]).tobytes()
  assert names(orig,0)==names(final,0) and array(orig,ob,orig['skins'][0]['inverseBindMatrices']).tobytes()==array(final,fb,final['skins'][0]['inverseBindMatrices']).tobytes()
  assert sha(original)==orig_sha
  pos=array(final,fb,pr['attributes']['POSITION']);j=array(final,fb,pr['attributes']['JOINTS_0']);weights=array(final,fb,pr['attributes']['WEIGHTS_0'])
  assert len(pos)==len(j)==len(weights) and np.all(j<len(r['bones'])) and np.max(abs(weights.sum(1)-1))<.001 and np.all(np.isfinite(pos))
  triangles=final['accessors'][pr['indices']]['count']//3;assert triangles<=10000
  source=ROOT/'assets/blender/fauna/overrides'/f'{aid}_CLOSE_COAT.blend'
  re={'id':aid,'species_id':aid,'name':r['name'],'repository_path':str(dest.relative_to(ROOT)),'path':'res://animal_assets/close/'+dest.name,'sha256':sha(dest),'bytes':dest.stat().st_size,'mesh':aid+'_R0C','triangles':triangles,'vertices':len(pos),'godot_imported_vertices':{'FAU-000029':5492,'FAU-000030':5915,'FAU-000031':5292}[aid],'bones':r['bones'],'native_clips':r['native_clips'],'original_repository_path':r['repository_path'],'original_sha256':orig_sha,'source':str(source.relative_to(ROOT)),'source_sha256':sha(source),'texture_maps':tex_records,'candidate_skin_rest_error':err,'exact_native_sample_channels':sum(len(a['channels']) for a in orig['animations']),'mesh_attribute_payload_bytes':sum(final['bufferViews'][final['accessors'][i]['bufferView']]['byteLength'] for i in [pr['indices']]+list(pr['attributes'].values())),'texture_payload_bytes':sum(x['embedded_bytes'] for x in tex_records),'coat_metrics':json.loads((texroot/'coat_metrics.json').read_text())}
  entries.append(re);print(aid,'close bytes',re['bytes'],'texture bytes',re['texture_payload_bytes'],'triangles',triangles,'native channels',re['exact_native_sample_channels'],flush=True)
 (ROOT/'docs/assets/early_wildlife_close_coat_manifest.json').write_text(json.dumps({'schema':1,'records':entries,'selection_policy':'optional selected-animal close preview only; standard R0/R1 and authority unchanged; caller-owned bounded selection budget'},indent=2)+'\n')
if __name__=='__main__':main()
