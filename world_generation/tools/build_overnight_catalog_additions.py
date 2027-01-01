#!/usr/bin/env python3
"""Reproduce the additive Jan 2 production catalog. No historic entries rewritten."""
from __future__ import annotations
import argparse, hashlib, json
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
BASE=ROOT/"tests/fixtures/production_catalog_864.json"
SPEC=ROOT/"tools/overnight_catalog_additions_20270102.json"
def build():
    raw=BASE.read_bytes(); spec=json.loads(SPEC.read_text())
    if hashlib.sha256(raw).hexdigest()!=spec["base_sha256"]:
        raise ValueError("Wrong exact 864 recipe ancestor")
    catalog=json.loads(raw); additions=spec["additions"]
    if len(catalog["recipes"])!=864: raise ValueError("Unexpected ancestor count")
    for key in ("resources","workstations","workstation_sources","technologies"):
        if set(additions[key])&set(catalog[key]): raise ValueError("Existing immutable ID: "+key)
        catalog[key].update(additions[key])
    known={r["id"] for r in catalog["recipes"]}
    for r in additions["recipes"]:
        if r["id"] in known: raise ValueError("Duplicate recipe")
        if not set(r["inputs"])|set(r["outputs"]) <= set(catalog["resources"]): raise ValueError("Unknown exact stock")
        if sum(r["inputs"].values())-sum(r["outputs"].values())!=r["loss_units"]: raise ValueError("Unbalanced abstract stock")
        if r["tech"] not in catalog["technologies"] or r["workstation"] not in catalog["workstations"]: raise ValueError("Unknown technology/station")
        known.add(r["id"]); catalog["recipes"].append(r)
    outputs={x for r in catalog["recipes"] for x in r["outputs"]}; inputs={x for r in catalog["recipes"] for x in r["inputs"]}
    catalog["dependency_report"].update(recipe_count=len(catalog["recipes"]),unique_products=len(outputs),required_external_stock_ids=sorted(inputs-outputs),uncovered_resource_count=len(catalog["resources"])-len(outputs))
    return catalog
if __name__=="__main__":
    p=argparse.ArgumentParser();p.add_argument("--check",action="store_true");a=p.parse_args()
    c=build()
    for path,value in ((ROOT/"data/production_catalog.json",c),(ROOT/"data/production_dependency_report.json",c["dependency_report"])):
        result=(json.dumps(value,ensure_ascii=False,indent=2)+"\n").encode()
        if a.check:
            if path.read_bytes()!=result: raise ValueError("Incorrect catalog bytes "+str(path))
        else: path.write_bytes(result)
    print(f"Additive catalog {len(c['recipes'])} exact recipes, {len(c['resources'])} resources")
