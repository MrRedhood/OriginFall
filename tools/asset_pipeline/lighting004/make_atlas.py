"""Original natural materials, without external artwork."""
from PIL import Image
import numpy as np,math,sys
from pathlib import Path
P=Path(sys.argv[1]);P.mkdir(parents=True,exist_ok=True)
T=256; rng=np.random.default_rng(320045); Y,X=np.mgrid[:T,:T]; atlas=np.empty((1024,1024,3),np.uint8)
colors=[(111,107,94),(142,139,127),(197,185,161),(50,43,39),(37,29,25),(118,80,46),(81,57,39),(159,87,47),(96,121,100),(132,111,72),(197,156,96),(157,103,53),(111,70,37),(217,201,170),(76,82,77),(192,111,66)]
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
  a+=np.cos((X+Y*.65)*.029)*13+np.exp(-((X+Y*.65-T*.86)/17)**2)*20+np.sin(Y*.05)*3
 elif i in (2,12,14,15):
  a+=np.sin(X*.39+Y*.009)*2.2+np.sin(X*.075)*2
  for q in range(90):
   xx=rng.uniform(0,T);yy=rng.uniform(0,T);a+=np.exp(-((X-xx)**2/2+(Y-yy)**2/18))*rng.uniform(-7,7)
 elif i in (13,):
  a+=np.cos(X*.70)*2+np.cos(Y*.73)*2
  for q in range(220):
   x=rng.uniform(0,T);y=rng.uniform(0,T);a+=np.exp(-((X-x)**2/6+(Y-y)**2/12))*rng.uniform(-10,17)
 tile=np.clip(np.array(c)[None,None,:]+(n+a)[:,:,None],0,255).astype(np.uint8)
 atlas[i//4*T:(i//4+1)*T,i%4*T:(i%4+1)*T]=tile
Image.fromarray(atlas).save(P/'lighting_materials.jpg',quality=93)

E=np.empty((256,256,3),np.uint8); Y,X=np.mgrid[:128,:128]
for k in range(4):
 f=Y/127; grain=rng.normal(0,2,(128,128)); flicker=np.sin(X*.13+Y*.05)*4
 if k==0: rr=np.full_like(f,249);gg=146+32*np.sin(X*.021);bb=np.full_like(f,48)
 elif k==1: rr=np.full_like(f,246);gg=np.full_like(f,241);bb=229+8*np.cos(X*.025)
 elif k==2: rr=226+20*np.sin(X*.025);gg=np.full_like(f,30);bb=np.full_like(f,20)
 else: rr=np.full_like(f,22);gg=198+30*np.cos(X*.03);bb=np.full_like(f,65)
 E[(k//2)*128:(k//2+1)*128,(k%2)*128:(k%2+1)*128]=np.clip(np.stack([rr+grain+flicker,gg+grain,bb+grain],-1),0,255).astype(np.uint8)
Image.fromarray(E).save(P/'lighting_emission.png')
