#!/usr/bin/env python3
"""Exact authored mixed-pack static far-tier derivative; no original or active data changes."""
import argparse,hashlib,json,math,sys,shutil,struct,tempfile
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parents[2]/"world_generation/tools"))
from v1_glb_geometry import GLB,digest
ROOT=Path(__file__).resolve().parents[2]
MANIFEST="antigravity/modules/AG-A09/animal_overcap_birds_manifest.json"
RECEIPT="antigravity/modules/AG-A09/animal_mixed_static_r2_receipt.json"
IDS={"PAN-%06d"%n for n in [30,31,33,34,*range(35,49),55,56,57,58]}
CAP=150
def need(value,reason):
    if not value:raise ValueError(reason)
def signature(g,n):
    result=[]
    for p in g.mesh_primitives(n):
        attrs=p["attributes"];need(set(attrs)=={"POSITION","NORMAL","TEXCOORD_0","COLOR_0"},"Static UV/color-only authored far tier required")
        col=g.values(attrs["COLOR_0"]);need(all(len(c)==4 and c[3]==1.0 and all(math.isfinite(v) and -1e-6<=v<=1+1e-6 for v in c) for c in col),"Opaque source color")
        result.append({"material":p.get("material",-1),"channels":sorted(attrs),"rgb_range":[[min(c[i] for c in col) for i in range(3)],[max(c[i] for c in col) for i in range(3)]]})
    return result
def read_source(root):
    m=json.loads((root/MANIFEST).read_text());rows=m["deferred_roles"];need(len(rows)==22 and {x["id"] for x in rows}==IDS,"Exact 22 future mixed roles")
    packs={}
    for row in rows:
        path=(root/row["source_path"]).resolve();rel=Path(row["source_path"]);need(rel.parts[:3]==("assets","runtime","fauna") and ".." not in rel.parts,"Source path")
        if row["source_path"] not in packs:
            raw=path.read_bytes();pin=row["source_pins"]
            need(len(raw)==pin["bytes"] and digest(path)==pin["sha256"] and hashlib.sha1(b"blob "+str(len(raw)).encode()+b"\0"+raw).hexdigest()==pin["git_blob"],"Immutable source blob")
            packs[row["source_path"]]={"path":path,"rows":[],"g":GLB(path),"pins":pin}
        item=packs[row["source_path"]];g=item["g"];id=row["id"];n=g.mesh_node_id(id+"_R2")
        need(item["pins"]==row["source_pins"] and len(g.doc["skins"])==row["pack_skins"] and len(g.doc["animations"])==row["pack_clips"],"Exact source rig/clip evidence")
        need(n is not None and g.mesh_node_id(id+"_R2_mobile_v1") is None and g.triangles(n)==row["original_r2_triangles"]>CAP,"Authored over-cap tier")
        node=g.doc["nodes"][n];need("skin" not in node and not node.get("children") and not any("targets" in p for p in g.mesh_primitives(n)),"Original static leaf")
        need(not any(c["target"].get("node")==n for a in g.doc["animations"] for c in a["channels"]),"Direct source animation unsupported")
        q=g.quality(n);need(q["degenerate"]==q["bad_uv_accessors"]==0,"Source integrity");signature(g,n)
        item["rows"].append(row)
    need(len(packs)==5,"Exact original packs")
    return packs
def verify_pack(item,path,accepted):
    a=item["g"];b=GLB(path);ad,bd=a.doc,b.doc
    need(bytes(a.bin)==bytes(b.bin[:len(a.bin)]),"Original binary prefix")
    for key in ("meshes","accessors","bufferViews"):need(ad[key]==bd[key][:len(ad[key])],"Original "+key)
    mutable={"nodes","meshes","accessors","bufferViews","buffers","scenes"}
    need({k:v for k,v in ad.items() if k not in mutable}=={k:v for k,v in bd.items() if k not in mutable},"Original clips/skins/materials unchanged")
    n=len(ad["nodes"]);need(len(bd["nodes"])==n+len(accepted) and len(bd["meshes"])==len(ad["meshes"])+len(accepted),"Only appended nodes")
    relation={a.mesh_node_id(r["id"]+"_R2"):n+i for i,r in enumerate(accepted)}
    links=[]
    for old,new in zip(ad["nodes"],bd["nodes"][:n]):
        expect=dict(old);add=[v for k,v in relation.items() if k in old.get("children",[])]
        if add:expect["children"]=old["children"]+add;links+=add
        need(expect==new,"Original node/rig transform")
    need(len(ad["scenes"])==len(bd["scenes"]),"Scene count")
    for old,new in zip(ad["scenes"],bd["scenes"]):
        expect=dict(old);add=[v for k,v in relation.items() if k in old.get("nodes",[])]
        if add:expect["nodes"]=old["nodes"]+add;links+=add
        need(expect==new,"Original scene roots")
    need(sorted(links)==sorted(relation.values()),"Exactly one sibling ref per future node")
    need(len(ad["buffers"])==len(bd["buffers"])==1 and {k:v for k,v in ad["buffers"][0].items() if k!="byteLength"}=={k:v for k,v in bd["buffers"][0].items() if k!="byteLength"},"Buffer metadata")
    results=[]
    for row in accepted:
        id=row["id"];src=a.mesh_node_id(id+"_R2");dest=b.mesh_node_id(id+"_R2_mobile_v1");need(dest==relation[src],"Exact future binding")
        x,y=ad["nodes"][src],bd["nodes"][dest];need({k:v for k,v in x.items() if k not in ("name","mesh","extras")}=={k:v for k,v in y.items() if k not in ("name","mesh","extras")} and "skin" not in y,"Exact static transform")
        extras=dict(x.get("extras",{}));extras.update(lod="R2_mobile_v1",source_node=id+"_R2",future_reference_only=True,static_far_only=True)
        need(y.get("extras")==extras,"Explicit static-only future role")
        q=b.quality(dest);need(0<q["triangles"]<=CAP and q["degenerate"]==q["bad_uv_accessors"]==q["bad_skin_vertices"]==0,"Mobile geometry")
        old,new=signature(a,src),signature(b,dest)
        need(len(old)==len(new),"Material surfaces")
        for i,j in zip(old,new):
            need(i["material"]==j["material"] and i["channels"]==j["channels"] and all(j["rgb_range"][0][k]>=i["rgb_range"][0][k]-1e-5 and j["rgb_range"][1][k]<=i["rgb_range"][1][k]+1e-5 for k in range(3)),"Original material/UV/color range")
        lo,hi=a.bounds(src);low,high=b.bounds(dest);extent=[hi[i]-lo[i] for i in range(3)];ratio=[(high[i]-low[i])/max(extent[i],1e-8) for i in range(3)];delta=[(low[i]+high[i]-lo[i]-hi[i])*.5 for i in range(3)];drift=abs(low[1]-lo[1])
        need(all(extent[i]<=.05 or .60<=ratio[i]<=1.35 for i in range(3)) and all(abs(delta[i])<=max(.1,.15*extent[i]) for i in range(3)) and drift<=max(.05,.1*extent[1]),"Bounds guard")
        results.append({"id":id,"target":id+"_R2_mobile_v1","original_r2_triangles":row["original_r2_triangles"],"r2_triangles":q["triangles"],"quality":q,"ground_contact_drift_m":drift,"original_bounds":[lo,hi],"mobile_bounds":[low,high],"extent_ratios":ratio,"center_delta_m":delta,"source_signature":old,"mobile_signature":new,"static_far_only":True})
    return {"source_path":item["rows"][0]["source_path"],"source_pins":item["pins"],"output_filename":path.name,"future_sha256":digest(path),"future_bytes":path.stat().st_size,"original_nodes":len(ad["nodes"]),"original_meshes":len(ad["meshes"]),"original_skins":len(ad["skins"]),"original_skin_joint_bindings":sum(len(x["joints"]) for x in ad["skins"]),"native_clips":[x["name"] for x in ad["animations"]],"logical_binary_prefix_bytes":len(a.bin),"roles":results}
def report(root,reports,blocked):
    used={r["id"] for p in reports for r in p["roles"]};need(len(used)==sum(len(p["roles"]) for p in reports) and len({p["source_path"] for p in reports})==len(reports) and used|set(blocked)==IDS and not used&set(blocked),"Exact scope disposition")
    return {"schema":1,"task_id":"AG-ANIMAL-MIXED-STATIC-R2-VERIFIED","blender_version":"4.3.2","triangle_cap":CAP,"future_only":True,"live_promotions":0,"source_manifest_sha256":digest(root/MANIFEST),"verified_count":len(used),"blocked":blocked,"packs":reports}
def generate(root,out,expected):
    import bpy
    from optimize_v1_lods_blender import clean_scene,source_mesh,simplify,mesh_primitives
    need(tuple(bpy.app.version)[:3]==(4,3,2),"Pinned Blender")
    packs=read_source(root);reports=[];blocked={}
    with tempfile.TemporaryDirectory(prefix="ag-static-far-") as scratch:
        temp=Path(scratch)
        for item in packs.values():
            g=GLB(item["path"]);accepted=[];path=temp/item["path"].name
            for row in item["rows"]:
                id=row["id"];n=g.mesh_node_id(id+"_R2");prior=len(g.bin)
                # Rebuild from last accepted state if any individual candidate fails.
                if accepted:g=GLB(path)
                else:g=GLB(item["path"])
                prior=len(g.bin)
                try:
                    clean_scene();obj,p,j,uv,kd,w,col=source_mesh(g,n);need(j==0,"Never synthesize skin")
                    mesh,_,_=simplify(obj,CAP);prims,repaired,_=mesh_primitives(g,mesh,p,j,uv,kd,w,col);bpy.data.meshes.remove(mesh);need(repaired==0,"Unexpected skin repair")
                    for prim in prims:
                        ac=g.doc["accessors"][prim["attributes"]["COLOR_0"]];v=g.doc["bufferViews"][ac["bufferView"]];off=int(v.get("byteOffset",0))+int(ac.get("byteOffset",0));stride=int(v.get("byteStride",16));need(ac["componentType"]==5126 and ac["type"]=="VEC4" and off>=prior and stride>=16 and off+(ac["count"]-1)*stride+16<=len(g.bin),"New-only opaque alpha")
                        for i in range(ac["count"]):struct.pack_into("<f",g.bin,off+i*stride+12,1.0)
                    i=g.append_lod_node(n,id+"_R2_mobile_v1",prims);extras=dict(g.doc["nodes"][n].get("extras",{}));extras.update(lod="R2_mobile_v1",source_node=id+"_R2",future_reference_only=True,static_far_only=True);g.doc["nodes"][i]["extras"]=extras
                    candidate=temp/("candidate_"+path.name);g.save(candidate);verify_pack(item,candidate,accepted+[row]);candidate.replace(path);accepted.append(row);print("AG_STATIC_FAR_ACCEPTED",id,flush=True)
                except Exception as exc:blocked[id]=str(exc);print("AG_STATIC_FAR_BLOCKED",id,str(exc),flush=True)
            if accepted:reports.append(verify_pack(item,path,accepted))
        r=report(root,reports,blocked);encoded=json.dumps(r,indent=2,sort_keys=True)+"\n"
        if expected:need(encoded==(root/RECEIPT).read_text(),"Exact checked receipt")
        (temp/"receipt.json").write_text(encoded)
        out.mkdir(parents=True,exist_ok=True)
        for p in temp.iterdir():
            if p.name.startswith("candidate_"):continue
            dest=out/p.name;need(not dest.exists() or digest(dest)==digest(p),"Existing output conflict")
            if not dest.exists():shutil.copyfile(p,dest)
    print("AG_ANIMAL_STATIC_FAR_VERIFIED",r["verified_count"],"blocked",len(blocked),"live_promotions",0)
def verify(root,out):
    packs=read_source(root);r=json.loads((out/"receipt.json").read_text());reports=[]
    for p in r["packs"]:
        item=packs[p["source_path"]];need(p["output_filename"]==item["path"].name,"Exact derivative filename");ids={x["id"] for x in p["roles"]};rows=[x for x in item["rows"] if x["id"] in ids];reports.append(verify_pack(item,out/p["output_filename"],rows))
    need(report(root,reports,r["blocked"])==r,"Full raw receipt mismatch")
    need(r==json.loads((root/RECEIPT).read_text()),"Checked receipt mismatch")
    print("AG_ANIMAL_STATIC_FAR_BINARY_QA",r["verified_count"],"blocked",len(r["blocked"]),"failures",0)
if __name__=="__main__":
    p=argparse.ArgumentParser();p.add_argument("--repo-root",type=Path,default=ROOT);p.add_argument("--out-dir",type=Path,required=True);p.add_argument("--verify",action="store_true");p.add_argument("--check-expected",action="store_true");a=p.parse_args(sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else None);root=a.repo_root.resolve();out=a.out_dir.resolve();need(not out.is_relative_to(root) and not root.is_relative_to(out),"Isolated output")
    if a.verify:verify(root,out)
    else:generate(root,out,a.check_expected)
