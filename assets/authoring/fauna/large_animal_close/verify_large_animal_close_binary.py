#!/usr/bin/env python3
"""Verify standalone close art against untouched canonical model and native sample bytes."""
import pathlib,sys,json,struct,hashlib,io,numpy as np
from PIL import Image
ROOT=pathlib.Path(__file__).resolve().parents[4];baseline=pathlib.Path(sys.argv[1]).resolve()
sys.path.insert(0,str(baseline/'assets/authoring/fauna/close_coat'));from package_close_coats import read,array,sha,names
m=json.loads((ROOT/'docs/assets/large_animal_close_manifest.json').read_text());reg=json.loads((baseline/'world_generation/game/data/animal_animation_bindings.json').read_text())['animals']
checks=0
def ck(x,k):
 global checks
 assert x,k;checks+=1
sig=set()
for r in m['records']:
 aid=r['id'];o=baseline/r['original_repository_path'];f=ROOT/r['repository_path'];orig,ob=read(o);d,b=read(f)
 ck(sha(o)==r['original_sha256']==reg[aid]['sha256'],aid+' regular pack unchanged');ck(sha(f)==r['sha256'] and f.stat().st_size==r['bytes'] and f.stat().st_size<3*1024**2,aid+' close pack bounded')
 ck(sha(ROOT/r['source'])==r['source_sha256'],aid+' editable source')
 ck(len(d['meshes'])==1 and sum('mesh' in n for n in d['nodes'])==1,aid+' no regular meshes')
 node=next(n for n in d['nodes'] if 'mesh' in n)
 ck(node['name']==r['mesh'] and node['skin']==0,aid+' exact close identity')
 ck(names(d,0)==r['bones']==names(orig,0),aid+' exact joint names/order')
 ck(array(d,b,d['skins'][0]['inverseBindMatrices']).tobytes()==array(orig,ob,orig['skins'][0]['inverseBindMatrices']).tobytes(),aid+' exact original inverse binds')
 # Skeleton local rest transforms preserved. All rig node names exact.
 oldbyname={n['name']:n for n in orig['nodes']}
 for n in d['nodes']:
  if n['name'] in r['bones']:
   old=oldbyname[n['name']]
   for k in ('translation','rotation','scale','matrix'):ck(n.get(k)==old.get(k),aid+' bone rest '+n['name'])
 # Native names and all channels are actual original native samples.
 ck(len(d['animations'])==len(orig['animations'])==len(r['native_clips']),aid+' original clip count')
 ck([a['name'] for a in d['animations']]==[a['name'] for a in orig['animations']],aid+' exact clip order/names')
 for a,c in zip(orig['animations'],d['animations']):
  ck(a['name']==c['name'] and len(a['channels'])==len(c['channels']),a['name'])
  for ch,cc in zip(a['channels'],c['channels']):
   ck(orig['nodes'][ch['target']['node']]['name']==d['nodes'][cc['target']['node']]['name'] and ch['target']['path']==cc['target']['path'],aid+' channel target')
   s=a['samplers'][ch['sampler']];t=c['samplers'][cc['sampler']]
   ck(s.get('interpolation')==t.get('interpolation'),aid+' channel interpolation')
   for k in ('input','output'):
    v=array(orig,ob,s[k]);w=array(d,b,t[k]);ck(v.shape==w.shape and v.dtype==w.dtype and v.tobytes()==w.tobytes(),aid+' exact animation values '+k)
 # Every mesh attribute finite and indexed correctly, normalized skin weights.
 p=d['meshes'][0]['primitives'][0]
 P=array(d,b,p['attributes']['POSITION']);norm=array(d,b,p['attributes']['NORMAL']);uv=array(d,b,p['attributes']['TEXCOORD_0']);j=array(d,b,p['attributes']['JOINTS_0']);weights=array(d,b,p['attributes']['WEIGHTS_0']);idx=array(d,b,p['indices'])
 ck(len(idx)%3==0 and len(idx)//3==r['triangles']<=8500 and idx.max()<len(P),aid+' indexed budget')
 ck(len(P)==r['vertices']==len(norm)==len(uv)==len(j)==len(weights),aid+' array cardinality')
 ck(np.all(np.isfinite(P)) and np.all(np.isfinite(norm)) and np.all(np.isfinite(uv)),aid+' finite geometry')
 ck(np.all((uv>=-1e-5)&(uv<=1+1e-5)),aid+' valid UV')
 ck(np.all(j<len(r['bones'])) and np.max(np.abs(weights.sum(1)-1))<.001 and np.min(weights)>=0,aid+' normalized skin indices')
 ck(hashlib.sha256(P.tobytes()+idx.tobytes()).digest() not in sig,aid+' unique geometry');sig.add(hashlib.sha256(P.tobytes()+idx.tobytes()).digest())
 # Shape integrity at exact original metre scale. Rounded seam vertices
 # unite existing UV charts for connectivity; eyes/nostrils are separate
 # native components, but no new disconnected anatomy or giant deformations.
 oldnode=next(n for n in orig['nodes'] if n.get('name')==reg[aid]['mesh'])
 oldpr=orig['meshes'][oldnode['mesh']]['primitives'][0]
 oldP=array(orig,ob,oldpr['attributes']['POSITION']);oldI=array(orig,ob,oldpr['indices'])
 dims=np.ptp(P,axis=0)/np.maximum(np.ptp(oldP,axis=0),1e-7)
 ck(np.all((dims>.85)&(dims<1.15)),aid+' original metre-scale dimensions retained')
 ck(abs(float(P[:,1].min()-oldP[:,1].min()))<.012,aid+' original hoof ground retained')
 def components(points,inds):
  uniq,ids=np.unique(points.round(5),axis=0,return_inverse=True);parent=np.arange(len(uniq))
  def root(i):
   while parent[i]!=i:parent[i]=parent[parent[i]];i=parent[i]
   return i
  for tri in ids[inds.ravel().reshape(-1,3)]:
   aa,bb,cc=map(root,tri);parent[bb]=aa;parent[cc]=aa
  ns=np.bincount([root(i) for i in range(len(uniq))])
  return int(np.count_nonzero(ns)),float(ns.max()/len(uniq))
 pre=components(oldP,oldI);post=components(P,idx)
 ck(pre[0]==post[0],aid+' original component count')
 ck(pre[1]>.60 and post[1]>=pre[1] and abs(pre[1]-post[1])<.16,aid+' connected main anatomy retained')
 ck(len(d['materials'])==1 and len(d['textures'])==len(d['images'])==3,aid+' compact PBR maps')
 mat=d['materials'][0];ck(mat['pbrMetallicRoughness']['metallicFactor']==0 and mat['normalTexture']['index']==1 and mat['pbrMetallicRoughness']['metallicRoughnessTexture']['index']==2,aid+' physically plausible coat material')
 ck(d['samplers'][0]['minFilter']==9987 and d['samplers'][0]['magFilter']==9729,aid+' trilinear mipmap sampler')
 for i,tr in enumerate(r['texture_maps']):
  img=d['images'][i];bv=d['bufferViews'][img['bufferView']];start=bv['byteOffset'];raw=b[start:start+bv['byteLength']]
  ck(hashlib.sha256(raw).hexdigest()==tr['sha256'],aid+' embedded exact texture')
  im=Image.open(io.BytesIO(raw));im.load();ck(im.size==(tr['width'],tr['height']) and im.mode=='RGB',aid+' texture dimensions')
  tex=np.asarray(im,dtype=np.float32)/255
  if tr['kind']=='normal':
   mag=np.linalg.norm(tex*2-1,axis=2);ck(float(np.mean((mag>.98)&(mag<1.02)))>.99,aid+' normalized normal texture')
  elif tr['kind']=='roughness':
   ck(np.max(tex[:,:,2])==0 and np.min(tex[:,:,1])>.27 and np.max(tex[:,:,1])<.96,aid+' nonmetal regional roughness')
  else:ck(np.mean(np.std(tex,axis=(0,1)))>.05,aid+' nonconstant pigment texture')
 ck(r['coat_metrics']['matching_original_albedo_fraction']>.99 and r['coat_metrics']['mean_abs_rgb_delta']>.008 and r['coat_metrics']['mean_abs_rgb_delta']<.10,aid+' actual anatomical bake change')
 print(aid,'exact original preserved; close tris',r['triangles'],'native channels',r['exact_native_sample_channels'],flush=True)
print('LARGE_ANIMAL_CLOSE_BINARY_PASS',checks,'checks')
