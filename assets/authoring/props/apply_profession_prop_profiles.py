#!/usr/bin/env python3
"""Add verified art profiles and icon mappings; leave gameplay, tracking and visual index ownership unchanged.
Run from root after review. Idempotent; never overwrite differing asset IDs.
"""
import json,pathlib,argparse,subprocess
p=argparse.ArgumentParser();p.add_argument('root',type=pathlib.Path);p.add_argument('--additions-root',type=pathlib.Path,default=pathlib.Path(__file__).resolve().parents[3]);a=p.parse_args();root=a.root
base=root/'world_generation/game/data/asset_profiles';icon_path=root/'world_generation/game/data/resource_icon_bindings.json'
def read(f):return json.loads(f.read_text())
def save(f,x):f.write_text(json.dumps(x,ensure_ascii=False,separators=(',',':'))+'\n')
src=a.additions_root/'docs/assets'
m=read(src/'profession_equipment_profile_additions.json')['records']
icons=read(src/'profession_equipment_icon_additions.json')
targets={f:read(f) for f in [base/'PMC.json',base/'index.json',icon_path]}
record=targets[base/'PMC.json']['records'];index=targets[base/'index.json'];bindings=targets[icon_path]
n=0
assert len(record)==index['counts']['PMC']
for k,v in m.items():
 if k in record:assert record[k]==v,'conflicting primary ID '+k
 else:record[k]=v;n+=1
for s in ('packs','assets'):
 for k,v in icons[s].items():
  if k in bindings[s]:assert bindings[s][k]==v,'conflicting icon '+k
  else:bindings[s][k]=v
index['counts']['PMC']+=n;index['primary_count']+=n
index['source']=f"completed assets.md and canonical resource/species/plant registry; {index['primary_count']:,} checked noncitizen primary IDs and {index['age_variant_count']} dedicated age variants (citizen art catalog separate)"
for f,x in targets.items():save(f,x)
subprocess.run(['python',str(root/'world_generation/tools/build_asset_profile_search.py'),'--project',str(root/'world_generation')],check=True)
print('Added',n,'profession reference profiles; no simulation or tracker change')
