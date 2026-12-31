#!/usr/bin/env python3
"""Independent raw authored bird mobile proof plus exact deferred mixed-pack audit."""
import argparse,copy,hashlib,json,struct,tempfile
from pathlib import Path
from ag_animal_overcap_birds_contract import read_contract,verify_pack,receipt,require,RECEIPT,GLB,digest
def main():
    p=argparse.ArgumentParser(description=__doc__)
    for n in ("repo-root","manifest","cohort-root"):p.add_argument("--"+n,type=Path,required=True)
    p.add_argument("--deferred-source-root",type=Path);p.add_argument("--check-expected",action="store_true");p.add_argument("--negative-tests",action="store_true");a=p.parse_args()
    c=read_contract(a.repo_root,a.manifest);out=a.cohort_root.resolve();stated=json.loads((out/"animal_overcap_generation_receipt.json").read_text());verified=[]
    for item in c["rows"]:
        row=item["row"];path=(out/row["output_filename"]).resolve()
        require(path.is_relative_to(out),"Unsafe future path")
        if row["id"] in stated["blocked"]:require(not path.exists(),"Blocked geometry present");continue
        verified.append(verify_pack(item,path))
    r=receipt(c,verified,stated["blocked"]);require(r==stated,"Actual measured receipt changed")
    if a.check_expected:require(r==json.loads((a.repo_root/RECEIPT).read_text()),"Checked exact receipt mismatch")
    print(f"AG_ANIMAL_OVERCAP_BIRDS_BINARY_QA verified={r['verified_count']} blocked={len(r['blocked'])} deferred={len(r['deferred_roles'])} failures=0")
    if a.deferred_source_root:
        root=a.deferred_source_root.resolve();cache={}
        for row in r["deferred_roles"]:
            path=(root/row["source_path"]).resolve();require(path.is_relative_to(root),"Unsafe deferred source path")
            if path not in cache:
                raw=path.read_bytes();pins=row["source_pins"]
                require(len(raw)==pins["bytes"] and digest(path)==pins["sha256"] and hashlib.sha1(b"blob "+str(len(raw)).encode()+b"\0"+raw).hexdigest()==pins["git_blob"],"Exact deferred source pin")
                cache[path]=GLB(path)
            g=cache[path];n=g.mesh_node_id(row["id"]+"_R2")
            require(n is not None and g.triangles(n)==row["original_r2_triangles"]>150 and "skin" not in g.doc["nodes"][n] and len(g.doc.get("skins",[]))==row["pack_skins"] and len(g.doc.get("animations",[]))==row["pack_clips"],"Deferred rigid role/shared rig proof")
        print(f"AG_ANIMAL_OVERCAP_DEFERRED_AUDIT roles={len(r['deferred_roles'])} exact_packs={len(cache)} unskinned_far_roles={len(r['deferred_roles'])} failures=0")
    if a.negative_tests:
        def rejected(fn):
            try:fn()
            except ValueError:return
            raise AssertionError("Invalid bird geometry accepted")
        item=c["rows"][0];r0=item["row"];aid=r0["id"];future=out/r0["output_filename"]
        with tempfile.TemporaryDirectory(prefix="bird-mobile-negative-") as tmp:
            bad=Path(tmp)/"manifest.json";m=load_manifest=json.loads(a.manifest.read_text())
            for name,mutate in (
                ("source_blob",lambda x:x["rows"][0].update(source_git_blob="0"*40)),
                ("duplicate_id",lambda x:x["rows"].__setitem__(1,copy.deepcopy(x["rows"][0]))),
                ("original_target",lambda x:x["rows"][0].update(target=aid+"_R2")),
                ("clip_removed",lambda x:x["rows"][0]["native_clips"].pop()),
            ):
                d=copy.deepcopy(m);mutate(d);bad.write_text(json.dumps(d));rejected(lambda:read_contract(a.repo_root,bad));print("AG_BIRD_MOBILE_REJECTED",name)
            rejected(lambda:verify_pack(item,item["source"]))
            for name,mutate in (
                ("original_r2_mesh",lambda g:g.doc["nodes"][g.mesh_node_id(aid+"_R2")].update(mesh=g.doc["nodes"][g.mesh_node_id(r0["target"])]["mesh"])),
                ("new_skin_removed",lambda g:g.doc["nodes"][g.mesh_node_id(r0["target"])].pop("skin")),
                ("new_color_removed",lambda g:g.mesh_primitives(g.mesh_node_id(r0["target"]))[0]["attributes"].pop("COLOR_0")),
                ("clip_removed",lambda g:g.doc["animations"].pop()),
            ):
                g=GLB(future);mutate(g);path=Path(tmp)/"bad.glb";g.save(path);rejected(lambda:verify_pack(item,path));print("AG_BIRD_MOBILE_REJECTED",name)
            g=GLB(future);n=g.mesh_node_id(r0["target"]);accessor=g.doc["accessors"][g.mesh_primitives(n)[0]["attributes"]["COLOR_0"]];view=g.doc["bufferViews"][accessor["bufferView"]];offset=int(view.get("byteOffset",0))+int(accessor.get("byteOffset",0))+12
            struct.pack_into("<f",g.bin,offset,.99999994);path=Path(tmp)/"bad_alpha.glb";g.save(path);rejected(lambda:verify_pack(item,path));print("AG_BIRD_MOBILE_REJECTED near_opaque_alpha")
        print("AG_ANIMAL_OVERCAP_BIRDS_NEGATIVE_QA checks=10 failures=0")
if __name__=="__main__":main()
