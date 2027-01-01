#!/usr/bin/env python3
"""Read-only actual V1 moving geometry audit (generated derivatives required).

The compact virtual city renders fauna R1/R2, not legacy R0; flora uses
authored R1 and only approved R2, never unverified flattened cards.
No source writes, new IDs, or physical-device performance claim.
"""
from __future__ import annotations

import argparse
import json
from pathlib import Path
from statistics import mean

from generate_v1_geometry import source_file
from v1_glb_geometry import GLB, digest
from v1_domestic_geometry import read_domestic_rows,verify_domestic_pack


def require(value, reason):
    if not value:
        raise RuntimeError(reason)


def summary(rows, role):
    n = [r[role]["triangles"] for r in rows if role in r]
    require(n, "No measured role " + role)
    return {"count": len(n), "min": min(n), "max": max(n),
            "mean": round(mean(n), 3), "total": sum(n)}


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--repo-root", type=Path, required=True)
    p.add_argument("--geometry-root", type=Path, required=True)
    p.add_argument("--report", type=Path, required=True)
    args = p.parse_args()
    root, geometry = args.repo_root.resolve(), args.geometry_root.resolve()

    def data(name):
        return json.loads((root / "world_generation" / name).read_text())

    core = data("game/data/v1_core_manifest.json")
    derivatives = {r["repository_path"]: r for r in data("game/data/v1_geometry_overlay.json")["packs"]}
    pack_rows = {r["repository_path"]: r for r in core["packs"]}
    fauna_plan = [r for r in data("game/data/v1_geometry_plan.json")["lods"]
                  if r["path"].startswith("assets/runtime/fauna/")]
    fauna_bindings = data("game/data/animal_animation_bindings.json")["animals"]
    fauna_bindings.update(data("game/data/juvenile_model_bindings.json")["variants"])

    def role(glb, node_name):
        n = glb.mesh_node_id(node_name)
        require(n is not None, "Missing actual mesh " + node_name)
        return {**glb.quality(n), "skinned": "skin" in glb.doc["nodes"][n]}

    def clean(v, cap):
        return (0 < v["triangles"] <= cap and
                v["degenerate"] == v["bad_skin_vertices"] == v["bad_uv_accessors"] == 0)

    fauna = []
    for pack in fauna_plan:
        canonical = pack["path"]
        original = source_file(root, Path(canonical))
        require(digest(original) == pack["sha256"], "Fauna source drift " + canonical)
        source = GLB(original)
        overlay = derivatives.get(canonical)
        actual = geometry / overlay["derivative_path"] if overlay else original
        if overlay:
            require(actual.is_file() and actual.stat().st_size == overlay["bytes"]
                    and digest(actual) == overlay["derivative_sha256"], "Unverified fauna derivative " + canonical)
        glb = GLB(actual)
        require([a.get("name") for a in glb.doc.get("animations", [])] ==
                [a.get("name") for a in source.doc.get("animations", [])], "Fauna clips changed " + canonical)
        ids = list(pack["ids"])
        if canonical.endswith("/Wildlife_Aquatic_002.glb"):
            # Runtime roster V2 revision 1 extension is a separately approved
            # original role in this shared already-staged pack.
            ids.append("FAU-000116")
        for id in ids:
            rec = {"id": id, **{tier: role(glb, id + "_" + tier) for tier in ("R0", "R1", "R2")}}
            require(clean(rec["R1"], 500) and clean(rec["R2"], 150),
                    "Compact runtime fauna budget/geometry invalid " + id)
            require(rec["R1"]["skinned"] == rec["R2"]["skinned"], "Changed far rig " + id)
            # Some static-only original R1s deliberately have no skin; never
            # claim that all animals have close individual animation.
            rec["binding_clips"] = len(fauna_bindings[id].get("native_clips", []))
            require(not rec["R1"]["skinned"] or rec["binding_clips"] > 0,
                    "Missing declared native clips for skinned role " + id)
            fauna.append(rec)
    require(len(fauna) == 96 == len({r["id"] for r in fauna}), "Unexpected actual V1 revision 0–7 fauna coverage")

    domestic=[]
    for pack in read_domestic_rows(root/"world_generation"):
        source=source_file(root,Path(pack["repository_path"]))
        derivative=geometry/pack["derivative_path"]
        require(digest(source)==pack["source_sha256"] and digest(derivative)==pack["derivative_sha256"],"Managed far-art source drift")
        spec=pack["models"][0]
        proof=verify_domestic_pack(GLB(source),GLB(derivative),spec)
        domestic.append(proof)
    # All currently stage-owned managed adults and biological juvenile
    # dependencies must have an actual validated <=150 triangle far role.
    # Keep this separate from native ecological roster totals.
    managed={r["id"] for r in data("game/data/animal_species.json")["records"] if r["management"]=="managed" and r["id"].startswith("PAN-")}
    for id, row in data("game/data/juvenile_model_bindings.json")["variants"].items():
        if row["adult_species_id"] in managed:managed.add(id)
    native_ids={r["id"] for r in fauna}
    admitted_ids={r["id"] for r in domestic}
    require(len(managed)==41 and not native_ids&admitted_ids and managed<=native_ids|admitted_ids and admitted_ids<=managed,
            "Managed far coverage or native/admitted boundary drift")
    citizens = []
    registry = data("game/data/citizen_visual_registry_v1.json")["archetypes"]
    for item in registry:
        row = {"id": item["id"]}
        for tier, budget in (("R0", 2200), ("R1", 650), ("R2", 150)):
            lod = item["lods"][tier]
            path = geometry / lod["repo_path"]
            require(path.is_file() and path.stat().st_size == lod["bytes"] and digest(path) == lod["sha256"],
                    "Citizen derivative drift " + item["id"])
            v = role(GLB(path), lod["visible_mesh"])
            require(clean(v, budget) and v["skinned"] and v["triangles"] == lod["triangles"],
                    "Citizen role invalid " + item["id"] + " " + tier)
            row[tier] = v
        citizens.append(row)
    require(len(citizens) == 26 == len({r["id"] for r in citizens}), "Unexpected active citizen coverage")

    bindings = data("data/vegetation_motion_bindings.json")
    allowed = set(data("data/vegetation_lod_policy.json")["low_far_ids"])
    mobile_canopy = {r["id"]: (path,r) for path,pack in derivatives.items() for r in pack["models"] if r.get("mobile_canopy") is True}
    require(not set(mobile_canopy)&allowed, "Canopy admission must not replace an original approved tier")
    flora = []
    packs = {}
    growth = []
    for item in core["natural_support"]:
        id, canonical = item["id"], item["repository_path"]
        if id not in bindings:
            continue  # static terrain/resource-support props are not moving plants
        if canonical not in packs:
            path = source_file(root, Path(canonical))
            require(path.stat().st_size == pack_rows[canonical]["bytes"] and
                    digest(path) == pack_rows[canonical]["sha256"], "Natural pack drift " + canonical)
            packs[canonical] = GLB(path)
        glb = packs[canonical]
        row = {"id": id, "kind": bindings[id]["kind"], "R1": role(glb, id + "_R1")}
        require(clean(row["R1"], 300), "Actual compact plant R1 regression " + id)
        if id in allowed:
            row["R2"] = role(glb, id + "_R2")
            require(clean(row["R2"], 200), "Approved plant R2 regression " + id)
        elif id in mobile_canopy:
            path,spec=mobile_canopy[id]
            require(path==canonical and spec["node"]==id+"_R2_mobile_v1","Canopy role path mismatch "+id)
            derivative=derivatives[path]
            actual=geometry/derivative["derivative_path"]
            require(actual.is_file() and actual.stat().st_size==derivative["bytes"] and digest(actual)==derivative["derivative_sha256"],"Canopy derivative drift "+id)
            row["R2"]=role(GLB(actual),spec["node"])
            require(clean(row["R2"],200) and row["R2"]["triangles"]==spec["triangles"] and row["R2"]["triangles"]<=row["R1"]["triangles"]*.75,"Versioned active plant R2 regression "+id)
        flora.append(row)
        for state in bindings[id]["states"]:
            v = role(glb, id + "_" + state)
            require(0 < v["triangles"] <= 324, "Authored growth geometry regression " + id + " " + state)
            growth.append({"id": id, "state": state, "geometry": v})
    require(len(flora) == 293 and len(packs) == 29 and len(allowed) == 100
            and len([r for r in flora if "R2" in r]) == len(allowed)+len(mobile_canopy) and len(growth) == 945,
            "Unexpected moving vegetation coverage")
    report = {
        "scope": "Actual geometry before texture staging; no physical-device performance claim",
        "fauna": {tier: summary(fauna, tier) for tier in ("R0", "R1", "R2")},
        "search_only_managed_far":domestic,
        "managed_far_roles":len(managed),
        "native_managed_far_roles":len(managed&native_ids),
        "search_only_managed_far_roles":len(admitted_ids),
        "managed_unadmitted_far_roles":sorted(managed-native_ids-admitted_ids),
        "fauna_r1_skinned": sum(r["R1"]["skinned"] for r in fauna),
        "fauna_legacy_r0_degenerate": sum(r["R0"]["degenerate"] for r in fauna),
        "citizens": {tier: summary(citizens, tier) for tier in ("R0", "R1", "R2")},
        "flora": {tier: summary(flora, tier) for tier in ("R1", "R2")},
        "growth_roles": len(growth), "growth_min": min(r["geometry"]["triangles"] for r in growth),
        "growth_max": max(r["geometry"]["triangles"] for r in growth), "flora_packs": len(packs),
    }
    args.report.write_text(json.dumps({**report, "fauna_rows": fauna, "citizen_rows": citizens,
                                       "flora_rows": flora, "growth_rows": growth}, indent=2) + "\n")
    print("V1_MOVING_GEOMETRY_AUDIT", json.dumps(report, sort_keys=True))


if __name__ == "__main__":
    main()
