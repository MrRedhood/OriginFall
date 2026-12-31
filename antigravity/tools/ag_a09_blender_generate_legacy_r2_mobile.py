#!/usr/bin/env python3
"""Pinned Blender 4.3.2 authored R2 -> additional future-only R2_mobile_v1."""
import argparse,copy,json,sys,tempfile,shutil,struct
from pathlib import Path
import bpy
sys.path.insert(0,str(Path(__file__).resolve().parent))
from ag_a09_legacy_r2_mobile_contract import read_contract,verify_role,verify_pack,receipt,require,RECEIPT,CAP,GLB,sha
sys.path.insert(0,str(Path(__file__).resolve().parents[2]/"world_generation/tools"))
from optimize_v1_lods_blender import clean_scene,source_mesh,simplify,mesh_primitives

def exact_opaque_alpha(g,primitives,original_length):
    # The immutable historical input is RGB-only. The canonical Blender
    # COLOR_0 writer expands to RGBA; numerical interpolation can yield
    # 0.99999994, which Godot quantizes down to 254/255. Correct only the
    # new color alpha bytes to exact 1.0, preserving RGB and all source data.
    for primitive in primitives:
        accessor=g.doc["accessors"][primitive["attributes"]["COLOR_0"]]
        view=g.doc["bufferViews"][accessor["bufferView"]]
        offset=int(view.get("byteOffset",0))+int(accessor.get("byteOffset",0))
        stride=int(view.get("byteStride",16));count=int(accessor["count"])
        require(accessor["componentType"]==5126 and accessor["type"]=="VEC4" and stride>=16 and offset>=original_length and offset+(count-1)*stride+16<=len(g.bin),"Opacity correction must touch only new RGBA data")
        for i in range(count):struct.pack_into("<f",g.bin,offset+i*stride+12,1.0)

def main():
    require(tuple(bpy.app.version)[:3]==(4,3,2),"Pinned Blender 4.3.2 required")
    p=argparse.ArgumentParser(description=__doc__)
    for n in ("repo-root","manifest","out-dir"):p.add_argument("--"+n,type=Path,required=True)
    p.add_argument("--check-expected",action="store_true");a=p.parse_args(sys.argv[sys.argv.index("--")+1:])
    root,out=a.repo_root.resolve(),a.out_dir.resolve()
    require(not out.is_relative_to(root) and not root.is_relative_to(out),"Isolated output required")
    c=read_contract(root,a.manifest);packs=[]
    with tempfile.TemporaryDirectory(prefix="ag-a09-legacy-mobile-") as tmp:
        t=Path(tmp)
        for row in c["rows"]:
            g=GLB(row["source"]);blocked={}
            for spec in row["targets"]:
                old=copy.deepcopy(g.doc);size=len(g.bin)
                try:
                    n=g.mesh_node_id(spec["source_node"]);clean_scene()
                    obj,prims,joints,uv,kd,weights,has_color=source_mesh(g,n)
                    reduced,_,_=simplify(obj,CAP)
                    primitives,repaired,discarded=mesh_primitives(g,reduced,prims,joints,uv,kd,weights,has_color)
                    bpy.data.meshes.remove(reduced)
                    require(repaired==0,"Unexpected rig repair")
                    exact_opaque_alpha(g,primitives,size)
                    i=g.append_lod_node(n,spec["target_node"],primitives)
                    g.doc["nodes"][i]["extras"]={"id":spec["id"],"tier":"R2_mobile_v1","source_node":spec["source_node"],"future_reference_only":True}
                    report=verify_role(g,spec)
                    print("AG_A09_COHORT4_MOBILE",spec["id"],report["mobile_triangles"],flush=True)
                except Exception as exc:
                    g.doc=old;del g.bin[size:]
                    blocked[spec["id"]]=str(exc)
                    print("AG_A09_COHORT4_BLOCKED",spec["id"],str(exc),flush=True)
            path=t/row["row"]["output_filename"];g.save(path)
            packs.append(verify_pack(row,path,blocked))
        r=receipt(c,packs);text=json.dumps(r,indent=2,sort_keys=True)+"\n"
        if a.check_expected:require(text==(root/RECEIPT).read_text(),"Checked receipt drift")
        name="vehicle_r2_generation_receipt.json";(t/name).write_text(text)
        out.mkdir(parents=True,exist_ok=True)
        for f in t.iterdir():
            dst=out/f.name;require(dst.resolve().is_relative_to(out) and (not dst.exists() or sha(f)==sha(dst)),"Existing output differs/unsafe")
        for f in t.iterdir():
            dst=out/f.name
            if not dst.exists():
                with f.open("rb") as src,dst.open("xb") as target:shutil.copyfileobj(src,target)
    print(f"AG_A09_COHORT4_VERIFIED packs=3 verified={r['models_verified']} blocked={r['blocked']} preserved_original={r['original_mesh_nodes']} live_promotions=0")
if __name__=="__main__":main()
