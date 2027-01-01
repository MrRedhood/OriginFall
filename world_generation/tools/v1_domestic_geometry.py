"""Exact V1 far-art admission for already-searchable managed animals.

This separate stage-only overlay must not add species to the native V1 spawn
roster or change their owned lifecycle. It replaces all 23 already staged
search-only GLB targets with verified append-only far derivatives.
"""
from __future__ import annotations
import json
import math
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


BIRD_SPECS = {
    "PAN-000004": ('PAN-000004_Refined_mobile.glb', 468024, 'dd9617d35f85547a758c558ed6c02a4bf20984b410dc222a74038d81100c5860', 478812, 'ed81bcf2879d2d45af457055956c01c9a0d00c7e842678a04b121149ebee729c', 490, 148, 12, 196, 1490),
    "PAN-000005": ('PAN-000005_Refined_mobile.glb', 637308, '949b5add4bf117c0e157ca23dd0d42d43e279c0cbb9c21ead7743f4395f439d9', 648756, '50421361cef34621f7afd964dd937491f415384ec060b7c4755910057b85539e', 484, 148, 25, 194, 1480),
    "PAN-000006": ('PAN-000006_Refined_mobile.glb', 461916, 'a29b0c1a0a907d27f8711afd83319c16a10bed43e4b083898b2e4754d63a0371', 471912, '271fd0ce8c9270149c5554460be127b2cadd488fc98c4fc9c167560064f00faa', 490, 148, 12, 196, 1490),
    "PAN-000009": ('PAN-000009_Refined_mobile.glb', 495616, 'da913295044d6d75b12dacf10a3dc3555024ef4c838aeb2e3d06ed30cd68fca6', 506328, '3f1ea9fa3cf756fd053b46e8fb20f79f1283b7dd65e8d8394d2be0f98f44a317', 490, 148, 12, 196, 1424),
    "PAN-000010": ('PAN-000010_Refined_mobile.glb', 478508, '9911963b05c8f6fc74b7cec09a721ed73689730c3118c83deb1f0ad319326507', 489152, '483ff62c814c48717d020410386a7e5f7f70152ae9c1715b1066bac4034d6471', 489, 148, 12, 196, 1490),
    "PAN-000011": ('PAN-000011_Refined_mobile.glb', 494424, 'd4310763a2d8c0cbd219b0026d3b669b7993275b596c8648f10708f7cc15d4dd', 504632, 'bb56c042009cc996a090eeb6d07acd5365a7d37b032c11801f2ecbcd8adbde21', 490, 148, 12, 196, 1490),
    "PAN-000012": ('PAN-000012_Refined_mobile.glb', 475988, 'f0f7a058433675e294e2ee0bd9de12150b766b19356792023b122c9190aa0241', 486420, 'edef1eaf3b29a7deb3dc7ab8500182d44713bf8d5694667fd9a24e7312d7fa8d', 490, 148, 12, 196, 1490),
    "PAN-000014": ('PAN-000014_Refined_mobile.glb', 475464, '8d99617610491761455e21850868d78dedfe06cda98d827c04800b859528b81e', 485752, '30326012d1b3b329e9c39596a37e292cb89331f944957775811b32b056580d75', 482, 148, 12, 196, 1328),
    "PAN-000015": ('PAN-000015_Refined_mobile.glb', 462004, '8e3ed43d8e715b022e855b332de98d4689b2a87be6e4d7b725260a566215afdd', 472440, 'cf98f3a6239288cbeb845af126d648fdde01892dfa995a2f69ac9abf05d7de38', 490, 148, 12, 196, 1490),
    "PAN-000016": ('PAN-000016_Refined_mobile.glb', 462032, '3b5dd5200196be674172766b9e898897726e2e9ee675fe639486096da71aa219', 472248, '50e2dbfd378bc586d719963649ad2c8831e1ce402e1a2bd3eb14cc5436a90ae1', 490, 148, 12, 196, 1490),
    "PAN-000017": ('PAN-000017_Refined_mobile.glb', 462432, 'e9c4943b1c63e1fbf7f324371411cb481309f030132bce67b03ab0cc88b2bfa4', 473368, '67294b07f476a90fc77bae359e4908d40045ea2ebddd38cff9735a55a9c68133', 490, 148, 12, 196, 1490),
    "PAN-000018": ('PAN-000018_Refined_mobile.glb', 478944, '074806b8c66086d9056c9492a41890a2fc4f446959fa720ce751fa2b8a5842e5', 490016, '03bed050de906b00e000de7e6228fc15f0dbb4d07b4785bed0fe8432030f408d', 486, 148, 12, 196, 1489),
    "PAN-000019": ('PAN-000019_Refined_mobile.glb', 694132, '578414cc0bb32157890432a70cb4c2c3b653a5ffeb1d1de5890cd75ffb6be884', 705428, 'fa5d5e515067e6dc23deaea3c224e4edef199e75fb2e8ebffe36595cedf6f33c', 483, 148, 25, 194, 1479),
    "PAN-000020": ('PAN-000020_Refined_mobile.glb', 501216, '058c8abded70dd0329d0cd2e57e9ff8223c7624bd21d91b4a36e6ba1ce8c4174', 511928, 'afabc46e2a476fc1822b32d31389f03d8375f6f09d4913037bf318d3a97886e8', 490, 148, 12, 196, 1490),
    "PAN-000021": ('PAN-000021_Refined_mobile.glb', 466464, 'b23fdf2cab9667aeb2c4ae94eebd35d6982a02aea6bed97371e22b5fefd93975', 477320, '46ecae01c7185b8d84dbb12c689d21e274e66d3d6f37ddbbf252ba9eb8b6d236', 490, 148, 12, 196, 1490),
    "PAN-000022": ('PAN-000022_Refined_mobile.glb', 499476, 'ca9af05c708177ea2c5e3898c2ce6523978996566eaa8c39ec13ff8125e2c4a4', 510336, 'd6b0566cffa5c5299b93852d8600543c20c4935bfac8ec44704cf88898e69d67', 490, 148, 12, 196, 1490),
}
JUVENILE_SPECS={
    "JUV-PAN-000024": ("DonkeyFoal_mobile.glb",1751472,"2e479e84dd871612048d10e772a067e909a5a6ecad1f195c369915eb2d36f3a4",1770652,"26a34699c52997b9d7bda02329c4e23a6bfbbcf18852103e9cefead43785bcd4",418,148,25),
    "JUV-PAN-000027": ("BuffaloCalf_mobile.glb",1768368,"f443cb6ee85d4b9182f4880a454b6464bcaf9e26bbbc01541b9516e5686d72e1",1784692,"eb3430e7a19ad5053af07a6f57e293f5bef7bf9c2de1e31a97efc9ee427ff46f",296,148,25),
    "JUV-PAN-000050": ("Kitten_mobile.glb",1745004,"659ba4c4b5baa4a6ea3a05d58e6079edec4c3f6f274ab2ed81aca0ac5fb357c8",1761560,"d1a1df4bff0bcf66d82e5d101cf2dd246c7ed564ca96bfba5fa960d93bee90e6",327,149,23),
}
ACTIVE_SPECS={**DOMESTIC_SPECS,**BIRD_SPECS,**JUVENILE_SPECS}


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
            and len(doc["packs"]) == len(ACTIVE_SPECS), "Unexpected domestic far-art scope")
    seen = set()
    for row in doc["packs"]:
        require(isinstance(row, dict) and isinstance(row.get("models"), list) and len(row["models"]) == 1, "One already-staged managed role per pack")
        role = row["models"][0]
        require(isinstance(role, dict), "Invalid domestic role")
        id = role.get("id")
        require(id in ACTIVE_SPECS and id not in seen, "Duplicate/unapproved domesticated model")
        seen.add(id)
        filename, src_bytes, src_hash, geo_bytes, geo_hash, r1, r2, bones = ACTIVE_SPECS[id][:8]
        bird=id in BIRD_SPECS
        juvenile=id in JUVENILE_SPECS
        require(role.get("domestic_bird",False) is bird and role.get("domestic_juvenile",False) is juvenile, "Exact versioned bird/juvenile scope")
        if juvenile:
            require(role.get("adult_species_id")==id.removeprefix("JUV-"),"Exact biological adult/juvenile identity")
        expected_node=id+("_R2_mobile_v1" if bird else "_R2")
        if bird:require(role.get("original_r2_triangles")==BIRD_SPECS[id][8] and role.get("r0_triangles")==BIRD_SPECS[id][9],"Original bird geometry pins")
        require(row.get("repository_path") == "assets/runtime/fauna/" + filename
                and row.get("derivative_path") == "assets/runtime/v1/fauna/" + filename
                and row.get("source_bytes") == src_bytes and row.get("source_sha256") == src_hash
                and row.get("bytes") == geo_bytes and row.get("derivative_sha256") == geo_hash
                and role.get("node")==expected_node and role.get("triangles") == r2 and role.get("r1_triangles") == r1
                and role.get("bones") == bones and role.get("budget") == 150 and role.get("domestic_search") is True,
                "Domestic art identity or exact pins changed")
        clips = role.get("native_clips")
        require(isinstance(clips, list) and len(clips) == len(set(clips)) and ((14<=len(clips)<=17) if bird else len(clips)==15) and all(isinstance(c, str) and re.fullmatch("[A-Za-z0-9_-]+", c) for c in clips), "Invalid native domestic motion identities")
    require(seen == set(ACTIVE_SPECS), "Incomplete domestic admission")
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
             "source_bytes":r["source_bytes"],"domestic_search":True,"domestic_bird":r["models"][0].get("domestic_bird",False),"domestic_juvenile":r["models"][0].get("domestic_juvenile",False)} for r in read_domestic_rows(project)]


def _signature(g,n,bird=False):
    out=[];color_ranges=[]
    for p in g.mesh_primitives(n):
        a=p["attributes"]
        expected={"POSITION","NORMAL","TEXCOORD_0","JOINTS_0","WEIGHTS_0"}|({"COLOR_0"} if bird else set())
        require(set(a)==expected,"Original domestic rig/material/UV/color channels")
        if bird:
            cols=g.values(a["COLOR_0"]);pos=g.values(a["POSITION"])
            require(len(cols)==len(pos) and all(len(c)==4 and all(math.isfinite(v) and -.000001<=v<=1.000001 for v in c) and c[3]==1.0 for c in cols),"Invalid original opaque RGBA")
            color_ranges.append(([min(c[i] for c in cols) for i in range(3)],[max(c[i] for c in cols) for i in range(3)]))
        out.append((p.get("material",-1),tuple(sorted(a))))
    return out,color_ranges


def verify_domestic_pack(original, final, role):
    """Preserve exact source hierarchy, rig, native clips and all binary data."""
    a,b=original.doc,final.doc
    id=role["id"]
    bird=role.get("domestic_bird",False)
    juvenile=role.get("domestic_juvenile",False)
    r1=original.mesh_node_id(id+"_R1")
    source=original.mesh_node_id(id+("_R2" if bird else "_R1"))
    r0=original.mesh_node_id(id+"_R0")
    target_name=id+("_R2_mobile_v1" if bird else "_R2")
    target=final.mesh_node_id(target_name)
    require(source is not None and r0 is not None and r1 is not None and original.mesh_node_id(target_name) is None and target==len(a["nodes"]), "Exactly one distinct domestic mobile R2")
    if bird:
        require(original.triangles(source)==role["original_r2_triangles"] and original.triangles(r0)==role["r0_triangles"] and a["nodes"][r1].get("skin")==0, "Exact retained authored bird tiers")
        original_quality=original.quality(source)
        require(original_quality["degenerate"]==original_quality["bad_skin_vertices"]==original_quality["bad_uv_accessors"]==0,"Unsafe original bird R2")
    require(len(a.get("skins",[]))==1 and len(a["skins"][0]["joints"])==int(role["bones"])
            and a["nodes"][source].get("skin")==a["nodes"][r0].get("skin")==0 and not a["nodes"][source].get("children"), "Original domestic rig")
    require([x["name"] for x in a.get("animations",[])]==role["native_clips"] and all(c["target"].get("node")!=source for clip in a["animations"] for c in clip["channels"]), "Original bone motion clips")
    require(original.triangles(r1)==int(role["r1_triangles"]), "Exact original R1 count")
    if juvenile:
        for node in (r0,r1):
            e=a["nodes"][node].get("extras",{})
            require(e.get("adult_asset_id")==id.removeprefix("JUV-") and e.get("age_stage")=="juvenile" and e.get("asset_id")==id,"Exact biological juvenile metadata")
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
    extras=dict(old.get("extras",{}))
    if juvenile:
        extras.update(lod="R2",mobile_v1=True,source_node=id+"_R1")
    else:
        extras.update(lod="R2_mobile_v1" if bird else "R2",future_reference_only=True)
        if bird:extras["source_node"]=id+"_R2"
    require(new.get("extras")==extras,"Exact historical AG append metadata")
    q=final.quality(target)
    require(q["triangles"]==role["triangles"] and 0<q["triangles"]<=150 and q["bad_skin_vertices"]==q["bad_uv_accessors"]==q["degenerate"]==0,"Domestic R2 exact triangle/skin/UV quality")
    old_channels,old_rgb=_signature(original,source,bird);new_channels,new_rgb=_signature(final,target,bird)
    require(old_channels==new_channels,"Original domestic material/skin/UV/color channel signature")
    if bird:
        for old,new in zip(old_rgb,new_rgb):
            require(all(new[0][i]>=old[0][i]-1e-5 and new[1][i]<=old[1][i]+1e-5 for i in range(3)),"Out-of-source bird RGB range")
    lo,hi=original.bounds(source);low,high=final.bounds(target)
    extent=[hi[i]-lo[i] for i in range(3)]
    ratio=[(high[i]-low[i])/max(extent[i],1e-8) for i in range(3)]
    center=[((low[i]+high[i])-(lo[i]+hi[i]))*.5 for i in range(3)]
    require(all(extent[i]<=.05 or .60<=ratio[i]<=1.35 for i in range(3)) and all(abs(center[i])<=max(.10,.15*extent[i]) for i in range(3)) and abs(low[1]-lo[1])<=max(.05,.1*extent[1]),"Domestic far silhouette/contact bounds")
    if bird:require(abs(low[1]-lo[1])<=1e-6,"Authored bird original ground contact changed")
    return {"id":id,"node":target_name,"triangles":q["triangles"],"budget":150,"skin":True,"clips":role["native_clips"],"source_R1":role["r1_triangles"]}
