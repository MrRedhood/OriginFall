#!/usr/bin/env python3
"""Independent cohort2 binary proof, without Blender."""
import argparse,copy,json,tempfile
from pathlib import Path
from ag_a09_vehicle_r2_cohort2 import read_cohort, baseline_for, measured_pack, receipt, RECEIPT, require
def main():
    p=argparse.ArgumentParser(description=__doc__)
    for k in ("repo-root","manifest","approved-geometry-root","cohort-root"):p.add_argument("--"+k,type=Path,required=True)
    p.add_argument("--cohort",type=int,choices=(2,3),default=2);p.add_argument("--check-expected",action="store_true");p.add_argument("--negative-tests",action="store_true");a=p.parse_args()
    c=read_cohort(a.repo_root,a.manifest,a.cohort);out=a.cohort_root.resolve();packs=[]
    for row in c["rows"]:
        path=(out/row["manifest"]["output_filename"]).resolve()
        require(path.is_relative_to(out) and path.is_file(),"Unsafe/missing future pack")
        packs.append(measured_pack(row,baseline_for(row,a.approved_geometry_root),path))
    r=receipt(c,packs)
    require(r==json.loads((out/"vehicle_r2_generation_receipt.json").read_text()),"Measured receipt mismatch")
    if a.check_expected:require(r==json.loads((a.repo_root/RECEIPT.replace("cohort2",f"cohort{a.cohort}")).read_text()),"Checked receipt mismatch")
    print(f"AG_A09_COHORT{a.cohort}_INDEPENDENT_BINARY_QA packs=3 verified_roles=30 approved_reused={r['approved_v1_roles_preserved']} future_generated={r['new_future_roles']} failures=0")
    if a.negative_tests:
        def rejected(fn):
            try:fn()
            except ValueError:return
            raise AssertionError("Invalid cohort condition was accepted")
        original=json.loads(a.manifest.read_text())
        with tempfile.TemporaryDirectory(prefix="cohort2-negative-") as tmp:
            bad=Path(tmp)/"manifest.json"
            for name,mutate in (
                ("source_blob",lambda m:m["packs"][0].update(source_git_blob="0"*40)),
                ("source_sha",lambda m:m["packs"][0].update(source_sha256="0"*64)),
                ("duplicate_id",lambda m:m["packs"][0]["targets"].__setitem__(1,copy.deepcopy(m["packs"][0]["targets"][0]))),
                ("tier_exists",lambda m:m["packs"][0]["targets"][0].update(current_r2_triangles=144)),
                ("path_escape",lambda m:m["packs"][0].update(pack_rel_path="../escape.glb")),
            ):
                doc=copy.deepcopy(original);mutate(doc);bad.write_text(json.dumps(doc))
                rejected(lambda:read_cohort(a.repo_root,bad,a.cohort));print(f"AG_A09_COHORT{a.cohort}_REJECTED",name)
            selected=c["rows"][0]
            rejected(lambda:baseline_for(selected,Path(tmp)/"missing"))
            rejected(lambda:measured_pack(selected,baseline_for(selected,a.approved_geometry_root),baseline_for(selected,a.approved_geometry_root)))
            print(f"AG_A09_COHORT{a.cohort}_NEGATIVE_QA checks=7 failures=0")
if __name__=="__main__":main()
