#!/usr/bin/env python3
"""Offline developer reference; does not load Godot scenes or alter gameplay."""
import argparse
import json
import re
import struct
import sys
from pathlib import Path, PurePosixPath

ID = re.compile(r"(BLD|PBL)-(\d{6})\Z")
ROW = re.compile(r"^\| ✅ \| ((?:BLD|PBL)-\d{6}) \| (.*?) \| \[[^\]]+\]\(([^)]+)\)", re.M)
TIERS = ("R0", "R1", "R2")
INDEX_REL = "docs/assets/building_visual_index"

def check(condition, message):
    if not condition:
        raise ValueError(message)

def read(path):
    def unique(pairs):
        data = {}
        for k, v in pairs:
            check(k not in data, f"duplicate JSON key {k}: {path}")
            data[k] = v
        return data
    with path.open(encoding="utf-8") as f:
        return json.load(f, object_pairs_hook=unique)

def repo_path(root, value, prefix, suffix):
    check(isinstance(value, str) and value.startswith(prefix) and value.endswith(suffix),
          f"invalid repository path: {value}")
    p = PurePosixPath(value)
    check(not p.is_absolute() and ".." not in p.parts and str(p) == value and "\\" not in value,
          f"unsafe repository path: {value}")
    return root.joinpath(*p.parts)

def bucket(identifier):
    m = ID.fullmatch(identifier)
    check(m is not None, f"invalid stable ID: {identifier}")
    return f"{m[1]}-{int(m[2]) // 100:04d}"

def lookup(index_dir, identifier):
    key = bucket(identifier)
    index = read(index_dir / "index.json")
    shard = index["shards"].get(key)
    if shard is None:
        return None
    check(shard["file"] == key + ".json", "bad shard path")
    data = read(index_dir / shard["file"])
    record = data["records"].get(identifier)
    if record is None:
        return None
    return dict(record, pack=data["packs"][record["runtime"]]) if record["status"] == "resolved" else record

def nodes_in_glb(path):
    with path.open("rb") as f:
        header = f.read(20)
        check(len(header) == 20, f"truncated GLB: {path}")
        magic, version, total, length, kind = struct.unpack("<4sIIII", header)
        check(magic == b"glTF" and version == 2 and kind == 0x4E4F534A and
              total == path.stat().st_size and 0 < length <= min(total - 20, 32 * 1024 * 1024),
              f"invalid GLB JSON: {path}")
        doc = json.loads(f.read(length))
    names = [n.get("name") for n in doc.get("nodes", []) if "mesh" in n]
    check(len(names) == len(set(names)), f"ambiguous GLB mesh nodes: {path}")
    return set(names)

def validate(root, index_dir, allow_unavailable_glb=False, allow_unavailable_status=False):
    index = read(index_dir / "index.json")
    check(index["schema"] == 1 and index["bucket_divisor"] == 100, "unsupported index schema")
    check(index["source_register"] == "completed assets.md", "wrong checked register")
    check(index["active_manifest"] == "world_generation/game/data/building_asset_manifest.json", "wrong gameplay manifest")
    expected = {}
    for identifier, name, source in ROW.findall((root / index["source_register"]).read_text(encoding="utf-8")):
        check(identifier not in expected, f"duplicate register ID {identifier}")
        expected[identifier] = (name, source)
    actual = {}
    packs = {}
    all_nodes = {}
    pack_records = {}
    unresolved = 0
    for key, meta in index["shards"].items():
        check(re.fullmatch(r"(BLD|PBL)-\d{4}", key) is not None and meta["file"] == key + ".json", f"bad shard {key}")
        shard = read(index_dir / meta["file"])
        check(shard["schema"] == 1 and len(shard["records"]) == meta["count"], f"bad shard count {key}")
        used = set()
        for identifier, r in shard["records"].items():
            check(bucket(identifier) == key and identifier not in actual, f"duplicate or mis-sharded ID {identifier}")
            check(identifier in expected and r["name"] == expected[identifier][0], f"unchecked or renamed ID {identifier}")
            actual[identifier] = r
            if r["status"] == "unresolved":
                unresolved += 1
                check("runtime" not in r and "lod_nodes" not in r and r["status_document"] == expected[identifier][1] and r["reason"],
                      f"invalid unresolved {identifier}")
                continue
            check(r["status"] == "resolved", f"unknown status {identifier}")
            runtime = r["runtime"]
            check(runtime in shard["packs"], f"missing pack {identifier}")
            p = shard["packs"][runtime]; used.add(runtime)
            check(expected[identifier][1] == p["status"], f"wrong register source {identifier}")
            check(runtime not in packs or packs[runtime] == p, f"conflicting pack metadata {runtime}")
            packs[runtime] = p
            check(set(r["lod_nodes"]) == set(TIERS) and len(set(r["lod_nodes"].values())) == 3, f"bad LODs {identifier}")
            exact = set(r["lod_nodes"].values())
            check(not (all_nodes.setdefault(runtime, set()) & exact), f"duplicate visual node {identifier}")
            all_nodes[runtime].update(exact)
            pack_records.setdefault(runtime, {})[identifier] = r["lod_nodes"]
        check(used == set(shard["packs"]), f"unreferenced pack in {key}")
    check(set(actual) == set(expected), f"register coverage mismatch: missing {set(expected)-set(actual)}")
    check(index["checked_count"] == len(actual) and index["resolved_count"] == len(actual)-unresolved and index["unresolved_count"] == unresolved,
          "index totals mismatch")
    checked_glbs = 0
    missing_glbs = []
    missing_status = []
    for runtime, p in packs.items():
        glb = repo_path(root, runtime, "assets/runtime/buildings/", ".glb")
        manifest = repo_path(root, p["manifest"], "assets/qa/", "_manifest.json")
        status = repo_path(root, p["status"], "docs/assets/", ".md")
        if not status.is_file():
            check(allow_unavailable_status, f"missing status document {status}")
            missing_status.append(p["status"])
        m = read(manifest)
        if p["node_evidence_kind"] == "manifest_records":
            check(p["node_evidence"] == p["manifest"], f"bad manifest node source {runtime}")
            source = {r["id"]: {t:r["lods"][t]["object"] for t in TIERS} for r in m["records"]}
            check(len(source) == len(m["records"]), f"duplicate source manifest IDs {runtime}")
            check(source == pack_records[runtime], f"manifest node mismatch {runtime}")
            if status.is_file():
                st = status.read_text(encoding="utf-8")
                check(runtime in st and p["manifest"] in st, f"runtime/manifest link absent from checked status {runtime}")
        elif p["node_evidence_kind"] == "geometry_nodes":
            geometry = read(repo_path(root,p["node_evidence"],"assets/qa/","_geometry.json"))
            manifest_ids = [r["id"] for r in m["assets"]]
            check(len(manifest_ids)==len(set(manifest_ids)) and set(manifest_ids)==set(pack_records[runtime]),
                  f"manifest ID mismatch {runtime}")
            geometry_names = [r["node"] for r in geometry["meshes"]]
            check(len(geometry_names)==len(set(geometry_names)) and all_nodes[runtime]==set(geometry_names),
                  f"geometry evidence mismatch {runtime}")
        else:
            raise ValueError(f"unknown evidence kind {runtime}")
        if glb.is_file():
            check(all_nodes[runtime] <= nodes_in_glb(glb), f"physical GLB node mismatch {runtime}")
            checked_glbs += 1
        else:
            check(allow_unavailable_glb, f"missing GLB {runtime}")
            missing_glbs.append(runtime)
    # The current runtime build menu may reference only a small subset of visual primaries.
    active = read(root / index["active_manifest"])
    active_ids = set()
    for p in active["packs"]:
        for identifier in p["model_ids"]:
            check(identifier not in active_ids, f"duplicate active gameplay ID {identifier}")
            active_ids.add(identifier)
            check(identifier in actual and actual[identifier]["status"] == "resolved", f"active ID unresolved {identifier}")
            r = actual[identifier]
            check(r["runtime"] == p["repository_path"] and set(r["lod_nodes"].values()) <= set(p["mesh_names"]), f"active manifest parity failure {identifier}")
    check(active["model_count"] == len(active_ids), "active count mismatch")
    return {"checked":len(actual),"resolved":len(actual)-unresolved,"unresolved":unresolved,
        "active_manifest_parity":len(active_ids),"pack_count":len(packs),"physical_glbs_checked":checked_glbs,
        "physical_glbs_not_present":len(missing_glbs),"status_documents_not_present":len(set(missing_status))}

def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--root",type=Path,default=Path.cwd())
    p.add_argument("--index-dir",type=Path)
    p.add_argument("--lookup")
    p.add_argument("--allow-unavailable-glb",action="store_true",help="fixture-only mode: report missing binaries explicitly")
    p.add_argument("--allow-unavailable-status",action="store_true",help="fixture-only mode: report missing status docs explicitly")
    a=p.parse_args()
    d=a.index_dir or a.root/INDEX_REL
    try:
        result = lookup(d,a.lookup) if a.lookup else validate(a.root,d,a.allow_unavailable_glb,a.allow_unavailable_status)
        print(json.dumps(result,indent=2,ensure_ascii=False))
    except (ValueError, OSError, KeyError, TypeError) as exc:
        print(str(exc),file=sys.stderr);return 1
    return 0

if __name__=="__main__":
    sys.exit(main())
