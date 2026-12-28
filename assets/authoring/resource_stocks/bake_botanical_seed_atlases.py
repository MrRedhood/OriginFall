#!/usr/bin/env python3
"""Original compact PBR seed-stock atlases. No external images or scans."""
from pathlib import Path
import math
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter
from botanical_seed_specs import QA,SPECS
N=256
yy,xx=np.mgrid[0:N,0:N].astype(np.float32);u=xx/N;v=yy/N
for aid,spec in SPECS.items():
 rng=np.random.default_rng(spec['seed']);style=spec['style']
 base=np.zeros((2*N,2*N,3),np.float32);normal=np.zeros_like(base);mr=np.zeros_like(base)
 def noise(sigma):
  t=gaussian_filter(rng.normal(size=(N,N)),sigma,mode='wrap');return (t-t.mean())/max(t.std(),1e-6)
 def tile(k,color,height,rough):
  y=k//2*N;x=k%2*N
  dy,dx=np.gradient(height)
  n=np.stack((-dx*1.7,dy*1.7,np.ones_like(height)),axis=2);n/=np.linalg.norm(n,axis=2,keepdims=True)
  base[y:y+N,x:x+N]=np.clip(color,0,1);normal[y:y+N,x:x+N]=(n+1)*.5
  mr[y:y+N,x:x+N,0]=1;mr[y:y+N,x:x+N,1]=np.clip(rough,.39,.96)
 # Distinct practical gathering support. The wood is locally worn, not
 # polished modern tableware; the folded cloth has fine crossing fibres.
 if style=='nettle':
  wind=noise((6,3));grain=.5+.5*np.sin(2*np.pi*(u*17+.31*v+.16*wind))
  fine=.5+.5*np.cos(2*np.pi*(u*90+v*.8+.11*noise((4,1))))
  knot=noise(12);shade=.76+.17*grain+.07*fine+.035*knot
  col=np.array([.49,.30,.155]) * shade[:,:,None]
  tile(0,col,.19*grain+.035*fine+.033*noise(1),.83+.04*noise(5))
 else:
  warp=.5+.5*np.cos(2*np.pi*(u*37+.09*noise((4,1))))
  weft=.5+.5*np.cos(2*np.pi*(v*31+.09*noise((1,4))))
  switch=(np.floor(u*37)+np.floor(v*31))%2<1
  weave=np.where(switch,.76*warp+.24*weft,.24*warp+.76*weft)
  shade=.82+.16*weave+.028*noise(.8)+.026*noise(9)
  col=np.array([.64,.53,.37])*shade[:,:,None]
  tile(0,col,.11*weave+.025*noise(.7),.91+.022*noise(6))
 # Dense seed bed represented at millimetre-scale on the stock mound. The
 # visible individual mesh seeds sit on this baked, irregular packed layer.
 # Colour artwork is species-specific but illustrative, not a diagnostic key.
 if style=='nettle':
  pal=np.array([[.66,.50,.28],[.53,.42,.23],[.74,.61,.38],[.47,.46,.26],[.58,.48,.30],[.44,.34,.19]],np.float32)
  n=11500;rx=(1.8,3.7);ry=(1.10,2.35);bg=np.array([.40,.30,.18],np.float32)
 else:
  pal=np.array([[.35,.19,.11],[.43,.25,.15],[.30,.17,.10],[.52,.32,.19],[.39,.23,.14],[.25,.15,.09]],np.float32)
  n=10500;rx=(2.7,4.8);ry=(.85,1.9);bg=np.array([.24,.15,.10],np.float32)
 col=np.broadcast_to(bg,(N,N,3)).copy();he=np.zeros((N,N),np.float32);rough=np.full((N,N),.88,np.float32);occupied=np.zeros((N,N),bool)
 for i in range(n):
  cx=float(rng.uniform(0,N));cy=float(rng.uniform(0,N));a=float(rng.uniform(0,2*math.pi));r1=float(rng.uniform(*rx));r2=float(rng.uniform(*ry))
  col0=pal[int(rng.integers(len(pal)))]*float(rng.uniform(.88,1.13));rad=int(math.ceil(max(r1,r2)+1.5))
  X,Y=np.meshgrid(np.arange(int(cx)-rad,int(cx)+rad+1),np.arange(int(cy)-rad,int(cy)+rad+1))
  Xd=X-cx;Yd=Y-cy;xi=(Xd*math.cos(a)+Yd*math.sin(a))/r1;yi=(-Xd*math.sin(a)+Yd*math.cos(a))/r2
  q=xi*xi+yi*yi;inside=q<=1
  if not np.any(inside):continue
  x=X[inside]%N;y=Y[inside]%N;q=q[inside];xi=xi[inside];yi=yi[inside]
  h=np.sqrt(np.clip(1-q,0,1));groove=np.exp(-((yi-.03)/.25)**2)*np.clip(1-xi*xi,0,1) if style=='plantain' else np.zeros_like(h)
  shade=.76+.23*h+.075*xi-.085*groove
  highlight=col0[None,:]*shade[:,None]
  col[y,x]=np.clip(highlight,.0,1);he[y,x]=(.11+.21*h-.042*groove).astype(np.float32);rough[y,x]=float(rng.uniform(.68,.88));occupied[y,x]=True
 coverage=float(occupied.mean());assert coverage>.87,(aid,coverage)
 print('BOTANICAL_SEED_MOUND_COVERAGE',aid,round(coverage,5),'representative densely layered texture coverage',flush=True)
 # Subtle particulate irregularity between visible seeds.
 col=np.clip(col*(1+.024*noise(.8)[:,:,None]+.026*noise(6)[:,:,None]),0,1)
 tile(1,col,he+.016*noise(.5),rough)
 # Two shell pigment variations for real tiny individual raised seed meshes.
 for k,f in [(2,1.0),(3,.81 if style=='nettle' else .75)]:
  seedcol=pal[2 if style=='nettle' else 1]*f
  fine=.5+.5*np.sin(2*np.pi*(u*57+v*.7+.12*noise((3,1))))
  flow=.5+.5*np.cos(2*np.pi*(u*11+v*2+.16*noise(5)))
  groove=np.exp(-((u-.49)/.075)**2)*np.clip(np.sin(np.pi*v),0,1) if style=='plantain' else np.exp(-((v-.10)/.15)**2)*.5
  shade=.86+.105*fine+.055*flow+.035*noise(2)-.13*groove
  color=seedcol[None,None,:]*shade[:,:,None]
  tile(k,color,.052*fine+.026*flow-.055*groove+.010*noise(.7),.72+.06*flow-.10*groove)
 out=QA/'atlas'/aid;out.mkdir(parents=True,exist_ok=True)
 for kind,im in [('albedo',base),('normal',normal),('roughness',mr)]:
  Image.fromarray(np.clip(np.round(im*255),0,255).astype(np.uint8),'RGB').save(out/(kind+'.png'),optimize=True)
 print('BOTANICAL_SEED_ATLAS',aid,style,'512x512 actual original PBR tiles',flush=True)
