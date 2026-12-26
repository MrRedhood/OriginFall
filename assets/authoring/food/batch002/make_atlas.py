"""Original natural materials, without external artwork."""
from PIL import Image
import numpy as np,math,sys
from pathlib import Path
P=Path(sys.argv[1]);P.mkdir(parents=True,exist_ok=True)
T=256; rng=np.random.default_rng(320045); Y,X=np.mgrid[:T,:T]; atlas=np.empty((1024,1024,3),np.uint8)
colors=[(108,81,54),(119,117,102),(142,124,95),(78,76,67),(49,43,36),(124,92,57),(102,75,44),(160,83,51),(104,72,54),(154,122,78),(182,151,99),(87,110,107),(131,127,110),(203,195,170),(117,120,116),(192,197,190)]
for i,c in enumerate(colors):
 n=rng.normal(0,3,(T,T));a=np.sin(X*.061+Y*.052)*3+np.cos(Y*.13+X*.072)*2
 if i in (0,1,2,3,4,12):
  # Layered irregular mineral flecks and worn granular texture.
  for q in range(76):
   x=rng.uniform(0,T);y=rng.uniform(0,T);rr=rng.uniform(3,18);a+=np.exp(-((X-x)**2+(Y-y)**2)/(rr*rr))*rng.uniform(-13,13)
  a+=np.sin(X*.39+np.sin(Y*.05)*2)*np.cos(Y*.31)*3+rng.normal(0,2.2,(T,T))
 elif i in (5,6):
  a+=np.sin(X*.32+np.sin(Y*.018)*3)*5+np.sin(X*.085+np.sin(Y*.05)*2)*7
 elif i in (7,8):
  a+=np.sin(Y*.25+np.sin(X*.045)*.9)*3.4+np.sin(Y*.065)*4
  for q in range(60):
   x=rng.uniform(0,T);y=rng.uniform(0,T);rr=rng.uniform(1,4);a-=np.exp(-((X-x)**2+(Y-y)**2)/(rr*rr))*rng.uniform(2,16)
 elif i in (9,10):
  # Alternating interlaced reed fibers: alternating warp/weft and shadowed crossings.
  u=(X+Y*.12)%8;v=(Y-X*.07)%8
  cross=((np.floor((X+Y*.12)/8)+np.floor((Y-X*.07)/8))%2)==0
  warp=np.cos(u*math.tau/8)*10;weft=np.cos(v*math.tau/8)*10
  a+=np.where(cross,warp,weft)+np.where(cross,np.sin(X*.81)*2,np.sin(Y*.88)*2)
  a-=np.where(cross,np.exp(-(v/1.15)**2),np.exp(-(u/1.15)**2))*19
 elif i==11:
  a+=np.sin(X*.18+Y*.07)*1.8+np.cos(Y*.22+np.sin(X*.035))*2
 elif i in (13,14,15):
  for q in range(220):
   x=rng.uniform(0,T);y=rng.uniform(0,T);a+=np.exp(-((X-x)**2/6+(Y-y)**2/12))*rng.uniform(-10,17)
 tile=np.clip(np.array(c)[None,None,:]+(n+a)[:,:,None],0,255).astype(np.uint8)
 atlas[i//4*T:(i//4+1)*T,i%4*T:(i%4+1)*T]=tile
Image.fromarray(atlas).save(P/'food_materials.jpg',quality=93)
