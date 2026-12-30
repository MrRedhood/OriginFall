#!/usr/bin/env python3
"""Compile explicitly selected, local data-only reference content packs.

Never discovers, downloads, executes or copies arbitrary pack files. The only
runtime data produced is an index of existing, checked base-catalog asset IDs.
"""
from __future__ import annotations

import argparse
import hashlib
import json
import os
import re
import stat
import unicodedata
from pathlib import Path

SOURCE_INDEX = Path("game/data/asset_profiles/search_index.json")
OUTPUT_INDEX = Path("game/data/optional_content_index.json")
DISABLED = {"schema": 1, "groups": []}
MAX_PACKS = 16
MAX_PACK_MEMBERS = 256
MAX_MEMBERS = 1024
MAX_LOCK_BYTES = 16 * 1024
MAX_MANIFEST_BYTES = 32 * 1024
MAX_INDEX_BYTES = 128 * 1024
MAX_CATALOG_BYTES = 1024 * 1024
KINDS = {"biome", "era", "mod", "originai"}
ID = re.compile(r"[a-z][a-z0-9_-]{0,31}(?:\.[a-z][a-z0-9_-]{0,31}){1,2}")
VERSION = re.compile(r"(?:0|[1-9][0-9]{0,4})\.(?:0|[1-9][0-9]{0,4})\.(?:0|[1-9][0-9]{0,4})")
ASSET = re.compile(r"[A-Za-z0-9_-]{1,40}")
SHA256 = re.compile(r"[a-f0-9]{64}")
GIT_SHA = re.compile(r"[a-f0-9]{40}")


class PackError(ValueError):
    pass


def _require(ok: bool, reason: str) -> None:
    if not ok:
        raise PackError(reason)


def _pairs(pairs):
    obj = {}
    for key, value in pairs:
        _require(key not in obj, "Duplicate JSON field: " + key)
        obj[key] = value
    return obj


def _no_constant(value):
    raise PackError("Invalid JSON constant: " + value)


def _record(value, fields, where):
    _require(type(value) is dict and set(value) == set(fields), where + ": missing/unknown fields")
    return value


def _match(pattern, value, where):
    _require(type(value) is str and pattern.fullmatch(value) is not None, where + ": malformed value")
    return value


def _text(value, max_chars, where):
    _require(type(value) is str and 1 <= len(value) <= max_chars and value == value.strip()
             and unicodedata.normalize("NFC", value) == value
             and all(c.isprintable() and not unicodedata.category(c).startswith("C") for c in value),
             where + ": invalid display text")
    return value


def _read(path: Path, budget: int):
    # A pack is not a filesystem mount. Refuse symlinks, special files and
    # arbitrary archive contents; read only the exact local JSON name.
    _require(not path.is_symlink(), f"Symlink is not an ordinary pack input: {path.name}")
    try:
        fd = os.open(path, os.O_RDONLY | getattr(os, "O_NOFOLLOW", 0) | getattr(os, "O_NONBLOCK", 0))
        with os.fdopen(fd, "rb") as f:
            st = os.fstat(f.fileno())
            _require(stat.S_ISREG(st.st_mode) and st.st_size <= budget, f"Non-regular or oversized input: {path.name}")
            raw = f.read(budget + 1)
    except OSError as exc:
        raise PackError(f"Cannot read required local input: {path.name}") from exc
    _require(0 < len(raw) <= budget, f"Empty or oversized input: {path.name}")
    try:
        obj = json.loads(raw.decode("utf-8"), object_pairs_hook=_pairs, parse_constant=_no_constant)
    except (UnicodeError, ValueError, RecursionError) as exc:
        raise PackError(f"Invalid JSON in {path.name}: {exc}") from exc
    return obj, hashlib.sha256(raw).hexdigest()


def _catalog(project):
    data, digest = _read(project / SOURCE_INDEX, MAX_CATALOG_BYTES)
    _require(type(data) is dict and type(data.get("schema")) is int and data["schema"] == 1
             and type(data.get("rows")) is list and 0 < len(data["rows"]) <= 20000,
             "Invalid base asset profile search index")
    ids = set()
    for row in data["rows"]:
        _require(type(row) is list and len(row) == 4 and all(type(v) is str and len(v) <= 300 for v in row),
                 "Invalid base asset profile row")
        asset = _match(ASSET, row[0], "Base asset ID")
        _require(asset not in ids and row[1] and row[2], "Invalid or duplicate base asset ID")
        ids.add(asset)
    return ids, digest


def _abi(project):
    path = project / "game/scripts/originai_resource_view.gd"
    _require(path.is_file() and not path.is_symlink() and path.stat().st_size <= 64*1024, "OriginAI ABI evidence unavailable")
    versions = re.findall(r"(?m)^const ABI_VERSION\s*:?=\s*([0-9]+)\s*$", path.read_text(encoding="utf-8"))
    _require(len(versions) == 1, "OriginAI ABI evidence is ambiguous")
    return int(versions[0])


def encode(value):
    return (json.dumps(value, ensure_ascii=False, sort_keys=True, separators=(",", ":")) + "\n").encode("utf-8")


def compile_packs(project: Path, pack_root: Path, lock_path: Path, source_commit: str, content_tier: str):
    """Return canonical bounded bytes and external provenance receipt."""
    _match(GIT_SHA, source_commit, "Source commit")
    _require(content_tier in {"legacy", "v1"}, "Unsupported content tier")
    _require(pack_root.is_dir() and not pack_root.is_symlink(), "Pack root must be an explicit ordinary local directory")
    known_ids, catalog_sha = _catalog(project)
    lock, lock_sha = _read(lock_path, MAX_LOCK_BYTES)
    _record(lock, {"schema", "source_commit", "content_tier", "catalog_sha256", "enabled"}, "Pack lock")
    _require(type(lock["schema"]) is int and lock["schema"] == 1, "Unsupported lock schema")
    _require(lock["source_commit"] == source_commit and lock["content_tier"] == content_tier
             and lock["catalog_sha256"] == catalog_sha, "Lock does not match exact source commit, tier and base catalog SHA")
    enabled = lock["enabled"]
    _require(type(enabled) is list and len(enabled) <= MAX_PACKS, "Enabled pack count exceeded")
    pinned = {}
    for row in enabled:
        _record(row, {"id", "version", "manifest_sha256"}, "Enabled pack")
        pid = _match(ID, row["id"], "Pack ID")
        _match(VERSION, row["version"], "Pack version")
        _match(SHA256, row["manifest_sha256"], "Manifest SHA")
        _require(pid not in pinned, "Duplicate enabled pack")
        pinned[pid] = row

    groups = {}
    total = 0
    for pid in sorted(pinned):
        pin = pinned[pid]
        manifest, manifest_sha = _read(pack_root / (pid + ".json"), MAX_MANIFEST_BYTES)
        _require(manifest_sha == pin["manifest_sha256"], "Manifest SHA mismatch: " + pid)
        fields = {"schema", "id", "version", "kind", "scope", "title", "description", "dependencies", "asset_ids"}
        _require(type(manifest) is dict, "Invalid manifest: " + pid)
        kind = manifest.get("kind")
        _require(type(kind) is str and kind in KINDS, "Unsupported pack kind: " + pid)
        if kind == "originai":
            fields.add("originai_abi")
        _record(manifest, fields, pid)
        _require(type(manifest["schema"]) is int and manifest["schema"] == 1 and manifest["scope"] == "reference_only"
                 and manifest["id"] == pid and manifest["version"] == pin["version"],
                 "Manifest schema, ID, version or scope mismatch: " + pid)
        _text(manifest["title"], 60, pid + " title")
        _text(manifest["description"], 240, pid + " description")
        members = manifest["asset_ids"]
        _require(type(members) is list and 1 <= len(members) <= MAX_PACK_MEMBERS,
                 "Invalid pack membership count: " + pid)
        ids = set()
        for asset in members:
            _match(ASSET, asset, "Member ID")
            _require(asset in known_ids and asset not in ids, "Unknown/duplicate canonical asset ID: " + asset)
            ids.add(asset)
        total += len(ids)
        _require(total <= MAX_MEMBERS, "Total pack membership budget exceeded")
        deps = manifest["dependencies"]
        _require(type(deps) is list and len(deps) < MAX_PACKS, "Dependency count exceeded")
        dep_ids = set()
        for dep in deps:
            _record(dep, {"id", "version"}, "Dependency")
            key = _match(ID, dep["id"], "Dependency ID")
            version = _match(VERSION, dep["version"], "Dependency version")
            _require(key != pid and key not in dep_ids and key in pinned and pinned[key]["version"] == version,
                     "Missing, duplicate, self or incompatible dependency: " + key)
            dep_ids.add(key)
        row = {"id": pid, "version": pin["version"], "kind": kind, "scope": "reference_only",
               "title": manifest["title"], "description": manifest["description"], "asset_ids": sorted(ids),
               "dependencies": sorted(deps, key=lambda d:d["id"]), "manifest_sha256": manifest_sha}
        if kind == "originai":
            _require(type(manifest["originai_abi"]) is int and manifest["originai_abi"] == _abi(project),
                     "Unsupported OriginAI ABI declaration")
            row["originai_abi"] = manifest["originai_abi"]
        groups[pid] = row

    # Dependency resolution is bounded and stable. The lock, not dependency
    # discovery, authorizes all enabled packages. No implicit activation.
    pending = set(groups)
    order = []
    while pending:
        ready = sorted(pid for pid in pending if all(dep["id"] not in pending for dep in groups[pid]["dependencies"]))
        _require(bool(ready), "Pack dependency cycle")
        order.extend(ready)
        pending.difference_update(ready)

    result = {"schema": 1, "source_commit": source_commit, "content_tier": content_tier,
              "catalog_sha256": catalog_sha, "groups": [groups[pid] for pid in order]} if groups else DISABLED
    raw = encode(result)
    _require(len(raw) <= MAX_INDEX_BYTES, "Compiled optional content index budget exceeded")
    receipt = {"schema": 1, "scope": "reference_only", "enabled_count": len(groups), "member_count": total,
               "lock_sha256": lock_sha, "catalog_sha256": catalog_sha, "index_sha256": hashlib.sha256(raw).hexdigest(),
               "index_bytes": len(raw), "ordered_packs": [{"id": i, "version": groups[i]["version"],
               "manifest_sha256": groups[i]["manifest_sha256"]} for i in order],
               "native_module_loaded": False, "simulation_authority_changed": False}
    return raw, receipt


def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--project", required=True, type=Path)
    ap.add_argument("--pack-root", required=True, type=Path)
    ap.add_argument("--lock", required=True, type=Path)
    ap.add_argument("--source-commit", required=True)
    ap.add_argument("--content-tier", choices=("legacy", "v1"), default="legacy")
    ap.add_argument("--output", type=Path, help="New index file; omitted for verification-only")
    args = ap.parse_args()
    raw, receipt = compile_packs(args.project, args.pack_root, args.lock, args.source_commit, args.content_tier)
    if args.output:
        with args.output.open("xb") as f:
            f.write(raw)
    print("OPTIONAL_CONTENT_PACK_QA " + json.dumps(receipt, sort_keys=True))


if __name__ == "__main__":
    main()
