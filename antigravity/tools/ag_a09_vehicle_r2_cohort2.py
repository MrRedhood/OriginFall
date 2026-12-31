#!/usr/bin/env python3
"""Exact cohort2 static civilian R2 contract. Cohort1 remains immutable."""
from __future__ import annotations
import hashlib
import json
import re
from pathlib import Path
from ag_a09_vehicle_r2_contract import (
    GLB, MAX_R2, BLENDER_VERSION, PLAN, OVERLAY, CORE, load, require,
    safe_path, sha, verify_file, approved_path, verify_pack,
)
PACKS = {
    "assets/runtime/vehicles/Vehicles_Civilian_Watercraft_004.glb": ("d1a68285f8b69b7b30e77599807b596f59f2f565", {"VEH-000032"}),
    "assets/runtime/vehicles/Vehicles_Civilian_Transition_005.glb": ("b9f7f4878af74b027b58f20b7bf03f921eecf125", set()),
    "assets/runtime/vehicles/Vehicles_Civilian_Road_006.glb": ("ce5f2ae4770937535d164ad66c869409a2c90a09", {"VEH-000059","VEH-000061","VEH-000063"}),
}
PACKS_3 = {
    "assets/runtime/vehicles/Vehicles_Civilian_Freight_007.glb": ("ad44efbcf33b5301b72cbfdf54f7110010731008", {"VEH-000065"}),
    "assets/runtime/vehicles/Vehicles_Civilian_Farm_008.glb": ("21d95e03117852ee294c7d997a6779bb8d1733e1", {"VEH-000075","VEH-000078","VEH-000081"}),
    "assets/runtime/vehicles/Vehicles_Civilian_Field_Rail_009.glb": ("2ff994c791054966f67dd0803e687b8e367f18d6", {"VEH-000091"}),
}
MANIFEST = "antigravity/modules/AG-A09/vehicle_r2_cohort2_manifest.json"
RECEIPT = "antigravity/modules/AG-A09/vehicle_r2_cohort2_receipt.json"


def read_cohort(root: Path, manifest_path: Path, cohort: int=2) -> dict:
    require(cohort in (2,3), "Only exact static cohorts 2 and 3")
    pack_pins=PACKS if cohort==2 else PACKS_3
    root = root.resolve()
    m, plan, overlay, core = (load(x) for x in (manifest_path, root/PLAN, root/OVERLAY, root/CORE))
    require(m["schema"] == 1 and m["task_id"] == f"AG-A09-COHORT{cohort}-PIPELINE" and m["r2_budget"] == MAX_R2 and m["total_packs"] == 3 and m["total_targets"] == 30, "Cohort2 identity")
    require(plan["schema"] == overlay["schema"] == 1 and plan["baseline"] == overlay["baseline"], "Current approved geometry plan/overlay mismatch")
    rows = {r["pack_rel_path"]:r for r in m["packs"]}
    require(len(rows) == len(m["packs"]) == 3 and set(rows) == set(pack_pins), "Cohort2 pack set")
    plans = {r["path"]:r for r in plan["lods"] if r["path"] in rows}
    overlays = {r["repository_path"]:r for r in overlay["packs"] if r["repository_path"] in rows}
    expected_approved = {p for p,(_,ids) in pack_pins.items() if ids}
    require(set(plans) == set(overlays) == expected_approved, "V1 approved cohort2 subset changed")
    by_core = {p:{r["id"] for r in core["vehicles"] if r["repository_path"]==p} for p in rows}
    live = (root/"world_generation/game/scripts/city_haul_catalog.gd").read_text()
    live_ids = set(re.findall(r'^const (?:SLEDGE|BARROW)="(VEH-[0-9]{6})"$', live,re.M))
    require(live_ids == {"VEH-000002","VEH-000004"} and "const VEHICLES:=[SLEDGE,BARROW]" in live, "Live carrier owner changed")
    out=[];seen=set()
    for p,(git_blob,active) in pack_pins.items():
        row=rows[p];src=safe_path(root,p,("assets","runtime","vehicles"))
        require(row["output_filename"]==Path(p).name and row["target_count"]==len(row["targets"])==10,"Target count/name")
        verify_file(src,row["source_sha256"],row["source_bytes"])
        raw=src.read_bytes()
        require(hashlib.sha1(b"blob "+str(len(raw)).encode()+b"\0"+raw).hexdigest()==git_blob==row["source_git_blob"], "Immutable source Git blob mismatch")
        g=GLB(src)
        require(len(g.doc["nodes"])==len(g.doc["meshes"])==50 and not g.doc.get("skins") and not g.doc.get("animations"),"Source not exact static 50-role pack")
        require(by_core[p]==active,"Current core selected IDs differ")
        if active:
            approved,selected=overlays[p],plans[p]
            require(set(selected["ids"])=={r["id"] for r in approved["models"]}==active and selected["budget"]==MAX_R2,"Approved role subset changed")
            require(row["source_sha256"]==selected["sha256"]==approved["source_sha256"] and row["source_bytes"]==selected["source_bytes"]==approved["source_bytes"],"V1 source pins changed")
        else:
            # No approved V1 derivative exists. Use the original as the
            # comparison baseline, never generate or claim an active role.
            approved={"derivative_sha256":row["source_sha256"],"bytes":row["source_bytes"],"models":[]}
            selected=None
        targets={}
        for t in row["targets"]:
            aid=t["id"]
            require(isinstance(aid,str) and re.fullmatch(r"VEH-[0-9]{6}",aid) and aid not in seen,"Duplicate or invalid vehicle ID")
            seen.add(aid)
            require(t["source_mesh"]==aid+"_R1" and t["target_mesh"]==aid+"_R2" and t["action"]=="create_r2_from_r1" and t["current_r2_triangles"] is None and t["max_r2_triangles"]==MAX_R2,"Not a genuinely missing source R2")
            n0,n1,n2=[g.mesh_node_id(aid+"_"+s) for s in ("R0","R1","R2")]
            require(n0 is not None and n1 is not None and n2 is None,"Source role identity changed")
            require(g.triangles(n0)==t["r0_triangles"] and g.triangles(n1)==t["r1_triangles"],"Source triangle mismatch")
            for state in ("used","damaged","maintenance"):
                require(g.mesh_node_id(aid+"_"+state) is not None,"Missing condition state")
            targets[aid]=t
        require(active<=set(targets),"Approved role omitted")
        out.append({"manifest":row,"plan":selected,"overlay":approved,"source":src,"active_ids":active,"targets":targets})
    require(len(seen)==30 and not seen&live_ids,"Exact isolated future cohort coverage")
    return {"root":root,"rows":out,"cohort":cohort,"manifest_sha256":sha(manifest_path),"geometry_plan_sha256":sha(root/PLAN),"geometry_overlay_sha256":sha(root/OVERLAY),"core_manifest_sha256":sha(root/CORE)}


def baseline_for(row: dict, approved_root: Path) -> Path:
    return approved_path(approved_root,row) if row["active_ids"] else row["source"]


def measured_pack(row: dict, baseline: Path, future: Path) -> dict:
    result=verify_pack(row,baseline,future)
    result["source_git_blob"]=row["manifest"]["source_git_blob"]
    result["baseline_kind"]="existing_pinned_v1_derivative" if row["active_ids"] else "unchanged_original_no_v1_derivative"
    result["baseline_sha256"]=result["approved_v1_sha256"]
    result["baseline_bytes"]=result["approved_v1_bytes"]
    if not row["active_ids"]:
        result["approved_v1_sha256"]=None
        result["approved_v1_bytes"]=0
    return result


def receipt(contract: dict, packs: list[dict]) -> dict:
    models=[m for p in packs for m in p["models"]]
    active=[m for m in models if m["disposition"]=="approved_v1_r2_reused"]
    future=[m for m in models if m["disposition"]=="future_reference_derivative"]
    cohort=contract.get("cohort",2)
    expected=4 if cohort==2 else 5
    require(len(models)==30 and len(active)==expected and len(future)==30-expected,"Exact approved/future role split")
    return {
        "schema":2,"task_id":f"AG-A09-COHORT{cohort}-VERIFIED","status":"verified_future_derivatives_not_runtime_promoted","blender_version":BLENDER_VERSION,"r2_triangle_cap":MAX_R2,
        **{k:contract[k] for k in ("manifest_sha256","geometry_plan_sha256","geometry_overlay_sha256","core_manifest_sha256")},
        "approved_v1_roles_preserved":len(active),"new_future_roles":len(future),"exact_under_cap_copies":sum(m["method"]=="exact_R1_geometry_copy" for m in future),"canonical_decimations":sum(m["method"]=="canonical_Blender_decimation" for m in future),
        "active_roster_or_runtime_changes":0,"future_r2_triangle_min":min(m["r2_triangles"] for m in future),"future_r2_triangle_max":max(m["r2_triangles"] for m in future),
        "future_r1_triangle_total":sum(m["r1_triangles"] for m in future),"future_r2_triangle_total":sum(m["r2_triangles"] for m in future),
        "source_container_bytes":sum(p["source_bytes"] for p in packs),"approved_v1_container_bytes":sum(p["approved_v1_bytes"] for p in packs),"mixed_baseline_container_bytes":sum(p["baseline_bytes"] for p in packs),"future_container_bytes":sum(p["future_output_bytes"] for p in packs),
        "failures":0,"packs":packs,
    }
