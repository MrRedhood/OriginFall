#!/usr/bin/env python3
"""Prepare a minimal isolated Android export project from current checked private main.

Only active runtime scripts/manifest data and exact referenced GLB packs are copied.
Developer QA/master artwork and unrelated assets are excluded. The generated project
contains an observational startup probe; the actual planet_preview remains main_scene.
"""
from early_workplace_manifest import load_early_workplaces, load_river_workplace
import argparse
import hashlib
import json
from pathlib import Path
import re
import shutil
import struct
import subprocess
from v1_domestic_geometry import read_domestic_rows
from v1_stage_contract import (CORE_PATH, VARIANTS_PATH, CARDS_PATH, CITIZENS_PATH, GEOMETRY_PLAN_PATH, OVERLAY_PATHS, FAUNA4_PATH, FAUNA5_PATH, FAUNA6_PATH, FAUNA7_PATH,
                               approved_card_pages, approved_legacy_additions, selected_assets, geometry_evidence_paths)

MAX_SOURCE_BYTES = 360 * 1024**2  # hard V1 source/geometry budget, not runtime RAM
MAX_LEGACY_OPERATIONAL_EXTRA_BYTES = 8 * 1024**2  # exact allowlisted original art only for expanded developer/host stages
MAX_ASSET_PACKS = 220  # 178 projected exact checked packs (current 148 + 18 station + 12 juveniles); allow bounded additions, retain 360 MiB raw cap
MAX_DATA_BYTES = 24 * 1024**2
MAX_ICON_BYTES = 8 * 1024**2
MAX_ICON_PACKS = 32
# One original already-authored mobile pack for the exact paid winnowing-yard
# capability. It is not a new core roster identity or a generated mesh.
WINNOWING_YARD_PACK = {
    "repo_path": "assets/runtime/buildings/priority/Priority_Husbandry_005.glb",
    "target": "game/building_assets/Priority_Husbandry_005.glb",
    "sha256": "01e0fe08c1899e5c4a85e346846761d8fbf48aae4fcbdcd597a7c76c23c262ee",
    "expected_bytes": 1667264,
}
STARTER_MARKET_PACK = {
    "repo_path": "assets/runtime/buildings/priority/Priority_Retail_004.glb",
    "target": "game/building_assets/Priority_Retail_004.glb",
    "sha256": "066e5f4bb0cb07fe929199a9de5a983a2f2a2664aac38babc66a8807bde996ca",
    "expected_bytes": 1256544,
}
ADDITIONAL_ORIGINAL_OPERATIONAL_PACKS = [
    {"repo_path": "assets/runtime/buildings/Fuel_Biomass_015.glb", "target": "game/building_assets/Fuel_Biomass_015.glb",
     "sha256": "c44f37cdbe1bb7897bc888938de99313500bade75d6c62affe4c59d079bc9bfb", "expected_bytes": 2365876},
    {"repo_path": "assets/runtime/buildings/priority/Priority_Civic_Utilities_009.glb", "target": "game/building_assets/Priority_Civic_Utilities_009.glb",
     "sha256": "79d8a670f79e5ec20030ba20a2965ed49b89f53c8a5f5bfdbae0db2fed033327", "expected_bytes": 1545720},
    {"repo_path": "assets/runtime/buildings/priority/Priority_Resilience_008.glb", "target": "game/building_assets/Priority_Resilience_008.glb",
     "sha256": "c3ee9e6fdc0e413c0364a3ad2864d8703d0e11890abaf0e931e6dcc9f97a74ad", "expected_bytes": 473808},
]
# The exact existing census source pack is developer-only; compact V1
# contains neither the site alias nor this extra original source payload.
V2_CENSUS_PACK = {"repo_path": "assets/runtime/buildings/legacy/Legacy_Exterior_Buildings_003.glb",
                  "target": "game/building_assets/Legacy_Exterior_Buildings_003.glb",
                  "sha256": "8548c8ccbb7539518b4ba718df6a1646f0f03188e2b4208d7be62d3874db9cdd",
                  "expected_bytes": 1810088}
# Exact legacy/developer-only timber tank pack. Not part of V1 roster.
V2_TIMBER_TANK_PACK = {"repo_path": "assets/runtime/water/Water_Sources_Storage_001.glb",
                       "target": "game/building_assets/Water_Sources_Storage_001.glb",
                       "sha256": "bea3134c9f4c4a7d22dd2535d58e884fc5e44cee206520818e22a8f67ab95d08",
                       "expected_bytes": 896728}
# Developer only: exact modern grain elevator original, never in compact V1.
V2_GRAIN_ELEVATOR_PACK = {"repo_path": "assets/runtime/infrastructure/Infrastructure_Civilian_Logistics_004.glb",
                         "target": "game/building_assets/Infrastructure_Civilian_Logistics_004.glb",
                         "sha256": "8974ff4553845ebedcebf97fed9affaef6c2d8f2927a619f9ba235c048b486e2",
                         "expected_bytes": 849732}
MAX_TERRAIN_DETAIL_BYTES = 192 * 1024
TERRAIN_DETAIL_PATH = Path("game/assets/terrain_detail.png")
DATA_ROOT_FILES = {
    "planet_atlas.bin.gz", "environment_profiles.json", "natural_asset_bindings.json", "native_local_geography_receipt_v1.json",
    "vegetation_motion_bindings.json", "vegetation_lod_policy.json", "plant_ecology_profiles.json", "production_catalog.json", "site_vegetation_bounds.json",
}
GAME_DATA_FILES = {
    "animal_animation_bindings.json", "animal_lifecycle_profiles.json", "animal_motion_library.json", "animal_close_bindings.json",
    "animal_species.json", "juvenile_growth_scales.json", "juvenile_model_bindings.json",
    "juvenile_motion_library.json", "asset_connections.json", "city_housing_expansion.json", "city_specialized_storage.json", "city_material_stockpiles.json", "city_surface_worksites.json", "city_masonry_workshops.json", "city_portable_shelters.json", "city_recipe_variants.json", "city_outdoor_lighting.json", "city_solar_streetlight.json", "city_oil_fixture_extras.json", "building_definitions.json", "building_asset_manifest.json", "authored_building_overlays.json", "campus_visual_manifest.json", "early_workplaces.json", "river_workplace.json",
}
SOURCE_EXT = {".gd", ".gdshader", ".tscn", ".tres"}
NATURAL_ROOTS = {"flora", "resources", "terrain", "crops"}

def read_json(path):
    return json.loads(path.read_text(encoding="utf-8"))

def sha256(path):
    h = hashlib.sha256()
    with path.open("rb") as f:
        for block in iter(lambda: f.read(1 << 20), b""):
            h.update(block)
    return h.hexdigest()

def git_blob_sha1(path):
    """Hash exactly the committed regular Git blob, no local git object writes."""
    h=hashlib.sha1()
    h.update(f"blob {path.stat().st_size}\0".encode("ascii"))
    with path.open("rb") as f:
        for block in iter(lambda:f.read(1<<20),b""):
            h.update(block)
    return h.hexdigest()

def verify_git_snapshot(repo_root, commit, files):
    """Verify worktree paths against the immutable commit's tree metadata."""
    if not files:
        raise ValueError("No Git paths to verify")
    if len(files)>4096:
        raise ValueError("Too many source files for bounded commit validation")
    head=subprocess.check_output(["git","-C",str(repo_root),"rev-parse","HEAD"],text=True,timeout=60).strip()
    if head!=commit:
        raise ValueError("Git HEAD does not match requested exact source commit")
    metadata=subprocess.check_output(["git","-C",str(repo_root),"ls-tree","-r","--full-tree","-z",commit,"--",*sorted(files)],timeout=60)
    expected={}
    for record in metadata.split(b"\0"):
        if not record:continue
        info,raw_path=record.split(b"\t",1)
        mode,kind,oid=info.decode("ascii").split(" ")
        path=raw_path.decode("utf-8")
        if path in expected or kind!="blob" or mode not in ("100644","100755") or not re.fullmatch(r"[a-f0-9]{40}",oid):
            raise ValueError("Not an ordinary committed source blob: "+path)
        expected[path]=oid
    if set(expected)!=set(files):
        raise ValueError("Missing committed source paths: "+str(sorted(set(files)-set(expected))[:10]))
    for path in sorted(files):
        origin=files[path]
        if origin.is_symlink() or not origin.is_file() or git_blob_sha1(origin)!=expected[path]:
            raise ValueError("Working source differs from exact Git commit: "+path)
    return expected

def safe_rel(path):
    # Avoid any expansion or sparse-checkout wildcard injection.
    p = Path(path)
    if p.is_absolute() or ".." in p.parts or "\\" in path or any(not re.fullmatch(r"[A-Za-z0-9._-]+", part) for part in p.parts):
        raise ValueError(f"Unsafe relative source path: {path}")
    return p

def manifest_assets(project, content_tier="legacy"):
    if content_tier == "v1":
        selected, missing = selected_assets(project)
        if missing:raise ValueError("V1 geometry is incomplete")
        # Search-only adults and biological juvenile dependencies remain
        # outside the native spawn roster. Their exact stage-only admission
        # may select verified far art; any unadmitted role still uses R1.
        bindings = read_json(project / "game/data/animal_animation_bindings.json")["animals"]
        domestic = {row["id"] for row in read_json(project / "game/data/animal_species.json")["records"]
                    if row["management"] == "managed" and row["id"].startswith("PAN-")}
        variants = read_json(project / "game/data/juvenile_model_bindings.json")["variants"]
        for model, row in variants.items():
            if row["adult_species_id"] in domestic:
                bindings[model] = row
                domestic.add(model)
        managed_roles={r["models"][0]["id"]:r["models"][0] for r in read_domestic_rows(project)}
        for item in selected:
            if item.get("domestic_search") is True:
                model=item["ids"][0]; binding=bindings.get(model,{}); role=managed_roles[model]
                if (model not in domestic or binding.get("repository_path")!=item["repo_path"] or binding.get("sha256")!=item["sha256"]
                        or binding.get("path")!="res://"+item["target"] or model+"_R1" not in binding.get("lods",[]) or binding.get("species_id")!=model
                        or binding.get("native_clips")!=role["native_clips"] or len(binding.get("bones",[]))!=role["bones"]
                        or (role.get("domestic_juvenile") is True and binding.get("adult_species_id")!=role.get("adult_species_id"))):
                    raise ValueError("Managed far art lacks canonical active owner: "+model)
        targets = {item["target"] for item in selected}
        for model in sorted(domestic):
            row = bindings[model]
            path = safe_rel(row["repository_path"])
            target = "animal_assets/" + path.name
            if (path.parts[:3] != ("assets", "runtime", "fauna") or len(path.parts) != 4
                    or path.suffix != ".glb" or row["path"] != "res://" + target
                    or row["species_id"] != model or model + "_R1" not in row["lods"]
                    or not re.fullmatch("[0-9a-f]{64}", row["sha256"])):
                raise ValueError("Invalid domestic binding " + model)
            if target not in targets:
                selected.append({"repo_path":str(path), "target":target, "sha256":row["sha256"],
                                 "expected_bytes":None, "domestic_search":model})
                targets.add(target)
        if WINNOWING_YARD_PACK["target"] in targets:
            raise ValueError("Unexpected duplicate original winnowing-yard visual pack")
        selected.append(WINNOWING_YARD_PACK.copy())
        if STARTER_MARKET_PACK["target"] in targets:
            raise ValueError("Unexpected duplicate original starter market visual pack")
        selected.append(STARTER_MARKET_PACK.copy())
        targets.add(STARTER_MARKET_PACK["target"])
        for pack in ADDITIONAL_ORIGINAL_OPERATIONAL_PACKS:
            if pack["target"] not in targets:
                selected.append(pack.copy())
                targets.add(pack["target"])
        return selected

    assets = {}
    def add(repo_path, target, expected=None, size=None):
        rp = safe_rel(repo_path)
        tp = safe_rel(target)
        if rp.parts[:2] != ("assets", "runtime") or rp.suffix != ".glb" or tp.name != rp.name:
            raise ValueError(f"Unapproved runtime pack {repo_path}")
        if len(rp.parts) not in (4, 5):
            raise ValueError(f"Unapproved pack depth: {repo_path}")
        if expected and not re.fullmatch(r"[0-9a-f]{64}", expected):
            raise ValueError(f"Malformed expected SHA for {repo_path}")
        previous = assets.get(str(tp))
        candidate = {"repo_path": str(rp), "target": str(tp), "sha256": expected, "expected_bytes": size}
        if previous and previous != candidate:
            raise ValueError(f"Runtime basename collision at {target}")
        assets[str(tp)] = candidate
    # Only natural bindings; no source masters or high-quality optional meshes.
    natural = read_json(project / "data/natural_asset_bindings.json")
    for row in natural:
        p = safe_rel(row["path"])
        if len(p.parts) != 4 or p.parts[2] not in NATURAL_ROOTS:
            raise ValueError(f"Invalid natural asset root {p}")
        add(str(p), f"natural_assets/{p.name}", row.get("sha256"))
    if "natural_assets/Gravemica_Cave_Exterior.glb" not in assets:
        raise ValueError("Explicit PRS-000117 cave binding required")
    adult = read_json(project / "game/data/animal_animation_bindings.json")
    juveniles = read_json(project / "game/data/juvenile_model_bindings.json")
    if adult.get("schema") != 1 or juveniles.get("schema") != 1:
        raise ValueError("Unsupported animal binding version")
    rows = list(adult["animals"].values()) + list(juveniles["variants"].values())
    for row in rows:
        p = safe_rel(row["repository_path"])
        if p.parts[:3] != ("assets", "runtime", "fauna") or (len(p.parts) == 5 and p.parts[3] != "juveniles"):
            raise ValueError(f"Invalid animal pack root {p}")
        if "hq" in p.stem.lower().split("_") or "master" in p.stem.lower().split("_"):
            raise ValueError(f"Unexpected optional source/HQ animal: {p}")
        target = f"animal_assets/{p.name}"
        if row["path"] != "res://" + target:
            raise ValueError("Animal runtime binding mismatch")
        add(str(p), target, row["sha256"])
    # Exactly nine independently loaded inspection-only fauna packs. They
    # are never referenced by the normal adult/juvenile registries.
    close = read_json(project / "game/data/animal_close_bindings.json")
    close_names = {"FAU-000029":"WildBoar","FAU-000030":"Deer","FAU-000031":"Rabbit","PAN-000026":"Cattle","PAN-000051":"Sheep","PAN-000052":"DomesticGoat","PAN-000023":"Horse","FAU-000001":"African_Elephant","FAU-000004":"Bengal_Tiger"}
    if close.get("schema")!=1 or set(close.get("animals",{}))!=set(close_names):
        raise ValueError("Unexpected inspection-only fauna registry")
    for id,name in close_names.items():
        row=close["animals"][id]
        fname=name+"_close.glb"
        rp="assets/runtime/fauna/close/"+fname
        tp="animal_assets/close/"+fname
        if row.get("repository_path")!=rp or row.get("path")!="res://"+tp or row.get("mesh")!=id+"_R0C" or type(row.get("triangles")) is not int or not 0<row["triangles"]<=8500 or not re.fullmatch(r"[a-f0-9]{64}",row.get("sha256","")) or type(row.get("size")) is not int or not 0<row["size"]<=3*1024**2:
            raise ValueError("Invalid inspection-only fauna binding: "+id)
        add(rp,tp,row["sha256"],row["size"])
    building = read_json(project / "game/data/building_asset_manifest.json")
    if building.get("schema") != 1:
        raise ValueError("Unsupported building manifest version")
    expected_packs = {d["asset_path"] for d in read_json(project / "game/data/building_definitions.json")["records"]}
    if {r["repository_path"] for r in building["packs"]} != expected_packs:
        raise ValueError("Building pack/definition mapping mismatch")
    # Dedicated visual-only campus packs do not alter construction catalog hashes.
    campus=read_json(project / "game/data/campus_visual_manifest.json")
    campus_ids={"BLD-%06d"%(910001+i) for i in range(15)}
    campus_meshes={id+'_'+role for id in campus_ids for role in ['R0','R1','R2','frame','damaged']}
    if campus.get("schema")!=1 or campus.get("kind")!="dedicated_campus_visual_packs" or campus.get("model_count")!=15 or campus.get("required_mesh_count")!=75 or not isinstance(campus.get("packs"),list):
        raise ValueError("Unsupported campus visual manifest")
    covered_ids=set();covered_meshes=set();campus_files=set()
    for row in campus["packs"]:
        ids=set(row["model_ids"]);meshes=set(row["mesh_names"])
        if not ids or len(ids)!=len(row["model_ids"]) or len(meshes)!=len(row["mesh_names"]) or ids&covered_ids or meshes&covered_meshes or not ids<=campus_ids or meshes!={id+'_'+role for id in ids for role in ['R0','R1','R2','frame','damaged']}:
            raise ValueError("Campus visual membership mismatch")
        if row["file"] in campus_files or row["repository_path"] in expected_packs:
            raise ValueError("Campus visual pack collision")
        campus_files.add(row["file"]);covered_ids.update(ids);covered_meshes.update(meshes)
    if covered_ids!=campus_ids or covered_meshes!=campus_meshes:raise ValueError("Incomplete campus visual catalog")
    early=load_early_workplaces(project)
    river=load_river_workplace(project)
    extensions=early["visual_manifest"]["packs"]+river["visual_manifest"]["packs"]
    civic = read_json(project / "game/data/civic_buildings.json")["pack"]
    if (civic["repository_path"] != "assets/runtime/buildings/priority/Priority_Civic_003.glb"
            or civic["sha256"] != "ecaf00c7929c5decb6a8bd7525b619bdb8d44a3be0a38d3ae53f33239a2e323b"):
        raise ValueError("Unrecognized civic building pack")
    extensions.append(civic)
    for row in extensions:
        if row["file"] in campus_files or row["repository_path"] in expected_packs:
            raise ValueError("Early workplace pack collision")
    for row in building["packs"]+campus["packs"]+extensions:
        p = safe_rel(row["repository_path"])
        if p.parts[:3] != ("assets", "runtime", "buildings") or (len(p.parts) == 5 and p.parts[3] != "priority"):
            raise ValueError(f"Invalid building pack root {p}")
        target = f"game/building_assets/{p.name}"
        if row["path"] != "res://" + target:
            raise ValueError("Building runtime binding mismatch")
        add(str(p), target, row["sha256"], row["bytes"])
    add(WINNOWING_YARD_PACK["repo_path"], WINNOWING_YARD_PACK["target"],
        WINNOWING_YARD_PACK["sha256"], WINNOWING_YARD_PACK["expected_bytes"])
    add(STARTER_MARKET_PACK["repo_path"], STARTER_MARKET_PACK["target"],
        STARTER_MARKET_PACK["sha256"], STARTER_MARKET_PACK["expected_bytes"])
    for pack in ADDITIONAL_ORIGINAL_OPERATIONAL_PACKS + [V2_TIMBER_TANK_PACK]:
        add(pack["repo_path"], pack["target"], pack["sha256"], pack["expected_bytes"])
    add(V2_CENSUS_PACK["repo_path"], V2_CENSUS_PACK["target"], V2_CENSUS_PACK["sha256"], V2_CENSUS_PACK["expected_bytes"])
    add(V2_GRAIN_ELEVATOR_PACK["repo_path"], V2_GRAIN_ELEVATOR_PACK["target"], V2_GRAIN_ELEVATOR_PACK["sha256"], V2_GRAIN_ELEVATOR_PACK["expected_bytes"])
    # Independent worlds use just the six adult human R1 rigs. The
    # integrated stage can reuse the identical hash-checked files.
    registry = read_json(project / "game/data/citizen_visual_registry.json")
    adults = set()
    for actor in registry["archetypes"]:
        if actor["species_id"] != "SPC-000001" or actor["stage"] != "adult":
            continue
        lod = actor["lods"]["R1"]
        name = actor["id"] + ".glb"
        target = "citizen_assets/SPC-000001/" + name
        if (not re.fullmatch(r"CIT-SPC-000001-adult-(?:male|female)-[0-9]{2}\.glb", name)
                or lod["repo_path"] != "assets/runtime/citizens/SPC-000001/" + name
                or lod["path"] != "res://" + target or not lod["sha256"]
                or not 0 < lod["bytes"] <= 2 * 1024**2 or name in adults):
            raise ValueError("Invalid adult settler binding")
        adults.add(name)
        add(lod["repo_path"], target, lod["sha256"], lod["bytes"])
    if len(adults) != 6:
        raise ValueError("Review changed adult population asset budget")
    # Keep old sources untouched. New V1 housing preview recipes and V1 citizen
    # registry may also be used by the desktop/legacy developer stage; distinct
    # targets avoid replacing canonical recovery meshes there.
    extras = approved_legacy_additions(project)
    for row in extras:
        previous = assets.get(row["target"])
        if previous and previous != row:
            raise ValueError("Conflicting V1 visual pack in legacy stage: "+row["target"])
        assets[row["target"]] = row
    if len(assets) > MAX_ASSET_PACKS + len(extras):
        raise ValueError("Asset pack budget exceeded; deliberate release review required")
    return sorted(assets.values(), key=lambda x: x["target"])

def manifest_icons(project):
    path = project / "game/data/resource_icon_bindings.json"
    if not path.is_file():
        return []
    data = read_json(path)
    if data.get("schema") != 1 or len(data.get("packs", {})) > MAX_ICON_PACKS:
        raise ValueError("Invalid/budget-exceeded resource icon manifest")
    out=[]
    for name,row in sorted(data["packs"].items()):
        p=safe_rel(row["repository_path"])
        if p.parts[:2]!=("assets","icons") or p.name!=name or len(p.parts)<3 or len(p.parts)>6 or not name.endswith(".png") or not re.fullmatch(r"[0-9a-f]{64}",row["sha256"]):
            raise ValueError(f"Unapproved icon atlas: {name}")
        out.append({"repo_path":str(p),"target":"game/resource_icons/"+name,"sha256":row["sha256"],"expected_bytes":None})
    return out

def prepare_exterior_import(dst):
    # Godot imports WebP as lossless by default, expanding our thumbnail
    # sheets fourfold. Only the isolated Android stage receives these hints.
    sidecar = dst.with_suffix(".webp.import")
    sidecar.write_text(
        '[remap]\nimporter="texture"\ntype="CompressedTexture2D"\n\n'
        '[params]\ncompress/mode=1\ncompress/lossy_quality=0.9\nmipmaps/generate=false\n',
        encoding="utf-8",
    )

# Exact original model thumbnails, deliberately absent from the compact V1.
DEVELOPER_CARD_ART = {
    "game/ui/developer_card_BLD-006851.webp": ("4021121e520a10f0d1265aa39d867ae88cc2c0046ab6f2f0eef68bdf56e65418", 10474),
    "game/ui/developer_card_WTR-000023.webp": ("01f7644e154b90314d3be4510d2cbcba8d604c92a9d9d6e2f8cc4486d2262e47", 9226),
    "game/ui/developer_card_INF-000097.webp": ("e7fd38b446b0731c535a2fe2ada2a44de913f79975e2742d29bce00acf0d4cd3", 11126),
    "game/ui/developer_card_PBL-000159.webp": ("dd6a28b888a758dcdaf4fd44458bebdbfbcac0c54d18390c07804365ee4f3743", 9088),
    "game/ui/developer_card_WTR-000027.webp": ("4131917bb82c96a063eead1bdc776898d69cfe9a9642750e03140af92d5f4da5", 11836),
}

def developer_card_paths(project, content_tier="legacy"):
    if content_tier == "v1":
        return []
    if content_tier != "legacy":
        raise ValueError("Unknown content tier for authored developer cards")
    result = []
    for raw, (expected_sha, expected_bytes) in DEVELOPER_CARD_ART.items():
        rel = Path(raw)
        image = project / rel
        if image.is_symlink() or not image.is_file() or image.stat().st_size != expected_bytes or sha256(image) != expected_sha:
            raise ValueError(f"Missing/mismatched authored developer card: {raw}")
        result.append(rel)
    return result

ORIGINAL_AUDIO = {
    "game/audio/originfall_theme.ogg": ("38d07845378532fd466d632359974ce42a61798beda441e42357f5ec55221f8c", 311518),
    "game/audio/hearth_and_horizon.ogg": ("fd02026126cdce9b071c8e878b9c0e8e995ed0e99313cd22d3c20b12f66a1a3e", 453189),
    "game/audio/riverwork.ogg": ("1cda58b0f547344e49fbbb9fa2364ddce3194c05e3dabaa0bd490bfe16a9dac4", 518813),
    "game/audio/fields_at_dusk.ogg": ("8e6b8d587efdf270f6696d21d0e2f991927831b24597fd1af8a3f1dd1d8d21f9", 361352),
    "game/audio/distant_skylines.ogg": ("e4992c7a268cc5a8ef2192031901f32ca48681139be947577f5196efb66ea701", 351992),
    "game/audio/ambient_birds.ogg": ("a63ac9820798984a7c2370ec549963a967c4cdd9c5ea907a2c6a9b2f801b614b", 9185),
    "game/audio/ambient_crowd.ogg": ("c7c5a56e99a1031764bd93a1ad6915f037533660315b3cb2d8cab5df2ab469c4", 38628),
    "game/audio/ambient_rain.ogg": ("6ec29439fce9ee21b0ffb37840adf0f7c49a0df924b3b706109120e3d6375e49", 77048),
    "game/audio/ambient_wind.ogg": ("1531cc89a3ec7d99e99ea84e0c77ca70d88a45fd8062f202a0c9d4a5cafb007d", 51096),
    "game/audio/ambient_work.ogg": ("99f9ef66e959f858b7271671e9e2839818c3f12335b39c7cb05e88060b2785ad", 11783),
    "game/audio/ambient_water.ogg": ("50eb06800375221a606c5226d9eff380aef1b80001f380e0f41334dd0bb037f1", 110188),
}

def original_audio_paths(project):
    # Exact original score and synthetic ambient source files only.
    if not (project / "game/scripts/city_audio_director.gd").is_file():
        return []
    result = []
    for raw,(digest,size) in ORIGINAL_AUDIO.items():
        rel=Path(raw)
        path=project / rel
        if path.is_symlink() or not path.is_file() or path.stat().st_size != size or sha256(path)!=digest:
            raise ValueError(f"Missing/mismatched original audio source: {raw}")
        result.append(rel)
    if sum((project / rel).stat().st_size for rel in result)>3*1024**2:
        raise ValueError("Original audio exceeds the 3 MiB Android budget")
    return result

def source_paths(project, content_tier="legacy"):
    paths = [Path("project.godot"), Path("export_presets.cfg")]
    paths.extend(original_audio_paths(project))
    # V1 card atlases are individually hash-verified and capped to 1024.
    for rel in (CORE_PATH,VARIANTS_PATH,CARDS_PATH,CITIZENS_PATH,FAUNA4_PATH,FAUNA5_PATH,FAUNA6_PATH,FAUNA7_PATH,*OVERLAY_PATHS):
        if (project/rel).is_file():paths.append(rel)
    paths.extend(approved_card_pages(project))
    # The optional authored loading artwork is the only extra splash bitmap.
    # It must stay small and may be omitted by historical source stages.
    loading_art=Path("game/ui/loading_city.webp")
    if (project/loading_art).is_file():
        if (project/loading_art).is_symlink() or (project/loading_art).stat().st_size>512*1024:
            raise ValueError("Loading artwork exceeds its 512 KiB budget")
        paths.append(loading_art)
    # BootSplash explicitly accepts PNG, so deliver the cheap 640x360
    # downsample of the same original loading artwork. No live scene render
    # or additional minimum display time is needed before engine entry.
    boot_art=Path("game/ui/loading_city_boot.png")
    if (project/boot_art).is_file():
        candidate=project/boot_art
        if candidate.is_symlink() or candidate.stat().st_size>512*1024:
            raise ValueError("Boot artwork exceeds its 512 KiB budget")
        with candidate.open("rb") as f:header=f.read(29)
        if len(header)!=29 or header[:8]!=b"\x89PNG\r\n\x1a\n" or header[12:16]!=b"IHDR" or struct.unpack(">II",header[16:24])!=(640,360) or header[24:26]!=bytes((8,2)):
            raise ValueError("Boot artwork must be exactly 640x360 RGB8 PNG")
        paths.append(boot_art)
    if content_tier == "v1" and (not (project/CORE_PATH).is_file() or not (project/CARDS_PATH).is_file()):
        raise ValueError("V1 export requires checked core roster and build cards")
    if content_tier != "v1" and (project / "game/ui/colony_art.gd").is_file():
        paths.append(Path("game/ui/buildings.webp"))
        paths.extend(developer_card_paths(project, content_tier))
    if (project / "game/data/exterior_previews.json").is_file():
        paths.append(Path("game/data/exterior_previews.json"))
        pages = [Path(f"game/ui/exteriors_{i:02}.webp") for i in range(32)]
        if sum((project / page).stat().st_size for page in pages) > 6 * 1024**2:
            raise ValueError("Building preview sheets exceed the 6 MiB budget")
        paths.extend(pages)
    for folder in [project, project / "game/scripts", project / "game/ui"]:
        if not folder.is_dir():continue
        for p in sorted(folder.iterdir()):
            if not p.is_file() or p.suffix not in SOURCE_EXT or p.name.startswith(("test_", "verify_", "benchmark_")):
                continue
            paths.append(p.relative_to(project))
    # A single bounded original terrain material texture, not wildcard
    # inclusion of unrelated art or development images.
    if (project / "game/scripts/terrain_presentation.gd").is_file():
        detail = project / TERRAIN_DETAIL_PATH
        if not detail.is_file() or detail.is_symlink() or detail.stat().st_size > MAX_TERRAIN_DETAIL_BYTES:
            raise ValueError("Missing or over-budget terrain detail texture")
        with detail.open("rb") as f:
            header = f.read(29)
        if len(header) != 29 or header[:8] != b"\x89PNG\r\n\x1a\n" or header[12:16] != b"IHDR" or struct.unpack(">II",header[16:24]) != (256,256) or header[24:26] != bytes((8,2)):
            raise ValueError("Terrain texture must be exactly 256x256 RGB8 PNG")
        paths.append(TERRAIN_DETAIL_PATH)
    for name in sorted(DATA_ROOT_FILES):
        paths.append(Path("data") / name)
    for name in sorted(GAME_DATA_FILES):
        paths.append(Path("game/data") / name)
    # Additive production save compatibility and resource icon registries are
    # explicit known files on newer main. A literal script reference also makes
    # either mandatory even on a checkout where the file is missing.
    for rel in (Path("data/production_compatibility.json"), Path("game/data/resource_icon_bindings.json")):
        if (project/rel).is_file():paths.append(rel)
    profile_dir = project / "game/data/asset_profiles"
    index = read_json(profile_dir / "index.json")
    if index.get("schema") != 1:
        raise ValueError("Unknown asset profile index version")
    paths.append(Path("game/data/asset_profiles/index.json"))
    paths.append(Path("game/data/asset_profiles/search_index.json"))
    for shard in sorted(index["counts"]):
        if not re.fullmatch(r"[A-Z0-9_]+", shard):
            raise ValueError("Unsafe asset profile shard key")
        paths.append(Path("game/data/asset_profiles") / (shard + ".json"))
    # Explicit run-time code dependencies must exist in staged source set. No silent
    # inclusion of arbitrary files outside this allowlisted path set.
    return sorted(set(paths))

def validate_refs(source, paths, assets, overrides=None):
    allowed = {str(p).replace("\\", "/") for p in paths}
    allowed.update(x["target"] for x in assets)
    for rel in paths:
        if rel.suffix not in SOURCE_EXT and rel.name != "project.godot":
            continue
        text = ((overrides or {}).get(str(rel),source / rel)).read_text(encoding="utf-8")
        # Check static res:// filename literals; dynamically constructed dirs are
        # resolved by manifests above. Runtime file references cannot reach QA dirs.
        for match in re.findall(r'res://([A-Za-z0-9._/-]+\.(?:gdshader|gd|tscn|tres|json|gz|glb|png|jpg|webp|svg|ogg))(?=["\'])', text):
            if match not in allowed:
                raise ValueError(f"Missing staged static reference {match} in {rel}")

def verify_glb(path):
    with path.open("rb") as f:
        header = f.read(12)
    if len(header) != 12 or header[:4] != b"glTF" or struct.unpack("<II", header[4:])[0] != 2:
        raise ValueError(f"Not glTF v2: {path.name}")
    if struct.unpack("<II", header[4:])[1] != path.stat().st_size:
        raise ValueError(f"GLB length mismatch: {path.name}")

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--repo-root", type=Path, default=Path(__file__).resolve().parents[2])
    ap.add_argument("--source-project", type=Path)
    ap.add_argument("--source-commit", help="Exact git source commit; mandatory for reproducible CI")
    ap.add_argument("--output", type=Path)
    ap.add_argument("--manifest-only", action="store_true", help="Print exact git sparse-checkout patterns")
    ap.add_argument("--content-tier", choices=("legacy","v1"), default="legacy",
                    help="V1 isolated roster export applies verified geometry and image derivatives; legacy keeps exact original runtime packs")
    ap.add_argument("--geometry-root",type=Path,help="Separate generated V1 geometry output root; all files must match committed overlay hashes exactly")
    ap.add_argument("--from-staged", action="store_true", help="Use local verified already-staged packs, not repo sources")
    ap.add_argument("--extra-natural-dir", type=Path, help="Local missing natural pack cache, only known bound filenames")
    ap.add_argument("--optional-pack-root", type=Path, help="Explicit local JSON-only reference pack directory")
    ap.add_argument("--optional-pack-lock", type=Path, help="Exact opt-in lock for reference packs; omitted means disabled")
    args = ap.parse_args()
    if bool(args.optional_pack_root) != bool(args.optional_pack_lock):
        ap.error("Both optional-pack-root and optional-pack-lock are required for explicit opt-in")
    if args.optional_pack_lock and (not args.source_commit or args.manifest_only or args.from_staged):
        ap.error("Optional packs require ordinary staging from an exact source commit; no prior-stage injection")
    if args.source_commit and not re.fullmatch(r"[a-f0-9]{40}",args.source_commit):
        ap.error("--source-commit requires a full Git SHA")
    root = args.repo_root.resolve()
    project = (args.source_project or root / "world_generation").resolve()
    if args.geometry_root and args.content_tier!="v1":
        raise ValueError("Generated geometry root is only valid for the isolated V1 stage")
    geometry_root=args.geometry_root.resolve() if args.geometry_root else root
    assets = manifest_assets(project, args.content_tier)
    icons = manifest_icons(project)
    if args.manifest_only:
        # Initial workflow sparse checkout already includes exact runtime source/data dirs.
        for pattern in sorted({"/world_generation/tools/optional_content_packs.py"} | ({"/world_generation/"+rel for rel in ORIGINAL_AUDIO} if (project/"game/scripts/city_audio_director.gd").is_file() else set()) | {"/" + x["repo_path"] for x in assets+icons} | ({"/"+x["geometry_repo_path"] for x in assets if x.get("geometry_repo_path")} if not args.geometry_root else set()) | ({"/"+p for p in geometry_evidence_paths(project)} if args.content_tier=="v1" else set())):
            print(pattern)
        return
    if not args.output:
        ap.error("--output required for staging")
    from optional_content_packs import compile_packs, OUTPUT_INDEX, DISABLED
    dest = args.output.resolve()
    if dest.exists():
        raise FileExistsError("Export stage directory must be new; will not overwrite")
    if dest.is_relative_to(project):
        raise ValueError("Use isolated export staging directory, outside source project")
    if args.content_tier == "v1" and args.from_staged:
        raise ValueError("V1 derivatives require canonical source inputs, not a prior stage")
    paths = source_paths(project,args.content_tier)
    # Local fixture may use build config from this tool's own isolated source;
    # actual CI has the same committed files in the checked source project.
    config_root=Path(__file__).resolve().parents[1]
    overrides={}
    for rel in [Path("export_presets.cfg"), Path("game/scripts/preview_runtime_probe.gd"), Path("game/ui/preview_icon.svg"),Path("game/ui/preview_icon_foreground.svg"),Path("game/ui/preview_icon_background.svg")]:
        if not (project/rel).is_file():overrides[str(rel)]=config_root/rel
        if rel not in paths:paths.append(rel)
    # Source runtime logic may add new bounded data files in subsequent milestones.
    # Discover only literal JSON/GZIP reads inside allowlisted runtime dirs.
    for rel in list(paths):
        origin=overrides.get(str(rel),project/rel)
        if rel.suffix not in SOURCE_EXT or not origin.is_file():continue
        text=origin.read_text(encoding="utf-8")
        for match in re.findall(r'res://([A-Za-z0-9._/-]+\.(?:json|gz))(?=["\'])', text):
            path=safe_rel(match)
            if path.parts[0]=="data" and len(path.parts)==2 or path.parts[:2]==("game","data") and len(path.parts)<=4:
                if path not in paths:paths.append(path)
    paths=sorted(set(paths))
    for rel in paths:
        if not overrides.get(str(rel),project / rel).is_file():
            raise FileNotFoundError(f"Missing required runtime source {rel}")
    validate_refs(project, paths, assets+icons, overrides)
    data_size = sum((project / p).stat().st_size for p in paths if ".json" == p.suffix or p.suffix == ".gz")
    optional_index = project / OUTPUT_INDEX
    if optional_index.stat().st_size > 256 or read_json(optional_index) != DISABLED:
        raise ValueError("Source optional content index must be the disabled canonical sentinel")
    optional_raw, optional_receipt = (None,None)
    if args.optional_pack_lock:
        optional_raw, optional_receipt = compile_packs(project, args.optional_pack_root, args.optional_pack_lock,
                                                       args.source_commit, args.content_tier)
        data_size += len(optional_raw) - optional_index.stat().st_size
    if data_size > MAX_DATA_BYTES:
        raise ValueError("Runtime data budget exceeded")
    src_total = 0
    geometry_total = 0
    icon_total=0
    for item in assets+icons:
        if args.from_staged:
            src = project / item["target"]
            if not src.is_file() and args.extra_natural_dir and item["target"].startswith("natural_assets/"):
                src = args.extra_natural_dir / src.name
        else:
            src = (root / item["repo_path"]).resolve()
            if not src.is_relative_to(root):
                raise ValueError("Canonical source escapes repository")
        if not src.is_file():
            raise FileNotFoundError(f"Missing checked source {item['repo_path']}")
        if item in icons:
            with src.open("rb") as f:
                if f.read(8)!=b"\x89PNG\r\n\x1a\n": raise ValueError(f"Invalid PNG atlas {src.name}")
        else:verify_glb(src)
        digest = sha256(src)
        if item["sha256"] and digest != item["sha256"]:
            raise ValueError(f"Checked asset SHA mismatch: {item['repo_path']}")
        if item["expected_bytes"] and src.stat().st_size != item["expected_bytes"]:
            raise ValueError(f"Checked asset size mismatch: {item['repo_path']}")
        item["actual_sha256"] = digest
        item["actual_bytes"] = src.stat().st_size
        item["_src"] = src
        if item.get("geometry_repo_path"):
            geometry = geometry_root / item["geometry_repo_path"]
            if not geometry.resolve().is_relative_to(geometry_root) or geometry.is_symlink() or not geometry.is_file():
                raise ValueError("Missing or unsafe checked geometry derivative: "+str(geometry))
            verify_glb(geometry)
            if geometry.stat().st_size != item["geometry_bytes"] or sha256(geometry) != item["geometry_sha256"]:
                raise ValueError("Checked geometry derivative SHA/size mismatch: "+str(geometry))
            item["_geometry"] = geometry
        if item in icons:icon_total += src.stat().st_size
        else:
            src_total += src.stat().st_size
            geometry_total += item.get("geometry_bytes",src.stat().st_size)
    if icon_total>MAX_ICON_BYTES:raise ValueError("Icon source budget exceeded")
    # Expanded legacy developer/host staging is not the compact Android
    # core. Preserve the original base cap, and permit only the exact
    # separately pinned newly operational original packs within a small
    # bounded allowance. Compact V1 always counts every byte against 360 MiB.
    legacy_operational_extra = 0
    if args.content_tier == "legacy":
        pinned = {row["target"]:row for row in ADDITIONAL_ORIGINAL_OPERATIONAL_PACKS + [V2_CENSUS_PACK,V2_TIMBER_TANK_PACK,V2_GRAIN_ELEVATOR_PACK]}
        for row in assets:
            old = pinned.get(row["target"])
            if old is None:
                continue
            if (row["repo_path"] != old["repo_path"] or row["actual_sha256"] != old["sha256"]
                    or row["actual_bytes"] != old["expected_bytes"] or row.get("geometry_repo_path")):
                raise ValueError("Unexpected original operational supplement provenance")
            legacy_operational_extra += row["actual_bytes"]
        if legacy_operational_extra > MAX_LEGACY_OPERATIONAL_EXTRA_BYTES:
            raise ValueError("Expanded developer operational supplement exceeds exact 8 MiB cap")
    if src_total-legacy_operational_extra > MAX_SOURCE_BYTES or geometry_total-legacy_operational_extra > MAX_SOURCE_BYTES:
        raise ValueError(f"Asset source/geometry size exceeds deliberate preview cap: {src_total}/{geometry_total}")
    verified_blobs={}
    if args.source_commit and not args.from_staged:
        if overrides:
            raise ValueError("Exact repository build cannot substitute uncommitted export harness files")
        files={str((project/rel).relative_to(root)):project/rel for rel in paths}
        files.update({item["repo_path"]:Path(item["_src"]) for item in assets+icons})
        files["world_generation/tools/optional_content_packs.py"]=root/"world_generation/tools/optional_content_packs.py"
        if not args.geometry_root:
            files.update({item["geometry_repo_path"]:Path(item["_geometry"]) for item in assets if "_geometry" in item})
        elif args.content_tier=="v1":
            # Exact Git source inputs for generated geometry: the approved
            # committed plan/evidence and driver files are checked even though
            # none are copied into runtime/export.
            plan=project/GEOMETRY_PLAN_PATH
            if not plan.is_file():raise ValueError("Generated V1 geometry requires checked build plan")
            files[str(plan.relative_to(root))]=plan
            files.update({p:root/p for p in geometry_evidence_paths(project)})
            for p in ("world_generation/tools/generate_v1_geometry.py",
                      "world_generation/tools/v1_glb_geometry.py",
                      "world_generation/tools/v1_canopy_geometry.py",
                      "world_generation/tools/v1_domestic_geometry.py",
                      "world_generation/tools/optimize_v1_lods_blender.py",
                      "world_generation/tools/normalize_v1_building_pivots.py",
                      "assets/authoring/citizens/v1_lowpoly/build.py"):
                files[p]=root/p
        verified_blobs=verify_git_snapshot(root,args.source_commit,files)
    report = {"schema": 1, "content_tier":args.content_tier, "source_commit":args.source_commit, "source_git_verification":"verified_exact_commit" if verified_blobs else "external_verification_required" if args.source_commit else "local_uncommitted_stage", "verified_git_blob_count":len(verified_blobs), "asset_packs": [], "icon_atlases": [], "runtime_sources": [], "raw_glb_bytes": src_total, "runtime_data_bytes": data_size,"icon_bytes":icon_total}
    report["legacy_operational_extra_bytes"]=legacy_operational_extra
    report["runtime_audio_bytes"]=sum((project/rel).stat().st_size for rel in original_audio_paths(project))
    if args.content_tier == "v1":
        report["source_raw_glb_bytes"]=src_total
        report["geometry_raw_glb_bytes"]=geometry_total
        report["raw_glb_bytes"]=0
        report["texture_derivative_receipts"]=[]
        report["staged_runtime_derivatives"]=True
        report["geometry_provenance"]="generated_hash_verified_against_overlay" if args.geometry_root else "committed_derivative_blob"
    dest.mkdir(parents=True)
    for rel in paths:
        dst = dest / rel
        dst.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(overrides.get(str(rel),project / rel), dst)
        row={"path": str(rel), "sha256": sha256(dst), "bytes": dst.stat().st_size}
        if verified_blobs:
            oid=verified_blobs[str((project/rel).relative_to(root))]
            if git_blob_sha1(dst)!=oid:raise ValueError("Staged runtime source changed: "+str(rel))
            row["verified_git_blob_sha1"]=oid
        if re.fullmatch(r"game/ui/(?:exteriors|v1_build_cards)_[0-9]{2}\.webp", rel.as_posix()):
            prepare_exterior_import(dst)
        report["runtime_sources"].append(row)
    if optional_receipt is not None:
        report["optional_content"] = optional_receipt
        row = next(row for row in report["runtime_sources"] if row["path"] == OUTPUT_INDEX.as_posix())
        # Preserve exact Git provenance of the disabled source separately;
        # external opt-in bytes are never represented as tracked source.
        row["canonical_sha256"] = row["sha256"]
        row["canonical_git_blob_sha1"] = row.pop("verified_git_blob_sha1")
        (dest / OUTPUT_INDEX).write_bytes(optional_raw)
        row.update({"sha256":sha256(dest/OUTPUT_INDEX),"bytes":len(optional_raw),"generated_external_reference_index":True})
        if row["sha256"] != optional_receipt["index_sha256"]:
            raise ValueError("Optional content index copy integrity failed")
    for item in assets+icons:
        dst = dest / item["target"]
        dst.parent.mkdir(parents=True, exist_ok=True)
        canonical = item.pop("_src")
        geometry = item.pop("_geometry",canonical)
        if args.content_tier == "v1" and item not in icons:
            # Canonical source identity is separate from derivative-stage identity.
            # Derivative only replaces embedded image ranges, verifying every
            # other bufferView byte and glTF non-image record against geometry.
            from prepare_v1_glb_textures import transform_file
            receipt=transform_file(geometry,dst,item["repo_path"])
            if receipt["source_sha256"]!=item.get("geometry_sha256",item["actual_sha256"]):
                raise ValueError("Texture derivative input digest mismatch")
            item["canonical_sha256"]=item["actual_sha256"]
            item["canonical_bytes"]=item["actual_bytes"]
            item["texture_input_sha256"]=receipt["source_sha256"]
            item["actual_sha256"]=receipt["derivative_sha256"]
            item["actual_bytes"]=dst.stat().st_size
            report["raw_glb_bytes"]+=item["actual_bytes"]
            report["texture_derivative_receipts"].append({"target":item["target"],"repo_path":item["repo_path"],**receipt})
        else:
            shutil.copy2(canonical,dst)
        if sha256(dst) != item["actual_sha256"]:
            raise ValueError(f"Asset copy failed integrity check: {dst}")
        if verified_blobs:
            oid=verified_blobs[item["repo_path"]]
            if args.content_tier=="v1" and item not in icons:
                if git_blob_sha1(canonical)!=oid:
                    raise ValueError("Canonical V1 source changed: "+item["repo_path"])
                if item.get("geometry_repo_path"):
                    if args.geometry_root:
                        if geometry.stat().st_size!=item["geometry_bytes"] or sha256(geometry)!=item["geometry_sha256"]:
                            raise ValueError("Generated geometry changed after overlay verification")
                        item["generated_geometry_matches_committed_sha256"]=True
                    else:
                        gid=verified_blobs[item["geometry_repo_path"]]
                        if git_blob_sha1(geometry)!=gid:
                            raise ValueError("V1 geometry source changed: "+item["geometry_repo_path"])
                        item["verified_geometry_git_blob_sha1"]=gid
            elif git_blob_sha1(dst)!=oid:
                raise ValueError("Staged runtime pack changed: "+item["repo_path"])
            item["verified_git_blob_sha1"]=oid
        report["icon_atlases" if item in icons else "asset_packs"].append(item)
    if args.content_tier=="v1":
        from prepare_v1_icon_atlases import repack_oversize
        report["v1_icon_atlas_derivatives"]=repack_oversize(dest,report)
        if report["icon_bytes"]>MAX_ICON_BYTES or report["runtime_data_bytes"]>MAX_DATA_BYTES:
            raise ValueError("V1 icon derivative/data budget exceeded")
    # Add an observational probe in the export stage only. Actual preview main scene
    # runs unchanged; no auto gameplay, stock grants, remote connection or UI automation.
    config = dest / "project.godot"
    settings = config.read_text(encoding="utf-8")
    if re.search(r"^config/optional_content_sha256=",settings,re.MULTILINE):
        raise ValueError("Source project must not pre-enable an optional index")
    if optional_receipt and optional_receipt["enabled_count"]:
        settings=settings.replace("[application]\n",'[application]\nconfig/optional_content_sha256="'+optional_receipt["index_sha256"]+'"\n',1)
        if 'config/optional_content_sha256="'+optional_receipt["index_sha256"]+'"' not in settings:
            raise ValueError("Missing optional content export setting")
    if args.content_tier=="v1":
        if re.search(r"^config/v1_content_tier=",settings,re.MULTILINE):
            settings=re.sub(r"^config/v1_content_tier=.*$",'config/v1_content_tier="v1"',settings,flags=re.MULTILINE)
        else:
            settings=settings.replace("[application]\n",'[application]\nconfig/v1_content_tier="v1"\n',1)
    if not re.search(r"^config/icon=", settings, re.MULTILINE):
        settings=settings.replace("[application]\n", '[application]\nconfig/icon="res://game/ui/preview_icon.svg"\n', 1)
    if '[autoload]' in settings:
        if re.search(r"^PreviewRuntimeProbe=", settings, re.MULTILINE):
            raise ValueError("Runtime probe autoload already present")
        settings = settings.replace("[autoload]\n", '[autoload]\nPreviewRuntimeProbe="*res://game/scripts/preview_runtime_probe.gd"\n', 1)
    else:
        settings += '\n[autoload]\nPreviewRuntimeProbe="*res://game/scripts/preview_runtime_probe.gd"\n'
    # Android prebuilt Compatibility export requires ETC2 textures, not desktop-only S3TC.
    if not re.search(r"^textures/vram_compression/import_etc2_astc=",settings,re.MULTILINE):
        settings=settings.replace("[rendering]\n","[rendering]\ntextures/vram_compression/import_etc2_astc=true\n",1)
    else:
        settings=re.sub(r"^textures/vram_compression/import_etc2_astc=.*$","textures/vram_compression/import_etc2_astc=true",settings,flags=re.MULTILINE)
    if (dest/"game/ui/loading_city_boot.png").is_file():
        # Stage-specific static splash: the source project can still be
        # opened by historical sparse tooling without the optional bitmap.
        settings=re.sub(r"(?m)^boot_splash/(show_image|image|stretch_mode|minimum_display_time)=.*\n","",settings)
        settings=settings.replace("[application]\n",'[application]\nboot_splash/show_image=true\nboot_splash/image="res://game/ui/loading_city_boot.png"\nboot_splash/stretch_mode=4\nboot_splash/minimum_display_time=0\n',1)
    if not any('run/main_scene="'+path+'"' in settings for path in ["res://planet_preview.tscn","res://game/ui/world_menu_controller.tscn","res://game/ui/startup_bootstrap.tscn"]) or 'renderer/rendering_method.mobile="gl_compatibility"' not in settings:
        raise ValueError("Export scene or Compatibility renderer contract changed")
    config.write_text(settings, encoding="utf-8")
    report["export_project_sha256"] = sha256(config)
    report_path = dest.parent / (dest.name + ".manifest.json")
    report_path.write_text(json.dumps(report, indent=2, ensure_ascii=False), encoding="utf-8")
    print("ANDROID_STAGE_OK", len(assets), args.content_tier, "packs", report["raw_glb_bytes"], "raw staged GLB bytes", len(paths), "runtime files", data_size, "data bytes",len(icons),"icon atlases",icon_total,"icon bytes",len(verified_blobs),"verified Git blobs")

if __name__ == "__main__":
    main()
