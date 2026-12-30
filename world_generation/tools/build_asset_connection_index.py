#!/usr/bin/env python3
"""Generate compact exact identity evidence for the full existing asset guide.

No invented name matching, no new visual model, no stock or spawn grant. Live
construction/field/roster owners make final admission decisions in GDScript.
"""
import argparse
import json
from pathlib import Path

def main():
    ap=argparse.ArgumentParser()
    ap.add_argument("--root",type=Path,default=Path(__file__).resolve().parents[1])
    ap.add_argument("--check",action="store_true")
    a=ap.parse_args(); root=a.root; base=root/"game/data/asset_profiles"
    meta=json.loads((base/"index.json").read_text())
    ref=json.loads((base/"search_index.json").read_text())["rows"]
    records={}
    for file in sorted(base.glob("*.json")):
        doc=json.loads(file.read_text())
        for ident,p in doc.get("records",{}).items():
            if ident in records: raise ValueError(f"Duplicate source profile {ident}")
            records[ident]=p
    ids=[r[0] for r in ref]
    assert len(ids)==len(set(ids))==meta["primary_count"]+meta["age_variant_count"]==len(records)
    assert set(ids)==set(records)
    catalog=json.loads((root/"data/production_catalog.json").read_text())
    resource_ids=set(catalog["resources"])
    roster=json.loads((root/"game/data/v1_core_manifest.json").read_text())
    fauna={r["id"]:r["state"] for r in roster["animals"]}
    citizens={r["id"] for r in roster["citizens"]}
    natural={r["id"] for r in roster["natural_support"]}
    vehicles={r["id"] for r in roster["vehicles"]}
    rows={}
    for ident in sorted(ids):
        p=records[ident]
        exact=[]
        # The profile source already verifies these explicit identifiers;
        # never infer equality from the spelling of an asset/resource name.
        for resource in [p.get("resource_id")]+p.get("visual_alias_resources",[]):
            if isinstance(resource,str) and resource in resource_ids and resource not in exact:exact.append(resource)
        plant=p.get("plant_access",{})
        generation=plant.get("generation","")
        revision=-1
        if generation=="terrestrial_legacy":revision=0
        elif generation.startswith("supplemental_revision_"):
            revision=int(generation.split("_")[2])
        core=("fauna_spawn" if fauna.get(ident)=="active" else "fauna_life" if ident in fauna else
              "citizen" if ident in citizens else "natural_visual" if ident in natural else
              "vehicle_visual" if ident in vehicles else "")
        # Raw catalog-only crop/plant references do not authorize growing or
        # stock. Crop-field owner and world flora revision are checked live.
        rows[ident]=[exact,revision,core]
    payload={"schema":1,"primary_count":meta["primary_count"],"age_variant_count":meta["age_variant_count"],"rows":rows}
    encoded=json.dumps(payload,separators=(",",":"),sort_keys=True,ensure_ascii=False)+"\n"
    target=root/"game/data/asset_connections.json"
    if a.check:
        if not target.exists() or target.read_text()!=encoded: raise SystemExit("asset connection index stale; regenerate after authoritative profile updates")
    else: target.write_text(encoded)
    print(f"ASSET_CONNECTION_INDEX {len(rows)} exact ids, {len(encoded.encode())} bytes, {sum(bool(v[0]) for v in rows.values())} resource-linked profiles")
if __name__=="__main__":main()
