"""Pack actual Blender baked views into one small shared RGBA atlas."""
import json,sys
from pathlib import Path
from PIL import Image
from scipy.ndimage import distance_transform_edt, maximum_filter
import numpy as np
p=Path(sys.argv[1]);reference=Path(sys.argv[2]) if len(sys.argv)>2 else None;meta=json.loads((p/'capture_metadata.json').read_text());atlas=Image.new('RGBA',(1024,512),(0,0,0,0));tile=128;pad=3
for i,r in enumerate(meta):
 r['views']=[]
 gains=np.ones(3)
 if reference:
  values=[]
  for tier in ('R0','R2'):
   x=np.array(Image.open(reference/f'{r["id"]}_{tier}_exported.png').convert('RGBA'))/255
   mask=(x[:,:,3]>.7)&(x[:,:,1]>x[:,:,0]*1.11)&(x[:,:,1]>x[:,:,2]*1.12)
   values.append(np.array([np.median(x[:,:,c][mask]) for c in range(3)]) if mask.any() else np.array([.30,.40,.23]))
  gains=np.clip(values[0]/np.maximum(values[1],.03),.60,1.20)**.75
  r['far_foliage_color_calibration']={'reference':'Actual R0 vs first unlit far round-trip render, median foliage RGB; restrained sRGB gain; not empirical reflectance.','gain':gains.tolist()}
 for j in range(3):
  a=Image.open(p/f'{r["id"]}_{j}.png').convert('RGBA');capture_size=a.width;assert a.width==a.height;bbox=a.getchannel('A').point(lambda x:255 if x>28 else 0).getbbox();assert bbox
  # Retain full projected source-mesh bounds as transparent crop margin.
  # Low spreading vines have very short vertical spans; alpha-only crop
  # omits blank leaf-card corners and can shrink the mesh bounding box.
  cx,cy,cz=r['center'];span=r['span'];lo,hi=r['bounds_min'],r['bounds_max']
  X,Y=(0,2) if j==0 else (1,2) if j==1 else (0,1)
  centers=[cx,cy,cz]
  projected=(max(0,int((.5+(lo[X]-centers[X])/span)*capture_size)),
             max(0,int((.5-(hi[Y]-centers[Y])/span)*capture_size)),
             min(capture_size,int(np.ceil((.5+(hi[X]-centers[X])/span)*capture_size))),
             min(capture_size,int(np.ceil((.5-(lo[Y]-centers[Y])/span)*capture_size))))
  bbox=(min(bbox[0],projected[0]),min(bbox[1],projected[1]),max(bbox[2],projected[2]),max(bbox[3],projected[3]))
  a=a.crop(bbox)
  if reference:
   pix=np.array(a).astype(float);rgb=pix[:,:,:3];mask=(pix[:,:,3]>28)&(rgb[:,:,1]>rgb[:,:,0]*1.08)&(rgb[:,:,1]>rgb[:,:,2]*1.08);rgb[mask]=np.clip(rgb[mask]*gains,0,255);pix[:,:,:3]=rgb;a=Image.fromarray(pix.astype(np.uint8),'RGBA')
  size=a.size;scale=min((tile-pad*2)/size[0],(tile-pad*2)/size[1])
  if i in (0,1,2,3,5,7,8,9):
   # Preserve actual thin culm alpha BEFORE downsampling to the masked
   # atlas. A single final texel corresponds to several source pixels.
   pix=np.asarray(a).copy();alpha=pix[:,:,3];solid=alpha>40
   if solid.any():
    _,nearest=distance_transform_edt(~solid,return_indices=True);radius=max(1,round(.85/scale));expanded=maximum_filter(alpha,size=2*radius+1);take=expanded>alpha
    pix[take,:3]=pix[nearest[0][take],nearest[1][take],:3];pix[:,:,3]=expanded;a=Image.fromarray(pix,'RGBA')
  a=a.resize((max(1,round(size[0]*scale)),max(1,round(size[1]*scale))),Image.Resampling.LANCZOS)
  k=i*3+j;x=(k%8)*tile+pad;y=(k//8)*tile+pad;atlas.paste(a,(x,y))
  r['views'].append({'view':j,'source_bounds_px':bbox,'capture_size':capture_size,'atlas_rect_px':[x,y,a.width,a.height]})
atlas.save(p/'flora_far_atlas.png',optimize=True);(p/'far_atlas_metadata.json').write_text(json.dumps(meta,indent=2)+'\n')
