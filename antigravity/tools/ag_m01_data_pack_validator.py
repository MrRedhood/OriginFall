#!/usr/bin/env python3
"""AG-M01 (v2 hardened): Data-only mod / biome / era pack validator & loader.

Addresses all 7 adversarial findings in Dot's `antigravity/modules/AG-M01/dot_review_20270101.md`:
1. Strict allowlist schema at top-level and entry-level (no unknown fields, no arbitrary paths,
   no `..`, URL schemes, query/fragment suffixes, `.gdc`, `.pck`, or executable extensions).
2. Strict `bool` rejection on `schema` (`type(schema) is int and schema == 1`), `\\Z`-anchored
   regexes (rejects trailing newlines), and recursive finite-only value validation (rejects `NaN`/`Inf`).
3. Strict namespaced entry ID regex (`^[a-z][a-z0-9_]{2,47}:[a-z][a-z0-9_]{0,63}\\Z`) — rejects
   empty suffixes, bidi/control chars, and arbitrary Unicode.
4. Pinned dependencies (`dict[pack_id, semver]` — rejects duplicate deps and requires exact version
   match against loaded packs; each semver segment capped at `0..999`).
5. Enforces OriginFall mobile reference-pack limits: `MAX_PACKS = 16`,
   `MAX_ENTRIES_PER_PACK = 256`, `MAX_TOTAL_ENTRIES = 1_024`.
6. Immutable deep-copied snapshots in `SafePackLoader` with re-validation on `rollback()`.
7. `resolve_load_order()` validates raw manifests directly — never trusts caller-fabricated
   "validated" summary dicts.

Standalone design reference only — does NOT replace `optional_content_packs.py`.
"""

from __future__ import annotations

import copy
import hashlib
import json
import math
import re
from typing import Any

SCHEMA_VERSION = 1
VALID_PACK_KINDS = ("biome", "era", "content")
VALID_ENTRY_CATEGORIES = ("biomes", "eras", "profiles", "recipes")

MAX_PACKS = 16
MAX_ENTRIES_PER_PACK = 256
MAX_TOTAL_ENTRIES = 1_024

ALLOWED_MANIFEST_KEYS = {
    "schema", "pack_id", "version", "kind", "name", "author", "license", "dependencies", "entries",
}
ALLOWED_ENTRY_KEYS = {"id", "name", "description", "asset_ref"}

PACK_ID_RE = re.compile(r"\A[a-z][a-z0-9_]{2,47}\Z")
ENTRY_SUFFIX_RE = re.compile(r"\A[a-z][a-z0-9_]{0,63}\Z")
SEMVER_RE = re.compile(r"\A(\d{1,3})\.(\d{1,3})\.(\d{1,3})\Z")
SAFE_ASSET_REF_RE = re.compile(r"\A[a-z0-9][a-z0-9_/\-]{0,120}\.(glb|png|webp|jpg|json)\Z")
CTRL_OR_BIDI_RE = re.compile(r"[\x00-\x1f\x7f-\x9f\u200b-\u200f\u202a-\u202e\u2066-\u2069]")


def _check_finite_recursive(obj: Any, path: str = "$") -> None:
    if isinstance(obj, float) and not math.isfinite(obj):
        raise ValueError(f"Non-finite float {obj!r} at {path}")
    if isinstance(obj, dict):
        for k, v in obj.items():
            if not isinstance(k, str):
                raise ValueError(f"Non-string key {k!r} at {path}")
            _check_finite_recursive(v, f"{path}.{k}")
    elif isinstance(obj, list):
        for idx, item in enumerate(obj):
            _check_finite_recursive(item, f"{path}[{idx}]")


def _check_clean_text(val: Any, field_name: str, max_len: int = 200) -> str:
    if not isinstance(val, str):
        raise ValueError(f"{field_name} must be a string")
    if not val.strip():
        raise ValueError(f"{field_name} must be non-empty")
    if len(val) > max_len:
        raise ValueError(f"{field_name} exceeds max length {max_len}")
    if CTRL_OR_BIDI_RE.search(val):
        raise ValueError(f"{field_name} contains forbidden control or bidi characters")
    return val


def _check_semver(version: Any, field_name: str = "version") -> str:
    if not isinstance(version, str):
        raise ValueError(f"{field_name} must be a string")
    m = SEMVER_RE.match(version)
    if not m:
        raise ValueError(f"Invalid pinned semver {field_name}: {version!r}")
    return version


def _check_safe_asset_ref(ref: Any, field_name: str) -> str:
    if not isinstance(ref, str):
        raise ValueError(f"{field_name} must be a string")
    if ".." in ref or "\\" in ref or ":" in ref or "?" in ref or "#" in ref:
        raise ValueError(f"Forbidden path syntax in {field_name}: {ref!r}")
    if not SAFE_ASSET_REF_RE.match(ref):
        raise ValueError(f"Asset ref {ref!r} does not match strict safe allowlist")
    return ref


def validate_pack_manifest(manifest: dict[str, Any]) -> dict[str, Any]:
    """Validate a single data-only pack manifest with strict allowlists and bounds."""
    if not isinstance(manifest, dict):
        raise ValueError("Pack manifest must be a JSON object")
    _check_finite_recursive(manifest)

    extra_keys = set(manifest.keys()) - ALLOWED_MANIFEST_KEYS
    if extra_keys:
        raise ValueError(f"Unknown top-level manifest keys: {sorted(extra_keys)}")

    schema = manifest.get("schema")
    if type(schema) is not int or schema != SCHEMA_VERSION:
        raise ValueError(f"Invalid pack schema: {schema!r}")

    pack_id = manifest.get("pack_id")
    if not isinstance(pack_id, str) or not PACK_ID_RE.match(pack_id):
        raise ValueError(f"Invalid pack_id: {pack_id!r}")

    version = _check_semver(manifest.get("version"), "version")

    kind = manifest.get("kind")
    if kind not in VALID_PACK_KINDS:
        raise ValueError(f"Invalid pack kind: {kind!r}")

    _check_clean_text(manifest.get("name"), "name", max_len=100)
    _check_clean_text(manifest.get("author"), "author", max_len=100)
    _check_clean_text(manifest.get("license"), "license", max_len=80)

    deps = manifest.get("dependencies", {})
    if not isinstance(deps, dict):
        raise ValueError(f"Pack {pack_id} dependencies must be a dict mapping pack_id -> pinned semver")
    norm_deps: dict[str, str] = {}
    for dep_id, dep_ver in sorted(deps.items()):
        if not isinstance(dep_id, str) or not PACK_ID_RE.match(dep_id):
            raise ValueError(f"Invalid dependency pack_id {dep_id!r} in {pack_id}")
        if dep_id == pack_id:
            raise ValueError(f"Pack {pack_id} cannot depend on itself")
        norm_deps[dep_id] = _check_semver(dep_ver, f"dependencies.{dep_id}")

    entries = manifest.get("entries")
    if not isinstance(entries, dict):
        raise ValueError(f"Pack {pack_id} entries must be a dict")
    extra_cats = set(entries.keys()) - set(VALID_ENTRY_CATEGORIES)
    if extra_cats:
        raise ValueError(f"Unsupported entry categories in {pack_id}: {sorted(extra_cats)}")

    entry_ids: set[str] = set()
    for category, items in sorted(entries.items()):
        if not isinstance(items, list):
            raise ValueError(f"Pack {pack_id} entries.{category} must be a list")
        for item in items:
            if not isinstance(item, dict):
                raise ValueError(f"Pack {pack_id} entries.{category} item must be a dict")
            item_extra = set(item.keys()) - ALLOWED_ENTRY_KEYS
            if item_extra:
                raise ValueError(f"Unknown keys in {pack_id} entries.{category}: {sorted(item_extra)}")
            eid = item.get("id")
            if not isinstance(eid, str) or CTRL_OR_BIDI_RE.search(eid):
                raise ValueError(f"Invalid entry id {eid!r} in {pack_id}")
            prefix_expected = f"{pack_id}:"
            if not eid.startswith(prefix_expected):
                raise ValueError(f"Entry id {eid!r} in {pack_id} must start with {prefix_expected!r}")
            suffix = eid[len(prefix_expected):]
            if not ENTRY_SUFFIX_RE.match(suffix):
                raise ValueError(f"Invalid entry id suffix {suffix!r} in {pack_id}")
            if eid in entry_ids:
                raise ValueError(f"Duplicate entry id {eid!r} inside {pack_id}")
            if "name" in item:
                _check_clean_text(item["name"], f"{eid}.name", max_len=100)
            if "description" in item:
                _check_clean_text(item["description"], f"{eid}.description", max_len=240)
            if "asset_ref" in item:
                _check_safe_asset_ref(item["asset_ref"], f"{eid}.asset_ref")
            entry_ids.add(eid)

    if len(entry_ids) > MAX_ENTRIES_PER_PACK:
        raise ValueError(f"Pack {pack_id} exceeds MAX_ENTRIES_PER_PACK ({MAX_ENTRIES_PER_PACK})")

    canonical = json.dumps(manifest, sort_keys=True, separators=(",", ":"), allow_nan=False)
    digest = hashlib.sha256(canonical.encode("utf-8")).hexdigest()
    return {
        "pack_id": pack_id,
        "version": version,
        "kind": kind,
        "dependencies": norm_deps,
        "entry_ids": tuple(sorted(entry_ids)),
        "digest": digest,
    }


def resolve_load_order(
    raw_manifests: list[dict[str, Any]],
    base_ids: set[str] | None = None,
) -> tuple[list[str], dict[str, dict[str, Any]]]:
    """Validate raw manifests from scratch, check bounds/collisions/version pins/cycles."""
    if not isinstance(raw_manifests, list):
        raise ValueError("raw_manifests must be a list")
    if len(raw_manifests) > MAX_PACKS:
        raise ValueError(f"Pack count {len(raw_manifests)} exceeds MAX_PACKS ({MAX_PACKS})")

    by_id: dict[str, dict[str, Any]] = {}
    total_entries = 0
    for raw in raw_manifests:
        v = validate_pack_manifest(raw)
        pid = v["pack_id"]
        if pid in by_id:
            raise ValueError(f"Duplicate pack_id: {pid}")
        total_entries += len(v["entry_ids"])
        if total_entries > MAX_TOTAL_ENTRIES:
            raise ValueError(f"Total entries exceed MAX_TOTAL_ENTRIES ({MAX_TOTAL_ENTRIES})")
        by_id[pid] = v

    seen_ids: dict[str, str] = {}
    base = base_ids or set()
    for pid in sorted(by_id):
        for eid in by_id[pid]["entry_ids"]:
            if eid in base:
                raise ValueError(f"Entry id {eid!r} in {pid} collides with base catalog")
            if eid in seen_ids:
                raise ValueError(f"Entry id {eid!r} collides between {seen_ids[eid]} and {pid}")
            seen_ids[eid] = pid

    for pid in sorted(by_id):
        for dep_id, pinned_ver in sorted(by_id[pid]["dependencies"].items()):
            if dep_id not in by_id:
                raise KeyError(f"Pack {pid} missing required dependency {dep_id!r}")
            if by_id[dep_id]["version"] != pinned_ver:
                raise ValueError(
                    f"Pack {pid} requires {dep_id}=={pinned_ver}, found {by_id[dep_id]['version']}"
                )

    state: dict[str, int] = {}
    order: list[str] = []

    def visit(pid: str) -> None:
        st = state.get(pid, 0)
        if st == 2:
            return
        if st == 1:
            raise ValueError(f"Circular dependency detected involving pack {pid!r}")
        state[pid] = 1
        for dep_id in sorted(by_id[pid]["dependencies"]):
            visit(dep_id)
        state[pid] = 2
        order.append(pid)

    for pid in sorted(by_id):
        visit(pid)
    return order, by_id


class SafePackLoader:
    """Transactional data-only pack loader with immutable deep-copied snapshots."""

    def __init__(self, base_ids: set[str] | None = None) -> None:
        self.base_ids: frozenset[str] = frozenset(base_ids or ())
        self._active_raw: list[dict[str, Any]] = []
        self.active_order: list[str] = []
        self.active_packs: dict[str, dict[str, Any]] = {}
        self._history: list[list[dict[str, Any]]] = []

    def apply_packs(self, raw_manifests: list[dict[str, Any]]) -> list[str]:
        copied = copy.deepcopy(raw_manifests)
        order, by_id = resolve_load_order(copied, base_ids=set(self.base_ids))
        self._history.append(copy.deepcopy(self._active_raw))
        self._active_raw = copied
        self.active_order = order
        self.active_packs = by_id
        return list(order)

    def rollback(self) -> bool:
        if not self._history:
            return False
        prev_raw = self._history.pop()
        order, by_id = resolve_load_order(prev_raw, base_ids=set(self.base_ids))
        self._active_raw = prev_raw
        self.active_order = order
        self.active_packs = by_id
        return True
