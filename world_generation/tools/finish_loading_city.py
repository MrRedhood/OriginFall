"""Produce mobile splash WebP from the actual Blender-rendered city.
Usage: python finish_loading_city.py <raw render png> <destination webp>
Only a gentle vignette and bottom scrim are applied for on-screen text/bar.
"""
import sys, math
from pathlib import Path
from PIL import Image, ImageEnhance
import numpy as np
src=Path(sys.argv[1]);dst=Path(sys.argv[2]);dst.parent.mkdir(parents=True, exist_ok=True)
image=Image.open(src).convert("RGB")
w,h=image.size
v,u=np.mgrid[0:h,0:w].astype(np.float32)
u=(u/(w-1)-.5)*2;v=v/(h-1)
# Preserve the original scene; establish readable contrast under the lower
# progress overlay. No replacement imagery, text, textures, or generated sky.
bottom=np.clip((v-.54)/.46,0,1)**1.45
edge=np.clip((abs(u)-.42)/.58,0,1)**1.55
scrim=np.clip(.64*bottom+.09*edge,0,.76)[...,None]
pixels=np.asarray(image).astype(np.float32)
shade=np.array([14.,26.,27.],np.float32)
image=Image.fromarray(np.clip(pixels*(1-scrim)+shade*scrim,0,255).astype(np.uint8))
# Slight warm saturation; maintain original asset materials.
image=ImageEnhance.Color(image).enhance(1.06)
for q in (86,81,76,71,66,61):
 image.save(dst,format="WEBP",quality=q,method=6,exact=True)
 if dst.stat().st_size<=256000:break
print(f"{dst.name} {w}x{h}, {dst.stat().st_size} bytes, quality {q}")
