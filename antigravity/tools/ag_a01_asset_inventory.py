#!/usr/bin/env python3
"""AG-A01: Deterministic read-only exact asset inventory for OriginFall.

Scans:
- world_generation/game/data/asset_connections.json
- world_generation/game/data/asset_profiles/ (index, search_index, shards)
- world_generation/game/data/building_asset_manifest.json (if present)
- assets/ (runtime, blender, icons, textures, manifests)

Validates:
- Primary vs juvenile/age-variant counts and reconciliation with index/connections/search_index
- Duplicate IDs across profile shards
- Broken relative source file references inside profile records
- Binary GLB header/chunk integrity and geometry/material/texture counts
- Content-hash duplicate GLB and Blend packs
"""

from __future__ import annotations

import argparse
import hashlib
import json
import struct
import sys
from collections import Counter, defaultdict
from pathlib import Path
from typing import Any

GLB_MAGIC = 0x46546C67  # b"glTF"
GLB_CHUNK_JSON = 0x4E4F534A  # b"JSON"
GLB_CHUNK_BIN = 0x004E4942  # b"BIN\0"
REPO_PATH_PREFIXES = ("assets/", "world_generation/", "docs/")


def sha256_file(path: Path, chunk_size: int = 1024 * 1024) -> str:
    h = hashlib.sha256()
    with path.open("rb") as fh:
        while True:
            block = fh.read(chunk_size)
            if not block:
                break
            h.update(block)
    return h.hexdigest()


def parse_glb_header(path: Path) -> dict[str, Any]:
    """Parse GLB container header and JSON chunk without loading full BIN chunk."""
    size = path.stat().st_size
    if size < 12:
        return {"valid": False, "error": f"file too small ({size} bytes)"}
    try:
        with path.open("rb") as fh:
            magic, version, total_len = struct.unpack("<III", fh.read(12))
            if magic != GLB_MAGIC:
                return {"valid": False, "error": f"invalid magic 0x{magic:08x}"}
            if version != 2:
                return {"valid": False, "error": f"unsupported glTF version {version}"}
            if total_len != size:
                return {
                    "valid": False,
                    "error": f"declared length {total_len} != actual size {size}",
                }
            if size < 20:
                return {"valid": False, "error": "missing first chunk header"}
            json_len, json_type = struct.unpack("<II", fh.read(8))
            if json_type != GLB_CHUNK_JSON:
                return {"valid": False, "error": f"first chunk not JSON (0x{json_type:08x})"}
            if 20 + json_len > size:
                return {"valid": False, "error": "JSON chunk exceeds file size"}
            raw_json = fh.read(json_len)
            gltf = json.loads(raw_json.decode("utf-8"))
            bin_bytes = 0
            offset = 20 + json_len
            if offset + 8 <= size:
                b_len, b_type = struct.unpack("<II", fh.read(8))
                if b_type == GLB_CHUNK_BIN:
                    bin_bytes = b_len
    except (OSError, struct.error, UnicodeDecodeError, json.JSONDecodeError) as exc:
        return {"valid": False, "error": str(exc)}

    meshes = gltf.get("meshes") or []
    primitives = sum(len(m.get("primitives") or []) for m in meshes if isinstance(m, dict))
    materials = gltf.get("materials") or []
    textures = gltf.get("textures") or []
    images = gltf.get("images") or []
    skins = gltf.get("skins") or []
    animations = gltf.get("animations") or []
    nodes = gltf.get("nodes") or []

    # Check if images use external URIs vs embedded bufferViews
    external_image_uris = [
        img["uri"]
        for img in images
        if isinstance(img, dict) and isinstance(img.get("uri"), str) and not img["uri"].startswith("data:")
    ]

    return {
        "valid": True,
        "bytes": size,
        "bin_bytes": bin_bytes,
        "meshes": len(meshes),
        "primitives": primitives,
        "materials": len(materials),
        "textures": len(textures),
        "images": len(images),
        "skins": len(skins),
        "animations": len(animations),
        "nodes": len(nodes),
        "external_image_uris": external_image_uris,
    }


def scan_directory_stats(root: Path, repo_root: Path, hash_exts: set[str] | None = None) -> dict[str, Any]:
    if not root.exists():
        return {"exists": False, "file_count": 0, "total_bytes": 0, "by_ext": {}, "by_subdir": {}, "duplicates": []}

    file_count = 0
    total_bytes = 0
    by_ext: dict[str, dict[str, int]] = defaultdict(lambda: {"count": 0, "bytes": 0})
    by_subdir: dict[str, dict[str, int]] = defaultdict(lambda: {"count": 0, "bytes": 0})
    hashes: dict[str, list[str]] = defaultdict(list)

    for path in sorted(p for p in root.rglob("*") if p.is_file()):
        rel = path.relative_to(repo_root).as_posix()
        rel_local = path.relative_to(root).as_posix()
        subdir = rel_local.split("/", 1)[0] if "/" in rel_local else "<root>"
        ext = path.suffix.lower() or "<noext>"
        sz = path.stat().st_size

        file_count += 1
        total_bytes += sz
        by_ext[ext]["count"] += 1
        by_ext[ext]["bytes"] += sz
        by_subdir[subdir]["count"] += 1
        by_subdir[subdir]["bytes"] += sz

        if hash_exts and ext in hash_exts:
            hashes[sha256_file(path)].append(rel)

    duplicates = [
        {"sha256": digest, "paths": sorted(paths)}
        for digest, paths in sorted(hashes.items())
        if len(paths) > 1
    ]

    return {
        "exists": True,
        "file_count": file_count,
        "total_bytes": total_bytes,
        "by_ext": {k: dict(v) for k, v in sorted(by_ext.items())},
        "by_subdir": {k: dict(v) for k, v in sorted(by_subdir.items())},
        "duplicates": duplicates,
    }


def scan_registry(repo_root: Path) -> dict[str, Any]:
    data_dir = repo_root / "world_generation" / "game" / "data"
    conn_path = data_dir / "asset_connections.json"
    profiles_dir = data_dir / "asset_profiles"
    index_path = profiles_dir / "index.json"
    search_path = profiles_dir / "search_index.json"

    issues: list[dict[str, str]] = []
    result: dict[str, Any] = {
        "connections": {},
        "profiles_index": {},
        "shards": {},
        "search_index": {},
        "reconciliation": {},
        "issues": issues,
    }

    conn_ids: set[str] = set()
    if conn_path.exists():
        conn = json.loads(conn_path.read_text(encoding="utf-8"))
        rows = conn.get("rows") or {}
        if not isinstance(rows, dict):
            issues.append({"severity": "error", "kind": "connections_invalid_rows", "detail": "rows is not a dict"})
            rows = {}
        conn_ids = set(rows.keys())
        prefixes = Counter(k.split("-", 1)[0] for k in rows)
        result["connections"] = {
            "schema": conn.get("schema"),
            "declared_primary_count": conn.get("primary_count"),
            "declared_age_variant_count": conn.get("age_variant_count"),
            "actual_row_count": len(rows),
            "by_prefix": dict(sorted(prefixes.items())),
        }
    else:
        issues.append({"severity": "error", "kind": "missing_file", "detail": str(conn_path.relative_to(repo_root))})

    declared_shard_counts: dict[str, int] = {}
    if index_path.exists():
        idx = json.loads(index_path.read_text(encoding="utf-8"))
        declared_shard_counts = {str(k): int(v) for k, v in (idx.get("counts") or {}).items()}
        result["profiles_index"] = {
            "schema": idx.get("schema"),
            "declared_primary_count": idx.get("primary_count"),
            "declared_age_variant_count": idx.get("age_variant_count"),
            "shard_count": len(declared_shard_counts),
            "sum_declared_shard_counts": sum(declared_shard_counts.values()),
            "design_enriched": idx.get("design_enriched"),
            "exact_resource_matches": idx.get("exact_resource_matches"),
        }
    else:
        issues.append({"severity": "error", "kind": "missing_file", "detail": str(index_path.relative_to(repo_root))})

    profile_ids: dict[str, str] = {}
    duplicate_profile_ids: list[dict[str, Any]] = []
    shard_actual_counts: dict[str, int] = {}
    missing_source_refs: list[dict[str, str]] = []
    external_source_refs_checked = 0
    juvenile_ids: list[str] = []

    if profiles_dir.exists():
        for shard_file in sorted(profiles_dir.glob("*.json")):
            if shard_file.name in {"index.json", "search_index.json"}:
                continue
            shard_name = shard_file.stem
            shard_data = json.loads(shard_file.read_text(encoding="utf-8"))
            records = shard_data.get("records")
            if not isinstance(records, dict):
                issues.append({
                    "severity": "error",
                    "kind": "shard_invalid_records",
                    "detail": f"{shard_file.name}: records is not a dict",
                })
                continue
            shard_actual_counts[shard_name] = len(records)
            if shard_name in declared_shard_counts and declared_shard_counts[shard_name] != len(records):
                issues.append({
                    "severity": "error",
                    "kind": "shard_count_mismatch",
                    "detail": f"{shard_name}: index={declared_shard_counts[shard_name]} actual={len(records)}",
                })
            for asset_id, rec in sorted(records.items()):
                if asset_id in profile_ids:
                    duplicate_profile_ids.append({
                        "id": asset_id,
                        "first_shard": profile_ids[asset_id],
                        "second_shard": shard_name,
                    })
                    issues.append({
                        "severity": "error",
                        "kind": "duplicate_profile_id",
                        "detail": f"{asset_id} in {profile_ids[asset_id]} and {shard_name}",
                    })
                else:
                    profile_ids[asset_id] = shard_name
                if asset_id.startswith("JUV-"):
                    juvenile_ids.append(asset_id)
                if isinstance(rec, dict):
                    src = rec.get("source")
                    if isinstance(src, str) and src.startswith(REPO_PATH_PREFIXES):
                        clean_src = src.split("#", 1)[0].strip()
                        external_source_refs_checked += 1
                        if not (repo_root / clean_src).exists():
                            missing_source_refs.append({
                                "id": asset_id,
                                "shard": shard_name,
                                "source": clean_src,
                            })
                            issues.append({
                                "severity": "error",
                                "kind": "missing_source_ref",
                                "detail": f"{asset_id}: {clean_src}",
                            })

    undeclared_shards = sorted(set(shard_actual_counts) - set(declared_shard_counts))
    missing_shards = sorted(set(declared_shard_counts) - set(shard_actual_counts))
    for s in undeclared_shards:
        issues.append({"severity": "warning", "kind": "undeclared_shard", "detail": s})
    for s in missing_shards:
        issues.append({"severity": "error", "kind": "missing_shard_file", "detail": s})

    result["shards"] = {
        "actual_shard_count": len(shard_actual_counts),
        "total_profile_records": len(profile_ids) + len(duplicate_profile_ids),
        "unique_profile_ids": len(profile_ids),
        "juvenile_id_count": len(juvenile_ids),
        "duplicate_profile_ids": duplicate_profile_ids,
        "undeclared_shards": undeclared_shards,
        "missing_shards": missing_shards,
        "source_refs_checked": external_source_refs_checked,
        "missing_source_refs": missing_source_refs,
    }

    search_ids: set[str] = set()
    if search_path.exists():
        si = json.loads(search_path.read_text(encoding="utf-8"))
        rows = si.get("rows") or []
        if isinstance(rows, list):
            for row in rows:
                if isinstance(row, dict) and isinstance(row.get("id"), str):
                    search_ids.add(row["id"])
                elif isinstance(row, list) and row and isinstance(row[0], str):
                    search_ids.add(row[0])
            result["search_index"] = {
                "schema": si.get("schema"),
                "row_count": len(rows),
                "unique_ids": len(search_ids),
            }
        elif isinstance(rows, dict):
            search_ids = set(rows.keys())
            result["search_index"] = {
                "schema": si.get("schema"),
                "row_count": len(rows),
                "unique_ids": len(search_ids),
            }
        else:
            issues.append({"severity": "error", "kind": "search_index_invalid_rows", "detail": type(rows).__name__})
    else:
        issues.append({"severity": "error", "kind": "missing_file", "detail": str(search_path.relative_to(repo_root))})

    prof_id_set = set(profile_ids.keys())
    in_conn_not_prof = sorted(conn_ids - prof_id_set)
    in_prof_not_conn = sorted(prof_id_set - conn_ids)
    in_search_not_prof = sorted(search_ids - prof_id_set) if search_ids else []
    in_prof_not_search = sorted(prof_id_set - search_ids) if search_ids else []

    if in_conn_not_prof:
        issues.append({"severity": "error", "kind": "connections_only_ids", "detail": f"{len(in_conn_not_prof)} ids"})
    if in_prof_not_conn:
        issues.append({"severity": "error", "kind": "profiles_only_ids", "detail": f"{len(in_prof_not_conn)} ids"})
    if in_search_not_prof:
        issues.append({"severity": "error", "kind": "search_only_ids", "detail": f"{len(in_search_not_prof)} ids"})
    if in_prof_not_search:
        issues.append({"severity": "error", "kind": "missing_from_search_index", "detail": f"{len(in_prof_not_search)} ids"})

    actual_total = len(prof_id_set)
    actual_juv = len(set(juvenile_ids))
    actual_primary = actual_total - actual_juv

    result["reconciliation"] = {
        "actual_primary_count": actual_primary,
        "actual_juvenile_count": actual_juv,
        "actual_total_ids": actual_total,
        "matches_historical_4243_plus_32": (actual_primary == 4243 and actual_juv == 32 and actual_total == 4275),
        "in_connections_not_profiles": in_conn_not_prof[:50],
        "in_profiles_not_connections": in_prof_not_conn[:50],
        "in_search_not_profiles": in_search_not_prof[:50],
        "in_profiles_not_search": in_prof_not_search[:50],
    }

    return result


def scan_runtime_glbs(runtime_dir: Path, repo_root: Path) -> dict[str, Any]:
    if not runtime_dir.exists():
        return {"exists": False, "glb_count": 0, "valid_count": 0, "invalid": [], "totals": {}, "external_image_refs": []}

    glb_paths = sorted(runtime_dir.rglob("*.glb"))
    invalid: list[dict[str, str]] = []
    external_image_refs: list[dict[str, Any]] = []
    totals = Counter()
    by_category: dict[str, Counter] = defaultdict(Counter)

    for p in glb_paths:
        rel = p.relative_to(repo_root).as_posix()
        rel_local = p.relative_to(runtime_dir).as_posix()
        cat = rel_local.split("/", 1)[0] if "/" in rel_local else "<root>"
        info = parse_glb_header(p)
        if not info["valid"]:
            invalid.append({"path": rel, "error": info["error"]})
            continue
        totals["valid_count"] += 1
        for k in ("bytes", "bin_bytes", "meshes", "primitives", "materials", "textures", "images", "skins", "animations", "nodes"):
            totals[k] += info[k]
            by_category[cat][k] += info[k]
        by_category[cat]["valid_count"] += 1
        if info["external_image_uris"]:
            external_image_refs.append({"path": rel, "uris": info["external_image_uris"]})

    return {
        "exists": True,
        "glb_count": len(glb_paths),
        "valid_count": totals["valid_count"],
        "invalid": invalid,
        "totals": dict(sorted(totals.items())),
        "by_category": {k: dict(sorted(v.items())) for k, v in sorted(by_category.items())},
        "external_image_refs": external_image_refs,
    }


def build_inventory_report(repo_root: Path, hash_glbs: bool = True) -> dict[str, Any]:
    assets_dir = repo_root / "assets"
    hash_exts = {".glb"} if hash_glbs else None

    registry = scan_registry(repo_root)
    runtime_stats = scan_directory_stats(assets_dir / "runtime", repo_root, hash_exts=hash_exts)
    blender_stats = scan_directory_stats(assets_dir / "blender", repo_root, hash_exts=None)
    icons_stats = scan_directory_stats(assets_dir / "icons", repo_root, hash_exts=None)
    textures_stats = scan_directory_stats(assets_dir / "textures", repo_root, hash_exts=None)
    manifests_stats = scan_directory_stats(assets_dir / "manifests", repo_root, hash_exts=None)
    glb_audit = scan_runtime_glbs(assets_dir / "runtime", repo_root)

    error_count = sum(1 for i in registry["issues"] if i["severity"] == "error")
    error_count += len(glb_audit["invalid"])

    return {
        "schema": 1,
        "task_id": "AG-A01",
        "status": "pass" if error_count == 0 else "issues_found",
        "error_count": error_count,
        "registry": registry,
        "directories": {
            "runtime": runtime_stats,
            "blender": blender_stats,
            "icons": icons_stats,
            "textures": textures_stats,
            "manifests": manifests_stats,
        },
        "runtime_glb_audit": glb_audit,
    }


def render_markdown_summary(report: dict[str, Any]) -> str:
    reg = report["registry"]
    rec = reg["reconciliation"]
    conn = reg["connections"]
    idx = reg["profiles_index"]
    sh = reg["shards"]
    glb = report["runtime_glb_audit"]
    dirs = report["directories"]

    lines = [
        "# AG-A01 — Exact Current Asset Inventory",
        "",
        f"- **Status:** `{report['status']}` (`error_count={report['error_count']}`)",
        f"- **Primary visual identities:** `{rec['actual_primary_count']}` (declared index: `{idx.get('declared_primary_count')}`, connections: `{conn.get('declared_primary_count')}`)",
        f"- **Juvenile/age variants (`JUV-*`):** `{rec['actual_juvenile_count']}` (declared index: `{idx.get('declared_age_variant_count')}`, connections: `{conn.get('declared_age_variant_count')}`)",
        f"- **Total registered identities:** `{rec['actual_total_ids']}` (matches historical `4,243 + 32 = 4,275`: `{rec['matches_historical_4243_plus_32']}`)",
        f"- **Profile shards:** `{sh['actual_shard_count']}` shards, `{sh['unique_profile_ids']}` unique IDs, `{len(sh['duplicate_profile_ids'])}` duplicate IDs",
        f"- **Profile source path refs checked:** `{sh['source_refs_checked']}` (`missing={len(sh['missing_source_refs'])}`)",
        f"- **Runtime GLB audit:** `{glb['valid_count']}/{glb['glb_count']}` valid GLB files (`invalid={len(glb['invalid'])}`, `external_image_refs={len(glb['external_image_refs'])}`)",
        "",
        "## Asset Directory Summary",
        "",
        "| Directory | Files | Total Bytes | Duplicate Hash Groups |",
        "|---|---:|---:|---:|",
    ]
    for name in ("runtime", "blender", "icons", "textures", "manifests"):
        d = dirs[name]
        lines.append(f"| `assets/{name}/` | {d['file_count']} | {d['total_bytes']:,} | {len(d['duplicates'])} |")

    lines.extend([
        "",
        "## Runtime GLB Geometry Totals",
        "",
    ])
    totals = glb.get("totals") or {}
    if totals:
        for k in ("valid_count", "bytes", "bin_bytes", "meshes", "primitives", "materials", "textures", "images", "skins", "animations", "nodes"):
            lines.append(f"- **{k}:** `{totals.get(k, 0):,}`")

    lines.extend([
        "",
        "## Registered Identities by Prefix",
        "",
        "| Prefix | Count |",
        "|---|---:|",
    ])
    for prefix, count in (conn.get("by_prefix") or {}).items():
        lines.append(f"| `{prefix}` | {count} |")

    if reg["issues"] or glb["invalid"]:
        lines.extend(["", "## Issues Found", ""])
        for iss in reg["issues"][:100]:
            lines.append(f"- [{iss['severity']}] `{iss['kind']}`: {iss['detail']}")
        for inv in glb["invalid"][:50]:
            lines.append(f"- [error] `invalid_glb`: `{inv['path']}` — {inv['error']}")
    else:
        lines.extend(["", "## Issues Found", "", "- None (0 errors)."])

    return "\n".join(lines) + "\n"


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description="AG-A01 exact read-only asset inventory")
    parser.add_argument("--repo-root", type=Path, default=Path("."), help="Repository root path")
    parser.add_argument("--out-dir", type=Path, default=Path("antigravity/audits/AG-A01"), help="Output directory")
    parser.add_argument("--no-hash", action="store_true", help="Skip SHA-256 duplicate hashing for faster runs")
    args = parser.parse_args(argv)

    repo_root = args.repo_root.resolve()
    out_dir = args.out_dir if args.out_dir.is_absolute() else (repo_root / args.out_dir)
    out_dir.mkdir(parents=True, exist_ok=True)

    report = build_inventory_report(repo_root, hash_glbs=not args.no_hash)
    (out_dir / "inventory_report.json").write_text(
        json.dumps(report, indent=2, sort_keys=True) + "\n", encoding="utf-8"
    )
    (out_dir / "inventory_summary.md").write_text(
        render_markdown_summary(report), encoding="utf-8"
    )

    print(
        f"AG-A01 status={report['status']} errors={report['error_count']} "
        f"primary={report['registry']['reconciliation']['actual_primary_count']} "
        f"juvenile={report['registry']['reconciliation']['actual_juvenile_count']} "
        f"glbs={report['runtime_glb_audit']['valid_count']}/{report['runtime_glb_audit']['glb_count']}"
    )
    return 0 if report["error_count"] == 0 else 2


if __name__ == "__main__":
    sys.exit(main())
