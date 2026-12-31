#!/usr/bin/env python3
"""AG-A07: Read-only citizen/person archetype LOD & geometry audit.

Audits:
- world_generation/game/data/citizen_visual_registry.json (historical full set)
- world_generation/game/data/citizen_visual_registry_v1.json (active V1 set)

Directly parses glTF 2.0 binary chunks of every referenced GLB to verify:
- File existence and SHA-256 match against registry
- Actual triangle counts per named mesh/LOD vs declared counts and budget:
    R0 <= 2200, R1 <= 650, R2 <= 150
- Missing LOD tiers (e.g. R2 absent in non-V1 source archetypes)
- Presence of TEXCOORD_0 (UV), JOINTS_0, and WEIGHTS_0 attributes on primitives
- Non-normalized / invalid skin weights (sum != 1.0 tolerance 1e-2)
- Degenerate triangles (duplicate vertex indices or zero area < 1e-12)
- Stage/sex/species/variant coverage counts

Preserves all original assets (read-only).
"""

from __future__ import annotations

import argparse
import hashlib
import json
import math
import struct
import sys
from collections import Counter
from pathlib import Path
from typing import Any

GLB_MAGIC = 0x46546C67
GLB_CHUNK_JSON = 0x4E4F534A
GLB_CHUNK_BIN = 0x004E4942

LOD_BUDGETS = {"R0": 2200, "R1": 650, "R2": 150}

COMPONENT_FMT = {
    5120: ("b", 1),
    5121: ("B", 1),
    5122: ("h", 2),
    5123: ("H", 2),
    5125: ("I", 4),
    5126: ("f", 4),
}

TYPE_COUNT = {
    "SCALAR": 1,
    "VEC2": 2,
    "VEC3": 3,
    "VEC4": 4,
    "MAT2": 4,
    "MAT3": 9,
    "MAT4": 16,
}


def sha256_file(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as fh:
        for block in iter(lambda: fh.read(1024 * 1024), b""):
            h.update(block)
    return h.hexdigest()


def parse_glb_full(path: Path) -> tuple[dict[str, Any], bytes]:
    data = path.read_bytes()
    if len(data) < 20:
        raise ValueError("GLB too small")
    magic, version, total_len = struct.unpack_from("<III", data, 0)
    if magic != GLB_MAGIC or version != 2 or total_len != len(data):
        raise ValueError("Invalid GLB header")
    j_len, j_type = struct.unpack_from("<II", data, 12)
    if j_type != GLB_CHUNK_JSON:
        raise ValueError("First chunk not JSON")
    gltf = json.loads(data[20 : 20 + j_len].decode("utf-8"))
    offset = 20 + j_len
    bin_bytes = b""
    if offset + 8 <= len(data):
        b_len, b_type = struct.unpack_from("<II", data, offset)
        if b_type == GLB_CHUNK_BIN:
            bin_bytes = data[offset + 8 : offset + 8 + b_len]
    return gltf, bin_bytes


def read_accessor(gltf: dict[str, Any], bin_bytes: bytes, accessor_idx: int) -> list[tuple[Any, ...]]:
    acc = gltf["accessors"][accessor_idx]
    bv = gltf["bufferViews"][acc["bufferView"]]
    fmt_char, comp_sz = COMPONENT_FMT[acc["componentType"]]
    num_comp = TYPE_COUNT[acc["type"]]
    count = acc["count"]
    elem_sz = comp_sz * num_comp
    stride = bv.get("byteStride") or elem_sz
    base = bv.get("byteOffset", 0) + acc.get("byteOffset", 0)
    s_fmt = "<" + (fmt_char * num_comp)
    out = []
    for i in range(count):
        out.append(struct.unpack_from(s_fmt, bin_bytes, base + i * stride))
    return out


def inspect_mesh_geometry(gltf: dict[str, Any], bin_bytes: bytes, mesh_obj: dict[str, Any]) -> dict[str, Any]:
    tris = 0
    degenerate = 0
    missing_uv = 0
    missing_skin = 0
    bad_weights = 0
    joints_seen: set[int] = set()

    for prim in mesh_obj.get("primitives") or []:
        mode = prim.get("mode", 4)
        if mode != 4:
            continue
        attrs = prim.get("attributes") or {}
        if "TEXCOORD_0" not in attrs:
            missing_uv += 1
        if "JOINTS_0" not in attrs or "WEIGHTS_0" not in attrs:
            missing_skin += 1
        else:
            joints = read_accessor(gltf, bin_bytes, attrs["JOINTS_0"])
            weights = read_accessor(gltf, bin_bytes, attrs["WEIGHTS_0"])
            for j_vec, w_vec in zip(joints, weights):
                w_sum = sum(w_vec)
                if not math.isfinite(w_sum) or abs(w_sum - 1.0) > 0.02:
                    bad_weights += 1
                for j, w in zip(j_vec, w_vec):
                    if w > 0:
                        joints_seen.add(int(j))

        positions = read_accessor(gltf, bin_bytes, attrs["POSITION"]) if "POSITION" in attrs else []
        if "indices" in prim:
            raw_idx = read_accessor(gltf, bin_bytes, prim["indices"])
            indices = [int(x[0]) for x in raw_idx]
        else:
            indices = list(range(len(positions)))

        prim_tris = len(indices) // 3
        tris += prim_tris
        if positions:
            for t in range(prim_tris):
                i0, i1, i2 = indices[t * 3], indices[t * 3 + 1], indices[t * 3 + 2]
                if i0 == i1 or i1 == i2 or i0 == i2:
                    degenerate += 1
                    continue
                p0, p1, p2 = positions[i0], positions[i1], positions[i2]
                ux, uy, uz = p1[0] - p0[0], p1[1] - p0[1], p1[2] - p0[2]
                vx, vy, vz = p2[0] - p0[0], p2[1] - p0[1], p2[2] - p0[2]
                cx = uy * vz - uz * vy
                cy = uz * vx - ux * vz
                cz = ux * vy - uy * vx
                area_sq = cx * cx + cy * cy + cz * cz
                if area_sq < 1e-12:
                    degenerate += 1

    return {
        "triangles": tris,
        "degenerate_triangles": degenerate,
        "primitives_missing_uv": missing_uv,
        "primitives_missing_skin": missing_skin,
        "invalid_skin_weights": bad_weights,
        "unique_active_joints": len(joints_seen),
    }


def _find_mesh_by_name(gltf: dict[str, Any], name: str) -> dict[str, Any] | None:
    meshes = gltf.get("meshes") or []
    nodes = gltf.get("nodes") or []
    for m in meshes:
        if m.get("name") == name:
            return m
    for n in nodes:
        if n.get("name") == name:
            if "mesh" in n:
                return meshes[n["mesh"]]
            # Look inside direct children (some species packs name the parent node)
            for child_idx in n.get("children") or []:
                if 0 <= child_idx < len(nodes) and "mesh" in nodes[child_idx]:
                    return meshes[nodes[child_idx]["mesh"]]
    return None


def audit_registry(repo_root: Path, reg_rel: str, label: str) -> dict[str, Any]:
    reg_path = repo_root / reg_rel
    if not reg_path.exists():
        return {"label": label, "exists": False, "archetype_count": 0}

    reg = json.loads(reg_path.read_text(encoding="utf-8"))
    raw_archs = reg.get("archetypes") or {}
    arch_items = (
        sorted(raw_archs.items())
        if isinstance(raw_archs, dict)
        else sorted(((a.get("id", f"idx_{i}"), a) for i, a in enumerate(raw_archs)))
    )

    glb_cache: dict[str, tuple[dict[str, Any], bytes, str]] = {}
    stages = Counter()
    sexes = Counter()
    species = Counter()
    tier_counts = Counter()
    over_budget: list[dict[str, Any]] = []
    missing_r2: list[str] = []
    missing_files: list[str] = []
    sha_mismatches: list[dict[str, str]] = []
    tri_mismatches: list[dict[str, Any]] = []
    geom_issues = Counter()
    tri_ranges: dict[str, dict[str, int]] = {}
    per_arch_summary: list[dict[str, Any]] = []

    for aid, arch in arch_items:
        stages[str(arch.get("stage", "unknown"))] += 1
        sexes[str(arch.get("sex", "unknown"))] += 1
        species[str(arch.get("species_id", "unknown"))] += 1

        lods = arch.get("lods") or {}
        if "R2" not in lods:
            missing_r2.append(aid)

        arch_lods_out: dict[str, Any] = {}
        for tier in ("R0", "R1", "R2"):
            info = lods.get(tier)
            if not info:
                continue
            tier_counts[tier] += 1
            repo_path = info.get("repo_path")
            decl_tris = info.get("triangles")
            decl_sha = info.get("sha256")
            vis_mesh = info.get("visible_mesh") or info.get("node")

            if not repo_path:
                missing_files.append(f"{aid}:{tier}:<empty>")
                continue
            full_path = repo_root / repo_path
            if not full_path.exists():
                missing_files.append(f"{aid}:{tier}:{repo_path}")
                # Track declared counts separately without claiming binary verification
                if decl_tris is not None:
                    arch_lods_out[tier] = {"binary_verified": False, "declared_triangles": int(decl_tris)}
                continue

            if repo_path not in glb_cache:
                gltf, bin_bytes = parse_glb_full(full_path)
                glb_cache[repo_path] = (gltf, bin_bytes, sha256_file(full_path))
            gltf, bin_bytes, actual_sha = glb_cache[repo_path]

            if decl_sha and actual_sha != decl_sha:
                sha_mismatches.append({"id": aid, "tier": tier, "path": repo_path})

            mesh_obj = _find_mesh_by_name(gltf, vis_mesh) if vis_mesh else None
            if mesh_obj is None:
                geom_issues["missing_visible_mesh"] += 1
                arch_lods_out[tier] = {"error": "visible_mesh_not_found", "visible_mesh": vis_mesh}
                continue

            g = inspect_mesh_geometry(gltf, bin_bytes, mesh_obj)
            actual_tris = g["triangles"]
            if tier not in tri_ranges:
                tri_ranges[tier] = {"min": actual_tris, "max": actual_tris}
            else:
                tri_ranges[tier]["min"] = min(tri_ranges[tier]["min"], actual_tris)
                tri_ranges[tier]["max"] = max(tri_ranges[tier]["max"], actual_tris)

            if decl_tris is not None and actual_tris != int(decl_tris):
                tri_mismatches.append({"id": aid, "tier": tier, "declared": int(decl_tris), "actual": actual_tris})
            if actual_tris > LOD_BUDGETS[tier]:
                over_budget.append({"id": aid, "tier": tier, "triangles": actual_tris, "budget": LOD_BUDGETS[tier]})

            geom_issues["degenerate_triangles"] += g["degenerate_triangles"]
            geom_issues["primitives_missing_uv"] += g["primitives_missing_uv"]
            geom_issues["primitives_missing_skin"] += g["primitives_missing_skin"]
            geom_issues["invalid_skin_weights"] += g["invalid_skin_weights"]
            arch_lods_out[tier] = g

        per_arch_summary.append({
            "id": aid,
            "stage": arch.get("stage"),
            "sex": arch.get("sex"),
            "species_id": arch.get("species_id"),
            "has_r2": "R2" in lods,
            "lods": arch_lods_out,
        })

    return {
        "label": label,
        "registry_path": reg_rel,
        "exists": True,
        "archetype_count": len(arch_items),
        "unique_glb_files": len(glb_cache),
        "by_stage": dict(sorted(stages.items())),
        "by_sex": dict(sorted(sexes.items())),
        "by_species": dict(sorted(species.items())),
        "tier_counts": dict(sorted(tier_counts.items())),
        "triangle_ranges": tri_ranges,
        "missing_r2_count": len(missing_r2),
        "missing_r2_ids_sample": missing_r2[:25],
        "missing_files_count": len(missing_files),
        "missing_files": missing_files[:25],
        "sha_mismatches_count": len(sha_mismatches),
        "tri_mismatches_count": len(tri_mismatches),
        "over_budget_count": len(over_budget),
        "over_budget_sample": over_budget[:25],
        "geometry_issues": dict(sorted(geom_issues.items())),
        "archetypes": per_arch_summary,
    }


def build_report(repo_root: Path) -> dict[str, Any]:
    v1 = audit_registry(repo_root, "world_generation/game/data/citizen_visual_registry_v1.json", "V1 active")
    full = audit_registry(repo_root, "world_generation/game/data/citizen_visual_registry.json", "Full historical")
    return {
        "schema": 1,
        "task_id": "AG-A07",
        "scope": "read_only_glb_lod_audit",
        "lod_budgets": LOD_BUDGETS,
        "v1": v1,
        "full": full,
    }


def render_markdown(report: dict[str, Any]) -> str:
    lines = [
        "# AG-A07 — Citizen / Person Archetype LOD & Geometry Audit",
        "",
        f"- **Target LOD budgets:** `R0 <= {LOD_BUDGETS['R0']}`, `R1 <= {LOD_BUDGETS['R1']}`, `R2 <= {LOD_BUDGETS['R2']}`",
        "- **Scope:** Direct binary glTF 2.0 buffer parse (read-only; all originals preserved).",
        "",
    ]
    for key in ("v1", "full"):
        sec = report[key]
        lines.append(f"## {sec['label']} (`{sec['registry_path']}`)")
        if not sec.get("exists"):
            lines.append("- Registry file missing.")
            continue
        lines.extend([
            "",
            f"- **Archetypes:** `{sec['archetype_count']}` (`{sec['unique_glb_files']}` unique GLB files)",
            f"- **Tier counts:** `{sec['tier_counts']}`",
            f"- **Triangle ranges:** `{sec['triangle_ranges']}`",
            f"- **Missing R2 count:** `{sec['missing_r2_count']}`",
            f"- **Over-budget entries:** `{sec['over_budget_count']}`",
            f"- **Missing files:** `{sec['missing_files_count']}` · **SHA mismatches:** `{sec['sha_mismatches_count']}` · **Tri mismatches:** `{sec['tri_mismatches_count']}`",
            f"- **Geometry issues:** `{sec['geometry_issues']}`",
            f"- **By stage:** `{sec['by_stage']}`",
            f"- **By sex:** `{sec['by_sex']}`",
            f"- **By species:** `{sec['by_species']}`",
            "",
        ])
    return "\n".join(lines) + "\n"


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description="AG-A07 citizen LOD & geometry audit")
    parser.add_argument("--repo-root", type=Path, default=Path("."))
    parser.add_argument("--out-dir", type=Path, default=Path("antigravity/audits/AG-A07"))
    args = parser.parse_args(argv)

    repo_root = args.repo_root.resolve()
    out_dir = args.out_dir if args.out_dir.is_absolute() else (repo_root / args.out_dir)
    out_dir.mkdir(parents=True, exist_ok=True)

    report = build_report(repo_root)
    (out_dir / "citizen_lod_audit.json").write_text(
        json.dumps(report, indent=2, sort_keys=True) + "\n", encoding="utf-8"
    )
    (out_dir / "citizen_lod_audit.md").write_text(render_markdown(report), encoding="utf-8")

    v1 = report["v1"]
    full = report["full"]
    print(
        f"AG-A07 V1={v1['archetype_count']} over_budget={v1['over_budget_count']} missing_r2={v1['missing_r2_count']} "
        f"| FULL={full['archetype_count']} over_budget={full['over_budget_count']} missing_r2={full['missing_r2_count']}"
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())
