#!/usr/bin/env python3
"""Read-only contract for the original AG-A09 early civilian vehicle cohort.

The current V1 overlay remains authoritative. Cohort outputs are additional
future-use derivatives; they are never implicit live roster or runtime changes.
"""
from __future__ import annotations

import hashlib
import json
import math
import re
import sys
from pathlib import Path
from typing import Any

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "world_generation/tools"))
from v1_glb_geometry import GLB, digest  # noqa: E402

PLAN = "world_generation/game/data/v1_geometry_plan.json"
OVERLAY = "world_generation/game/data/v1_geometry_overlay.json"
CORE = "world_generation/game/data/v1_core_manifest.json"
LIVE_CARRIERS = {"VEH-000002", "VEH-000004"}
COHORT_PACKS = (
    "assets/runtime/vehicles/Vehicles_HumanPowered_001.glb",
    "assets/runtime/vehicles/Vehicles_Cycles_AnimalDrawn_002.glb",
    "assets/runtime/vehicles/Vehicles_Wagons_Rivercraft_003.glb",
)
MAX_R2 = 200
BLENDER_VERSION = "4.3.2"

# Exact original receipt and vehicle-domain projection from 0cf0be7. The
# complete plan/overlay hashes in the checked receipt are historical facts.
# Later independent flora LOD admissions legitimately append unrelated rows.
# Any change to the original three vehicle packs, their approved roles,
# derivatives, source pins, or core selection requires an explicit re-review.
HISTORICAL_RECEIPT_PINS = {
    "geometry_plan_sha256": "e8088c8183b2ebe8d3ca9be260fb7253b81f0abda52bb55924be924281a32e80",
    "geometry_overlay_sha256": "a8de81bab797c0472727955b627a3df3b4abc4218eb79d1bb9447d4a287a8ddd",
    "core_manifest_sha256": "bfe22a221052360985739554e70723502b7282732656ef75595c2d45150cc648",
}
VEHICLE_COHORT_SCOPE_SHA256 = "d62c62f12a2d15b308ada738f16feb97f0f97772bb09e8b8b832d3e8dc4b3353"


def vehicle_cohort_scope_sha256(plan: dict, overlay: dict, core: dict) -> str:
    """Pin every current record for the three approved vehicle packs only."""
    def exact_row(rows: list, field: str, path: str) -> dict:
        matching = [r for r in rows if r.get(field) == path]
        require(len(matching) == 1, f"Missing/duplicate cohort {field}: {path}")
        return matching[0]

    require(plan["schema"] == overlay["schema"] == 1 and plan["baseline"] == overlay["baseline"],
            "Current V1 geometry plan/overlay mismatch")
    packs = []
    for path in COHORT_PACKS:
        vehicles = [r for r in core["vehicles"] if r.get("repository_path") == path]
        require(len({r["id"] for r in vehicles}) == len(vehicles), f"Duplicate selected vehicle roles: {path}")
        packs.append({
            "plan": exact_row(plan["lods"], "path", path),
            "overlay": exact_row(overlay["packs"], "repository_path", path),
            "core_pack": exact_row(core["packs"], "repository_path", path),
            "core_vehicles": vehicles,
        })
    body = {"schema": 1, "baseline": plan["baseline"], "packs": packs}
    return hashlib.sha256(json.dumps(body, sort_keys=True, ensure_ascii=False,
                                     separators=(",", ":"), allow_nan=False).encode("utf-8")).hexdigest()


def require(ok: bool, reason: str) -> None:
    if not ok:
        raise ValueError(reason)


def load(path: Path) -> Any:
    return json.loads(path.read_text(encoding="utf-8"))


def sha(path: Path) -> str:
    return digest(path)


def safe_path(root: Path, raw: str, prefix: tuple[str, ...]) -> Path:
    rel = Path(raw)
    require(not rel.is_absolute() and ".." not in rel.parts and rel.parts[:len(prefix)] == prefix,
            "Unsafe vehicle geometry path")
    result = (root / rel).resolve()
    require(result.is_relative_to(root.resolve()), "Vehicle geometry path escaped root")
    return result


def verify_file(path: Path, expected_sha: str, expected_bytes: int) -> None:
    require(path.is_file() and path.stat().st_size == expected_bytes and sha(path) == expected_sha,
            f"Vehicle pack hash/size mismatch: {path.name}")


def read_contract(root: Path, manifest_path: Path) -> dict[str, Any]:
    root = root.resolve()
    manifest, plan, overlay, core = (load(x) for x in (manifest_path, root / PLAN, root / OVERLAY, root / CORE))
    require(manifest["schema"] == 1 and manifest["task_id"] == "AG-A09-PIPELINE"
            and manifest["r2_budget"] == MAX_R2 and manifest["total_packs"] == 3
            and manifest["total_targets"] == 30, "Unexpected AG-A09 cohort manifest")
    scope_sha = vehicle_cohort_scope_sha256(plan, overlay, core)
    require(scope_sha == VEHICLE_COHORT_SCOPE_SHA256,
            "Original vehicle cohort records changed; explicit exact re-review required")
    manifest_rows = {r["pack_rel_path"]: r for r in manifest["packs"]}
    require(len(manifest_rows) == len(manifest["packs"]) == 3 and set(manifest_rows) == set(COHORT_PACKS),
            "Cohort pack identities changed")
    plan_rows = {r["path"]: r for r in plan["lods"] if r["path"] in manifest_rows}
    overlay_rows = {r["repository_path"]: r for r in overlay["packs"] if r["repository_path"] in manifest_rows}
    require(set(plan_rows) == set(overlay_rows) == set(manifest_rows), "Cohort V1 approved inputs missing")
    core_by_pack = {}
    for r in core["vehicles"]:
        if r["repository_path"] in manifest_rows:
            core_by_pack.setdefault(r["repository_path"], set()).add(r["id"])

    # Runtime consumers actually implemented today, distinct from the art-only
    # selected manifest models. Require explicit review if that owner changes.
    live_text = (root / "world_generation/game/scripts/city_haul_catalog.gd").read_text()
    live_ids = set(re.findall(r'^const (?:SLEDGE|BARROW)="(VEH-[0-9]{6})"$', live_text, re.M))
    require(live_ids == LIVE_CARRIERS and "const VEHICLES:=[SLEDGE,BARROW]" in live_text,
            "Live carrier authority changed; review any new live admission separately")
    seen = set()
    output_rows = []
    for pack_name in COHORT_PACKS:
        p, approved_plan, approved = manifest_rows[pack_name], plan_rows[pack_name], overlay_rows[pack_name]
        require(p["output_filename"] == Path(pack_name).name and p["target_count"] == len(p["targets"]) == 10,
                "Cohort pack target count/name mismatch")
        require(p["source_sha256"] == approved_plan["sha256"] == approved["source_sha256"]
                and p["source_bytes"] == approved_plan["source_bytes"] == approved["source_bytes"],
                "AG source pins disagree with current V1 source pins")
        source = safe_path(root, pack_name, ("assets", "runtime", "vehicles"))
        verify_file(source, p["source_sha256"], p["source_bytes"])
        original = GLB(source)
        # The three audited packs are intentionally static at all visual/state
        # roles. Animated assets require a separate verified contract, not
        # silently running a static derivative pipeline on rigged vehicles.
        require(not original.doc.get("skins") and not original.doc.get("animations"),
                "Unexpected animated/skinned cohort source; separate rig review required")
        existing_v1 = set(approved_plan["ids"])
        overlay_ids = {m["id"] for m in approved["models"]}
        require(existing_v1 == overlay_ids == core_by_pack.get(pack_name, set())
                and approved_plan["budget"] == MAX_R2,
                "Current V1 selected vehicle roles differ from overlay/core")
        targets = {}
        for target in p["targets"]:
            aid = target["id"]
            require(isinstance(aid, str) and re.fullmatch(r"VEH-[0-9]{6}", aid) and aid not in seen,
                    "Invalid or duplicate cohort ID")
            seen.add(aid)
            require(target["source_mesh"] == aid + "_R1" and target["target_mesh"] == aid + "_R2"
                    and target["action"] == "create_r2_from_r1" and target["current_r2_triangles"] is None
                    and target["max_r2_triangles"] == MAX_R2,
                    "Cohort is only approved for genuinely missing R2s")
            r0, r1, r2 = [original.mesh_node_id(aid + "_" + t) for t in ("R0", "R1", "R2")]
            require(r0 is not None and r1 is not None and r2 is None, "Cohort source role set changed")
            require(original.triangles(r0) == target["r0_triangles"] and original.triangles(r1) == target["r1_triangles"],
                    "AG declared near/mid topology differs from exact source")
            for state in ("used", "damaged", "maintenance"):
                require(original.mesh_node_id(aid + "_" + state) is not None, "Missing original vehicle condition role")
            targets[aid] = target
        require(existing_v1 <= set(targets), "Approved V1 cohort subset incomplete")
        output_rows.append({"manifest": p, "plan": approved_plan, "overlay": approved,
                            "source": source, "active_ids": existing_v1, "targets": targets})
    active_ids = set().union(*(r["active_ids"] for r in output_rows))
    require(len(seen) == 30 and len(active_ids) == 11 and LIVE_CARRIERS <= active_ids,
            "Approved cohort split differs from 11 existing + 19 future")
    return {
        "root": root, "rows": output_rows, "manifest_sha256": sha(manifest_path),
        "geometry_plan_sha256": sha(root / PLAN), "geometry_overlay_sha256": sha(root / OVERLAY),
        "core_manifest_sha256": sha(root / CORE), "vehicle_cohort_scope_sha256": scope_sha, "active_ids": active_ids,
        "future_ids": seen - active_ids, "live_ids": LIVE_CARRIERS,
    }


def verify_prefix(before: GLB, after: GLB, added_ids: set[str]) -> dict[str, int]:
    """All source mesh/condition/material data must remain byte-identical.

    The pinned cohort is static, with only independent root mesh nodes. The
    only allowed changes are appended R2 nodes/mesh definitions/accessors/
    bufferViews, appended binary data, and corresponding root scene entries.
    """
    a, b = before.doc, after.doc
    require(bytes(after.bin[:len(before.bin)]) == bytes(before.bin),
            "Original logical binary prefix changed")
    for field in ("materials", "images", "textures", "samplers", "skins", "animations"):
        require(a.get(field, []) == b.get(field, []), f"Original {field} changed")
    for field in ("meshes", "accessors", "bufferViews", "nodes"):
        original, derivative = a.get(field, []), b.get(field, [])
        require(original == derivative[:len(original)], f"Original {field} records changed")
    added = b["nodes"][len(a["nodes"]):]
    require(len(added) == len(added_ids) and {n.get("name") for n in added} == {x + "_R2" for x in added_ids},
            "Unexpected appended vehicle nodes")
    require(len(b["meshes"]) == len(a["meshes"]) + len(added_ids), "Unexpected appended meshes")
    require(len(a["scenes"]) == len(b["scenes"]), "Scene count changed")
    old_count = len(a["nodes"])
    visited = set()
    for old, new in zip(a["scenes"], b["scenes"]):
        require({k: v for k, v in old.items() if k != "nodes"} == {k: v for k, v in new.items() if k != "nodes"},
                "Scene metadata changed")
        require(old["nodes"] == new["nodes"][:len(old["nodes"])], "Scene roots changed")
        suffix = new["nodes"][len(old["nodes"]):]
        require(all(old_count <= i < len(b["nodes"]) for i in suffix), "Invalid appended scene root")
        visited.update(suffix)
    require(visited == set(range(old_count, len(b["nodes"]))), "Unreachable appended R2")
    # All top-level records other than those intentionally appended are exact.
    mutable = {"nodes", "meshes", "accessors", "bufferViews", "buffers", "scenes"}
    require({k: v for k, v in a.items() if k not in mutable} == {k: v for k, v in b.items() if k not in mutable},
            "Other original GLB metadata changed")
    require(len(a["buffers"]) == len(b["buffers"]) == 1
            and {k: v for k, v in a["buffers"][0].items() if k != "byteLength"}
            == {k: v for k, v in b["buffers"][0].items() if k != "byteLength"},
            "Buffer metadata changed")
    return {
        "preserved_mesh_nodes": len(a["nodes"]), "preserved_mesh_records": len(a["meshes"]),
        "preserved_accessors": len(a["accessors"]), "preserved_buffer_views": len(a["bufferViews"]),
        "preserved_binary_bytes": len(before.bin), "appended_nodes": len(added),
        "preserved_condition_nodes": sum(n.get("name", "").endswith(("_used", "_damaged", "_maintenance")) for n in a["nodes"]),
        "preserved_skin_records": len(a.get("skins", [])), "preserved_animation_clips": len(a.get("animations", [])),
    }


def material_uv_signature(g: GLB, node: int) -> dict[str, list[str]]:
    by_material = {}
    for p in g.mesh_primitives(node):
        mat = str(p.get("material", -1))
        channels = {k for k in p["attributes"] if k.startswith("TEXCOORD_")}
        require(channels and "TEXCOORD_0" in channels, "Vehicle primitive lacks primary UV")
        by_material.setdefault(mat, set()).update(channels)
    return {mat: sorted(channels) for mat, channels in sorted(by_material.items())}


def verify_role(g: GLB, aid: str) -> dict[str, Any]:
    r0, r1, r2 = (g.mesh_node_id(aid + "_" + x) for x in ("R0", "R1", "R2"))
    require(r0 is not None and r1 is not None and r2 is not None, "Incomplete vehicle tier")
    roles = g.doc["nodes"]
    source_node, far_node = roles[r1], roles[r2]
    require({k: v for k, v in source_node.items() if k not in ("name", "mesh")} ==
            {k: v for k, v in far_node.items() if k not in ("name", "mesh")},
            f"R2 pivot/transform/skin differs: {aid}")
    require("skin" not in far_node, f"Unexpected skin on static cohort role: {aid}")
    q = g.quality(r2)
    require(0 < q["triangles"] <= MAX_R2 and q["degenerate"] == q["bad_skin_vertices"] == q["bad_uv_accessors"] == 0,
            f"R2 triangle/UV/skin geometry invalid: {aid}")
    source_materials, far_materials = material_uv_signature(g, r1), material_uv_signature(g, r2)
    require(source_materials == far_materials, f"R2 material or UV channel coverage changed: {aid}")
    a, b = g.bounds(r1), g.bounds(r2)
    extents_a, extents_b = ([bound[1][i]-bound[0][i] for i in range(3)] for bound in (a, b))
    ratios = [extents_b[i] / max(extents_a[i], 1e-8) for i in range(3)]
    require(all(extents_a[i] <= 0.05 or 0.60 <= ratios[i] <= 1.35 for i in range(3)),
            f"R2 silhouette extent out of safe range: {aid}")
    center_delta = [((b[0][i]+b[1][i])-(a[0][i]+a[1][i]))*.5 for i in range(3)]
    ground_drift = abs(b[0][1]-a[0][1])
    require(ground_drift <= max(0.05, 0.1*extents_a[1]),
            f"R2 ground contact drift outside tolerance: {aid}: {ground_drift:.5f} m")
    require(all(abs(center_delta[i]) <= max(0.10, 0.15*extents_a[i]) for i in range(3)),
            f"R2 bounds center shifted excessively: {aid}")
    return {
        "id": aid, "r0_triangles": g.triangles(r0), "r1_triangles": g.triangles(r1), "r2_triangles": q["triangles"],
        "r2_quality": q, "pivot_transform_preserved": True, "static": True,
        "material_uv_signature": far_materials,
        "r1_bounds_m": a, "r2_bounds_m": b, "extent_ratios": ratios,
        "center_delta_m": center_delta, "ground_contact_drift_m": ground_drift,
    }


def approved_path(approved_root: Path, row: dict[str, Any]) -> Path:
    overlay = row["overlay"]
    path = safe_path(approved_root.resolve(), overlay["derivative_path"], ("assets", "runtime", "v1", "vehicles"))
    verify_file(path, overlay["derivative_sha256"], overlay["bytes"])
    return path


def verify_pack(row: dict[str, Any], approved: Path, future: Path) -> dict[str, Any]:
    manifest, overlay = row["manifest"], row["overlay"]
    verify_file(row["source"], manifest["source_sha256"], manifest["source_bytes"])
    verify_file(approved, overlay["derivative_sha256"], overlay["bytes"])
    original, v1, final = GLB(row["source"]), GLB(approved), GLB(future)
    active = row["active_ids"]
    future_ids = set(row["targets"]) - active
    proof_v1 = verify_prefix(original, v1, active)
    proof_future = verify_prefix(v1, final, future_ids)
    proof_original = verify_prefix(original, final, set(row["targets"]))
    approved_triangles = {m["id"]: m["triangles"] for m in overlay["models"]}
    models = []
    for aid in sorted(row["targets"]):
        t = row["targets"][aid]
        role = verify_role(final, aid)
        require(role["r0_triangles"] == t["r0_triangles"] and role["r1_triangles"] == t["r1_triangles"],
                "Final original near/mid role differs from manifest")
        if aid in active:
            prior = verify_role(v1, aid)
            require(prior == role and role["r2_triangles"] == approved_triangles[aid],
                    "Existing approved V1 R2 was modified")
            role["disposition"] = "approved_v1_r2_reused"
            role["method"] = "existing_pinned_v1_derivative"
        else:
            role["disposition"] = "future_reference_derivative"
            role["method"] = "exact_R1_geometry_copy" if role["r1_triangles"] <= MAX_R2 else "canonical_Blender_decimation"
            if role["method"] == "exact_R1_geometry_copy":
                n1, n2 = final.mesh_node_id(aid+"_R1"), final.mesh_node_id(aid+"_R2")
                require(final.mesh_primitives(n1) == final.mesh_primitives(n2), "Under-budget R1 was unnecessarily modified")
        role["live_carrier_owner"] = aid in LIVE_CARRIERS
        # The live carriers currently use R1 in the actual haul presenter.
        # Merely preparing an R2 never changes the live game.
        role["runtime_promoted"] = False
        models.append(role)
    return {
        "pack_rel_path": manifest["pack_rel_path"], "source_sha256": manifest["source_sha256"],
        "source_bytes": manifest["source_bytes"], "approved_v1_sha256": overlay["derivative_sha256"],
        "approved_v1_bytes": overlay["bytes"], "future_output_filename": future.name,
        "future_output_sha256": sha(future), "future_output_bytes": future.stat().st_size,
        "approved_prefix_proof": proof_v1, "future_prefix_proof": proof_future,
        "original_prefix_proof": proof_original, "models": models,
    }


def build_receipt(contract: dict[str, Any], packages: list[dict[str, Any]]) -> dict[str, Any]:
    models = [m for p in packages for m in p["models"]]
    active = [m for m in models if m["disposition"] == "approved_v1_r2_reused"]
    future = [m for m in models if m["disposition"] == "future_reference_derivative"]
    require(len(models) == 30 and len(active) == 11 and len(future) == 19, "Cohort result coverage changed")
    return {
        "schema": 2, "task_id": "AG-A09-COHORT1-VERIFIED",
        "status": "verified_future_derivatives_not_runtime_promoted",
        "blender_version": BLENDER_VERSION, "r2_triangle_cap": MAX_R2,
        "manifest_sha256": contract["manifest_sha256"],
        "geometry_plan_sha256": contract["geometry_plan_sha256"],
        "geometry_overlay_sha256": contract["geometry_overlay_sha256"],
        "core_manifest_sha256": contract["core_manifest_sha256"],
        "approved_v1_roles_preserved": len(active), "new_future_roles": len(future),
        "exact_under_cap_copies": sum(m["method"] == "exact_R1_geometry_copy" for m in future),
        "canonical_decimations": sum(m["method"] == "canonical_Blender_decimation" for m in future),
        "live_carriers_already_supported": sorted(contract["live_ids"]),
        "active_roster_or_runtime_changes": 0,
        "future_r2_triangle_min": min(m["r2_triangles"] for m in future),
        "future_r2_triangle_max": max(m["r2_triangles"] for m in future),
        "future_r1_triangle_total": sum(m["r1_triangles"] for m in future),
        "future_r2_triangle_total": sum(m["r2_triangles"] for m in future),
        "source_container_bytes": sum(p["source_bytes"] for p in packages),
        "approved_v1_container_bytes": sum(p["approved_v1_bytes"] for p in packages),
        "future_container_bytes": sum(p["future_output_bytes"] for p in packages),
        "failures": 0, "packs": packages,
    }
