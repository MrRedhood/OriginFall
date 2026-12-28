#!/usr/bin/env python3
"""Original head-only skin pigment, hair strand, eye and ear PBR atlas.
No person reference photos, copied skin textures, facial scans or external assets.
"""
import pathlib,sys,json,struct,math
from math import pi
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter
from founder_spec import SPECS,profile,width,QMIN
ROOT=pathlib.Path(__file__).resolve().parents[4]
N=512
def srgb(linear):
 a=np.array(linear,np.float32);return np.where(a<=.0031308,12.92*a,1.055*a**(1/2.4)-.055)
def ss(a,b,x):
 t=np.clip((x-a)/(b-a),0,1);return t*t*(3-2*t)
def g(x,y,cx,cy,sx,sy):return np.exp(-((x-cx)/sx)**2-((y-cy)/sy)**2)
def blend(a,b,m):return a+(np.asarray(b)-a)*m[:,:,None]
def get_palette(path):
 b=path.read_bytes();l=struct.unpack_from('<I',b,12)[0];d=json.loads(b[20:20+l]);m={x['name'].split('_',1)[-1]:x['pbrMetallicRoughness'].get('baseColorFactor',[1,1,1,1])[:3] for x in d['materials']}
 return m['skin'],m['hair'],m['lip']
def gen(name,aid,palette,h,s):
 rng=np.random.default_rng(s['seed']);skin,hair,lip=map(srgb,palette)
 al=np.zeros((N,N,3),np.float32);normal=np.zeros_like(al);rough=np.zeros_like(al)
 def noise(shape,sigma):
  a=gaussian_filter(rng.normal(size=shape),sigma);return (a-a.mean())/max(a.std(),1e-5)
 def tile(y,x,col,height,R):
  dy,dx=np.gradient(height)
  v=np.stack([-dx,dy,np.ones_like(dx)],axis=2);v/=np.linalg.norm(v,axis=2,keepdims=True)
  H,W=height.shape;al[y:y+H,x:x+W]=np.clip(col,0,1);normal[y:y+H,x:x+W]=(v+1)*.5
  rough[y:y+H,x:x+W,0]=1;rough[y:y+H,x:x+W,1]=np.clip(R,.18,.95)
 # Actual head UV tile 512x256 (padded edges, sampled from anatomical q/a).
 H,W=256,512;vv,uu=np.mgrid[0:H,0:W].astype(np.float32);uu=np.clip((uu/W-.014)/.972,0,1);v=np.clip(((1-vv/H)-.014)/.972,0,1)
 a=uu*2*pi;q=QMIN+(1-QMIN)*v
 w=np.array([width(float(t),s) for t in q[:,0]],dtype=np.float32)[:,None]
 xn=w*np.cos(a);front=ss(0,.75,-np.sin(a));head=ss(-.17,.05,q)
 shape=(H,W);pore=noise(shape,.48);macro=noise(shape,13);fine=noise(shape,2.4)
 col=np.broadcast_to(skin,(H,W,3)).copy()
 # Preserve the existing complexion at the neck/collar; modest pigment
 # variation across skin improves close appearance, without changing identity.
 col*=1-(.066*head)[:,:,None]
 col+=((macro*.012+fine*.011+pore*.006)*head)[:,:,None]*np.array([1,.86,.77])
 cheek=(g(xn,q,-.45,.43,.26,.17)+g(xn,q,.45,.43,.26,.17))*front*head
 col+=cheek[:,:,None]*np.array([.025,-.020,-.015])
 under=(g(xn,q,-s['eye_sep'],s['eye_q']-.045,.18,.048)+g(xn,q,s['eye_sep'],s['eye_q']-.045,.18,.048))*front
 col-=under[:,:,None]*np.array([.027,.033,.035])
 # Subtle nose warmth and localized T-zone hue/roughness.
 nose=g(xn,q,0,.414,.20,.12)*front
 col+=nose[:,:,None]*np.array([.018,-.012,-.009])
 jaw=g(xn,q,0,.125,.52,.10)*front
 col-=jaw[:,:,None]*np.array([.014,.011,.010])
 # Individual neutral lips: sculpt geometry supplies volume; pigment and
 # tapered slit are directly aligned to that continuous facial surface.
 t=xn/s['mouth_width'];mq=.265+s['mouth_asym']*t+.0045*np.exp(-((np.abs(t)-.35)/.26)**2)-.003*np.minimum(1,np.abs(t))**1.5
 edge=ss(1.03,.88,np.abs(t));upper=np.exp(-((q-mq-.015)/.017)**2)*edge*front
 lower=np.exp(-((q-mq+.016)/.023)**2)*edge*front
 lip_target=np.clip(lip*np.array([.91,.87,.88])+np.array([.015,.004,.004]),0,1)
 col=blend(col,lip_target,np.clip(upper*.68+lower*.64,0,1))
 slit=np.exp(-((q-mq)/.0052)**2)*edge*front
 col*=1-(slit*.48)[:,:,None]
 # Nostril pigment lies on the authored sculpted underside, not floating geometry.
 nost=(g(xn,q,-s['nose_width']*.50,.369,.048,.013)+g(xn,q,s['nose_width']*.50,.369,.048,.013))*front
 col*=1-(nost*.64)[:,:,None]
 # Soft individual tapered eyebrow: tiny directional hair marks, skin shows
 # through. Geometric brow ridge remains part of continuous face.
 brow=np.zeros(shape,np.float32)
 for sg in [-1,1]:
  dx=(xn-sg*s['eye_sep'])/.235
  bq=s['eye_q']+.076+s['brow_arch']*np.exp(-((dx+sg*.12)/.69)**2)+s['brow_angle']*dx*sg
  thick=.010+.010*(1-np.minimum(1,abs(dx)))
  mask=np.exp(-((q-bq)/np.maximum(.006,thick))**2)*ss(1.1,.78,np.abs(dx))*front
  hairs=np.clip(.80+.10*np.sin(2*pi*(xn*54+q*13+.22*fine))+.10*pore,.45,1)
  brow=np.maximum(brow,mask*hairs)
 col=blend(col,np.clip(hair*.72,0,1),brow*.87)
 # Skin micropores barely perturb tangent normals; lips and hairline retain
 # tonal detail instead of artificial oversized specular highlights.
 height=(pore*.005+fine*.008+macro*.003)*head
 height+=((lower+upper)*.006*np.sin(2*pi*xn*40))
 R=.69-.085*nose-.07*(upper+lower)-.03*cheek
 tile(0,0,col,height,R)
 # Hair strand tile: direction from scalp rim to crown/length; short fine
 # pigment grains and broad lock highlights, never a monochrome helmet.
 H=W=256;yy,xx=np.mgrid[0:H,0:W].astype(np.float32);u=xx/W;v=yy/H
 fibers=.5+.5*np.sin(2*pi*(u*77+.42*np.sin(2*pi*v*1.4+s['part'])+.15*noise((H,W),(3,1))))
 lock=.5+.5*np.sin(2*pi*(u*15+.26*np.sin(2*pi*v+s['part'])))
 hair_col=hair[None,None,:]*(.79+.20*lock+.15*fibers+.044*noise((H,W),(7,1.8)))[:,:,None]
 hair_h=.032*fibers+.012*lock+.004*noise((H,W),.7)
 tile(256,0,hair_col,hair_h,.71-.045*lock+.023*noise((H,W),5))
 # Eye opening UV: eye iris radius in metres relative to exact eye opening.
 H=W=128;yy,xx=np.mgrid[0:H,0:W].astype(np.float32);u=(xx+.5)/W;v=1-(yy+.5)/H
 rx=h*.052*(.98+.015*(int(aid[-2:])%4))*s['face_width'];hh=h*(1-.859)-.004*h
 ex=rx*s['eye_width']*1.16;ez=hh*s['eye_height']*.84;ir=.0059
 xxm=(u-.5)*2*ex;zzm=(v-.53)*2*ez;r=np.sqrt(xxm**2+zzm**2);angle=np.arctan2(zzm,xxm)
 sclera=np.zeros((H,W,3),np.float32)+np.array([.80,.78,.73],np.float32)
 corner=ss(.75,1,abs(u-.5)*2);sclera=blend(sclera,np.array([.68,.54,.51]),corner*.22)
 rad=np.clip(r/ir,0,1);fib=.5+.5*np.sin(angle*64+rad*11+1.4*np.sin(angle*13))
 iris=np.zeros_like(sclera)+np.array([.185,.120,.072],np.float32)
 iris+=fib[:,:,None]*np.array([.047,.028,.012]);iris*=1-ss(.78,1,rad)[:,:,None]*.5
 iris=blend(iris,np.array([.026,.018,.013]),ss(.00245,.00218,r))
 iris_mask=ss(ir+.00035,ir-.0002,r);eye=blend(sclera,iris,iris_mask)
 # A thin warm dark lid margin around the actual almond aperture makes
 # the sclera distinct from pale skin without a drawn makeup outline.
 boundary=np.sqrt(((u-.5)*2)**2+(((v-.5)*2)/np.maximum(.72,1-.18*np.abs((u-.5)*2)))**2)
 rim=ss(.78,1.04,boundary)
 eye=blend(eye,np.array([.24,.16,.125]),rim*.68)
 eye=blend(eye,np.array([.23,.16,.13]),ss(.64,.91,v)*ss(.58,.96,boundary)*.70)
 tile(256,256,eye,np.zeros((H,W),np.float32),np.ones((H,W),np.float32)*.28)
 # Warm ear interior with soft shadow toward concha; neutral matching skin rim.
 rr=np.sqrt(((u-.5)*2)**2+((v-.5)*2)**2)
 ear=skin[None,None,:]+g((u-.5)*2,(v-.5)*2,0,0,.75,.82)[:,:,None]*np.array([.018,-.021,-.020])
 ear*=1-(ss(.68,.05,rr)*.10)[:,:,None]
 tile(256,384,ear,np.zeros((H,W),np.float32),np.ones((H,W),np.float32)*.68)
 # Ring unwrapped, upper arc receives a narrow subtle lid margin.
 H,W=128,256;yy,xx=np.mgrid[0:H,0:W].astype(np.float32);u=xx/W;v=1-yy/H;upper=np.maximum(0,np.sin(2*pi*u));lower=np.maximum(0,-np.sin(2*pi*u))
 lid=np.broadcast_to(skin*.96,(H,W,3)).copy()
 margin=(.56*upper+.30*lower+.10)*np.exp(-((v-.06)/.17)**2)
 lid=blend(lid,np.array([.20,.125,.095]),np.clip(margin,0,.85))
 crease=(.14*upper+.035*lower)*np.exp(-((v-.44)/.09)**2)
 lid*=1-crease[:,:,None]
 tile(384,256,lid,np.zeros((128,256),np.float32),np.ones((128,256),np.float32)*.65)
 out=ROOT/'qa/atlas'/name;out.mkdir(parents=True,exist_ok=True)
 for k,a in [('albedo',al),('normal',normal),('roughness',rough)]:
  Image.fromarray(np.clip(np.round(a*255),0,255).astype(np.uint8),'RGB').save(out/(name+'_'+k+'.png'),optimize=True,compress_level=7)
def main():
 baseline=pathlib.Path(sys.argv[1]);d=json.loads((baseline/'world_generation/game/data/citizen_visual_registry.json').read_text());rows={r['id']:r for r in d['archetypes']}
 for name,aid in d['founder_bindings'].items():
  row=rows[aid];palette=get_palette(baseline/row['lods']['R0']['repo_path']);gen(name,aid,palette,float(row['height_m']),SPECS[name]);print('ATLAS',name,flush=True)
if __name__=='__main__':main()
