#!/usr/bin/env python3
"""Verify exact original building overlay geometry against already approved GLB packs.

Default verifies source repository pack SHA-256/Git blob and actual POSITION
accessors. --staged verifies an Android staging folder's unchanged geometry
without claiming that a texture-optimized staging file is the original blob.
No source, definition, model, archive or game state is modified.
"""
import argparse
import hashlib
import json
import math
import pathlib
import struct
import subprocess

def require(ok, message):
    if not ok:
        raise ValueError(message)

def read(path):
    return json.loads(path.read_text(encoding="utf-8"))

def approvals(data):
    specs = [
        ("building_asset_manifest.json", ("packs",)),
        ("campus_visual_manifest.json", ("packs",)),
        ("v1_variant_definitions.json", ("variant_packs",)),
        ("early_workplaces.json", ("visual_manifest", "packs")),
        ("river_workplace.json", ("visual_manifest", "packs")),
    ]
    result={}
    for name, keys in specs:
        doc=read(data/name)
        for key in keys:doc=doc[key]
        for row in doc:
            prior=result.get(row["file"])
            if prior:
                require(all(prior.get(k)==row.get(k) for k in ("sha256","bytes","repository_path")),f"Conflicting approved source: {row['file']}")
            else:result[row["file"]]=row
    civic=read(data/"civic_buildings.json")["pack"]
    prior=result.get(civic["file"])
    if prior:require(all(prior.get(k)==civic.get(k) for k in ("sha256","bytes","repository_path")),"Conflicting civic pack approval")
    else:result[civic["file"]]=civic
    return result

def glb(path):
    raw=path.read_bytes()
    require(len(raw)>20 and raw[:4]==b"glTF",f"Invalid GLB {path}")
    _,version,total=struct.unpack_from("<4sII",raw)
    require(version==2 and total==len(raw),f"Invalid GLB length {path}")
    n,kind=struct.unpack_from("<II",raw,12)
    require(kind==0x4E4F534A,f"Invalid GLB JSON {path}")
    doc=json.loads(raw[20:20+n]);off=20+n
    nbin,kind=struct.unpack_from("<II",raw,off)
    require(kind==0x004E4942 and off+8+nbin<=len(raw),f"Invalid binary GLB {path}")
    return raw,doc,memoryview(raw)[off+8:off+8+nbin]

def position_bounds(doc, data, index):
    a=doc["accessors"][index];v=doc["bufferViews"][a["bufferView"]]
    require(a["componentType"]==5126 and a["type"]=="VEC3" and a["count"]>0,"Non-float POSITION")
    offset=int(v.get("byteOffset",0))+int(a.get("byteOffset",0));stride=int(v.get("byteStride",12))
    require(stride>=12 and offset+(a["count"]-1)*stride+12<=len(data),"Out-of-range POSITION")
    points=[struct.unpack_from("<fff",data,offset+i*stride) for i in range(a["count"])]
    require(all(math.isfinite(c) for p in points for c in p),"Nonfinite POSITION")
    return [min(p[i] for p in points) for i in range(3)],[max(p[i] for p in points) for i in range(3)]

def model(doc,data,name):
    nodes=[n for n in doc["nodes"] if n.get("name")==name and "mesh" in n]
    require(len(nodes)==1,f"Missing or duplicate exact source role {name}")
    prim=doc["meshes"][nodes[0]["mesh"]]["primitives"]
    low=[math.inf]*3;high=[-math.inf]*3;tri=0
    for p in prim:
        require(p.get("mode",4)==4 and "material" in p and p["material"]<len(doc["materials"]),f"Non-authored primitive {name}")
        lo,hi=position_bounds(doc,data,p["attributes"]["POSITION"])
        low=[min(a,b) for a,b in zip(low,lo)];high=[max(a,b) for a,b in zip(high,hi)]
        count=doc["accessors"][p.get("indices",p["attributes"]["POSITION"])]["count"]
        require(count>0 and count%3==0,f"Nontriangle role {name}")
        tri+=count//3
    return {"triangles":tri,"surfaces":len(prim),"min":low,"max":high}

def main():
    ap=argparse.ArgumentParser()
    ap.add_argument("--project",type=pathlib.Path,default=pathlib.Path(__file__).resolve().parents[1])
    ap.add_argument("--repository-root",type=pathlib.Path)
    ap.add_argument("--staged",action="store_true")
    a=ap.parse_args();project=a.project.resolve();root=(a.repository_root or project.parent).resolve()
    data=project/"game/data"
    approved=approvals(data);overlay=read(data/"authored_building_overlays.json")
    require(overlay.get("schema")==1 and 0<len(overlay.get("rows",[]))<=512,"Invalid overlay roster")
    packs={};seen=set();roles_total=0
    for r in overlay["rows"]:
        id=r["id"];require(id not in seen and len(id)==10 and id[:4] in ("BLD-","PBL-") and id[4:].isdigit(),f"Invalid ID {id}");seen.add(id)
        p=approved.get(r["pack"]);proof=r["proof"]
        if p is None:
            require(proof.get("visual_only") is True and proof["repository_path"] in (f"assets/runtime/buildings/{r['pack']}",f"assets/runtime/buildings/priority/{r['pack']}"),f"Unapproved visual-only pack {r['pack']}")
        else:
            require(not proof.get("visual_only",False) and all(p.get(k)==proof.get(k) for k in ("repository_path","sha256","bytes")) and (not p.get("git_blob_sha1") or p["git_blob_sha1"]==proof["git_blob_sha1"]),f"Existing approval mismatch {r['pack']}")
        if r["pack"] not in packs:
            path=project/"game/building_assets"/r["pack"] if a.staged else root/r["proof"]["repository_path"]
            raw,doc,bin_data=glb(path)
            if not a.staged:
                git_blob=hashlib.sha1(f"blob {len(raw)}\0".encode()+raw).hexdigest()
                require(len(raw)==proof["bytes"] and hashlib.sha256(raw).hexdigest()==proof["sha256"] and git_blob==proof["git_blob_sha1"],f"Original pack proof mismatch {r['pack']}")
                tree=subprocess.check_output(["git","-C",str(root),"rev-parse","HEAD:"+proof["repository_path"]],text=True).strip()
                require(tree==git_blob,f"Original pack does not match committed Git source {r['pack']}")
            packs[r["pack"]]=(doc,bin_data)
        doc,bin_data=packs[r["pack"]];owner=r["owner"];roles=r["roles"]
        require(set(roles)>=set(("R0","R1","R2")) and set(roles)<=set(("R0","R1","R2","frame","damaged")),f"Invalid role table {id}")
        for role,spec in roles.items():
            actual=model(doc,bin_data,id+"_"+role);roles_total+=1
            require(actual["triangles"]==spec["triangles"] and 0<actual["triangles"]<=2200 and actual["surfaces"]==spec["surfaces"],f"Triangle/material count mismatch {id}/{role}")
            require(all(abs(x-y)<.00002 for s in ("min","max") for x,y in zip(actual[s],spec[s])),f"Source geometry changed {id}/{role}")
            lo=actual["min"];hi=actual["max"]
            require(lo[0]>=-owner["site_width"]/2-.02 and hi[0]<=owner["site_width"]/2+.02 and lo[2]>=-owner["site_depth"]/2-.02 and hi[2]<=owner["site_depth"]/2+.02 and abs(lo[1])<=.05,f"Source exceeds existing owner footprint {id}/{role}")
        require(roles["R0"]["triangles"]>=roles["R1"]["triangles"]>=roles["R2"]["triangles"],f"Invalid original LOD budgets {id}")
    print(f"AUTHORED_BUILDING_SOURCE_QA rows={len(seen)} roles={roles_total} packs={len(packs)} staged={a.staged} failures=0")
if __name__=="__main__":main()
