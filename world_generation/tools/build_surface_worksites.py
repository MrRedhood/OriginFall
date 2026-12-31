#!/usr/bin/env python3
"""Audit 30 authored geology worksite exteriors against finite loose pools."""
import argparse, hashlib, json, math, subprocess
from pathlib import Path
PROJECT=Path(__file__).resolve().parents[1]; REPO=PROJECT.parent
GROUPS={"geological_gathering_017":range(161,171),"quarry_exteriors_018":range(171,181),"surface_collection_camp_171":range(1701,1711)}
ROWS={
    # Original BLD-000161 (building batch 005) allows exposed loose surface
    # stone. V2 sedimentary-margin limestone is actual finite stone stock.
    161:("Stone Age",["cobble","basalt","limestone"],"shade"),
    164:("Stone Age",["obsidian"],"shade"),
    169:("Stone Age",["river_sand"],"yard"),
    1703:("Neolithic",["obsidian"],"canvas"),
    1704:("Neolithic",["river_gravel"],"canvas"),
    1706:("Neolithic",["alluvial_clay"],"canvas"),
    1708:("Neolithic",["river_sand"],"canvas"),
}
BLOCKS={
    163:"No finite flint-nodule geographic loose source.",
    165:"No authoritative coastal cobble source; sorting owned resources is separate.",
    166:"No exact desert mineral source with verified composition.",
    167:"No direct mountain scree identity; generic cobble is not automatically scree.",
    168:"Requires actual digging/depression/terrain modification; loose clay collection is separate.",
    170:"No finite salt-flat harvesting identity.",
    1701:"No finite flint-nodule geographic loose source.",
    1702:"No finite chert-pebble geographic loose source.",
    1705:"No finite beach-pebble geographic loose source.",
    1707:"No finite kaolin-clay geographic loose source.",
    1709:"V2 finite limestone rubble is now available at BLD-000161. Dedicated BLD-001709 remains reference-only; its persisted generic exterior definition requires a separate safe construction migration before a measured functional replacement.",
    1710:"Current V2 terrain does not emit volcanic caldera landform 17; legacy/reference loose pumice is not a current V2 source.",
}
def up(v):return math.ceil((v-.00001)*100)/100
def main():
    p=argparse.ArgumentParser();p.add_argument("--manifests",type=Path);p.add_argument("--output",type=Path,default=PROJECT/"game/data/city_surface_worksites.json");a=p.parse_args()
    resources=json.loads((PROJECT/"data/production_catalog.json").read_text())["resources"]
    profiles={}
    for f in (PROJECT/"game/data/asset_profiles").glob("BLD*.json"):profiles.update(json.loads(f.read_text())["records"])
    records=[];audit=[];sources={}
    for filename,ids in GROUPS.items():
        path=f"assets/qa/{filename}_manifest.json"
        blob=(a.manifests/(filename+".json")).read_bytes() if a.manifests else subprocess.check_output(["git","-C",str(REPO),"show","HEAD:"+path])
        sources[path]=hashlib.sha256(blob).hexdigest()
        rows={r["id"]:r for r in json.loads(blob)["records"]}
        for serial in ids:
            ident=f"BLD-{serial:06d}";r=rows[ident]
            assert r["name"]==profiles[ident]["name"]
            if serial==162:
                audit.append([ident,"existing","Already connected processing/river collection station remains unchanged."]);continue
            if serial not in ROWS:
                audit.append([ident,"blocked",BLOCKS.get(serial,"Actual excavation/bedrock stock unavailable; surface fragments are not a quarry.")]);continue
            era,allowed,style=ROWS[serial]
            assert all(x in resources for x in allowed)
            g=r["game_ready"]["R0"];lo=g["min_meters"];hi=g["max_meters"]; assert g["degenerate_triangles"]==0
            x,y,z=(hi[i]-lo[i] for i in range(3))
            records.append({"id":ident,"name":r["name"],"era":era,"resources":sorted(allowed),"style":style,"source":path,"source_mesh_sha256":g["mesh_sha256"],
                "width_m":up(x),"height_m":up(y),"depth_m":up(z),"site_width_m":max(up(x),up(2*max(abs(lo[0]),abs(hi[0])))),"site_depth_m":max(up(z),up(2*max(abs(lo[2]),abs(hi[2])))),
                "r0_min_mm":[round(v*1000) for v in lo],"r0_max_mm":[round(v*1000) for v in hi],"geometry_signature":r["geometry_signature"]})
            audit.append([ident,"mapped","Finite surface collection only."])
    doc={"schema":1,"policy":"originfall.surface_worksites.v1","records":sorted(records,key=lambda r:r["id"]),"audit":sorted(audit),"source_sha256":sources,"counts":{"audited":len(audit),"mapped":len(records),"existing":1,"blocked":len(audit)-len(records)-1}}
    a.output.write_text(json.dumps(doc,separators=(",",":"))+"\n");print(doc["counts"])
if __name__=="__main__":main()
