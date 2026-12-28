#!/usr/bin/env python3
import json,pathlib,argparse,subprocess
p=argparse.ArgumentParser();p.add_argument('root',type=pathlib.Path);p.add_argument('--additions-root',type=pathlib.Path,default=pathlib.Path(__file__).resolve().parents[3]);a=p.parse_args();base=a.root/'world_generation/game/data/asset_profiles';icons=base.parent/'resource_icon_bindings.json'
def read(f):return json.loads(f.read_text())
def save(f,x):f.write_text(json.dumps(x,ensure_ascii=False,separators=(',',':'))+'\n')
src=a.additions_root/'docs/assets';new=read(src/'camp_fruit_nut_ration_profile_addition.json')['records'];ico=read(src/'camp_fruit_nut_ration_icon_addition.json')
targets={f:read(f) for f in (base/'PFS.json',base/'index.json',icons)}
record=targets[base/'PFS.json']['records'];index=targets[base/'index.json'];bind=targets[icons];assert len(record)==index['counts']['PFS']
# Preserve canonical dried-fruit visual reuse, never overwrite it.
assert record['PFS-000072']['resource_id']=='dried_fruit'
assert bind['resources']['camp_dried_wild_forage']['asset_id']=='PFS-000072'
n=0
for k,v in new.items():
 if k in record:assert record[k]==v,'conflicting primary ID '+k
 else:record[k]=v;n+=1
for s in ('packs','assets','resources'):
 for k,v in ico[s].items():
  if k in bind[s]:assert bind[s][k]==v,'conflicting icon '+k
  else:bind[s][k]=v
index['counts']['PFS']+=n;index['primary_count']+=n
index['source']=f"completed assets.md and canonical resource/species/plant registry; {index['primary_count']:,} checked noncitizen primary IDs and {index['age_variant_count']} dedicated age variants (citizen art catalog separate)"
for f,x in targets.items():save(f,x)
subprocess.run(['python',str(a.root/'world_generation/tools/build_asset_profile_search.py'),'--project',str(a.root/'world_generation')],check=True)
print('Added',n,'exact camp ration stock profile/icon; no gameplay, recipe or shared visual alias changes')
