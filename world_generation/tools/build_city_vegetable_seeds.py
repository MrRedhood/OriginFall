"""Append twelve exact finite wilderness vegetable propagation resources.

The validated 682-recipe predecessor is kept byte-for-byte. Existing crop
outputs and recipe semantics are unchanged; seed stock itself is not food.
Also append one approved non-clinical abstract herbal-care stock recipe.
"""
from __future__ import annotations

import argparse
import hashlib
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
PREVIOUS = ROOT / "tests/fixtures/production_catalog_682.json"
SHA256 = "0e0c19ebd8f293deb172ae6bfe9c19b073fcba1e54ff30cd9a95160a22abd787"
CROPS = (
    ("carrot", "PLT-000098"),
    ("turnip", "PLT-000099"),
    ("beetroot", "PLT-000100"),
    ("radish", "PLT-000102"),
    ("onion", "PLT-000103"),
    ("cabbage", "PLT-000106"),
    ("lettuce", "PLT-000108"),
    ("cucumber", "PLT-000109"),
    ("pumpkin", "PLT-000110"),
    ("tomato", "PLT-000112"),
    ("eggplant", "PLT-000113"),
    ("spinach", "PLT-000115"),
)


def build() -> dict:
    raw = PREVIOUS.read_bytes()
    if hashlib.sha256(raw).hexdigest() != SHA256:
        raise ValueError("Pinned 682-recipe predecessor changed")
    catalog = json.loads(raw)
    resources = catalog["resources"]
    assert len(resources) == 2398 and len(catalog["recipes"]) == 682
    for crop_id, visual_id in CROPS:
        crop = resources[crop_id]
        assert crop["era"] == "Neolithic"
        seed_id = crop_id + "_seed"
        assert seed_id not in resources
        resources[seed_id] = {
            "id": seed_id,
            "name": crop["name"] + " seed",
            "category": "Crop-specific resources",
            "era": "Neolithic",
            "source": "Finite habitat-matched wilderness propagule cache in V2 flora revision 11. Crop visual " + visual_id + ".",
            "acquisition": "Survey and collect a valid reachable finite source, then reserve owned seed stock for the corresponding Neolithic field.",
            "uses": "Propagation of " + crop["name"] + " (" + crop_id + ") in the appropriate growing season; this seed stock is not a ready food ration or a renewable grant.",
            "source_document": "game/scripts/wild_seed_sites.gd"
        }
    station = "BLD-000841"
    tech = "medical.herbal_supply"
    assert station not in catalog["workstations"] and station not in catalog["workstation_sources"]
    assert tech not in catalog["technologies"]
    catalog["workstations"][station] = "Herbal Care Medical Supply Facility"
    catalog["workstation_sources"][station] = "assets/qa/medical_supply_facilities_085_manifest.json"
    catalog["technologies"][tech] = "Abstract herbal care supply preparation"
    recipe = {
        "id": "herbal_care_supply_kit",
        "name": "Prepare abstract herbal care supply kit",
        "inputs": {"plantain_leaf": 4, "linen_cloth": 2},
        "outputs": {"herbal_poultice": 4},
        "loss_units": 2,
        "era": "Medieval",
        "tech": tech,
        "workstation": station,
        "min_hours": 4,
        "labor_hours": 5,
        "max_workers": 2,
    }
    assert all(r["id"] != recipe["id"] and "herbal_poultice" not in r["outputs"] for r in catalog["recipes"])
    assert set(recipe["inputs"] | recipe["outputs"]) <= set(resources)
    assert sum(recipe["inputs"].values()) - sum(recipe["outputs"].values()) == recipe["loss_units"]
    catalog["recipes"].append(recipe)
    produced = {key for r in catalog["recipes"] for key in r["outputs"]}
    required = {key for r in catalog["recipes"] for key in r["inputs"]}
    report = catalog["dependency_report"]
    report.update(recipe_count=len(catalog["recipes"]), unique_products=len(produced),
                  required_external_stock_ids=sorted(required - produced),
                  uncovered_resource_count=len(resources) - len(produced))
    # New output has no old recipe producing it; verify no old recipe uses it
    # before preserving the acyclic contract.
    assert not any("herbal_poultice" in r["inputs"] for r in catalog["recipes"])
    assert report["cycles"] == []
    return catalog


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true")
    parser.add_argument("--historical", action="store_true", help="Verify exact archived 683 fixture; never write it.")
    args = parser.parse_args()
    catalog = build()
    if args.historical:
        archived = ROOT / "tests/fixtures/production_catalog_683.json"
        encoded = json.dumps(catalog, ensure_ascii=False, indent=2) + "\n"
        assert archived.read_text() == encoded, archived
        print("Exact 683 vegetable-and-care predecessor reproducible")
        return
    if (ROOT / "tests/fixtures/production_catalog_683.json").is_file() and not args.check:
        raise ValueError("Active catalog has a successor; verify archived 683 with --historical")
    for name, body in [("production_catalog.json", catalog), ("production_dependency_report.json", catalog["dependency_report"])]:
        path = ROOT / "data" / name
        encoded = json.dumps(body, ensure_ascii=False, indent=2) + "\n"
        if args.check:
            assert path.read_text() == encoded, name
        else:
            path.write_text(encoded)
    print(f"Vegetable propagation catalog: {len(catalog['resources'])} resources, {len(catalog['recipes'])} recipes (682 preserved + 1 care supply recipe)")


if __name__ == "__main__":
    main()
