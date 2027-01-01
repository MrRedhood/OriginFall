#!/usr/bin/env python3
"""Append game-only civilian material recipes to the verified 850 ancestor."""
import argparse
import hashlib
import json
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
BASE=ROOT/"tests/fixtures/production_catalog_850.json"
SHA="7f9c351d1b793d645b63e606e64ae75fa89ae5239eb66934ac8acf772ee41fa1"
TECH="metal.civilian_steel"
STATION="BLD-930004"
def build():
    raw=BASE.read_bytes()
    if hashlib.sha256(raw).hexdigest()!=SHA:raise ValueError("Wrong exact 850 predecessor")
    c=json.loads(raw)
    if len(c["recipes"])!=850 or TECH in c["technologies"]:raise ValueError("Unexpected ancestor")
    c["technologies"][TECH]="Civilian construction / Steel stock working"
    # Abstract ledger balancing only; no real process, alloy composition,
    # industrial engineering, capacity or safety claim.
    rows=[
        ("civilian_yard_steel_stock","Industrial civilian steel stock",{"wrought_iron":6,"charcoal":2},{"carbon_steel":5},24,16),
        ("civilian_yard_steel_beam","Industrial civilian construction beams",{"carbon_steel":5},{"structural_steel_beam":4},12,12),
        ("civilian_yard_steel_rebar","Industrial civilian reinforcement stock",{"carbon_steel":5},{"steel_rebar":4},12,12),
    ]
    for key,name,inputs,outputs,hours,labor in rows:
        if any(r["id"]==key for r in c["recipes"]):raise ValueError("Recipe collision")
        c["recipes"].append({"id":key,"name":name,"inputs":inputs,"outputs":outputs,"loss_units":sum(inputs.values())-sum(outputs.values()),"era":"Industrial","tech":TECH,"workstation":STATION,"min_hours":hours,"labor_hours":labor,"max_workers":2})
    # BLD-000040 is the exact original refractory clay/brick, vented,
    # fuel-fired handcraft chamber; its canonical source explicitly lists ash.
    # Only abstract small hand-worked construction panes, not float glass,
    # powered production or a real-world furnace/process specification.
    flux="wood_ash_potash"
    glass_tech="material.civilian_hand_glass"
    if flux in c["resources"] or glass_tech in c["technologies"]:raise ValueError("Unexpected glass stock collision")
    c["resources"][flux]={
        "id":flux,"name":"Wood ash potash flux","category":"Construction products","era":"Industrial",
        "source":"Original Village Pottery Kiln BLD-000040, refractory clay fuel-fired handcraft chamber with documented ash",
        "acquisition":"Complete the abstract researched kiln flux recipe using owned dry wood and water",
        "uses":"Abstract small civilian hand-worked pane stock only; not sodium carbonate, no physical engineering or chemical process guidance",
        "source_document":"docs/buildings/originfall_buildings_batch_001.md"}
    c["technologies"][glass_tech]="Civilian construction / Small hand-worked glass panes"
    for key,name,inputs,outputs,hours,labor in [
        ("civilian_kiln_potash_flux","Industrial handcraft wood ash flux",{"dry_firewood":8,"river_freshwater":2},{flux:2},16,12),
        ("civilian_kiln_small_glass_pane","Industrial small hand-worked civilian glass panes",{"river_sand":6,"quicklime":2,flux:2,"charcoal":3,"fireclay":2},{"glass_pane":4},24,18),
    ]:
        c["recipes"].append({"id":key,"name":name,"inputs":inputs,"outputs":outputs,"loss_units":sum(inputs.values())-sum(outputs.values()),"era":"Industrial","tech":glass_tech,"workstation":"BLD-000040","min_hours":hours,"labor_hours":labor,"max_workers":2})
    produced={k for r in c["recipes"] for k in r["outputs"]}
    required={k for r in c["recipes"] for k in r["inputs"]}
    c["dependency_report"].update(recipe_count=len(c["recipes"]),unique_products=len(produced),required_external_stock_ids=sorted(required-produced),uncovered_resource_count=len(c["resources"])-len(produced))
    return c
def main():
    p=argparse.ArgumentParser();p.add_argument("--check",action="store_true");a=p.parse_args();c=build()
    archive=ROOT/"tests/fixtures/production_catalog_855.json"
    if archive.is_file():
        expected=(json.dumps(c,ensure_ascii=False,indent=2)+"\n").encode()
        if archive.read_bytes()!=expected:raise ValueError("Wrong archived exact 855 civilian steel/glass catalog")
        print("Exact 855 civilian steel/glass predecessor reproduced; active successor untouched")
        return
    for path,value in ((ROOT/"data/production_catalog.json",c),(ROOT/"data/production_dependency_report.json",c["dependency_report"])):
        data=(json.dumps(value,ensure_ascii=False,indent=2)+"\n").encode()
        if a.check:
            if path.read_bytes()!=data:raise ValueError(f"Incorrect catalog bytes {path}")
        else:path.write_bytes(data)
    print("CIVILIAN_CONSTRUCTION_CATALOG 855 recipes, 2583 resources; 5 additive construction-only abstract recipes")
if __name__=="__main__":main()
