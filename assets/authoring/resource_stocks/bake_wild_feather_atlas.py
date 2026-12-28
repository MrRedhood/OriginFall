"""Original compact feather pigment, directionally grooved vane and shaft PBR."""
import numpy as np
from PIL import Image
from wild_feather_specs import QA
P=QA/'atlas';P.mkdir(exist_ok=True)
n=512
Y,X=np.mgrid[0:n,0:n].astype(np.float32)/(n-1)
U=X;V=1-Y
w=np.abs(U-.5)*2
# Atlas: left 80% is the vane. Width across the vane, length along v.
u=np.clip(U/.80,0,1);a=np.abs(u-.5)*2;v=V
# Barb trajectories sweep back from rachis, slight waviness and dark subtle
# interrupted cross bars. No photographed or external artwork.
t=(v-.158*a+.013*np.sin(u*13+v*16))
bars=.5+.5*np.sin((v*7.3+.13*np.sin(u*5+v*8)+.18*np.sin(u*9-v*5))*2*np.pi)
bands=(np.clip((bars-.30)/.53,0,1))**1.5
barb=.5+.5*np.sin(2*np.pi*(t*116+.28*np.sin(v*21+u*8)))
fine=.5+.5*np.sin(2*np.pi*(t*200+.32*np.sin(u*51+v*34)))
rng=np.random.default_rng(203118)
grain=rng.random((n,n),dtype=np.float32)-.5
broad=.5+.5*np.sin(v*22+u*3)*np.sin(v*5-u*17)
tone=.44+.19*bands+.034*(barb-.5)+.021*(fine-.5)+.024*(broad-.5)+.013*grain
tone+=.035*(1-a)*np.cos(v*7)
tone*=1-.11*a**2
rgb=np.stack([tone*1.04,tone*.965,tone*.865],-1)
# Separate shaft (right 20%), warm aged ivory gray, fine lengthwise grain and
# subdued natural translucency impression; opaque game PBR.
shaft=U>.80
s=np.clip((U-.8)/.2,0,1)
sh=.60+.08*np.cos((s-.5)*np.pi)+.035*np.sin(v*51+s*3)+.025*np.sin(s*95)+grain*.025
rgb[shaft]=np.stack([sh*1.035,sh*.955,sh*.805],-1)[shaft]
h=(barb-.5)*.47+(fine-.5)*.20+grain*.065
h[shaft]=((.5+.5*np.sin(s*110))*.09+grain*.03)[shaft]
dy,dx=np.gradient(h);norm=np.stack([-dx*.72,dy*.72,np.ones_like(dx)],-1);norm/=np.linalg.norm(norm,axis=-1,keepdims=True)
rough=.78+.10*a+.025*bands;rough[shaft]=.59+grain[shaft]*.07
mr=np.stack([np.ones_like(rough),rough,np.zeros_like(rough)],-1)
for name,data in [('albedo',rgb),('normal',norm*.5+.5),('roughness',mr)]:
 Image.fromarray(np.uint8(np.clip(np.round(data*255),0,255)),'RGB').save(P/(name+'.png'),optimize=True)
print('WILD_FEATHER_ORIGINAL_ATLAS',n,'3 maps',float(rgb.std()))
