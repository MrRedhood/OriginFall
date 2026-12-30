#!/usr/bin/env python3
"""Validate profile coverage against the actual checked repository asset register."""
import json,re,sys,pathlib
root=pathlib.Path(sys.argv[1] if len(sys.argv)>1 else ".").resolve()
base=root/"world_generation/game/data/asset_profiles"
idx=json.loads((base/"index.json").read_text())
source=(root/"completed assets.md").read_text()
primary_rows=re.findall(r"^\| ✅ \| ([\w-]+) \| (.*?) \|",source,re.M)
variant_rows=re.findall(r"^\| ✅ age variant \| (JUV-[\w-]+) \| ([\w-]+) \|",source,re.M)
complete={m[0]:m[1] for m in primary_rows}
variants={m[0]:m[1] for m in variant_rows}
assert len(complete)==len(primary_rows) and len(variants)==len(variant_rows),"Duplicate completed asset or age-variant ID"
# Verify the citizen profiles against their exact independent visual registry.
citizens={k for k in complete if k.startswith("CIT-")}
catalog_path=root/"world_generation/game/data/citizen_visual_registry.json"
if catalog_path.is_file():
    citizen_doc=json.loads(catalog_path.read_text())
    citizen_rows=citizen_doc["archetypes"]
    citizen_ids={r["id"] for r in citizen_rows}
    assert citizen_doc["schema"]==1 and len(citizen_ids)==len(citizen_rows),"Duplicate citizen appearance ID"
    assert citizen_ids==citizens,sorted(citizen_ids^citizens)[:20]
else:
    assert not citizens,"Citizen tracker rows without their separate visual registry"
primary=complete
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
for r in citizen_rows if citizens else []:
    assert records[r["id"]]["citizen_visual"]=={k:r[k] for k in ("species_id","stage","sex","variant","height_m","rig_family")}
    assert not records[r["id"]].get("resource_id")
assert idx["age_variant_count"]==len(variants)
assert set(records)==set(primary)|set(variants),sorted(set(records)^set(primary)^set(variants))[:20]
assert all(v in primary for v in variants.values())
print(f"OriginFall profile coverage: {len(primary)} distinct primary assets, {len(variants)} dedicated age variants, {len(records)} profiles, {len(idx['counts'])} lazy groups; {len(citizens)} checked citizen profiles; {len(complete)} total unique primary visuals")
