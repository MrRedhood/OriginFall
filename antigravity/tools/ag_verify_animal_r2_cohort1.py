#!/usr/bin/env python3
"""Independent raw proof of 13 missing-only skinned animal future R2 roles."""
import argparse,copy,json,tempfile
from pathlib import Path
from ag_animal_r2_cohort1_contract import read_contract,verify_pack,receipt,require,RECEIPT,GLB
def main():
    p=argparse.ArgumentParser(description=__doc__)
    for n in ("repo-root","manifest","cohort-root"):p.add_argument("--"+n,type=Path,required=True)
    p.add_argument("--cohort",type=int,choices=(1,2),default=1);p.add_argument("--check-expected",action="store_true");p.add_argument("--negative-tests",action="store_true");a=p.parse_args()
    c=read_contract(a.repo_root,a.manifest,a.cohort);out=a.cohort_root.resolve();stated=json.loads((out/"animal_r2_generation_receipt.json").read_text());verified=[]
    for item in c["rows"]:
        row=item["row"];path=(out/row["output_filename"]).resolve()
        require(path.is_relative_to(out),"Unsafe future path")
        if row["id"] in stated["blocked"]:require(not path.exists(),"Blocked pack present");continue
        verified.append(verify_pack(item,path))
    r=receipt(c,verified,stated["blocked"]);require(r==stated,"Actual measured receipt mismatch")
    if a.check_expected:require(r==json.loads((a.repo_root/RECEIPT.replace("cohort1",f"cohort{a.cohort}")).read_text()),"Checked receipt mismatch")
    print(f"AG_ANIMAL_R2_COHORT{a.cohort}_BINARY_QA verified={r['verified_count']} blocked={len(r['blocked'])} failures=0")
    if a.negative_tests:
        def rejected(fn):
            try:fn()
            except ValueError:return
            raise AssertionError("Invalid animal contract accepted")
        item=c["rows"][0];row=item["row"];aid=row["id"];future=out/row["output_filename"]
        with tempfile.TemporaryDirectory(prefix="animal-r2-negative-") as tmp:
            bad=Path(tmp)/"manifest.json";m=json.loads(a.manifest.read_text())
            for name,mutate in (
                ("source_blob",lambda x:x["rows"][0].update(source_git_blob="0"*40)),
                ("duplicate_id",lambda x:x["rows"].__setitem__(1,copy.deepcopy(x["rows"][0]))),
                ("existing_role_target",lambda x:x["rows"][0].update(target=aid+"_R1")),
                ("clip_removed",lambda x:x["rows"][0]["native_clips"].pop()),
            ):
                d=copy.deepcopy(m);mutate(d);bad.write_text(json.dumps(d));rejected(lambda:read_contract(a.repo_root,bad,a.cohort));print("AG_ANIMAL_R2_REJECTED",name)
            rejected(lambda:verify_pack(item,item["source"]))
            for name,mutate in (
                ("original_r1_mesh",lambda g:g.doc["nodes"][g.mesh_node_id(aid+"_R1")].update(mesh=g.doc["nodes"][g.mesh_node_id(row["target"])]["mesh"])),
                ("new_skin_removed",lambda g:g.doc["nodes"][g.mesh_node_id(row["target"])].pop("skin")),
                ("new_weights_removed",lambda g:g.mesh_primitives(g.mesh_node_id(row["target"]))[0]["attributes"].pop("WEIGHTS_0")),
                ("original_clip_removed",lambda g:g.doc["animations"].pop()),
            ):
                g=GLB(future);mutate(g);path=Path(tmp)/"bad.glb";g.save(path);rejected(lambda:verify_pack(item,path));print("AG_ANIMAL_R2_REJECTED",name)
        print(f"AG_ANIMAL_R2_COHORT{a.cohort}_NEGATIVE_QA checks=9 failures=0")
if __name__=="__main__":main()
