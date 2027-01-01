#!/usr/bin/env python3
"""Generate and verify AG-A08's exact canopy cohort in an isolated directory.

Source and proposal identity are pinned to the original cohort2 and primary
flora reconciliation. Use the already tested Blender static tree primitive
graft and verification logic (including exact source Binary prefix, material,
UV, hierarchy, topology and bounds guards). Never modify a canonical asset,
runtime roster, or live policy.
"""
from __future__ import annotations

import argparse
import hashlib
import json
import shutil
import sys
import tempfile
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from ag_a08_flora_cohort2_manifest import build_cohort2_manifest
from ag_flora_tree_future_r2 import GLB, digest, need, signature, verify_pack

PROPOSAL = "antigravity/modules/AG-A08/flora_canopy_cohort2_manifest.json"
AUDIT = "antigravity/modules/AG-A09/flora_primary_lod_reconciliation.json"
RECEIPT = "antigravity/modules/AG-A08/flora_canopy_cohort2_receipt.json"
ROOT = Path(__file__).resolve().parents[2]


def read_source(root):
    proposal = json.loads((root / PROPOSAL).read_text())
    need(proposal == build_cohort2_manifest(root), "Exact submitted AG-A08 proposal")
    need(proposal["total_targets"] == 39 and proposal["total_packs"] == 8,
         "Canopy proposal scope")
    previous = json.loads((root / AUDIT).read_text())
    rec = {r["id"]: r for r in previous["rows"]}
    need(len(rec) == len(previous["rows"]) == 271, "Primary flora reconciliation")
    core = json.loads((root / "world_generation/game/data/v1_core_manifest.json").read_text())
    core_rows = {r["id"]: r for r in core["natural_support"]}
    bindings = json.loads((root / "world_generation/data/vegetation_motion_bindings.json").read_text())
    allowed = set(json.loads((root / "world_generation/data/vegetation_lod_policy.json").read_text())["low_far_ids"])
    packs = {}
    chosen = set()
    for spec in proposal["packs"]:
        p = spec["source_path"]
        source = root / p
        need(source.resolve().is_relative_to(root) and not source.is_symlink(), "Canonical source path")
        pins = {k: spec["source_pins"][k] for k in ("bytes", "sha256", "git_blob")}
        raw = source.read_bytes()
        need(len(raw) == pins["bytes"] and digest(source) == pins["sha256"] and
             hashlib.sha1(b"blob " + str(len(raw)).encode() + b"\0" + raw).hexdigest() == pins["git_blob"], "Source byte and canonical blob proof")
        g = GLB(source)
        need(not g.doc.get("skins") and not g.doc.get("animations"), "Only static authored canopy geometry")
        item = {"path": source, "pins": pins, "g": g, "rows": []}
        need(spec["output_filename"] == source.name and spec["target_count"] == len(spec["roles"]), "Pack identity")
        for role in spec["roles"]:
            id = role["id"]
            row = rec[id]
            need(id not in chosen and id not in allowed and not row["approved_far"] and not row["future_selected"],
                 "No active/or prior cohort ID may be replaced")
            chosen.add(id)
            need(row["source_path"] == p == core_rows[id]["repository_path"] and row["binding"] == bindings[id] and
                 row["binding"]["kind"] in ("tree", "palm"), "Exact actual canopy binding")
            nodes = {t: g.mesh_node_id(id + "_" + t) for t in ("R0", "R1", "R2")}
            need(all(n is not None for n in nodes.values()) and g.mesh_node_id(role["target_r2_node"]) is None,
                 "Preserve original tiers and add only new versioned node")
            for t, n in nodes.items():
                old = row["tiers"][t]
                need(g.triangles(n) == old["triangles"] and g.quality(n) == old["quality"] and
                     [list(x) for x in g.bounds(n)] == old["bounds"] and
                     [x.get("material", -1) for x in g.mesh_primitives(n)] == old["materials"], "Actual source matches pinned reconciliation")
            n = nodes["R1"]
            need("skin" not in g.doc["nodes"][n] and not g.doc["nodes"][n].get("children"), "No invented skin/hierarchy")
            signature(g, n)
            need(role["r1_triangles"] == g.triangles(n) and role["current_r2_triangles"] == g.triangles(nodes["R2"]) and
                 role["max_r2_triangles"] == min(200, int(g.triangles(n) * .75)), "Submitted per-role geometry cap")
            item["rows"].append(row)
        packs[p] = item
    need(len(chosen) == 39, "Exact unique cohort disposition")
    return packs, chosen


def report(root, reports, blocked, chosen):
    used = {r["id"] for p in reports for r in p["roles"]}
    need(len(used) == sum(len(p["roles"]) for p in reports) and len({p["source_path"] for p in reports}) == len(reports)
         and used | set(blocked) == chosen and not used & set(blocked), "Exact cohort disposition")
    return {
        "schema": 1, "task_id": "AG-A08-CANOPY-COHORT2-VERIFIED",
        "blender_version": "4.3.2", "triangle_cap": 200,
        "future_only": True, "live_promotions": 0,
        "proposal_sha256": digest(root / PROPOSAL),
        "source_manifest_sha256": digest(root / AUDIT),
        "verified_count": len(used), "blocked": blocked,
        "r1_triangles": sum(r["original_r1_triangles"] for p in reports for r in p["roles"]),
        "future_r2_triangles": sum(r["r2_triangles"] for p in reports for r in p["roles"]),
        "packs": reports,
    }


def generate(root, out, check_expected):
    import bpy
    from optimize_v1_lods_blender import clean_scene, source_mesh, simplify, mesh_primitives

    need(tuple(bpy.app.version)[:3] == (4, 3, 2), "Pinned Blender 4.3.2")
    packs, chosen = read_source(root)
    reports = []
    blocked = {}
    with tempfile.TemporaryDirectory(prefix="ag-canopy-c2-") as tmp:
        temp = Path(tmp)
        for item in packs.values():
            accepted = []
            path = temp / item["path"].name
            for row in item["rows"]:
                id = row["id"]
                g = GLB(path if accepted else item["path"])
                n = g.mesh_node_id(id + "_R1")
                try:
                    clean_scene()
                    obj, data, joints, uv, kd, weights, col = source_mesh(g, n)
                    need(joints == 0, "Never synthesize a skin")
                    mesh, _, _ = simplify(obj, min(200, int(row["tiers"]["R1"]["triangles"] * .75)))
                    prims, repaired, _ = mesh_primitives(g, mesh, data, joints, uv, kd, weights, col)
                    bpy.data.meshes.remove(mesh)
                    need(repaired == 0, "Unexpected skin repair")
                    i = g.append_lod_node(n, id + "_R2_mobile_v1", prims)
                    extras = dict(g.doc["nodes"][n].get("extras", {}))
                    extras.update(lod="R2_mobile_v1", source_node=id + "_R1",
                                  future_reference_only=True, static_far_only=True)
                    g.doc["nodes"][i]["extras"] = extras
                    candidate = temp / ("candidate_" + path.name)
                    g.save(candidate)
                    verify_pack(item, candidate, accepted + [row])
                    candidate.replace(path)
                    accepted.append(row)
                    print("AG_CANOPY_C2_ACCEPTED", id, flush=True)
                except Exception as exc:
                    blocked[id] = str(exc)
                    print("AG_CANOPY_C2_BLOCKED", id, str(exc), flush=True)
            if accepted:
                reports.append(verify_pack(item, path, accepted))
        result = report(root, reports, blocked, chosen)
        encoded = json.dumps(result, indent=2, sort_keys=True) + "\n"
        if check_expected:
            need(encoded == (root / RECEIPT).read_text(), "Exact checked receipt")
        (temp / "receipt.json").write_text(encoded)
        out.mkdir(parents=True, exist_ok=True)
        for p in temp.iterdir():
            if p.name.startswith("candidate_"):
                continue
            dest = out / p.name
            need(not dest.exists() or digest(dest) == digest(p), "Existing derivative conflict")
            if not dest.exists():
                shutil.copyfile(p, dest)
    print("AG_CANOPY_C2_VERIFIED", result["verified_count"], "blocked", len(blocked), "live_promotions", 0)


def verify(root, out, check_expected):
    packs, chosen = read_source(root)
    r = json.loads((out / "receipt.json").read_text())
    reports = []
    for p in r["packs"]:
        item = packs[p["source_path"]]
        need(p["output_filename"] == item["path"].name, "Exact derivative filename")
        ids = {x["id"] for x in p["roles"]}
        rows = [x for x in item["rows"] if x["id"] in ids]
        reports.append(verify_pack(item, out / p["output_filename"], rows))
    need(report(root, reports, r["blocked"], chosen) == r, "Full canonical binary receipt mismatch")
    if check_expected:
        need(r == json.loads((root / RECEIPT).read_text()), "Checked receipt mismatch")
    print("AG_CANOPY_C2_BINARY_QA", r["verified_count"], "blocked", len(r["blocked"]), "failures", 0)


if __name__ == "__main__":
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--repo-root", type=Path, default=ROOT)
    p.add_argument("--out-dir", required=True, type=Path)
    p.add_argument("--verify", action="store_true")
    p.add_argument("--check-expected", action="store_true")
    a = p.parse_args(sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else None)
    root, out = a.repo_root.resolve(), a.out_dir.resolve()
    need(not out.is_relative_to(root) and not root.is_relative_to(out), "Isolated output only")
    if a.verify:
        verify(root, out, a.check_expected)
    else:
        generate(root, out, a.check_expected)
