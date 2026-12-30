#!/usr/bin/env python3
"""Reproducibly select V1 assets without altering canonical sources or save IDs."""
from __future__ import annotations
import argparse, copy, hashlib, json, math, re, struct, subprocess
from pathlib import Path
from collections import defaultdict

PROJECT = "world_generation"
DATA = PROJECT + "/game/data"
HOUSE_FAMILIES = {
    "BLD-000015": [*range(1301, 1321)],
    "BLD-000014": [1271,1272,1276,1277,1279,1280,1522,1525,1526,1530,1297],
    "BLD-000012": [1513,1515,1518],
    "BLD-000013": [1353],
}
ANIMALS = ["FAU-000006","FAU-000007","FAU-000008","FAU-000029","FAU-000030","FAU-000031","FAU-000033","FAU-000061","FAU-000092","FAU-000093","FAU-000095","PAN-000001","PAN-000002","PAN-000007","PAN-000023","PAN-000026","PAN-000049","PAN-000051","PAN-000052","PAN-000053"]
VEHICLES = ["VEH-%06d" % n for n in (2,4,5,6,10,18,20,21,26,28,30,32,59,61,63,65,75,78,81,91)]
ROLE_NODES={"complete":"R1","near":"R0","far":"R2","construction":"frame","damaged":"damaged"}
REQUIRED_ROLES=list(dict.fromkeys(ROLE_NODES.values()))
# Explicit below-ground model features confirmed in original source authoring
# and checked GLB bounds; shallow accidental drift is not called a foundation.
FOUNDATIONS={
    "BLD-000010":{"depth_m":0.20,"evidence":"assets/authoring/primitive_shelters_001.py","feature":"raised wetland hut below-grade piles"},
    "BLD-000017":{"depth_m":0.18,"evidence":"assets/authoring/early_housing_002.py","feature":"stilt village house below-grade piles"},
    "BLD-000032":{"depth_m":0.36,"evidence":"assets/authoring/settlement_infrastructure_004.py","feature":"rainwater catchment lined basin floor"},
}
CAMPUS_KITS=[4,21,116,118,32,31,2,1,25,133,3,21,132,31,118]
CAMPUS_NAMES=["Arcane University","Ley Observatory","Restoration Infirmary","Verdant Conservatory","Tidal Sanctum","Runic Forge","Ward Bastion","Spirit Sanctuary","Alchemical Dispensary","Magitech Institute","Battle Magic Academy","Rift Watchtower","Wildwood Lodge","Solar Temple","University of Applied Science"]

def require(c, m):
    if not c: raise ValueError(m)

def read(root, p): return json.loads((root/p).read_text(encoding="utf-8"))

def save(root, p, data):
    path=root/p
    path.parent.mkdir(parents=True,exist_ok=True)
    path.write_text(json.dumps(data,ensure_ascii=False,sort_keys=True,separators=(",",":"))+"\n", encoding="utf-8")

def sha(path):
    with path.open("rb") as f:return hashlib.file_digest(f,"sha256").hexdigest()

def safe(path):
    p=Path(path)
    require(not p.is_absolute() and ".." not in p.parts and "\\" not in path and path==p.as_posix(),f"unsafe path {path}")
    return p

def glb_json(path):
    with path.open("rb") as f:
        header=f.read(20)
        require(len(header)==20,f"truncated {path}")
        magic,v,total,n,kind=struct.unpack("<4sIIII",header)
        require(magic==b"glTF" and v==2 and total==path.stat().st_size and kind==0x4e4f534a and 0<n<=min(total-20,32*1024*1024),f"bad GLB {path}")
        return json.loads(f.read(n))

def bucket(parent): return f"{parent[:3]}-{int(parent[4:])//100:04d}"

def load_visuals(root):
    base="docs/assets/building_visual_index"
    idx=read(root,base+"/index.json")
    visuals={}
    for shard in sorted(idx["shards"].values(), key=lambda s:s["file"]):
        doc=read(root,base+"/"+shard["file"])
        for id,row in doc["records"].items():
            require(id not in visuals,f"duplicate building {id}")
            require(row["status"]=="resolved",f"unresolved {id}")
            visuals[id]={**row,"pack":doc["packs"][row["runtime"]]}
    require(len(visuals)==idx["resolved_count"],"visual index count")
    # Dedicated campuses are a separate checked visual manifest from later gameplay.
    campus=read(root,DATA+"/campus_visual_manifest.json")
    for pack in campus["packs"]:
        for id in pack["model_ids"]:
            require(id not in visuals,f"duplicate campus {id}")
            visuals[id]={"name":CAMPUS_NAMES[int(id[-3:])-1],"runtime":pack["repository_path"],"lod_nodes":{k:f"{id}_{k}" for k in ("R0","R1","R2")},"pack":{"manifest":"docs/assets/dedicated_campus_exteriors_manifest.json","node_evidence_kind":"approved_campus"}}
    return visuals

def variant_records(root, base, visuals, asset_root):
    rows=[]; packs={}
    geometry_cache={}
    for parent, nums in HOUSE_FAMILIES.items():
        canonical=base[parent]
        require(canonical["role"]=="shelter","variant parent not shelter")
        for number in nums:
            id=f"BLD-{number:06d}"; visual=visuals[id]; source=visual["pack"]["manifest"]
            if source not in geometry_cache:
                geometry_cache[source]={r["id"]: r for r in read(root,source)["records"]}
            qa=geometry_cache[source][id]
            require(qa["name"]==visual["name"],f"artifact identity mismatch {id}")
            lods=qa["game_ready"]
            for role in REQUIRED_ROLES:
                q=lods[role]
                require(q["degenerate_triangles"]==0 and q["triangles"]>0 and len(q["min_meters"])==len(q["max_meters"])==3,f"invalid observed role {id}/{role}")
            span=[max(lods[k]["max_meters"][i] for k in REQUIRED_ROLES)-min(lods[k]["min_meters"][i] for k in REQUIRED_ROLES) for i in (0,2)]
            # Shared mechanic allowed only if centered envelope fits the existing
            # archetype's reserved site. Reserve extra asymmetry in the unshifted mesh.
            parent_dims=[canonical["site_width_m"],canonical["site_depth_m"]]
            require(all(s<=d+0.00001 for s,d in zip(span,parent_dims)),f"oversized housing variant {id}")
            bound=[max(2*max(abs(lods[k]["min_meters"][i]),abs(lods[k]["max_meters"][i])) for k in REQUIRED_ROLES) for i in (0,2)]
            site=[max(d,math.ceil(b*1000)/1000) for b,d in zip(bound,parent_dims)]
            require(all(s<=d*1.2 for s,d in zip(site,parent_dims)),f"off-center visual requires pivot cleanup {id}")
            cur=copy.deepcopy(canonical)
            cur.update(id=id,name=visual["name"],archetype_id=parent,source=source,asset_path=visual["runtime"],pack_file=Path(visual["runtime"]).name,
                       width_m=math.ceil((lods["R0"]["max_meters"][0]-lods["R0"]["min_meters"][0])*1000)/1000,
                       depth_m=math.ceil((lods["R0"]["max_meters"][2]-lods["R0"]["min_meters"][2])*1000)/1000,
                       site_width_m=site[0],site_depth_m=site[1])
            require(cur["mesh_roles"]==ROLE_NODES,f"unexpected base role mapping {parent}")
            rows.append(cur)
            rel=visual["runtime"]
            if rel not in packs:
                path=asset_root/safe(rel)
                doc=glb_json(path)
                names={n["name"] for n in doc["nodes"] if "mesh" in n}
                packs[rel]={"file":path.name,"repository_path":rel,"path":"res://game/building_assets/"+path.name,"sha256":sha(path),"bytes":path.stat().st_size,"model_ids":[],"mesh_names":[],"verified_names":names}
            pack=packs[rel]
            names=[f"{id}_{k}" for k in REQUIRED_ROLES]
            require(set(names)<=pack["verified_names"],f"variant nodes absent from actual GLB {id}")
            pack["model_ids"].append(id);pack["mesh_names"].extend(names)
    require(len(rows)==35 and len({r["id"] for r in rows})==35,"35 distinct variants required")
    for p in packs.values():p.pop("verified_names")
    return {"schema":1,"records":rows,"variant_packs":list(packs.values())}

def core_inputs(root, base, variants, visual):
    data=lambda name:read(root,DATA+"/"+name)
    defs={k:copy.deepcopy(v) for k,v in base.items()}
    approved={}
    def approve(p):
        rel=p["repository_path"];require(rel not in approved,f"duplicate pack {rel}");approved[rel]=p
    for p in data("building_asset_manifest.json")["packs"]:approve(p)
    for p in data("campus_visual_manifest.json")["packs"]:approve(p)
    for name in ("early_workplaces.json","river_workplace.json"):
        doc=data(name)
        for row in doc["records"]:
            require(row["id"] not in defs, "duplicate canonical definition")
            defs[row["id"]]=row
        for p in doc["visual_manifest"]["packs"]:approve(p)
    civic=data("civic_buildings.json")
    for row in civic["records"]:defs[row["id"]]=row
    approve(civic["pack"])
    for i,(name,kit) in enumerate(zip(CAMPUS_NAMES,CAMPUS_KITS)):
        id=f"BLD-{910001+i:06d}"
        row=copy.deepcopy(base[f"BLD-{kit:06d}"])
        row.update(id=id,name=name,role="civic",capacity=8,workstation_tags=[])
        row.update(asset_path=visual[id]["runtime"],pack_file=Path(visual[id]["runtime"]).name)
        row["mesh_roles"]=ROLE_NODES
        defs[id]=row
    # Procedural route facts are checked against the actual GDScript catalog
    # during runtime verification; these rows are metadata, not new mechanics.
    defs["BLD-920001"]={"id":"BLD-920001","name":"Gravel-assisted pedestrian footpath","era":"Stone Age","role":"path","width_m":2,"depth_m":8,"site_width_m":2,"site_depth_m":8,"site_rule":"drained","techs":["stone_tools","stone.aggregate"],"procedural_path":True}
    defs["BLD-000038"]={"id":"BLD-000038","name":"Dirt Road Segment","era":"Neolithic","role":"road","width_m":3,"depth_m":100,"site_width_m":3,"site_depth_m":100,"site_rule":"drained","techs":["stone_tools","stone.aggregate","wood.basic"],"procedural_path":True}
    for row in variants["records"]:defs[row["id"]]=row
    for p in variants["variant_packs"]:approve(p)
    require(len(defs)==153,"all 118 canonical definitions +35 variants")
    citizens=[r for r in data("citizen_visual_registry.json")["archetypes"] if r["species_id"]=="SPC-000001"]
    require(len(citizens)==26,"human core roster mismatch")
    require(set(data("citizen_visual_registry.json")["founder_bindings"].values()) <= {r["id"] for r in citizens},"missing founder art")
    animals=data("animal_animation_bindings.json")["animals"]
    juveniles=data("juvenile_model_bindings.json")["variants"]
    # Retain all exact life-stage and sex model IDs that selected species
    # can produce via the existing lifecycle authority. No new species rules.
    species={row["id"]:row["species_key"] for row in data("animal_species.json")["records"]}
    lifecycle=data("animal_lifecycle_profiles.json")["profiles"]
    life_keys={species[id] for id in ANIMALS}
    life_model_ids=set(ANIMALS)
    for key in life_keys:
        p=lifecycle[key]
        life_model_ids.update(x["id"] for x in p["adult_models"])
        life_model_ids.update(p["juvenile_models"])
    require(life_model_ids-{*ANIMALS}=={"PAN-000003","PAN-000008","PAN-000013","PAN-000054"},"lifecycle dependency set changed; review before pruning")
    animals={k:animals[k] for k in sorted(life_model_ids)}
    juveniles={k:v for k,v in juveniles.items() if v["adult_species_id"] in life_model_ids}
    vehicles={}
    for path in sorted((root/"docs/assets/vehicles").glob("*_manifest.json")):
        doc=json.loads(path.read_text())
        sha_map=doc["sha256"]
        paths=[p for p in sha_map if p.endswith(".glb") and "/runtime/" in p and "_Motion_" not in p]
        require(len(paths)==1,f"vehicle static pack ambiguity: {path}")
        runtime=paths[0]
        for r in doc["records"]:
            id=r["id"]
            if id in VEHICLES:
                require(id not in vehicles,"duplicate vehicle manifest")
                vehicles[id]={"record":r,"repository_path":runtime,"sha256":sha_map[runtime],"source":str(path.relative_to(root))}
    require(set(vehicles)==set(VEHICLES),"missing core vehicle manifest")
    natural=read(root,PROJECT+"/data/natural_asset_bindings.json")
    require(len(natural)>0,"natural dependencies empty")
    return defs,approved,citizens,animals,juveniles,vehicles,natural

def required_pack_paths(approved,citizens,animals,juveniles,vehicles,natural):
    paths=set(approved)
    for row in citizens:
        paths.update(v["repo_path"] for v in row["lods"].values())
    paths.update(v["repository_path"] for v in list(animals.values())+list(juveniles.values()))
    paths.update(v["repository_path"] for v in vehicles.values())
    paths.update(v["path"] for v in natural)
    return sorted(paths)

def read_profiles(root):
    p=DATA+"/asset_profiles";index=read(root,p+"/index.json")
    out={}
    for key,count in sorted(index["counts"].items()):
        rel=f"{p}/{key}.json"; rows=read(root,rel)["records"]
        require(len(rows)==count,f"profile count mismatch {key}")
        for id,row in rows.items():
            require(id not in out,"duplicate profile")
            out[id]={**row,"profile_source":rel}
    return out

def source_geom(root, visual, id, cache):
    source=visual["pack"].get("manifest")
    if not source:return None
    if visual["pack"].get("node_evidence_kind")=="approved_campus":
        if source not in cache:cache[source]={r["id"]:r for r in read(root,source)["records"]}
        r0=cache[source][id]["runtime_mesh_roles"]["R0"]
        lo=r0["bounds_min_xyz_m"];hi=r0["bounds_max_xyz_m"]
        # Authored Blender Z-up coordinates: glTF Y-up (+Y=+Z, +Z=-Y).
        return {"min_meters":[lo[0],lo[2],-hi[1]],"max_meters":[hi[0],hi[2],-lo[1]],"triangles":r0["triangles"]}
    if visual["pack"].get("node_evidence_kind")=="geometry_nodes":
        geometry=visual["pack"]["node_evidence"]
        if geometry not in cache:
            cache[geometry]={r["node"]:r for r in read(root,geometry)["meshes"]}
        record=cache[geometry].get(visual["lod_nodes"]["R0"])
        if record and len(record.get("bounds",[]))==3:
            return {"min_meters":[v[0] for v in record["bounds"]],"max_meters":[v[1] for v in record["bounds"]],"triangles":record["triangles"]}
        return None
    if visual["pack"].get("node_evidence_kind")!="manifest_records":return None
    if source not in cache:
        cache[source]={r["id"]:r for r in read(root,source).get("records",[]) if "id" in r}
    row=cache[source].get(id,{})
    ready=row.get("game_ready",{})
    r0=ready.get("R0",{})
    if not all(k in r0 for k in ("min_meters","max_meters")):return None
    return r0

def biome_label(profile):
    # Only authored explicit prose, never infer new terrain permissions from a name.
    desc=profile.get("description","")
    m=re.search(r"specialized for \*\*(.+?)\*\*",desc)
    return m.group(1) if m else None

def build_core(root,base,visual,variants,asset_root):
    inputs=core_inputs(root,base,variants,visual)
    defs,approved,citizens,animals,juveniles,vehicles,natural=inputs
    profiles=read_profiles(root)
    packs={}
    def add_pack(path,target,id,kind,expected_sha=None,expected_bytes=None):
        src=asset_root/safe(path);safe(target)
        if path not in packs:
            require(src.is_file(),f"required core GLB not present: {path}")
            doc=glb_json(src)
            checked=sha(src);size=src.stat().st_size
            require(not expected_sha or checked==expected_sha,f"checked source hash differs: {path}")
            require(not expected_bytes or size==expected_bytes,f"checked source size differs: {path}")
            packs[path]={"repository_path":path,"runtime_path":"res://"+target,"target":target,"ids":[],"kind":kind,"sha256":checked,"bytes":size,
                         "_nodes":{n.get("name","") for n in doc["nodes"] if "mesh" in n}}
        p=packs[path]
        require(p["target"]==target and p["kind"]==kind,f"conflicting pack binding {path}")
        require(not expected_sha or p["sha256"]==expected_sha,f"checked source hash differs: {path}")
        if id not in p["ids"]:p["ids"].append(id)
        return p
    rows=[];cache={};houses=[];active={}
    for id,r in sorted(defs.items()):
        procedural=r.get("procedural_path",False)
        geom=None; path=None; target=None; lods={};state_nodes={}
        if not procedural:
            path=r["asset_path"];p=approved[path];target="game/building_assets/"+Path(path).name
            info=add_pack(path,target,id,"building",p["sha256"],p["bytes"])
            roles=r["mesh_roles"]
            lods={tier:f"{id}_{tier}" for tier in ("R0","R1","R2")}
            state_nodes={key:f"{id}_{value}" for key,value in roles.items()}
            require(set(lods.values())|set(state_nodes.values()) <= info["_nodes"],f"missing authoritative building mesh {id}")
            geom=source_geom(root,visual[id],id,cache)
        # "has_foundation" denotes observed subgrade visual geometry, not whether
        # the build recipe includes a foundation. Unknown or drift stays null.
        foundation=None
        if geom:
            min_y=geom["min_meters"][1]
            foundation=False # selected source audit found only the three explicit intentional foundations below
        else:min_y=None
        foundation_note=None
        if id in FOUNDATIONS:
            foundation_note=FOUNDATIONS[id]
            require(geom and abs(float(min_y)+foundation_note["depth_m"])<=0.001,"explicit subgrade evidence mismatch "+id)
            foundation=True
        footprint=[math.ceil(r["site_width_m"]),math.ceil(r["site_depth_m"])]
        parent=r.get("archetype_id",id)
        profile=profiles.get(id,{})
        row={"id":id,"visual_variant_id":None if procedural else id,"definition_id":id,"archetype_id":parent,"name":r["name"],"role":r["role"],"biome":biome_label(profile),"era":r["era"],
             "width_m":r["width_m"],"depth_m":r["depth_m"],"site_width_m":r["site_width_m"],"site_depth_m":r["site_depth_m"],"tile_footprint":footprint,"tile_size_m":1,
             "has_foundation":foundation,"min_y_m":min_y,"foundation_status":"intentional_subgrade" if foundation is True else "review_required" if foundation is None and not procedural else ("standard_pivot_normalization_required" if abs(float(min_y))>.001 else "no_subgrade_art_observed") if foundation is False else "not_applicable","foundation_evidence":foundation_note,
             "repository_path":path,"runtime_path":("res://"+target) if target else None,"lod_nodes":lods,"state_nodes":state_nodes,"procedural":procedural,"state":"active",
             "source":r.get("source",DATA+"/civic_buildings.json" if id.startswith("PBL-") and id not in base else DATA+"/building_definitions.json"),
             "definition_source":DATA+"/v1_variant_definitions.json" if id!=parent else PROJECT+"/game/scripts/pedestrian_path_catalog.gd" if procedural else PROJECT+"/game/scripts/campus_catalog.gd" if id.startswith("BLD-910") else DATA+"/early_workplaces.json" if id in ("BLD-000121","BLD-000130") else DATA+"/river_workplace.json" if id=="BLD-000162" else DATA+"/civic_buildings.json" if id not in base else DATA+"/building_definitions.json",
             "capacity":r.get("capacity",0),"site_rule":r["site_rule"],"techs":r.get("techs",[]),"archetype_cost_reference":parent}
        rows.append(row)
        if r["role"]=="shelter":houses.append(id)
        if not procedural:active[id]="core_building"
    require(len(houses)==50,"exact 50 house cards")
    citizen_rows=[]
    for r in citizens:
        for tier,lod in r["lods"].items():
            p=add_pack(lod["repo_path"],lod["path"].removeprefix("res://"),r["id"],"citizen",lod["sha256"],lod["bytes"])
            require(lod.get("visible_mesh",lod["node"]) in p["_nodes"] or lod["node"] in p["_nodes"],f"citizen node absent {r['id']}/{tier}")
        citizen_rows.append({"id":r["id"],"species_id":r["species_id"],"stage":r["stage"],"sex":r["sex"],"lods":r["lods"],"state":"active"})
        active[r["id"]]="core_citizen"
    animal_rows=[]
    for id,r in sorted({**animals,**juveniles}.items()):
        p=add_pack(r["repository_path"],r["path"].removeprefix("res://"),id,"animal",r["sha256"])
        require(set(r["lods"])<=p["_nodes"],f"missing animal mesh {id}")
        animal_rows.append({"id":id,"species_id":r["species_id"],"repository_path":r["repository_path"],"runtime_path":r["path"],"lod_nodes":r["lods"],"state":"active" if id in ANIMALS else "required_lifecycle_model" if id in animals else "required_juvenile"})
        active[id]="core_animal" if id in ANIMALS else "animal_lifecycle_dependency" if id in animals else "juvenile_dependency"
    vehicle_rows=[]
    for id,v in sorted(vehicles.items()):
        path=v["repository_path"];target="vehicle_assets/"+Path(path).name
        p=add_pack(path,target,id,"vehicle",v["sha256"]);q=v["record"]["nodes"]
        # Static exterior vehicle packs are selected for future presentation,
        # not fabricated transport simulation. Missing R2 remains explicit.
        lods={tier:f"{id}_{tier}" for tier in ("R0","R1","R2") if tier in q}
        require(set(lods.values())<=p["_nodes"],f"missing vehicle mesh {id}")
        vehicle_rows.append({"id":id,"name":v["record"]["name"],"repository_path":path,"runtime_path":"res://"+target,"lod_nodes":lods,"state":"selected_art_only","source":v["source"]})
        active[id]="core_vehicle_art"
    natural_rows=[]
    for r in sorted(natural,key=lambda x:x["id"]):
        path=r["path"];target="natural_assets/"+Path(path).name
        add_pack(path,target,r["id"],"natural_support",r.get("sha256"))
        natural_rows.append({"id":r["id"],"name":r["name"],"repository_path":path,"runtime_path":"res://"+target,"state":"required_existing_ecology"})
        active[r["id"]]="natural_support"
    # Record whole-pack selection separately from visual-node selection; a
    # shared package may physically include archived IDs. Do not claim stripped.
    for path,p in packs.items():
        p["ids"].sort();p.pop("_nodes")
    # UI/resource icon bindings are not geometry primaries or GLB packs, but
    # they are real existing runtime dependencies and must not be called cold.
    icon_doc=read(root,DATA+"/resource_icon_bindings.json")
    icons=[]
    for name,r in sorted(icon_doc["packs"].items()):
        rel=r["repository_path"];path=asset_root/safe(rel)
        require(rel.startswith("assets/icons/") and path.name==name and path.suffix==".png" and sha(path)==r["sha256"],f"icon source mismatch {rel}")
        with path.open("rb") as icon_file:
            require(icon_file.read(8)==b"\x89PNG\r\n\x1a\n",f"invalid icon PNG {rel}")
        icons.append({"repository_path":rel,"target":"game/resource_icons/"+name,"runtime_path":"res://game/resource_icons/"+name,"sha256":r["sha256"],"bytes":path.stat().st_size})
    result={"schema":1,"kind":"v1_core_manifest","tile_size_m":1,"buildings":rows,"housing_cards":houses,"variant_packs":variants["variant_packs"],"citizens":citizen_rows,"animals":animal_rows,"vehicles":vehicle_rows,"natural_support":natural_rows,"resource_icons":icons,"packs":sorted(packs.values(),key=lambda p:p["target"]),
        "policy":{"legacy_sources_retained":True,"non_core_visuals_not_new_gameplay":True,"biome":"authored visual context only; existing site rules remain authoritative","shared_pack_nodes":"whole GLB packs may retain additional archived visual nodes until a validated repack","founder_bindings":read(root,DATA+"/citizen_visual_registry.json")["founder_bindings"]}}
    result["counts"]={"gameplay_definitions":len(rows),"house_cards":len(houses),"building_visuals":sum(not r["procedural"] for r in rows),"procedural_definitions":sum(r["procedural"] for r in rows),
                      "citizens":len(citizens),"animal_primaries":len(ANIMALS),"animal_lifecycle_primary_dependencies":len(animals)-len(ANIMALS),"vehicle_art_primaries":len(vehicles),"core_primary_ids":sum(not r["procedural"] for r in rows)+len(citizens)+len(ANIMALS)+len(vehicles),
                      "juvenile_dependencies":len(juveniles),"natural_support_ids":len(natural),"physical_glb_packs":len(packs),"raw_glb_bytes":sum(p["bytes"] for p in packs.values()),"resource_icon_packs":len(icons),"resource_icon_bytes":sum(p["bytes"] for p in icons)}
    save(root,DATA+"/v1_core_manifest.json",result)
    build_archive(root,profiles,visual,active,result)
    print("V1_CORE_CATALOG",json.dumps(result["counts"],sort_keys=True))

def build_archive(root,profiles,visual,active,core):
    # Metadata is deliberately outside Godot's project. Canonical payloads
    # stay immutable in assets/ (already outside the active Android project);
    # a restorable copy plan names each original path and exact commit blob.
    entries=[];geom_cache={}
    active_rows={r["id"]:r for r in core["buildings"] if not r["procedural"]}
    active_pack_by_id={id:pack["repository_path"] for pack in core["packs"] for id in pack["ids"]}
    all_citizens=read(root,DATA+"/citizen_visual_registry.json")["archetypes"]
    profile_ids=set(profiles)
    known_adults=read(root,DATA+"/animal_animation_bindings.json")["animals"]
    known_juveniles=read(root,DATA+"/juvenile_model_bindings.json")["variants"]
    known_vehicles={}
    for path in sorted((root/"docs/assets/vehicles").glob("*_manifest.json")):
        doc=json.loads(path.read_text())
        runtime=next(p for p in doc["sha256"] if p.endswith(".glb") and "/runtime/" in p and "_Motion_" not in p)
        for r in doc["records"]:known_vehicles[r["id"]]=(runtime,{k:r["id"]+"_"+k for k in ("R0","R1","R2") if k in r["nodes"]})
    for id,p in sorted(profiles.items()):
        if id.startswith("CIT-"):continue # Citizen source geometry has a dedicated registry.
        v=visual.get(id,{})
        state=active.get(id,"archived")
        note="Core selection or direct runtime support." if state!="archived" else "No approved V1 gameplay binding; recover original art/catalog when required."
        entry={"id":id,"kind":"age_variant" if id.startswith("JUV-") else "primary","name":p["name"],"category":p.get("category"),"status":state,"profile":p["profile_source"],"reason":note}
        if v:
            entry["repository_path"]=v["runtime"];entry["lod_nodes"]=v["lod_nodes"]
            g=source_geom(root,v,id,geom_cache)
            if g:
                entry["width_m"]=round(g["max_meters"][0]-g["min_meters"][0],6)
                entry["depth_m"]=round(g["max_meters"][2]-g["min_meters"][2],6)
                entry["min_y_m"]=g["min_meters"][1]
                entry["has_foundation"]=True if id in FOUNDATIONS else False if abs(entry["min_y_m"])<=.001 else None
                entry["visual_tile_footprint_reference"]=[math.ceil(2*max(abs(g["min_meters"][i]),abs(g["max_meters"][i]))) for i in (0,2)]
                entry["visual_tile_size_m"]=1
            entry["era"]=p.get("era");entry["biome"]=biome_label(p)
            match=active_rows.get(id)
            entry["archetype_id"]=match["archetype_id"] if match else None
            entry["tile_footprint"]=match["tile_footprint"] if match else None
        elif id in active:
            entry["repository_path"]=active_pack_by_id.get(id)
        elif id in known_adults or id in known_juveniles:
            r=known_adults.get(id,known_juveniles.get(id))
            entry["repository_path"]=r["repository_path"]
            entry["lod_nodes"]=r["lods"]
        elif id in known_vehicles:
            entry["repository_path"],entry["lod_nodes"]=known_vehicles[id]
        elif isinstance(p.get("verified_visual_path"),str):
            entry["repository_path"]=p["verified_visual_path"]
        entries.append(entry)
    for r in all_citizens:
        require(r["id"] in profile_ids and profiles[r["id"]].get("citizen_visual",{}).get("species_id")==r["species_id"],"citizen appearance/profile mismatch")
        entries.append({"id":r["id"],"kind":"primary","name":r["id"],"category":"citizen","status":active.get(r["id"],"archived"),"profile":DATA+"/citizen_visual_registry.json","repository_path":r["lods"]["R0"]["repo_path"],"lod_nodes":{k:v.get("visible_mesh",v["node"]) for k,v in r["lods"].items()},"reason":"Human V1 core" if r["id"] in active else "Other species retained as expansion content"})
    primary_count=sum(e["kind"]=="primary" for e in entries)
    require(len({e["id"] for e in entries})==len(entries),"duplicate archive ID")
    require(primary_count==4243,"review updated primary register before rebuilding archive")
    tracker=(root/"completed assets.md").read_text(encoding="utf-8")
    checked=re.findall(r"^\| ✅ \| ([^| ]+) \|",tracker,re.M)
    require(len(checked)==len(set(checked))==primary_count,"checked primary tracker duplicate or count mismatch")
    require(set(checked)=={e["id"] for e in entries if e["kind"]=="primary"},"profile/citizen primary IDs differ from checked tracker")
    by_status=defaultdict(int)
    for e in entries:by_status[e["status"]]+=1
    # File-level integrity comes from Git tree metadata: no checkout or network
    # of cold binaries is necessary; source payloads and split manifests intact.
    raw=subprocess.check_output(["git","-C",str(root),"ls-tree","-r","-z","HEAD","--","assets/"])
    active_paths={p["repository_path"] for p in core["packs"]}
    dependency_paths=active_paths|{p["repository_path"] for p in core["resource_icons"]}
    files=[]
    for record in raw.split(b"\0"):
        if not record:continue
        header,path=record.split(b"\t",1);mode,kind,blob=header.decode().split();rel=path.decode()
        require(kind=="blob" and mode in ("100644","100755"),f"unsupported source path {rel}")
        safe(rel)
        files.append({"original_path":rel,"archive_relative_path":"payload/"+rel,"git_blob_sha1":blob,"selected_pack":rel in active_paths,"active_export_dependency":rel in dependency_paths})
    require(dependency_paths<={x["original_path"] for x in files},"uncommitted or absent selected dependency")
    save(root,"assets_archive/v1_archive_index.json",{"schema":1,"kind":"reversible_archive_inventory","source_commit":subprocess.check_output(["git","-C",str(root),"rev-parse","HEAD"],text=True).strip(),"entries":entries,
          "counts":{"primary_ids":primary_count,"age_variants":len(entries)-primary_count,"by_status":dict(by_status),"tracked_asset_files":len(files),"selected_pack_files":len(active_paths),"active_export_dependency_files":len(dependency_paths)},"files":files})
    print("V1_ARCHIVE_INDEX",primary_count,"primary IDs",len(entries)-primary_count,"age variants",len(files),"tracked source/runtime asset files",dict(by_status))

def main():
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--root",type=Path,default=Path(__file__).resolve().parents[2])
    ap.add_argument("--asset-root",type=Path,help="optional separate exact same-commit read-only asset checkout")
    ap.add_argument("--variants-only",action="store_true")
    ap.add_argument("--required-paths",action="store_true",help="print required canonical GLB paths for sparse checkout")
    a=ap.parse_args();root=a.root.resolve();asset_root=(a.asset_root or root).resolve()
    if asset_root!=root:
        require(subprocess.check_output(["git","-C",str(root),"rev-parse","HEAD"])==subprocess.check_output(["git","-C",str(asset_root),"rev-parse","HEAD"]),"asset source checkout differs from catalog commit")
    base={r["id"]:r for r in read(root,DATA+"/building_definitions.json")["records"]}
    visual=load_visuals(root)
    variants=variant_records(root,base,visual,asset_root)
    if a.required_paths:
        values=core_inputs(root,base,variants,visual)
        print("\n".join("/"+p for p in required_pack_paths(*values[1:])))
        return
    save(root,DATA+"/v1_variant_definitions.json",variants)
    print("V1_VARIANT_CATALOG",len(variants["records"]),"variants",len(variants["variant_packs"]),"physical GLBs",sum(p["bytes"] for p in variants["variant_packs"]),"bytes")
    if not a.variants_only: build_core(root,base,visual,variants,asset_root)

if __name__=="__main__":main()
