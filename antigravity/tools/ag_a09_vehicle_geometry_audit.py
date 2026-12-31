#!/usr/bin/env python3
"""AG-A09: Read-only vehicle geometry, R2 coverage & pooling audit.

Scans all 139 registered VEH-* profiles and all .glb packs under assets/runtime/vehicles/
to report:
- Exact R0 / R1 / R2 / state mesh coverage per VEH-* ID
- Triangle counts from binary glTF 2.0 index/position buffers
- Vehicle R2 <= 200 budget check and missing R2 list
- Material & texture pooling per pack
- Static vs Motion pack breakdown

Read-only: preserves all original GLB/Blend assets.
"""

from __future__ import annotations

import argparse
import json
import re
import struct
import sys
from collections import Counter, defaultdict
from pathlib import Path
from typing import Any

GLB_MAGIC = 0x46546C67
GLB_CHUNK_JSON = 0x4E4F534A
GLB_CHUNK_BIN = 0x004E4942
VEHICLE_R2_BUDGET = 200
MESH_ID_RE = re.compile(r"^(VEH-\d{6})_(R[012]|used|damaged|maintenance)\b")

COMP_SZ = {5120: 1, 5121: 1, 5122: 2, 5123: 2, 5125: 4, 5126: 4}


def parse_glb_mesh_tris(path: Path) -> dict[str, Any]:
    data = path.read_bytes()
    if len(data) < 20:
        raise ValueError(f"{path.name}: GLB too small")
    magic, version, total_len = struct.unpack_from("<III", data, 0)
    if magic != GLB_MAGIC or version != 2 or total_len != len(data):
        raise ValueError(f"{path.name}: invalid GLB header")
    j_len, j_type = struct.unpack_from("<II", data, 12)
    if j_type != GLB_CHUNK_JSON:
        raise ValueError(f"{path.name}: first chunk not JSON")
    gltf = json.loads(data[20 : 20 + j_len].decode("utf-8"))
    accessors = gltf.get("accessors") or []

    mesh_tris: dict[str, int] = {}
    for m in gltf.get("meshes") or []:
        mname = str(m.get("name", ""))
        tris = 0
        for prim in m.get("primitives") or []:
            if prim.get("mode", 4) != 4:
                continue
            if "indices" in prim:
                tris += int(accessors[prim["indices"]]["count"]) // 3
            elif "POSITION" in (prim.get("attributes") or {}):
                tris += int(accessors[prim["attributes"]["POSITION"]]["count"]) // 3
        mesh_tris[mname] = tris

    return {
        "bytes": len(data),
        "materials": len(gltf.get("materials") or []),
        "textures": len(gltf.get("textures") or []),
        "images": len(gltf.get("images") or []),
        "animations": len(gltf.get("animations") or []),
        "skins": len(gltf.get("skins") or []),
        "mesh_count": len(mesh_tris),
        "mesh_tris": mesh_tris,
    }


def build_report(repo_root: Path) -> dict[str, Any]:
    veh_prof_path = repo_root / "world_generation/game/data/asset_profiles/VEH.json"
    veh_records = json.loads(veh_prof_path.read_text(encoding="utf-8")).get("records", {}) if veh_prof_path.exists() else {}
    veh_dir = repo_root / "assets/runtime/vehicles"

    packs: dict[str, Any] = {}
    by_id_tiers: dict[str, dict[str, int]] = defaultdict(dict)
    by_id_states: dict[str, list[str]] = defaultdict(list)
    by_id_pack: dict[str, list[str]] = defaultdict(list)

    scan_dirs = [repo_root / "assets/runtime/vehicles", repo_root / "assets/runtime/transport"]
    glb_files = sorted(
        glb
        for d in scan_dirs
        if d.exists()
        for glb in d.glob("*.glb")
    )

    for glb in glb_files:
        info = parse_glb_mesh_tris(glb)
        is_motion = "_Motion_" in glb.name
        rel_name = glb.relative_to(repo_root / "assets/runtime").as_posix()
        packs[rel_name] = {
            "kind": "motion" if is_motion else "static",
            "bytes": info["bytes"],
            "materials": info["materials"],
            "textures": info["textures"],
            "images": info["images"],
            "animations": info["animations"],
            "skins": info["skins"],
            "mesh_count": info["mesh_count"],
        }
        if is_motion:
            continue
        for mname, tris in info["mesh_tris"].items():
            m = MESH_ID_RE.match(mname)
            if not m:
                continue
            vid, tag = m.group(1), m.group(2)
            if rel_name not in by_id_pack[vid]:
                by_id_pack[vid].append(rel_name)
            if tag in ("R0", "R1", "R2"):
                by_id_tiers[vid][tag] = tris
            else:
                if tag not in by_id_states[vid]:
                    by_id_states[vid].append(tag)

    registered_ids = sorted(veh_records.keys())
    all_ids = sorted(set(registered_ids) | set(by_id_tiers.keys()))

    missing_r0: list[str] = []
    missing_r1: list[str] = []
    missing_r2: list[str] = []
    r2_over_budget: list[dict[str, Any]] = []
    tri_stats: dict[str, list[int]] = {"R0": [], "R1": [], "R2": []}

    vehicles_out: dict[str, Any] = {}
    for vid in all_ids:
        tiers = by_id_tiers.get(vid, {})
        if "R0" not in tiers:
            missing_r0.append(vid)
        else:
            tri_stats["R0"].append(tiers["R0"])
        if "R1" not in tiers:
            missing_r1.append(vid)
        else:
            tri_stats["R1"].append(tiers["R1"])
        if "R2" not in tiers:
            missing_r2.append(vid)
        else:
            tri_stats["R2"].append(tiers["R2"])
            if tiers["R2"] > VEHICLE_R2_BUDGET:
                r2_over_budget.append({"id": vid, "r2_triangles": tiers["R2"], "budget": VEHICLE_R2_BUDGET})

        vehicles_out[vid] = {
            "in_veh_profile": vid in veh_records,
            "packs": sorted(by_id_pack.get(vid, [])),
            "tiers": tiers,
            "states": sorted(by_id_states.get(vid, [])),
        }

    tri_ranges = {
        t: {"min": min(vals), "max": max(vals), "count": len(vals)} if vals else {"count": 0}
        for t, vals in tri_stats.items()
    }

    static_packs = [p for p in packs.values() if p["kind"] == "static"]
    motion_packs = [p for p in packs.values() if p["kind"] == "motion"]

    return {
        "schema": 1,
        "task_id": "AG-A09",
        "scope": "read_only_vehicle_geometry_audit",
        "r2_budget": VEHICLE_R2_BUDGET,
        "registered_veh_count": len(registered_ids),
        "total_ids_seen": len(all_ids),
        "static_pack_count": len(static_packs),
        "motion_pack_count": len(motion_packs),
        "total_glb_bytes": sum(p["bytes"] for p in packs.values()),
        "max_materials_per_static_pack": max((p["materials"] for p in static_packs), default=0),
        "max_textures_per_static_pack": max((p["textures"] for p in static_packs), default=0),
        "missing_r0_count": len(missing_r0),
        "missing_r1_count": len(missing_r1),
        "missing_r2_count": len(missing_r2),
        "r2_over_budget_count": len(r2_over_budget),
        "missing_r2_ids": missing_r2,
        "r2_over_budget": r2_over_budget,
        "triangle_ranges": tri_ranges,
        "packs": packs,
        "vehicles": vehicles_out,
    }


def render_markdown(report: dict[str, Any]) -> str:
    lines = [
        "# AG-A09 — Vehicle Geometry, R2 Coverage & Pooling Audit",
        "",
        f"- **Registered `VEH-*` profiles:** `{report['registered_veh_count']}` (`total_ids_seen={report['total_ids_seen']}`)",
        f"- **GLB packs:** `{report['static_pack_count']}` static + `{report['motion_pack_count']}` motion (`{report['total_glb_bytes']:,}` bytes total)",
        f"- **Pooling:** max `{report['max_materials_per_static_pack']}` material / `{report['max_textures_per_static_pack']}` texture per static pack",
        f"- **Missing tiers:** `R0={report['missing_r0_count']}`, `R1={report['missing_r1_count']}`, `R2={report['missing_r2_count']}`",
        f"- **R2 over budget (`<= {report['r2_budget']}`):** `{report['r2_over_budget_count']}`",
        f"- **Triangle ranges:** `{report['triangle_ranges']}`",
        "",
        "## Vehicle Packs",
        "",
        "| Pack | Kind | Bytes | Meshes | Materials | Textures | Animations |",
        "|---|---|---:|---:|---:|---:|---:|",
    ]
    for name, p in report["packs"].items():
        lines.append(
            f"| `{name}` | {p['kind']} | {p['bytes']:,} | {p['mesh_count']} | {p['materials']} | {p['textures']} | {p['animations']} |"
        )
    return "\n".join(lines) + "\n"


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description="AG-A09 vehicle geometry audit")
    parser.add_argument("--repo-root", type=Path, default=Path("."))
    parser.add_argument("--out-dir", type=Path, default=Path("antigravity/audits/AG-A09"))
    args = parser.parse_args(argv)

    repo_root = args.repo_root.resolve()
    out_dir = args.out_dir if args.out_dir.is_absolute() else (repo_root / args.out_dir)
    out_dir.mkdir(parents=True, exist_ok=True)

    rep = build_report(repo_root)
    (out_dir / "vehicle_geometry_audit.json").write_text(
        json.dumps(rep, indent=2, sort_keys=True) + "\n", encoding="utf-8"
    )
    (out_dir / "vehicle_geometry_audit.md").write_text(render_markdown(rep), encoding="utf-8")

    print(
        f"AG-A09 veh={rep['registered_veh_count']} packs={rep['static_pack_count']}+{rep['motion_pack_count']} "
        f"missing_r0={rep['missing_r0_count']} missing_r1={rep['missing_r1_count']} missing_r2={rep['missing_r2_count']} "
        f"r2_over={rep['r2_over_budget_count']}"
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())
