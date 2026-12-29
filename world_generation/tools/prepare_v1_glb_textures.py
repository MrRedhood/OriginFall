#!/usr/bin/env python3
"""Create non-destructive Android texture derivatives for selected V1 GLBs.

The source GLB is never modified. Only exclusive image byte ranges may be
replaced; glTF node, skin, accessor, mesh, sampler, material, UV and animation
records are preserved (buffer offsets shift transparently). Opaque albedo PNG
may become JPEG only after alpha/role proof; alpha/PBR maps are lossless PNG
after downscaling. Report records original and derivative digests and actual
embedded dimensions. Requires Pillow only for transformation, not audit.
"""
from __future__ import annotations

import argparse
from collections import Counter
import copy
import hashlib
import io
import json
import math
from pathlib import Path
import re
import shutil
import struct
import tempfile
import warnings

from audit_runtime_glb_textures import (
    AuditError, BIN_CHUNK, JSON_CHUNK, MAX_GLB_BYTES, inspect_glb, image_data,
    image_info, need, sha256, reconstruct_split,
)

MAX_DECODE_DIMENSION = 8192
MAX_DECODE_PIXELS = 32 * 1024**2
POLICY = "originfall_v1_texture_cap_v1"


def resize_dimensions(width, height, cap):
    if max(width, height) <= cap:
        return width, height
    return max(1, (width * cap + max(width, height)//2)//max(width,height)), max(1, (height * cap + max(width,height)//2)//max(width,height))


def pure_opaque_albedo(row):
    return bool(row["uses"]) and all(u["role"] == "baseColor" and u["alpha_mode"] == "OPAQUE" for u in row["uses"])


def normal_only(row):
    return bool(row["uses"]) and all(u["role"] == "normalTexture" for u in row["uses"])


def rewrite_image(raw: bytes, row: dict) -> tuple[bytes, str, dict]:
    """Return image bytes + MIME + precise operation receipt."""
    w,h = row["width"],row["height"]
    width,height = resize_dimensions(w,h,row["dimension_cap"])
    must_resize = (width,height)!=(w,h)
    maybe_albedo_png = row["mime"]=="image/png" and pure_opaque_albedo(row)
    notes = {"old_width":w,"old_height":h,"old_mime":row["mime"],"old_bytes":len(raw),
             "new_width":w,"new_height":h,"new_mime":row["mime"],"new_bytes":len(raw),
             "action":"unchanged","alpha_proof":"not_applicable","normal_resampling":"none"}
    if not must_resize and not maybe_albedo_png:
        return raw,row["mime"],notes
    if row["mime"] not in ("image/png","image/jpeg","image/webp"):
        raise AuditError(f"unsupported image format for required derivative: {row['mime']}")
    need(max(w,h)<=MAX_DECODE_DIMENSION and w*h<=MAX_DECODE_PIXELS,
         "image dimensions exceed safe bounded decoder limits; review manually")
    from PIL import Image
    Image.MAX_IMAGE_PIXELS = MAX_DECODE_PIXELS
    with warnings.catch_warnings():
        warnings.simplefilter("error", Image.DecompressionBombWarning)
        with Image.open(io.BytesIO(raw)) as image:
            need(image.size==(w,h) and getattr(image,"n_frames",1)==1, "decoder header mismatch or animated")
            # P/I grayscale is retained as exact channel values for data maps,
            # but palette/tRNS needs explicit alpha before resampling.
            need(image.mode not in ("CMYK","I","I;16","I;16B","I;16L","F"), "non-8-bit/non-RGB source needs manual review")
            alpha_possible = row["alpha_channel_or_transparency"] is not False
            if alpha_possible or "transparency" in image.info or "A" in image.getbands():
                image = image.convert("RGBA")
            elif image.mode not in ("RGB","L"):
                image = image.convert("RGB")
            else:
                image = image.copy()
            alpha_extrema = image.getchannel("A").getextrema() if "A" in image.getbands() else None
            albedo_jpeg = maybe_albedo_png and (alpha_extrema is None or alpha_extrema==(255,255))
            if maybe_albedo_png:
                notes["alpha_proof"] = "header_and_pixels_opaque" if albedo_jpeg else "nonopaque_pixels_preserved"
            if must_resize:
                image = image.resize((width,height),Image.Resampling.LANCZOS)
                if normal_only(row) and image.mode in ("RGB","RGBA"):
                    # Bilinear/Lanczos interpolation can shorten normals. Normalize
                    # XYZ to the same tangent space without flipping axes or changing alpha.
                    # Valid RGB8 tangent maps use [0,1] remapped to [-1,1].
                    # Python loop is bounded by the texture cap (<=1,048,576 pixels).
                    channels = image.getbands()
                    decoded = bytearray(image.tobytes())
                    stride = len(channels)
                    for idx in range(0,len(decoded),stride):
                        x,y,z = ((decoded[idx+j]/127.5)-1.0 for j in range(3))
                        length = math.sqrt(x*x+y*y+z*z)
                        if length > 1e-9:
                            for j,coord in enumerate((x,y,z)):
                                decoded[idx+j] = min(255,max(0,round((coord/length+1.0)*127.5)))
                        else:
                            decoded[idx:idx+3] = b"\x80\x80\xff"
                    image = Image.frombytes(image.mode,image.size,bytes(decoded))
                    notes["normal_resampling"]="renormalized_xyz_unchanged_alpha"
            # Preserve all non-color channels with lossless PNG. If a normal
            # or data texture was JPEG, resize derivative is now PNG (no extra
            # lossy encoding). Keep opaque albedo JPEG if input was JPEG.
            use_jpeg = albedo_jpeg or (row["mime"]=="image/jpeg" and pure_opaque_albedo(row))
            mime = "image/jpeg" if use_jpeg else "image/png"
            target=io.BytesIO()
            if use_jpeg:
                image.convert("RGB").save(target,format="JPEG",quality=90,subsampling=0,optimize=False,progressive=False)
            else:
                image.save(target,format="PNG",compress_level=6,optimize=False)
            encoded=target.getvalue()
    if not must_resize and len(encoded)>=len(raw):
        notes["action"]="opaque_jpeg_not_smaller_keep_source"
        return raw,row["mime"],notes
    observed=image_info(encoded)
    need(observed[:2]==(width,height) and observed[3]==mime, "derivative container mismatch")
    if not use_jpeg and row["alpha_channel_or_transparency"] is True:
        need(observed[2] is True, "derivative unexpectedly lost alpha channel")
    notes.update(new_width=width,new_height=height,new_mime=mime,new_bytes=len(encoded),
                 action="resize_and_encode" if must_resize else "opaque_albedo_png_to_jpeg")
    return encoded,mime,notes


def _refs_to_views(obj, counts, skip_images=False):
    if isinstance(obj,dict):
        for k,v in obj.items():
            if k=="bufferView" and type(v) is int:
                counts[v]+=1
            elif not (skip_images and k=="images"):
                _refs_to_views(v,counts)
    elif isinstance(obj,list):
        for x in obj:_refs_to_views(x,counts)


def _has_raw_buffer_offset_extensions(value):
    # Most glTF extensions use bufferViews (safe). Any extension that directly
    # addresses buffer byte offsets would be invalid after compaction.
    if isinstance(value,dict):
        for key,obj in value.items():
            if key=="extensions" and isinstance(obj,dict):
                for ext in obj.values():
                    if isinstance(ext,dict) and ("buffer" in ext or "byteOffset" in ext):
                        return True
            if _has_raw_buffer_offset_extensions(obj): return True
    elif isinstance(value,list):
        return any(_has_raw_buffer_offset_extensions(x) for x in value)
    return False


def build_derivative(stream, destination: Path, relative_path: str) -> dict:
    glb, before = inspect_glb(stream,relative_path)
    doc=copy.deepcopy(glb.doc)
    replacements={}
    image_ops=[]
    for row in before["images"]:
        idx=row["index"]
        raw,_=image_data(stream,glb,glb.doc["images"][idx])
        encoded,mime,note=rewrite_image(raw,row)
        note.update(index=idx,name=row["name"],cap=row["dimension_cap"])
        image_ops.append(note)
        if encoded==raw and mime==row["mime"]: continue
        image=doc["images"][idx]
        if "bufferView" in image:
            view=image["bufferView"]
            need(view not in replacements, "shared image bufferView requires reviewed derivative")
            replacements[view]=encoded
            image["mimeType"]=mime
        else:
            # data URI -> data URI: byte layout stays unchanged.
            import base64
            image["uri"]="data:"+mime+";base64,"+base64.b64encode(encoded).decode("ascii")
            if "mimeType" in image: image["mimeType"]=mime
    changed=doc!=glb.doc or bool(replacements)
    if not changed:
        stream.seek(0)
        with destination.open("xb") as out: shutil.copyfileobj(stream,out,1<<20)
    else:
        need(not glb.extra_chunks, "unknown GLB chunks require explicit review before derivative")
        bin_data=b""
        if glb.bin_offset is not None:
            stream.seek(glb.bin_offset)
            count=glb.doc["buffers"][0]["byteLength"]
            bin_data=stream.read(count)
            need(len(bin_data)==count,"truncated BIN")
        if replacements:
            need(not _has_raw_buffer_offset_extensions(doc),"direct-buffer extension prevents safe image compaction")
            views=doc.get("bufferViews",[])
            refs=Counter()
            _refs_to_views(doc,refs)
            intervals=[]
            for idx,view in enumerate(views):
                if view.get("buffer")!=0:continue
                start=view.get("byteOffset",0)
                length=view["byteLength"]
                need(type(start) is int and type(length) is int and 0<=start<=start+length<=len(bin_data),
                     "buffer view out of bounds")
                intervals.append((start,start+length,idx))
            intervals.sort()
            raw_new=bytearray()
            cursor=0
            offsets={}
            for start,end,idx in intervals:
                # Copy exact untouched bytes (including inter-view gaps).
                # Overlapping views are legal generally but can't safely compact.
                need(start>=cursor,"overlapping BIN views prevent safe image compaction")
                raw_new.extend(bin_data[cursor:start])
                if idx in replacements:
                    need(refs[idx]==1,"image view referenced outside exactly one image")
                    # Align to original modulo-4 so all subsequent bufferViews
                    # retain glTF alignment even after arbitrary image bytes.
                    offsets[idx]=len(raw_new)
                    data=replacements[idx]
                    raw_new.extend(data)
                    pad=((end-start)-len(data))%4
                    raw_new.extend(b"\0"*pad)
                    views[idx]["byteLength"]=len(data)
                else:
                    offsets[idx]=len(raw_new)
                    raw_new.extend(bin_data[start:end])
                cursor=end
            raw_new.extend(bin_data[cursor:])
            need(set(replacements)<=set(offsets),"replacement view absent from BIN")
            for idx,offset in offsets.items():
                old=glb.doc["bufferViews"][idx].get("byteOffset",0)
                need(offset%4==old%4,"alignment changed after compaction")
                if offset!=old:views[idx]["byteOffset"]=offset
            bin_data=bytes(raw_new)
            doc["buffers"][0]["byteLength"]=len(bin_data)
        j=json.dumps(doc,separators=(",",":"),ensure_ascii=False).encode("utf-8")
        j+=b" "*((-len(j))%4)
        bin_pad=bin_data+b"\0"*((-len(bin_data))%4)
        total=20+len(j)+(8+len(bin_pad) if glb.bin_offset is not None else 0)
        need(total<=MAX_GLB_BYTES,"derived GLB exceeds bounded size")
        with destination.open("xb") as out:
            out.write(struct.pack("<4sII",b"glTF",2,total))
            out.write(struct.pack("<II",len(j),JSON_CHUNK));out.write(j)
            if glb.bin_offset is not None:
                out.write(struct.pack("<II",len(bin_pad),BIN_CHUNK));out.write(bin_pad)
    with destination.open("rb") as out:
        new_glb,after=inspect_glb(out,relative_path)
        need(after["image_count"]==before["image_count"] and not any(i["above_class_cap"] for i in after["images"]),
             "derived image cap not satisfied")
        # Exact structurals except the explicitly changed image data lengths/offsets.
        old_d,new_d=copy.deepcopy(glb.doc),copy.deepcopy(new_glb.doc)
        for d in (old_d,new_d):
            for image in d.get("images",[]):
                image.pop("mimeType",None);image.pop("uri",None)
            if d.get("buffers"): d["buffers"][0].pop("byteLength",None)
            for idx,view in enumerate(d.get("bufferViews",[])):
                view.pop("byteOffset",None)
                if idx in replacements:view.pop("byteLength",None)
        need(old_d==new_d,"non-image glTF metadata changed")
        # Verify exact non-image bufferView payloads, including UV, weights,
        # indices, morphs and animation accessors. No geometry re-encoding.
        if glb.bin_offset is not None:
            for idx,old_view in enumerate(glb.doc.get("bufferViews",[])):
                if idx in replacements or old_view.get("buffer")!=0:continue
                new_view=new_glb.doc["bufferViews"][idx]
                stream.seek(glb.bin_offset+old_view.get("byteOffset",0))
                out.seek(new_glb.bin_offset+new_view.get("byteOffset",0))
                need(old_view["byteLength"]==new_view["byteLength"],"nonimage bufferView length changed")
                remaining=old_view["byteLength"]
                while remaining:
                    count=min(1<<20,remaining)
                    need(stream.read(count)==out.read(count),"nonimage bufferView bytes changed")
                    remaining-=count
    return {"policy":POLICY,"changed":changed,"before_glb_bytes":before["glb_bytes"],
            "after_glb_bytes":after["glb_bytes"],"before_image_bytes":before["embedded_image_bytes"],
            "after_image_bytes":after["embedded_image_bytes"],"image_count":after["image_count"],
            "operations":image_ops,"nonimage_structure_and_bufferviews_unchanged":True}


def safe_path(value):
    need(isinstance(value,str) and not value.startswith("/") and "\\" not in value and
         all(re.fullmatch(r"[A-Za-z0-9._-]+",p) and p not in (".","..") for p in value.split("/")),
         f"unsafe pack path: {value}")
    return Path(value)


def transform_file(source: Path, destination: Path, relative_path: str) -> dict:
    need(source.is_file() and not source.is_symlink(),"source GLB missing or symlink")
    need(not destination.exists(), "refusing to overwrite derivative destination")
    destination.parent.mkdir(parents=True,exist_ok=True)
    source_hash=sha256(source)
    with source.open("rb") as f:
        result=build_derivative(f,destination,relative_path)
    need(sha256(source)==source_hash,"source file changed during derivative generation")
    result.update(source_sha256=source_hash,derivative_sha256=sha256(destination))
    return result


def process_manifest(repo: Path, output: Path, manifest: dict):
    rows=[]
    seen=set()
    need(manifest.get("schema")==1 and isinstance(manifest.get("packs"),list),"unsupported V1 core manifest")
    for data in manifest["packs"]:
        path=safe_path(data["repository_path"])
        need(path.parts[:2]==("assets","runtime") and path.suffix==".glb","unapproved V1 runtime source")
        target=safe_path(data["target"])
        need(target.suffix==".glb" and target.name==path.name,"V1 destination must preserve binary basename")
        need(target not in seen,"duplicate destination in V1 core manifest")
        seen.add(target)
        src=repo/path
        dest=output/target
        need(src.resolve().is_relative_to(repo.resolve()) and dest.resolve().is_relative_to(output.resolve()),"path escaping approved root")
        if src.is_file():
            receipt=transform_file(src,dest,path.as_posix())
        else:
            split=src.with_suffix(".glb.parts.json")
            need(split.is_file(),"V1 GLB missing")
            dest.parent.mkdir(parents=True,exist_ok=True)
            with tempfile.TemporaryFile("w+b") as stream:
                reconstruct_split(split,stream)
                receipt=build_derivative(stream,dest,path.as_posix())
                stream.seek(0)
                receipt.update(source_sha256=hashlib.file_digest(stream,"sha256").hexdigest(),
                               derivative_sha256=sha256(dest))
        expected=data.get("sha256")
        need(not expected or receipt["source_sha256"]==expected,"V1 core source SHA mismatch")
        rows.append({"repository_path":path.as_posix(),"target":target.as_posix(),**receipt})
    return {"schema":1,"policy":POLICY,"pack_count":len(rows),"changed_pack_count":sum(r["changed"] for r in rows),
            "image_count":sum(r["image_count"] for r in rows),
            "before_glb_bytes":sum(r["before_glb_bytes"] for r in rows),"after_glb_bytes":sum(r["after_glb_bytes"] for r in rows),
            "before_image_bytes":sum(r["before_image_bytes"] for r in rows),"after_image_bytes":sum(r["after_image_bytes"] for r in rows),
            "operations":dict(Counter(op["action"] for row in rows for op in row["operations"])),
            "packs":rows,"scope":"V1 stage derivatives only; canonical sources unchanged. UV/accessor/mesh/skin/animation bufferViews byte verified. Compressed texture GPU residency still requires Godot ETC2 import and device measurements."}


def main():
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--repo-root",type=Path,required=True)
    ap.add_argument("--manifest",type=Path,required=True)
    ap.add_argument("--output",type=Path,required=True)
    ap.add_argument("--report",type=Path,required=True)
    a=ap.parse_args()
    root=a.repo_root.resolve(); out=a.output.resolve()
    need(not out.exists() and not out.is_relative_to(root),"isolated new derivative output directory required")
    out.mkdir(parents=True)
    report=process_manifest(root,out,json.loads(a.manifest.read_text()))
    a.report.parent.mkdir(parents=True,exist_ok=True)
    a.report.write_text(json.dumps(report,indent=2)+"\n")
    print("V1_TEXTURE_DERIVATIVES",json.dumps({k:v for k,v in report.items() if k not in ("packs","scope")},sort_keys=True))


if __name__=="__main__":
    main()
