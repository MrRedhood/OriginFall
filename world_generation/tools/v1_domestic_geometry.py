"""Exact V1 far-art admission for already-searchable managed animals.

This separate stage-only overlay must not add species to the native V1 spawn
roster or change their owned lifecycle. It replaces four already staged
search-only GLB targets with verified append-only far derivatives.
"""
from __future__ import annotations
import json
import re
from pathlib import Path

DOMESTIC_PATH = Path("game/data/v1_domestic_geometry_overlay.json")
# Explicit immutable source + previously reproduced AG derivative pins.
# No broad expansion may piggyback on this small visual-only admission.
DOMESTIC_SPECS = {
    "PAN-000024": ("Donkey_Refined_mobile.glb", 1705168, "3b17d876c3d8bde291d91eef0657128fa03fc0f59f7d7dcfeb2f8ed0e850ff7c", 1724256, "edb9e1a21959b29d4f4c669dccc0dabe45eaacb5cc62e7a1538ea1e0081ef0b1", 418, 148, 25),
    "PAN-000025": ("Mule_Refined_mobile.glb", 1664168, "fa9406ad62ce9514fbb825bc99a123c57a14f0414a83aa249c572760ccdbc4c1", 1682928, "72f69477acfd180ce06a356283f7c5ead740570619a332b5c236af69b0bb83bc", 420, 149, 25),
    "PAN-000027": ("WaterBuffalo_Refined_mobile.glb", 1639620, "1dd2da0c15c0bcac54c5b20340b5e7a760e25c9a1e4a684714f42c8ccf1f74cf", 1655292, "08bc5353099fad33a06c63c63e25c511ab9c805c11d6862a07f685b1378692c2", 296, 148, 25),
    "PAN-000050": ("DomesticCat_Refined_mobile.glb", 1631420, "13b6906813032f7588304df398b4df0541b9427dbce2a304fcfdc6dd30d4ceab", 1647668, "ed0f78416ab8f3bd61df7cc2dea7af517c33afa7b4898eb1e80c8cd8ba15b463", 327, 149, 23),
}


def require(ok, reason):
    if not ok:
        raise ValueError(reason)


def read_domestic_rows(project):
    """Validate exact admission document; no source access/asset loading."""
    path = Path(project) / DOMESTIC_PATH
    if not path.is_file():
        return []
    require(not path.is_symlink(), "Symlinked domestic geometry overlay")
    doc = json.loads(path.read_text(encoding="utf-8"))
    require(doc.get("schema") == 1 and doc.get("kind") == "v1_domestic_search_geometry_overlay" and isinstance(doc.get("packs"), list)
            and len(doc["packs"]) == len(DOMESTIC_SPECS), "Unexpected domestic far-art scope")
    seen = set()
    for row in doc["packs"]:
        require(isinstance(row, dict) and isinstance(row.get("models"), list) and len(row["models"]) == 1, "One already-staged managed role per pack")
        role = row["models"][0]
        require(isinstance(role, dict), "Invalid domestic role")
        id = role.get("id")
        require(id in DOMESTIC_SPECS and id not in seen, "Duplicate/unapproved domesticated model")
        seen.add(id)
        filename, src_bytes, src_hash, geo_bytes, geo_hash, r1, r2, bones = DOMESTIC_SPECS[id]
        require(row.get("repository_path") == "assets/runtime/fauna/" + filename
                and row.get("derivative_path") == "assets/runtime/v1/fauna/" + filename
                and row.get("source_bytes") == src_bytes and row.get("source_sha256") == src_hash
                and row.get("bytes") == geo_bytes and row.get("derivative_sha256") == geo_hash
                and role.get("node") == id + "_R2" and role.get("triangles") == r2 and role.get("r1_triangles") == r1
                and role.get("bones") == bones and role.get("budget") == 150 and role.get("domestic_search") is True,
                "Domestic art identity or exact pins changed")
        clips = role.get("native_clips")
        require(isinstance(clips, list) and len(clips) == len(set(clips)) == 15 and all(isinstance(c, str) and re.fullmatch("[A-Za-z0-9_]+", c) for c in clips), "Invalid native domestic motion identities")
    require(seen == set(DOMESTIC_SPECS), "Incomplete domestic admission")
    return doc["packs"]


def domestic_stage_rows(project):
    rows=[]
    for row in read_domestic_rows(project):
        filename=Path(row["repository_path"]).name
        rows.append({"repository_path":row["repository_path"],"target":"animal_assets/"+filename,"runtime_path":"res://animal_assets/"+filename,
                     "sha256":row["source_sha256"],"bytes":row["source_bytes"],"ids":[row["models"][0]["id"]],
                     "kind":"animal","domestic_search":True})
    return rows


def domestic_plan_rows(project):
    return [{"path":r["repository_path"],"ids":[r["models"][0]["id"]],"budget":150,"sha256":r["source_sha256"],
             "source_bytes":r["source_bytes"],"domestic_search":True} for r in read_domestic_rows(project)]


def _signature(g,n):
    out=[]
    for p in g.mesh_primitives(n):
        a=p["attributes"]
        require(set(a)=={"POSITION","NORMAL","TEXCOORD_0","JOINTS_0","WEIGHTS_0"},"Original domestic rig/material/UV channels")
        out.append((p.get("material",-1),tuple(sorted(a))))
    return out


def verify_domestic_pack(original, final, role):
    """Preserve exact source hierarchy, rig, native clips and all binary data."""
    a,b=original.doc,final.doc
    id=role["id"]
    source=original.mesh_node_id(id+"_R1")
    r0=original.mesh_node_id(id+"_R0")
    target=final.mesh_node_id(id+"_R2")
    require(source is not None and r0 is not None and original.mesh_node_id(id+"_R2") is None and target==len(a["nodes"]), "Exactly one genuinely missing R2")
    require(len(a.get("skins",[]))==1 and len(a["skins"][0]["joints"])==int(role["bones"])
            and a["nodes"][source].get("skin")==a["nodes"][r0].get("skin")==0 and not a["nodes"][source].get("children"), "Original domestic rig")
    require([x["name"] for x in a.get("animations",[])]==role["native_clips"] and all(c["target"].get("node")!=source for clip in a["animations"] for c in clip["channels"]), "Original bone motion clips")
    require(original.triangles(source)==int(role["r1_triangles"]), "Exact original R1 count")
    require(bytes(final.bin[:len(original.bin)])==bytes(original.bin), "Original domestic binary prefix")
    for field in ("meshes","accessors","bufferViews"):
        require(a[field]==b[field][:len(a[field])],"Original domestic "+field)
    mutable={"nodes","meshes","accessors","bufferViews","buffers","scenes"}
    require({k:v for k,v in a.items() if k not in mutable}=={k:v for k,v in b.items() if k not in mutable},"Original domestic textures/rig/animations unchanged")
    require(len(b["nodes"])==len(a["nodes"])+1 and len(b["meshes"])==len(a["meshes"])+1,"Only one domestic R2 appended")
    links=0
    for old,new in zip(a["nodes"],b["nodes"][:len(a["nodes"])]):
        expected=dict(old)
        if source in old.get("children",[]):
            expected["children"]=old["children"]+[target];links+=1
        require(expected==new,"Original domestic hierarchy changed")
    require(len(a["scenes"])==len(b["scenes"]),"Original domestic scene count")
    for old,new in zip(a["scenes"],b["scenes"]):
        expected=dict(old)
        if source in old.get("nodes",[]):
            expected["nodes"]=old["nodes"]+[target];links+=1
        require(expected==new,"Original domestic root changed")
    require(links==1,"Exactly one domestic R2 sibling")
    require(len(a["buffers"])==len(b["buffers"])==1 and
            {k:v for k,v in a["buffers"][0].items() if k!="byteLength"}=={k:v for k,v in b["buffers"][0].items() if k!="byteLength"},"Original domestic buffer metadata")
    old,new=a["nodes"][source],b["nodes"][target]
    require({k:v for k,v in old.items() if k not in ("mesh","name","extras")}=={k:v for k,v in new.items() if k not in ("mesh","name","extras")}
            and new.get("skin")==0,"New domestic R2 rig transform")
    extras=dict(old.get("extras",{}));extras.update(lod="R2",future_reference_only=True)
    require(new.get("extras")==extras,"Exact historical AG append metadata")
    q=final.quality(target)
    require(q["triangles"]==role["triangles"] and 0<q["triangles"]<=150 and q["bad_skin_vertices"]==q["bad_uv_accessors"]==q["degenerate"]==0,"Domestic R2 exact triangle/skin/UV quality")
    require(_signature(original,source)==_signature(final,target),"Original domestic material/skin/UV channel signature")
    lo,hi=original.bounds(source);low,high=final.bounds(target)
    extent=[hi[i]-lo[i] for i in range(3)]
    ratio=[(high[i]-low[i])/max(extent[i],1e-8) for i in range(3)]
    center=[((low[i]+high[i])-(lo[i]+hi[i]))*.5 for i in range(3)]
    require(all(extent[i]<=.05 or .60<=ratio[i]<=1.35 for i in range(3)) and all(abs(center[i])<=max(.10,.15*extent[i]) for i in range(3)) and abs(low[1]-lo[1])<=max(.05,.1*extent[1]),"Domestic far silhouette/contact bounds")
    return {"id":id,"node":id+"_R2","triangles":q["triangles"],"budget":150,"skin":True,"clips":role["native_clips"],"source_R1":role["r1_triangles"]}
