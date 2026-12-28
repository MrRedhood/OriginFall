#!/usr/bin/env python3
import json,pathlib,argparse,subprocess,hashlib
p=argparse.ArgumentParser();p.add_argument('root',type=pathlib.Path);p.add_argument('--additions-root',type=pathlib.Path,default=pathlib.Path(__file__).resolve().parents[3]);a=p.parse_args();base=a.root/'world_generation/game/data/asset_profiles';icons=base.parent/'resource_icon_bindings.json'
def read(f):return json.loads(f.read_text())
def save(f,x):f.write_text(json.dumps(x,ensure_ascii=False,separators=(',',':'))+'\n')
src=a.additions_root/'docs/assets';addition=read(src/'camp_fruit_nut_ration_profile_addition.json');new=addition['records'];aliases=addition.get('alias_records',{});raw_refs=addition.get('raw_reference_records',{});ico=read(src/'camp_fruit_nut_ration_icon_addition.json')
targets={f:read(f) for f in (base/'PFS.json',base/'index.json',icons)}
record=targets[base/'PFS.json']['records'];index=targets[base/'index.json'];bind=targets[icons];assert len(record)==index['counts']['PFS']
# Preserve canonical dried-fruit visual reuse, never overwrite it.
assert record['PFS-000072']['resource_id']=='dried_fruit'
assert bind['resources']['camp_dried_wild_forage']['asset_id']=='PFS-000072'
# Only independently verified historical records may be upgraded. All other
# existing identities, aliases, and arbitrary edited profiles remain conflicts.
def fingerprint(row):return hashlib.sha256(json.dumps(row,sort_keys=True,ensure_ascii=False,separators=(',',':')).encode()).hexdigest()
known_ration={
 '1d4184fe5a6bc2979607769afdd268300993ad95e4c28f56e11a7f06cb3fe99b', # original two hearth routes
 '5e86e504a4bf881eb3174f4d2e8984703ba9a121b7b6ee56d9b419ff2f44cbd5', # five hearth routes
 'd173ae5d1d00a657fb56ab5ac2337f74b89e982281f9d60efb2535e3d8364828', # seven actual 505 ration routes
}
known_forage={
 '79cef050653744639f7145dc9cc6e60303ce71cfffacdd70506fbb1651c68ffb', # original four drying routes
 'f298381561ee5a6c4d44f32b90d1fe10236483301b8903ba99960594fc737cad', # nine drying routes
 'df0d310095e5d3c848a3a7b80e951ddf28881fca76a9231c4b931a4a87c95dd3', # nine drying and six 505 downstream routes
}
known_raw={
 'PFS-000006':('wild_fig','0a40695aa57f52e6a93956e58c3cdc5e1aeefc4c8ecec7c054cd55f935b9eac7'),
 'PFS-000008':('tamarind_pod','1ddd04d322a69f34d0619509fd4270e1cd78ec02d2ffeee93cc6192084e5ab32'),
 'PFS-000013':('passion_fruit','aa426dba6b4293f020b977f07207b79abe064df17fb955b70bc36e0192cb5105'),
 'PFS-000035':('brazil_nut','bb304a0dd19e725f4fbfdc3a9d8003a87bc8e96f24135a654b7634f53917fcea'),
}
assert set(new)=={'PFS-000104'} and set(aliases)<= {'PFS-000072'} and set(raw_refs)<=set(known_raw)
catalog=read(a.root/'world_generation/data/production_catalog.json')['recipes']
def exact_links(resource):return [r['id'] for r in catalog if resource in r['inputs'] or resource in r['outputs']]
assert new['PFS-000104']['staged_recipe_links']==exact_links('camp_fruit_nut_ration'),'ration profile requires matching canonical catalog routes; not a recipe backport'
if 'PFS-000072' in aliases:
 assert aliases['PFS-000072'].get('staged_alias_recipe_links')=={'camp_dried_wild_forage':exact_links('camp_dried_wild_forage')},'forage alias requires exact matching canonical routes'
assert new['PFS-000104']['resource_id']=='camp_fruit_nut_ration' and not new['PFS-000104'].get('visual_alias_resources')
n=0
for k,v in new.items():
 if k in record:
  if record[k]!=v:assert fingerprint(record[k]) in known_ration,'conflicting primary ID '+k;record[k]=v
 else:record[k]=v;n+=1
for k,v in aliases.items():
 assert k in record and v['resource_id']=='dried_fruit' and v.get('visual_alias_resources')==['camp_dried_wild_forage']
 if record[k]!=v:
  assert fingerprint(record[k]) in known_forage,'conflicting existing forage visual alias '+k
  record[k]=v
for k,v in raw_refs.items():
 resource,prior_sha=known_raw[k]
 assert k in record and v.get('resource_id')==resource and v.get('staged_recipe_links')==exact_links(resource),'raw profile requires exact matching canonical links'
 if record[k]!=v:
  assert fingerprint(record[k])==prior_sha,'conflicting existing raw stock profile '+k
  record[k]=v
# Correct one exact previously published 160-pixel ration icon revision;
# all unrelated records and asset/profile counts remain unchanged. Reject
# partially migrated or divergent records instead of overriding conflicts.
oldname='camp_fruit_nut_ration_icon.png'
oldrow={'pack':oldname,'rect':[0,0,160,160],'asset_id':'PFS-000104'}
oldrecords={'packs':{oldname:{'repository_path':'assets/icons/food_stocks/'+oldname,'sha256':'721ab9e7a2c12f885361ffa7f817ea30619de79dfeb1ffdfe0e8e0b44593ec54'}},'assets':{'PFS-000104':oldrow},'resources':{'camp_fruit_nut_ration':oldrow}}
legacy=[bind[s].get(k)==v for s,rows in oldrecords.items() for k,v in rows.items()]
if any(legacy):
 assert all(legacy),'partial or unexpected legacy ration icon mapping'
 assert ico['assets']['PFS-000104']['rect']==[0,0,128,128]
 for sec,rs in ico.items():
  if sec in ('packs','assets','resources'):
   for key,val in rs.items():bind[sec][key]=val
for s in ('packs','assets','resources'):
 for k,v in ico[s].items():
  if k in bind[s]:assert bind[s][k]==v,'conflicting icon '+k
  else:bind[s][k]=v
index['counts']['PFS']+=n;index['primary_count']+=n
index['source']=f"completed assets.md and canonical resource/species/plant registry; {index['primary_count']:,} checked noncitizen primary IDs and {index['age_variant_count']} dedicated age variants (citizen art catalog separate)"
for f,x in targets.items():save(f,x)
subprocess.run(['python',str(a.root/'world_generation/tools/build_asset_profile_search.py'),'--project',str(a.root/'world_generation')],check=True)
print('Added',n,'exact camp ration stock profile/icon; existing verified recipe-reference metadata refreshed; no art or ownership changes')
