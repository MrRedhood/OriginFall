#!/usr/bin/env python3
"""Stage exact checked runtime files for standalone OriginFall Godot project."""
import argparse, hashlib, json, os, shutil, tempfile
from pathlib import Path
def main():
 p=argparse.ArgumentParser();p.add_argument('--repo-root',type=Path,default=Path(__file__).resolve().parents[2]);p.add_argument('--verify-only',action='store_true');a=p.parse_args()
 repo=a.repo_root.resolve();project=repo/'world_generation';registry=json.loads((project/'game/data/animal_animation_bindings.json').read_text());assert registry['schema']==1 and len(registry['animals'])==156
 dest=project/'animal_assets';mapping={}
 entries=list(registry['animals'].values())
 variant_path=project/'game/data/juvenile_model_bindings.json'
 variants={}
 if variant_path.is_file():
  raw=json.loads(variant_path.read_text());assert raw['schema']==1
  variants=raw['variants']
  for model_id,e in variants.items():
   assert model_id=='JUV-'+e['adult_species_id'] and e['adult_species_id'] in registry['animals'] and e['species_id']==model_id
   entries.append(e)
 for e in entries:
  path=Path(e['repository_path']);assert not path.is_absolute() and '..' not in path.parts and path.parts[:3]==('assets','runtime','fauna')
  name=path.name;assert e['path']=='res://animal_assets/'+name
  v=(repo/path,e['sha256'])
  if name in mapping:assert mapping[name]==v
  mapping[name]=v
 # Count the actual checked adult pack paths: the original 60-pack
 # assertion predates the verified 156-model fauna expansion. Each
 # juvenile may add at most one pack; all exact paths/hashes remain checked.
 adult_pack_count=len({e["repository_path"] for e in registry["animals"].values()})
 assert adult_pack_count<=len(mapping)<=adult_pack_count+len(variants)
 # Separate lazy inspection packs never replace a regular animal pack.
 close=json.loads((project/'game/data/animal_close_bindings.json').read_text())
 names={'FAU-000029':'WildBoar','FAU-000030':'Deer','FAU-000031':'Rabbit','PAN-000026':'Cattle','PAN-000051':'Sheep','PAN-000052':'DomesticGoat','PAN-000023':'Horse','FAU-000001':'African_Elephant','FAU-000004':'Bengal_Tiger'}
 assert close['schema']==1 and set(close['animals'])==set(names)
 for id,name in names.items():
  e=close['animals'][id];key='close/'+name+'_close.glb'
  assert e['repository_path']=='assets/runtime/fauna/'+key and e['path']=='res://animal_assets/'+key and e['mesh']==id+'_R0C' and type(e['triangles']) is int and 0<e['triangles']<=8500 and type(e['size']) is int and 0<e['size']<=3*1024**2
  src=repo/e['repository_path'];assert src.is_file() and src.stat().st_size==e['size']
  mapping[key]=(src,e['sha256'])

 def sha(path):
  h=hashlib.sha256()
  with path.open('rb') as f:
   for data in iter(lambda:f.read(1<<20),b''):h.update(data)
  return h.hexdigest()
 for name,(src,expected) in sorted(mapping.items()):
  if not src.is_file() or sha(src)!=expected:raise RuntimeError(f'Canonical asset missing/mismatched: {src}')
 if a.verify_only:
  for name,(_,expected) in sorted(mapping.items()):
   if not (dest/name).is_file() or sha(dest/name)!=expected:raise RuntimeError(f'Staged asset missing/mismatched: {name}')
 else:
  dest.mkdir(parents=True,exist_ok=True)
  for name,(src,expected) in sorted(mapping.items()):
   target=dest/name
   if target.is_file() and sha(target)==expected:continue
   target.parent.mkdir(parents=True,exist_ok=True)
   fd,tmp=tempfile.mkstemp(prefix=target.name+'.',suffix='.tmp',dir=target.parent);os.close(fd)
   try:
    shutil.copyfile(src,tmp)
    if sha(Path(tmp))!=expected:raise RuntimeError('Copy integrity mismatch: '+name)
    os.replace(tmp,target)
   finally:
    if os.path.exists(tmp):os.remove(tmp)
 print('ANIMAL_ASSET_STAGING_OK',len(mapping),'files',sum(src.stat().st_size for src,_ in mapping.values()),'bytes',len(registry['animals']),'canonical model IDs',len(variants),'juvenile visual variants')
if __name__=='__main__':main()
