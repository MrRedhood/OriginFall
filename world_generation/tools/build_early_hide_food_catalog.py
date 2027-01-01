#!/usr/bin/env python3
"""Append exact three witnessed early hide and fur methods without modifying any ancestor record."""
from __future__ import annotations
import argparse, hashlib, json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
BASE = ROOT / "tests/fixtures/production_catalog_1069.json"
SPEC = ROOT / "tools/early_hide_food_catalog_additions.json"
BASE_SHA = "0ddaeee5b32b01e4e364865390304fa986790c6f2cb40b9543d50bf8ec4fed1c"

def build():
    raw = BASE.read_bytes()
    if hashlib.sha256(raw).hexdigest() != BASE_SHA:
        raise ValueError("Wrong exact 1069-rule release")
    catalog = json.loads(raw)
    additions = json.loads(SPEC.read_text())
    if len(catalog["recipes"]) != 1069 or len(additions["recipes"]) != 3:
        raise ValueError("Unexpected recipe count")
    for key in ("resources", "workstations", "workstation_sources", "technologies"):
        if set(additions[key]) & set(catalog[key]):
            raise ValueError("Existing immutable ID: " + key)
        catalog[key].update(additions[key])
    known = {r["id"] for r in catalog["recipes"]}
    for r in additions["recipes"]:
        if r["id"] in known:
            raise ValueError("Duplicate recipe " + r["id"])
        if not (set(r["inputs"]) | set(r["outputs"])) <= set(catalog["resources"]):
            raise ValueError("Unknown exact stock identity")
        if sum(r["inputs"].values()) - sum(r["outputs"].values()) != r["loss_units"]:
            raise ValueError("Unbalanced abstract stock")
        if r["tech"] not in catalog["technologies"] or r["workstation"] not in catalog["workstations"]:
            raise ValueError("Unknown technology/station")
        known.add(r["id"])
        catalog["recipes"].append(r)
    outputs = {x for r in catalog["recipes"] for x in r["outputs"]}
    inputs = {x for r in catalog["recipes"] for x in r["inputs"]}
    catalog["dependency_report"].update(
        recipe_count=len(catalog["recipes"]), unique_products=len(outputs),
        required_external_stock_ids=sorted(inputs - outputs),
        uncovered_resource_count=len(catalog["resources"]) - len(outputs),
    )
    return catalog

if __name__ == "__main__":
    p = argparse.ArgumentParser()
    p.add_argument("--check", action="store_true")
    args = p.parse_args()
    c = build()
    for path, value in ((ROOT / "data/production_catalog.json", c),
                        (ROOT / "data/production_dependency_report.json", c["dependency_report"])):
        result = (json.dumps(value, ensure_ascii=False, indent=2) + "\n").encode()
        if args.check:
            if path.read_bytes() != result:
                raise ValueError("Incorrect catalog bytes " + str(path))
        else:
            path.write_bytes(result)
    print(f"Exact additive early hide and fur catalog: {len(c['recipes'])} recipes, {len(c['resources'])} resources, {len(c['technologies'])} technology tokens")
