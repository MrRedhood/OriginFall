#!/usr/bin/env python3
"""Original compact PBR atlas for a rustic mixed fruit/hazelnut stock visual."""
from pathlib import Path
from PIL import Image
import numpy as np
from scipy.ndimage import gaussian_filter
ROOT=Path(__file__).resolve().parents[3];out=ROOT/'qa/atlas';out.mkdir(parents=True,exist_ok=True)
N=256;rng=np.random.default_rng(104619)
v,u=np.mgrid[0:N,0:N].astype(np.float32)/N
base=np.zeros((N*2,N*2,3),np.float32);normal=np.zeros_like(base);mr=np.zeros_like(base)
def noise(sigma):
 x=gaussian_filter(rng.normal(size=(N,N)),sigma);return (x-x.mean())/max(x.std(),1e-4)
def tile(k,color,height,rough):
 y=k//2*N;x=k%2*N
 dy,dx=np.gradient(height)
 n=np.stack([-dx*2.0,dy*2.0,np.ones_like(height)],2);n/=np.linalg.norm(n,axis=2,keepdims=True)
 base[y:y+N,x:x+N]=np.clip(color,0,1)
 normal[y:y+N,x:x+N]=(n+1)*.5
 mr[y:y+N,x:x+N,0]=1;mr[y:y+N,x:x+N,1]=np.clip(rough,.45,.95)
# Woven-bark natural fibers: alternating over/under crossing and fine grain.
w1=.5+.5*np.cos(2*np.pi*(u*13+.12*noise(8)))
w2=.5+.5*np.cos(2*np.pi*(v*9+.12*noise(8)))
checker=((np.floor(u*13)+np.floor(v*9))%2).astype(bool)
h=np.where(checker,w1*.8+w2*.2,w2*.8+w1*.2)
fiber=.5+.5*np.sin(2*np.pi*(u*95+v*4+.22*noise(3)))
shade=(.70+.25*h+.08*fiber+.035*noise(3))
color=np.array([.55,.36,.19],np.float32)[None,None,:]*shade[:,:,None]
tile(0,color,.20*h+.045*fiber+.02*noise(1),.84+.04*noise(8))
# Hazelnut kernels: warm cream/cinnamon uneven skin, fine longitudinal flecks.
gr=.5+.5*np.sin(2*np.pi*(u*41+v*2+.18*noise(6)))
skin=np.clip(.5+.22*noise(12)+.07*noise(2),0,1)
color=np.array([.77,.59,.34])[None,None,:]*(.87+.13*gr+.08*noise(6))[:,:,None]
color=color*(1-.13*skin[:,:,None]);color[:,:,0]+=skin*.032
tile(1,color,.065*gr+.035*noise(1),.75+.07*skin)
# Air-dried-looking fruit bits, irregular golden-brown pigment and wrinkles.
wr=.5+.5*np.sin(2*np.pi*(u*9+v*5+.35*noise(6)))
wr2=.5+.5*np.sin(2*np.pi*(v*16-u*3+.28*noise(3)))
h=.55*wr+.30*wr2+.15*noise(1)
color=np.array([.66,.43,.20])[None,None,:]*(.78+.22*wr+.09*noise(8)+.10*wr2)[:,:,None]
tile(2,color,.14*h,.80+.06*noise(4))
# Dark dried berry-like pieces: maroon/deep purple irregular dimpled skin.
dots=noise(1);cr=.5+.5*np.sin(2*np.pi*(u*15+v*12+.42*noise(3)))
color=np.array([.30,.115,.125])[None,None,:]*(.82+.20*cr+.15*noise(5)+.065*dots)[:,:,None]
tile(3,color,.13*cr+.044*dots,.82+.05*noise(4))
for name,im in [('camp_ration_albedo',base),('camp_ration_normal',normal),('camp_ration_roughness',mr)]:
 Image.fromarray(np.clip(np.round(im*255),0,255).astype(np.uint8),'RGB').save(out/(name+'.png'),optimize=True)
