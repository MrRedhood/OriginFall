"""Append the two reviewed genuine adobe manufacturing stages.

All quantities are abstract game stock; not real construction or safety guidance.
Previous 787 recipes/resources retain exact identifiers and semantics.
"""
from __future__ import annotations

import argparse
import hashlib
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
PREVIOUS = ROOT / "tests/fixtures/production_catalog_787.json"
SHA256 = "6fdfee2a8157702bf34faee8aac0e3e725566b907fa94fd2f2025214f9db635b"
STATIONS = {
    "BLD-000251": ("Adobe Clay Preparation Yard", "assets/qa/clay_preparation_026_manifest.json"),
    "BLD-000271": ("Adobe Brickworks", "assets/qa/masonry_brickworks_028_manifest.json"),
}
TECH = "masonry.adobe"


def build() -> dict:
    raw = PREVIOUS.read_bytes()
    assert hashlib.sha256(raw).hexdigest() == SHA256, "Pinned predecessor changed"
    catalog = json.loads(raw)
    assert len(catalog["resources"]) == 2532 and len(catalog["recipes"]) == 787
    resources = catalog["resources"]
    assert TECH not in catalog["technologies"]
    catalog["technologies"][TECH] = "Adobe material preparation and non-fired curing"
    for station, (name, source) in STATIONS.items():
        assert station not in catalog["workstations"] and station not in catalog["workstation_sources"]
        catalog["workstations"][station] = name
        catalog["workstation_sources"][station] = source
    rows = (
        ("adobe_mix", "Adobe mix", "BLD-000251", "prepare_adobe_mix",
         {"alluvial_clay":10,"river_sand":4,"common_reed_fiber":2,"river_freshwater":2}, 16, 4, 5),
        ("adobe_brick", "Adobe brick", "BLD-000271", "cure_adobe_brick",
         {"adobe_mix":16}, 12, 48, 6),
    )
    for resource, name, station, recipe, ins, out, duration, labor in rows:
        assert resource not in resources and set(ins) <= set(resources)
        assert not any(r["id"] == recipe for r in catalog["recipes"])
        resources[resource] = {
            "id":resource, "name":name, "category":"Construction products", "era":"Neolithic",
            "source":"Finite owned in-game stock produced at "+STATIONS[station][0]+".",
            "acquisition":"Complete the reviewed abstract material transformation with finite owned ingredients, built workplace, research, labor and elapsed simulation time.",
            "uses":("Intermediate stock for non-fired adobe bricks." if resource=="adobe_mix" else
                    "Optional verified adobe house masonry material plan; no free construction or automatic structural improvement."),
            "source_document":STATIONS[station][1],
        }
        loss = sum(ins.values()) - out
        assert loss >= 0
        catalog["recipes"].append({
            "id":recipe, "name":"Prepare abstract "+name.lower(), "inputs":ins, "outputs":{resource:out},
            "loss_units":loss, "era":"Neolithic", "tech":TECH,"workstation":station,
            "min_hours":duration,"labor_hours":labor,"max_workers":2,
        })
    produced = {key for recipe in catalog["recipes"] for key in recipe["outputs"]}
    required = {key for recipe in catalog["recipes"] for key in recipe["inputs"]}
    report = catalog["dependency_report"]
    report.update(recipe_count=len(catalog["recipes"]),unique_products=len(produced),
                  required_external_stock_ids=sorted(required-produced),
                  uncovered_resource_count=len(resources)-len(produced))
    assert report["cycles"] == []
    return catalog


def main() -> None:
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--check",action="store_true")
    p.add_argument("--historical", action="store_true", help="Verify archived exact 789 snapshot without writing it.")
    args=p.parse_args()
    catalog=build()
    if args.historical:
        archived=ROOT/"tests/fixtures/production_catalog_789.json"
        encoded=json.dumps(catalog,ensure_ascii=False,indent=2)+"\n"
        assert archived.read_text()==encoded,archived
        print("Exact 789 adobe predecessor reproducible")
        return
    if (ROOT/"tests/fixtures/production_catalog_789.json").is_file() and not args.check:
        raise ValueError("Active catalog has a successor; verify archived 789 with --historical")
    for name,body in [("production_catalog.json",catalog),("production_dependency_report.json",catalog["dependency_report"])]:
        path=ROOT/"data"/name
        encoded=json.dumps(body,ensure_ascii=False,indent=2)+"\n"
        if args.check:
            assert path.read_text()==encoded,name
        else:
            path.write_text(encoded)
    print("Exact adobe catalog: ",len(catalog["resources"]),"resources,",len(catalog["recipes"]),"recipes")


if __name__=="__main__":
    main()
