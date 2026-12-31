#!/usr/bin/env python3
"""Canonical Blender 4.3.2 append-only skinned R2, future-only."""
import argparse,json,shutil,sys,tempfile
from pathlib import Path
import bpy
sys.path.insert(0,str(Path(__file__).resolve().parent))
from ag_animal_r2_cohort1_contract import read_contract,verify_pack,receipt,require,GLB,digest,RECEIPT,CAP
sys.path.insert(0,str(Path(__file__).resolve().parents[2]/"world_generation/tools"))
from optimize_v1_lods_blender import prepare_one

def main():
    require(tuple(bpy.app.version)[:3]==(4,3,2),"Exact pinned Blender 4.3.2 required")
    p=argparse.ArgumentParser(description=__doc__)
    for n in ("repo-root","manifest","out-dir"):p.add_argument("--"+n,type=Path,required=True)
    p.add_argument("--cohort",type=int,choices=(1,2),default=1);p.add_argument("--check-expected",action="store_true");a=p.parse_args(sys.argv[sys.argv.index("--")+1:])
    root,out=a.repo_root.resolve(),a.out_dir.resolve();require(not out.is_relative_to(root) and not root.is_relative_to(out),"Isolated output")
    c=read_contract(root,a.manifest,a.cohort);verified=[];blocked={}
    with tempfile.TemporaryDirectory(prefix="ag-animal-r2-") as tmp:
        t=Path(tmp)
        for item in c["rows"]:
            row=item["row"];aid=row["id"];g=GLB(item["source"]);path=t/row["output_filename"]
            try:
                report=prepare_one(g,aid,CAP)
                require(report["status"]=="generated" and report["unweighted_donor_repaired"]==0,"Unexpected reused role or nearest-donor unweighted repair")
                n=g.mesh_node_id(row["target"]);extras=dict(g.doc["nodes"][n].get("extras",{}));extras.update(lod="R2",future_reference_only=True);g.doc["nodes"][n]["extras"]=extras
                g.save(path);verified.append(verify_pack(item,path));print("AG_ANIMAL_R2_VERIFIED",aid,report["quality"]["triangles"],flush=True)
            except Exception as exc:
                if path.exists():path.unlink()
                blocked[aid]=str(exc);print("AG_ANIMAL_R2_BLOCKED",aid,str(exc),flush=True)
        r=receipt(c,verified,blocked);text=json.dumps(r,indent=2,sort_keys=True)+"\n"
        if a.check_expected:require(text==(root/RECEIPT.replace("cohort1",f"cohort{a.cohort}")).read_text(),"Checked exact receipt changed")
        (t/"animal_r2_generation_receipt.json").write_text(text)
        out.mkdir(parents=True,exist_ok=True)
        for f in t.iterdir():
            dest=out/f.name;require(dest.resolve().is_relative_to(out) and (not dest.exists() or digest(dest)==digest(f)),"Existing output differs")
        for f in t.iterdir():
            dest=out/f.name
            if not dest.exists():
                with f.open("rb") as src,dest.open("xb") as target:shutil.copyfileobj(src,target)
    print(f"AG_ANIMAL_R2_COHORT{a.cohort}_VERIFIED verified={r['verified_count']} blocked={len(r['blocked'])} live_promotions=0")
if __name__=="__main__":main()
