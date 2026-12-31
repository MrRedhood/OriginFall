#!/usr/bin/env python3
"""Exact authored domestic bird R2 -> distinct versioned future skinned mobile role."""
import hashlib,json,math,sys
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parents[2]/"world_generation/tools"))
from v1_glb_geometry import GLB,digest
MANIFEST="antigravity/modules/AG-A09/animal_overcap_birds_manifest.json"
RECEIPT="antigravity/modules/AG-A09/animal_overcap_birds_receipt.json"
AUDIT="antigravity/modules/AG-A09/animal_lod_profile_reconciliation.json"
CAP=150
IDS={"PAN-%06d"%i for i in (4,5,6,9,10,11,12,14,15,16,17,18,19,20,21,22)}
def require(ok,why):
    if not ok:raise ValueError(why)
def load(p):return json.loads(p.read_text())
def read_contract(root,manifest):
    root=root.resolve();data=root/"world_generation/game/data";m=load(manifest)
    require(m["schema"]==1 and m["task_id"]=="AG-ANIMAL-OVERCAP-BIRDS-R2-MOBILE" and m["triangle_cap"]==CAP and m["future_only"] is True,"Exact future-only authored bird cohort")
    require(digest(root/AUDIT)==m["reconciliation_sha256"],"Historical audit changed")
    audit={x["id"]:x for x in load(root/AUDIT)["rows"]};s={x["id"]:x for x in load(data/"animal_species.json")["records"]};bindings=load(data/"animal_animation_bindings.json")["animals"]
    plan=load(data/"v1_geometry_plan.json");approved={i for p in plan["lods"] if "/fauna/" in p["path"] for i in p["ids"]}|{"FAU-000116"}
    require(len(m["rows"])==16 and {r["id"] for r in m["rows"]}==IDS and not IDS&approved,"Exact non-admitted domestic bird cohort")
    outside={aid for aid,r in audit.items() if r["status"]=="overcap_original_R2"}
    require(len(outside)==38 and len(m["deferred_roles"])==22 and {r["id"] for r in m["deferred_roles"]}==outside-IDS,"Exact deferred overcap scope")
    for d in m["deferred_roles"]:
        r=audit[d["id"]]
        require(d["source_path"]==r["source_path"] and d["source_pins"]==r["source_pins"] and d["original_r2_triangles"]==r["original_r0_r1_r2"]["R2"]["triangles"] and d["source_r2_skinned"] is False and d["pack_skins"]>1,"Deferred mixed pack evidence")
    out=[]
    for r in m["rows"]:
        aid=r["id"];path=(root/r["source_path"]).resolve();rel=Path(r["source_path"]);a=audit[aid]
        require(not rel.is_absolute() and ".." not in rel.parts and rel.parts[:3]==("assets","runtime","fauna") and path.is_relative_to(root) and path.name==r["output_filename"],"Unsafe source path")
        require(s[aid]["fictional"] is False and s[aid]["management"]=="managed" and s[aid]["name"]==r["name"],"Only genuine managed domestic bird")
        require(a["status"]=="overcap_original_R2" and a["source_path"]==str(rel) and bindings[aid]["repository_path"]==str(rel),"Not exact non-admitted authored R2")
        raw=path.read_bytes();pin=a["source_pins"]
        require(len(raw)==r["source_bytes"]==pin["bytes"] and digest(path)==r["source_sha256"]==pin["sha256"] and hashlib.sha1(b"blob "+str(len(raw)).encode()+b"\0"+raw).hexdigest()==r["source_git_blob"]==pin["git_blob"],"Exact original Git blob mismatch")
        g=GLB(path);ns=[g.mesh_node_id(aid+"_"+t) for t in ("R0","R1","R2")]
        require(all(n is not None for n in ns) and [g.triangles(n) for n in ns]==[r["r0_triangles"],r["r1_triangles"],r["original_r2_triangles"]] and r["original_r2_triangles"]>CAP,"Exact original tiers")
        require(r["source_node"]==aid+"_R2" and r["target"]==aid+"_R2_mobile_v1" and g.mesh_node_id(r["target"]) is None,"Distinct future versioned tier")
        require(len(g.doc["skins"])==1 and all(g.doc["nodes"][n].get("skin")==0 for n in ns) and len(g.doc["skins"][0]["joints"])==r["bone_count"],"Exact single native rig")
        clips=[x["name"] for x in g.doc["animations"]]
        require(clips==r["native_clips"]==bindings[aid]["native_clips"] and 14<=len(clips)<=17 and all(x["target"].get("node")!=ns[2] for clip in g.doc["animations"] for x in clip["channels"]),"Exact native bone clip binding")
        q=g.quality(ns[2]);require(q["degenerate"]==q["bad_skin_vertices"]==q["bad_uv_accessors"]==0,"Original R2 unsafe")
        require(not g.doc["nodes"][ns[2]].get("children") and not any("targets" in p for p in g.mesh_primitives(ns[2])),"Unsupported complex R2 hierarchy")
        signature(g,ns[2],source=True)
        out.append({"row":r,"source":path})
    return {"root":root,"rows":out,"deferred_roles":m["deferred_roles"],"manifest_sha256":digest(manifest),"reconciliation_sha256":m["reconciliation_sha256"],"plan_sha256":digest(data/"v1_geometry_plan.json"),"overlay_sha256":digest(data/"v1_geometry_overlay.json")}

def signature(g,n,source=False):
    channels=[];colors=[]
    for p in g.mesh_primitives(n):
        a=p["attributes"];require(set(a)=={"POSITION","NORMAL","TEXCOORD_0","JOINTS_0","WEIGHTS_0","COLOR_0"},"Original rig/UV/baked color coverage changed")
        col=g.values(a["COLOR_0"]);pos=g.values(a["POSITION"])
        require(len(col)==len(pos) and all(len(c)==4 and all(math.isfinite(v) and -.000001<=v<=1.000001 for v in c) and c[3]==1.0 for c in col),"Invalid original opaque RGBA")
        channels.append([p.get("material",-1),sorted(a)]);colors.append([[min(c[i] for c in col) for i in range(3)],[max(c[i] for c in col) for i in range(3)]])
    return {"material_channels":channels,"rgb_ranges":colors,"opaque_alpha":True}

def verify_prefix(original,future,r):
    a,b=original.doc,future.doc;n=len(a["nodes"]);src=original.mesh_node_id(r["source_node"])
    require(bytes(future.bin[:len(original.bin)])==bytes(original.bin),"Original logical binary prefix changed")
    for field in ("meshes","accessors","bufferViews"):require(a[field]==b[field][:len(a[field])],"Original "+field+" changed")
    mutable={"nodes","meshes","accessors","bufferViews","buffers","scenes"}
    require({k:v for k,v in a.items() if k not in mutable}=={k:v for k,v in b.items() if k not in mutable},"Original materials/images/skins/bind/animation changed")
    require(len(b["nodes"])==n+1 and len(b["meshes"])==len(a["meshes"])+1 and b["nodes"][-1]["name"]==r["target"],"Unexpected future role append")
    links=0
    for old,new in zip(a["nodes"],b["nodes"][:n]):
        expected=dict(old)
        if src in old.get("children",[]):expected["children"]=old["children"]+[n];links+=1
        require(expected==new,"Original mesh or rig node changed")
    require(len(a["scenes"])==len(b["scenes"]),"Scene count changed")
    for old,new in zip(a["scenes"],b["scenes"]):
        expected=dict(old)
        if src in old.get("nodes",[]):expected["nodes"]=old["nodes"]+[n];links+=1
        require(expected==new,"Original scene metadata changed")
    require(links==1,"Only exact appended sibling link")
    require(len(a["buffers"])==len(b["buffers"])==1 and {k:v for k,v in a["buffers"][0].items() if k!="byteLength"}=={k:v for k,v in b["buffers"][0].items() if k!="byteLength"},"Buffer metadata changed")
    return {"original_nodes":n,"original_meshes":len(a["meshes"]),"original_accessors":len(a["accessors"]),"original_buffer_views":len(a["bufferViews"]),"logical_binary_prefix_bytes":len(original.bin),"original_joints":len(a["skins"][0]["joints"]),"original_clips":len(a["animations"]),"only_added_sibling_links":links}

def verify_role(g,r):
    n=g.mesh_node_id(r["source_node"]);far=g.mesh_node_id(r["target"])
    require(n is not None and far is not None and g.triangles(n)==r["original_r2_triangles"],"Original/new mobile role")
    a,b=g.doc["nodes"][n],g.doc["nodes"][far]
    require({k:v for k,v in a.items() if k not in ("name","mesh","extras")}=={k:v for k,v in b.items() if k not in ("name","mesh","extras")} and a["skin"]==b["skin"]==0,"Original exact mobile rig/transform")
    e=dict(a.get("extras",{}));e.update(lod="R2_mobile_v1",source_node=r["source_node"],future_reference_only=True)
    require(b.get("extras")==e,"Distinct versioned future-only binding")
    q=g.quality(far);require(0<q["triangles"]<=CAP and q["degenerate"]==q["bad_skin_vertices"]==q["bad_uv_accessors"]==0,"Mobile R2 quality")
    x,y=signature(g,n,source=True),signature(g,far);require(x["material_channels"]==y["material_channels"],"Material/UV/color/skin channels changed")
    for old,new in zip(x["rgb_ranges"],y["rgb_ranges"]):
        require(all(new[0][i]>=old[0][i]-1e-5 and new[1][i]<=old[1][i]+1e-5 for i in range(3)),"Out-of-source RGB range")
    lo,hi=g.bounds(n);low,high=g.bounds(far);ext=[hi[i]-lo[i] for i in range(3)]
    ratio=[(high[i]-low[i])/max(ext[i],1e-8) for i in range(3)];center=[((low[i]+high[i])-(lo[i]+hi[i]))*.5 for i in range(3)];drift=abs(low[1]-lo[1])
    require(all(ext[i]<=.05 or .60<=ratio[i]<=1.35 for i in range(3)) and all(abs(center[i])<=max(.10,.15*ext[i]) for i in range(3)) and drift<=max(.05,.1*ext[1]),"Mobile silhouette or ground guard")
    return {"id":r["id"],"original_r2_triangles":r["original_r2_triangles"],"r2_triangles":q["triangles"],"r2_quality":q,"source_signature":x,"mobile_signature":y,"original_r2_bounds_m":[lo,hi],"mobile_bounds_m":[low,high],"extent_ratios":ratio,"center_delta_m":center,"ground_contact_drift_m":drift,"skin_index":0,"runtime_promoted":False}

def verify_pack(item,future):
    r=item["row"];o=GLB(item["source"]);g=GLB(future)
    require(digest(item["source"])==r["source_sha256"],"Original source changed")
    return {**r,"future_sha256":digest(future),"future_bytes":future.stat().st_size,"prefix_proof":verify_prefix(o,g,r),"model":verify_role(g,r)}

def receipt(c,verified,blocked):
    require(len(verified)+len(blocked)==16 and {r["id"] for r in verified}|set(blocked)==IDS,"Exact selected disposition")
    return {"schema":1,"task_id":"AG-ANIMAL-OVERCAP-BIRDS-R2-MOBILE-VERIFIED","blender_version":"4.3.2","triangle_cap":CAP,"future_only":True,"live_promotions":0,**{k:c[k] for k in ("manifest_sha256","reconciliation_sha256","plan_sha256","overlay_sha256")},"verified_count":len(verified),"blocked":blocked,"deferred_roles":c["deferred_roles"],"original_r2_triangles":sum(r["original_r2_triangles"] for r in verified),"mobile_r2_triangles":sum(r["model"]["r2_triangles"] for r in verified),"packs":verified}
