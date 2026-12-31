#!/usr/bin/env python3
"""Exact WTR-000027 R0 card; provisional BLD-930009 mapping, not runtime activation."""
import argparse, hashlib, json, sys, importlib.util
from pathlib import Path
EXPECTED_RENDERER="1f45598e6384ab5079784c3f2469035e69b02b7cf6ffe3db06712031a56eeaff"
ROW=("WTR-000027","BLD-930009","assets/runtime/water/Water_Sources_Storage_001.glb","bea3134c9f4c4a7d22dd2535d58e884fc5e44cee206520818e22a8f67ab95d08",344)
def sha(p): return hashlib.sha256(p.read_bytes()).hexdigest()
def encode(render_dir,out):
    from PIL import Image
    data=json.loads((render_dir/"render_receipt.json").read_text())
    r=data["rows"][0]
    if data["blender"]!="4.3.2" or len(data["rows"])!=1 or tuple(r[k] for k in ("visual_id","plan_id","source_path","source_sha256","source_triangles"))!=ROW or r["imported_triangles"]!=344:
        raise ValueError("Incorrect render receipt")
    src=render_dir/r["image"]
    if sha(src)!=r["image_sha256"]:raise ValueError("PNG SHA mismatch")
    if out.exists():raise ValueError("New output required")
    out.mkdir(parents=True)
    with Image.open(src) as im:
        if im.size!=(256,256) or im.mode!="RGBA":raise ValueError("Unexpected render")
        small=im.resize((128,128),Image.Resampling.LANCZOS)
        bb=small.getchannel("A").getbbox()
        if bb is None or min(bb[0],bb[1],128-bb[2],128-bb[3])<1:raise ValueError("Missing or clipped image")
        dst=out/"developer_card_WTR-000027.webp"
        small.save(dst,"WEBP",lossless=True,method=6,exact=True)
    with Image.open(dst) as proof:
        if proof.size!=(128,128) or proof.mode!="RGBA" or proof.tobytes()!=small.tobytes():raise ValueError("WebP not pixel-identical")
        alpha=proof.getchannel("A"); visible=sum(a>0 for a in alpha.getdata())
        if alpha.getextrema()!=(0,255) or not 1500<=visible<=15000:raise ValueError("Unexpected alpha coverage")
    r.update(card=dst.name,card_sha256=sha(dst),card_bytes=dst.stat().st_size,card_size=[128,128],card_alpha_bbox=list(bb),nontransparent_pixels=visible)
    (out/"card_receipt.json").write_text(json.dumps(data,indent=2)+"\n")
    print("FERROCEMENT_CARD_ENCODE models=1 triangles=344 rgba128=1 bytes="+str(r["card_bytes"])+" failures=0")
def render(repo_root,renderer,out):
    import bpy
    if bpy.app.version!=(4,3,2):raise RuntimeError("Pinned Blender 4.3.2 required")
    if sha(renderer)!=EXPECTED_RENDERER:raise ValueError("Unexpected renderer bytes")
    source=repo_root/ROW[2]
    if not source.is_file() or source.stat().st_size!=896728 or sha(source)!=ROW[3]:raise ValueError("Unexpected source")
    if out.exists() or out.is_relative_to(repo_root):raise ValueError("New isolated output required")
    sys.dont_write_bytecode=True  # do not create a cache in the source directory
    spec=importlib.util.spec_from_file_location("exact_renderer",renderer)
    module=importlib.util.module_from_spec(spec);spec.loader.exec_module(module)
    out.mkdir(parents=True);row=module.render(repo_root,out,ROW)
    # glTF Y-up bounds converted to Blender X/Y/Z: X same, horizontal
    # Z maps to negative Y, height Y maps to positive Z. No repositioning.
    lo,hi=row["blender_xyz_bounds_m"]
    expected_lo=(-.922,-.922,.01);expected_hi=(1.003,.922,1.035)
    if any(abs(a-b)>.002 for a,b in zip(lo,expected_lo)) or any(abs(a-b)>.002 for a,b in zip(hi,expected_hi)):
        raise ValueError("Unexpected exact original world-space bounds")
    (out/"render_receipt.json").write_text(json.dumps({"schema":1,"blender":"4.3.2","renderer_sha256":EXPECTED_RENDERER,"rows":[row]},indent=2)+"\n")
    print("FERROCEMENT_CARD_RENDER models=1 source_hashes_unchanged=1 triangles=344 failures=0")
def main():
    p=argparse.ArgumentParser();sub=p.add_subparsers(dest="action",required=True)
    r=sub.add_parser("render");r.add_argument("--repo-root",type=Path,required=True);r.add_argument("--renderer",type=Path,required=True);r.add_argument("--output",type=Path,required=True)
    e=sub.add_parser("encode");e.add_argument("--renders",type=Path,required=True);e.add_argument("--output",type=Path,required=True)
    a=p.parse_args(sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else sys.argv[1:])
    if a.action=="render":render(a.repo_root.resolve(),a.renderer.resolve(),a.output.resolve())
    else:encode(a.renders.resolve(),a.output.resolve())
if __name__=="__main__":main()
