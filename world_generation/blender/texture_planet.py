import numpy as np
from PIL import Image
from scipy import ndimage
from pathlib import Path
base=Path(__file__).resolve().parents[1]
r=np.frombuffer((base/'data/planet_atlas.bin').read_bytes(),dtype=np.dtype([('ocean','u1'),('biome','u1'),('elev','<i2'),('temperature','i1'),('wet','u1'),('flags','u1'),('drain','u1')])).reshape(500,1000)[::-1]
palette=np.array([(26,65,97),(40,83,45),(66,100,52),(48,77,57),(124,138,69),(158,147,79),(194,157,101),(131,138,120),(210,222,225),(124,115,100),(96,68,57),(75,112,84),(199,183,139),(146,123,98),(73,114,81)],float)
ocean=r['ocean']>0
land=palette[r['biome']]
for i,c in enumerate([(30,82,123),(25,67,108),(18,52,91)],1):land[r['ocean']==i]=c
h=r['elev'].astype(float)
dy,dx=np.gradient(h)
shade=np.clip(1+.0003*(dx-dy),.72,1.22)
land[~ocean]*=shade[~ocean,None]
land[ocean]*=np.clip(1+h[ocean]/11000,.6,1)[:,None]
# Thin shelf at coastal water cells, atlas category untouched.
d=ndimage.distance_transform_edt(ocean);shelf=np.exp(-d/2.6)*.38
land[ocean]=land[ocean]*(1-shelf[ocean,None])+np.array([62,140,148])*shelf[ocean,None]
img=ndimage.zoom(land,(3,3,1),order=1)
seed=np.random.default_rng(20261227)
grain=ndimage.gaussian_filter(seed.normal(size=img.shape[:2]),.65)
img*=np.clip(1+grain[:,:,None]*.10,.85,1.15)
Image.fromarray(np.clip(img,0,255).astype('uint8')).save(base/'data/globe_surface.jpg',quality=91)
