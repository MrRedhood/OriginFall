#!/usr/bin/env python3
"""Validate profile coverage against the actual checked repository asset register."""
import json,re,sys,pathlib
root=pathlib.Path(sys.argv[1] if len(sys.argv)>1 else ".").resolve()
base=root/"world_generation/game/data/asset_profiles"
idx=json.loads((base/"index.json").read_text())
source=(root/"completed assets.md").read_text()
primary={m[0]:m[1] for m in re.findall(r"^\| ✅ \| ([\w-]+) \| (.*?) \|",source,re.M)}
variants={m[0]:m[1] for m in re.findall(r"^\| ✅ age variant \| (JUV-[\w-]+) \| ([\w-]+) \|",source,re.M)}
records={}
for k,n in idx["counts"].items():
    blob=json.loads((base/(k+".json")).read_text())
    assert blob["schema"]==1 and len(blob["records"])==n
    for aid,r in blob["records"].items():
        assert aid not in records,aid
        assert all(isinstance(r.get(x),str) and r[x].strip() for x in ("name","description","category","use","find","acquire","source")),aid
        assert not r.get("adult_id") or variants.get(aid)==r["adult_id"],aid
        records[aid]=r
assert idx["primary_count"]==len(primary)
assert idx["age_variant_count"]==len(variants)
assert set(records)==set(primary)|set(variants),sorted(set(records)^set(primary)^set(variants))[:20]
assert all(v in primary for v in variants.values())
print(f"OriginFall profile coverage: {len(primary)} distinct primary assets, {len(variants)} dedicated age variants, {len(records)} profiles, {len(idx['counts'])} lazy groups")
