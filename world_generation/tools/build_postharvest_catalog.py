#!/usr/bin/env python3
"""Append exact post-harvest processing methods without rewriting any ancestor."""
from __future__ import annotations
import argparse, hashlib, json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
BASE = ROOT / "tests/fixtures/production_catalog_1072.json"
SPEC = ROOT / "tools/postharvest_catalog_additions.json"
BASE_SHA = "500f12d18c00bc41f24fb20849af76ef2e31126433da6e5aca353f25f65c9e02"

def build():
    raw = BASE.read_bytes()
    if hashlib.sha256(raw).hexdigest() != BASE_SHA:
        raise ValueError("Wrong exact 1072-recipe ancestor")
    catalog = json.loads(raw)
    additions = json.loads(SPEC.read_text())
    if len(catalog["recipes"]) != 1072 or len(additions) != 3:
        raise ValueError("Wrong recipe count")
    known = {r["id"] for r in catalog["recipes"]}
    for r in additions:
        if r["id"] in known or not set(r["inputs"] | r["outputs"]) <= set(catalog["resources"]):
            raise ValueError("Duplicate or unknown exact stock")
        if set(r["inputs"]) & set(r["outputs"]) or sum(r["inputs"].values())-sum(r["outputs"].values()) != r["loss_units"]:
            raise ValueError("Unbalanced or self-producing stock")
        if r["workstation"] not in catalog["workstations"] or r["tech"] not in catalog["technologies"]:
            raise ValueError("Unknown workstation or research method")
        known.add(r["id"])
        catalog["recipes"].append(r)
    inputs = {x for r in catalog["recipes"] for x in r["inputs"]}
    outputs = {x for r in catalog["recipes"] for x in r["outputs"]}
    catalog["dependency_report"].update(recipe_count=len(catalog["recipes"]), unique_products=len(outputs),
      required_external_stock_ids=sorted(inputs-outputs), uncovered_resource_count=len(catalog["resources"])-len(outputs))
    return catalog

if __name__ == "__main__":
    p = argparse.ArgumentParser(); p.add_argument("--check", action="store_true"); args = p.parse_args()
    catalog = build()
    for path,value in ((ROOT/"data/production_catalog.json",catalog),(ROOT/"data/production_dependency_report.json",catalog["dependency_report"])):
        new=(json.dumps(value,ensure_ascii=False,indent=2)+"\n").encode()
        if args.check:
            if path.read_bytes()!=new: raise ValueError("Catalog drift "+str(path))
        else: path.write_bytes(new)
    print("POSTHARVEST_CATALOG 1075 recipes; 2729 resources; exact immutable 1072 ancestor")
