#!/usr/bin/env python3
"""Read-only full 156-primary fauna geometry reconciliation; no runtime changes."""
from __future__ import annotations
import argparse,collections,hashlib,json,subprocess,sys
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parents[2]/"world_generation/tools"))
from v1_glb_geometry import GLB,digest
def require(v,why):
    if not v:raise ValueError(why)
def load(p):return json.loads(p.read_text())
def clean(q,cap):return 0<q["triangles"]<=cap and q["degenerate"]==q["bad_uv_accessors"]==q["bad_skin_vertices"]==0
def roles(g,aid):
    return {tier:g.quality(n) if (n:=g.mesh_node_id(aid+"_"+tier)) is not None else None for tier in ("R0","R1","R2")}
def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--repo-root",type=Path,required=True);p.add_argument("--geometry-root",type=Path,required=True);p.add_argument("--revision",default="21f1f39");p.add_argument("--output",type=Path,required=True);a=p.parse_args()
    root=a.repo_root.resolve();geom=a.geometry_root.resolve();data=root/"world_generation/game/data"
    plan=load(data/"v1_geometry_plan.json");overlay=load(data/"v1_geometry_overlay.json")
    bindings=load(data/"animal_animation_bindings.json")["animals"]
    profiles=load(data/"asset_profiles/FAU.json")["records"];profiles.update(load(data/"asset_profiles/PAN.json")["records"])
    require(len(profiles)==156 and set(profiles)<=set(bindings),"Exact profile binding coverage")
    rev=subprocess.check_output(["git","-C",str(root),"rev-parse",a.revision],text=True).strip()
    tree=subprocess.check_output(["git","-C",str(root),"ls-tree","-r",rev,"assets/runtime/fauna"],text=True)
    blobs={line.split("\t",1)[1]:line.split("\t",1)[0].split()[2] for line in tree.splitlines()}
    cache={};source_hashes={}
    def original(path):
        if path not in cache:
            f=root/path;raw=f.read_bytes();oid=hashlib.sha1(b"blob "+str(len(raw)).encode()+b"\0"+raw).hexdigest()
            require(blobs.get(path)==oid,"Original source Git blob mismatch "+path)
            cache[path]=GLB(f);source_hashes[path]={"git_blob":oid,"sha256":digest(f),"bytes":len(raw)}
        return cache[path]
    active={};overlay_rows={r["repository_path"]:r for r in overlay["packs"]}
    for r in plan["lods"]:
        if not r["path"].startswith("assets/runtime/fauna/"):continue
        source=original(r["path"]);require(source_hashes[r["path"]]["sha256"]==r["sha256"],"V1 original pin")
        der=overlay_rows.get(r["path"]);actual=geom/der["derivative_path"] if der else root/r["path"]
        if der:require(actual.stat().st_size==der["bytes"] and digest(actual)==der["derivative_sha256"],"Approved derivative pin")
        g=GLB(actual)
        require([x.get("name") for x in g.doc.get("animations",[])]==[x.get("name") for x in source.doc.get("animations",[])],"Approved clips drift")
        for aid in r["ids"]+(["FAU-000116"] if r["path"].endswith("/Wildlife_Aquatic_002.glb") else []):
            q=roles(g,aid);require(all(q.values()) and clean(q["R1"],500) and clean(q["R2"],150),"Approved role invalid "+aid)
            active[aid]={"source_path":r["path"],"approved_r0_r1_r2":q,"approved_pack_sha256":digest(actual)}
    require(len(active)==96 and len(set(active)&set(profiles))==86,"Actual compact approved role coverage changed")
    counts=collections.Counter();rows=[]
    for aid in sorted(profiles):
        binding=bindings[aid];path=binding["repository_path"];g=original(path)
        q=roles(g,aid);require(q["R0"] is not None and q["R1"] is not None,"Original R0/R1 missing "+aid)
        status="approved_compact_role" if aid in active else "missing_original_R2" if q["R2"] is None else "overcap_original_R2" if q["R2"]["triangles"]>150 else "valid_original_R2_not_admitted" if clean(q["R2"],150) else "invalid_original_R2"
        counts[status]+=1
        rows.append({"id":aid,"name":profiles[aid]["name"],"source_path":path,"source_pins":source_hashes[path],"original_r0_r1_r2":q,"status":status,"approved":active.get(aid)})
    report={"schema":1,"source_revision":rev,"primary_profiles":156,"approved_actual_roles":96,"approved_primary":86,"approved_juvenile":10,"approved_triangle_totals":{tier:sum(r["approved_r0_r1_r2"][tier]["triangles"] for r in active.values()) for tier in ("R0","R1","R2")},"primary_status_counts":dict(sorted(counts.items())),"unique_exact_source_packs":len(source_hashes),"rows":rows,"approved_juvenile_rows":[{"id":aid,**row} for aid,row in sorted(active.items()) if aid not in profiles]}
    a.output.write_text(json.dumps(report,indent=2,sort_keys=True)+"\n")
    print("AG_ANIMAL_LOD_RECONCILED profiles=156 approved_actual=96 approved_primary=86 outside=70 statuses="+json.dumps(report["primary_status_counts"],sort_keys=True)+" failures=0")
if __name__=="__main__":main()
