#!/usr/bin/env python3
"""Add a bounded game-stock pozzolanic concrete route to the paid stone workshop."""
import argparse
import hashlib
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
BASE = ROOT / "tests/fixtures/production_catalog_846.json"
BASE_SHA = "cf518d858c1c9e9db8b9b68b457764abeeb20459709853a35b94a45f1175abc1"
IDS = ("stonework_pumice_aggregate", "stonework_pozzolanic_concrete")


def build():
    raw = BASE.read_bytes()
    if hashlib.sha256(raw).hexdigest() != BASE_SHA:
        raise ValueError("Wrong pinned 846-recipe catalog")
    catalog = json.loads(raw)
    recipes = {row["id"]: row for row in catalog["recipes"]}
    if len(recipes) != 846 or any(i in recipes for i in IDS):
        raise ValueError("Wrong predecessor recipe membership")
    aggregate = recipes["pumice_aggregate"]
    concrete = recipes["concrete"]
    if aggregate["workstation"] != "BLD-000197" or concrete["workstation"] != "BLD-000299":
        raise ValueError("Wrong historical workshop owners")
    if aggregate["outputs"] != {"pumice_crushed_aggregate": 7, "pumice_stone_dust": 2}:
        raise ValueError("Wrong historical aggregate outputs")
    # Abstract inventory units only, not an engineering mixture or strength
    # claim. Concrete remains Industrial; no cement stock is invented.
    alternative = dict(concrete, id=IDS[1], name="Prepare pozzolanic lime-pumice concrete stock",
        inputs={"slaked_lime": 4, "pumice_stone_dust": 2, "pumice_crushed_aggregate": 7,
                "river_sand": 6, "river_freshwater": 2},
        outputs={"concrete_mix": 18}, loss_units=3, workstation="BLD-000195",
        min_hours=6, labor_hours=8)
    catalog["recipes"] += [
        dict(aggregate, id=IDS[0], name="Grade pumice aggregate and dust at stonecutting workshop", workstation="BLD-000195"),
        alternative,
    ]
    produced = {k for row in catalog["recipes"] for k in row["outputs"]}
    required = {k for row in catalog["recipes"] for k in row["inputs"]}
    catalog["dependency_report"].update(recipe_count=len(catalog["recipes"]), unique_products=len(produced),
        required_external_stock_ids=sorted(required-produced), uncovered_resource_count=len(catalog["resources"])-len(produced))
    return catalog


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--check", action="store_true")
    args = ap.parse_args()
    catalog = build()
    archive = ROOT / "tests/fixtures/production_catalog_848.json"
    if archive.is_file():
        expected = (json.dumps(catalog, ensure_ascii=False, indent=2) + "\n").encode()
        if archive.read_bytes() != expected:
            raise ValueError("Wrong archived exact 848 catalog")
        print("Exact 848 pozzolanic predecessor reproduced; active successor untouched")
        return
    for path, value in ((ROOT / "data/production_catalog.json", catalog),
                        (ROOT / "data/production_dependency_report.json", catalog["dependency_report"])):
        data = (json.dumps(value, ensure_ascii=False, indent=2) + "\n").encode()
        if args.check:
            if path.read_bytes() != data:
                raise ValueError(f"Unexpected catalog bytes: {path}")
        else:
            path.write_bytes(data)
    print("POZZOLANIC_CONCRETE_CATALOG 848 exact recipes; two additive game-stock transformations; unchanged historical records")


if __name__ == "__main__":
    main()
