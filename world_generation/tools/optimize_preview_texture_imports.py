#!/usr/bin/env python3
"""Make the isolated Android preview's 3D imported textures use actual ETC2.

Never touch a canonical source pack, Blender file or 2D UI icon. Run after Godot
extracts/imports GLB textures, then run Godot --editor --import again, and verify.
"""
import argparse
import hashlib
import json
import math
from pathlib import Path
import re
import struct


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

def image_dimensions(path):
    # Standard-library header parsing only; no build dependency or image decode.
    with path.open("rb") as f:
        head=f.read(32)
        if head[:8]==b"\x89PNG\r\n\x1a\n" and head[12:16]==b"IHDR":
            w,h=struct.unpack(">II",head[16:24])
            return w,h,head[25] in (3,4,6)  # palette considered potentially alpha
        if head[:2]==b"\xff\xd8":
            f.seek(2)
            sof={0xc0,0xc1,0xc2,0xc3,0xc5,0xc6,0xc7,0xc9,0xca,0xcb,0xcd,0xce,0xcf}
            while True:
                b=f.read(1)
                if not b:break
                if b!=b"\xff":continue
                b=f.read(1)
                while b==b"\xff":b=f.read(1)
                if not b:break
                marker=b[0]
                if marker in (0xd8,0xd9,0x01) or 0xd0<=marker<=0xd7:continue
                n=f.read(2)
                if len(n)!=2:break
                size=struct.unpack(">H",n)[0]
                if size<2:break
                if marker in sof:
                    info=f.read(5)
                    if len(info)!=5:break
                    h,w=struct.unpack(">HH",info[1:])
                    return w,h,False
                if marker==0xda:break
                f.seek(size-2,1)
        if head[:4]==b"RIFF" and head[8:12]==b"WEBP":
            if head[12:16]==b"VP8X":return 1+int.from_bytes(head[24:27],"little"),1+int.from_bytes(head[27:30],"little"),bool(head[20]&0x10)
            if head[12:16]==b"VP8L" and head[20]==0x2f:
                bits=int.from_bytes(head[21:25],"little")
                return (bits&0x3fff)+1,((bits>>14)&0x3fff)+1,True
            if head[12:16]==b"VP8 " and head[23:26]==b"\x9d\x01\x2a":
                return int.from_bytes(head[26:28],"little")&0x3fff,int.from_bytes(head[28:30],"little")&0x3fff,False
    raise RuntimeError(f"Unsupported/corrupted texture header: {path}")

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
    seen=set()
    for row in manifest["asset_packs"]:
        glb=project/row["target"]
        if sha_file(glb)!=row["actual_sha256"]:
            raise RuntimeError("Source pack changed during export stage: "+str(glb))
        for image in sorted(glb.parent.glob(glb.stem+"_*")):
            if image.suffix.lower() not in (".png",".jpg",".jpeg",".webp") or not image.is_file():
                continue
            sidecar=image.with_suffix(image.suffix+".import")
            if not sidecar.is_file():raise RuntimeError(f"Missing generated texture importer {sidecar}")
            if image in seen:raise RuntimeError("Ambiguous extracted texture ownership "+str(image))
            seen.add(image)
            yield row["target"],image,sidecar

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
    for pack,image,sidecar in entries(root,manifest):
        t=sidecar.read_text()
        if 'importer="texture"' not in t:raise RuntimeError("Unexpected texture importer "+str(sidecar))
        w,h,alpha=image_dimensions(image)
        if w<=0 or h<=0:raise RuntimeError(f"Invalid dimensions {image}")
        # Conservative RGBA8-equivalent uncompressed memory vs ETC2 RGBA8
        # blocks; use 16 bytes per block even for opaque RGB, upper bound.
        if max(w,h)>4096:raise RuntimeError(f"Texture exceeds preview mobile dimension cap: {image}")
        raw_rgba8=mip_texels(w,h)*4
        estimated_block_bytes=etc2_mips(w,h,16)
        if a.verify_only:
            if not re.search(r"^compress/mode=2$",t,re.M) or not re.search(r"^mipmaps/generate=true$",t,re.M):
                raise RuntimeError(f"Texture not configured VRAM compressed+mipmapped: {sidecar}")
            match=re.search(r'^path\.etc2="(res://[^"]+)"$',t,re.M)
            if not match:raise RuntimeError(f"Actual ETC2 remap missing: {sidecar}")
            ctex=root/match.group(1)[6:]
            if not ctex.is_file() or ctex.stat().st_size==0:raise RuntimeError(f"Actual ETC2 compressed texture missing: {ctex}")
            actual_file_bytes=ctex.stat().st_size
            remap="assets/"+str(ctex.relative_to(root))
        else:
            t=config_set(t,"compress/mode",2)
            t=config_set(t,"compress/high_quality","false")
            t=config_set(t,"mipmaps/generate","true")
            sidecar.write_text(t,encoding="utf-8")
            actual_file_bytes=None;remap=None
        rows.append({"pack":pack,"image":str(image.relative_to(root)),"width":w,"height":h,"source_sha256":sha_file(image),"has_alpha":alpha,"estimated_rgba8_with_mips":raw_rgba8,"etc2_upper_bound_blocks_with_mips":estimated_block_bytes,"actual_etc2_ctex_bytes":actual_file_bytes,"archive_required_path":remap})
    if not rows:raise RuntimeError("No extracted GLB textures were found; run actual Godot import first")
    report={"schema":1,"phase":"verified_actual_etc2_files" if a.verify_only else "prepared_reimport","texture_count":len(rows),"raw_rgba8_equivalent_with_mips":sum(x["estimated_rgba8_with_mips"] for x in rows),"estimated_etc2_upper_bound_with_mips":sum(x["etc2_upper_bound_blocks_with_mips"] for x in rows),"actual_etc2_ctex_bytes":sum(x["actual_etc2_ctex_bytes"] or 0 for x in rows),"measurement_scope":"Theoretical all-texture GPU-equivalent estimate, not resident RAM or measured device memory. Actual compressed .ctex disk bytes verified after reimport; actual Android GPU residency requires hardware profiling.","unchanged_source_glb_sha256":True,"ui_icons_untouched":True,"textures":rows}
    a.report.write_text(json.dumps(report,indent=2))
    print("ANDROID_TEXTURE_IMPORT",report["phase"],len(rows),"images",report["raw_rgba8_equivalent_with_mips"],"RGBA8 equivalent bytes",report["estimated_etc2_upper_bound_with_mips"],"ETC2 upper bound bytes",report["actual_etc2_ctex_bytes"],"actual compressed import bytes")

if __name__=="__main__":
    main()
