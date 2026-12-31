#!/usr/bin/env python3
"""Add exact canon charcoal and game-only wrought-iron stock routes.

The canonical primitive charcoal pit and iron bloomery already exist as
authored visual IDs. The commissioned gameplay plans have separate IDs,
preserving the legacy reference shells. Recipe quantities are abstract
ledger balancing units, never engineering or real-world process guidance.
"""
import argparse
import hashlib
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
BASE = ROOT / "tests/fixtures/production_catalog_848.json"
BASE_SHA = "f20c061ac6bb7386d0dc74f13d13fd43a9c11692a0462ae9a2775103f4e1ee01"

PIT = "BLD-930003"
BLOOM = "BLD-930004"
PIT_SOURCE = "docs/buildings/originfall_buildings_batch_004.md"
BLOOM_SOURCE = "docs/assets/priority_commercial_status_009_010.md"
IDS = ("primitive_pit_charcoal_stock", "bloomery_wrought_iron_stock")

def build():
    raw = BASE.read_bytes()
    if hashlib.sha256(raw).hexdigest() != BASE_SHA:
        raise ValueError("Wrong pinned 848-recipe ancestor")
    catalog = json.loads(raw)
    keys = {row["id"] for row in catalog["recipes"]}
    if len(keys) != 848 or any(key in keys for key in IDS) or "charcoal" in catalog["resources"]:
        raise ValueError("Unexpected predecessor stock or recipe set")
    if any(key in catalog["workstations"] for key in (PIT, BLOOM)):
        raise ValueError("Reserved gameplay plan ID collision")
    # Exact canonical source BLD-000141 Primitive Charcoal Pit:
    # Dry wood → charcoal, gases, condensates, ash. The new logical
    # stock fills the documented omitted catalog resource; no new visual.
    catalog["resources"]["charcoal"] = {
        "id": "charcoal", "name": "Charcoal", "category": "Fuel", "era": "Neolithic",
        "source": "Canonical Primitive Charcoal Pit (BLD-000141), paid commissioned gameplay plan BLD-930003",
        "acquisition": "Complete the exact abstract staffed charcoal stock recipe using owned dry firewood",
        "uses": "Bounded abstract iron-bloomery fuel; no electric energy, actual process or environmental safety claim",
        "source_document": PIT_SOURCE,
    }
    catalog["workstations"][PIT] = "Primitive Charcoal Pit"
    catalog["workstations"][BLOOM] = "Iron Bloomery and Charcoal Yard"
    catalog["workstation_sources"][PIT] = PIT_SOURCE
    catalog["workstation_sources"][BLOOM] = BLOOM_SOURCE
    catalog["technologies"]["fuel.charcoal"] = "Fuel / Charcoal stock preparation"
    catalog["technologies"]["metal.bloomery"] = "Metal / Abstract bloomery stock working"
    # Original source PBL-000177 explicitly describes Iron Age onward
    # iron ore + charcoal → workable iron. Exact canonical stock
    # river_magnetite_sand is sourced by a limited marked-river policy.
    # Account abstract stock losses only; do not claim emissions modeled.
    catalog["recipes"] += [
        {"id": IDS[0], "name": "Prepare charcoal stock at primitive pit",
         "inputs": {"dry_firewood": 10}, "outputs": {"charcoal": 4},
         "loss_units": 6, "era": "Neolithic", "tech": "fuel.charcoal",
         "workstation": PIT, "min_hours": 12, "labor_hours": 6, "max_workers": 2},
        {"id": IDS[1], "name": "Prepare workable iron stock at bloomery",
         "inputs": {"river_magnetite_sand": 10, "charcoal": 4},
         "outputs": {"wrought_iron": 4}, "loss_units": 10,
         "era": "Iron Age", "tech": "metal.bloomery", "workstation": BLOOM,
         "min_hours": 20, "labor_hours": 12, "max_workers": 2},
    ]
    produced = {key for row in catalog["recipes"] for key in row["outputs"]}
    required = {key for row in catalog["recipes"] for key in row["inputs"]}
    catalog["dependency_report"].update(recipe_count=len(catalog["recipes"]),
        unique_products=len(produced),required_external_stock_ids=sorted(required-produced),
        uncovered_resource_count=len(catalog["resources"])-len(produced))
    return catalog

def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()
    catalog = build()
    archive = ROOT / "tests/fixtures/production_catalog_850.json"
    if archive.is_file():
        expected = (json.dumps(catalog, ensure_ascii=False, indent=2) + "\n").encode()
        if archive.read_bytes() != expected:
            raise ValueError("Wrong archived exact 850 catalog")
        print("Exact 850 wrought-iron predecessor reproduced; active successor untouched")
        return
    for path, value in ((ROOT / "data/production_catalog.json", catalog),
                        (ROOT / "data/production_dependency_report.json", catalog["dependency_report"])):
        data = (json.dumps(value, ensure_ascii=False, indent=2) + "\n").encode()
        if args.check:
            if path.read_bytes() != data:
                raise ValueError(f"Unexpected catalog bytes: {path}")
        else:
            path.write_bytes(data)
    print("WROUGHT_IRON_CATALOG 850 exact recipes, 2582 resources; one documented charcoal stock, two additive abstract routes")

if __name__ == "__main__":
    main()
