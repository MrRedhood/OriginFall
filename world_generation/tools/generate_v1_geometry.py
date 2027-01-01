#!/usr/bin/env python3
"""Reproduce approved V1 geometry derivatives outside the source tree.

Requires Blender 4.3.2 and the canonical full repository asset source (or
reversible assets_archive/<canonical path> mirror). No downloads, no source
writes, no new primary models. Fails on source, output, or coverage drift.
"""
from __future__ import annotations
import argparse
import hashlib
import json
import shutil
import subprocess
import tempfile
from pathlib import Path
from v1_glb_geometry import digest
from v1_domestic_geometry import read_domestic_rows, domestic_plan_rows

PLAN="world_generation/game/data/v1_geometry_plan.json"
OVERLAY="world_generation/game/data/v1_geometry_overlay.json"


def load_json(path):
    return json.loads(path.read_text())


def safe_rel(raw, prefix):
    rel=Path(raw)
    if rel.is_absolute() or ".." in rel.parts or tuple(rel.parts[:len(prefix)])!=prefix:
        raise ValueError(f"Unsafe geometry path: {raw}")
    return rel


def source_file(root, rel):
    # Original Git path is preferred; the archival mirror is reversible.
    candidates=[root/rel, root/"assets_archive"/rel]
    for p in candidates:
        if p.is_file():
            resolved=p.resolve()
            if not resolved.is_relative_to(root.resolve()):
                raise ValueError(f"Source escapes repository: {p}")
            return resolved
    raise FileNotFoundError(f"Canonical source or archive missing: {rel}")


def verify_result(out, expected):
    verified=0
    byte_count=0
    for path,row in expected.items():
        rel=safe_rel(row["derivative_path"],("assets","runtime","v1"))
        target=out/rel
        if not target.is_file() or not target.resolve().is_relative_to(out.resolve()):
            raise ValueError(f"Generated derivative missing: {rel}")
        if target.stat().st_size!=int(row["bytes"]) or digest(target)!=row["derivative_sha256"]:
            raise ValueError(f"Reproduced derivative hash/size mismatch: {rel}")
        verified+=1
        byte_count+=target.stat().st_size
    return verified,byte_count


def main():
    p=argparse.ArgumentParser()
    p.add_argument("--repo-root",type=Path,default=Path(__file__).resolve().parents[2])
    p.add_argument("--output",type=Path,required=True)
    p.add_argument("--blender",default="blender")
    p.add_argument("--verify-only",action="store_true")
    args=p.parse_args()
    root=args.repo_root.resolve();out=args.output.resolve()
    if out==root or out==root/"assets" or out==root/"assets/runtime" or out==root/"assets_archive" or out==root/"world_generation":
        raise ValueError("Geometry output must be a distinct isolated staging directory")
    plan=load_json(root/PLAN)
    overlay=load_json(root/OVERLAY)
    if plan.get("schema")!=1 or overlay.get("schema")!=1 or plan.get("baseline")!=overlay.get("baseline"):
        raise ValueError("Geometry plan/overlay version mismatch")
    plan["lods"] += domestic_plan_rows(root/"world_generation")
    expected={}
    for row in overlay["packs"]+read_domestic_rows(root/"world_generation"):
        path=str(safe_rel(row["repository_path"],("assets","runtime")))
        if path in expected:raise ValueError("Duplicate canonical geometry source")
        expected[path]=row
    if args.verify_only:
        count,size=verify_result(out,expected)
        print(f"V1_GEOMETRY_REPRODUCIBLE packs={count} bytes={size} verify_only=1")
        return
    version=subprocess.run([args.blender,"--version"],capture_output=True,text=True,check=True).stdout.splitlines()
    if not version or version[0].strip()!="Blender 4.3.2":
        raise RuntimeError(f"Expected exact Blender 4.3.2, got {version[:1]}")
    tools=Path(__file__).resolve().parent
    out.mkdir(parents=True,exist_ok=True)
    # All intermediate writes live in a scratch directory; a failed comparison
    # cannot be published to the staging output.
    with tempfile.TemporaryDirectory(prefix="originfall_v1_geometry_") as tmp:
        work=Path(tmp);src_dir=work/"source";src_dir.mkdir()
        canonical_rows=[]
        for row in plan["lods"]:
            canonical_rows.append((row["path"],row["sha256"],row.get("source_bytes")))
        for row in plan["buildings"]:
            canonical_rows.append((row["repository_path"],row["sha256"],row.get("bytes")))
        seen=set()
        for path,sha,size in canonical_rows:
            rel=safe_rel(path,("assets","runtime"))
            if path in seen:raise ValueError("Duplicate source in plan")
            seen.add(path)
            src=source_file(root,rel)
            if digest(src)!=sha or (size is not None and src.stat().st_size!=int(size)):
                raise ValueError(f"Canonical source changed: {rel}")
            if path in expected and expected[path]["source_sha256"]!=sha:
                raise ValueError("Overlay source hash differs from plan")
            dst=src_dir/rel;dst.parent.mkdir(parents=True,exist_ok=True);dst.symlink_to(src)
        # Foundation-proof source references are part of the regression plan.
        for row in plan["buildings"]:
            for raw in row.get("evidence_paths",[]):
                rel=safe_rel(raw,("assets",))
                src=source_file(root,rel)
                dst=src_dir/rel;dst.parent.mkdir(parents=True,exist_ok=True)
                if not dst.exists():dst.symlink_to(src)
        for mode,script,section in (
            ("lod","optimize_v1_lods_blender.py","lods"),
            ("pivot","normalize_v1_building_pivots.py","buildings")
        ):
            plan_path=work/(mode+".json")
            plan_path.write_text(json.dumps(plan[section],indent=2)+"\n")
            subprocess.run([args.blender,"-b","--factory-startup","--threads","2","--python-exit-code","2","--python",str(tools/script),"--","--plan",str(plan_path),"--root",str(src_dir),"--out",str(work/mode)],check=True)
        result={}
        reports=[load_json(work/"lod/v1_lod_report.json"),load_json(work/"pivot/v1_building_pivot_report.json")]
        for mode,report in zip(("lod","pivot"),reports):
            for row in report["reports"]:
                if not row.get("derived_path"):continue
                if row["path"] in result:raise ValueError("Duplicate generated derivative")
                result[row["path"]]=(work/mode/row["derived_path"],row)
        if set(result)!=set(expected):
            raise ValueError(f"Derivative coverage differs: missing={sorted(set(expected)-set(result))}; extra={sorted(set(result)-set(expected))}")
        for path,(src,actual) in result.items():
            row=expected[path]
            if actual["source_sha256"]!=row["source_sha256"] or src.stat().st_size!=row["bytes"] or digest(src)!=row["derivative_sha256"]:
                raise ValueError(f"Derivative not reproducible: {path}: expected {row['derivative_sha256']} actual {digest(src)}")
        # Publish only after every derivative validates.
        for path,(src,actual) in result.items():
            row=expected[path];rel=safe_rel(row["derivative_path"],("assets","runtime","v1"))
            dst=out/rel
            if dst.resolve()==source_file(root,safe_rel(path,("assets","runtime"))):
                raise ValueError("Refusing to replace canonical source with derivative")
            dst.parent.mkdir(parents=True,exist_ok=True)
            if not dst.parent.resolve().is_relative_to(out):
                raise ValueError("Derivative directory escaped output root")
            tmp_file=dst.with_suffix(".glb.tmp")
            shutil.copyfile(src,tmp_file);tmp_file.replace(dst)
        # Retain generated verification reports, not redundant source blobs.
        (out/"v1_lod_report.json").write_text(json.dumps(reports[0],indent=2)+"\n")
        (out/"v1_building_pivot_report.json").write_text(json.dumps(reports[1],indent=2)+"\n")
        count,size=verify_result(out,expected)
        print(f"V1_GEOMETRY_REPRODUCIBLE packs={count} bytes={size} source_packs={len(seen)}")

if __name__=="__main__":
    main()
