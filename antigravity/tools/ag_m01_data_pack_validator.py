#!/usr/bin/env python3
"""AG-M01: Data-only mod / biome / era pack schema, collision & dependency validator.

Contract:
- Strictly DATA-ONLY: rejects any executable extension (.gd, .py, .sh, .so, .dll, .exe, .wasm, etc.)
  or script/executable payload keys anywhere inside a pack manifest.
- Validates pack_id namespace (`^[a-z0-9_]+$`), semver version, content kind (`biome`, `era`, `content`),
  and required metadata (`license`, `author`, `entries`).
- Checks ID collisions against BOTH the authoritative base ID set AND all other loaded packs.
- Checks dependency presence, circular dependency cycles, and produces deterministic load order.
- Provides transactional `apply_packs` / `rollback` semantics so a failed pack leaves state unchanged.

Standalone module only — NOT wired into live game until Dot reviews and integrates.
"""

from __future__ import annotations

import hashlib
import json
import re
from typing import Any

SCHEMA_VERSION = 1
VALID_PACK_KINDS = ("biome", "era", "content")
PACK_ID_RE = re.compile(r"^[a-z][a-z0-9_]{2,47}$")
SEMVER_RE = re.compile(r"^\d+\.\d+\.\d+$")
FORBIDDEN_EXTENSIONS = (".gd", ".py", ".sh", ".bat", ".ps1", ".so", ".dll", ".dylib", ".exe", ".wasm", ".js")
FORBIDDEN_KEYS = {"script", "executable", "gdscript", "autoload", "command", "shell", "eval"}


def _check_no_forbidden_keys(obj: Any, path: str = "$") -> None:
    if isinstance(obj, dict):
        for k, v in obj.items():
            kl = str(k).lower()
            if kl in FORBIDDEN_KEYS:
                raise ValueError(f"Forbidden executable key {k!r} at {path}")
            _check_no_forbidden_keys(v, f"{path}.{k}")
    elif isinstance(obj, list):
        for idx, item in enumerate(obj):
            _check_no_forbidden_keys(item, f"{path}[{idx}]")
    elif isinstance(obj, str):
        low = obj.lower().strip()
        if low.endswith(FORBIDDEN_EXTENSIONS):
            raise ValueError(f"Forbidden executable path reference {obj!r} at {path}")


def validate_pack_manifest(manifest: dict[str, Any]) -> dict[str, Any]:
    """Validate a single data-only pack manifest and return normalized summary."""
    if not isinstance(manifest, dict):
        raise ValueError("Pack manifest must be a JSON object")
    if manifest.get("schema") != SCHEMA_VERSION:
        raise ValueError(f"Unsupported pack schema: {manifest.get('schema')!r}")
    _check_no_forbidden_keys(manifest)

    pack_id = manifest.get("pack_id")
    if not isinstance(pack_id, str) or not PACK_ID_RE.match(pack_id):
        raise ValueError(f"Invalid pack_id: {pack_id!r}")
    version = manifest.get("version")
    if not isinstance(version, str) or not SEMVER_RE.match(version):
        raise ValueError(f"Invalid semver version: {version!r}")
    kind = manifest.get("kind")
    if kind not in VALID_PACK_KINDS:
        raise ValueError(f"Invalid pack kind: {kind!r}")
    for req_field in ("name", "author", "license"):
        val = manifest.get(req_field)
        if not isinstance(val, str) or not val.strip():
            raise ValueError(f"Missing required non-empty field: {req_field!r}")

    deps = manifest.get("dependencies", [])
    if not isinstance(deps, list) or any(not isinstance(d, str) or not PACK_ID_RE.match(d) for d in deps):
        raise ValueError(f"Invalid dependencies list in pack {pack_id}")
    if pack_id in deps:
        raise ValueError(f"Pack {pack_id} cannot depend on itself")

    entries = manifest.get("entries")
    if not isinstance(entries, dict):
        raise ValueError(f"Pack {pack_id} entries must be a dict")
    entry_ids: set[str] = set()
    for category, items in entries.items():
        if not isinstance(items, list):
            raise ValueError(f"Pack {pack_id} entries.{category} must be a list")
        for item in items:
            if not isinstance(item, dict) or not isinstance(item.get("id"), str) or not item["id"].strip():
                raise ValueError(f"Pack {pack_id} entries.{category} item missing valid id")
            eid = item["id"].strip()
            if not eid.startswith(f"{pack_id}:"):
                raise ValueError(
                    f"Entry id {eid!r} in pack {pack_id} must be namespaced with '{pack_id}:'"
                )
            if eid in entry_ids:
                raise ValueError(f"Duplicate entry id {eid!r} inside pack {pack_id}")
            entry_ids.add(eid)

    digest = hashlib.sha256(
        json.dumps(manifest, sort_keys=True, separators=(",", ":")).encode("utf-8")
    ).hexdigest()
    return {
        "pack_id": pack_id,
        "version": version,
        "kind": kind,
        "dependencies": sorted(set(deps)),
        "entry_ids": sorted(entry_ids),
        "digest": digest,
    }


def resolve_load_order(
    validated_packs: list[dict[str, Any]],
    base_ids: set[str] | None = None,
) -> list[str]:
    """Check cross-pack/base ID collisions, missing deps, and dependency cycles."""
    by_id: dict[str, dict[str, Any]] = {}
    for p in validated_packs:
        pid = p["pack_id"]
        if pid in by_id:
            raise ValueError(f"Duplicate pack_id: {pid}")
        by_id[pid] = p

    seen_ids: dict[str, str] = {}
    base = base_ids or set()
    for pid in sorted(by_id):
        for eid in by_id[pid]["entry_ids"]:
            if eid in base:
                raise ValueError(f"Entry id {eid!r} in pack {pid} collides with base catalog")
            if eid in seen_ids:
                raise ValueError(
                    f"Entry id {eid!r} collides between packs {seen_ids[eid]} and {pid}"
                )
            seen_ids[eid] = pid

    for pid in sorted(by_id):
        for dep in by_id[pid]["dependencies"]:
            if dep not in by_id:
                raise KeyError(f"Pack {pid} missing required dependency {dep!r}")

    # Deterministic topological sort with cycle detection
    state: dict[str, int] = {}  # 0=unvisited, 1=visiting, 2=done
    order: list[str] = []

    def visit(pid: str) -> None:
        st = state.get(pid, 0)
        if st == 2:
            return
        if st == 1:
            raise ValueError(f"Circular dependency detected involving pack {pid!r}")
        state[pid] = 1
        for dep in by_id[pid]["dependencies"]:
            visit(dep)
        state[pid] = 2
        order.append(pid)

    for pid in sorted(by_id):
        visit(pid)
    return order


class SafePackLoader:
    """Transactional data-only pack loader with atomic rollback."""

    def __init__(self, base_ids: set[str] | None = None) -> None:
        self.base_ids: set[str] = set(base_ids or set())
        self.active_packs: dict[str, dict[str, Any]] = {}
        self.active_order: list[str] = []
        self._history: list[tuple[dict[str, dict[str, Any]], list[str]]] = []

    def apply_packs(self, manifests: list[dict[str, Any]]) -> list[str]:
        """Validate all manifests atomically; commit new state or leave prior state intact."""
        validated = [validate_pack_manifest(m) for m in manifests]
        order = resolve_load_order(validated, base_ids=self.base_ids)
        snapshot = (
            {k: dict(v) for k, v in self.active_packs.items()},
            list(self.active_order),
        )
        self._history.append(snapshot)
        self.active_packs = {p["pack_id"]: p for p in validated}
        self.active_order = order
        return list(order)

    def rollback(self) -> bool:
        """Restore the previous valid pack state snapshot."""
        if not self._history:
            return False
        prev_packs, prev_order = self._history.pop()
        self.active_packs = prev_packs
        self.active_order = prev_order
        return True
