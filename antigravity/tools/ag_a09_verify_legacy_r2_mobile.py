#!/usr/bin/env python3
"""Independent raw binary + targeted adversarial proof for future legacy R2_mobile_v1."""
import argparse,copy,json,tempfile,struct
from pathlib import Path
from ag_a09_legacy_r2_mobile_contract import read_contract,verify_pack,verify_role,receipt,require,RECEIPT,GLB

def main():
    p=argparse.ArgumentParser(description=__doc__)
    for n in ("repo-root","manifest","cohort-root"):p.add_argument("--"+n,type=Path,required=True)
    p.add_argument("--check-expected",action="store_true");p.add_argument("--negative-tests",action="store_true");a=p.parse_args()
    c=read_contract(a.repo_root,a.manifest);out=a.cohort_root.resolve()
    stated=json.loads((out/"vehicle_r2_generation_receipt.json").read_text());packs=[]
    for row in c["rows"]:
        name=row["row"]["output_filename"];f=(out/name).resolve()
        require(f.is_relative_to(out) and f.is_file(),"Unsafe or missing future")
        proposed=[p for p in stated["packs"] if p["future_output_filename"]==name]
        require(len(proposed)==1,"Receipt coverage")
        packs.append(verify_pack(row,f,proposed[0]["blocked_roles"]))
    r=receipt(c,packs);require(r==stated,"Measured receipt mismatch")
    if a.check_expected:require(r==json.loads((a.repo_root/RECEIPT).read_text()),"Checked receipt mismatch")
    print(f"AG_A09_COHORT4_INDEPENDENT_BINARY_QA packs=3 verified={r['models_verified']} blocked={r['blocked']} preserved_original={r['original_mesh_nodes']} failures=0")
    if a.negative_tests:
        def rejected(fn):
            try:fn()
            except ValueError:return
            raise AssertionError("Invalid contract accepted")
        row=c["rows"][0];first=row["targets"][0];source=row["source"];future=out/row["row"]["output_filename"]
        with tempfile.TemporaryDirectory(prefix="cohort4-negative-") as tmp:
            bad=Path(tmp)/"manifest.json";base=json.loads(a.manifest.read_text())
            for name,mutate in (
                ("source_blob",lambda m:m["packs"][0].update(source_git_blob="0"*40)),
                ("civilian_identity",lambda m:m["packs"][0]["targets"][0].update(civilian_name="unsupported")),
                ("same_original_role",lambda m:m["packs"][0]["targets"][0].update(target_node=first["source_node"])),
                ("missing_target",lambda m:m["packs"][0]["targets"].pop()),
            ):
                doc=copy.deepcopy(base);mutate(doc);bad.write_text(json.dumps(doc))
                rejected(lambda:read_contract(a.repo_root,bad));print("AG_A09_COHORT4_REJECTED",name)
            rejected(lambda:verify_pack(row,source,{}))
            for name,mutate in (
                ("original_r2_mesh",lambda g:g.doc["nodes"][g.mesh_node_id(first["source_node"])].update(mesh=g.doc["nodes"][g.mesh_node_id(first["target_node"])]["mesh"])),
                ("mobile_binding",lambda g:g.doc["nodes"][g.mesh_node_id(first["target_node"])]["extras"].update(future_reference_only=False)),
                ("mobile_color",lambda g:g.mesh_primitives(g.mesh_node_id(first["target_node"]))[0]["attributes"].pop("COLOR_0")),
            ):
                g=GLB(future);mutate(g);path=Path(tmp)/"bad.glb";g.save(path)
                rejected(lambda:verify_pack(row,path,{}));print("AG_A09_COHORT4_REJECTED",name)
            # Reproduce the actual Godot 8-bit alpha truncation regression
            # as a raw malformed future derivative; keep source RGB intact.
            g=GLB(future);n=g.mesh_node_id(first["target_node"])
            accessor=g.doc["accessors"][g.mesh_primitives(n)[0]["attributes"]["COLOR_0"]]
            view=g.doc["bufferViews"][accessor["bufferView"]]
            offset=int(view.get("byteOffset",0))+int(accessor.get("byteOffset",0))+12
            struct.pack_into("<f",g.bin,offset,0.99999994)
            path=Path(tmp)/"bad_alpha.glb";g.save(path)
            rejected(lambda:verify_pack(row,path,{}));print("AG_A09_COHORT4_REJECTED near_opaque_alpha")
        print("AG_A09_COHORT4_NEGATIVE_QA checks=9 failures=0")
if __name__=="__main__":main()
