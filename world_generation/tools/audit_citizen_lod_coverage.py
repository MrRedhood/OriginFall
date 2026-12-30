#!/usr/bin/env python3
"""Measure actual citizen GLB tiers, separating V1 admission from legacy content.

Run after generating V1 geometry, with original registry packs checked out.
The V1 roster must satisfy all three target ranges. Legacy outliers and missing
tiers are reported, not silently removed or counted as optimized.
"""
from __future__ import annotations

import argparse
from collections import Counter
import hashlib
import json
from pathlib import Path
from statistics import mean

from v1_glb_geometry import GLB

DATA = Path("world_generation/game/data")
BUDGETS = {"R0": (1500, 2200), "R1": (400, 600), "R2": (120, 250)}


def require(condition, message):
    if not condition:
        raise ValueError(message)


def load_rows(path, key):
    rows = json.loads(path.read_text())[key]
    by_id = {r["id"]: r for r in rows}
    require(len(by_id) == len(rows), f"Duplicate registry ID: {path}")
    return by_id


def mesh_nodes(glb, lod):
    # Single skinned visible mesh in modern dual-tier human GLBs. Older
    # species packs have an actor root whose descendants contain the mesh.
    if "visible_mesh" in lod:
        n = glb.mesh_node_id(lod["visible_mesh"])
        require(n is not None, f"Missing visible tier {lod['visible_mesh']}")
        return [n]
    n = glb.node_id(lod["node"])
    require(n is not None, f"Missing actor root {lod['node']}")
    pending = [n]
    visited = set()
    meshes = []
    while pending:
        n = pending.pop()
        require(n not in visited, f"Repeated node in actor subtree {lod['node']}")
        visited.add(n)
        node = glb.doc["nodes"][n]
        if "mesh" in node:
            meshes.append(n)
        pending.extend(node.get("children", []))
    require(meshes, f"Empty actor subtree {lod['node']}")
    return meshes


def inspect(root, rows):
    packs = {}
    output = []
    for id, row in sorted(rows.items()):
        results = {}
        for tier, lod in sorted(row["lods"].items()):
            require(tier in BUDGETS, f"Unknown tier {tier} for {id}")
            relative = Path(lod["repo_path"])
            path = (root / relative).resolve()
            require(path.is_relative_to(root) and relative.parts[:3] == ("assets", "runtime", "citizens") and path.suffix == ".glb", f"Invalid path {relative}")
            if path not in packs:
                require(path.is_file(), f"Missing registered pack {relative}")
                with path.open("rb") as f:
                    sha = hashlib.file_digest(f, "sha256").hexdigest()
                packs[path] = (GLB(path), sha, path.stat().st_size)
            glb, sha, size = packs[path]
            require(sha == lod["sha256"] and size == lod["bytes"], f"Integrity mismatch {relative}")
            metrics = Counter()
            skinned = 0
            mesh_count = 0
            missing_uv = 0
            for node in mesh_nodes(glb, lod):
                mesh_count += 1
                skinned += int("skin" in glb.doc["nodes"][node])
                metrics.update(glb.quality(node))
                for primitive in glb.mesh_primitives(node):
                    if "TEXCOORD_0" not in primitive["attributes"]:
                        missing_uv += 1
            require(metrics["triangles"] == lod["triangles"], f"Geometry differs from registered triangle count {id} {tier}")
            low, high = BUDGETS[tier]
            results[tier] = {
                **metrics, "skinned_meshes": skinned, "mesh_count": mesh_count,
                "missing_uv_primitives": missing_uv,
                "within_target": low <= metrics["triangles"] <= high,
            }
        output.append({
            "id": id, "species_id": row["species_id"],
            "tiers_present": sorted(results), "tiers": results,
        })
    return output, {"unique_packs": len(packs), "container_bytes": sum(p[2] for p in packs.values())}


def summarize(rows):
    output = {"archetypes": len(rows), "tiers": {}}
    for tier, (low, high) in BUDGETS.items():
        present = [(r["id"], r["tiers"][tier]) for r in rows if tier in r["tiers"]]
        values = [x["triangles"] for _, x in present]
        output["tiers"][tier] = {
            "present": len(values), "missing": len(rows) - len(values),
            "min": min(values, default=None), "max": max(values, default=None),
            "mean": mean(values) if values else None, "total": sum(values),
            "above_target": sum(x > high for x in values), "below_target": sum(x < low for x in values),
            "outlier_ids": [id for id, x in present if not x["within_target"]],
            "degenerate_triangles": sum(x["degenerate"] for _, x in present),
            "invalid_skin_vertices": sum(x["bad_skin_vertices"] for _, x in present),
            "invalid_uv_accessors": sum(x["bad_uv_accessors"] for _, x in present),
            "missing_uv_primitives": sum(x["missing_uv_primitives"] for _, x in present),
            "unskinned_archetypes": sum(x["skinned_meshes"] == 0 for _, x in present),
        }
    return output


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--repo-root", type=Path, required=True)
    parser.add_argument("--geometry-root", type=Path, required=True)
    parser.add_argument("--report", type=Path, required=True)
    parser.add_argument("--source-commit", required=True)
    args = parser.parse_args()
    root, geometry = args.repo_root.resolve(), args.geometry_root.resolve()
    source = load_rows(root / DATA / "citizen_visual_registry.json", "archetypes")
    v1 = load_rows(geometry / DATA / "citizen_visual_registry_v1.json", "archetypes")
    checked_v1 = load_rows(root / DATA / "citizen_visual_registry_v1.json", "archetypes")
    roster = load_rows(root / DATA / "v1_core_manifest.json", "citizens")
    require(v1 == checked_v1, "Generated V1 registry differs from checked expected registry")
    require(set(roster) == set(v1) <= set(source), "V1 citizen coverage differs from the active core roster")
    raw, pack_stats = inspect(root, source)
    current, mobile_stats = inspect(geometry, v1)
    for row in current:
        require(set(row["tiers"]) == set(BUDGETS), f"Missing V1 tier {row['id']}")
        for tier, metrics in row["tiers"].items():
            require(metrics["within_target"], f"V1 triangle budget exceeded {row['id']} {tier}")
            require(metrics["skinned_meshes"] == metrics["mesh_count"] and not any(metrics[k] for k in ("bad_skin_vertices", "bad_uv_accessors", "missing_uv_primitives", "degenerate")), f"V1 invalid skin, UV, or triangle {row['id']} {tier}")

    report = {
        "schema": 1, "source_commit": args.source_commit, "v1_result": "pass",
        "budget_ranges": BUDGETS,
        "definitions": {
            "v1": "Current approved V1 roster; measured from regenerated derivative GLBs",
            "legacy": "All original registered GLBs (availability in legacy/integrated staging, not a claim all loaded in RAM)",
            "non_v1": "Original registered archetypes not admitted to the optimized V1 roster; not optimized merely because archived from V1",
        },
        "source": {**summarize(raw), **pack_stats},
        "source_v1_predecessors": summarize([r for r in raw if r["id"] in v1]),
        "source_non_v1": summarize([r for r in raw if r["id"] not in v1]),
        "v1": {**summarize(current), **mobile_stats},
        "source_records": raw, "v1_records": current,
    }
    args.report.parent.mkdir(parents=True, exist_ok=True)
    args.report.write_text(json.dumps(report, indent=2, sort_keys=True) + "\n")
    print(f"CITIZEN_LOD_COVERAGE source={len(raw)} v1={len(current)} non_v1={len(raw)-len(current)}")
    for name in ("source", "source_non_v1", "v1"):
        print(name, json.dumps({
            tier: {k: v for k, v in metrics.items() if k != "outlier_ids"}
            for tier, metrics in report[name]["tiers"].items()
        }, sort_keys=True))


if __name__ == "__main__":
    main()
