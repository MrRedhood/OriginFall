#!/usr/bin/env python3
"""Reject source/role/skin/animation/attribute/receipt drift on real derivative."""
import argparse,copy,json,tempfile
from pathlib import Path
from ag_flora_tree_future_r2 import ROOT,GLB,read_source,report,verify_pack,verify
def main():
    p=argparse.ArgumentParser();p.add_argument("--out-dir",required=True,type=Path);p.add_argument("--repo-root",default=ROOT,type=Path);a=p.parse_args();root=a.repo_root.resolve();out=a.out_dir.resolve()
    verify(root,out);receipt=json.loads((out/"receipt.json").read_text());pack=receipt["packs"][0];item=read_source(root)[pack["source_path"]];rows=[x for x in item["rows"] if x["id"] in {y["id"] for y in pack["roles"]}];source=out/pack["output_filename"];count=0
    def reject(name,mutation):
        nonlocal count
        g=GLB(source);n=g.mesh_node_id(rows[0]["id"]+"_R2_mobile_v1")
        mutation(g,n)
        with tempfile.TemporaryDirectory() as t:
            f=Path(t)/source.name;g.save(f)
            try:verify_pack(item,f,rows)
            except ValueError:count+=1;print("REJECT",name);return
        raise AssertionError("Accepted tamper "+name)
    reject("original_binary",lambda g,n:g.bin.__setitem__(0,g.bin[0]^1))
    reject("original_mesh_name",lambda g,n:g.doc["meshes"][0].__setitem__("name","changed"))
    reject("original_material_alpha",lambda g,n:g.doc["materials"][1].__setitem__("alphaCutoff",.99))
    reject("original_texture_binding",lambda g,n:g.doc["textures"][0].__setitem__("source",99999))
    reject("fabricated_far_skin",lambda g,n:g.doc["nodes"][n].__setitem__("skin",0))
    reject("future_transform",lambda g,n:g.doc["nodes"][n].__setitem__("translation",[100,0,0]))
    reject("live_promotion",lambda g,n:g.doc["nodes"][n]["extras"].__setitem__("future_reference_only",False))
    reject("future_missing_uv",lambda g,n:g.mesh_primitives(n)[0]["attributes"].pop("TEXCOORD_0"))
    reject("future_removed_sibling",lambda g,n:[x["nodes"].remove(n) for x in g.doc["scenes"] if n in x["nodes"]] + [x["children"].remove(n) for x in g.doc["nodes"] if n in x.get("children",[])])
    altered=copy.deepcopy(receipt["packs"]);altered.append(altered[0])
    try:report(root,altered,receipt["blocked"])
    except ValueError:count+=1;print("REJECT duplicate scope")
    else:raise AssertionError("Duplicate pack accepted")
    print("AG_TREE_FUTURE_NEGATIVES",count,"failures=0")
if __name__=="__main__":main()
