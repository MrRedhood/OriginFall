#!/usr/bin/env python3
"""Actual host QA: isolated opt-in stage, same checked core content, real guide.

Uses an already imported ordinary legacy stage solely as a cache donor. It
does not download additional art, modify the baseline, build/publish an APK,
or touch any player save.
"""
from __future__ import annotations

import argparse
import hashlib
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys

from optional_content_packs import SOURCE_INDEX, OUTPUT_INDEX, encode


def need(ok, reason):
    if not ok:
        raise ValueError(reason)


def sha256(path):
    h=hashlib.sha256()
    with path.open("rb") as f:
        for data in iter(lambda:f.read(1<<20),b""):
            h.update(data)
    return h.hexdigest()


def receipt(base, enabled, commit):
    """Compare exact normal and opt-in stage receipts; only the index may differ."""
    need(base["source_commit"]==enabled["source_commit"]==commit and base["content_tier"]==enabled["content_tier"]=="legacy",
         "QA stages are not the same exact legacy source")
    need(base["source_git_verification"]==enabled["source_git_verification"]=="verified_exact_commit" and
         base["verified_git_blob_count"]==enabled["verified_git_blob_count"], "Exact Git verification mismatch")
    need("optional_content" not in base and enabled["optional_content"]["enabled_count"]==4,
         "Expected ordinary disabled and explicit four-group stages")
    for key in ("asset_packs","icon_atlases","raw_glb_bytes","icon_bytes"):
        need(base[key]==enabled[key],"Optional reference packs changed actual core content: "+key)
    normal={row["path"]:row for row in base["runtime_sources"]}
    new={row["path"]:row for row in enabled["runtime_sources"]}
    need(set(normal)==set(new),"Optional stage added/removed runtime file paths")
    index=OUTPUT_INDEX.as_posix()
    for rel in sorted(normal):
        if rel==index:continue
        need(normal[rel]==new[rel],"Optional stage changed canonical runtime source: "+rel)
    need(new[index]["canonical_sha256"]==normal[index]["sha256"] and new[index]["canonical_git_blob_sha1"]==normal[index]["verified_git_blob_sha1"] and
         new[index]["sha256"]==enabled["optional_content"]["index_sha256"] and new[index]["generated_external_reference_index"] is True,
         "Generated index did not preserve separate canonical provenance")
    need(enabled["runtime_data_bytes"]-base["runtime_data_bytes"]==new[index]["bytes"]-normal[index]["bytes"],
         "Optional index size accounting mismatch")


def main():
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--repo-root",required=True,type=Path)
    ap.add_argument("--base-stage",required=True,type=Path)
    ap.add_argument("--workdir",required=True,type=Path)
    ap.add_argument("--godot",default="godot")
    args=ap.parse_args()
    root=args.repo_root.resolve();base=args.base_stage.resolve();work=args.workdir.resolve()
    need(not work.exists() and not work.is_relative_to(root) and not work.is_relative_to(base),"QA workdir must be new and isolated")
    commit=subprocess.check_output(["git","-C",str(root),"rev-parse","HEAD"],text=True,timeout=60).strip()
    baseline=json.loads(base.with_name(base.name+".manifest.json").read_text(encoding="utf-8"))
    need(baseline["source_commit"]==commit and baseline["content_tier"]=="legacy" and "optional_content" not in baseline and
         baseline["source_git_verification"]=="verified_exact_commit" and (base/".godot/imported").is_dir(),
         "Import an ordinary exact legacy stage first")
    work.mkdir()
    project=root/"world_generation"
    fixture=work/"fixtures";fixture.mkdir()
    rows=[("qa.woodland","biome","Woodland reference",["BLD-001280","BLD-001281"],[]),
          ("qa.early","era","Early settlement",["BLD-000003","BLD-000004"],[{"id":"qa.woodland","version":"1.0.0"}]),
          ("qa.farmland","mod","Farming collection",["PLT-000001","PAN-000001"],[]),
          ("qa.native_ref","originai","OriginAI ABI 20 reference",["CIT-SPC-000001-adult-female-01"],[])]
    known={row[0] for row in json.loads((project/SOURCE_INDEX).read_text(encoding="utf-8"))["rows"]}
    pins=[]
    for pid,kind,title,members,deps in rows:
        need(set(members)<=known,"Missing canonical QA fixture ID")
        doc={"schema":1,"id":pid,"version":"1.0.0","kind":kind,"scope":"reference_only","title":title,
             "description":"QA-only existing reference collection; no gameplay changes.","dependencies":deps,"asset_ids":members}
        if kind=="originai":doc["originai_abi"]=20
        raw=encode(doc);(fixture/(pid+".json")).write_bytes(raw)
        pins.append({"id":pid,"version":"1.0.0","manifest_sha256":hashlib.sha256(raw).hexdigest()})
    lock=work/"enabled-lock.json"
    lock.write_bytes(encode({"schema":1,"source_commit":commit,"content_tier":"legacy",
                            "catalog_sha256":sha256(project/SOURCE_INDEX),"enabled":pins}))
    stage=work/"project"
    env=dict(os.environ,PYTHONDONTWRITEBYTECODE="1")
    for key,folder in (("XDG_DATA_HOME","data"),("XDG_CACHE_HOME","cache"),("XDG_CONFIG_HOME","config")):
        path=work/folder;path.mkdir();env[key]=str(path)

    def run(label, cmd, timeout):
        path=work/(label+".log")
        with path.open("wb") as f:
            result=subprocess.run(cmd,stdout=f,stderr=subprocess.STDOUT,timeout=timeout,env=env)
        body=path.read_text(encoding="utf-8",errors="replace")
        need(result.returncode==0 and not re.search(r"SCRIPT ERROR:|Parse Error:|Failed to load script|^ERROR:",body,re.M),
             "Failed "+label+"; see "+str(path))
        return body

    run("stage", [sys.executable,str(project/"tools/stage_android_preview.py"),"--repo-root",str(root),
                   "--source-commit",commit,"--output",str(stage),"--optional-pack-root",str(fixture),
                   "--optional-pack-lock",str(lock)],300)
    generated=json.loads(stage.with_name(stage.name+".manifest.json").read_text(encoding="utf-8"))
    receipt(baseline,generated,commit)
    index=stage/OUTPUT_INDEX
    need(sha256(index)==generated["optional_content"]["index_sha256"],"Actual staged optional index SHA mismatch")
    # Avoid re-importing every identical GLB on the host. Sidecars/cache are
    # copied only after all source/runtime pack hashes have matched exactly.
    # Even if Godot decides to reimport, the source is available offline.
    shutil.copytree(base/".godot",stage/".godot",symlinks=False)
    for src in base.rglob("*.import"):
        rel=src.relative_to(base)
        if ".godot" in rel.parts:continue
        dst=stage/rel
        if dst.with_suffix("").is_file():shutil.copy2(src,dst)
    tests=stage/"game/tests";tests.mkdir(exist_ok=True,parents=True)
    for name in ["verify_optional_content_profiles","verify_lazy_world_guide"]:
        shutil.copy2(project/"game/tests"/(name+".gd"),tests/(name+".gd"))
    run("import",[args.godot,"--headless","--path",str(stage),"--editor","--import"],900)
    output=run("profile",[args.godot,"--headless","--path",str(stage),"--script",
                          "res://game/tests/verify_optional_content_profiles.gd","--","--optional-enabled"],180)
    marker=re.findall(r"^OPTIONAL_CONTENT_PROFILE_QA checks=(\d+) failures=0 enabled=true groups=4 canonical_assets=(\d+)$",output,re.M)
    need(len(marker)==1 and int(marker[0][0])>=39 and int(marker[0][1])>0,"Missing complete opt-in Godot guide proof")
    lazy=run("lazy-guide",[args.godot,"--headless","--path",str(stage),"--script",
                          "res://game/tests/verify_lazy_world_guide.gd"],180)
    need(re.search(r"^LAZY_GUIDE checks=\d+ failures=0 ",lazy,re.M),"Missing existing guide regression receipt")
    proof={"source_commit":commit,"source_verified":True,"core_asset_packs":len(generated["asset_packs"]),
           "raw_glb_bytes":generated["raw_glb_bytes"],"canonical_assets":int(marker[0][1]),
           "profile_checks":int(marker[0][0]),"optional":generated["optional_content"],"new_runtime_asset_packs":0}
    (work/"report.json").write_text(json.dumps(proof,indent=2)+"\n",encoding="utf-8")
    print("OPTIONAL_CONTENT_STAGE_QA "+json.dumps(proof,sort_keys=True))


if __name__=="__main__":
    main()
