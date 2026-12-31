#!/usr/bin/env python3
"""AG-A07: independently measure citizen geometry against exact registered LODs.

Original source packs and archive mirrors remain read-only. Generated V1 packs
are read from an explicit geometry root, never substituted by source geometry.
Only --strict-v1 gates the active V1 roster; historical defects are evidence
warnings, not proof that the optimized mobile roster failed.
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

# Share the existing checked GLB decoder (bounded embedded accessors, normalized
# integer weights, byte-stride and buffer-view checks), not a second parser.
sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "world_generation/tools"))
from v1_glb_geometry import GLB  # noqa: E402

GLB_MAGIC = 0x46546C67
GLB_CHUNK_JSON = 0x4E4F534A
GLB_CHUNK_BIN = 0x004E4942
LOD_BUDGETS = {"R0": 2200, "R1": 650, "R2": 150}
SOURCE_REGISTRY = "world_generation/game/data/citizen_visual_registry.json"
V1_REGISTRY = "world_generation/game/data/citizen_visual_registry_v1.json"
CORE_MANIFEST = "world_generation/game/data/v1_core_manifest.json"
# Matches the existing binary geometry inspection, not the older AG threshold
# that could mark merely small but non-degenerate triangles as broken.
DEGENERATE_CROSS_SQUARED = 1e-18
# The original AG 1e-12 threshold is retained as descriptive small-area
# evidence only, not a claim of invalid topology.
LEGACY_SMALL_AREA_CROSS_SQUARED = 1e-12
SKIN_WEIGHT_TOLERANCE = 0.005
ISSUE_KEYS = (
    "degenerate_triangles", "primitives_missing_uv", "invalid_uv_accessors",
    "primitives_missing_skin", "invalid_skin_weights", "rigid_skin_attribute_primitives", "unsupported_skin_set_primitives",
)


def sha256_file(path: Path) -> str:
    with path.open("rb") as fh:
        return hashlib.file_digest(fh, "sha256").hexdigest()


def _registry(path: Path) -> dict[str, Any]:
    raw = json.loads(path.read_text(encoding="utf-8"))
    if not isinstance(raw, dict) or raw.get("schema") != 1 or not isinstance(raw.get("archetypes"), list):
        raise ValueError(f"Invalid citizen registry schema: {path.name}")
    ids = [row.get("id") for row in raw["archetypes"] if isinstance(row, dict)]
    if len(ids) != len(raw["archetypes"]) or any(not isinstance(x, str) or not x for x in ids) or len(set(ids)) != len(ids):
        raise ValueError(f"Missing or duplicate citizen ID: {path.name}")
    return raw


def _positive_int(v: Any) -> bool:
    return isinstance(v, int) and not isinstance(v, bool) and v > 0


def _valid_sha(v: Any) -> bool:
    return isinstance(v, str) and len(v) == 64 and all(c in "0123456789abcdef" for c in v)


def _safe_pack_path(raw: Any, active: bool) -> Path:
    if not isinstance(raw, str):
        raise ValueError("Missing pack path")
    p = Path(raw)
    if p.is_absolute() or ".." in p.parts or p.parts[:3] != ("assets", "runtime", "citizens") or p.suffix != ".glb":
        raise ValueError("Unsafe or non-citizen pack path")
    if len(p.parts) < 4 or ((p.parts[3] == "v1") != active):
        raise ValueError("V1 and original pack namespaces must remain separate")
    return p


def _resolve_file(root: Path, relative: Path, active: bool) -> tuple[Path | None, str]:
    # A historical pack may have been moved into the reversible archive.
    # Generated derivatives must exist at their own exact declared path.
    candidates = [(root / relative, "generated" if active else "canonical")]
    if not active:
        candidates.append((root / "assets_archive" / relative, "archive_mirror"))
    for path, where in candidates:
        resolved = path.resolve()
        if not resolved.is_relative_to(root):
            raise ValueError("Citizen pack path escaped audit root")
        if path.is_file():
            return resolved, where
    return None, "missing"


def mesh_nodes(glb: GLB, lod: dict[str, Any]) -> list[int]:
    """Measure the named visible role, or all mesh node instances under actor.

    Never fall back to the first direct child or a similarly named mesh. Each
    distinct mesh-bearing node renders its geometry once even when instances
    share the same underlying mesh. A repeated node is an invalid subtree.
    """
    if lod.get("visible_mesh"):
        n = glb.mesh_node_id(lod["visible_mesh"])
        if n is None:
            raise ValueError("Missing named visible mesh")
        return [n]
    name = lod.get("node")
    if not isinstance(name, str) or not name:
        raise ValueError("Missing actor root name")
    n = glb.node_id(name)
    if n is None:
        raise ValueError("Missing actor root")
    pending, visited, meshes = [n], set(), []
    nodes = glb.doc.get("nodes", [])
    while pending:
        n = pending.pop()
        if not isinstance(n, int) or not 0 <= n < len(nodes) or n in visited:
            raise ValueError("Repeated or invalid node in actor subtree")
        visited.add(n)
        node = nodes[n]
        if "mesh" in node:
            meshes.append(n)
        pending.extend(node.get("children", []))
    if not meshes:
        raise ValueError("Actor subtree has no meshes")
    return sorted(meshes)


def _checked_accessor(glb: GLB, idx: int) -> dict[str, Any]:
    if not isinstance(idx, int) or isinstance(idx, bool) or not 0 <= idx < len(glb.doc["accessors"]):
        raise ValueError("Accessor index outside document")
    return glb.doc["accessors"][idx]


def _vector_accessor(glb: GLB, idx: int, kind: str, components: tuple[int, ...] | None = None) -> list:
    a = _checked_accessor(glb, idx)
    if a.get("type") != kind or (components is not None and a.get("componentType") not in components):
        raise ValueError(f"Invalid {kind} accessor type")
    return glb.values(idx)


def inspect_node(glb: GLB, node_id: int) -> tuple[dict[str, int], set[tuple[int, int]]]:
    """Measure one render node, with explicit rig semantics per primitive."""
    node = glb.doc["nodes"][node_id]
    mesh_id = node.get("mesh")
    if not isinstance(mesh_id, int) or not 0 <= mesh_id < len(glb.doc["meshes"]):
        raise ValueError("Invalid mesh index")
    skin_id = node.get("skin")
    joint_count = 0
    if skin_id is not None:
        skins = glb.doc.get("skins", [])
        nodes = glb.doc.get("nodes", [])
        if not isinstance(skin_id, int) or not 0 <= skin_id < len(skins):
            raise ValueError("Invalid skin reference")
        joints = skins[skin_id].get("joints", [])
        if not joints or len(set(joints)) != len(joints) or any(
            not isinstance(j, int) or not 0 <= j < len(nodes) for j in joints
        ):
            raise ValueError("Invalid skin joint list")
        joint_count = len(joints)
    result = Counter({k: 0 for k in ISSUE_KEYS})
    result.update(triangles=0, vertices=0, primitive_count=0, skinned_primitives=0, rigid_primitives=0, small_area_triangles=0)
    active_joints: set[tuple[int, int]] = set()
    primitives = glb.mesh_primitives(node_id)
    if not primitives:
        raise ValueError("Mesh has no primitives")
    for primitive in primitives:
        attrs = primitive["attributes"]
        positions = _vector_accessor(glb, attrs["POSITION"], "VEC3", (5126,))
        if not positions or any(not math.isfinite(x) for p in positions for x in p):
            raise ValueError("Missing or nonfinite positions")
        if "indices" in primitive:
            idx_accessor = _checked_accessor(glb, primitive["indices"])
            if idx_accessor.get("componentType") not in (5121, 5123, 5125) or idx_accessor.get("type") != "SCALAR" or idx_accessor.get("normalized"):
                raise ValueError("Invalid triangle indices accessor")
        indices = glb.primitive_indices(primitive)
        if any(not isinstance(i, int) or not 0 <= i < len(positions) for i in indices):
            raise ValueError("Triangle index outside POSITION accessor")
        result["primitive_count"] += 1
        result["vertices"] += len(positions)
        result["triangles"] += len(indices) // 3
        for offset in range(0, len(indices), 3):
            i0, i1, i2 = indices[offset:offset + 3]
            p0, p1, p2 = positions[i0], positions[i1], positions[i2]
            u = tuple(p1[j] - p0[j] for j in range(3))
            v = tuple(p2[j] - p0[j] for j in range(3))
            cross = (u[1]*v[2]-u[2]*v[1], u[2]*v[0]-u[0]*v[2], u[0]*v[1]-u[1]*v[0])
            cross_sq = sum(x*x for x in cross)
            if len({i0, i1, i2}) != 3 or cross_sq <= DEGENERATE_CROSS_SQUARED:
                result["degenerate_triangles"] += 1
            elif cross_sq < LEGACY_SMALL_AREA_CROSS_SQUARED:
                result["small_area_triangles"] += 1
        if "TEXCOORD_0" not in attrs:
            result["primitives_missing_uv"] += 1
        for key, accessor in attrs.items():
            if key.startswith("TEXCOORD_"):
                uv = _vector_accessor(glb, accessor, "VEC2", (5121, 5123, 5126))
                uv_acc = _checked_accessor(glb, accessor)
                if (uv_acc["componentType"] != 5126 and not uv_acc.get("normalized")) or len(uv) != len(positions) or any(not math.isfinite(x) for pair in uv for x in pair):
                    result["invalid_uv_accessors"] += 1

        if any(key.startswith(("JOINTS_", "WEIGHTS_")) and key not in ("JOINTS_0", "WEIGHTS_0") for key in attrs):
            # The approved roster's runtime binding has one 4-influence set.
            # Do not claim all influences passed when another set was not checked.
            result["unsupported_skin_set_primitives"] += 1
        if skin_id is None:
            # Rigid meshes (including accessories and deliberately static far
            # LODs) do not require skin accessors. Orphan skin data is distinct.
            result["rigid_primitives"] += 1
            if "JOINTS_0" in attrs or "WEIGHTS_0" in attrs:
                result["rigid_skin_attribute_primitives"] += 1
            continue
        result["skinned_primitives"] += 1
        if "JOINTS_0" not in attrs or "WEIGHTS_0" not in attrs:
            result["primitives_missing_skin"] += 1
            continue
        ja = _checked_accessor(glb, attrs["JOINTS_0"])
        wa = _checked_accessor(glb, attrs["WEIGHTS_0"])
        if ja.get("componentType") not in (5121, 5123) or ja.get("type") != "VEC4" or ja.get("normalized"):
            raise ValueError("Invalid JOINTS_0 accessor")
        if wa.get("componentType") not in (5121, 5123, 5126) or wa.get("type") != "VEC4" or (wa["componentType"] != 5126 and not wa.get("normalized")) or (wa["componentType"] == 5126 and wa.get("normalized")):
            raise ValueError("Invalid WEIGHTS_0 accessor")
        joints = glb.values(attrs["JOINTS_0"], normalized=False)
        weights = glb.values(attrs["WEIGHTS_0"], normalized=True)
        if len(joints) != len(positions) or len(weights) != len(positions):
            raise ValueError("Skin accessor count differs from positions")
        for js, ws in zip(joints, weights):
            invalid = (
                any(not isinstance(j, int) or not 0 <= j < joint_count for j in js)
                or any(not math.isfinite(w) or w < 0 or w > 1.0 + SKIN_WEIGHT_TOLERANCE for w in ws)
                or abs(sum(ws) - 1.0) > SKIN_WEIGHT_TOLERANCE
            )
            result["invalid_skin_weights"] += int(invalid)
            if not invalid:
                active_joints.update((skin_id, j) for j, w in zip(js, ws) if w > 0)
    if not result["triangles"]:
        raise ValueError("No triangle geometry")
    return dict(result), active_joints


def _ranges(values: dict[str, list[int]]) -> dict[str, dict[str, int]]:
    return {tier: {"min": min(ns), "max": max(ns), "total": sum(ns)} for tier, ns in values.items() if ns}


def audit_registry(repo_root: Path, reg_rel: str, label: str, *, geometry_root: Path | None = None, active: bool = False) -> dict[str, Any]:
    repo_root = repo_root.resolve()
    asset_root = (geometry_root or repo_root).resolve()
    reg_path = repo_root / reg_rel
    if not reg_path.is_file():
        return {"label": label, "registry_path": reg_rel, "exists": False, "archetype_count": 0, "status": "incomplete"}
    reg = _registry(reg_path)
    rows = sorted(reg["archetypes"], key=lambda r: r["id"])
    packs: dict[str, dict[str, Any]] = {}
    node_cache: dict[tuple[str, int], tuple[dict[str, int], set]] = {}
    unique_geometry: dict[tuple[str, int], dict[str, int]] = {}
    unique_skin_variant: dict[tuple[str, int, int | None], dict[str, int]] = {}
    stages, sexes, species, declared, measured, verified, statuses = (Counter() for _ in range(7))
    geometry_issues, unique_issues = Counter({k: 0 for k in ISSUE_KEYS}), Counter({k: 0 for k in ISSUE_KEYS})
    declared_ranges = {tier: [] for tier in LOD_BUDGETS}
    measured_ranges = {tier: [] for tier in LOD_BUDGETS}
    verified_ranges = {tier: [] for tier in LOD_BUDGETS}
    missing_r2, missing_files, sha_mismatches, byte_mismatches, triangle_mismatches = [], [], [], [], []
    over_budget, verified_over_budget, failures, per_arch = [], [], [], []
    actual_node_instances = 0
    small_area_instances = 0
    rigid_context = Counter({"rigid_only_role_primitives": 0, "rigid_accessory_primitives": 0, "skinned_primitives": 0})

    for row in rows:
        aid = row["id"]
        stages[str(row.get("stage", "unknown"))] += 1
        sexes[str(row.get("sex", "unknown"))] += 1
        species[str(row.get("species_id", "unknown"))] += 1
        lods = row.get("lods", {})
        if not isinstance(lods, dict):
            raise ValueError(f"Invalid tier registry: {aid}")
        if "R2" not in lods:
            missing_r2.append(aid)
        arch_out = {}
        for tier in LOD_BUDGETS:
            if tier not in lods:
                if active:
                    failures.append(f"{aid}:{tier}: not registered")
                continue
            info = lods[tier]
            declared[tier] += 1
            if not isinstance(info, dict):
                raise ValueError(f"Invalid tier entry: {aid}:{tier}")
            meta = {
                "declared_triangles": info.get("triangles"), "binary_verified": False,
                "measured": False, "repo_path": info.get("repo_path"),
            }
            arch_out[tier] = meta
            identity = f"{aid}:{tier}"
            if _positive_int(info.get("triangles")):
                declared_ranges[tier].append(info["triangles"])
            try:
                relative = _safe_pack_path(info.get("repo_path"), active)
                key = str(relative)
                if key not in packs:
                    path, location = _resolve_file(asset_root, relative, active)
                    pack = {"path": path, "location": location, "glb": None, "error": None, "sha": None, "bytes": None}
                    packs[key] = pack
                    if path is not None:
                        try:
                            pack["bytes"] = path.stat().st_size
                            pack["sha"] = sha256_file(path)
                            pack["glb"] = GLB(path)
                        except (ValueError, OSError, IndexError, KeyError, TypeError, OverflowError, AttributeError, struct.error) as exc:
                            pack["error"] = str(exc)
                pack = packs[key]
            except (ValueError, OSError) as exc:
                meta.update(status="invalid_path", error=str(exc))
                statuses[meta["status"]] += 1
                if active:
                    failures.append(f"{identity}: {meta['status']}")
                continue

            meta["pack_location"] = pack["location"]
            if pack["path"] is None:
                missing_files.append(f"{identity}:{key}")
                meta.update(status="missing_file")
                statuses[meta["status"]] += 1
                if active:
                    failures.append(f"{identity}: missing generated file")
                continue
            if pack["error"] is not None:
                meta.update(status="invalid_glb", error=pack["error"])
                statuses[meta["status"]] += 1
                if active:
                    failures.append(f"{identity}: invalid GLB")
                continue

            integrity = []
            if not _valid_sha(info.get("sha256")) or pack["sha"] != info["sha256"]:
                sha_mismatches.append({"id": aid, "tier": tier, "path": key})
                integrity.append("sha256")
            if not _positive_int(info.get("bytes")) or pack["bytes"] != info["bytes"]:
                byte_mismatches.append({"id": aid, "tier": tier, "path": key, "declared": info.get("bytes"), "actual": pack["bytes"]})
                integrity.append("bytes")
            meta.update(actual_sha256=pack["sha"], actual_bytes=pack["bytes"])

            try:
                glb = pack["glb"]
                node_ids = mesh_nodes(glb, info)
                instances = Counter({k: 0 for k in ISSUE_KEYS})
                instances.update(triangles=0, vertices=0, primitive_count=0, skinned_primitives=0, rigid_primitives=0, small_area_triangles=0)
                mesh_metrics = {}
                skin_metrics = {}
                joints_seen = set()
                for node_id in node_ids:
                    cache_key = (key, node_id)
                    if cache_key not in node_cache:
                        node_cache[cache_key] = inspect_node(glb, node_id)
                    metrics, joints = node_cache[cache_key]
                    node = glb.doc["nodes"][node_id]
                    mesh_key = (key, node["mesh"])
                    skin_key = (key, node["mesh"], node.get("skin"))
                    instances.update(metrics)
                    joints_seen.update(joints)
                    mesh_metrics[mesh_key] = metrics
                    skin_metrics[skin_key] = metrics
            except (ValueError, OSError, IndexError, KeyError, TypeError, OverflowError, AttributeError, struct.error) as exc:
                meta.update(status="unmeasurable_mesh", error=str(exc))
                statuses[meta["status"]] += 1
                if active:
                    failures.append(f"{identity}: unmeasurable mesh")
                continue

            # Budget reflects actual draw geometry; quality evidence also shows
            # unique mesh ownership so repeated instances do not masquerade as new assets.
            actual_node_instances += len(node_ids)
            small_area_instances += instances["small_area_triangles"]
            unique_geometry.update(mesh_metrics)
            unique_skin_variant.update(skin_metrics)
            metrics = dict(instances)
            rendered = metrics["triangles"]
            if not _positive_int(info.get("triangles")) or rendered != info["triangles"]:
                triangle_mismatches.append({"id": aid, "tier": tier, "declared": info.get("triangles"), "actual": rendered})
                integrity.append("triangles")
            rigid_accessory = metrics["rigid_primitives"] if metrics["skinned_primitives"] else 0
            rigid_only = metrics["rigid_primitives"] - rigid_accessory
            metrics.update(
                mesh_node_instances=len(node_ids), unique_meshes=len(mesh_metrics),
                repeated_mesh_instances=len(node_ids)-len(mesh_metrics),
                unique_mesh_triangles=sum(m["triangles"] for m in mesh_metrics.values()),
                rigid_accessory_primitives=rigid_accessory, rigid_only_role_primitives=rigid_only,
                unique_active_joints=len(joints_seen),
            )
            meta.update(metrics, measured=True, binary_verified=not integrity, integrity_issues=integrity,
                        status="verified" if not integrity else "measured_unverified", within_budget=0 < rendered <= LOD_BUDGETS[tier])
            statuses[meta["status"]] += 1
            measured[tier] += 1
            measured_ranges[tier].append(rendered)
            for issue in ISSUE_KEYS:
                geometry_issues[issue] += metrics[issue]
            rigid_context.update(rigid_accessory_primitives=rigid_accessory, rigid_only_role_primitives=rigid_only,
                                 skinned_primitives=metrics["skinned_primitives"])
            excess = {"id": aid, "tier": tier, "triangles": rendered, "budget": LOD_BUDGETS[tier]}
            if not meta["within_budget"]:
                over_budget.append(excess)
            if meta["binary_verified"]:
                verified[tier] += 1
                verified_ranges[tier].append(rendered)
                if not meta["within_budget"]:
                    verified_over_budget.append(excess)
            if active:
                if not meta["binary_verified"]:
                    failures.append(f"{identity}: integrity or declared-triangle mismatch")
                if not meta["within_budget"]:
                    failures.append(f"{identity}: triangle cap exceeded")
                if metrics["skinned_primitives"] != metrics["primitive_count"] or any(metrics[k] for k in ISSUE_KEYS):
                    failures.append(f"{identity}: expected skinned/UV/geometry validation failed")

        unknown_tiers = sorted(set(lods)-set(LOD_BUDGETS))
        if active and unknown_tiers:
            failures.append(f"{aid}: unrecognised LOD tiers {unknown_tiers}")
        per_arch.append({
            "id": aid, "stage": row.get("stage"), "sex": row.get("sex"),
            "species_id": row.get("species_id"), "has_r2": "R2" in lods, "lods": arch_out,
        })

    for m in unique_geometry.values():
        for k in ("degenerate_triangles", "primitives_missing_uv", "invalid_uv_accessors"):
            unique_issues[k] += m[k]
    for m in unique_skin_variant.values():
        for k in ("primitives_missing_skin", "invalid_skin_weights", "rigid_skin_attribute_primitives", "unsupported_skin_set_primitives"):
            unique_issues[k] += m[k]
    declared_total, measured_total, verified_total = map(lambda c: sum(c.values()), (declared, measured, verified))
    pack_locations = Counter(p["location"] for p in packs.values())
    return {
        "label": label, "registry_path": reg_rel, "exists": True,
        "archetype_count": len(rows), "registered_tiers": declared_total,
        "measured_tiers": measured_total, "verified_tiers": verified_total,
        "unmeasured_tiers": declared_total-measured_total, "unverified_tiers": declared_total-verified_total,
        "status_counts": dict(sorted(statuses.items())),
        "declared_tier_counts": {t: declared[t] for t in LOD_BUDGETS},
        "measured_tier_counts": {t: measured[t] for t in LOD_BUDGETS},
        "verified_tier_counts": {t: verified[t] for t in LOD_BUDGETS},
        "by_stage": dict(sorted(stages.items())), "by_sex": dict(sorted(sexes.items())),
        "by_species": dict(sorted(species.items())),
        "unique_registered_paths": len(packs),
        "unique_glb_files": sum(p["glb"] is not None for p in packs.values()),
        "container_bytes": sum(p["bytes"] or 0 for p in packs.values()),
        "pack_locations": dict(sorted(pack_locations.items())),
        "declared_triangle_ranges": _ranges(declared_ranges),
        "triangle_ranges": _ranges(measured_ranges), "verified_triangle_ranges": _ranges(verified_ranges),
        "missing_r2_count": len(missing_r2), "missing_r2_ids": missing_r2,
        "missing_files_count": len(missing_files), "missing_files": missing_files,
        "sha_mismatches_count": len(sha_mismatches), "sha_mismatches": sha_mismatches,
        "byte_mismatches_count": len(byte_mismatches), "byte_mismatches": byte_mismatches,
        "tri_mismatches_count": len(triangle_mismatches), "tri_mismatches": triangle_mismatches,
        # A zero is meaningful only when at least one role was actually measured.
        "over_budget_count": len(over_budget) if measured_total else None,
        "verified_over_budget_count": len(verified_over_budget) if verified_total else None,
        "unknown_budget_count": declared_total-verified_total, "over_budget": over_budget,
        "geometry_issues": dict(geometry_issues),
        "unique_geometry_issues": dict(unique_issues),
        "small_area_triangle_instances": small_area_instances,
        "unique_small_area_triangles": sum(m["small_area_triangles"] for m in unique_geometry.values()),
        "rigid_context": dict(rigid_context),
        "mesh_node_instances": actual_node_instances, "unique_meshes": len(unique_geometry),
        "repeated_mesh_references": actual_node_instances-len(unique_geometry),
        "unique_mesh_triangles": sum(m["triangles"] for m in unique_geometry.values()),
        "unique_skin_bindings": len(unique_skin_variant),
        "active_failures": failures,
        "archetypes": per_arch,
    }


def _source_subset(rows: list[dict[str, Any]]) -> dict[str, Any]:
    measured = {t: [] for t in LOD_BUDGETS}
    verified = 0
    registered = 0
    for row in rows:
        for tier, evidence in row["lods"].items():
            registered += 1
            if evidence["measured"]:
                measured[tier].append(evidence["triangles"])
            verified += int(evidence["binary_verified"])
    n = sum(map(len, measured.values()))
    return {
        "archetypes": len(rows), "registered_tiers": registered, "measured_tiers": n,
        "verified_tiers": verified, "unknown_budget": registered-verified,
        "measured_over_cap": sum(v > LOD_BUDGETS[t] for t, vs in measured.items() for v in vs) if n else None,
        "missing_r2_metadata": sum(not r["has_r2"] for r in rows),
        "measured_triangle_ranges": _ranges(measured),
    }


def build_report(repo_root: Path, geometry_root: Path | None = None, *, active_only: bool = False, source_commit: str = "not-specified") -> dict[str, Any]:
    root = repo_root.resolve()
    geometry = (geometry_root or root).resolve()
    v1 = audit_registry(root, V1_REGISTRY, "V1 active generated roster", geometry_root=geometry, active=True)
    if active_only:
        full = {"label": "Full historical", "status": "not_requested", "exists": False, "archetype_count": 0}
    else:
        full = audit_registry(root, SOURCE_REGISTRY, "Full historical source")
    contract_errors = []
    generated_registry_match = False
    active_roster_match = False
    try:
        expected = _registry(root / V1_REGISTRY)
        generated = _registry(geometry / V1_REGISTRY)
        generated_registry_match = generated == expected and sha256_file(geometry / V1_REGISTRY) == sha256_file(root / V1_REGISTRY)
        if not generated_registry_match:
            contract_errors.append("Generated V1 registry differs from checked metadata")
        source = _registry(root / SOURCE_REGISTRY)
        core = json.loads((root / CORE_MANIFEST).read_text())
        roster = [x["id"] for x in core["citizens"]]
        approved = {r["id"] for r in expected["archetypes"]}
        originals = {r["id"] for r in source["archetypes"]}
        active_roster_match = bool(roster) and len(roster) == len(set(roster)) and set(roster) == approved <= originals
        if not active_roster_match:
            contract_errors.append("V1 registry differs from approved core citizen roster")
    except (OSError, ValueError, KeyError, TypeError) as exc:
        contract_errors.append(f"Missing or invalid generated/roster metadata: {type(exc).__name__}")
    failures = contract_errors + v1.get("active_failures", [])
    if not v1.get("exists") or not v1.get("archetype_count"):
        failures.append("Active V1 registry missing or empty")
    elif v1["registered_tiers"] != v1["archetype_count"] * len(LOD_BUDGETS) or v1["verified_tiers"] != v1["registered_tiers"]:
        failures.append("Not all active generated tiers verified")
    # Missing data is incomplete evidence, not a measured geometry defect.
    # A partial sparse checkout can show both verified and unknown entries.
    # Real malformed, mismatched, over-budget and skin-invalid data is failure.
    measured_defect = any(
        tier.get("status") not in ("verified", "missing_file")
        or (tier.get("measured") and (
            not tier["within_budget"] or tier["skinned_primitives"] != tier["primitive_count"]
            or any(tier[k] for k in ISSUE_KEYS)
        ))
        for row in v1.get("archetypes", []) for tier in row["lods"].values()
    )
    known_metadata_mismatch = any("differs" in error for error in contract_errors)
    if not failures:
        status = "pass"
    elif measured_defect or known_metadata_mismatch:
        status = "fail"
    elif v1.get("unmeasured_tiers", 0) or not v1.get("exists") or not generated_registry_match:
        status = "incomplete"
    else:
        status = "fail"
    v1.update(status=status, generated_registry_matches_expected=generated_registry_match,
              approved_core_roster_matches=active_roster_match, strict_failures=failures)
    if full.get("exists") and v1.get("exists"):
        active_ids = {r["id"] for r in v1["archetypes"]}
        full["active_v1_source_predecessors"] = _source_subset([r for r in full["archetypes"] if r["id"] in active_ids])
        full["source_not_admitted_to_v1"] = _source_subset([r for r in full["archetypes"] if r["id"] not in active_ids])
    return {
        "schema": 2, "task_id": "AG-A07", "source_commit": source_commit,
        "scope": "read_only_glb_lod_audit", "geometry_root_mode": "separate_generated_root" if geometry != root else "repository_root",
        "lod_budgets": LOD_BUDGETS, "degenerate_cross_squared": DEGENERATE_CROSS_SQUARED,
        "legacy_small_area_cross_squared": LEGACY_SMALL_AREA_CROSS_SQUARED,
        "skin_weight_tolerance": SKIN_WEIGHT_TOLERANCE,
        "definition": {
            "registered": "Metadata only, not binary evidence",
            "measured": "Named mesh node instances decoded from an available GLB",
            "verified": "Measured triangle count matches registry; file SHA256 and bytes match",
            "unknown_budget": "Registered entries without verified binary evidence; never treated as within budget",
            "triangle_budget": "Rendered mesh-node instances, including repeated instanced meshes; unique mesh records shown separately",
            "rigid": "A primitive on a node without a skin; not missing expected skin attributes",
            "rigid_accessory": "Rigid primitive within a role containing skinned primitives, not a claim of skeletal attachment",
            "historical": "Source audit evidence only; missing/outlier/rigid source roles do not reject active V1 CI",
            "small_area": "Non-degenerate triangle below the original AG cross-squared cutoff; descriptive, not a failure",
        },
        "v1": v1, "full": full,
    }


def render_markdown(report: dict[str, Any]) -> str:
    lines = [
        "# AG-A07 — Citizen / Person Archetype LOD & Geometry Audit",
        "",
        f"- **Source revision:** `{report['source_commit']}`",
        f"- **Target caps:** `R0 <= {LOD_BUDGETS['R0']}`, `R1 <= {LOD_BUDGETS['R1']}`, `R2 <= {LOD_BUDGETS['R2']}`",
        f"- **V1 gate:** **{report['v1']['status'].upper()}** · Geometry root: `{report['geometry_root_mode']}`",
        "- **Evidence:** Registered ≠ measured ≠ independently verified; an unknown count is not a pass.",
        "- **Budget:** Sum of actual mesh node instances, including repeated meshes; unique geometry shown separately.",
        "- **Rig scope:** Rigid role primitives/accessories are not missing skin on a skinned node.",
        "- **Preservation:** No source GLB, archive, registry or model is modified.",
        "",
    ]
    for key in ("v1", "full"):
        sec = report[key]
        lines.append(f"## {sec['label']}")
        if not sec.get("exists"):
            lines.append("- Not requested." if sec.get("status") == "not_requested" else "- Registry absent: no binary evidence.")
            lines.append("")
            continue
        lines.extend([
            "",
            f"- **Archetypes:** `{sec['archetype_count']}`; parsed packs: `{sec['unique_glb_files']}`; actual container bytes: `{sec['container_bytes']}`",
            f"- **Registered / measured / verified tiers:** `{sec['registered_tiers']} / {sec['measured_tiers']} / {sec['verified_tiers']}`",
            f"- **Unverified (unknown budget):** `{sec['unknown_budget_count']}`; unmeasured: `{sec['unmeasured_tiers']}`; missing files: `{sec['missing_files_count']}`",
            f"- **Verified by tier:** `{sec['verified_tier_counts']}`",
            f"- **Measured triangle ranges and totals:** `{sec['triangle_ranges']}`",
            f"- **Measured over cap:** `{sec['over_budget_count'] if sec['over_budget_count'] is not None else 'unknown (none measured)'}`; missing R2 metadata: `{sec['missing_r2_count']}`",
            f"- **Integrity mismatches:** SHA `{sec['sha_mismatches_count']}`, bytes `{sec['byte_mismatches_count']}`, triangles `{sec['tri_mismatches_count']}`",
            f"- **Mesh references / unique mesh objects / repeats:** `{sec['mesh_node_instances']} / {sec['unique_meshes']} / {sec['repeated_mesh_references']}`",
            f"- **Render-instance geometry issues:** `{sec['geometry_issues']}`",
            f"- **Unique mesh/skin-binding issues:** `{sec['unique_geometry_issues']}`",
            f"- **Informational small-area triangles (old AG cutoff; not invalid):** `{sec['small_area_triangle_instances']}` instances / `{sec['unique_small_area_triangles']}` unique.",
            f"- **Rig classification:** `{sec['rigid_context']}`",
        ])
        if key == "full":
            lines.append("- Historical source findings are warnings; non-V1 source archetypes remain unoptimized/reference evidence.")
            for subset, caption in (("active_v1_source_predecessors", "Original source of active V1 roster"), ("source_not_admitted_to_v1", "Source not admitted to V1")):
                if subset in sec:
                    details = sec[subset]
                    lines.append(f"- {caption}: `{details['archetypes']}` archetypes, `{details['verified_tiers']}` verified source tiers, `{details['measured_over_cap']}` measured over cap, `{details['missing_r2_metadata']}` missing R2 metadata; not a generated geometry claim.")
        else:
            lines.append(f"- Checked generated registry match: `{sec['generated_registry_matches_expected']}`; approved roster match: `{sec['approved_core_roster_matches']}`.")
            if sec["strict_failures"]:
                lines.append(f"- Active blockers: {len(sec['strict_failures'])}; see the per-role JSON evidence.")
        lines.append("")
    return "\n".join(lines).rstrip() + "\n"


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--repo-root", type=Path, default=Path("."))
    parser.add_argument("--geometry-root", type=Path, help="Root containing exact generated V1 derivative GLBs and metadata")
    parser.add_argument("--out-dir", type=Path, default=Path("antigravity/audits/AG-A07/verified"))
    parser.add_argument("--source-commit", default="not-specified")
    parser.add_argument("--active-only", action="store_true", help="Do not inspect historical source binaries (V1 sparse CI)")
    parser.add_argument("--strict-v1", action="store_true", help="Return nonzero unless every approved active generated V1 tier verifies")
    args = parser.parse_args(argv)
    root = args.repo_root.resolve()
    out = args.out_dir if args.out_dir.is_absolute() else root / args.out_dir
    out.mkdir(parents=True, exist_ok=True)
    report = build_report(root, args.geometry_root, active_only=args.active_only, source_commit=args.source_commit)
    (out / "citizen_lod_audit.json").write_text(json.dumps(report, indent=2, sort_keys=True) + "\n", encoding="utf-8")
    (out / "citizen_lod_audit.md").write_text(render_markdown(report), encoding="utf-8")
    v1, full = report["v1"], report["full"]
    historical = "not_requested" if full.get("status") == "not_requested" else "inspected" if full.get("exists") else "unavailable"
    print(f"AG_A07_CITIZEN_LOD status={v1['status']} active={v1.get('archetype_count', 0)} "
          f"registered={v1.get('registered_tiers', 0)} measured={v1.get('measured_tiers', 0)} verified={v1.get('verified_tiers', 0)} "
          f"unknown={v1.get('unknown_budget_count')} over_budget={v1.get('over_budget_count')} "
          f"historical={historical} historical_measured={full.get('measured_tiers')} historical_over_budget={full.get('over_budget_count')}")
    return int(args.strict_v1 and v1["status"] != "pass")


if __name__ == "__main__":
    sys.exit(main())
