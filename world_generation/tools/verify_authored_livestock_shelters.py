#!/usr/bin/env python3
"""Verify two original standalone shelter components, not enclosure substitutes."""
import argparse, hashlib, json, pathlib, re, subprocess
from verify_authored_building_overlays import glb, model, require

def main():
    ap=argparse.ArgumentParser()
    ap.add_argument("--project",type=pathlib.Path,required=True)
    ap.add_argument("--repository-root",type=pathlib.Path)
    ap.add_argument("--staged",action="store_true")
    a=ap.parse_args(); root=a.repository_root or a.project.parent
    code=(a.project/"game/scripts/authored_livestock_shelters.gd").read_text()
    const=lambda k: re.search(r'const '+k+r':="([^"]+)"',code).group(1)
    pack,source=const("PACK"),const("SOURCE")
    proof=json.loads(re.search(r"const ROWS:=(.+)",code).group(1))
    require(set(proof)=={"PBL-000096","PBL-000099"},"Exact two shelter-only identities")
    path=a.project/"game/building_assets"/pack if a.staged else root/source
    raw,doc,buf=glb(path)
    if not a.staged:
        require(len(raw)==int(re.search(r"const BYTES:=(\d+)",code).group(1)),"Source byte count")
        require(hashlib.sha256(raw).hexdigest()==const("SHA256"),"Original SHA256")
        blob=hashlib.sha1(f"blob {len(raw)}\0".encode()+raw).hexdigest()
        require(blob==const("GIT_BLOB") and subprocess.check_output(["git","-C",str(root),"rev-parse","HEAD:"+source],text=True).strip()==blob,"Original committed Git blob")
    profiles=json.loads((a.project/"game/data/asset_profiles/PBL.json").read_text())["records"]
    roles=0
    for id,row in proof.items():
        require(("Raised nesting-loft" if id.endswith("96") else "Small wheeled/mobile coop") in profiles[id]["description"],"Standalone profile provenance")
        require(set(row["roles"])=={"R0","R1","R2"},"Exact LOD roles")
        footprint=6 if id.endswith("96") else 10
        for role,spec in row["roles"].items():
            name=id+"_"+role
            matches=[(i,n) for i,n in enumerate(doc["nodes"]) if n.get("name")==name]
            require(len(matches)==1,"Exactly one authored role")
            i,n=matches[0]
            require(all(k not in n for k in ("translation","rotation","scale","matrix","children","skin")) and any(i in s.get("nodes",[]) for s in doc["scenes"]),"Source at root identity, no scaled/transformed facility")
            actual=model(doc,buf,name)
            require(actual["surfaces"]==1 and actual["triangles"]==spec["triangles"] and actual["triangles"]<=750,"Role geometry budget")
            for axis in ("min","max"):
                require(all(abs(x-y)<.00002 for x,y in zip(actual[axis],spec[axis])),"Exact source bounds")
            require(actual["min"][1]==0 and all(actual["min"][j]>-footprint/2 and actual["max"][j]<footprint/2 for j in (0,2)),"Standalone shelter strictly inside minimum paid fence")
            roles+=1
    print(f"AUTHORED_LIVESTOCK_SOURCE_QA identities=2 roles={roles} staged={a.staged} failures=0")
if __name__=="__main__": main()
