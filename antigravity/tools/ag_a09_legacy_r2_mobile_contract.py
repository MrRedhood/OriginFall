#!/usr/bin/env python3
"""Exact append-only future R2_mobile_v1 contract for authored over-budget civilian legacy packs."""
from __future__ import annotations
import hashlib,json,math
from pathlib import Path
from ag_a09_vehicle_r2_contract import GLB,require,load,sha,safe_path,verify_file
AUDIT="antigravity/audits/AG-A09/vehicle_geometry_audit.json"
PROFILES="world_generation/game/data/asset_profiles/VEH.json"
MANIFEST="antigravity/modules/AG-A09/vehicle_r2_cohort4_manifest.json"
RECEIPT="antigravity/modules/AG-A09/vehicle_r2_cohort4_receipt.json"
CAP=200
PACKS={
 "assets/runtime/transport/Legacy_Air_Rail_001.glb":("5af52244ca6386b55c53a860759db306ffa083ec",60,13),
 "assets/runtime/transport/Legacy_Road_Agri_002.glb":("ef87e89cf57ab8a9179d9a6c4cd73a9844b485d4",54,12),
 "assets/runtime/transport/Legacy_Water_003.glb":("990b52554fe1450d5ae9c83db4b81c24f3bb77c1",33,10),
}
SUFFIX="_R2_mobile_v1"

def read_contract(root:Path,manifest:Path):
    root=root.resolve();m=load(manifest);audit=load(root/AUDIT);profiles=load(root/PROFILES)["records"]
    require(m["schema"]==1 and m["task_id"]=="AG-A09-COHORT4-AUTHORED-R2-MOBILE" and m["target_count"]==35 and m["triangle_cap"]==CAP and m["future_only"] is True,"Exact future-only cohort4 identity")
    require(sha(root/AUDIT)==m["audit_sha256"] and sha(root/PROFILES)==m["profile_sha256"],"Pinned historical audit or profile source changed")
    rows={r["pack_rel_path"]:r for r in m["packs"]}
    require(len(rows)==len(m["packs"])==3 and set(rows)==set(PACKS),"Exact cohort4 source pack set")
    expected={x["id"]:x["r2_triangles"] for x in audit["r2_over_budget"]}
    require(len(expected)==35,"Historical audited overcap count changed")
    seen=set();out=[]
    for path,(blob,original_count,num_targets) in PACKS.items():
        r=rows[path];source=safe_path(root,path,("assets","runtime","transport"))
        require(r["output_filename"]==Path(path).name and r["original_nodes"]==original_count and len(r["targets"])==num_targets,"Pack identity/count")
        verify_file(source,r["source_sha256"],r["source_bytes"])
        raw=source.read_bytes()
        require(hashlib.sha1(b"blob "+str(len(raw)).encode()+b"\0"+raw).hexdigest()==blob==r["source_git_blob"],"Immutable Git blob mismatch")
        g=GLB(source)
        require(len(g.doc["nodes"])==len(g.doc["meshes"])==original_count and not g.doc.get("skins") and not g.doc.get("animations"),"Static source role set changed")
        require(all("mesh" in n and not n.get("children") and "skin" not in n for n in g.doc["nodes"]),"Rigged or non-flat node: manual review")
        require(all("targets" not in pr for me in g.doc["meshes"] for pr in me["primitives"]),"Morph geometry needs separate review")
        names=[n["name"] for n in g.doc["nodes"]];require(len(set(names))==original_count,"Ambiguous original node")
        targets=[]
        for t in r["targets"]:
            aid=t["id"];info=profiles[aid]
            require(aid not in seen and aid in expected and audit["vehicles"][aid]["packs"]==[path.removeprefix("assets/runtime/")],"Audited exact source role")
            seen.add(aid)
            require(info["category"]=="Civilian transport asset" and info["name"]==t["civilian_name"] and info["description"]==info["name"]+" — civilian transport asset.","Only exact civilian profile")
            require(t["source_node"]==aid+"_R2" and t["target_node"]==aid+SUFFIX and t["max_triangles"]==CAP and t["source_triangles"]==expected[aid]>CAP,"Exact versioned role")
            n=g.mesh_node_id(t["source_node"]);require(n is not None and g.mesh_node_id(t["target_node"]) is None and g.triangles(n)==t["source_triangles"],"Original overcap role missing/changed")
            q=g.quality(n);require(q["degenerate"]==q["bad_skin_vertices"]==q["bad_uv_accessors"]==0,"Source quality requires manual repair")
            require(g.doc["nodes"][n].get("extras")=={"id":aid,"tier":"R2"},"Exact authored R2 metadata")
            signature(g,n,source=True)
            targets.append(t)
        out.append({"row":r,"source":source,"targets":targets,"original_names":names})
    require(seen==set(expected),"Exact 35 source overcap roles")
    return {"root":root,"rows":out,"manifest_sha256":sha(manifest),"audit_sha256":m["audit_sha256"],"profile_sha256":m["profile_sha256"]}

def signature(g:GLB,n:int,source=False):
    material_channels=[];ranges=[]
    for p in g.mesh_primitives(n):
        a=p["attributes"]
        require(set(a)=={"POSITION","NORMAL","COLOR_0"},"Legacy original baked-color channel contract changed")
        colors=g.values(a["COLOR_0"]);points=g.values(a["POSITION"])
        size=3 if source else 4
        require(len(colors)==len(points) and all(len(c)==size and all(math.isfinite(x) and -.000001<=x<=1.000001 for x in c) and (source or c[3]==1.0) for c in colors),"Invalid baked vertex colors")
        require(len(g.values(a["NORMAL"]))==len(points),"Missing normals")
        material_channels.append([p.get("material",-1),sorted(a)])
        ranges.append([[min(c[i] for c in colors) for i in range(3)],[max(c[i] for c in colors) for i in range(3)]])
    return {"material_channels":material_channels,"rgb_ranges":ranges,"uv_channels":[],"opaque_alpha":True}

def verify_prefix(original:GLB,future:GLB,added:set[str]):
    a,b=original.doc,future.doc
    require(bytes(future.bin[:len(original.bin)])==bytes(original.bin),"Original logical binary prefix changed")
    for field in ("nodes","meshes","accessors","bufferViews"):
        require(a[field]==b[field][:len(a[field])],f"Original {field} changed")
    mutable={"nodes","meshes","accessors","bufferViews","buffers","scenes"}
    require({k:v for k,v in a.items() if k not in mutable}=={k:v for k,v in b.items() if k not in mutable},"Original material/image/texture/skin/animation/metadata changed")
    tail=b["nodes"][len(a["nodes"]):]
    require(len(tail)==len(added) and {n["name"] for n in tail}==added and len(b["meshes"])==len(a["meshes"])+len(added),"Unexpected appended versioned nodes")
    require(len(a["scenes"])==len(b["scenes"]),"Scene count changed")
    new_roots=set()
    for old,new in zip(a["scenes"],b["scenes"]):
        require({k:v for k,v in old.items() if k!="nodes"}=={k:v for k,v in new.items() if k!="nodes"} and old["nodes"]==new["nodes"][:len(old["nodes"])],"Original scene roots/metadata changed")
        new_roots.update(new["nodes"][len(old["nodes"]):])
    require(new_roots==set(range(len(a["nodes"]),len(b["nodes"]))),"Appended root bindings mismatch")
    require(len(a["buffers"])==len(b["buffers"])==1 and {k:v for k,v in a["buffers"][0].items() if k!="byteLength"}=={k:v for k,v in b["buffers"][0].items() if k!="byteLength"},"Original buffer metadata changed")
    return {"original_nodes":len(a["nodes"]),"original_meshes":len(a["meshes"]),"original_accessors":len(a["accessors"]),"original_buffer_views":len(a["bufferViews"]),"logical_binary_prefix_bytes":len(original.bin),"appended_mobile_nodes":len(added)}

def verify_role(g:GLB,t:dict):
    aid=t["id"];src=g.mesh_node_id(t["source_node"]);node=g.mesh_node_id(t["target_node"])
    require(src is not None and node is not None and g.triangles(src)==t["source_triangles"],"Original/mobile role missing")
    old,new=g.doc["nodes"][src],g.doc["nodes"][node]
    require({k:v for k,v in old.items() if k not in ("name","mesh","extras")}=={k:v for k,v in new.items() if k not in ("name","mesh","extras")},"Original transform/pivot binding changed")
    require(new.get("extras")=={"id":aid,"tier":"R2_mobile_v1","source_node":t["source_node"],"future_reference_only":True},"Versioned future-only binding missing")
    q=g.quality(node);require(0<q["triangles"]<=CAP and q["degenerate"]==q["bad_uv_accessors"]==q["bad_skin_vertices"]==0,"Mobile quality")
    a,b=signature(g,src,source=True),signature(g,node)
    require(a["material_channels"]==b["material_channels"] and a["uv_channels"]==b["uv_channels"],"Material/color/UV channel lost")
    for x,y in zip(a["rgb_ranges"],b["rgb_ranges"]):
        require(all(y[0][i]>=x[0][i]-1e-5 and y[1][i]<=x[1][i]+1e-5 for i in range(3)),"New out-of-source RGB range")
    lo,hi=g.bounds(src);low,high=g.bounds(node);ext=[hi[i]-lo[i] for i in range(3)]
    ratio=[(high[i]-low[i])/max(ext[i],1e-8) for i in range(3)]
    center=[((low[i]+high[i])-(lo[i]+hi[i]))*.5 for i in range(3)]
    drift=abs(low[1]-lo[1])
    require(all(ext[i]<=.05 or .60<=ratio[i]<=1.35 for i in range(3)) and all(abs(center[i])<=max(.10,.15*ext[i]) for i in range(3)) and drift<=max(.05,.1*ext[1]),"Mobile silhouette or ground alignment outside scale-aware guard")
    return {**t,"mobile_triangles":q["triangles"],"mobile_quality":q,"source_color_signature":a,"mobile_color_signature":b,"original_bounds_m":[lo,hi],"mobile_bounds_m":[low,high],"extent_ratios":ratio,"center_delta_m":center,"ground_contact_drift_m":drift,"pivot_preserved":True,"runtime_promoted":False}

def verify_pack(row:dict,future:Path,blocked:dict):
    m=row["row"];verify_file(row["source"],m["source_sha256"],m["source_bytes"])
    g=GLB(future);targets={t["id"]:t for t in row["targets"]}
    require(set(blocked)<=set(targets) and all(isinstance(v,str) and v for v in blocked.values()),"Invalid blocked role evidence")
    models=[verify_role(g,t) for t in row["targets"] if t["id"] not in blocked]
    for aid in blocked:require(g.mesh_node_id(targets[aid]["target_node"]) is None,"Blocked role present")
    proof=verify_prefix(GLB(row["source"]),g,{m["target_node"] for m in models})
    return {"pack_rel_path":m["pack_rel_path"],"source_git_blob":m["source_git_blob"],"source_sha256":m["source_sha256"],"source_bytes":m["source_bytes"],"future_output_filename":future.name,"future_output_sha256":sha(future),"future_output_bytes":future.stat().st_size,"original_node_names":row["original_names"],"prefix_proof":proof,"models":models,"blocked_roles":blocked}

def receipt(c,packs):
    models=[m for p in packs for m in p["models"]];blocked=sum(len(p["blocked_roles"]) for p in packs)
    require(len(models)+blocked==35,"Missing target disposition")
    return {"schema":1,"task_id":"AG-A09-COHORT4-AUTHORED-R2-MOBILE-VERIFIED","blender_version":"4.3.2","triangle_cap":CAP,"future_only":True,"runtime_promotions":0,"manifest_sha256":c["manifest_sha256"],"audit_sha256":c["audit_sha256"],"profile_sha256":c["profile_sha256"],"models_verified":len(models),"blocked":blocked,"source_triangles":sum(m["source_triangles"] for m in models),"mobile_triangles":sum(m["mobile_triangles"] for m in models),"original_mesh_nodes":sum(p["prefix_proof"]["original_nodes"] for p in packs),"packs":packs}
