#!/usr/bin/env python3
"""Exact missing-only civilian skinned animal R2 contract, future-only."""
import hashlib,json,sys
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parents[2]/"world_generation/tools"))
from v1_glb_geometry import GLB,digest
MANIFEST="antigravity/modules/AG-A09/animal_r2_cohort1_manifest.json"
RECEIPT="antigravity/modules/AG-A09/animal_r2_cohort1_receipt.json"
AUDIT="antigravity/modules/AG-A09/animal_lod_profile_reconciliation.json"
CAP=150
IDS={"FAU-000001","FAU-000002","FAU-000003","FAU-000004","FAU-000009","FAU-000010","FAU-000014","FAU-000015","FAU-000016","FAU-000017","PAN-000024","PAN-000025","PAN-000050"}
IDS_2={"FAU-000018","FAU-000019","FAU-000020","FAU-000021","FAU-000022","FAU-000023","FAU-000024","FAU-000025","FAU-000026","FAU-000027","FAU-000028","FAU-000032","FAU-000034","FAU-000035","FAU-000036","PAN-000027"}
def require(ok,reason):
    if not ok:raise ValueError(reason)
def load(p):return json.loads(p.read_text())
def read_contract(root,manifest,cohort=1):
    require(cohort in (1,2),"Exact missing cohorts 1, 2 only")
    ids=IDS if cohort==1 else IDS_2
    root=root.resolve();data=root/"world_generation/game/data";doc=load(manifest)
    require(doc["schema"]==1 and doc["task_id"]==f"AG-ANIMAL-R2-COHORT{cohort}" and doc["triangle_cap"]==CAP and doc["future_only"] is True,"Exact future-only cohort")
    require(digest(root/AUDIT)==doc["reconciliation_sha256"],"Full historical profile reconciliation changed")
    audit={r["id"]:r for r in load(root/AUDIT)["rows"]}
    plan=load(data/"v1_geometry_plan.json");overlay=load(data/"v1_geometry_overlay.json")
    approved={i for r in plan["lods"] if "/fauna/" in r["path"] for i in r["ids"]}|{"FAU-000116"}
    require(not ids&approved,"Selected role already approved")
    species={r["id"]:r for r in load(data/"animal_species.json")["records"]}
    bindings=load(data/"animal_animation_bindings.json")["animals"]
    require(len(doc["rows"])==len(ids) and {r["id"] for r in doc["rows"]}==ids,"Exact selected missing animals")
    out=[]
    for row in doc["rows"]:
        aid=row["id"];rel=Path(row["source_path"]);path=(root/rel).resolve();r=audit[aid]
        require(not rel.is_absolute() and ".." not in rel.parts and rel.parts[:3]==("assets","runtime","fauna") and path.is_relative_to(root) and path.name==row["output_filename"],"Unsafe source path")
        require(species[aid]["fictional"] is False and species[aid]["name"]==row["name"] and species[aid]["management"] in ("wild","managed"),"Only exact real civilian wildlife/livestock")
        require(r["status"]=="missing_original_R2" and r["source_path"]==str(rel) and bindings[aid]["repository_path"]==str(rel),"Already approved or nonmissing source tier")
        raw=path.read_bytes();pin=r["source_pins"]
        require(len(raw)==row["source_bytes"]==pin["bytes"] and digest(path)==row["source_sha256"]==pin["sha256"] and hashlib.sha1(b"blob "+str(len(raw)).encode()+b"\0"+raw).hexdigest()==row["source_git_blob"]==pin["git_blob"],"Exact source blob mismatch")
        g=GLB(path);r0,r1,r2=[g.mesh_node_id(aid+"_"+t) for t in ("R0","R1","R2")]
        require(r0 is not None and r1 is not None and r2 is None and row["target"]==aid+"_R2" and g.triangles(r0)==row["r0_triangles"] and g.triangles(r1)==row["r1_triangles"],"Original actual R0/R1/missing R2 mismatch")
        require(len(g.doc.get("skins",[]))==1 and g.doc["nodes"][r0].get("skin")==g.doc["nodes"][r1].get("skin")==0 and len(g.doc["skins"][0]["joints"])==row["bone_count"],"Exact original shared rig")
        clips=[x["name"] for x in g.doc.get("animations",[])]
        require(clips==row["native_clips"]==bindings[aid]["native_clips"] and len(clips)==15 and all(c["target"].get("node")!=r1 for clip in g.doc["animations"] for c in clip["channels"]),"Original bone-only clip binding changed")
        q=g.quality(r1);require(q["degenerate"]==q["bad_uv_accessors"]==q["bad_skin_vertices"]==0,"Unsafe original R1")
        require(not g.doc["nodes"][r1].get("children") and not any("targets" in p for p in g.mesh_primitives(r1)),"Complex source rig needs separate review")
        out.append({"row":row,"source":path})
    return {"root":root,"rows":out,"cohort":cohort,"manifest_sha256":digest(manifest),"reconciliation_sha256":doc["reconciliation_sha256"],"plan_sha256":digest(data/"v1_geometry_plan.json"),"overlay_sha256":digest(data/"v1_geometry_overlay.json")}

def verify_prefix(original,future,row):
    a,b=original.doc,future.doc;aid=row["id"];old_n=len(a["nodes"])
    require(bytes(future.bin[:len(original.bin)])==bytes(original.bin),"Original logical binary prefix changed")
    for field in ("meshes","accessors","bufferViews"):require(a[field]==b[field][:len(a[field])],"Original "+field+" changed")
    mutable={"nodes","meshes","accessors","bufferViews","buffers","scenes"}
    require({k:v for k,v in a.items() if k not in mutable}=={k:v for k,v in b.items() if k not in mutable},"Original materials, textures, skins, inverse binds or animation changed")
    require(len(b["nodes"])==old_n+1 and len(b["meshes"])==len(a["meshes"])+1 and b["nodes"][-1]["name"]==row["target"],"Unexpected appended mesh role")
    original_r1=original.mesh_node_id(aid+"_R1");links=0
    for old,new in zip(a["nodes"],b["nodes"][:old_n]):
        expected=dict(old)
        if original_r1 in old.get("children",[]):expected["children"]=old["children"]+[old_n];links+=1
        require(expected==new,"Original skeleton/mesh node changed except exact new sibling link")
    require(len(a["scenes"])==len(b["scenes"]),"Scene count changed")
    for old,new in zip(a["scenes"],b["scenes"]):
        expected=dict(old)
        if original_r1 in old.get("nodes",[]):expected["nodes"]=old["nodes"]+[old_n];links+=1
        require(expected==new,"Original scene roots changed")
    require(links==1,"R2 not exactly one sibling in same original hierarchy")
    require(len(a["buffers"])==len(b["buffers"])==1 and {k:v for k,v in a["buffers"][0].items() if k!="byteLength"}=={k:v for k,v in b["buffers"][0].items() if k!="byteLength"},"Buffer metadata changed")
    return {"original_nodes":old_n,"original_meshes":len(a["meshes"]),"original_accessors":len(a["accessors"]),"original_buffer_views":len(a["bufferViews"]),"logical_binary_prefix_bytes":len(original.bin),"original_joints":len(a["skins"][0]["joints"]),"original_clips":len(a["animations"]),"only_added_sibling_links":links}

def signature(g,n):
    out=[]
    for p in g.mesh_primitives(n):
        a=p["attributes"]
        require(set(a)=={"POSITION","NORMAL","TEXCOORD_0","JOINTS_0","WEIGHTS_0"},"Original rig/UV/material channels changed")
        out.append([p.get("material",-1),sorted(a)])
    return out

def verify_role(g,row):
    aid=row["id"];r1=g.mesh_node_id(aid+"_R1");r2=g.mesh_node_id(row["target"])
    require(r1 is not None and r2 is not None,"Missing R2 role")
    old,new=g.doc["nodes"][r1],g.doc["nodes"][r2]
    require({k:v for k,v in old.items() if k not in ("mesh","name","extras")}=={k:v for k,v in new.items() if k not in ("mesh","name","extras")} and new["skin"]==old["skin"]==0,"New role exact original rig/transform")
    expected=dict(old.get("extras",{}));expected.update(lod="R2",future_reference_only=True)
    require(new.get("extras")==expected,"Exact future-only role metadata")
    q=g.quality(r2);require(0<q["triangles"]<=CAP and q["degenerate"]==q["bad_uv_accessors"]==q["bad_skin_vertices"]==0,"Far role triangle/rig/UV quality")
    sig=signature(g,r1);require(sig==signature(g,r2),"Original material and skin/UV channels preserved")
    a,b=g.bounds(r1),g.bounds(r2);extent=[a[1][i]-a[0][i] for i in range(3)]
    ratio=[(b[1][i]-b[0][i])/max(extent[i],1e-8) for i in range(3)]
    center=[((b[0][i]+b[1][i])-(a[0][i]+a[1][i]))*.5 for i in range(3)]
    drift=abs(b[0][1]-a[0][1])
    require(all(extent[i]<=.05 or .60<=ratio[i]<=1.35 for i in range(3)) and all(abs(center[i])<=max(.10,.15*extent[i]) for i in range(3)) and drift<=max(.05,.1*extent[1]),"R2 silhouette/center/ground outside safe tolerance")
    return {"id":aid,"r0_triangles":row["r0_triangles"],"r1_triangles":row["r1_triangles"],"r2_triangles":q["triangles"],"r2_quality":q,"source_material_and_channel_signature":sig,"r1_bounds_m":a,"r2_bounds_m":b,"extent_ratios":ratio,"center_delta_m":center,"ground_contact_drift_m":drift,"skin_index":0,"native_clips":row["native_clips"],"bone_count":row["bone_count"],"runtime_promoted":False}

def verify_pack(item,future):
    row=item["row"];original=GLB(item["source"]);g=GLB(future)
    require(digest(item["source"])==row["source_sha256"],"Source changed")
    return {**row,"future_sha256":digest(future),"future_bytes":future.stat().st_size,"prefix_proof":verify_prefix(original,g,row),"model":verify_role(g,row)}

def receipt(c,verified,blocked):
    cohort=c.get("cohort",1)
    ids=IDS if cohort==1 else IDS_2
    require(len(verified)+len(blocked)==len(c["rows"]) and {r["id"] for r in verified}|set(blocked)==ids,"Incomplete result disposition")
    return {"schema":1,"task_id":f"AG-ANIMAL-R2-COHORT{cohort}-VERIFIED","blender_version":"4.3.2","future_only":True,"live_promotions":0,"triangle_cap":CAP,**{k:c[k] for k in ("manifest_sha256","reconciliation_sha256","plan_sha256","overlay_sha256")},"verified_count":len(verified),"blocked":blocked,"r1_triangles":sum(r["model"]["r1_triangles"] for r in verified),"r2_triangles":sum(r["model"]["r2_triangles"] for r in verified),"packs":verified}
