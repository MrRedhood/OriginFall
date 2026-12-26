"""Original natural materials, without external artwork."""
from PIL import Image
import numpy as np,math,sys
from pathlib import Path
P=Path(sys.argv[1]);P.mkdir(parents=True,exist_ok=True)
T=256; rng=np.random.default_rng(320045); Y,X=np.mgrid[:T,:T]; atlas=np.empty((1024,1024,3),np.uint8)
colors=[(92,111,63),(140,134,122),(168,167,155),(61,65,66),(39,39,37),(125,93,57),(101,76,48),(139,105,69),(94,111,102),(153,145,122),(186,154,108),(210,208,187),(104,108,106),(135,129,115),(72,77,77),(188,194,191)]
for i,c in enumerate(colors):
 n=rng.normal(0,3,(T,T));a=np.sin(X*.061+Y*.052)*3+np.cos(Y*.13+X*.072)*2
 if i==0:
  a+=np.sin(X*.07)*1.6+np.cos(Y*.065)*1.8
 elif i in (1,3,4):
  # Layered irregular mineral flecks and worn granular texture.
  for q in range(76):
   x=rng.uniform(0,T);y=rng.uniform(0,T);rr=rng.uniform(3,18);a+=np.exp(-((X-x)**2+(Y-y)**2)/(rr*rr))*rng.uniform(-13,13)
  a+=np.sin(X*.39+np.sin(Y*.05)*2)*np.cos(Y*.31)*3+rng.normal(0,2.2,(T,T))
 elif i in (5,6):
  a+=np.sin(X*.32+np.sin(Y*.018)*3)*5+np.sin(X*.085+np.sin(Y*.05)*2)*7
 elif i==7:
  for q in range(250):
   x=rng.uniform(0,T);y=rng.uniform(0,T);rr=rng.uniform(1,8);a+=np.exp(-((X-x)**2+(Y-y)**2)/(rr*rr))*rng.uniform(-17,13)
  a+=rng.normal(0,4,(T,T))
 elif i in (8,):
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
  a+=rng.normal(0,1.0,(T,T))
  for q in range(30):
   xx=rng.uniform(0,T);yy=rng.uniform(0,T);a-=np.exp(-((X-xx)**2+(Y-yy)**2)/8)*rng.uniform(1,5)
 elif i in (2,12,14,15):
  a+=np.sin(X*.39+Y*.009)*2.2+np.sin(X*.075)*2
  for q in range(90):
   xx=rng.uniform(0,T);yy=rng.uniform(0,T);a+=np.exp(-((X-xx)**2/2+(Y-yy)**2/18))*rng.uniform(-7,7)
 elif i in (13,):
  # Original angular fragmented-rock facing texture: mottled cell colors and
  # dark irregular gaps. No external imagery.
  first=np.full((T,T),1e10);second=first.copy();v=np.zeros((T,T))
  for q in range(170):
   x=rng.uniform(0,T);y=rng.uniform(0,T);d=(X-x)**2+(Y-y)**2;take=d<first
   second=np.where(take,first,np.minimum(second,d));first=np.where(take,d,first);v=np.where(take,rng.uniform(-28,28),v)
  gap=np.sqrt(second)-np.sqrt(first);a+=v-np.exp(-(gap/1.15)**2)*38
  a+=np.sin(X*.23+Y*.14)*3+rng.normal(0,3,(T,T))

 tile=np.clip(np.array(c)[None,None,:]+(n+a)[:,:,None],0,255).astype(np.uint8)
 atlas[i//4*T:(i//4+1)*T,i%4*T:(i%4+1)*T]=tile
atlas[3*T:4*T,3*T:4*T]=np.clip(atlas[3*T:4*T,T:2*T].astype(np.int16)-11,0,255).astype(np.uint8)
atlas[:T,:T]=np.clip(atlas[:T,T:2*T].astype(np.int16)-11,0,255).astype(np.uint8)
Image.fromarray(atlas).save(P/'infrastructure_materials.jpg',quality=93)

