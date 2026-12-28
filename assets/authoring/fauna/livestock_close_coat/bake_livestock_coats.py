#!/usr/bin/env python3
"""Original anatomical livestock PBR close coats on preserved UV charts.

Reuse the verified continuous UV raster/noise infrastructure from the wildlife
close pipeline. All pigment derives from user project's original exact atlas;
new short hair, compact fleece, and coarse guard hairs are procedurally authored
in physically continuous local geometry space. No external artwork.
"""
from pathlib import Path
import sys,argparse,json,hashlib,math
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter
ROOT=Path(__file__).resolve().parents[4]
IDS={'PAN-000026':'Cattle','PAN-000051':'Sheep','PAN-000052':'DomesticGoat'}
N=1024

def coat(aid,src,cand,out,C):
 d,b=C.glb(cand);od,ob=C.glb(src);p,n,s,mask,near,stats=C.raster(d,b)
 base=np.asarray(C.image(od,ob,1).resize((N,N),Image.Resampling.LANCZOS),np.float32)/255
 original_normal=np.asarray(C.image(od,ob,0).resize((N,N),Image.Resampling.BICUBIC),np.float32)/255
 lum=base@np.array([.2126,.7152,.0722],np.float32);cov=float(np.count_nonzero(mask&(lum>.02))/np.count_nonzero(mask));assert cov>.94,(aid,cov)
 stats['matching_original_albedo_fraction']=cov
 P=p[mask];norm=C.normalize(n[mask]);sem=s[mask];basev=base[mask];L=lum[mask]
 x,y,z=P.T;nx,ny,nz=norm.T;head,ear,paw,legs,body,tail,neck=sem.T;face=np.clip(head+neck,0,1);limb=np.clip(legs+paw,0,1)
 lo=np.array(stats['bounds_min']);hi=np.array(stats['bounds_max']);dims=hi-lo
 X=x/(dims[0]*.5);Y=y/dims[1];Z=z/dims[2]
 ss=C.ss;g=C.g;noise=C.noise;lerp=C.lerp
 seed=int(aid[-6:])+1551
 broad=noise(X*5,Y*10,Z*8,seed+1)-.5
 # Independent anisotropic fields: flank-to-rump, cheek/muzzle, vertical
 # legs, ears. Frequency scales follow actual metre dimensions.
 torso=noise(X*100,(Y+Z*.13)*128,Z*52,seed)
 torso2=noise(X*179,(Y+Z*.18)*181,Z*90,seed+7)
 leg_f=noise(X*103,Y*32,Z*129,seed+3);face_f=noise(X*127,(Y-Z*.13)*147,Z*54,seed+6)
 ear_f=noise(X*132,Y*49,Z*119,seed+8)
 blend=np.clip(face+limb+ear,0,1)
 f=(torso*(1-blend)+leg_f*limb+face_f*face+ear_f*ear)/np.maximum((1-blend)+limb+face+ear,1)
 fine=(torso2*(1-blend)+noise(X*157,Y*26,Z*151,seed+11)*limb+noise(X*173,(Y-Z*.12)*163,Z*41,seed+21)*face+noise(X*176,Y*36,Z*185,seed+31)*ear)/np.maximum((1-blend)+limb+face+ear,1)
 strand=np.clip((f-.5)*1.4+(fine-.5)*.45,-1,1)
 # Original dark eye, dark hoof and light horn pigmentation remain
 # identifiable. Cattle, sheep, goat receive different pelt physiology.
 if aid=='PAN-000026':
  horn=np.clip(head+neck,0,1)*ss(1.66,1.88,y)*ss(.40,.67,L)
  muzzle=head*ss(1.54,1.78,z)*ss(1.42,1.15,y)
  eye=head*ss(.14,.035,L)*g(y,1.453,.080)*g(z,1.325,.11)
  hoof=paw*ss(.15,.035,y)
  # Preserve source creamy horn and hoof structure; darkened nose
  # leather, warm rich chestnut and very short directional hide hairs.
  wax=np.clip(horn+eye+hoof+muzzle,0,1);fur=np.clip(1-.94*wax-.42*ear,0,1)
  dorsal=body*ss(1.48,1.76,y);shoulder=np.clip(body+neck,0,1)*g(z,.48,.36)*g(y,1.40,.47)
  flank=body*g(z,-.18,.48)*g(y,1.26,.28)
  lower=body*ss(1.04,.82,y);throat=neck*ss(1.40,.99,y)
  target=np.clip(basev*np.array([.97,.93,.88]),0,1)
  target+=broad[:,None]*np.array([.075,.058,.044])*fur[:,None]
  target+=strand[:,None]*np.array([.075,.061,.046])*fur[:,None]
  target*=1-(.07*dorsal+.07*shoulder)[:,None]
  target+=flank[:,None]*np.array([.020,.014,.008])
  target=lerp(target,np.array([.59,.44,.32]),np.clip(lower*.22+throat*.25,0,1)[:,None])
  # Short hair terminates around a subtly irregular leather muzzle; no
  # oversized nose dots. Authored nose and eyes remain dark.
  target=lerp(target,np.array([.23,.155,.112]),(muzzle*.70)[:,None])
  pores=noise(X*185,Y*185,Z*155,seed+40)
  target+=(pores-.5)[:,None]*np.array([.045,.039,.033])*muzzle[:,None]
  horn_ring=np.sin(2*math.pi*(y*24+.24*noise(X*24,Y*14,Z*24,seed+45)))
  target=lerp(target,basev*(1+.035*horn_ring[:,None]),horn[:,None]*.90)
  target=lerp(target,basev,np.clip(eye+hoof*.78,0,1)[:,None])
  tuft=tail*ss(.49,.33,y)*ss(-1.15,-1.35,z)
  target=lerp(target,np.array([.22,.15,.105]),(tuft*.75)[:,None])
  inner=ear*ss(.18,.75,np.abs(nz))*.35;target=lerp(target,basev*np.array([1.19,1.01,.92]),inner[:,None])
  rough=.76+.04*ss(.05,.82,f)*fur+.08*tuft-.32*muzzle-.34*eye-.14*horn-.10*hoof
  mic=(f*.55+fine*.45)*fur+pores*muzzle*.26+(.5+.5*horn_ring)*horn*.055
  normal_strength=.085;normal_flat=np.zeros_like(y)
 elif aid=='PAN-000051':
  # Original cream/greige sheep. Compact, dense naturally crimped fleece
  # texture at fine scale, with a realistic contrasting short-hair face,
  # ears and exposed lower legs; no stylized fluffy globes or wool geometry.
  muzzle=head*ss(.78,.855,z)*ss(.80,.70,y)
  eye=head*ss(.15,.04,L)*g(y,.85,.045)*g(z,.665,.065)
  hoof=paw*ss(.090,.028,y)
  fleece=np.clip(body+neck*.90+legs*ss(.40,.63,y)*.74,0,1)*np.clip(1-ear*.92-head*.85-paw*.97,0,1)
  wax=np.clip(muzzle+eye+hoof,0,1);fur=np.clip(1-.93*wax-.45*ear,0,1)
  # Locally crimped wool fibres and small coherent staple shading. Use
  # short continuous 3D texture only, not large high-contrast spots.
  crimp_phase=noise(X*38,Y*49,Z*47,seed+41)
  crimp=.5+.5*np.sin(2*math.pi*(X*72+Y*88+Z*61+.63*crimp_phase+.23*noise(X*47,Y*61,Z*54,seed+45)))
  staple=noise(X*53,Y*65,Z*56,seed+42)
  wool_f=np.clip(.50*staple+.28*crimp+.22*fine,0,1)
  fleece_tone=noise(X*16,Y*20,Z*15,seed+46)-.5
  target=np.clip(basev*np.array([1.02,1.01,.985]),0,1)
  # Blend out the earlier exaggerated coarse baked speckle on fibre only,
  # retain its broad underlying cream colours elsewhere.
  fleece_base=lerp(basev,np.array([.69,.665,.605]),(.33*fleece)[:,None])
  target=lerp(target,fleece_base,fleece[:,None])
  target+=fleece_tone[:,None]*np.array([.066,.058,.048])*fleece[:,None]
  target+=(wool_f-.5)[:,None]*np.array([.106,.091,.077])*fleece[:,None]
  staple_relief=ss(.55,.82,staple)-ss(.46,.16,staple)
  target+=staple_relief[:,None]*np.array([.033,.030,.026])*fleece[:,None]
  target+=strand[:,None]*np.array([.050,.046,.039])*(1-fleece)[:,None]*fur[:,None]
  jaw=head*g(z,.76,.15)*ss(.83,.72,y);target=lerp(target,np.array([.53,.49,.43]),(jaw*.25)[:,None])
  target=lerp(target,np.array([.25,.221,.193]),(muzzle*.72)[:,None])
  target=lerp(target,basev,np.clip(eye+hoof*.8,0,1)[:,None])
  rough=.77+.12*fleece-.34*muzzle-.36*eye-.12*hoof
  mic=wool_f*fleece+(f*.46+fine*.54)*(1-fleece)*fur
  normal_strength=.138
  # Soften the original coarse pockmarked flea-like texture on wool only.
  normal_flat=.43*fleece
 else:
  # Domestic goat: warm russet/brown short-coarse directional guard hairs,
  # narrow face, small natural dark muzzle and original beard/horn tones.
  horn=head*ss(.79,.885,y)*ss(.32,.54,L)
  horn_core=head*ss(.86,.94,y)
  muzzle=head*ss(.72,.81,z)*ss(.75,.65,y)
  eye=head*ss(.15,.04,L)*g(y,.79,.045)*g(z,.615,.055)
  hoof=paw*ss(.085,.03,y)
  wax=np.clip(horn+muzzle+eye+hoof,0,1);fur=np.clip(1-.95*wax-.36*ear,0,1)
  dorsal=body*ss(.70,.85,y);ventral=body*ss(.56,.44,y);beard=head*g(z,.64,.13)*ss(.66,.52,y)
  shoulder=np.clip(body+neck,0,1)*g(z,.26,.23)*g(y,.73,.20)
  target=np.clip(basev*np.array([.96,.92,.865]),0,1)
  target+=broad[:,None]*np.array([.090,.070,.053])*fur[:,None]
  target+=strand[:,None]*np.array([.090,.071,.054])*fur[:,None]
  target*=1-(.14*dorsal+.05*shoulder)[:,None]
  target=lerp(target,np.array([.59,.45,.30]),(ventral*.28)[:,None])
  target=lerp(target,basev*np.array([.70,.61,.54]),(beard*.53)[:,None])
  beard_f=noise(X*95,Y*24,Z*137,seed+45);target+=(beard_f-.5)[:,None]*np.array([.065,.053,.045])*beard[:,None]
  target=lerp(target,np.array([.24,.15,.106]),(muzzle*.65)[:,None])
  horn_ring=np.sin(2*math.pi*(y*48+.3*noise(X*24,Y*14,Z*24,seed+47)))
  horn_tone=lerp(basev,np.array([.70,.635,.54]),(horn_core*.30)[:,None])
  target=lerp(target,horn_tone*(1+.035*horn_ring[:,None]),np.clip(horn*.94+horn_core*.50,0,1)[:,None])
  target=lerp(target,basev,np.clip(eye+hoof*.82,0,1)[:,None])
  rough=.79+.07*beard-.31*muzzle-.36*eye-.17*horn-.09*hoof
  mic=(f*.46+fine*.54)*fur+beard_f*beard*.22+(.5+.5*horn_ring)*horn*.065
  normal_strength=.13;normal_flat=.24*body
 # Region-aligned tangent relief. No height derivative across unrelated UV
 # charts, no additional geometry and no excessive metallic sheen.
 target=np.clip(target,.016,.90);rough=np.clip(rough,.31,.94)
 height=np.zeros((N,N),np.float32);height[mask]=mic;height=height[tuple(near)]
 dy,dx=np.gradient(height);pad=p[tuple(near)];step=max(dims)*.011
 safe_x=np.linalg.norm(np.roll(pad,-1,axis=1)-np.roll(pad,1,axis=1),axis=-1)<step
 safe_y=np.linalg.norm(np.roll(pad,-1,axis=0)-np.roll(pad,1,axis=0),axis=-1)<step
 N0=C.normalize(original_normal[mask]*2-1)
 N0=C.normalize(lerp(N0,np.array([0,0,1]),normal_flat[:,None]))
 N0[:,0]-=np.clip(dx[mask]*normal_strength*2.7*safe_x[mask],-.14,.14)
 N0[:,1]+=np.clip(dy[mask]*normal_strength*2.7*safe_y[mask],-.14,.14)
 N1=C.normalize(N0)*.5+.5
 rgb=np.zeros((N,N,3),np.float32);rgb[mask]=target;rgb=rgb[tuple(near)]
 normal=np.zeros_like(rgb);normal[mask]=N1;normal=normal[tuple(near)]
 mr=np.zeros_like(rgb);mr[mask,0]=1;mr[mask,1]=rough;mr=mr[tuple(near)]
 out.mkdir(parents=True,exist_ok=True);C.save_rgb(out/'close_albedo.png',rgb);C.save_rgb(out/'close_normal.png',normal)
 Image.fromarray(np.round(np.clip(mr,0,1)*255).astype(np.uint8),'RGB').resize((512,512),Image.Resampling.BILINEAR).save(out/'close_roughness.png',optimize=True,compress_level=7)
 stats.update({'albedo_dimensions':[N,N],'normal_dimensions':[N,N],'roughness_dimensions':[512,512],'roughness_range':[float(rough.min()),float(rough.max())],'albedo_srgb_mean_before':basev.mean(0).tolist(),'albedo_srgb_mean_after':target.mean(0).tolist(),'mean_abs_rgb_delta':float(np.mean(abs(target-basev))),'texture_sha256':{f.name:hashlib.sha256(f.read_bytes()).hexdigest() for f in out.glob('*.png')}})
 (out/'coat_metrics.json').write_text(json.dumps(stats,indent=2)+'\n');print(aid,stats,flush=True)

def main():
 p=argparse.ArgumentParser();p.add_argument('baseline',type=Path);p.add_argument('--id',choices=IDS);a=p.parse_args();baseline=a.baseline.resolve()
 sys.path.insert(0,str(baseline/'assets/authoring/fauna/close_coat'));import bake_close_coats as C
 reg=json.loads((baseline/'world_generation/game/data/animal_animation_bindings.json').read_text())['animals']
 for aid in ([a.id] if a.id else IDS):coat(aid,baseline/reg[aid]['repository_path'],ROOT/'qa'/f'{aid}_candidate.glb',ROOT/'qa'/'coat'/aid,C)
if __name__=='__main__':main()
