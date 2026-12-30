"""Append reviewed prepared dishes, ordinary apparel and field propagation stock.

Pinned 683 predecessor is immutable. No generic inferred recipes, equipment
benefits, stock grants, additional prerequisites or changed old meanings.
"""
from __future__ import annotations

import argparse
import hashlib
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
PREVIOUS = ROOT / "tests/fixtures/production_catalog_683.json"
SHA256 = "07b70fb3b498c42768dec33ac6d6a01300fab895719e17b883c0b7901e27dded"
FIELDS = {"id","name","inputs","outputs","loss_units","era","tech","workstation","min_hours","labor_hours","max_workers"}
PROPAGULES = (
    ("cassava_stem_cutting", "Cassava stem cutting", "cassava_root", "PLT-000096"),
    ("parsnip_seed", "Parsnip seed", "parsnip", "PLT-000101"),
    ("leek_seed", "Leek seed", "leek", "PLT-000105"),
    ("kale_seed", "Kale seed", "kale", "PLT-000107"),
    ("squash_seed", "Squash seed", "squash", "PLT-000111"),
    ("okra_seed", "Okra seed", "okra", "PLT-000114"),
    ("sugar_beet_seed", "Sugar beet seed", "sugar_beet_root", "PLT-000136"),
    ("pineapple_crown", "Pineapple crown", "pineapple", "PLT-000131"),
    ("vetiver_slip", "Vetiver slip", "vetiver_root", "CRP-000191"),
)


def append_recipes(catalog: dict, spec: dict, visual_prefix: str) -> None:
    original = set(catalog["resources"])
    identities = {r["id"] for r in catalog["recipes"]}
    resources, rows, visuals = spec["resources"], spec["recipes"], spec["visuals"]
    assert isinstance(resources, dict) and isinstance(rows, list) and isinstance(visuals, dict)
    assert 1 <= len(rows) <= 40
    assert set(resources) == set(visuals)
    assert not original.intersection(resources)
    assert len(set(visuals.values())) == len(visuals)
    assert all(v.startswith(visual_prefix) for v in visuals.values())
    for rid, meta in resources.items():
        assert meta["id"] == rid and meta["name"] and meta["era"] in catalog["eras"]
        assert set(meta) == set(catalog["resources"]["flatbread"])
        assert meta["category"] == "Food products" if visual_prefix == "PFD-" else meta["category"] in {"Textile products","Clothing and footwear","Clothes","Clothing"}
    catalog["resources"].update(resources)
    outputs = set()
    for row in rows:
        assert set(row) == FIELDS and row["id"] not in identities
        identities.add(row["id"])
        assert row["era"] in catalog["eras"] and row["tech"] in catalog["technologies"]
        assert row["workstation"] in catalog["workstations"]
        assert row["inputs"] and len(row["outputs"]) == 1 and set(row["inputs"]) <= original
        assert set(row["outputs"]) <= set(resources) and not outputs.intersection(row["outputs"])
        for lane in [row["inputs"], row["outputs"]]:
            for rid, amount in lane.items():
                assert type(amount) is int and amount > 0
                assert catalog["eras"].index(catalog["resources"][rid]["era"]) <= catalog["eras"].index(row["era"])
        assert sum(row["inputs"].values()) - sum(row["outputs"].values()) == row["loss_units"] >= 0
        assert all(type(row[k]) is int and row[k] > 0 for k in ("min_hours", "labor_hours", "max_workers"))
        outputs.update(row["outputs"])
        catalog["recipes"].append(row)
    assert outputs == set(resources)


def build(dishes: dict, apparel: dict) -> dict:
    raw = PREVIOUS.read_bytes()
    if hashlib.sha256(raw).hexdigest() != SHA256:
        raise ValueError("Pinned 683 predecessor changed")
    catalog = json.loads(raw)
    assert len(catalog["resources"]) == 2410 and len(catalog["recipes"]) == 683
    append_recipes(catalog, dishes, "PFD-")
    append_recipes(catalog, apparel, "WEA-")
    resources = catalog["resources"]
    for seed_id, name, crop_id, visual_id in PROPAGULES:
        assert seed_id not in resources and crop_id in resources
        assert catalog["eras"].index(resources[crop_id]["era"]) <= catalog["eras"].index("Neolithic")
        resources[seed_id] = {
            "id": seed_id,
            "name": name,
            "category": "Crop-specific resources",
            "era": "Neolithic",
            "source": "Finite habitat-matched wilderness field propagation source in V2 flora revision 12. Crop visual " + visual_id + ".",
            "acquisition": "Survey and collect valid reachable finite propagule stock; reserve it for the appropriate Neolithic field.",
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
    p.add_argument("--dishes", type=Path, default=ROOT / "game/data/city_prepared_dishes_rev11.json")
    p.add_argument("--apparel", type=Path, default=ROOT / "game/data/city_apparel_stock.json")
    p.add_argument("--check", action="store_true")
    p.add_argument("--historical", action="store_true", help="Verify archived 742 data without writing it.")
    args = p.parse_args()
    catalog = build(json.loads(args.dishes.read_text()), json.loads(args.apparel.read_text()))
    if args.historical:
        archived = ROOT / "tests/fixtures/production_catalog_742.json"
        encoded = json.dumps(catalog, ensure_ascii=False, indent=2) + "\n"
        assert archived.read_text() == encoded, archived
        print("Exact 742 stock predecessor reproducible")
        return
    if (ROOT / "tests/fixtures/production_catalog_742.json").is_file() and not args.check:
        raise ValueError("Active catalog has a successor; verify archived 742 with --historical")
    for name, body in [("production_catalog.json", catalog), ("production_dependency_report.json", catalog["dependency_report"])]:
        path = ROOT / "data" / name
        encoded = json.dumps(body, ensure_ascii=False, indent=2) + "\n"
        if args.check:
            assert path.read_text() == encoded, name
        else:
            path.write_text(encoded)
    print("Stock extension:", len(catalog["resources"]), "resources,", len(catalog["recipes"]), "recipes")


if __name__ == "__main__":
    main()
