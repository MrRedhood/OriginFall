#!/usr/bin/env python3
"""Manual read-only AG-W04 adversarial probes, exact 462b7eb proposal.

Run from the repository root, or place under any repository subdirectory.
OBSERVED indicates an unsafe behavior reproduced, not a successful feature.
These are temporary synthetic objects only, never live gameplay stock.
"""
import hashlib,json,sys
from pathlib import Path
directory=next((p/"antigravity/tools" for p in [Path.cwd(),*Path(__file__).resolve().parents] if (p/"antigravity/tools/ag_w04_persistent_fishery.py").is_file()),None)
if directory is None: raise SystemExit("Run from an OriginFall checkout containing the exact AG-W04 proposal")
sys.path.insert(0,str(directory))
from ag_w04_persistent_fishery import PersistentFisheryOwner

def build():
    o=PersistentFisheryOwner({"F1","F2"},current_day=3)
    o.register_water_body("A","river","rainbow_trout_meat",100,10,4,2,10)
    o.register_catch_zone("ZA","A",5,10,20)
    o.add_owned_gear("net",5)
    return o
def sign(x):
    x={k:v for k,v in x.items() if k!="digest"}
    return dict(x,digest=hashlib.sha256(json.dumps(x,sort_keys=True,separators=(",",":")).encode()).hexdigest())

def test(label,fn):
    try: result=fn(); print(label, "OBSERVED",result)
    except Exception as e: print(label,"REJECTED",type(e).__name__,str(e))

def stock_alias():
    o=build()
    o.register_water_body("B","river","invented_fish_meat",100,10,4,2,10)
    o.register_catch_zone("ZB","B",5,10,20)
    o.add_owned_gear("arbitrary_paper",1)
    a=o.fish_shift("r1","F1",3,"ZA","net",6)
    b=o.fish_shift("r2","F2",3,"ZB","arbitrary_paper",6)
    return dict(overlap_reported=o.zones_overlap("ZA","ZB"),same_coords=True,catch_a=a["catch_credited"],catch_b=b["catch_credited"],invented_species=b["species_id"],arbitrary_gear=b["gear_debited"])

def floor_bypass():
    o=build();o.fish_shift("r1","F1",3,"ZA","net",6)
    take=o.fish_shift("r2","F2",3,"ZA","net",4,enforce_broodstock_floor=False)
    return dict(catch=take["catch_credited"],stock_after=o.water_bodies["A"].stock_current,min_broodstock=o.water_bodies["A"].min_broodstock,restore_ok=PersistentFisheryOwner.from_save_dict(o.to_save_dict()).water_bodies["A"].stock_current)

def stale_geometry_flags():
    o=build()
    cz=o.register_catch_zone("ZFAKE","A",5000000,5000000,10,is_in_active_window="false",has_hatchery_upgrade="false")
    o.add_owned_gear("paper",1)
    a=o.fish_shift("r1","F1",3,"ZFAKE","paper",1)
    return dict(active=cz.is_in_active_window,hatchery=cz.has_hatchery_upgrade,catch=a["catch_credited"])

def forged_receipt():
    o=build();o.fish_shift("r1","F1",3,"ZA","net",2)
    s=o.to_save_dict()
    s["receipts"]["r1"].update(day=999999,zone_id="nonexistent",water_body_id="ghost",species_id="imagined",gear_debited="phantom",catch_credited=1000000,stock_after=-500)
    x=PersistentFisheryOwner.from_save_dict(sign(s))
    return x.receipts["r1"]

def replay_worker():
    o=build();o.fish_shift("r1","F1",3,"ZA","net",2)
    s=o.to_save_dict();s["worker_days_used"]=[]
    s["water_bodies"]["A"]["stock_current"]=10
    s["gear_inventory"]["net"]=999
    x=PersistentFisheryOwner.from_save_dict(sign(s))
    a=x.fish_shift("r2","F1",3,"ZA","net",6)
    return dict(repeated_worker_before="r1" in x.receipts,second_receipt=a["receipt_id"],second_catch=a["catch_credited"],gear_remaining=x.gear_inventory["net"])

def invalid_regen_day():
    o=build();s=o.to_save_dict();s["water_bodies"]["A"]["last_regen_day"]=-999
    x=PersistentFisheryOwner.from_save_dict(sign(s))
    return x.water_bodies["A"].last_regen_day

def winter_catch_and_batch():
    o=build();o.fish_shift("r1","F1",3,"ZA","net",6)
    a=PersistentFisheryOwner.from_save_dict(o.to_save_dict());b=PersistentFisheryOwner.from_save_dict(o.to_save_dict())
    for _ in range(5): a.advance_day(1,"winter")
    b.advance_day(5,"winter")
    caught=b.fish_shift("winter","F2",b.current_day,"ZA","net",2)
    return dict(one_day_ticks_stock=a.water_bodies["A"].stock_current,batch_stock_before=caught["stock_after"]+caught["catch_credited"],winter_catch=caught["catch_credited"])

def invalid_roundtrip():
    o=build();w=o.register_water_body("TINY","closed_lake","carp",0.001,10,2,1)
    try: PersistentFisheryOwner.from_save_dict(o.to_save_dict()); restored=True
    except Exception as e: restored=f"{type(e).__name__}: {e}"
    return dict(registered_area=w.area_m2,restored=restored)

for label,fn in [
("CROSS_BODY_ALIAS",stock_alias),("FLOOR_BYPASS",floor_bypass),("CALLER_ACTIVE_AND_HATCHERY",stale_geometry_flags),
("REHASHED_FORGED_RECEIPT",forged_receipt),("REHASHED_WORKER_REPLAY_AND_STOCK_MINT",replay_worker),("INVALID_REGEN_DAY_RESTORE",invalid_regen_day),
("NON_ASSOCIATIVE_WINTER_REGEN_AND_CATCH",winter_catch_and_batch),("INVALID_ROUNDED_GEOMETRY_ROUNDTRIP",invalid_roundtrip)]:
    test(label,fn)
