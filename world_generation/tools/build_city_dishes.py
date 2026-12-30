"""Append reviewed exact PFD dish resources and recipes to pinned 652 predecessor.

No generated placeholder recipes, asset name inference, station changes or source grants.
The previous catalog remains byte-exact for independently reproducible save migration.
"""
from __future__ import annotations

import argparse
import hashlib
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
PREVIOUS = ROOT / "tests/fixtures/production_catalog_652.json"
SHA256 = "a3f9f90143c1cfdc85df75944544968ac25a515cc645f6413a8b573c2c1fe272"
FIELDS = {"id","name","inputs","outputs","loss_units","era","tech","workstation","min_hours","labor_hours","max_workers"}


def build(spec: dict) -> dict:
    raw = PREVIOUS.read_bytes()
    if hashlib.sha256(raw).hexdigest() != SHA256:
        raise ValueError("Predecessor bytes differ from approved 652 source")
    catalog = json.loads(raw)
    identities = set(r["id"] for r in catalog["recipes"])
    original_resources = set(catalog["resources"])
    resources = spec["resources"]
    new_rows = spec["recipes"]
    visuals = spec["visuals"]
    assert isinstance(resources, dict) and isinstance(new_rows, list) and isinstance(visuals, dict)
    assert 1 <= len(new_rows) <= 40
    assert set(resources) == set(visuals)
    assert not original_resources.intersection(resources)
    assert len(set(visuals.values())) == len(visuals)
    for rid, meta in resources.items():
        assert meta["id"] == rid and meta["name"] and meta["category"] == "Food products"
        assert meta["era"] in catalog["eras"]
        assert visuals[rid].startswith("PFD-")
        assert set(meta) == set(catalog["resources"]["flatbread"])
    catalog["resources"].update(resources)
    outputs = set()
    for recipe in new_rows:
        assert set(recipe) == FIELDS, recipe["id"]
        assert recipe["id"] not in identities
        identities.add(recipe["id"])
        assert recipe["era"] in catalog["eras"] and recipe["tech"] in catalog["technologies"]
        assert recipe["workstation"] in catalog["workstations"]
        assert recipe["inputs"] and len(recipe["outputs"]) == 1
        assert set(recipe["inputs"]) <= original_resources
        assert set(recipe["outputs"]) <= set(resources)
        assert not outputs.intersection(recipe["outputs"])
        outputs.update(recipe["outputs"])
        for lane in [recipe["inputs"], recipe["outputs"]]:
            for rid, n in lane.items():
                assert type(n) is int and n > 0
                assert catalog["eras"].index(catalog["resources"][rid]["era"]) <= catalog["eras"].index(recipe["era"])
        assert sum(recipe["inputs"].values()) - sum(recipe["outputs"].values()) == recipe["loss_units"] >= 0
        assert all(type(recipe[field]) is int and recipe[field] > 0 for field in ("min_hours", "labor_hours", "max_workers"))
        catalog["recipes"].append(recipe)
    assert outputs == set(resources)
    # Exact input-water variant of the existing starter at the same actual
    # fermentation house. Surface freshwater already has finite geography.
    if any("sourdough_starter" in r["inputs"] for r in new_rows):
        starter = next(r for r in catalog["recipes"] if r["id"] == "sourdough_starter_stock")
        assert starter["inputs"] == {"wheat_flour": 5, "spring_water": 4}
        variant = dict(starter, id="sourdough_starter_river_water",
                       name="Prepare Sourdough starter from owned river freshwater",
                       inputs={"wheat_flour": 5, "river_freshwater": 4})
        assert variant["id"] not in identities
        catalog["recipes"].append(variant)
    if any("teff_flour" in r["inputs"] for r in new_rows):
        mill = next(r for r in catalog["recipes"] if r["id"] == "mill_teff_grain")
        assert mill["inputs"] == {"teff_grain": 10}
        variant = dict(mill, id="mill_teff_farm_stock", name="Prepare Teff flour from owned farm grain", inputs={"teff": 10})
        assert variant["id"] not in identities
        catalog["recipes"].append(variant)
    produced = {key for r in catalog["recipes"] for key in r["outputs"]}
    required = {key for r in catalog["recipes"] for key in r["inputs"]}
    report = catalog["dependency_report"]
    report.update(recipe_count=len(catalog["recipes"]), unique_products=len(produced),
                  required_external_stock_ids=sorted(required - produced),
                  uncovered_resource_count=len(catalog["resources"]) - len(produced))
    # The new outputs are unique and have only predecessor inputs: no cycle can
    # be introduced into the existing acyclic graph by this extension.
    assert report["cycles"] == []
    return catalog


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--spec", type=Path, required=True)
    parser.add_argument("--check", action="store_true")
    parser.add_argument("--historical", action="store_true", help="Verify exact archived 682 fixture; never write it.")
    args = parser.parse_args()
    catalog = build(json.loads(args.spec.read_text()))
    if args.historical:
        archived = ROOT / "tests/fixtures/production_catalog_682.json"
        encoded = json.dumps(catalog, ensure_ascii=False, indent=2) + "\n"
        assert archived.read_text() == encoded, archived
        print("Exact 682-dish predecessor reproducible")
        return
    if (ROOT / "tests/fixtures/production_catalog_682.json").is_file() and not args.check:
        raise ValueError("Active catalog has a successor; rebuild archived 682 with --historical")
    for name, body in [("production_catalog.json",catalog), ("production_dependency_report.json",catalog["dependency_report"])]:
        path = ROOT / "data" / name
        encoded = json.dumps(body, ensure_ascii=False, indent=2) + "\n"
        if args.check:
            assert path.read_text() == encoded, name
        else:
            path.write_text(encoded)
    print(f"Exact dish catalog: {len(catalog['resources'])} resources, {len(catalog['recipes'])} recipes")


if __name__ == "__main__":
    main()
