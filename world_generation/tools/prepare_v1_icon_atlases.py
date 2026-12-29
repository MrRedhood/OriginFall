#!/usr/bin/env python3
"""Losslessly repack only oversized UI icon sheets inside an isolated V1 stage.

Canonical PNGs and canonical resource bindings remain untouched. Individual
icons stay the same pixel dimensions and bytes; staged atlas rects are
remapped to at most 1024x1024 sheets. UI icons are not 3D ETC2 textures.
"""
from __future__ import annotations

from collections import defaultdict
import hashlib
import json
from pathlib import Path
import re

from audit_runtime_glb_textures import image_info

ATLAS_CAP=1024
ICON_CAP=256
DATA=Path("game/data/resource_icon_bindings.json")
ROOT=Path("game/resource_icons")


def digest(path):
    with path.open("rb") as f:return hashlib.file_digest(f,"sha256").hexdigest()


def need(ok,message):
    if not ok: raise ValueError(message)


def repack_oversize(stage:Path, report:dict)->dict:
    from PIL import Image
    # This accepts the already source-verified isolated export, never the
    # repository's world_generation directory.
    path=stage/DATA
    if not path.is_file():
        return {"source_atlases":0,"active_atlases":0,"split_atlases":0,"icon_cells":0}
    data=json.loads(path.read_text(encoding="utf-8"))
    need(data.get("schema")==1 and isinstance(data.get("packs"),dict),"unsupported resource icon binding schema")
    original_hash=digest(path)
    original_bytes=path.stat().st_size
    records=[]
    for key in ("assets","resources"):
        records.extend(data.get(key,{}).values())
    refs=defaultdict(list)
    for row in records:
        need(isinstance(row,dict) and row.get("pack") in data["packs"],"invalid icon reference")
        rect=row.get("rect")
        need(isinstance(rect,list) and len(rect)==4 and all(type(x) is int and x>=0 for x in rect)
             and 0<rect[2]<=ICON_CAP and 0<rect[3]<=ICON_CAP,"individual UI icon exceeds 256px cap")
        refs[row["pack"]].append(row)
    manifest={Path(row["target"]).name:row for row in report.get("icon_atlases",[])}
    need(set(manifest)==set(data["packs"]),"resource icon manifest and staged registry mismatch")
    source_total=sum(r["actual_bytes"] for r in manifest.values())
    result=[]
    split_count=0
    cells=0
    for name in sorted(list(data["packs"])):
        pack=data["packs"][name]
        row=manifest[name]
        old_path=stage/ROOT/name
        need(re.fullmatch(r"[A-Za-z0-9._-]+\.png",name) and old_path.is_file() and not old_path.is_symlink(),
             "unsafe resource icon filename")
        need(digest(old_path)==row["actual_sha256"]==pack["sha256"],"staged icon input hash mismatch")
        w,h,alpha,mime=image_info(old_path.read_bytes())
        need(mime=="image/png","resource icon is not PNG")
        unique=sorted({tuple(r["rect"]) for r in refs[name]},key=lambda v:(v[1],v[0],v[2],v[3]))
        for x,y,rw,rh in unique:
            need(x+rw<=w and y+rh<=h,"icon rectangle outside atlas")
        cells+=len(unique)
        if max(w,h)<=ATLAS_CAP:
            result.append(row)
            continue
        need(max(w,h)<=8192 and w*h<=32*1024**2,"oversized icon atlas decoder safety cap")
        split_count+=1
        placements={}
        pages=[]
        # Deterministic shelf placement, no resizing or interpolation.
        page=[];x=0;y=0;row_h=0
        for rect in unique:
            rw,rh=rect[2:]
            if x+rw>ATLAS_CAP:
                x=0;y+=row_h;row_h=0
            if y+rh>ATLAS_CAP:
                pages.append(page);page=[];x=0;y=0;row_h=0
            page.append((rect,x,y))
            x+=rw;row_h=max(row_h,rh)
        if page:pages.append(page)
        need(pages and len(pages)<=16,"icon atlas split page count outside budget")
        with Image.open(old_path) as original:
            original=original.convert("RGBA")
            for index,page in enumerate(pages):
                out_name=old_path.stem+f"_v1_{index:02}.png"
                out_path=stage/ROOT/out_name
                need(not out_path.exists() and out_name not in data["packs"],"V1 icon derivative filename collision")
                width=max(x+rect[2] for rect,x,y in page)
                height=max(y+rect[3] for rect,x,y in page)
                canvas=Image.new("RGBA",(width,height),(0,0,0,0))
                for rect,px,py in page:
                    sx,sy,rw,rh=rect
                    icon=original.crop((sx,sy,sx+rw,sy+rh))
                    canvas.paste(icon,(px,py))
                    placements[rect]=(out_name,[px,py,rw,rh])
                canvas.save(out_path,format="PNG",compress_level=6)
                # Verify exact pixel reconstruction in every icon rectangle.
                with Image.open(out_path) as checked:
                    checked=checked.convert("RGBA")
                    for rect,px,py in page:
                        sx,sy,rw,rh=rect
                        need(checked.crop((px,py,px+rw,py+rh)).tobytes()==original.crop((sx,sy,sx+rw,sy+rh)).tobytes(),
                             "repacked icon pixels changed")
                output_hash=digest(out_path)
                data["packs"][out_name]=dict(pack,sha256=output_hash,source_repository_path=pack["repository_path"],source_sha256=pack["sha256"],v1_derivative=True)
                result.append({"repo_path":row["repo_path"],"target":(ROOT/out_name).as_posix(),
                               "expected_bytes":None,"actual_bytes":out_path.stat().st_size,"actual_sha256":output_hash,
                               "canonical_sha256":row["actual_sha256"],"canonical_bytes":row["actual_bytes"],
                               "verified_git_blob_sha1":row.get("verified_git_blob_sha1"),"v1_lossless_icon_derivative":True,
                               "width":width,"height":height})
        for r in refs[name]:
            target,rect=placements[tuple(r["rect"])]
            r["pack"]=target;r["rect"]=rect
        del data["packs"][name]
        # This is a copied file in the generated isolated stage only. The
        # canonical repository source and its path are retained.
        old_path.unlink()
    if split_count:
        path.write_text(json.dumps(data,indent=2,ensure_ascii=False)+"\n",encoding="utf-8")
        index=next(x for x in report["runtime_sources"] if x["path"]==DATA.as_posix())
        need(index["sha256"]==original_hash,"icon index provenance mismatch")
        index.update(canonical_sha256=original_hash,canonical_bytes=original_bytes,
                     sha256=digest(path),bytes=path.stat().st_size,derived_v1_icon_index=True)
        report["runtime_data_bytes"]+=path.stat().st_size-original_bytes
    report["icon_atlases"]=result
    report["icon_bytes"]=sum(r["actual_bytes"] for r in result)
    return {"source_atlases":len(manifest),"active_atlases":len(result),"split_atlases":split_count,
            "icon_cells":cells,"before_bytes":source_total,"after_bytes":report["icon_bytes"],
            "individual_icons_max_px":ICON_CAP,"atlas_max_px":ATLAS_CAP,"pixel_identity_verified":True}
