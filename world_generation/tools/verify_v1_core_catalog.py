#!/usr/bin/env python3
"""Audit exact published V1 catalog, physical canonical GLBs, and archive inventory."""
from __future__ import annotations
import argparse, collections, hashlib, json, math, re, subprocess
from pathlib import Path
from build_v1_core_catalog import DATA, PROJECT, ROLE_NODES, FOUNDATIONS, glb_json, read, require, safe, sha, load_visuals, variant_records, core_inputs, required_pack_paths, read_profiles
from v1_archive_payload import load_index, selection
def run(root:Path, asset_root:Path, metadata_only:bool=False):
    core=read(root,DATA+"/v1_core_manifest.json")
    variants=read(root,DATA+"/v1_variant_definitions.json")
    archive=read(root,"assets_archive/v1_archive_index.json")
    checks=0
    def ck(condition,label):
        nonlocal checks
        checks+=1;require(condition,label)
    ck(core["schema"]==1 and core["kind"]=="v1_core_manifest","schema")
    ck(variants["schema"]==1 and core["variant_packs"]==variants["variant_packs"],"variant pack identity")
    base={r["id"]:r for r in read(root,DATA+"/building_definitions.json")["records"]}
    visual=load_visuals(root)
    defs,approved,citizens,animals,juveniles,vehicles,natural=core_inputs(root,base,variants,visual)
    if not metadata_only:
        ck(variant_records(root,base,visual,asset_root)==variants,"variant generator physical replay")
    else:
        ck(len(variants["records"])==35,"metadata variant count")
    by_id={r["id"]:r for r in core["buildings"]}
    ck(len(by_id)==len(core["buildings"])==len(defs)==153 and set(by_id)==set(defs),"exact authoritative def membership")
    ck(set(core["housing_cards"])=={id for id,d in defs.items() if d["role"]=="shelter"} and len(core["housing_cards"])==50,"50 genuine housing identities")
    for row in variants["records"]:
        parent=base[row["archetype_id"]]
        # No new rule, recipe, stage, overhead or capacity may be hidden in
        # an art variant. Only approved identity/geometry/provenance changes.
        allowed={"id","name","width_m","depth_m","site_width_m","site_depth_m","asset_path","pack_file","source","archetype_id"}
        ck({k:v for k,v in row.items() if k not in allowed}=={k:v for k,v in parent.items() if k not in allowed},"mechanic identity "+row["id"])
        ck(row["site_width_m"]>=parent["site_width_m"] and row["site_depth_m"]>=parent["site_depth_m"],"no smaller reserved footprint")
        ck(by_id[row["id"]]["definition_id"]==row["id"] and by_id[row["id"]]["archetype_id"]==parent["id"],"exact variant command identity")
    for id,row in by_id.items():
        d=defs[id]
        ck(row["definition_id"]==id and row["state"]=="active" and row["role"]==d["role"] and row["era"]==d["era"],"definition metadata "+id)
        ck(row["tile_footprint"]==[math.ceil(d["site_width_m"]),math.ceil(d["site_depth_m"])] and row["tile_size_m"]==1,"derived 1m footprint "+id)
        if d.get("procedural_path"):
            ck(row["procedural"] and row["repository_path"] is None and not row["lod_nodes"],"procedural identity")
        else:
            ck(not row["procedural"] and row["repository_path"]==d["asset_path"] and set(row["lod_nodes"])=={"R0","R1","R2"},"art-backed exact path "+id)
            ck(row["has_foundation"]==(id in FOUNDATIONS),"source foundation decision "+id)
            ck(isinstance(row["min_y_m"],(int,float)),"known sourced min_y "+id)
    ck(set(x["id"] for x in core["citizens"])=={x["id"] for x in citizens},"exact human roster")
    ck({x["id"] for x in core["animals"]}==set(animals)|set(juveniles),"all lifecycle representations")
    ck({x["id"] for x in core["vehicles"]}==set(vehicles) and all(x["state"]=="selected_art_only" for x in core["vehicles"]),"no fake vehicle authority")
    ck({x["id"] for x in core["natural_support"]}=={x["id"] for x in natural},"all existing natural dependencies")
    packs={p["repository_path"]:p for p in core["packs"]}
    ck(len(packs)==len(core["packs"]) and set(packs)==set(required_pack_paths(approved,citizens,animals,juveniles,vehicles,natural)),"pack allowlist exact")
    ck(len({p["target"] for p in packs.values()})==len(packs),"no target collision")
    for path,p in packs.items():
        ck(Path(path).parts[:2]==("assets","runtime") and Path(path).suffix==".glb" and safe(path) and safe(p["target"]),"approved path "+path)
        ck(p["runtime_path"]=="res://"+p["target"] and re.fullmatch("[0-9a-f]{64}",p["sha256"]) and p["bytes"]>0,"immutable binding "+path)
        ck(len(set(p["ids"]))==len(p["ids"]) and p["ids"],"nonempty unique pack members "+path)
        if not metadata_only:
            file=asset_root/path
            ck(file.is_file() and sha(file)==p["sha256"] and file.stat().st_size==p["bytes"],"actual GLB SHA/size "+path)
            glb=glb_json(file)
            names={n.get("name","") for n in glb["nodes"] if "mesh" in n}
            if p["kind"]=="building":
                for id in p["ids"]:
                    row=by_id[id];ck(set(row["lod_nodes"].values())|set(row["state_nodes"].values())<=names,"exact model role nodes "+id)
    ck(sum(p["bytes"] for p in packs.values())==core["counts"]["raw_glb_bytes"],"selected source byte count")
    icons=core["resource_icons"]
    expected_icons=read(root,DATA+"/resource_icon_bindings.json")["packs"]
    ck({p["repository_path"] for p in icons}=={p["repository_path"] for p in expected_icons.values()},"all actual resource icon dependency bindings")
    ck(len(icons)==core["counts"]["resource_icon_packs"] and sum(p["bytes"] for p in icons)==core["counts"]["resource_icon_bytes"],"icon byte count")
    for p in icons:
        path=p["repository_path"];name=Path(path).name
        ck(p["target"]=="game/resource_icons/"+name and p["sha256"]==expected_icons[name]["sha256"],"resource icon binding "+name)
        if not metadata_only:
            ck(sha(asset_root/path)==p["sha256"] and (asset_root/path).stat().st_size==p["bytes"],"actual resource icon hash/size "+name)
    files=load_index(root/"assets_archive/v1_archive_index.json")
    ck({path for path,r in files.items() if r["selected_pack"]}==set(packs),"archive versus GLB separation")
    ck({path for path,r in files.items() if r.get("active_export_dependency",False)}==set(packs)|{p["repository_path"] for p in icons},"archive excludes all selected runtime dependencies")
    # Confirm every original asset Git blob still exists at that path on the
    # current branch. Other agents may add derivatives; never require them to
    # appear in an earlier immutable source inventory.
    tree=subprocess.check_output(["git","-C",str(root),"ls-tree","-r","-z","HEAD","--","assets/"])
    current={}
    for record in tree.split(b"\0"):
        if not record:continue
        meta,path=record.split(b"\t",1);current[path.decode()]=meta.decode().split()[2]
    ck(all(current.get(path)==r["git_blob_sha1"] for path,r in files.items()),"all source/archive originals still exact Git blobs")
    parts=[p for p in files if re.fullmatch(r".*\.parts\.json",p)]
    for manifest in parts:
        group=selection(files,[manifest],False)
        ck(len(group)>1 and any(x["original_path"]==manifest for x in group),"complete split restore group "+manifest)
    entries=archive["entries"]
    id_set={e["id"] for e in entries if e["kind"]=="primary"}
    tracker=(root/"completed assets.md").read_text()
    primary=re.findall(r"^\| ✅ \| ([^| ]+) \|",tracker,re.M)
    ck(len(id_set)==len(primary)==4243 and id_set==set(primary),"exact checked primaries retained")
    ck(len(entries)==4275 and len({e["id"] for e in entries})==4275,"deduplicated identity archive")
    ck(len([r for r in entries if r["kind"]=="age_variant"])==32,"age visual variants excluded from primary count")
    cb={e["id"]:e for e in entries if e["id"].startswith(("BLD-","PBL-"))}
    ck(len(cb)==2161 and all("width_m" in e and "depth_m" in e and "min_y_m" in e for e in cb.values()),"all original building visual bounds sourced")
    ck(all(e.get("archetype_id") is None and e.get("tile_footprint") is None for e in cb.values() if e["status"]=="archived"),"archive visual stays non-placeable")
    print("V1_CATALOG_QA",json.dumps({"checks":checks,"failures":0,"physical_glb_packs":0 if metadata_only else len(packs),"counts":core["counts"],"archive_primary_count":sum(e["status"]=="archived" and e["kind"]=="primary" for e in entries),"archive_age_variants":sum(e["status"]=="archived" and e["kind"]=="age_variant" for e in entries),"source_files_preserved":len(files),"split_groups_preserved":len(parts)},sort_keys=True))
if __name__=="__main__":
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--root",type=Path,default=Path(__file__).resolve().parents[2])
    p.add_argument("--asset-root",type=Path)
    p.add_argument("--metadata-only",action="store_true")
    a=p.parse_args()
    run(a.root.resolve(),(a.asset_root or a.root).resolve(),a.metadata_only)
