#!/usr/bin/env python3
"""Audit 50 existing masonry exteriors. Only exact material operations map."""
import argparse,hashlib,json,math,subprocess
from pathlib import Path
PROJECT=Path(__file__).resolve().parents[1];REPO=PROJECT.parent
GROUPS={"clay_preparation_026":range(251,261),"kiln_complexes_027":range(261,271),"masonry_brickworks_028":range(271,281),"tile_workshops_029":range(281,291),"masonry_works_030":range(291,301)}
ROWS={251:("BLD-000251","prepare_adobe_mix","adobe_mix"),271:("BLD-000271","cure_adobe_brick","adobe_brick"),272:("BLD-000040","brick_from_clay","fired_brick")}
EXISTING={262,282,298,299}
def up(v):return math.ceil((v-.00001)*100)/100
def main():
    parser=argparse.ArgumentParser();parser.add_argument("--manifests",type=Path);parser.add_argument("--output",type=Path,default=PROJECT/"game/data/city_masonry_workshops.json");args=parser.parse_args()
    profiles={}
    for p in (PROJECT/"game/data/asset_profiles").glob("BLD*.json"):profiles.update(json.loads(p.read_text())["records"])
    sources={};records=[];audit=[]
    for name,ids in GROUPS.items():
        path=f"assets/qa/{name}_manifest.json";raw=(args.manifests/(name+".json")).read_bytes() if args.manifests else subprocess.check_output(["git","-C",str(REPO),"show","HEAD:"+path])
        sources[path]=hashlib.sha256(raw).hexdigest();rows={r["id"]:r for r in json.loads(raw)["records"]}
        for serial in ids:
            ident=f"BLD-{serial:06d}";r=rows[ident]
            assert profiles[ident]["name"]==r["name"]
            if serial in EXISTING:
                audit.append([ident,"existing","Existing exact production station unchanged."]);continue
            if serial not in ROWS:
                if serial==261:reason="Adobe is unfired; authentic curing belongs at the brickworks, not a kiln."
                elif serial in (267,287,297):reason="Finite V2 limestone fragments exist, but quicklime/slaked-lime production and the complete lime supply chain remain unsupported; cannot claim operational lime works."
                elif serial in (281,291):reason="No distinct adobe tile or masonry component consumer; brick stock is consumed directly by actual construction."
                elif serial in (253,254,255,256,263,264,265,266,273,274,275,276,283,284,285,286,293,294,295,296):reason="No exact ceramic material grade/product and verified consumer; cannot substitute generic fired brick."
                else:reason="No exact distinct existing process and stock consumer for authored specialization."
                audit.append([ident,"blocked",reason]);continue
            station,recipe,style=ROWS[serial];g=r["game_ready"]["R0"];lo=g["min_meters"];hi=g["max_meters"];assert g["degenerate_triangles"]==0
            x,y,z=(hi[i]-lo[i] for i in range(3))
            records.append({"id":ident,"name":r["name"],"station":station,"recipe":recipe,"style":style,"source":path,"source_mesh_sha256":g["mesh_sha256"],"geometry_signature":r["geometry_signature"],
                "width_m":up(x),"height_m":up(y),"depth_m":up(z),"site_width_m":max(up(x),up(2*max(abs(lo[0]),abs(hi[0])))),"site_depth_m":max(up(z),up(2*max(abs(lo[2]),abs(hi[2])))),
                "r0_min_mm":[round(v*1000) for v in lo],"r0_max_mm":[round(v*1000) for v in hi]})
            audit.append([ident,"mapped",recipe])
    doc={"schema":1,"policy":"originfall.masonry_workshops.v1","records":sorted(records,key=lambda r:r["id"]),"audit":sorted(audit),"source_sha256":sources,"counts":{"audited":len(audit),"mapped":len(records),"existing":len(EXISTING),"blocked":len(audit)-len(records)-len(EXISTING)}}
    args.output.write_text(json.dumps(doc,separators=(",",":"))+"\n");print(doc["counts"])
if __name__=="__main__":main()
