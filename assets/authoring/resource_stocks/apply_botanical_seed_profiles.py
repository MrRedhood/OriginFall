#!/usr/bin/env python3
"""Add exact reserved seed stock profile and icon mappings without altering gameplay."""
from pathlib import Path
import hashlib,json,sys,subprocess,argparse
p=argparse.ArgumentParser();p.add_argument('root',type=Path);p.add_argument('--additions-root',type=Path,default=Path(__file__).resolve().parents[3]);a=p.parse_args()
repo=a.root.resolve();source=a.additions_root.resolve();base=repo/'world_generation/game/data/asset_profiles';icon=base.parent/'resource_icon_bindings.json'
def read(p):return json.loads(p.read_text())
def save(p,x):p.write_text(json.dumps(x,ensure_ascii=False,separators=(',',':'))+'\n')
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def digest(x):return hashlib.sha256(json.dumps(x,ensure_ascii=False,sort_keys=True,separators=(',',':')).encode()).hexdigest()
manifest=read(source/'docs/assets/botanical_seed_stocks_manifest.json');updates=read(source/'docs/assets/botanical_seed_stocks_profile_additions.json')['records'];ico=read(source/'docs/assets/botanical_seed_stocks_icon_additions.json')
ids={'PRS-000201':'nettle_seed','PRS-000202':'plantain_herb_seed'}
assert set(updates)==set(ids)=={r['id'] for r in manifest['records']}
catalog=read(repo/'world_generation/data/production_catalog.json')
prs=read(base/'PRS.json');index=read(base/'index.json');icons=read(icon);records=prs['records']
assert len(records)==int(index['counts']['PRS'])
n=0
for r in manifest['records']:
 aid=r['id'];rid=ids[aid];profile=updates[aid]
 assert r['resource_id']==rid==profile['resource_id'] and digest(catalog['resources'][rid])==r['canonical_resource_sha256']
 assert sha(repo/r['pack'])==r['pack_sha256'] and sha(repo/r['source'])==r['source_sha256']
 assert sha(repo/r['icon_pack']['repository_path'])==r['icon_pack']['sha256']
 assert all(v.get('resource_id')!=rid for k,v in records.items() if k!=aid),'Duplicate direct resource stock profile'
 if aid in records:assert records[aid]==profile,'Conflicting canonical asset ID'
 else:records[aid]=profile;n+=1
for sec in ('packs','assets','resources'):
 for k,v in ico[sec].items():
  if k in icons[sec]:assert icons[sec][k]==v,'Conflicting exact icon mapping '+k
  else:icons[sec][k]=v
index['counts']['PRS']+=n;index['primary_count']+=n
index['source']=f"completed assets.md and canonical resource/species/plant registry; {index['primary_count']:,} checked noncitizen primary IDs and {index['age_variant_count']} dedicated age variants (citizen art catalog separate)"
for f,d in ((base/'PRS.json',prs),(base/'index.json',index),(icon,icons)):save(f,d)
subprocess.run(['python',str(repo/'world_generation/tools/build_asset_profile_search.py'),'--project',str(repo/'world_generation')],check=True)
print('BOTANICAL_SEED_PROFILE_UPDATE',n,'exact new resource stock profiles and icon mappings; no canonical catalog or plant-profile mutation')
