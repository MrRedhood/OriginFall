#!/usr/bin/env python3
"""Add bounded, abstract game-stock lime transformations to actual workshops."""
import argparse
import hashlib
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
BASE = ROOT / "tests/fixtures/production_catalog_843.json"
BASE_SHA = "abb59fdca7d3f549368fb1ca4fb8dc8d17d39eee2cec02da11ad82b33d89e316"
IDS = ("village_kiln_quicklime", "stonework_slaked_lime", "stonework_lime_mortar")


def build():
    raw = BASE.read_bytes()
    if hashlib.sha256(raw).hexdigest() != BASE_SHA:
        raise ValueError("Wrong pinned 843-recipe catalog")
    catalog = json.loads(raw)
    recipes = {row["id"]: row for row in catalog["recipes"]}
    if len(recipes) != 843 or any(i in recipes for i in IDS):
        raise ValueError("Wrong predecessor recipe membership")
    original = recipes["mortar"]
    if original["workstation"] != "BLD-000298" or original["tech"] != "masonry.mortar":
        raise ValueError("Wrong historical mortar owner")
    # Quantities are abstract inventory units, not a real-world chemical
    # formulation. No new station, resource, entitlement or free stock.
    fields = dict(era=original["era"], tech=original["tech"], max_workers=2)
    catalog["recipes"] += [
        dict(id=IDS[0], name="Prepare quicklime at village kiln", inputs={"limestone": 10, "dry_firewood": 2},
             outputs={"quicklime": 8}, loss_units=4, workstation="BLD-000040",
             min_hours=12, labor_hours=6, **fields),
        dict(id=IDS[1], name="Prepare slaked lime at stonecutting workshop", inputs={"quicklime": 8, "river_freshwater": 2},
             outputs={"slaked_lime": 8}, loss_units=2, workstation="BLD-000195",
             min_hours=3, labor_hours=5, **fields),
        dict(original, id=IDS[2], name="Prepare lime mortar at stonecutting workshop", workstation="BLD-000195"),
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
    archived = ROOT / "tests/fixtures/production_catalog_846.json"
    if archived.is_file():
        data = (json.dumps(catalog, ensure_ascii=False, indent=2) + "\n").encode()
        if archived.read_bytes() != data:
            raise ValueError("Wrong archived 846 catalog")
        print("Exact 846 lime-material predecessor reproduced; active successor untouched")
        return
    for path, value in ((ROOT / "data/production_catalog.json", catalog),
                        (ROOT / "data/production_dependency_report.json", catalog["dependency_report"])):
        data = (json.dumps(value, ensure_ascii=False, indent=2) + "\n").encode()
        if args.check:
            if path.read_bytes() != data:
                raise ValueError(f"Unexpected catalog bytes: {path}")
        else:
            path.write_bytes(data)
    print("LIME_MATERIAL_CATALOG 846 exact recipes; three additive game-stock transformations; unchanged historical records")


if __name__ == "__main__":
    main()
