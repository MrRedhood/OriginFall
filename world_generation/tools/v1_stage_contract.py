#!/usr/bin/env python3
"""Validate explicit V1 roster, derivative overlays and building card payloads.

No source assets are removed. The V1 isolated stage can omit non-core content;
legacy projects retain their exact original bindings and independently staged
recovery assets. Geometry overlays are trusted only after both canonical source
and committed derivative hashes are independently verified by the stage driver.
"""
from __future__ import annotations

import hashlib
import json
from pathlib import Path
import re
from v1_domestic_geometry import DOMESTIC_PATH, domestic_stage_rows

CORE_PATH = Path("game/data/v1_core_manifest.json")
VARIANTS_PATH = Path("game/data/v1_variant_definitions.json")
CARDS_PATH = Path("game/data/v1_build_card_index.json")
CITIZENS_PATH = Path("game/data/citizen_visual_registry_v1.json")
GEOMETRY_PLAN_PATH = Path("game/data/v1_geometry_plan.json")
OVERLAY_PATHS = (
    Path("game/data/v1_geometry_overlay.json"),
    Path("game/data/v1_citizen_geometry_overlay.json"),
    DOMESTIC_PATH,
)
FAUNA4_PATH = Path("game/data/v4_fauna_pack.json")
FAUNA4_IDS = {f"FAU-{n:06d}" for n in (37,38,39,41,42,43,44,45,46,47,48,50,52,53,55,56)}
FAUNA4_SOURCE = "assets/runtime/fauna/Wildlife_Terrestrial_037_001.glb"
FAUNA4_SHA256 = "282b2466534685beab9e98e811166c3c3205a817078bb535f9a434dda36013b5"
FAUNA4_BYTES = 3890764
FAUNA5_PATH = Path("game/data/v5_fauna_pack.json")
FAUNA5_IDS = {"PAN-000059","PAN-000060"}
FAUNA5_SOURCE = "assets/runtime/fauna/Priority_Ecology_Final.glb"
FAUNA5_SHA256 = "9839c3396e341366f23edf19e2c50b4e072cbc94a7929327210f77008207771d"
FAUNA5_BYTES = 2627120
FAUNA6_PATH = Path("game/data/v6_fauna_packs.json")
FAUNA6_PACKS = {
    "assets/runtime/fauna/Wildlife_Aquatic_037_001.glb": (
        "8cfe0f061002b531e7eb49a31f1a0131cf0f3a404aa019cdd6311a4fff37ea24", 2126664,
        {f"FAU-{n:06d}" for n in (81,82,83,84,85,86,88,89,90,91)},
    ),
    "assets/runtime/fauna/Wildlife_Aquatic_003.glb": (
        "b139e45ed9a0be826dc0d7b4c6328cc4398e4d94656fa0a0472ea6368b9f5b2d",913836,
        {f"FAU-{n:06d}" for n in (109,111,124,125)},
    ),
}
FAUNA6_IDS = set().union(*(spec[2] for spec in FAUNA6_PACKS.values()))
FAUNA7_PATH = Path("game/data/v7_fauna_packs.json")
FAUNA7_PACKS = {
    'assets/runtime/fauna/African_Leopard_mobile.glb': ('e90441c8fbe68401717de253be17f8ed8748f5683a878652904ff46b39e57a16', 1862160, {'FAU-000005'}),
    'assets/runtime/fauna/Baboon_mobile.glb': ('29997570a41fc297d2fd9ebf96de6e7afa65447a22af72aa95297d08dc2d0404', 1748512, {'FAU-000013'}),
    'assets/runtime/fauna/Chimpanzee_mobile.glb': ('730f9db2746065b389a24dd4efcf06fd99647040f7258a566b417642d67f7359', 1648952, {'FAU-000012'}),
    'assets/runtime/fauna/Gorilla_mobile.glb': ('0972cce94f704845b109d3eecbd0e35be637ded0eacd43d2f1c45dcd594116c8', 1636572, {'FAU-000011'}),
}
FAUNA7_IDS = set().union(*(spec[2] for spec in FAUNA7_PACKS.values()))
MAX_V1_PACKS = 240
MAX_V1_RAW_BYTES = 300 * 1024**2
SHA_RE = re.compile(r"[a-f0-9]{64}")
TARGET_ROOTS = {"game","natural_assets","animal_assets","citizen_assets","vehicle_assets"}
SOURCE_KINDS = {"animal","building","citizen","vehicle","natural_support"}


def safe_rel(value):
    if not isinstance(value,str) or value.startswith("/") or "\\" in value or any(
        not re.fullmatch(r"[A-Za-z0-9._-]+",p) or p in (".","..") for p in value.split("/")
    ):
        raise ValueError("Unsafe V1 path: "+str(value))
    return Path(value)


def sha256(path):
    with path.open("rb") as f:return hashlib.file_digest(f,"sha256").hexdigest()


def read(path):
    if path.is_symlink() or not path.is_file():
        raise ValueError("Missing or symlinked V1 manifest: "+str(path))
    return json.loads(path.read_text(encoding="utf-8"))


def count(value,label,limit=MAX_V1_RAW_BYTES):
    if type(value) is not int or not 0 < value <= limit:
        raise ValueError("Invalid V1 "+label+": "+str(value))
    return value


def digest(value,label):
    if not isinstance(value,str) or not SHA_RE.fullmatch(value):
        raise ValueError("Invalid V1 "+label+" SHA256")
    return value


def source_path(value):
    path=safe_rel(value)
    if path.parts[:2]!=("assets","runtime") or path.suffix!=".glb" or len(path.parts)<4:
        raise ValueError("Not a canonical runtime GLB: "+str(path))
    # Keep archive and source/QA packs outside active export.
    if any(part.lower() in {"qa","master","assets_archive","blender","authoring"} for part in path.parts):
        raise ValueError("Authoring/archive GLB in active roster: "+str(path))
    if re.search(r"(?:^|[_-])(?:master|hq)(?:$|[_-])",path.stem,re.I):
        raise ValueError("MASTER/HQ GLB in V1 active roster: "+str(path))
    return path


def target_path(value, source):
    p=safe_rel(value)
    if p.parts[0] not in TARGET_ROOTS or p.suffix!=".glb" or p.name!=source.name:
        raise ValueError("Invalid V1 GLB target: "+str(p))
    if p.parts[0]=="game" and p.parts[:2]!=("game","building_assets"):
        raise ValueError("Invalid V1 building target: "+str(p))
    if any(part.lower() in {"qa","tools","assets_archive","blender","authoring"} for part in p.parts):
        raise ValueError("Unsafe V1 export target: "+str(p))
    return p


def read_core(project):
    doc=read(project/CORE_PATH)
    if doc.get("schema")!=1 or not isinstance(doc.get("packs"),list) or not 0<len(doc["packs"])<=MAX_V1_PACKS:
        raise ValueError("Unsupported V1 core manifest")
    rows=list(doc["packs"])
    if (project/FAUNA4_PATH).is_file():
        ext=read(project/FAUNA4_PATH)
        pack=ext.get("pack",{})
        if ext.get("schema")!=1 or ext.get("kind")!="v4_fauna_pack" or ext.get("roster_revision")!=4 or not isinstance(pack,dict) or pack.get("repository_path")!=FAUNA4_SOURCE or pack.get("sha256")!=FAUNA4_SHA256 or pack.get("bytes")!=FAUNA4_BYTES or pack.get("ids")!=sorted(FAUNA4_IDS) or pack.get("kind")!="animal" or pack.get("target")!="animal_assets/Wildlife_Terrestrial_037_001.glb":
            raise ValueError("Invalid revision-4 fauna pack descriptor")
        rows.append({**pack,"roster_revision":4})
    if (project/FAUNA5_PATH).is_file():
        ext=read(project/FAUNA5_PATH)
        pack=ext.get("pack",{})
        if ext.get("schema")!=1 or ext.get("kind")!="v5_fauna_pack" or ext.get("roster_revision")!=5 or not isinstance(pack,dict) or pack.get("repository_path")!=FAUNA5_SOURCE or pack.get("sha256")!=FAUNA5_SHA256 or pack.get("bytes")!=FAUNA5_BYTES or pack.get("ids")!=sorted(FAUNA5_IDS) or pack.get("kind")!="animal" or pack.get("target")!="animal_assets/Priority_Ecology_Final.glb" or pack.get("original_geometry_verified") is not True:
            raise ValueError("Invalid revision-5 original fauna pack descriptor")
        rows.append({**pack,"roster_revision":5})
    elif (project/GEOMETRY_PLAN_PATH).is_file():
        # A newer committed plan explicitly calls for this original pack.
        # Do not silently drop it when the checked descriptor is missing.
        plan=read(project/GEOMETRY_PLAN_PATH)
        if any(row.get("path")==FAUNA5_SOURCE for row in plan.get("lods",[])):
            raise ValueError("Missing revision-5 original fauna pack descriptor")
    if (project/FAUNA6_PATH).is_file():
        ext=read(project/FAUNA6_PATH)
        packs=ext.get("packs")
        if ext.get("schema")!=1 or ext.get("kind")!="v6_fauna_packs" or ext.get("roster_revision")!=6 or not isinstance(packs,list) or len(packs)!=len(FAUNA6_PACKS):
            raise ValueError("Invalid revision-6 fauna pack descriptors")
        seen=set()
        for pack in packs:
            if not isinstance(pack,dict) or pack.get("repository_path") not in FAUNA6_PACKS or pack["repository_path"] in seen:
                raise ValueError("Invalid revision-6 fauna source")
            source=pack["repository_path"];sha,size,ids=FAUNA6_PACKS[source]
            if pack.get("sha256")!=sha or pack.get("bytes")!=size or pack.get("ids")!=sorted(ids) or pack.get("kind")!="animal" or pack.get("target")!="animal_assets/"+Path(source).name:
                raise ValueError("Revision-6 fauna pack identity mismatch")
            seen.add(source);rows.append({**pack,"roster_revision":6})
    elif (project/GEOMETRY_PLAN_PATH).is_file():
        plan=read(project/GEOMETRY_PLAN_PATH)
        if any(row.get("path") in FAUNA6_PACKS for row in plan.get("lods",[])):
            raise ValueError("Missing revision-6 fauna pack descriptors")
    if (project/FAUNA7_PATH).is_file():
        ext=read(project/FAUNA7_PATH)
        packs=ext.get("packs")
        if ext.get("schema")!=1 or ext.get("kind")!="v7_fauna_packs" or ext.get("roster_revision")!=7 or not isinstance(packs,list) or len(packs)!=len(FAUNA7_PACKS):
            raise ValueError("Invalid revision-7 fauna pack descriptors")
        seen=set()
        for pack in packs:
            if not isinstance(pack,dict) or pack.get("repository_path") not in FAUNA7_PACKS or pack["repository_path"] in seen:
                raise ValueError("Invalid revision-7 fauna source")
            source=pack["repository_path"];sha,size,ids=FAUNA7_PACKS[source]
            if pack.get("sha256")!=sha or pack.get("bytes")!=size or pack.get("ids")!=sorted(ids) or pack.get("kind")!="animal" or pack.get("target")!="animal_assets/"+Path(source).name:
                raise ValueError("Revision-7 fauna pack identity mismatch")
            seen.add(source);rows.append({**pack,"roster_revision":7})
    elif (project/GEOMETRY_PLAN_PATH).is_file():
        plan=read(project/GEOMETRY_PLAN_PATH)
        if any(row.get("path") in FAUNA7_PACKS for row in plan.get("lods",[])):
            raise ValueError("Missing revision-7 fauna pack descriptors")
    rows.extend(domestic_stage_rows(project))
    if len(rows)>MAX_V1_PACKS:raise ValueError("V1 pack count exceeds bounded staging budget")
    out={}
    targets=set()
    for row in rows:
        rp=source_path(row["repository_path"])
        tp=target_path(row["target"],rp)
        if row.get("runtime_path")!="res://"+tp.as_posix() or row.get("kind") not in SOURCE_KINDS:
            raise ValueError("V1 core runtime path/category mismatch: "+str(rp))
        if not isinstance(row.get("ids"),list) or not row["ids"] or len(row["ids"])!=len(set(row["ids"])):
            raise ValueError("Missing/duplicate V1 model IDs: "+str(rp))
        if rp.as_posix() in out or tp.as_posix() in targets:
            raise ValueError("Duplicate V1 source or target: "+str(rp))
        targets.add(tp.as_posix())
        out[rp.as_posix()]={"repo_path":rp.as_posix(),"target":tp.as_posix(),
                            "sha256":digest(row["sha256"],"core source"),
                            "expected_bytes":count(row["bytes"],"source bytes"),
                            "kind":row["kind"],"ids":row["ids"],"roster_revision":row.get("roster_revision",0),"original_geometry_verified":row.get("roster_revision")==5 and row.get("repository_path")==FAUNA5_SOURCE and row.get("original_geometry_verified") is True}
        if row.get("domestic_search") is True:out[rp.as_posix()]["domestic_search"]=True
    if sum(x["expected_bytes"] for x in out.values())>MAX_V1_RAW_BYTES:
        raise ValueError("V1 canonical pack bytes exceed bounded staging budget")
    return doc,out


def read_overlays(project, core):
    overlays={}
    for manifest in OVERLAY_PATHS:
        if not (project/manifest).is_file():continue
        doc=read(project/manifest)
        if doc.get("schema")!=1 or not isinstance(doc.get("packs"),list):
            raise ValueError("Unsupported V1 geometry overlay: "+str(manifest))
        for item in doc["packs"]:
            canonical=source_path(item["repository_path"]).as_posix()
            derivative=source_path(item["derivative_path"])
            if canonical not in core or canonical in overlays:
                raise ValueError("Unapproved/duplicate V1 geometry overlay source: "+canonical)
            if derivative.as_posix()==canonical or derivative.name!=Path(canonical).name or "v1" not in derivative.parts:
                raise ValueError("Geometry derivative must preserve basename and separate V1 source: "+str(derivative))
            if item.get("source_sha256")!=core[canonical]["sha256"]:
                raise ValueError("Geometry overlay references different canonical source: "+canonical)
            if (manifest==DOMESTIC_PATH)!=(core[canonical].get("domestic_search") is True):
                raise ValueError("Domestic far overlay must match exact stage-only source")
            if core[canonical]["kind"]=="natural_support":
                models=item.get("models")
                if manifest!=OVERLAY_PATHS[0] or not isinstance(models,list) or not 1<=len(models)<=3:
                    raise ValueError("A natural support derivative requires a small explicit admitted canopy cohort")
                ids=[]
                for role in models:
                    ident=role.get("id") if isinstance(role,dict) else None
                    if (not isinstance(ident,str) or ident in ids or ident not in core[canonical]["ids"] or not re.fullmatch(r"PLT-[0-9]{6}",ident)
                            or not canonical.startswith("assets/runtime/flora/")
                            or derivative.as_posix()!=canonical.replace("assets/runtime/","assets/runtime/v1/",1)
                            or role.get("mobile_canopy") is not True or role.get("node")!=ident+"_R2_mobile_v1"
                            or role.get("budget")!=200 or type(role.get("triangles")) is not int or not 6<role["triangles"]<=200
                            or item.get("source_bytes")!=core[canonical]["expected_bytes"]):
                        raise ValueError("Invalid explicitly admitted compact canopy geometry")
                    ids.append(ident)
                if ids!=sorted(ids):raise ValueError("Compact canopy role order is not canonical")
                plan=read(project/GEOMETRY_PLAN_PATH)
                expected={"path":canonical,"ids":ids,"budget":200,"sha256":item["source_sha256"],
                          "source_bytes":item["source_bytes"],"mobile_canopy":True}
                if [row for row in plan.get("lods",[]) if row.get("path")==canonical]!=[expected]:
                    raise ValueError("Compact canopy plan/overlay mismatch")
            overlays[canonical]={"geometry_repo_path":derivative.as_posix(),
                                 "geometry_sha256":digest(item["derivative_sha256"],"geometry derivative"),
                                 "geometry_bytes":count(item["bytes"],"geometry bytes"),
                                 "geometry_manifest":manifest.as_posix()}
            if item.get("target") is not None:
                overlays[canonical]["geometry_target"]=target_path(item["target"],Path(canonical)).as_posix()
    return overlays


def v1_citizen_targets(project, core, overlays):
    # V1 citizen registry uses separate res:// paths so legacy character tests
    # can retain original canonical R0/R1 assets without ambiguity.
    path=project/CITIZENS_PATH
    if not path.is_file():return {}
    registry=read(path)
    if registry.get("schema")!=1 or not isinstance(registry.get("archetypes"),list):
        raise ValueError("Unsupported V1 citizen registry")
    by_id={}
    for archetype in registry["archetypes"]:
        id=archetype["id"]
        if id in by_id:raise ValueError("Duplicate V1 citizen ID")
        lods=archetype.get("lods",{})
        if set(lods)!={"R0","R1","R2"}:
            raise ValueError("Missing V1 citizen LOD triplet: "+id)
        lod0=lods["R0"]
        if any(lod.get("repo_path")!=lod0.get("repo_path") or lod.get("path")!=lod0.get("path")
               or lod.get("sha256")!=lod0.get("sha256") or lod.get("bytes")!=lod0.get("bytes")
               for lod in lods.values()):
            raise ValueError("Unexpected multi-pack V1 citizen LOD: "+id)
        derivative=source_path(lod0["repo_path"])
        res=lod0.get("path","")
        if not res.startswith("res://"):raise ValueError("V1 citizen path is not res://")
        target=target_path(res[6:],derivative)
        if target.parts[:2]!=("citizen_assets","v1"):raise ValueError("V1 citizen target must be distinct from legacy")
        by_id[id]={"derivative":derivative.as_posix(),"target":target.as_posix(),"sha256":lod0["sha256"],"bytes":lod0["bytes"]}
    result={}
    for canonical,row in core.items():
        if row["kind"]!="citizen":continue
        if len(row["ids"])!=1 or row["ids"][0] not in by_id:
            raise ValueError("V1 citizen registry not complete for core: "+canonical)
        actor=by_id[row["ids"][0]]
        geometry=overlays.get(canonical)
        if not geometry or actor["derivative"]!=geometry["geometry_repo_path"] or actor["sha256"]!=geometry["geometry_sha256"] or actor["bytes"]!=geometry["geometry_bytes"]:
            raise ValueError("V1 citizen registry/geometry overlay mismatch: "+canonical)
        result[canonical]=actor
    if len(result)!=len(by_id):
        raise ValueError("Extra V1 citizen rows outside core roster")
    return result


def selected_assets(project, require_complete_geometry=True):
    doc,core=read_core(project)
    overlays=read_overlays(project,core)
    citizen_targets=v1_citizen_targets(project,core,overlays)
    missing=[]
    out=[]
    targets=set()
    for canonical,row in core.items():
        row=row.copy()
        geometry=overlays.get(canonical)
        # Natural support is unmodified geometry; all citizens/vehicles and
        # adult animal packs should have a geometry overlay validation receipt.
        # Juvenile animal geometry retains existing lifecycle bindings for V1,
        # unless a reviewed overlay exists.
        required=row["kind"] in {"citizen","vehicle","animal"}
        if row.get("original_geometry_verified",False) and geometry is not None:
            raise ValueError("Original verified role must not have a generated geometry overlay")
        if required and geometry is None and not row.get("original_geometry_verified",False):
            missing.append(canonical)
        if geometry:
            row.update(geometry)
            if geometry.get("geometry_target"):
                row["target"]=geometry["geometry_target"]
        if canonical in citizen_targets:
            row["target"]=citizen_targets[canonical]["target"]
        elif row["kind"]=="citizen" and require_complete_geometry:
            raise ValueError("V1 citizen registry missing: "+canonical)
        if row["target"] in targets:
            raise ValueError("V1 derivative runtime target collision: "+row["target"])
        targets.add(row["target"])
        out.append(row)
    if missing and require_complete_geometry:
        raise ValueError("Required V1 geometry overlay missing: "+str(missing[:8]))
    return sorted(out,key=lambda x:x["target"]),missing


def approved_legacy_additions(project):
    """Legacy stage includes approved housing and the exact local-haul source pack."""
    if not (project/CORE_PATH).is_file():
        return []
    _,core=read_core(project)
    out=[]
    if (project/VARIANTS_PATH).is_file():
        data=read(project/VARIANTS_PATH)
        if data.get("schema")!=1 or not isinstance(data.get("variant_packs"),list):
            raise ValueError("Unsupported V1 variant definition manifest")
        for pack in data["variant_packs"]:
            canonical=source_path(pack["repository_path"]).as_posix()
            row=core.get(canonical)
            if not row or row["kind"]!="building" or pack["path"]!="res://"+row["target"] or pack["sha256"]!=row["sha256"] or pack["bytes"]!=row["expected_bytes"]:
                raise ValueError("V1 variant/core pack mismatch: "+canonical)
            out.append({k:row[k] for k in ("repo_path","target","sha256","expected_bytes")})
    # The headless V2 local-haul presenter uses just these two exact R1
    # nodes from this one existing source pack. Legacy staging keeps the
    # canonical hash, never adds all vehicle packs or generated derivatives.
    carrier = core.get("assets/runtime/vehicles/Vehicles_HumanPowered_001.glb")
    if not carrier or carrier["kind"] != "vehicle" or carrier["target"] != "vehicle_assets/Vehicles_HumanPowered_001.glb" or not {"VEH-000002","VEH-000004"} <= set(carrier["ids"]):
        raise ValueError("Missing verified local carrier source pack")
    out.append({k:carrier[k] for k in ("repo_path","target","sha256","expected_bytes")})
    return out


def approved_card_pages(project):
    path=project/CARDS_PATH
    if not path.is_file():return []
    data=read(path)
    if data.get("schema")!=1 or not isinstance(data.get("pages"),list) or not 0<len(data["pages"])<=16:
        raise ValueError("Unsupported V1 preview card index")
    core_path=project/CORE_PATH
    if not core_path.is_file() or data.get("roster_sha256")!=sha256(core_path):
        raise ValueError("V1 card index is not bound to the exact current roster")
    core=read(core_path)
    active={row["id"] for row in core.get("buildings",[]) if row.get("state")=="active"}
    if not active or not isinstance(data.get("cards"),dict) or set(data["cards"])!=active:
        raise ValueError("V1 card identity coverage differs from active construction roster")
    out=[]
    seen=set()
    total=0
    for row in data["pages"]:
        rel=safe_rel(row["path"])
        if rel.parent!=Path("game/ui") or not re.fullmatch(r"v1_build_cards_[0-9]{2}\.webp",rel.name) or rel in seen:
            raise ValueError("Invalid V1 card atlas path")
        seen.add(rel)
        src=project/rel
        if src.is_symlink() or not src.is_file() or src.stat().st_size!=count(row["bytes"],"card bytes",2*1024**2) or sha256(src)!=digest(row["sha256"],"card atlas"):
            raise ValueError("V1 card atlas source hash/size mismatch")
        from audit_runtime_glb_textures import image_info
        data_bytes=src.read_bytes()
        w,h,_,mime=image_info(data_bytes)
        if mime!="image/webp" or max(w,h)>1024:
            raise ValueError("V1 card atlas exceeds 1024 dimension cap")
        total+=len(data_bytes)
        out.append(rel)
    if total>8*1024**2:raise ValueError("V1 card atlases exceed aggregate budget")
    return sorted(out)

def geometry_evidence_paths(project):
    path=project/GEOMETRY_PLAN_PATH
    if not path.is_file():return []
    plan=read(path)
    if plan.get("schema")!=1 or not isinstance(plan.get("buildings"),list):
        raise ValueError("Unsupported V1 geometry build plan")
    evidence=set()
    for row in plan["buildings"]:
        for raw in row.get("evidence_paths",[]):
            rel=safe_rel(raw)
            if rel.parts[:2] not in (("assets","qa"),("assets","authoring")):
                raise ValueError("Unexpected V1 geometry evidence path")
            evidence.add(rel.as_posix())
    return sorted(evidence)
