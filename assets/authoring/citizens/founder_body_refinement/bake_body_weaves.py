#!/usr/bin/env python3
"""Original bounded neutral PBR cloth maps; dye palette retained in material factor."""
from pathlib import Path
from PIL import Image
import numpy as np
from scipy.ndimage import gaussian_filter
from body_spec import SPECS
ROOT=Path(__file__).resolve().parents[4];N=256
for name,s in SPECS.items():
 rng=np.random.default_rng(s['seed']);yy,xx=np.mgrid[0:N,0:N].astype(np.float32);u=xx/N;v=yy/N
 def noise(sigma):
  z=gaussian_filter(rng.normal(size=(N,N)),sigma,mode='wrap');return (z-z.mean())/max(z.std(),1e-5)
 grain=noise(.6);thread=noise((4,1));broad=noise(9)
 fc={'plain':38,'twill':40,'fine plain':48,'basket':32,'herringbone':40}[s['weave']]
 warp=np.sin(2*np.pi*(fc*u+.11*thread));weft=np.sin(2*np.pi*(fc*v+.12*noise((1,4))))
 if s['weave']=='twill':
  cross=np.cos(2*np.pi*(fc*u*.5+fc*v*.5));relief=(.62+.38*cross)*warp+( .62-.38*cross)*weft
 elif s['weave']=='herringbone':
  ridge=(u-.5)*np.sign(np.sin(2*np.pi*4*v));cross=np.cos(2*np.pi*(fc*ridge*.5+fc*v*.5));relief=(.64+.36*cross)*warp+(.64-.36*cross)*weft
 elif s['weave']=='basket':
  cross=np.cos(2*np.pi*(fc*.25*u+fc*.25*v));relief=(.62+.38*cross)*warp+(.62-.38*cross)*weft
 else:
  cross=np.cos(2*np.pi*(fc*.5*u+fc*.5*v));relief=(.60+.40*cross)*warp+(.60-.40*cross)*weft
 # Reflectance variation is subtle, mostly neutral; canonical tint remains
 # the material factor. Weave threads have physically plausible relief.
 al=np.clip(.947+.029*relief+.010*grain+.012*broad+.007*thread,.80,1)
 height=.074*relief+.012*grain+.008*broad
 dx=(np.roll(height,-1,axis=1)-np.roll(height,1,axis=1))*.5
 dy=(np.roll(height,-1,axis=0)-np.roll(height,1,axis=0))*.5
 n=np.stack((-dx,dy,np.ones_like(dx)),axis=2);n/=np.linalg.norm(n,axis=2,keepdims=True)
 o=ROOT/'qa/weave'/name;o.mkdir(parents=True,exist_ok=True)
 for fn,a in [('albedo',np.repeat(al[:,:,None],3,axis=2)),('normal',(n+1)*.5)]:
  Image.fromarray(np.uint8(np.round(np.clip(a,0,1)*255)),'RGB').save(o/f'{fn}.png',optimize=True)
 print('BODY_WEAVE',name,s['weave'],flush=True)
