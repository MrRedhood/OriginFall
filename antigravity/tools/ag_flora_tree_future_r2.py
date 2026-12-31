#!/usr/bin/env python3
"""Primary flora actual authored R1 and rejected-card R2 reconciliation, future-only geometric tree cohort."""
import argparse,hashlib,json,math,sys,shutil,struct,tempfile
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parents[2]/"world_generation/tools"))
from v1_glb_geometry import GLB,digest
ROOT=Path(__file__).resolve().parents[2]
AUDIT="antigravity/modules/AG-A09/flora_primary_lod_reconciliation.json"
RECEIPT="antigravity/modules/AG-A09/flora_tree_future_r2_receipt.json"
CORE="world_generation/game/data/v1_core_manifest.json"
POLICY="world_generation/data/vegetation_lod_policy.json"
BINDINGS="world_generation/data/vegetation_motion_bindings.json"
PROFILE="world_generation/game/data/asset_profiles/PLT.json"
IDS={"PLT-%06d"%n for n in [1,2,3,10,15,16,17,18,19,20,21,22,23,26,28,29,30,31,32,33]}
CAP=200
def need(value,reason):
    if not value:raise ValueError(reason)
def signature(g,n):
    result=[]
    for p in g.mesh_primitives(n):
        attrs=p["attributes"];need(set(attrs)=={"POSITION","NORMAL","TEXCOORD_0"},"Original tree UV/material channels")
        uv=g.values(attrs["TEXCOORD_0"]);need(len(uv)==len(g.values(attrs["POSITION"])) and all(len(c)==2 and all(math.isfinite(v) for v in c) for c in uv),"Finite original UV")
        result.append({"material":p.get("material",-1),"channels":sorted(attrs),"uv_range":[[min(c[i] for c in uv) for i in range(2)],[max(c[i] for c in uv) for i in range(2)]]})
    return result
def audit(root):
    core=json.loads((root/CORE).read_text());policy=json.loads((root/POLICY).read_text());bindings=json.loads((root/BINDINGS).read_text());profile=json.loads((root/PROFILE).read_text())["records"]
    core_rows={r["id"]:r for r in core["natural_support"] if r["id"].startswith("PLT-")};pm={r["repository_path"]:r for r in core["packs"]};allowed=set(policy["low_far_ids"]);need(len(core_rows)==len(profile)==271 and set(core_rows)==set(profile) and len(bindings)==293 and len(allowed)==100,"Exact primary profile/core/policy scope")
    rows=[];packs={}
    for id,r in sorted(core_rows.items()):
        p=r["repository_path"];need(p.startswith("assets/runtime/flora/") and ".." not in Path(p).parts and bindings[id]["pack"]==Path(p).name,"Exact original path/binding")
        if p not in packs:
            path=root/p;raw=path.read_bytes();pin=pm[p];need(len(raw)==pin["bytes"] and digest(path)==pin["sha256"],"Exact V1 source bytes")
            packs[p]={"path":path,"g":GLB(path),"pins":{"bytes":len(raw),"sha256":digest(path),"git_blob":hashlib.sha1(b"blob "+str(len(raw)).encode()+b"\0"+raw).hexdigest()}}
        item=packs[p];g=item["g"];ns=[g.mesh_node_id(id+"_"+t) for t in ("R0","R1","R2")]
        need(all(n is not None for n in ns),"Exact source tiers")
        tiers={t:{"triangles":g.triangles(n),"quality":g.quality(n),"bounds":g.bounds(n),"materials":[x.get("material",-1) for x in g.mesh_primitives(n)]} for t,n in zip(("R0","R1","R2"),ns)}
        need(0<tiers["R1"]["triangles"]<=300 and tiers["R1"]["quality"]["degenerate"]==tiers["R1"]["quality"]["bad_uv_accessors"]==0,"Actual live R1 clean cap")
        need(tiers["R2"]["triangles"]<=CAP,"Unexpected source over-cap")
        bindings_row=bindings[id];need(id not in allowed or (tiers["R2"]["triangles"]>6 and tiers["R2"]["triangles"]<=.75*tiers["R1"]["triangles"] and tiers["R2"]["materials"]==tiers["R1"]["materials"] and tiers["R2"]["quality"]["degenerate"]==tiers["R2"]["quality"]["bad_uv_accessors"]==0),"Active far approval geometry")
        rows.append({"id":id,"name":profile[id]["name"],"binding":bindings_row,"source_path":p,"source_pins":item["pins"],"tiers":tiers,"approved_far":id in allowed,"future_selected":id in IDS,"status":"approved_geometric_R2" if id in allowed else ("authored_card_static_R2_rejected" if tiers["R2"]["triangles"]<=6 else "other_authored_R2_not_approved")})
    result={"schema":1,"scope":"All 271 primary flora, 27 original packs (excludes 22 secondary crop identities)","pins":{p:digest(root/p) for p in (CORE,POLICY,BINDINGS,PROFILE)},"total":len(rows),"source_packs":len(packs),"approved_far":sum(r["approved_far"] for r in rows),"source_r2_present":len(rows),"source_r2_over_cap":0,"source_r2_missing":0,"not_approved":sum(not r["approved_far"] for r in rows),"not_approved_card":sum(r["status"]=="authored_card_static_R2_rejected" for r in rows),"rows":rows}
    need(result["source_packs"]==27 and result["approved_far"]==95 and result["not_approved"]==176 and result["not_approved_card"]==161,"Exact policy totals")
    return result,packs
def read_source(root):
    result,packs=audit(root);need(result==json.loads((root/AUDIT).read_text()),"Exact historical reconciliation")
    chosen={}
    for row in result["rows"]:
        if row["id"] not in IDS:continue
        id=row["id"];p=row["source_path"];item=packs[p];g=item["g"];n=g.mesh_node_id(id+"_R1")
        need(row["binding"]["kind"]=="tree" and row["status"]=="authored_card_static_R2_rejected" ,"Only unapproved tree card roles")
        need(not g.doc.get("skins") and not g.doc.get("animations") and "skin" not in g.doc["nodes"][n] and not g.doc["nodes"][n].get("children") and g.mesh_node_id(id+"_R2_mobile_v1") is None,"Static authored geometry; motion is existing runtime wind shader, no generated rig")
        signature(g,n)
        if p not in chosen:chosen[p]={**item,"rows":[]}
        chosen[p]["rows"].append(row)
    need(sum(len(x["rows"]) for x in chosen.values())==len(IDS)==20 and len(chosen)==4,"Exact chosen tree cohort")
    return chosen
def verify_pack(item,path,accepted):
    a=item["g"];b=GLB(path);ad,bd=a.doc,b.doc
    need(bytes(a.bin)==bytes(b.bin[:len(a.bin)]),"Original binary prefix")
    for key in ("meshes","accessors","bufferViews"):need(ad[key]==bd[key][:len(ad[key])],"Original "+key)
    mutable={"nodes","meshes","accessors","bufferViews","buffers","scenes"}
    need({k:v for k,v in ad.items() if k not in mutable}=={k:v for k,v in bd.items() if k not in mutable},"Original clips/skins/materials unchanged")
    n=len(ad["nodes"]);need(len(bd["nodes"])==n+len(accepted) and len(bd["meshes"])==len(ad["meshes"])+len(accepted),"Only appended nodes")
    relation={a.mesh_node_id(r["id"]+"_R1"):n+i for i,r in enumerate(accepted)}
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
        id=row["id"];src=a.mesh_node_id(id+"_R1");dest=b.mesh_node_id(id+"_R2_mobile_v1");need(dest==relation[src],"Exact future binding")
        x,y=ad["nodes"][src],bd["nodes"][dest];need({k:v for k,v in x.items() if k not in ("name","mesh","extras")}=={k:v for k,v in y.items() if k not in ("name","mesh","extras")} and "skin" not in y,"Exact static transform")
        extras=dict(x.get("extras",{}));extras.update(lod="R2_mobile_v1",source_node=id+"_R1",future_reference_only=True,static_far_only=True)
        need(y.get("extras")==extras,"Explicit static-only future role")
        q=b.quality(dest);need(6<q["triangles"]<=min(CAP,int(row["tiers"]["R1"]["triangles"]*.75)) and q["degenerate"]==q["bad_uv_accessors"]==q["bad_skin_vertices"]==0,"Mobile geometry")
        old,new=signature(a,src),signature(b,dest)
        need(len(old)==len(new),"Material surfaces")
        for i,j in zip(old,new):
            need(i["material"]==j["material"] and i["channels"]==j["channels"] and all(j["uv_range"][0][k]>=i["uv_range"][0][k]-1e-5 and j["uv_range"][1][k]<=i["uv_range"][1][k]+1e-5 for k in range(2)),"Original material/UV range")
        lo,hi=a.bounds(src);low,high=b.bounds(dest);extent=[hi[i]-lo[i] for i in range(3)];ratio=[(high[i]-low[i])/max(extent[i],1e-8) for i in range(3)];delta=[(low[i]+high[i]-lo[i]-hi[i])*.5 for i in range(3)];drift=abs(low[1]-lo[1])
        need((.85<=ratio[1]<=1.15 and .65<=ratio[0]<=1.35 and .65<=ratio[2]<=1.35) and drift<=.12*max(extent[1],.01),"Bounds guard")
        results.append({"id":id,"target":id+"_R2_mobile_v1","original_r1_triangles":row["tiers"]["R1"]["triangles"],"original_r2_triangles":row["tiers"]["R2"]["triangles"],"binding":row["binding"],"r2_triangles":q["triangles"],"quality":q,"ground_contact_drift_m":drift,"original_bounds":[lo,hi],"mobile_bounds":[low,high],"extent_ratios":ratio,"center_delta_m":delta,"source_signature":old,"mobile_signature":new,"static_far_only":True})
    return {"source_path":item["rows"][0]["source_path"],"source_pins":item["pins"],"output_filename":path.name,"future_sha256":digest(path),"future_bytes":path.stat().st_size,"original_nodes":len(ad["nodes"]),"original_meshes":len(ad["meshes"]),"original_skins":len(ad.get("skins",[])),"original_skin_joint_bindings":sum(len(x["joints"]) for x in ad.get("skins",[])),"native_clips":[x["name"] for x in ad.get("animations",[])],"logical_binary_prefix_bytes":len(a.bin),"roles":results}
def report(root,reports,blocked):
    used={r["id"] for p in reports for r in p["roles"]};need(len(used)==sum(len(p["roles"]) for p in reports) and len({p["source_path"] for p in reports})==len(reports) and used|set(blocked)==IDS and not used&set(blocked),"Exact scope disposition")
    return {"schema":1,"task_id":"AG-FLORA-TREE-FUTURE-R2-VERIFIED","blender_version":"4.3.2","triangle_cap":CAP,"future_only":True,"live_promotions":0,"source_manifest_sha256":digest(root/AUDIT),"verified_count":len(used),"blocked":blocked,"packs":reports}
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
                id=row["id"];n=g.mesh_node_id(id+"_R1");prior=len(g.bin)
                # Rebuild from last accepted state if any individual candidate fails.
                if accepted:g=GLB(path)
                else:g=GLB(item["path"])
                prior=len(g.bin)
                try:
                    clean_scene();obj,p,j,uv,kd,w,col=source_mesh(g,n);need(j==0,"Never synthesize skin")
                    mesh,_,_=simplify(obj,min(CAP,int(row["tiers"]["R1"]["triangles"]*.75)));prims,repaired,_=mesh_primitives(g,mesh,p,j,uv,kd,w,col);bpy.data.meshes.remove(mesh);need(repaired==0,"Unexpected skin repair")
                    i=g.append_lod_node(n,id+"_R2_mobile_v1",prims);extras=dict(g.doc["nodes"][n].get("extras",{}));extras.update(lod="R2_mobile_v1",source_node=id+"_R1",future_reference_only=True,static_far_only=True);g.doc["nodes"][i]["extras"]=extras
                    candidate=temp/("candidate_"+path.name);g.save(candidate);verify_pack(item,candidate,accepted+[row]);candidate.replace(path);accepted.append(row);print("AG_TREE_FUTURE_ACCEPTED",id,flush=True)
                except Exception as exc:blocked[id]=str(exc);print("AG_TREE_FUTURE_BLOCKED",id,str(exc),flush=True)
            if accepted:reports.append(verify_pack(item,path,accepted))
        r=report(root,reports,blocked);encoded=json.dumps(r,indent=2,sort_keys=True)+"\n"
        if expected:need(encoded==(root/RECEIPT).read_text(),"Exact checked receipt")
        (temp/"receipt.json").write_text(encoded)
        out.mkdir(parents=True,exist_ok=True)
        for p in temp.iterdir():
            if p.name.startswith("candidate_"):continue
            dest=out/p.name;need(not dest.exists() or digest(dest)==digest(p),"Existing output conflict")
            if not dest.exists():shutil.copyfile(p,dest)
    print("AG_TREE_FUTURE_VERIFIED",r["verified_count"],"blocked",len(blocked),"live_promotions",0)
def verify(root,out):
    packs=read_source(root);r=json.loads((out/"receipt.json").read_text());reports=[]
    for p in r["packs"]:
        item=packs[p["source_path"]];need(p["output_filename"]==item["path"].name,"Exact derivative filename");ids={x["id"] for x in p["roles"]};rows=[x for x in item["rows"] if x["id"] in ids];reports.append(verify_pack(item,out/p["output_filename"],rows))
    need(report(root,reports,r["blocked"])==r,"Full raw receipt mismatch")
    need(r==json.loads((root/RECEIPT).read_text()),"Checked receipt mismatch")
    print("AG_TREE_FUTURE_BINARY_QA",r["verified_count"],"blocked",len(r["blocked"]),"failures",0)
if __name__=="__main__":
    p=argparse.ArgumentParser();p.add_argument("--repo-root",type=Path,default=ROOT);p.add_argument("--out-dir",type=Path,required=True);p.add_argument("--verify",action="store_true");p.add_argument("--reconcile",action="store_true");p.add_argument("--check-expected",action="store_true");a=p.parse_args(sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else None);root=a.repo_root.resolve();out=a.out_dir.resolve();need(not out.is_relative_to(root) and not root.is_relative_to(out),"Isolated output")
    if a.reconcile:
        result,_=audit(root);out.mkdir(parents=True,exist_ok=True);(out/"flora_primary_lod_reconciliation.json").write_text(json.dumps({k:v for k,v in result.items() if k!="rows"},indent=2,sort_keys=True).rstrip()[:-1]+', "rows": [\n'+",\n".join(json.dumps(r,sort_keys=True,separators=(",",":")) for r in result["rows"])+"\n]}\n");print("AG_FLORA_PRIMARY_RECONCILED",result["total"],result["approved_far"],result["not_approved"],result["not_approved_card"])
    elif a.verify:verify(root,out)
    else:generate(root,out,a.check_expected)
