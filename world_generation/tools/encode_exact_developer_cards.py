#!/usr/bin/env python3
"""Reconstructed lossless 128px WebP encoding recipe for exact model renders."""
import argparse,hashlib,json
from pathlib import Path
from PIL import Image
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def main():
    p=argparse.ArgumentParser();p.add_argument('--renders',type=Path,required=True);p.add_argument('--output',type=Path,required=True);args=p.parse_args()
    inp=args.renders.resolve();out=args.output.resolve()
    if out.exists():raise ValueError("New output directory required")
    data=json.loads((inp/'render_receipt.json').read_text())
    if data['blender']!='4.3.2' or {r['visual_id'] for r in data['rows']}!={'BLD-006851','WTR-000023'}:raise ValueError("Wrong render receipt")
    out.mkdir(parents=True)
    for r in data['rows']:
        src=inp/r['image']
        if sha(src)!=r['image_sha256']:raise ValueError("Render image hash mismatch")
        with Image.open(src) as im:
            if im.size!=(256,256) or im.mode!='RGBA':raise ValueError("Unexpected render size/mode")
            small=im.resize((128,128),Image.Resampling.LANCZOS)
            bb=small.getchannel('A').getbbox()
            if bb is None or min(bb[0],bb[1],128-bb[2],128-bb[3])<1:raise ValueError("Missing art or clipped")
            name=f"developer_card_{r['visual_id']}.webp";dst=out/name;small.save(dst,'WEBP',lossless=True,method=6,exact=True)
        with Image.open(dst) as proof:
            if proof.size!=(128,128) or proof.mode!='RGBA' or proof.tobytes()!=small.tobytes():raise ValueError("WebP not pixel-identical")
            alpha=proof.getchannel('A')
            if alpha.getextrema()!=(0,255):raise ValueError("Unexpected alpha")
            visible=sum(a>0 for a in alpha.getdata())
            if visible<1500 or visible>15000:raise ValueError("Unexpected artwork coverage")
        r.update(card=name,card_sha256=sha(dst),card_bytes=dst.stat().st_size,card_size=[128,128],card_alpha_bbox=list(bb),nontransparent_pixels=visible)
    (out/'card_receipt.json').write_text(json.dumps(data,indent=2)+'\n')
    print(f"DEVELOPER_CARD_ENCODE cards=2 rgba128=2 bytes={sum(r['card_bytes'] for r in data['rows'])} failures=0")
if __name__=='__main__':main()
