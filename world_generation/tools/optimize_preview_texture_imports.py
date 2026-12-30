#!/usr/bin/env python3
"""Make the isolated Android preview's 3D imported textures use actual ETC2.

Never touch a canonical source pack, Blender file or 2D UI icon. Run after Godot
extracts/imports GLB textures, then run Godot --editor --import again, and verify.
"""
import argparse
import hashlib
import json
import math
import os
from pathlib import Path
import re
import struct
from collections import defaultdict
from audit_runtime_glb_textures import inspect_glb, image_info, MAX_IMAGE_BYTES


def sha_file(p):
    h=hashlib.sha256()
    with p.open("rb") as f:
        for block in iter(lambda:f.read(1<<20),b""):h.update(block)
    return h.hexdigest()

def config_set(text,key,value):
    pattern=r"^"+re.escape(key)+r"=.*$"
    if not re.search(pattern,text,re.M):
        raise ValueError(f"Importer field not found: {key}")
    return re.sub(pattern,key+"="+str(value),text,flags=re.M)

def write_import_options(sidecar, text):
    """Force a distinct filesystem-second for Godot's import scan.

    Godot 4.8 can skip a changed .import file written within its previous
    integer-second timestamp. Same-source reimport is required for actual
    ETC2 remaps, even when the source image bytes have not changed. Advance
    only the generated stage sidecar timestamp (not source, icon or GLB).
    Verification after the engine import still checks the real remap/file.
    """
    before=sidecar.stat()
    sidecar.write_text(text,encoding="utf-8")
    after=sidecar.stat()
    old_second=before.st_mtime_ns//1_000_000_000
    if after.st_mtime_ns//1_000_000_000<=old_second:
        # Two seconds also accommodates filesystems with coarse timestamp
        # granularity. No sleep per texture or deletion of source files.
        os.utime(sidecar,ns=(after.st_atime_ns,(old_second+2)*1_000_000_000))
    if sidecar.stat().st_mtime_ns//1_000_000_000<=old_second:
        raise RuntimeError(f"Could not invalidate Godot texture importer timestamp: {sidecar}")

def image_dimensions(path):
    if path.stat().st_size > MAX_IMAGE_BYTES:
        raise RuntimeError(f"Extracted image exceeds bounded audit size: {path}")
    return image_info(path.read_bytes())[:3]

def mip_texels(w,h):
    total=0
    while True:
        total+=w*h
        if w==1 and h==1:return total
        w=max(1,w//2);h=max(1,h//2)

def etc2_mips(w,h,bytes_block):
    total=0
    while True:
        total+=math.ceil(w/4)*math.ceil(h/4)*bytes_block
        if w==1 and h==1:return total
        w=max(1,w//2);h=max(1,h//2)

def entries(project,manifest):
    """Verify each distinct embedded source image has an exact extracted image.

    Godot extracts GLB images as <pack_stem>_<image_name>. Ambiguous prefix
    ownership (e.g. Foo and Foo_Bar) is resolved by matching both same-directory
    stem prefix and exact embedded SHA rather than by glob alone. No UI atlas
    is selected. The explicit 3D terrain detail texture is also covered.
    """
    by_folder=defaultdict(list)
    expected={}
    for row in manifest["asset_packs"]:
        glb=project/row["target"]
        if sha_file(glb)!=row["actual_sha256"]:
            raise RuntimeError("Source pack changed during export stage: "+str(glb))
        with glb.open("rb") as stream:
            _,pack=inspect_glb(stream,row.get("repo_path",row["target"]))
        if manifest.get("content_tier")=="v1" and any(i["above_class_cap"] for i in pack["images"]):
            raise RuntimeError("V1 GLB source image exceeds approved class cap: "+row["target"])
        by_folder[glb.parent].append((row["target"],glb.stem,pack["images"]))
        expected[row["target"]]={i["sha256"] for i in pack["images"]}
    seen=defaultdict(set)
    for folder,packs in sorted(by_folder.items()):
        for image in sorted(folder.iterdir()):
            if image.suffix.lower() not in (".png",".jpg",".jpeg",".webp") or not image.is_file():
                continue
            matches=[(pack,rows) for pack,stem,rows in packs if image.name.startswith(stem+"_")]
            if not matches:continue
            digest=sha_file(image)
            accepted=[(pack,row) for pack,rows in matches for row in rows if row["sha256"]==digest]
            if not accepted:
                raise RuntimeError(f"Extracted GLB image differs from every embedded source candidate: {image}")
            owner={pack for pack,row in accepted}
            if len(owner)!=1:
                # Multiple GLBs can reuse equal images. Choose the exact
                # longest stem only when unique, otherwise fail closed.
                longest=max(len(stem) for pack,stem,_ in packs if pack in owner and image.name.startswith(stem+"_"))
                owner={pack for pack,stem,_ in packs if pack in owner and len(stem)==longest and image.name.startswith(stem+"_")}
            if len(owner)!=1:
                raise RuntimeError(f"Ambiguous extracted texture owner: {image}")
            pack=next(iter(owner))
            embedded=[row for candidate,row in accepted if candidate==pack]
            sidecar=image.with_suffix(image.suffix+".import")
            if not sidecar.is_file():raise RuntimeError(f"Missing generated texture importer {sidecar}")
            seen[pack].add(digest)
            yield pack,image,sidecar,embedded
    for pack,hashes in expected.items():
        if seen[pack]!=hashes:
            raise RuntimeError(f"Incomplete extracted embedded image coverage for {pack}: {len(seen[pack])}/{len(hashes)}")
    # Standalone detail texture is actively sampled by 3D terrain. Do not
    # ignore it just because it is not embedded in a model.
    terrain="game/assets/terrain_detail.png"
    if any(row["path"]==terrain for row in manifest.get("runtime_sources",[])):
        image=project/terrain
        expected_sha=next(row["sha256"] for row in manifest["runtime_sources"] if row["path"]==terrain)
        if not image.is_file() or sha_file(image)!=expected_sha:
            raise RuntimeError("Terrain detail source changed or absent")
        sidecar=image.with_suffix(image.suffix+".import")
        if not sidecar.is_file():raise RuntimeError("Terrain detail importer absent")
        yield "standalone_3d_terrain",image,sidecar,[]

def main():
    p=argparse.ArgumentParser()
    p.add_argument("--project",type=Path,required=True)
    p.add_argument("--stage-manifest",type=Path,required=True)
    p.add_argument("--report",type=Path,required=True)
    p.add_argument("--verify-only",action="store_true")
    a=p.parse_args()
    root=a.project.resolve()
    manifest=json.loads(a.stage_manifest.read_text())
    if 'textures/vram_compression/import_etc2_astc=true' not in (root/'project.godot').read_text():
        raise RuntimeError("ETC2 mobile texture import not enabled")
    rows=[]
    for pack,image,sidecar,embedded in entries(root,manifest):
        t=sidecar.read_text()
        if 'importer="texture"' not in t:raise RuntimeError("Unexpected texture importer "+str(sidecar))
        w,h,alpha=image_dimensions(image)
        if w<=0 or h<=0:raise RuntimeError(f"Invalid dimensions {image}")
        # Conservative RGBA8-equivalent uncompressed memory vs ETC2 RGBA8
        # blocks; use 16 bytes per block even for opaque RGB, upper bound.
        cap=min((i["dimension_cap"] for i in embedded),default=256 if pack=="standalone_3d_terrain" else 4096)
        # Only the isolated V1 stage is forced to the per-class budget; the
        # legacy recovery export stays original, but all active 3D textures
        # still receive ETC2+mipmaps and are reported with cap violations.
        if max(w,h)>4096 or (manifest.get("content_tier")=="v1" and max(w,h)>cap):
            raise RuntimeError(f"Texture exceeds preview mobile dimension cap: {image}")
        raw_rgba8=mip_texels(w,h)*4
        estimated_block_bytes=etc2_mips(w,h,16)
        # Preserve alpha-test coverage in mipmaps only for a texture whose
        # every material use is the same alpha-cutout threshold. Never impose
        # the mask heuristic on BLEND or shared data/normal textures.
        uses=[u for i in embedded for u in i["uses"]]
        cutoffs={u["alpha_cutoff"] for u in uses if u["alpha_mode"]=="MASK"}
        preserve_alpha=bool(alpha is True and uses and len(cutoffs)==1 and
                            all(u["role"]=="baseColor" and u["alpha_mode"]=="MASK" for u in uses))
        alpha_threshold=next(iter(cutoffs)) if preserve_alpha else None
        if a.verify_only:
            if not re.search(r"^compress/mode=2$",t,re.M) or not re.search(r"^mipmaps/generate=true$",t,re.M):
                raise RuntimeError(f"Texture not configured VRAM compressed+mipmapped: {sidecar}")
            if preserve_alpha:
                if not re.search(r"^mipmaps/preserve_alpha_test_coverage=true$",t,re.M):
                    raise RuntimeError(f"Alpha-cutout mip coverage missing: {sidecar}")
                threshold=re.search(r"^mipmaps/alpha_test_threshold=([0-9.]+)$",t,re.M)
                if not threshold or abs(float(threshold.group(1))-alpha_threshold)>1e-6:
                    raise RuntimeError(f"Alpha-cutout mip threshold mismatch: {sidecar}")
            match=re.search(r'^path\.etc2="(res://[^"]+)"$',t,re.M)
            if not match:raise RuntimeError(f"Actual ETC2 remap missing: {sidecar}")
            rel=Path(match.group(1)[6:])
            if rel.parts[:2]!=(".godot","imported") or rel.suffix!=".ctex" or not rel.name.endswith(".etc2.ctex") or ".." in rel.parts:
                raise RuntimeError("Unsafe ETC2 remap path: "+str(rel))
            ctex=root/rel
            if ctex.is_symlink() or not ctex.is_file() or ctex.stat().st_size<52:
                raise RuntimeError(f"Actual ETC2 compressed texture missing: {ctex}")
            with ctex.open("rb") as f:
                if f.read(4)!=b"GST2":raise RuntimeError("Invalid compressed Godot texture header: "+str(ctex))
            if not re.search(r'^"vram_texture": true$',t,re.M):
                raise RuntimeError("Importer did not mark an actual VRAM texture: "+str(sidecar))
            actual_file_bytes=ctex.stat().st_size
            remap="assets/"+str(ctex.relative_to(root))
        else:
            t=config_set(t,"compress/mode",2)
            t=config_set(t,"compress/high_quality","false")
            t=config_set(t,"mipmaps/generate","true")
            if preserve_alpha:
                t=config_set(t,"mipmaps/preserve_alpha_test_coverage","true")
                t=config_set(t,"mipmaps/alpha_test_threshold",alpha_threshold)
            write_import_options(sidecar,t)
            actual_file_bytes=None;remap=None
        rows.append({"pack":pack,"image":str(image.relative_to(root)),"width":w,"height":h,"source_sha256":sha_file(image),"embedded_source_count":len(embedded),"has_alpha":alpha,"dimension_cap":cap,"above_class_cap":max(w,h)>cap,"alpha_test_mipmap_coverage":preserve_alpha,"alpha_test_threshold":alpha_threshold,"estimated_rgba8_with_mips":raw_rgba8,"etc2_upper_bound_blocks_with_mips":estimated_block_bytes,"actual_etc2_ctex_bytes":actual_file_bytes,"archive_required_path":remap})
    if not rows:raise RuntimeError("No extracted GLB textures were found; run actual Godot import first")
    report={"schema":1,"content_tier":manifest.get("content_tier","legacy"),"phase":"verified_actual_etc2_files" if a.verify_only else "prepared_reimport","texture_count":len(rows),"embedded_images_covered":sum(x["embedded_source_count"] for x in rows),"standalone_3d_textures":sum(x["pack"]=="standalone_3d_terrain" for x in rows),"textures_above_class_cap":sum(x["above_class_cap"] for x in rows),"raw_rgba8_equivalent_with_mips":sum(x["estimated_rgba8_with_mips"] for x in rows),"estimated_etc2_upper_bound_with_mips":sum(x["etc2_upper_bound_blocks_with_mips"] for x in rows),"actual_etc2_ctex_bytes":sum(x["actual_etc2_ctex_bytes"] or 0 for x in rows),"measurement_scope":"Theoretical all-texture GPU-equivalent estimate, not resident RAM or measured device memory. Actual compressed .ctex disk bytes verified after reimport; actual Android GPU residency requires hardware profiling.","unchanged_staged_glb_sha256":True,"unchanged_source_glb_sha256":not manifest.get("staged_runtime_derivatives",False),"ui_icons_untouched":True,"textures":rows}
    a.report.write_text(json.dumps(report,indent=2))
    print("ANDROID_TEXTURE_IMPORT",report["phase"],len(rows),"images",report["raw_rgba8_equivalent_with_mips"],"RGBA8 equivalent bytes",report["estimated_etc2_upper_bound_with_mips"],"ETC2 upper bound bytes",report["actual_etc2_ctex_bytes"],"actual compressed import bytes")

if __name__=="__main__":
    main()
