#!/usr/bin/env python3
"""Isolated proof. Default no writes; --stage <new_dir> stages two projects."""
import pathlib,struct,json,hashlib,copy,argparse
ROOT=pathlib.Path('originfall-asset-production')
PACKS=[
('Applied_Research_Laboratories_093','batch093'),
('Research_Archives_095','batch095')]
# Optional CLI source paths permit operation from the checked-out repo.
def gitblob(b):return hashlib.sha1(b'blob '+str(len(b)).encode()+b'\0'+b).hexdigest()
def sha(b):return hashlib.sha256(b).hexdigest()
def parse(b):
 n=struct.unpack_from('<I',b,12)[0]
 assert b[:4]==b'glTF' and struct.unpack_from('<I',b,4)[0]==2
 j=json.loads(b[20:20+n]);binary=b[28+n:]
 return j,[binary[v.get('byteOffset',0):v.get('byteOffset',0)+v['byteLength']] for v in j['bufferViews']]
def derive(b,name):
 j,views=parse(b);out=copy.deepcopy(j)
 assert not j.get('extensionsUsed') and all('sparse' not in a for a in j['accessors'])
 imgviews={im['bufferView'] for im in j['images']}
 assert not imgviews.intersection(a['bufferView'] for a in j['accessors'])
 shared={}
 for im in out['images']:
  data=views[im.pop('bufferView')];mime=im.pop('mimeType');kind='normal' if mime=='image/png' else 'albedo'
  ext='.png' if kind=='normal' else '.jpg'
  filename=kind+'_'+sha(data)+ext
  shared[filename]=data;im['uri']='shared/'+filename;im['name']=kind+'_'+sha(data)
 newbin=bytearray();newviews=[];mapping={}
 for i,(v,data) in enumerate(zip(j['bufferViews'],views)):
  if i in imgviews:continue
  newbin.extend(b'\0'*(-len(newbin)%4));v2=copy.deepcopy(v);v2['byteOffset']=len(newbin);v2['byteLength']=len(data);mapping[i]=len(newviews);newviews.append(v2);newbin.extend(data)
 newbin.extend(b'\0'*(-len(newbin)%4));out['bufferViews']=newviews;out['buffers']=[{'byteLength':len(newbin),'uri':name+'.bin'}]
 for a in out['accessors']:a['bufferView']=mapping[a['bufferView']]
 for a0,a1 in zip(j['accessors'],out['accessors']):
  aa=copy.deepcopy(a1);aa['bufferView']=a0['bufferView'];assert aa==a0
  old=views[a0['bufferView']];v2=newviews[a1['bufferView']];assert old==newbin[v2['byteOffset']:v2['byteOffset']+v2['byteLength']]
 for k in ['nodes','meshes','materials','textures','samplers','scenes','scene']:assert j[k]==out[k]
 return json.dumps(out,separators=(',',':')).encode(),bytes(newbin),shared,{'original_sha256':sha(b),'git_blob':gitblob(b),'original_bytes':len(b),'gltf_bin_bytes':len(newbin),'unchanged_mesh_views':len(newviews),'nodes':sum('mesh'in n for n in j['nodes']),'exact_accessor_count':len(j['accessors']),'atlas_hashes':{k:sha(v) for k,v in shared.items()}}
def main():
 p=argparse.ArgumentParser();p.add_argument('--stage',type=pathlib.Path);p.add_argument('--pack',type=pathlib.Path,action='append');args=p.parse_args()
 srcs=[];derived=[]
 sources=args.pack or [pathlib.Path('assets/runtime/buildings')/f'{n}.glb' if (pathlib.Path('assets/runtime/buildings')/f'{n}.glb').exists() else ROOT/batch/'payload/assets/runtime/buildings'/f'{n}.glb' for n,batch in PACKS]
 assert len(sources)>=2 and len({src.stem for src in sources})==len(sources)
 reference=None
 for src in sources:
  name=src.stem;b=src.read_bytes();j,_=parse(b)
  # Only exact material/slot/sampler-compatible packs are admitted.
  signature=json.dumps([j['materials'],j['textures'],j['samplers']],sort_keys=True)
  if reference is None:reference=signature
  assert signature==reference, 'incompatible slot/material settings'
  out,bin,shared,report=derive(b,name);srcs.append((name,b));derived.append((name,out,bin,shared));print(name,json.dumps(report))
 assert all(x[3]==derived[0][3] for x in derived), 'encoded atlas bytes differ'
 print('same exact atlas pair',[(n,len(v)) for n,v in derived[0][3].items()])
 if args.stage:
  d=args.stage;d.mkdir(parents=True,exist_ok=False)
  project='config_version=5\n[application]\nconfig/name="OriginFall isolated import QA"\n[rendering]\nrenderer/rendering_method="gl_compatibility"\nrendering_device/driver="opengl3"\n'
  for variant in ['baseline','shared','shared_authored']:
   folder=d/variant;folder.mkdir();(folder/'project.godot').write_text(project)
   if variant=='baseline':
    for name,b in srcs:(folder/f'{name}.glb').write_bytes(b)
   else:
    (folder/'shared').mkdir()
    for name,g,bin,ats in derived:
     (folder/f'{name}.gltf').write_bytes(g);(folder/f'{name}.bin').write_bytes(bin)
    for n,v in derived[0][3].items():(folder/'shared'/n).write_bytes(v)
if __name__=='__main__':main()

