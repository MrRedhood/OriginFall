"""Append exact ordinary household/apparel stock and orchard propagules/output.

The complete 789-recipe adobe predecessor is byte-pinned. No invented equipment
effects or culinary processes. In-shell nuts and raw commodities are not ready
food stock; survival policy is separate and explicitly reviewed.
"""
from __future__ import annotations

import argparse
import hashlib
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
PREVIOUS = ROOT / "tests/fixtures/production_catalog_789.json"
SHA256 = "0734f85d0b1d4286d153d44cc69b5fb391e4ee8e765760b547ad10e310b355a5"
FIELDS = {"id","name","inputs","outputs","loss_units","era","tech","workstation","min_hours","labor_hours","max_workers"}
ORCHARD = (
    ("apple_seed","Apple seed","apple","PLT-000116"),
    ("pear_seed","Pear seed","pear","PLT-000117"),
    ("olive_cutting","Olive cutting","olive","PLT-000122"),
    ("avocado_seed","Avocado seed","avocado","PLT-000206"),
    ("pistachio_seed","Pistachio seed","pistachio_nut","CRP-000175"),
    ("almond_seed","Almond seed","almond_nut","CRP-000176"),
    ("oil_palm_seed","Oil palm seed","oil_palm_fruit","CRP-000183"),
    ("cacao_seed","Cacao seed","cacao_pod","PLT-000132"),
    ("coffee_seed","Coffee seed","coffee_cherry","PLT-000133"),
)
NEW_OUTPUTS = {
    "apple": ("Apple","PLT-000116",True),
    "pear": ("Pear","PLT-000117",True),
    "avocado": ("Avocado","PLT-000206",True),
    "pistachio_nut": ("Pistachio nut, raw in-shell","CRP-000175",False),
    "almond_nut": ("Almond nut, raw in-shell","CRP-000176",False),
}


def build(spec: dict) -> dict:
    raw = PREVIOUS.read_bytes()
    assert hashlib.sha256(raw).hexdigest() == SHA256, "Pinned predecessor mismatch"
    catalog = json.loads(raw)
    assert len(catalog["resources"]) == 2534 and len(catalog["recipes"]) == 789
    prior = set(catalog["resources"])
    resources, rows, visuals = spec["resources"], spec["recipes"], spec["visuals"]
    assert len(resources) == len(rows) == len(visuals) == 11 and set(resources) == set(visuals)
    assert not prior.intersection(resources)
    assert len(set(visuals.values())) == 11 and all(v.startswith(("HUT-","WEA-")) for v in visuals.values())
    for rid, meta in resources.items():
        assert meta["id"] == rid and meta["name"] and meta["era"] in catalog["eras"]
        assert set(meta) == set(catalog["resources"]["flatbread"])
        assert meta["category"] in {"Textile products","Construction products"}
    catalog["resources"].update(resources)
    produced = set()
    identities = {r["id"] for r in catalog["recipes"]}
    for row in rows:
        assert set(row) == FIELDS and row["id"] not in identities
        identities.add(row["id"])
        assert row["era"] in catalog["eras"] and row["tech"] in catalog["technologies"]
        assert row["workstation"] in catalog["workstations"]
        assert row["inputs"] and len(row["outputs"]) == 1 and set(row["inputs"]) <= prior
        assert set(row["outputs"]) <= set(resources) and not produced.intersection(row["outputs"])
        for lane in [row["inputs"],row["outputs"]]:
            for rid, amount in lane.items():
                assert type(amount) is int and amount > 0
                assert catalog["eras"].index(catalog["resources"][rid]["era"]) <= catalog["eras"].index(row["era"])
        assert sum(row["inputs"].values()) - sum(row["outputs"].values()) == row["loss_units"] >= 0
        assert all(type(row[k]) is int and row[k] > 0 for k in ("min_hours","labor_hours","max_workers"))
        produced.update(row["outputs"])
        catalog["recipes"].append(row)
    assert produced == set(resources)
    res = catalog["resources"]
    for rid,(name,visual,edible) in NEW_OUTPUTS.items():
        assert rid not in res
        res[rid] = {
            "id":rid,"name":name,"category":"Orchard and plantation crops","era":"Neolithic",
            "source":"Finite mature recurring orchard harvest in V2 flora revision 14. Tree visual "+visual+".",
            "acquisition":"Complete real orchard establishment, growth and appropriate seasonal fruit or nut harvest; no instantaneous or free output.",
            "uses":("Ripe orchard fruit for actual settlement ration use; game units only." if edible else "Raw in-shell orchard commodity stock; not a ready ration and no unsupported shelling or processing guarantee."),
            "source_document":"game/scripts/city_crop_farms.gd",
        }
    for seed_id,name,crop_id,visual in ORCHARD:
        assert seed_id not in res and crop_id in res
        assert catalog["eras"].index(res[crop_id]["era"]) <= catalog["eras"].index("Neolithic")
        res[seed_id] = {
            "id":seed_id,"name":name,"category":"Crop-specific resources","era":"Neolithic",
            "source":"Finite habitat-matched V2 flora revision 14 orchard propagule cache. Tree visual "+visual+".",
            "acquisition":"Survey reachable suitable terrain and collect finite orchard propagation stock, then reserve the exact input for tree planting.",
            "uses":"Planting input only for "+res[crop_id]["name"]+" ("+crop_id+"); not a raw ready ration and no automatic return when harvested.",
            "source_document":"game/scripts/wild_seed_sites.gd",
        }
    produced={key for row in catalog["recipes"] for key in row["outputs"]}
    required={key for row in catalog["recipes"] for key in row["inputs"]}
    report=catalog["dependency_report"]
    report.update(recipe_count=len(catalog["recipes"]),unique_products=len(produced),
                  required_external_stock_ids=sorted(required-produced),uncovered_resource_count=len(res)-len(produced))
    assert report["cycles"] == []
    return catalog


def main() -> None:
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--spec",type=Path,default=ROOT/"game/data/city_household_stock.json")
    p.add_argument("--check",action="store_true")
    p.add_argument("--historical",action="store_true",help="Verify exact archived 800 snapshot without writing it.")
    args=p.parse_args()
    catalog=build(json.loads(args.spec.read_text()))
    if args.historical:
        archived=ROOT/"tests/fixtures/production_catalog_800.json"
        encoded=json.dumps(catalog,ensure_ascii=False,indent=2)+"\n"
        assert archived.read_text()==encoded,archived
        print("Exact 800 household-orchard predecessor reproducible")
        return
    if (ROOT/"tests/fixtures/production_catalog_800.json").is_file() and not args.check:
        raise ValueError("Active catalog has a successor; verify archived 800 with --historical")
    for name,body in [("production_catalog.json",catalog),("production_dependency_report.json",catalog["dependency_report"])]:
        path=ROOT/"data"/name
        encoded=json.dumps(body,ensure_ascii=False,indent=2)+"\n"
        if args.check:
            assert path.read_text()==encoded,name
        else:
            path.write_text(encoded)
    print("Household and orchard catalog:",len(catalog["resources"]),"resources,",len(catalog["recipes"]),"recipes")


if __name__=="__main__":
    main()
