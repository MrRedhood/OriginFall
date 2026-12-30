"""Append reviewed foods, ordinary inventory props and finite orchard propagules.

Pinned exact 742 ancestor. Existing stock/recipe meanings never mutated.
New ingredient chains are accepted only in reviewed topological order.
"""
from __future__ import annotations

import argparse
import hashlib
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
PREVIOUS = ROOT / "tests/fixtures/production_catalog_742.json"
SHA256 = "3bf1f6571db60cebf8dbbf97dbda991e828f1c9c68824f8a0c0a1496bff1832f"
FIELDS = {"id","name","inputs","outputs","loss_units","era","tech","workstation","min_hours","labor_hours","max_workers"}
ORCHARD = (
    ("peach_pit", "Peach pit", "peach", "PLT-000118"),
    ("plum_pit", "Plum pit", "plum", "PLT-000119"),
    ("apricot_pit", "Apricot pit", "apricot", "PLT-000120"),
    ("cherry_pit", "Cherry pit", "cherry", "PLT-000121"),
    ("orange_seed", "Orange seed", "orange", "PLT-000125"),
    ("lemon_seed", "Lemon seed", "lemon", "PLT-000126"),
    ("lime_seed", "Lime seed", "lime", "PLT-000127"),
    ("pomegranate_seed", "Pomegranate seed", "pomegranate", "PLT-000129"),
    ("mango_seed", "Mango seed", "mango", "PLT-000130"),
)


def append(catalog: dict, spec: dict, food: bool) -> None:
    available = set(catalog["resources"])
    identities = {r["id"] for r in catalog["recipes"]}
    resources, rows, visuals = spec["resources"], spec["recipes"], spec["visuals"]
    assert all(isinstance(x, dict) for x in [resources, visuals]) and isinstance(rows, list)
    assert set(resources) == set(visuals) | set(spec.get("unpictured", []))
    assert not set(visuals).intersection(spec.get("unpictured", []))
    assert not available.intersection(resources)
    assert len(set(visuals.values())) == len(visuals)
    assert all(v.startswith(("PFD-","PFS-") if food else ("FOD-","HUT-","APE-")) for v in visuals.values())
    if food:
        assert set(spec["unpictured"]) == {"rice_flour"}
        assert set(spec["edible"]) == {id for id in resources if id.startswith("dish_")} | {"wheat_grain_flakes","wheat_puffed_grain","wheat_sprouted_grain"}
    else:
        assert not spec.get("edible")
    for rid, meta in resources.items():
        assert meta["id"] == rid and meta["name"] and meta["era"] in catalog["eras"]
        assert set(meta) == set(catalog["resources"]["flatbread"])
        assert meta["category"] == ("Food products" if food else "Construction products")
    catalog["resources"].update(resources)
    produced = set()
    for row in rows:
        assert set(row) == FIELDS and row["id"] not in identities
        identities.add(row["id"])
        assert row["era"] in catalog["eras"] and row["tech"] in catalog["technologies"]
        assert row["workstation"] in catalog["workstations"]
        assert row["inputs"] and len(row["outputs"]) == 1 and set(row["inputs"]) <= available
        assert set(row["outputs"]) <= set(resources) and not produced.intersection(row["outputs"])
        for lane in [row["inputs"], row["outputs"]]:
            for rid, amount in lane.items():
                assert type(amount) is int and amount > 0
                assert catalog["eras"].index(catalog["resources"][rid]["era"]) <= catalog["eras"].index(row["era"])
        assert sum(row["inputs"].values()) - sum(row["outputs"].values()) == row["loss_units"] >= 0
        assert all(type(row[k]) is int and row[k] > 0 for k in ("min_hours", "labor_hours", "max_workers"))
        produced.update(row["outputs"]); available.update(row["outputs"])
        catalog["recipes"].append(row)
    assert produced == set(resources)


def build(food: dict, ordinary: dict) -> dict:
    raw = PREVIOUS.read_bytes()
    assert hashlib.sha256(raw).hexdigest() == SHA256, "Pinned previous catalog mismatch"
    catalog = json.loads(raw)
    assert len(catalog["resources"]) == 2478 and len(catalog["recipes"]) == 742
    append(catalog, food, True)
    append(catalog, ordinary, False)
    resources = catalog["resources"]
    for seed_id, name, crop_id, visual_id in ORCHARD:
        assert seed_id not in resources and crop_id in resources
        assert catalog["eras"].index(resources[crop_id]["era"]) <= catalog["eras"].index("Neolithic")
        resources[seed_id] = {
            "id": seed_id,
            "name": name,
            "category": "Crop-specific resources",
            "era": "Neolithic",
            "source": "Finite habitat-matched wilderness orchard propagation source in V2 flora revision 13. Orchard tree visual " + visual_id + ".",
            "acquisition": "Collect valid reachable finite propagule stock; reserve it for actual orchard tree planting.",
            "uses": "Planting stock only for " + resources[crop_id]["name"] + " (" + crop_id + "); not edible raw ration stock, not automatically returned at harvest.",
            "source_document": "game/scripts/wild_seed_sites.gd",
        }
    produced = {key for r in catalog["recipes"] for key in r["outputs"]}
    required = {key for r in catalog["recipes"] for key in r["inputs"]}
    report = catalog["dependency_report"]
    report.update(recipe_count=len(catalog["recipes"]), unique_products=len(produced),
                  required_external_stock_ids=sorted(required - produced),
                  uncovered_resource_count=len(resources) - len(produced))
    assert report["cycles"] == []
    return catalog


def main() -> None:
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--food", type=Path, default=ROOT / "game/data/city_food_stock_rev12.json")
    p.add_argument("--ordinary", type=Path, default=ROOT / "game/data/city_ordinary_stock.json")
    p.add_argument("--check", action="store_true")
    p.add_argument("--historical", action="store_true", help="Verify archived exact 787 snapshot without writing it.")
    args = p.parse_args()
    catalog = build(json.loads(args.food.read_text()), json.loads(args.ordinary.read_text()))
    if args.historical:
        archived = ROOT / "tests/fixtures/production_catalog_787.json"
        encoded = json.dumps(catalog, ensure_ascii=False, indent=2) + "\n"
        assert archived.read_text() == encoded, archived
        print("Exact 787 food/ordinary/orchard predecessor reproducible")
        return
    if (ROOT / "tests/fixtures/production_catalog_787.json").is_file() and not args.check:
        raise ValueError("Active catalog has a successor; verify archived 787 with --historical")
    for name, body in [("production_catalog.json", catalog), ("production_dependency_report.json", catalog["dependency_report"])]:
        path = ROOT / "data" / name
        encoded = json.dumps(body, ensure_ascii=False, indent=2) + "\n"
        if args.check:
            assert path.read_text() == encoded, name
        else:
            path.write_text(encoded)
    print("Food, ordinary inventory and orchard extension:", len(catalog["resources"]), "resources,", len(catalog["recipes"]), "recipes")


if __name__ == "__main__":
    main()
