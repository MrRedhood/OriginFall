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
IDS={'PAN-000023':'Horse','FAU-000001':'African_Elephant','FAU-000004':'Bengal_Tiger'}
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
 if aid=='PAN-000023':
  # Exact original chestnut base, cream blaze (if present), dark mane/tail.
  # Refined hair flow, muzzle leather, smooth hoof wall, subtle coat dappling.
  muzzle=head*ss(1.48,1.65,z)*ss(1.83,1.61,y)
  eye=head*ss(.15,.036,L)*g(y,1.99,.13)*g(z,1.23,.19)
  hoof=paw*ss(.16,.045,y)
  mane=np.clip(neck+head*.45,0,1)*ss(.26,.09,L)*ss(1.59,1.89,y)
  mane=np.maximum(mane,tail*.86)
  wax=np.clip(muzzle+eye+hoof,0,1);fur=np.clip(1-.95*wax-.65*mane-.38*ear,0,1)
  # Preserve exact white/dark pigmentation instead of inventing new markings.
  target=basev.copy()
  back=body*ss(1.48,1.82,y);flank=body*g(z,-.16,.45)*g(y,1.33,.29)
  target*=1-(.07*back)[:,None]
  target+=flank[:,None]*np.array([.028,.017,.009])
  target+=(broad[:,None]*np.array([.08,.066,.05])+strand[:,None]*np.array([.077,.06,.045]))*fur[:,None]
  mane_f=noise(X*124,Y*35,Z*118,seed+42)
  target+=(mane_f-.5)[:,None]*np.array([.08,.067,.055])*mane[:,None]
  target=lerp(target,basev*np.array([.81,.78,.75]),(muzzle*.65)[:,None])
  pore=noise(X*190,Y*176,Z*230,seed+45)
  target+=(pore-.5)[:,None]*np.array([.043,.039,.036])*muzzle[:,None]
  rings=np.sin((y+.008*noise(X*22,Y*15,Z*25,seed+55))*180.)
  target=lerp(target,basev*(1+.042*rings[:,None]),hoof[:,None]*.91)
  target=lerp(target,basev,eye[:,None])
  rough=.72+.08*fur+.09*mane-.27*muzzle-.39*eye-.13*hoof
  mic=(f*.55+fine*.45)*fur+mane_f*mane*.78+pore*muzzle*.22+(.5+.5*rings)*hoof*.11
  normal_strength=.13;normal_flat=.18*fur
 elif aid=='FAU-000001':
  # No fur on this elephant. Local wrinkle directions flow around joints,
  # trunk and thin ears, broad cross-hatched pebbled hide and skin folds.
  ivory=head*ss(.47,.69,L)*ss(2.60,3.25,z)*ss(1.02,1.48,y)
  eye=head*ss(.15,.035,L)*g(y,2.66,.29)*g(z,1.79,.40)
  trunk=ss(2.22,2.66,z)*ss(2.32,1.92,y)*ss(.74,.27,abs(x))*(1-ivory)
  trunk=np.clip(trunk,0,1)
  foot=legs*ss(.30,.07,y)
  skin=np.clip(1-.96*ivory-.98*eye,0,1)
  # Wrinkles in real-space coordinates with broad phase variation; trunk
  # rings are mostly crosswise to travel, legs mostly horizontal folds.
  phase=noise(X*13,Y*12,Z*12,seed+61)
  phase2=noise(X*24,Y*25,Z*17,seed+62)
  folds1=.5+.5*np.sin(2*math.pi*(Y*36+Z*14+2.5*phase+.77*phase2))
  folds2=.5+.5*np.sin(2*math.pi*(X*24-Z*21+Y*13+1.8*phase2+.93*phase))
  # Deep, narrow organically broken fissures, not procedural tiled grid.
  valley=ss(.14,.022,folds1)*(.30+.70*phase2)+ss(.07,.012,folds2)*.32
  trunk_f=.5+.5*np.sin(2*math.pi*(Y*83-Z*31+.61*phase+.19*phase2))
  trunk_v=ss(.16,.025,trunk_f)
  ear_f=.5+.5*np.sin(2*math.pi*(Y*39+Z*26+X*11+1.35*phase+.68*phase2))
  ear_v=ss(.17,.02,ear_f)
  leg_f=.5+.5*np.sin(2*math.pi*(Y*69+Z*10+.81*phase+.36*phase2))
  leg_v=ss(.19,.025,leg_f)
  skinmix=np.clip(trunk+ear+legs*.7,0,1)
  valley=valley*(1-skinmix)+trunk_v*trunk+ear_v*ear*.8+leg_v*legs*.7
  valley=np.clip(valley,0,1)
  grain=noise(X*120,Y*147,Z*123,seed+63)
  pores=noise(X*186,Y*202,Z*156,seed+65)
  target=basev*np.array([1.12,1.10,1.075])
  dust=noise(X*7,Y*11,Z*8,seed+66)
  target+=((dust-.5)*.102+(grain-.5)*.055+(pores-.5)*.028-valley*.045)[:,None]*np.array([1,.94,.86])*skin[:,None]
  target=lerp(target,basev*np.array([1.13,1.045,.985]),(ear*.37)[:,None])
  target=lerp(target,basev,np.clip(ivory+eye+foot*.55,0,1)[:,None])
  rough=.87+.045*skin-.20*ivory-.46*eye-.10*foot
  mic=(grain*.35+pores*.24+(1-valley)*.49)*skin
  normal_strength=.20;normal_flat=.28*skin
 else:
  # Retain the exact native black/orange/white striping, but vary texture
  # inside each pigment region. No randomized new stripe placement.
  eye=head*ss(.15,.035,L)*g(y,1.09,.13)*g(z,1.12,.15)
  muzzle=head*ss(1.25,1.38,z)*ss(.98,.81,y)
  pawpad=paw*ss(.075,.018,y)*ss(.23,.075,L)
  dark=ss(.27,.095,L)
  wax=np.clip(eye+muzzle*.6+pawpad,0,1);fur=np.clip(1-.94*wax-.34*ear,0,1)
  target=basev.copy()
  orange=ss(.10,.32,basev[:,0]-basev[:,2])*(1-dark)
  # Directional fine hairs plus subtle golden highlights, dark hair tips
  # remain dark without artificially broadening the stripes.
  shade=(broad*.045+strand*.070)*fur
  target+=shade[:,None]*(.24+.76*(1-dark))[:,None]*np.array([1,.88,.76])
  target+=orange[:,None]*np.array([.022,.012,.002])
  target=lerp(target,basev*np.array([1.05,1.02,.98]),(body*.17)[:,None])
  whiskerpad=head*g(z,1.27,.15)*g(y,.88,.09)*ss(.12,.40,L)
  pad_grain=noise(X*195,Y*166,Z*163,seed+45)
  target+=(pad_grain-.5)[:,None]*np.array([.025,.023,.019])*whiskerpad[:,None]
  target=lerp(target,basev,np.clip(eye+pawpad,0,1)[:,None])
  rough=.77+.095*fur-.38*eye-.24*muzzle-.19*pawpad
  mic=(f*.55+fine*.45)*fur+pad_grain*whiskerpad*.17
  normal_strength=.14;normal_flat=.20*fur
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
