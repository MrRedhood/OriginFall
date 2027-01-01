#!/usr/bin/env python3
"""Independent V1 geometry/source coverage audit + actual Godot import/presenter tests.

Run after generate_v1_geometry.py. Uses only temporary projects, does not
replace source material, import cache, or authoritative game state.
"""
from __future__ import annotations
import argparse
import json
import os
import shutil
import subprocess
import tempfile
from pathlib import Path
from generate_v1_geometry import PLAN, OVERLAY, safe_rel, source_file, verify_result, load_json
from normalize_v1_building_pivots import INTENTIONAL, model_hash, non_position_hash, center
from v1_glb_geometry import GLB,digest
from v1_canopy_geometry import verify_canopies
from v1_domestic_geometry import DOMESTIC_PATH, read_domestic_rows, domestic_plan_rows, verify_domestic_pack
from v1_stage_contract import read_core,FAUNA4_IDS,FAUNA4_SOURCE,FAUNA5_IDS,FAUNA5_SOURCE,FAUNA5_PATH,FAUNA6_IDS,FAUNA6_PACKS,FAUNA7_IDS,FAUNA7_PACKS


def require(ok, msg):
    if not ok:
        raise RuntimeError(msg)


def run_godot(godot, project, env, script=None):
    command=[godot,"--headless","--path",str(project)]
    command+=["--script",script] if script else ["--editor","--import"]
    result=subprocess.run(command,capture_output=True,text=True,env=env)
    log=result.stdout+"\n"+result.stderr
    # Godot's script errors can exit zero; require clean diagnostics explicitly.
    if result.returncode!=0 or "SCRIPT ERROR" in log or "ERROR:" in log or "FAIL " in log:
        print(log)
        raise RuntimeError("Godot V1 geometry verification failed")
    return log


def main():
    parser=argparse.ArgumentParser()
    parser.add_argument("--repo-root",type=Path,default=Path(__file__).resolve().parents[2])
    parser.add_argument("--geometry-root",required=True,type=Path)
    parser.add_argument("--godot",default="godot")
    parser.add_argument("--report",type=Path)
    args=parser.parse_args()
    root=args.repo_root.resolve();geo=args.geometry_root.resolve()
    plan=load_json(root/PLAN);overlay=load_json(root/OVERLAY)
    plan["lods"]+=domestic_plan_rows(root/"world_generation")
    all_overlays=overlay["packs"]+read_domestic_rows(root/"world_generation")
    packs={p["repository_path"]:p for p in all_overlays}
    require(len(packs)==len(all_overlays),"duplicate overlay source paths")
    derivative_count,derivative_bytes=verify_result(geo,packs)
    manifest=load_json(root/"world_generation/game/data/v1_core_manifest.json")
    _,core=read_core(root/"world_generation")
    expected=set(p["path"] for p in plan["lods"])|set(p["repository_path"] for p in plan["buildings"])
    canopy_paths={r["path"] for r in plan["lods"] if r.get("mobile_canopy") is True}
    require(all(path in core and core[path]["kind"]=="natural_support" for path in canopy_paths),"Canopy derivative outside exact natural support")
    require(expected=={path for path,p in core.items() if p["kind"] in ("animal","vehicle","building")}|canopy_paths,"V1 geometry plan differs from active roster")
    source_checks=0
    lod_stats=[]
    shared_extension_geometry={}
    revision2_geometry={}
    revision2_expected={"FAU-000058","FAU-000059","FAU-000060","FAU-000066","FAU-000067","FAU-000096","FAU-000104","FAU-000114"}
    revision3_geometry={}
    revision4_geometry={}
    revision5_geometry={}
    revision6_geometry={}
    revision7_geometry={}
    revision3_expected={f"FAU-{n:06d}" for n in (57,63,64,65,70,71,72,74,98,99,100,105,107,108,112,113,123)}
    buildings=[]
    source_bytes=0
    final_bytes=0
    tools=Path(__file__).resolve().parent
    with tempfile.TemporaryDirectory(prefix="originfall_v1_geometry_qa_") as temp:
        work=Path(temp)
        env=os.environ.copy()
        for k,name in (("XDG_DATA_HOME","xdg_data"),("XDG_CONFIG_HOME","xdg_cfg"),("XDG_CACHE_HOME","xdg_cache")):
            q=work/name;q.mkdir();env[k]=str(q)
        mesh_project=work/"geometries";mesh_project.mkdir()
        (mesh_project/"project.godot").write_text('config_version=5\n[application]\nconfig/name="V1 geometry QA"\n[rendering]\nrenderer/rendering_method="gl_compatibility"\n')
        (mesh_project/"assets").mkdir()
        shutil.copyfile(tools/"verify_v1_geometry_import.gd",mesh_project/"verify_v1_geometry_import.gd")
        case={"packs":[],"buildings":[]}
        staged={}
        for row in plan["lods"]:
            path=row["path"]
            rel=safe_rel(path,("assets","runtime"))
            source=source_file(root,rel)
            require(digest(source)==row["sha256"],f"Canonical LOD input changed {rel}")
            if row.get("domestic_search") is True:
                require(core[path].get("domestic_search") is True,"Domestic art without stage-only admission")
                derivative=packs[path]; role=derivative["models"][0]
                dst=geo/derivative["derivative_path"]; original=GLB(source); final=GLB(dst)
                proof=verify_domestic_pack(original,final,role)
                source_bytes+=source.stat().st_size;final_bytes+=dst.stat().st_size
                source_checks+=1
                target=mesh_project/"assets"/rel.name
                require(not target.exists(),"Duplicate domestic staged name")
                shutil.copyfile(dst,target)
                case["packs"].append({"path":"res://assets/"+rel.name,"models":[proof]})
                staged[path]=dst
                lod_stats.append({"id":role["id"],"source_R2":role.get("original_r2_triangles"),"source_R1":role["r1_triangles"],"final_R2":role["triangles"],"domestic_search":True,"skinned":True})
                continue
            if path in canopy_paths:
                require(1<=len(row["ids"])<=3 and row["ids"]==sorted(set(row["ids"])) and set(row["ids"])<=set(core[path]["ids"]) and row["budget"]==200 and rel.parts[:3]==("assets","runtime","flora"),"Unexpected compact canopy cohort")
                derivative=packs[path]
                require(len(derivative["models"])==len(row["ids"]) and all(r.get("mobile_canopy") is True for r in derivative["models"]),"Missing explicit canopy admission")
                dst=geo/derivative["derivative_path"]
                original=GLB(source)
                final=GLB(dst)
                proofs=verify_canopies(original,final,row["ids"],row["budget"])
                require(derivative["models"]==[{"id":r["id"],"node":r["node"],"triangles":r["triangles"],"budget":r["budget"],"mobile_canopy":True} for r in proofs],"Exact canopy role count mismatch")
                source_bytes+=source.stat().st_size;final_bytes+=dst.stat().st_size
                source_checks+=len(proofs)
                target=mesh_project/"assets"/rel.name
                require(not target.exists(),"Duplicate canopy staged name")
                shutil.copyfile(dst,target)
                case["packs"].append({"path":"res://assets/"+rel.name,"models":proofs})
                staged[path]=dst
                for proof in proofs:
                    id=proof["id"]
                    lod_stats.append({"id":id,"source_R2":original.triangles(original.mesh_node_id(id+"_R2")),"source_R1":proof["source_R1"],"final_R2":proof["triangles"],"mobile_canopy":True,"skinned":False})
                continue
            extras2=set(row.get("v2_extra_ids",[]));extras3=set(row.get("v3_extra_ids",[]));extras4=set(row.get("v4_extra_ids",[]));extras5=set(row.get("v5_extra_ids",[]));extras6=set(row.get("v6_extra_ids",[]));extras7=set(row.get("v7_extra_ids",[]));extras=extras2|extras3|extras4|extras5|extras6|extras7
            base=set(core[path]["ids"]) if core[path].get("roster_revision",0) not in (4,5,6,7) else set()
            require(not extras & base and not extras2 & extras3 and extras2<=revision2_expected and extras3<=revision3_expected and extras4<=FAUNA4_IDS and extras5<=FAUNA5_IDS and extras6<=FAUNA6_IDS and extras7<=FAUNA7_IDS and set(row["ids"])==base|extras,f"LOD roster ID mismatch {rel}")
            require(not extras4 or path==FAUNA4_SOURCE and extras4==set(core[path]["ids"])==FAUNA4_IDS,f"Revision-4 pack roster mismatch {rel}")
            require(not extras5 or path==FAUNA5_SOURCE and extras5==set(core[path]["ids"])==FAUNA5_IDS and core[path]["original_geometry_verified"] and path not in packs,f"Revision-5 original pack roster mismatch {rel}")
            require(not extras6 or path in FAUNA6_PACKS and extras6==set(core[path]["ids"])==FAUNA6_PACKS[path][2],f"Revision-6 pack roster mismatch {rel}")
            require(not extras7 or path in FAUNA7_PACKS and extras7==set(core[path]["ids"])==FAUNA7_PACKS[path][2],f"Revision-7 pack roster mismatch {rel}")
            require(not extras2|extras3 or path in ("assets/runtime/fauna/Wildlife_Aquatic_002.glb","assets/runtime/fauna/Wildlife_Avian_001.glb"),f"Unexpected extension pack {rel}")
            if extras2|extras3|extras4|extras6|extras7:
                declared2={x["id"] for x in packs[path]["models"] if x.get("roster_revision")==2}
                declared3={x["id"] for x in packs[path]["models"] if x.get("roster_revision")==3}
                declared4={x["id"] for x in packs[path]["models"] if x.get("roster_revision")==4}
                declared6={x["id"] for x in packs[path]["models"] if x.get("roster_revision")==6}
                declared7={x["id"] for x in packs[path]["models"] if x.get("roster_revision")==7}
                require(declared7==extras7 and declared2==extras2 and declared3==extras3 and declared4==extras4 and declared6==extras6,f"Shared expansion derivative role mismatch {rel}")
            original=GLB(source)
            derivative=packs.get(path)
            dst=geo/derivative["derivative_path"] if derivative else source
            final=GLB(dst)
            source_bytes+=source.stat().st_size;final_bytes+=dst.stat().st_size
            require(bytes(final.bin[:len(original.bin)])==bytes(original.bin),f"Original near/mid binary modified {rel}")
            source_checks+=1
            for field in ("materials","images","textures","skins","meshes","accessors","bufferViews"):
                a=original.doc.get(field,[])
                b=final.doc.get(field,[])
                require(a==b[:len(a)],f"Original {field} records modified {rel}")
                source_checks+=1
            specs=[]
            for model_id in sorted(row["ids"]):
                for role in ("_R0","_R1"):
                    on=original.mesh_node_id(model_id+role);fn=final.mesh_node_id(model_id+role)
                    require(on is not None and fn is not None and original.doc["nodes"][on]==final.doc["nodes"][fn],f"Near/mid role changed {model_id+role}")
                    source_checks+=1
                rid=final.mesh_node_id(model_id+"_R2")
                require(rid is not None,f"Missing approved R2 {model_id}")
                quality=final.quality(rid)
                require(0<quality["triangles"]<=row["budget"] and quality["degenerate"]==quality["bad_skin_vertices"]==quality["bad_uv_accessors"]==0,f"Invalid far geometry {model_id}")
                source_checks+=1
                # The source R1 rig may intentionally be absent in static far
                # tiers (some birds/fish). Its absence is not a lost R0 rig.
                skin=final.doc["nodes"][rid].get("skin") is not None
                source_skin=original.doc["nodes"][original.mesh_node_id(model_id+"_R1")].get("skin") is not None
                require(skin==source_skin,f"R2 changed source-tier rig binding {model_id}")
                source_checks+=1
                clips=[a.get("name","") for a in original.doc.get("animations",[])]
                require(clips==[a.get("name","") for a in final.doc.get("animations",[])],f"Original clips removed/renamed {model_id}")
                source_checks+=1
                specs.append({"id":model_id,"node":model_id+"_R2","triangles":quality["triangles"],"budget":row["budget"],"skin":skin,"clips":clips})
                if model_id in extras:
                    report=revision2_geometry if model_id in extras2 else (revision3_geometry if model_id in extras3 else (revision4_geometry if model_id in extras4 else (revision5_geometry if model_id in extras5 else (revision6_geometry if model_id in extras6 else revision7_geometry))))
                    expected_r2={"FAU-000056":144,"FAU-000064":149,"FAU-000113":149,"PAN-000059":150,"PAN-000060":100,"FAU-000082":149,"FAU-000005":149,"FAU-000011":149,"FAU-000012":149}.get(model_id,148)
                    require(model_id not in report and skin==(model_id in extras7) and quality["triangles"]==expected_r2,f"Unexpected shared expansion role {model_id}")
                    r1=final.quality(final.mesh_node_id(model_id+"_R1"))
                    require(0<r1["triangles"]<=500 and r1["degenerate"]==r1["bad_skin_vertices"]==r1["bad_uv_accessors"]==0,f"Invalid shared expansion mid geometry {model_id}")
                    report[model_id]={"R1":r1,"R2":quality}
                lod_stats.append({"id":model_id,"source_R2":original.triangles(original.mesh_node_id(model_id+"_R2")) if original.mesh_node_id(model_id+"_R2") is not None else None,"final_R2":quality["triangles"],"skinned":skin})
            if path=="assets/runtime/fauna/Wildlife_Aquatic_002.glb":
                # The V2 additional model remains an untouched node in this
                # already selected pack, rather than an extra geometry pack.
                for tier,triangles in (("R0",1320),("R1",340),("R2",120)):
                    name="FAU-000116_"+tier
                    on=original.mesh_node_id(name);fn=final.mesh_node_id(name)
                    require(on is not None and fn is not None and original.doc["nodes"][on]==final.doc["nodes"][fn],f"Shared V2 model node changed {name}")
                    quality=final.quality(fn)
                    require(quality["triangles"]==triangles and quality["degenerate"]==quality["bad_skin_vertices"]==quality["bad_uv_accessors"]==0,f"Invalid shared V2 model geometry {name}")
                    require(tier=="R0" or final.doc["nodes"][fn].get("skin") is None,f"Shared V2 static tier unexpectedly skinned {name}")
                    shared_extension_geometry[tier]=quality
                    source_checks+=3
            target=mesh_project/"assets"/rel.name
            require(not target.exists(),f"Duplicate staged name {rel.name}")
            shutil.copyfile(dst,target)
            staged[path]=dst
            case["packs"].append({"path":"res://assets/"+rel.name,"models":specs})
        require(set(revision2_geometry)==revision2_expected and set(revision3_geometry)==revision3_expected and set(revision4_geometry)==FAUNA4_IDS and set(revision5_geometry)==FAUNA5_IDS and set(revision6_geometry)==FAUNA6_IDS and set(revision7_geometry)==FAUNA7_IDS,"Incomplete shared expansion geometry coverage")
        for row in plan["buildings"]:
            path=row["repository_path"]
            rel=safe_rel(path,("assets","runtime","buildings"))
            source=source_file(root,rel)
            require(digest(source)==row["sha256"],f"Canonical building source changed {rel}")
            require(set(row["model_ids"])==set(core[path]["ids"]),f"Building roster ID mismatch {rel}")
            original=GLB(source)
            derivative=packs.get(path)
            dst=geo/derivative["derivative_path"] if derivative else source
            final=GLB(dst)
            source_bytes+=source.stat().st_size;final_bytes+=dst.stat().st_size
            selected=set(row["mesh_names"])
            specs=[]
            for model_id in sorted(row["model_ids"]):
                old_id=original.mesh_node_id(model_id+"_R0");new_id=final.mesh_node_id(model_id+"_R0")
                require(old_id is not None and new_id is not None,f"Missing building R0 {model_id}")
                before=original.bounds(old_id);after=final.bounds(new_id);c=center(after)
                foundation=model_id in INTENTIONAL
                expected_y=before[0][1] if foundation else 0.0
                require(abs(after[0][1]-expected_y)<=1e-6 and abs(c[0])<=1e-6 and abs(c[2])<=1e-6,f"Building anchor not normalized {model_id}")
                source_checks+=1
                buildings.append({"id":model_id,"before_min_y":before[0][1],"after_min_y":after[0][1],"before_center_x":center(before)[0],"before_center_z":center(before)[2],"after_center_x":c[0],"after_center_z":c[2],"has_foundation":foundation})
            for i,n in enumerate(original.doc["nodes"]):
                if "mesh" not in n:continue
                name=n.get("name",str(i));ni=final.mesh_node_id(name)
                require(ni is not None,f"Building sibling removed {name}")
                if name not in selected:
                    require(model_hash(original,i)==model_hash(final,ni),f"Untouched building sibling changed {name}")
                    source_checks+=1
                    continue
                require(non_position_hash(original,i)==non_position_hash(final,ni),f"Building UV/material/index arrays changed {name}")
                source_checks+=1
                q=final.quality(ni);b=final.bounds(ni);c=center(b)
                require(q["degenerate"]==0 and q["bad_skin_vertices"]==0 and q["bad_uv_accessors"]==0,f"Invalid building role {name}")
                source_checks+=1
                specs.append({"node":name,"min_y":b[0][1],"center_x":c[0],"center_z":c[2],"triangles":q["triangles"]})
            require(len(specs)==len(selected),f"Missing selected role in {rel}")
            target=mesh_project/"assets"/rel.name
            require(not target.exists(),f"Duplicate staged name {rel.name}")
            shutil.copyfile(dst,target)
            case["buildings"].append({"path":"res://assets/"+rel.name,"models":specs})
        (mesh_project/"geometry_case.json").write_text(json.dumps(case,indent=2)+"\n")
        run_godot(args.godot,mesh_project,env)
        log=run_godot(args.godot,mesh_project,env,"res://verify_v1_geometry_import.gd")
        import_report=next((json.loads(line.split("V1_GEOMETRY_IMPORT ",1)[1]) for line in log.splitlines() if line.startswith("V1_GEOMETRY_IMPORT ")),None)
        require(import_report is not None and import_report["failures"]==0,"Missing final geometry import evidence")
        # Actual V1 presenter imports the same exact validated resources via
        # canonical targets; V1 stage marker is separate from legacy files.
        presenter_project=work/"presenter";presenter_project.mkdir()
        (presenter_project/"project.godot").write_text('config_version=5\n[application]\nconfig/name="V1 fauna roles"\nconfig/v1_content_tier="v1"\n[rendering]\nrenderer/rendering_method="gl_compatibility"\n')
        data=presenter_project/"game/data";data.mkdir(parents=True)
        scripts=presenter_project/"game/scripts";scripts.mkdir(parents=True)
        for name in ("animal_animation_presenter.gd","animal_water_visual.gd","animal_render_motion.gd","v1_fauna_batch.gd","v1_fauna_lod_policy.gd","v1_roster_policy.gd"):
            shutil.copyfile(root/"world_generation/game/scripts"/name,scripts/name)
        for name in ("animal_animation_bindings.json","animal_motion_library.json","juvenile_model_bindings.json","juvenile_motion_library.json","animal_close_bindings.json","v1_geometry_overlay.json",DOMESTIC_PATH.name,FAUNA5_PATH.name):
            shutil.copyfile(root/"world_generation/game/data"/name,data/name)
        for path,dst in staged.items():
            entry=core[path]
            if entry["kind"]!="animal":continue
            target=presenter_project/safe_rel(entry["target"],("animal_assets",))
            target.parent.mkdir(parents=True,exist_ok=True)
            shutil.copyfile(dst,target)
        shutil.copyfile(tools/"verify_v1_fauna_roles.gd",presenter_project/"verify_v1_fauna_roles.gd")
        run_godot(args.godot,presenter_project,env)
        log=run_godot(args.godot,presenter_project,env,"res://verify_v1_fauna_roles.gd")
        presenter_result=next((line for line in log.splitlines() if line.startswith("V1_FAUNA_RENDER_QA ")),None)
        require(presenter_result and "failures=0" in presenter_result,"Missing V1 presenter verification")
        shutil.copyfile(tools/"verify_v1_fauna_batches.gd",presenter_project/"verify_v1_fauna_batches.gd")
        log=run_godot(args.godot,presenter_project,env,"res://verify_v1_fauna_batches.gd")
        batch_result=next((line for line in log.splitlines() if line.startswith("V1_FAUNA_BATCH_QA ")),None)
        require(batch_result and "failures=0" in batch_result,"Missing V1 static batch verification")
        shutil.copyfile(tools/"verify_v1_fauna_lod_policy.gd",presenter_project/"verify_v1_fauna_lod_policy.gd")
        log=run_godot(args.godot,presenter_project,env,"res://verify_v1_fauna_lod_policy.gd")
        policy_result=next((line for line in log.splitlines() if line.startswith("V1_FAUNA_LOD_POLICY_QA ")),None)
        require(policy_result and "failures=0" in policy_result,"Missing fauna LOD hysteresis verification")
        shutil.copyfile(tools/"verify_v2_shared_fauna_render.gd",presenter_project/"verify_v2_shared_fauna_render.gd")
        log=run_godot(args.godot,presenter_project,env,"res://verify_v2_shared_fauna_render.gd")
        extension_result=next((line for line in log.splitlines() if line.startswith("V2_SHARED_FAUNA_RENDER_QA ")),None)
        require(extension_result and "failures=0" in extension_result,"Missing V2 additional shared-pack fauna verification")
        shutil.copyfile(tools/"verify_v1_domestic_fauna.gd",presenter_project/"verify_v1_domestic_fauna.gd")
        log=run_godot(args.godot,presenter_project,env,"res://verify_v1_domestic_fauna.gd")
        domestic_result=next((line for line in log.splitlines() if line.startswith("V1_DOMESTIC_FAR_QA ")),None)
        require(domestic_result and "failures=0" in domestic_result,"Missing managed far verification")
        # Legacy compatibility runs with the exact unmodified wolf source
        # and no V1 marker. It must not construct a MultiMesh manager.
        legacy_project=work/"legacy_presenter"
        shutil.copytree(presenter_project,legacy_project,ignore=shutil.ignore_patterns(".godot"))
        cfg=legacy_project/"project.godot";cfg.write_text(cfg.read_text().replace('config/v1_content_tier="v1"\n',''))
        original_wolf=source_file(root,Path("assets/runtime/fauna/Grey_Wolf_mobile.glb"))
        shutil.copyfile(original_wolf,legacy_project/"animal_assets/Grey_Wolf_mobile.glb")
        shutil.copyfile(tools/"verify_legacy_fauna_lod_compatibility.gd",legacy_project/"verify_legacy_fauna_lod_compatibility.gd")
        run_godot(args.godot,legacy_project,env)
        log=run_godot(args.godot,legacy_project,env,"res://verify_legacy_fauna_lod_compatibility.gd")
        legacy_result=next((line for line in log.splitlines() if line.startswith("LEGACY_FAUNA_LOD_COMPAT_QA ")),None)
        require(legacy_result and "failures=0" in legacy_result,"Missing legacy fauna compatibility verification")
        report={"schema":1,"baseline":plan["baseline"],"physical_device_verified":False,"environment":"Godot actual host headless importer and local presenter, not Android GPU/FPS","source_checks":source_checks,"derived_packs":derivative_count,"derived_bytes":derivative_bytes,"selected_source_bytes":source_bytes,"selected_final_bytes":final_bytes,"lod_models":lod_stats,"building_models":buildings,"godot_import":import_report,"presenter":presenter_result,"fauna_batches":batch_result,"fauna_lod_policy":policy_result,"shared_fauna_extension":extension_result,"shared_fauna_geometry":shared_extension_geometry,"revision2_fauna_geometry":revision2_geometry,"revision3_fauna_geometry":revision3_geometry,"revision4_fauna_geometry":revision4_geometry,"revision5_original_geometry":revision5_geometry,"revision6_aquatic_geometry":revision6_geometry,"revision7_rigged_wildlife_geometry":revision7_geometry,"legacy_fauna":legacy_result,"domestic_far":domestic_result}
        if args.report:
            args.report.parent.mkdir(parents=True,exist_ok=True);args.report.write_text(json.dumps(report,indent=2)+"\n")
        print(f"V1_GEOMETRY_VERIFIED source_checks={source_checks} lod_models={len(lod_stats)} buildings={len(buildings)} godot_checks={import_report['checks']} sampled_vertices={import_report['sampled_vertices']} failures=0")
        print(presenter_result)
        print(batch_result)
        print(policy_result)
        print(domestic_result)
        print(legacy_result)

if __name__=="__main__":
    main()
