"""Verify actual final GLB re-import render matches editable source preview; image
measurements after identical lighting/camera. This is not a device FPS claim."""
import json,hashlib,sys,numpy as np
from pathlib import Path
from PIL import Image
R=Path(__file__).resolve().parent
paths=[Path(x) for x in sys.argv[1:]] if len(sys.argv)>1 else [p.parent for p in R.glob('bird_work/*/authoring.json')]+[p.parent for p in R.glob('mammal_work/*/authoring.json') if p.parent.name!='pig']+[R/'pig_rebuild/final']
for d in paths:
 rec=json.loads((d/'authoring.json').read_text());source=d/('R0.png' if 'life_stage' in rec else 'R0_after.png');runtime=d/'runtime_roundtrip_R0.png';a=np.array(Image.open(source).convert('RGBA'))/255.;b=np.array(Image.open(runtime).convert('RGBA'))/255.;assert a.shape==b.shape
 ma=a[:,:,3]>.5;mb=b[:,:,3]>.5;both=(a[:,:,3]>.95)&(b[:,:,3]>.95);assert both.sum()>1000
 iou=float(np.count_nonzero(ma&mb)/np.count_nonzero(ma|mb));mae=float(np.abs(a[:,:,:3]-b[:,:,:3])[both].mean());assert iou>.98 and mae<.06,(rec['id'],iou,mae)
 out={'id':rec['id'],'runtime_sha256':rec['runtime_sha256'],'source_render_sha256':hashlib.sha256(source.read_bytes()).hexdigest(),'actual_GLTF_reimport_render_sha256':hashlib.sha256(runtime.read_bytes()).hexdigest(),'opaque_pixel_count':int(both.sum()),'silhouette_iou':iou,'mean_absolute_rgb_delta':mae,'status':'ACTUAL_GLTF_REIMPORT_VISUAL_PASS','scope':'Identical Blender camera and lighting, source preview vs separately imported final GLB; not a physical Android rendering guarantee.'}
 (d/'roundtrip_qa.json').write_text(json.dumps(out,indent=2));print('REFINED_RENDER_ROUNDTRIP_PASS',rec['id'],iou,mae,flush=True)
