"""Non-mutating independent probes for exact Antigravity v2 proposals.
Runs standalone Python tooling only. Never a live gameplay acceptance test.
"""
import copy, hashlib, json, sys
from pathlib import Path
ROOT=Path(__file__).resolve().parents[3]
sys.path.insert(0,str(ROOT/"antigravity/tools"))
import ag_w06_crop_infestation as crops
import ag_w07_perennial_orchard as orchard
import ag_w09_terrain_delta as terrain
import ag_m01_data_pack_validator as packs
import ag_w01_climate_scenarios as climate
import ag_w02_scenario_validator as scenarios

def resign(raw):
    raw=copy.deepcopy(raw); raw.pop("digest",None)
    raw["digest"]=hashlib.sha256(json.dumps(raw,sort_keys=True,separators=(",",":")).encode()).hexdigest()
    return raw

def probe(name, fn):
    try:
        print(name, "OBSERVED", json.dumps(fn(),sort_keys=True,default=str))
    except Exception as e:
        print(name,"REJECTED",type(e).__name__,str(e))

def crop_replay():
    c=crops.CropInfestationOwner(known_workers={"A","B"},current_day=1)
    c.register_plot("P",0,0,"wheat",growth_pct=100,base_expected_yield=10)
    a=c.early_salvage_harvest("r1","A",1,"P")
    sav=c.to_save_dict();sav["plots"]["P"]["cleared"]=False;sav["plots"]["P"]["growth_pct"]=100
    r=crops.CropInfestationOwner.from_save_dict(resign(sav))
    b=r.early_salvage_harvest("r2","B",1,"P")
    return [a["salvaged_yield"],b["salvaged_yield"]]

def orchard_partition():
    def new():
        o=orchard.PerennialOrchardOwner(known_workers={"A","B"},current_day=0)
        o.add_saplings("apple_tree",1);o.plant_tree("p","A",0,"T","apple_tree");return o
    a=new();b=new()
    for _ in range(10):a.advance_days(1,daily_disease_bp=2000)
    b.advance_days(10,daily_disease_bp=2000)
    return [a.trees["T"].age_days,b.trees["T"].age_days,a.trees["T"].stage,b.trees["T"].stage]

def orchard_forged_age():
    o=orchard.PerennialOrchardOwner(known_workers={"A","B"},current_day=0)
    o.add_saplings("apple_tree",1);o.plant_tree("p","A",0,"T","apple_tree")
    sav=o.to_save_dict()
    sav["trees"]["T"]["age_days"]=orchard.AUTHORITATIVE_ORCHARD_SPECIES["apple_tree"]["mature_days"]
    sav["trees"]["T"]["stage"]="mature"
    r=orchard.PerennialOrchardOwner.from_save_dict(resign(sav))
    return r.harvest_fruit("h","B",0,"T")["credited_units"]

def terrain_undo_removed():
    t=terrain.TerrainDeltaStore(world_seed=42,world_size_m=1500000,terrain_revision=2,initial_soil_mm=0)
    t.apply_op("paid","cut",{(10,10):-1.0});t.undo_last()
    sav=t.to_save_dict();sav["retired_op_ids"]=[]
    r=terrain.TerrainDeltaStore.from_save_dict(resign(sav))
    r.apply_op("paid","cut",{(10,10):-1.0})
    return r.available_soil_mm

def missing_asset():
    pack={"schema":1,"pack_id":"example","version":"1.0.0","kind":"biome","name":"Not a real pack","author":"QA","license":"CC0-1.0","dependencies":{},"entries":{"biomes":[{"id":"example:meadow","asset_ref":"assets/nothing_here.glb"}]}}
    return packs.validate_pack_manifest(pack)

def climate_seam():
    a=climate.evaluate_terrain_bias(42,9999.999,400000,300,"balanced")
    b=climate.evaluate_terrain_bias(42,10000.001,400000,300,"balanced")
    return [a["adjusted_elevation_m"],b["adjusted_elevation_m"],round(abs(a["adjusted_elevation_m"]-b["adjusted_elevation_m"]),2)]

def climate_default():
    row=climate.evaluate_climate_modifier(42,400000,400000,0,15,5,"temperate")
    return [15,row["adjusted_temp_c"],5,row["adjusted_precip_mm"]]

def scenario_unknown_biome():
    data=json.loads((ROOT/"antigravity/modules/AG-W02/natural_scenarios.json").read_text());data["scenarios"][0]["preferred_biome"]="unmapped_invented_biome";return scenarios.validate_scenarios_doc(data)

def scenario_unsafe_legacy():
    data=json.loads((ROOT/"antigravity/modules/AG-W02/natural_scenarios.json").read_text());data["scenarios"][-1]["climate_id"]="harsh";data["scenarios"][-1]["terrain_bias_id"]="mountain";return scenarios.validate_scenarios_doc(data)
for name, fn in [("W06 second-worker harvested plot replay",crop_replay),("W07 death-day age partition",orchard_partition),("W07 rehashed same-day mature fruit",orchard_forged_age),("W09 erased retired ID replay",terrain_undo_removed),("M01 nonexistent asset schema",missing_asset),("W01 balanced elevation across 2mm seam",climate_seam),("W01 legacy default changes baseline",climate_default),("W02 unmapped biome",scenario_unknown_biome),("W02 incompatible legacy climate/terrain",scenario_unsafe_legacy)]:
    probe(name,fn)
