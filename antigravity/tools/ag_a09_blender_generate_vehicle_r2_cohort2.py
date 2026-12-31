#!/usr/bin/env python3
"""Pinned Blender 4.3.2 append-only future cohort2 generation."""
import argparse,json, shutil, subprocess, tempfile
from pathlib import Path
import bpy
import sys
sys.path.insert(0,str(Path(__file__).resolve().parent))
from ag_a09_blender_generate_vehicle_r2 import future_pack, publish_verified
from ag_a09_vehicle_r2_cohort2 import read_cohort, baseline_for, measured_pack, receipt, RECEIPT, require, verify_file

def prepare_baseline(c,work):
    selected=[r for r in c["rows"] if r["active_ids"]]
    plan=work/"approved-plan.json"
    plan.write_text(json.dumps([r["plan"] for r in selected],indent=2)+"\n")
    generated=work/"canonical-v1"
    subprocess.run([bpy.app.binary_path,"-b","--factory-startup","--threads","2","--python-exit-code","2","--python",str(c["root"]/"world_generation/tools/optimize_v1_lods_blender.py"),"--","--plan",str(plan),"--root",str(c["root"]),"--out",str(generated)],check=True)
    approved=work/"approved"
    for row in selected:
        source=generated/row["manifest"]["pack_rel_path"]
        dest=approved/row["overlay"]["derivative_path"]
        verify_file(source,row["overlay"]["derivative_sha256"],row["overlay"]["bytes"])
        dest.parent.mkdir(parents=True,exist_ok=True);shutil.copyfile(source,dest)
    return approved

def main():
    require(tuple(bpy.app.version)[:3]==(4,3,2),"Exact Blender 4.3.2 required")
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--cohort",type=int,choices=(2,3),default=2)
    for name in ("repo-root","manifest","out-dir"):parser.add_argument("--"+name,type=Path,required=True)
    parser.add_argument("--approved-geometry-root",type=Path)
    parser.add_argument("--check-expected",action="store_true")
    a=parser.parse_args(sys.argv[sys.argv.index("--")+1:]);root,out=a.repo_root.resolve(),a.out_dir.resolve()
    require(not out.is_relative_to(root) and not root.is_relative_to(out),"Use isolated output")
    c=read_cohort(root,a.manifest.resolve(),a.cohort)
    with tempfile.TemporaryDirectory(prefix="ag-a09-cohort2-") as t:
        work=Path(t);approved=a.approved_geometry_root.resolve() if a.approved_geometry_root else prepare_baseline(c,work)
        target=work/"future";target.mkdir()
        packs=[]
        for row in c["rows"]:
            baseline=baseline_for(row,approved);path=target/row["manifest"]["output_filename"]
            future_pack(row,baseline,path)
            packs.append(measured_pack(row,baseline,path))
        r=receipt(c,packs);text=json.dumps(r,indent=2,sort_keys=True)+"\n"
        if a.check_expected:require(text==(root/RECEIPT.replace("cohort2",f"cohort{a.cohort}")).read_text(),"Cohort2 receipt drift")
        (target/"vehicle_r2_generation_receipt.json").write_text(text)
        publish_verified(target,out,r)
    print(f"AG_A09_COHORT{a.cohort}_VERIFIED packs=3 approved_reused={r['approved_v1_roles_preserved']} future_generated={r['new_future_roles']} exact_copies={r['exact_under_cap_copies']} decimated={r['canonical_decimations']} failures=0 live_promotions=0")
if __name__=="__main__":main()
