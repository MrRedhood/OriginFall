#!/usr/bin/env python3
"""Audit precise existing plant/crop/geological profile connections.

Static registry evidence, not physical Android visual guarantees. Distinguish
ecology generation eligibility, finite resource lanes, crop field simulation
with proxy presentation, and archived/unconnected art. No source mutations.
"""
import argparse
import collections
import json
import re
from pathlib import Path

def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--root", type=Path, default=Path(__file__).resolve().parents[1])
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()
    root = args.root
    profiles = {}
    for file in sorted((root / "game/data/asset_profiles").glob("*.json")):
        for ident, row in json.loads(file.read_text()).get("records", {}).items():
            if ident in profiles:
                raise ValueError("Duplicate profile " + ident)
            profiles[ident] = row
    art = {row["id"]: row for row in json.loads((root / "data/natural_asset_bindings.json").read_text())}
    life = json.loads((root / "data/plant_ecology_profiles.json").read_text())
    catalog = json.loads((root / "data/production_catalog.json").read_text())
    fields_text = (root / "game/scripts/city_crop_farms.gd").read_text()
    field_assets = json.loads(re.search(r"^const CROP_ASSETS=(\{[^\n]+\})", fields_text, re.M)[1])
    assert len(field_assets) == len(set(field_assets.values()))
    cultivation = (root / "game/scripts/cultivation.gd").read_text()
    # These exact assets are explicit in the currently implemented individual
    # cultivation owner; not generic inferred plant propagation.
    cultivated = set(re.findall(r'^\s*"(PLT-\d+)":\{"resource":', cultivation, re.M))
    cultivated.add(re.search(r'^const ASSET:="(PLT-\d+)"', cultivation, re.M)[1])
    farm_by_asset = {asset: stock for stock, asset in field_assets.items()}
    orchard_text = (root / "game/scripts/city_orchards.gd").read_text()
    orchard_by_asset = {asset: stock for asset, stock in re.findall(r'^\s*"((?:PLT|CRP)-\d+)":\["([^"]+)"', orchard_text, re.M)}
    assert len(orchard_by_asset) == 18
    # Read direct physical source evidence from the existing loose-source
    # owner, not a name match to rocks or deposit meshes.
    surface_stock = {"river_pebble", "river_gravel", "river_sand", "alluvial_clay",
                     "basalt", "limestone", "cobble", "andesite", "pumice", "obsidian",
                     "rhyolite", "scoria", "tuff", "river_freshwater",
                     "lake_freshwater", "oak_branch", "oak_leaf", "willow_branch",
                     "willow_twig", "common_reed_fiber", "common_reed_culm",
                     "common_reed", "bamboo_culm"}
    exact_recipe_outputs = {res for recipe in catalog["recipes"].values()
                            for res in recipe.get("outputs", {})} if isinstance(catalog["recipes"], dict) else {
        res for recipe in catalog["recipes"] for res in recipe.get("outputs", {})}
    result = {}
    for ident, row in sorted(profiles.items()):
        if not ident.startswith(("PLT-", "CRP-", "PRS-", "TRN-")):
            continue
        access = row.get("plant_access", {})
        generation = access.get("generation", "")
        wild = generation == "terrestrial_legacy" or generation.startswith("supplemental_revision_")
        resource = row.get("resource_id")
        resources = list(dict.fromkeys(r for r in [resource, *row.get("visual_alias_resources", [])]
                                       if isinstance(r, str) and r in catalog["resources"]))
        if wild:
            status = "wild_habitat_growth"
        elif ident in farm_by_asset:
            status = "field_growth_proxy_visual"
        elif ident in orchard_by_asset:
            status = "perennial_orchard_proxy_visual"
        elif generation == "marine_candidate_only":
            status = "marine_candidate_not_spawned"
        elif ident.startswith(("PRS-", "TRN-")):
            status = "geological_catalog_or_legacy_art"
        else:
            status = "catalog_only_no_growth"
        result[ident] = {
            "name": row.get("name", ""),
            "status": status,
            "natural_art_binding": ident in art,
            "lifecycle_profile": ident in life,
            "wild_generation_rule": generation if generation else None,
            "current_finite_gather_actions": access.get("current_actions", []) if wild else [],
            "later_era_gather_actions": access.get("later_era_actions", []) if wild else [],
            "field_propagule": farm_by_asset.get(ident),
            "orchard_propagule": orchard_by_asset.get(ident),
            "individual_cultivation": ident in cultivated,
            "exact_resource_ids": resources,
            "existing_loose_source_resource": [r for r in resources if r in surface_stock],
            "existing_recipe_output_resource": [r for r in resources if r in exact_recipe_outputs],
        }
    assert set(farm_by_asset) <= set(result)
    assert all(result[i]["natural_art_binding"] and result[i]["lifecycle_profile"] for i in set(farm_by_asset)|set(orchard_by_asset))
    counts = dict(collections.Counter(r["status"] for r in result.values()))
    payload = {"schema": 1, "scope": "Existing PLT/CRP/PRS/TRN profiles; static exact registry evidence. Field art IDs are cycle metadata and bounded plot visual proxies, not dedicated models placed per crop tile. Geological source stocks are not spawned art or whole deposits.",
               "counts": counts, "rows": result}
    path = root / "natural_runtime_connections.json"
    encoded = json.dumps(payload, sort_keys=True, separators=(",", ":"), ensure_ascii=False) + "\n"
    if args.check:
        if path.read_text() != encoded:
            raise SystemExit("Natural runtime audit stale")
    else:
        path.write_text(encoded)
    print("NATURAL_RUNTIME_CONNECTIONS", len(result), counts,
          "finite_current_wild_gather", sum(bool(r["current_finite_gather_actions"]) for r in result.values()),
          "individual_cultivation", len(cultivated),
          "geology_loose_stock", sum(bool(r["existing_loose_source_resource"]) for r in result.values() if r["status"]=="geological_catalog_or_legacy_art"))

if __name__ == "__main__":
    main()
