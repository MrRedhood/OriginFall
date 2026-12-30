#!/usr/bin/env python3
"""Build V2 grounded housing routing from original committed QA manifests.

Provide an already fetched directory of source manifest files, or read exact
Git blobs from HEAD. No original model, pack or QA record is changed.
Canonical V1 definitions always take precedence.
"""
import argparse, glob, hashlib, json, math, re, subprocess
from pathlib import Path

PROJECT = Path(__file__).resolve().parents[1]
REPO = PROJECT.parent
# Shared authoritative archetypes, keyed by authored housing family suffix.
# Exclusions require mechanics beyond a safe land-based dwelling.
FAMILIES = {
    121: ("000017", "stilt", 6),
    122: ("000013", "hipped", 6),
    123: ("000014", "stilt", 15),
    124: ("000017", "stilt", 6),
    125: ("000013", "hipped", 6),
    126: ("000008", "gable", 5),
    127: "Elevated canopy/tree structural support not modelled.",
    128: ("000014", "gable", 15),
    129: ("000011", "gable", 6),
    130: ("000014", "gable", 10),
    131: ("000015", "courtyard", 8),
    132: ("000012", "flat", 6),
    133: ("000013", "flat", 6),
    134: "Excavation and load-bearing earth shelter terrain work not modelled.",
    135: "Portable/nomadic housing relocation semantics not modelled.",
    136: ("000013", "gable", 6),
    137: "Terrace grading and hillside foundation works not modelled.",
    138: ("000014", "gable", 10),
    139: "Cliff anchors and structural terrain attachment not modelled.",
    140: ("000013", "gable", 12),
    141: ("000011", "gable", 6),
    142: ("000017", "stilt", 6),
    143: ("000017", "stilt", 10),
    144: ("000013", "gable", 6),
    145: "River trading facility requires real trading/logistics service; not reduced to housing alone.",
    146: ("000008", "gable", 5),
    147: ("000017", "stilt", 6),
    148: ("000010", "stilt", 5),
    149: "Floating platform/mooring and aquatic siting not modelled.",
    150: ("000017", "stilt", 6),
    151: ("000005", "round", 5),
    152: ("000012", "flat", 6),
    153: ("000014", "gable", 15),
    154: ("000011", "gable", 6),
    155: ("000011", "gable", 6),
    156: ("000013", "gable", 6),
    157: ("000003", "round", 4),
    158: "Permafrost-specific pile foundation and ground-thaw support not modelled.",
    159: ("000008", "gable", 5),
    160: ("000014", "gable", 15),
    161: ("000013", "hipped", 6),
    162: ("000013", "gable", 6),
    163: "Geothermal heat supply and vent safety not modelled.",
    164: "Active lava hazard exclusion/monitoring not modelled.",
    165: "Volcanic terrace excavation and hazard validation not modelled.",
}
BIOME_ARCHETYPES = {
 "Forest": ("000008", "000014", "gable"),
 "Desert": ("000012", "000015", "flat"),
 "Mountain": ("000013", "000013", "gable"),
 "Riverside": ("000017", "000017", "stilt"),
 "Lakeside": ("000010", "000017", "stilt"),
 "Coastal": ("000013", "000013", "hipped"),
 "Plains": ("000005", "000014", "round"),
 "Wetland": ("000010", "000017", "stilt"),
 "Tundra": ("000003", "000013", "round"),
 "Volcanic": ("000013", "000013", "hipped"),
}
TIER_CAP = {96: 4, 97: 6, 98: 12, 99: 10, 100: 12}
EXPECTED = {f"BLD-{i:06}" for i in range(1,21)} | {f"BLD-{i:06}" for i in range(951,1001)} | {f"BLD-{i:06}" for i in range(1201,1651)}

def round_up(value, scale=100):
    return math.ceil((value - 0.00001)*scale)/scale

def main():
    p=argparse.ArgumentParser()
    p.add_argument("--manifests", type=Path)
    p.add_argument("--output", type=Path, default=PROJECT/"game/data/city_housing_expansion.json")
    args=p.parse_args()
    profiles={}
    for f in (PROJECT/"game/data/asset_profiles").glob("*.json"):
        profiles.update(json.loads(f.read_text()).get("records",{}))
    canon=json.loads((PROJECT/"game/data/building_definitions.json").read_text())["records"]
    canon+=json.loads((PROJECT/"game/data/v1_variant_definitions.json").read_text())["records"]
    existing={r["id"] for r in canon}
    paths=subprocess.check_output(["git","-C",str(REPO),"ls-tree","-r","HEAD","--name-only"], text=True).splitlines()
    paths=[v for v in paths if re.search(r"^assets/qa/[^/]+_(?:00[12]|09[6-9]|100|12[1-9]|13[0-9]|14[0-9]|15[0-9]|16[0-5])_manifest\.json$",v) and not any(x in v for x in ("wearables","ruins")) and ("primitive_shelters_001" in v or "early_housing_002" in v or not re.search(r"_00[12]_manifest",v))]
    accepted=[]; audit=[]; seen=set(); sources={}
    for path in paths:
        data=(args.manifests/Path(path).name).read_bytes() if args.manifests else subprocess.check_output(["git","-C",str(REPO),"show","HEAD:"+path])
        doc=json.loads(data); group=int(re.search(r"_(\d{3})_manifest",path).group(1))
        sources[path]=hashlib.sha256(data).hexdigest()
        for r in doc.get("records",[]):
            id=r.get("id")
            if id not in EXPECTED or id in seen:raise ValueError(f"unexpected/duplicate housing source {id}: {path}")
            seen.add(id)
            profile=profiles.get(id,{})
            if profile.get("name")!=r.get("name"):raise ValueError(f"profile mismatch {id}")
            if id in existing:
                audit.append([id,"existing",path]);continue
            if group in (1,2):
                blocked = {
                    "BLD-000006": "Excavated pit house requires terrain work.",
                    "BLD-000007": "Natural rock-overhang attachment needs actual support.",
                    "BLD-000009": "Snow-specific construction material/placement is unavailable.",
                    "BLD-000018": "Earth-sheltered dwelling requires terrain excavation."
                }
                if id in blocked:
                    audit.append([id,"blocked",blocked[id]]);continue
                if id!="BLD-000020":raise ValueError(f"unknown original housing {id}")
                archetype,style,cap,biome="000019","gable",8,"settled urban land"
            elif group in TIER_CAP:
                biome=profile["profile_specialization"]
                small, large, style=BIOME_ARCHETYPES[biome]
                archetype=small if group==96 else large
                if biome=="Plains" and group!=96:style="gable"
                if biome=="Tundra" and group>=98:style="gable"
                cap=TIER_CAP[group]
            else:
                choice=FAMILIES[group]
                if isinstance(choice,str):
                    audit.append([id,"blocked",choice]);continue
                archetype,style,cap=choice
                m=re.search(r"specialized for \*\*(.+?)\*\*",profile.get("description",""))
                if not m:raise ValueError(f"biome missing {id}")
                biome=m.group(1)
            # The R0 envelope is the verified visual, not a planned building
            # footprint. A centered occupancy rectangle includes overhanging
            # asymmetrical art, even when the Android proxy has a centered base.
            g=r.get("game_ready",{}).get("R0",{})
            mins=g.get("min_meters");maxs=g.get("max_meters")
            if not (isinstance(mins,list) and len(mins)==3 and isinstance(maxs,list) and len(maxs)==3 and g.get("degenerate_triangles")==0 and len(g.get("mesh_sha256",""))==64):
                audit.append([id,"blocked","Missing verified R0 mesh bounds"]);continue
            x,y,z=[maxs[i]-mins[i] for i in range(3)]
            w=round_up(x);d=round_up(z);h=round_up(y)
            sw=round_up(2*max(abs(mins[0]),abs(maxs[0])));sd=round_up(2*max(abs(mins[2]),abs(maxs[2])))
            if min(w,d,h)<1 or max(sw,sd)>70 or h>35 or abs(mins[1])>0.2:
                audit.append([id,"blocked","Unsupported measured envelope/foundation"]);continue
            accepted.append({"id":id,"name":r["name"],"archetype":"BLD-"+archetype,"biome":biome,"era_source":profile.get("era","Technology-dependent"),"style":style,"capacity_limit":cap,"width_m":w,"height_m":h,"depth_m":d,"site_width_m":max(w,sw),"site_depth_m":max(d,sd),"source":path,"source_mesh_sha256":g["mesh_sha256"],"r0_min_mm":[round(v*1000) for v in mins],"r0_max_mm":[round(v*1000) for v in maxs]})
            audit.append([id,"mapped","BLD-"+archetype])
    if seen != EXPECTED:raise ValueError(f"missing {len(EXPECTED-seen)} of 520 planned source IDs: {sorted(EXPECTED-seen)}")
    for id, reason in {
        "PBL-000146": "Mixed housing and municipal-service connections need actual utility authority.",
        "PBL-000160": "Earthquake-resistance and disaster-shelter semantics are not modelled.",
        "PBL-000169": "Disaster-resistant microgrid and electricity service authority not modelled.",
        "PBL-000187": "Shared residential service dependencies and household-specific utility accounting not modelled."
    }.items():
        if id not in profiles:raise ValueError(f"missing priority residential profile {id}")
        audit.append([id,"blocked",reason])
    accepted.sort(key=lambda r:r["id"]);audit.sort()
    output={"schema":1,"policy":"originfall.city_housing_expansion.v1","source_sha256":sources,"records":accepted,"audit":audit,
            "counts":{"audited":len(audit),"mapped":len(accepted),"existing":sum(a[1]=="existing" for a in audit),"blocked":sum(a[1]=="blocked" for a in audit)}}
    args.output.write_text(json.dumps(output,separators=(",",":"))+"\n")
    print(output["counts"])
if __name__=="__main__":main()
