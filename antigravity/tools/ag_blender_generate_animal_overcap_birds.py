#!/usr/bin/env python3
"""Pinned Blender 4.3.2 distinct mobile R2 from authored domestic bird R2."""
import argparse,json,shutil,struct,sys,tempfile
from pathlib import Path
import bpy
sys.path.insert(0,str(Path(__file__).resolve().parent))
from ag_animal_overcap_birds_contract import read_contract,verify_pack,receipt,require,GLB,digest,RECEIPT,CAP
sys.path.insert(0,str(Path(__file__).resolve().parents[2]/"world_generation/tools"))
from optimize_v1_lods_blender import clean_scene,source_mesh,simplify,mesh_primitives
def exact_alpha(g,primitives,old_len):
    # Original color alpha is exactly opaque. Prevent Godot 8-bit rounding
    # artifacts by correcting only newly appended canonical float RGBA alpha.
    for p in primitives:
        a=g.doc["accessors"][p["attributes"]["COLOR_0"]];v=g.doc["bufferViews"][a["bufferView"]]
        offset=int(v.get("byteOffset",0))+int(a.get("byteOffset",0));stride=int(v.get("byteStride",16));n=int(a["count"])
        require(a["componentType"]==5126 and a["type"]=="VEC4" and stride>=16 and offset>=old_len and offset+(n-1)*stride+16<=len(g.bin),"Only newly appended alpha bytes")
        for i in range(n):struct.pack_into("<f",g.bin,offset+i*stride+12,1.0)
def main():
    require(tuple(bpy.app.version)[:3]==(4,3,2),"Exact Blender 4.3.2 required")
    p=argparse.ArgumentParser(description=__doc__)
    for n in ("repo-root","manifest","out-dir"):p.add_argument("--"+n,type=Path,required=True)
    p.add_argument("--check-expected",action="store_true");a=p.parse_args(sys.argv[sys.argv.index("--")+1:])
    root,out=a.repo_root.resolve(),a.out_dir.resolve();require(not out.is_relative_to(root) and not root.is_relative_to(out),"Isolated output")
    c=read_contract(root,a.manifest);verified=[];blocked={}
    with tempfile.TemporaryDirectory(prefix="ag-bird-r2-mobile-") as tmp:
        t=Path(tmp)
        for item in c["rows"]:
            r=item["row"];aid=r["id"];g=GLB(item["source"]);path=t/r["output_filename"];old_len=len(g.bin)
            try:
                n=g.mesh_node_id(r["source_node"]);clean_scene()
                obj,prims,joints,uv,kd,weights,has_color=source_mesh(g,n);reduced,_,_=simplify(obj,CAP)
                primitives,repaired,_=mesh_primitives(g,reduced,prims,joints,uv,kd,weights,has_color)
                bpy.data.meshes.remove(reduced)
                require(repaired==0,"Unexpected nearest-donor weight repair")
                exact_alpha(g,primitives,old_len)
                far=g.append_lod_node(n,r["target"],primitives)
                extras=dict(g.doc["nodes"][n].get("extras",{}));extras.update(lod="R2_mobile_v1",source_node=r["source_node"],future_reference_only=True);g.doc["nodes"][far]["extras"]=extras
                g.save(path);report=verify_pack(item,path);verified.append(report);print("AG_BIRD_MOBILE_VERIFIED",aid,report["model"]["r2_triangles"],flush=True)
            except Exception as exc:
                if path.exists():path.unlink()
                blocked[aid]=str(exc);print("AG_BIRD_MOBILE_BLOCKED",aid,str(exc),flush=True)
        r=receipt(c,verified,blocked);text=json.dumps(r,indent=2,sort_keys=True)+"\n"
        if a.check_expected:require(text==(root/RECEIPT).read_text(),"Exact checked receipt changed")
        (t/"animal_overcap_generation_receipt.json").write_text(text)
        out.mkdir(parents=True,exist_ok=True)
        for f in t.iterdir():
            dst=out/f.name;require(dst.resolve().is_relative_to(out) and (not dst.exists() or digest(dst)==digest(f)),"Existing output conflict")
        for f in t.iterdir():
            dst=out/f.name
            if not dst.exists():
                with f.open("rb") as src,dst.open("xb") as target:shutil.copyfileobj(src,target)
    print(f"AG_ANIMAL_OVERCAP_BIRDS_VERIFIED verified={r['verified_count']} blocked={len(r['blocked'])} deferred={len(r['deferred_roles'])} live_promotions=0")
if __name__=="__main__":main()
