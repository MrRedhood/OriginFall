#!/usr/bin/env python3
"""Build compact name/category lookup from the exact verified profile shards.

No model paths, instances, ownership or gameplay permissions are inferred.
"""
import argparse,json,pathlib
p=argparse.ArgumentParser();p.add_argument('--project',type=pathlib.Path,default=pathlib.Path(__file__).resolve().parents[1]);p.add_argument('--check',action='store_true');a=p.parse_args()
base=a.project/'game/data/asset_profiles'
idx=json.loads((base/'index.json').read_text());rows=[];seen=set()
for shard,count in idx['counts'].items():
 doc=json.loads((base/(shard+'.json')).read_text());assert doc['schema']==1 and len(doc['records'])==count
 for aid,rec in doc['records'].items():
  assert aid not in seen;seen.add(aid)
  vals=[aid,rec['name'],rec['category'],str(rec.get('era',''))];assert all(isinstance(v,str) and len(v)<=300 for v in vals)
  rows.append(vals)
assert len(rows)==idx['primary_count']+idx['age_variant_count']
rows.sort(key=lambda row:(row[1].casefold(),row[0]))
serialized=json.dumps({'schema':1,'rows':rows},ensure_ascii=False,separators=(',',':'))+'\n'
f=base/'search_index.json'
assert len(serialized.encode())<=1024**2 and len(rows)<=20000
if a.check:assert f.read_text()==serialized,'stale asset reference index; rebuild'
else:f.write_text(serialized)
print(f'{len(rows)} exact reference rows; {len(serialized.encode())} bytes')
