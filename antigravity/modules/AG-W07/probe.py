#!/usr/bin/env python3
"""Manual read-only adversarial probes for exact b0810db AG-W07 module.
Run from an OriginFall checkout or place in a repository subdirectory.
OBSERVED denotes unsafe behavior reproduced in synthetic standalone objects.
"""
import hashlib,json,math,sys
from pathlib import Path
directory=next((p/"antigravity/tools" for p in [Path.cwd(),*Path(__file__).resolve().parents] if (p/"antigravity/tools/ag_w07_perennial_orchard.py").is_file()),None)
if directory is None:raise SystemExit("Run from an OriginFall checkout with exact AG-W07 proposal")
sys.path.insert(0,str(directory))
from ag_w07_perennial_orchard import PerennialOrchardOwner

def sign(data):
    p={k:v for k,v in data.items() if k!="digest"}
    return dict(p,digest=hashlib.sha256(json.dumps(p,sort_keys=True,separators=(",",":")).encode()).hexdigest())
def new():
    o=PerennialOrchardOwner({"A","B"},0)
    o.add_saplings("apple_tree",2)
    return o
def plant(o,**kw):
    args=dict(receipt_id="P",worker_id="A",day=0,tree_id="T",species_id="apple_tree",fruit_resource_id="wild_apple",timber_resource_id="apple_wood",young_days=10,mature_days=30,senescent_days=60,lifespan_days=100,base_fruit_yield=10,timber_yield=8)
    args.update(kw)
    return o.plant_tree(**args)
def test(name,fn):
    try: print(name,"OBSERVED",fn())
    except Exception as exc: print(name,"REJECTED",type(exc).__name__,str(exc))
def debit_before_validation():
    o=new()
    try: plant(o,base_fruit_yield=-1)
    except ValueError: pass
    return dict(saplings_remaining=o.saplings["apple_tree"],initial=2,trees=len(o.trees),receipts=len(o.receipts))
def arbitrary_stock_and_nonfinite_threshold():
    o=new();o.add_saplings("imagined_species",1)
    plant(o,species_id="imagined_species",fruit_resource_id="imagined_medicine",timber_resource_id="invented_timber",young_days=.1,mature_days=.2,senescent_days=.3,lifespan_days=math.inf,base_fruit_yield=1000000)
    o.advance_days(1)
    receipt=o.harvest_fruit("H","A",1,"T","summer")
    return dict(species=o.trees["T"].species_id,infinite_lifespan=math.isinf(o.trees["T"].lifespan_days),credit=receipt["credited_units"],resource=receipt["resource_id"])
def false_season():
    o=new();plant(o,lifespan_days=500,senescent_days=300)
    # OriginFall starts civil ordinal 181 (July); day184 is Jan 1/winter.
    o.advance_days(184)
    receipt=o.harvest_fruit("H","A",184,"T","summer")
    return dict(actual_calendar="January/winter",caller_season="summer",credit=receipt["credited_units"])
def disease_batch():
    a=new();plant(a);b=new();plant(b)
    for _ in range(5):a.advance_days(1,.2)
    b.advance_days(5,.2)
    return dict(daily_stage=a.trees["T"].stage,daily_disease=a.trees["T"].disease_severity,batch_stage=b.trees["T"].stage,batch_disease=b.trees["T"].disease_severity)
def age_overshoot():
    a=new();plant(a);b=new();plant(b)
    for _ in range(200):a.advance_days(1)
    b.advance_days(200)
    return dict(daily_age=a.trees["T"].age_days,batch_age=b.trees["T"].age_days,stage=b.trees["T"].stage)
def forged_state_receipt():
    o=new();plant(o);s=o.to_save_dict()
    s["trees"]["T"].update(stage="mature",age_days=-500,disease_severity=1.5,base_fruit_yield=999999,young_days=-100)
    s["receipts"]["P"].update(kind="harvest_fruit",tree_id="unregistered",day=999999,resource_id="ghost",credited_units=1000000)
    r=PerennialOrchardOwner.from_save_dict(sign(s))
    return dict(age=r.trees["T"].age_days,disease=r.trees["T"].disease_severity,stage=r.trees["T"].stage,receipt=r.receipts["P"])
def reharvest_rehash():
    o=new();plant(o);o.advance_days(30)
    a=o.harvest_fruit("H","A",30,"T","autumn")
    s=o.to_save_dict();s["worker_days_used"]=[];s["trees"]["T"]["last_harvest_year"]=-1
    r=PerennialOrchardOwner.from_save_dict(sign(s))
    b=r.harvest_fruit("H2","A",30,"T","autumn")
    return dict(first=a["credited_units"],same_day_same_worker_second=b["credited_units"],historical_receipt_retained="H" in r.receipts)
def timber_resurrection():
    o=new();plant(o);o.advance_days(30)
    # Healthy mature removal is accepted despite narrower doc.
    a=o.remove_and_recover_timber("R","A",30,"T")
    s=o.to_save_dict();s["worker_days_used"]=[];s["trees"]["T"]["stage"]="mature"
    r=PerennialOrchardOwner.from_save_dict(sign(s))
    b=r.remove_and_recover_timber("R2","A",30,"T")
    return dict(first=a["timber_credited"],second=b["timber_credited"],historical_receipt_retained="R" in r.receipts)
for name,fn in [
("REJECTED_PLANT_LOSES_SEED",debit_before_validation),
("ARBITRARY_SPECIES_RESOURCE_NONFINITE_LIFESPAN",arbitrary_stock_and_nonfinite_threshold),
("CALLER_SEASON_FALSE_HARVEST",false_season),
("DISEASE_BATCH_DEPENDENCE",disease_batch),
("AGE_BATCH_OVERSHOOT",age_overshoot),
("REHASHED_IMPOSSIBLE_TREE_AND_RECEIPT",forged_state_receipt),
("REHASHED_DUPLICATE_FRUIT",reharvest_rehash),
("REHASHED_DUPLICATE_TIMBER",timber_resurrection)]:
    test(name,fn)
