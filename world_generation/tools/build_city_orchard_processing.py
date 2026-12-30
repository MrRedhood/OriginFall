"""Append reviewed orchard processing, meals, textile stocks and field inputs.

Preserves the complete 800-recipe predecessor. Uses finite exact stock IDs and
existing actual stations; never implies real-world culinary/safety guidance.
"""
from __future__ import annotations

import argparse
import hashlib
import json
from pathlib import Path

ROOT=Path(__file__).resolve().parents[1]
PREVIOUS=ROOT/"tests/fixtures/production_catalog_800.json"
SHA256="877bb1505a7a97996d7b7e115fcd01ea330e173fa63b693862cadaa61893c934"
FIELDS={"id","name","inputs","outputs","loss_units","era","tech","workstation","min_hours","labor_hours","max_workers"}
PROPAGULES=(
    ("hemp_seed","Industrial hemp seed","hemp_stalk","PLT-000138"),
    ("ramie_rhizome","Ramie rhizome","ramie_stalk","PLT-000142"),
    ("chamomile_seed","Chamomile seed","chamomile_flower","PLT-000054"),
    ("basil_seed","Basil seed","basil_leaf","PLT-000230"),
    ("oregano_seed","Oregano seed","oregano_leaf","PLT-000232"),
)


def append(catalog: dict, spec: dict, food: bool) -> None:
    prior=set(catalog["resources"])
    known_recipe_ids={r["id"] for r in catalog["recipes"]}
    resources,rows,visuals=spec["resources"],spec["recipes"],spec["visuals"]
    assert not prior.intersection(resources)
    assert len(set(visuals.values()))==len(visuals) and set(visuals)<=set(resources)
    if food:
        assert len(rows)==36 and len(resources)==11 and len(visuals)==4
        assert all(v.startswith("PFD-") for v in visuals.values())
        assert set(spec["edible"])=={"almond_kernel","pistachio_kernel","dish_potato_samosa","dish_vegetable_biryani",*visuals.keys()}
    else:
        assert len(rows)==len(resources)==len(visuals)==6
        assert all(v.startswith("PMC-") for v in visuals.values())
        assert not spec.get("edible")
    for rid,meta in resources.items():
        assert meta["id"]==rid and meta["name"] and meta["era"] in catalog["eras"]
        assert set(meta)==set(catalog["resources"]["flatbread"])
        assert meta["category"]==("Food products" if food else "Construction products")
    catalog["resources"].update(resources)
    available=prior.copy();new_produced=set()
    for row in rows:
        assert set(row)==FIELDS and row["id"] not in known_recipe_ids
        known_recipe_ids.add(row["id"])
        assert row["era"] in catalog["eras"] and row["tech"] in catalog["technologies"]
        assert row["workstation"] in catalog["workstations"]
        assert row["inputs"] and row["outputs"] and set(row["inputs"])<=available
        assert set(row["outputs"])<=set(catalog["resources"])
        # Prior products may gain genuine alternate recipes, but each new
        # product has one explicit introduced producer.
        new=set(row["outputs"]) & set(resources)
        assert not new_produced.intersection(new)
        if not food:assert len(row["outputs"])==1 and set(row["outputs"])<=set(resources)
        for lane in [row["inputs"],row["outputs"]]:
            for rid,amount in lane.items():
                assert type(amount) is int and amount>0
                assert catalog["eras"].index(catalog["resources"][rid]["era"])<=catalog["eras"].index(row["era"])
        assert not set(row["inputs"]).intersection(row["outputs"])
        assert sum(row["inputs"].values())-sum(row["outputs"].values())==row["loss_units"]>=0
        assert all(type(row[k]) is int and row[k]>0 for k in ("min_hours","labor_hours","max_workers"))
        available.update(row["outputs"]);new_produced.update(new)
        catalog["recipes"].append(row)
    assert new_produced==set(resources)


def build(food: dict, props: dict) -> dict:
    raw=PREVIOUS.read_bytes()
    assert hashlib.sha256(raw).hexdigest()==SHA256,"Pinned predecessor mismatch"
    catalog=json.loads(raw)
    assert len(catalog["resources"])==2559 and len(catalog["recipes"])==800
    append(catalog,food,True);append(catalog,props,False)
    res=catalog["resources"]
    for seed_id,name,crop_id,visual in PROPAGULES:
        assert seed_id not in res and crop_id in res
        assert catalog["eras"].index(res[crop_id]["era"])<=catalog["eras"].index("Neolithic")
        res[seed_id]={
            "id":seed_id,"name":name,"category":"Crop-specific resources","era":"Neolithic",
            "source":"Finite V2 flora revision 15 habitat-matched field propagule stock. Exact crop visual "+visual+".",
            "acquisition":"Collect finite reachable verified game propagules and reserve owned stock for plant establishment.",
            "uses":"Planting input only for "+res[crop_id]["name"]+"; no direct food ration, medical or recreational effect, or automatic seed return.",
            "source_document":"game/scripts/wild_seed_sites.gd",
        }
    produced={key for row in catalog["recipes"] for key in row["outputs"]}
    required={key for row in catalog["recipes"] for key in row["inputs"]}
    report=catalog["dependency_report"]
    report.update(recipe_count=len(catalog["recipes"]),unique_products=len(produced),
                  required_external_stock_ids=sorted(required-produced),uncovered_resource_count=len(res)-len(produced))
    assert report["cycles"]==[]
    return catalog


def main() -> None:
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--food",type=Path,default=ROOT/"game/data/city_orchard_processing.json")
    p.add_argument("--props",type=Path,default=ROOT/"game/data/city_textile_prop_stock.json")
    p.add_argument("--check",action="store_true")
    p.add_argument("--historical",action="store_true",help="Reproduce archived exact 842-recipe predecessor without modifying active catalog.")
    args=p.parse_args()
    catalog=build(json.loads(args.food.read_text()),json.loads(args.props.read_text()))
    archived=ROOT/"tests/fixtures/production_catalog_842.json"
    if args.historical or (args.check and archived.is_file()):
        encoded=json.dumps(catalog,ensure_ascii=False,indent=2)+"\n"
        assert archived.read_text()==encoded,"Exact archived 842 recipe predecessor mismatch"
        print("Exact 842 orchard processing predecessor reproduced")
        return
    if archived.is_file():
        raise ValueError("Active catalog has a successor; use --historical to reproduce 842 without overwriting it")
    for name,body in [("production_catalog.json",catalog),("production_dependency_report.json",catalog["dependency_report"])]:
        path=ROOT/"data"/name;encoded=json.dumps(body,ensure_ascii=False,indent=2)+"\n"
        if args.check:assert path.read_text()==encoded,name
        else:path.write_text(encoded)
    print("Orchard processing extension:",len(catalog["resources"]),"resources,",len(catalog["recipes"]),"recipes")


if __name__=="__main__":
    main()
