from pathlib import Path
from PIL import Image
import numpy as np
import sys
p=Path(sys.argv[1]);p.mkdir(parents=True,exist_ok=True)
# Original field leaf greens and individual harvest material colors.
palette=[(115,151,75),(89,141,67),(103,140,68),(79,140,68),(99,146,84),(76,137,64),(66,119,62),(73,127,55),(86,136,65),(80,126,67),(176,153,92),(150,111,68),(96,53,40),(107,157,82),(190,64,60),(153,127,82),(117,100,171),(224,219,190),(230,170,45),(54,102,48)]
T=256;Y,X=np.mgrid[:T,:T];rng=np.random.default_rng(149367);out=np.zeros((T*5,T*4,3),np.uint8)
for i,c in enumerate(palette):
 n=rng.normal(0,2.8,(T,T));dx=np.abs(X-T/2);r=np.sin(X*.11+Y*.06)*2
 if i<10:
  r+=np.exp(-(dx/6)**2)*16+np.exp(-(np.abs(np.sin((Y-dx*.66)*.15))/.08)**2)*6*(1-dx/T)
 elif i in (10,11):
  r+=4*np.cos(X*.23+Y*.39)+5*np.sin(X*.42+Y*.06)
 elif i==14:
  for y in range(12,T,26):
   for x in range(12,T,25):r+=np.exp(-((X-x)**2/6+(Y-y)**2/12))*34
 elif i==15:r+=rng.normal(0,5,(T,T))+np.sin(X*.41+Y*.71)*3
 else:r+=np.sin(X*.18+np.sin(Y*.11))*5
 tile=np.clip(np.array(c)[None,None,:]+(n+r)[:,:,None],0,255).astype(np.uint8)
 out[(i//4)*T:(i//4+1)*T,(i%4)*T:(i%4+1)*T]=tile
Image.fromarray(out).save(p/'crop_atlas.jpg',quality=91)
