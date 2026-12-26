from pathlib import Path
import numpy as np
from PIL import Image
from scipy.ndimage import distance_transform_edt
import sys
src,out=map(Path,sys.argv[1:3]);out.mkdir(exist_ok=True)
for tier in ['HQ','R0','R1']:
 p=src/f'elephant_{tier}_diffuse.png';a=np.array(Image.open(p).convert('RGB'));bad=a.max(axis=2)<8
 indices=distance_transform_edt(bad,return_distances=False,return_indices=True);a[bad]=a[tuple(indices[:,bad])]
 Image.fromarray(a).save(out/p.name,optimize=True)
 print(tier,int(bad.sum()))
