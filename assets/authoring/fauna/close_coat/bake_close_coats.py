#!/usr/bin/env python3
"""Species-specific close-view coat texture bake on real R0C UV charts.

Original texture is the base and biological detail reference. The extra surface
pattern is sampled from continuous anatomical coordinates, not painted random
pixels or added hair geometry. New close material only; existing art untouched.
"""
import argparse,pathlib,json,struct,io,math,hashlib
import numpy as np
from PIL import Image
from scipy.ndimage import distance_transform_edt,gaussian_filter
ROOT=pathlib.Path(__file__).resolve().parents[4]
IDS={'FAU-000029':'WildBoar','FAU-000030':'Deer','FAU-000031':'Rabbit'}
N=1024

def glb(path):
 b=path.read_bytes();n,typ=struct.unpack_from('<II',b,12);assert typ==0x4e4f534a;d=json.loads(b[20:20+n]);return d,b[28+n:]
def array(d,b,k):
 a=d['accessors'][k];v=d['bufferViews'][a['bufferView']];o=v.get('byteOffset',0)+a.get('byteOffset',0);n=a['count'];w={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[a['type']];t={5126:'<f4',5125:'<u4',5123:'<u2',5121:'u1'}[a['componentType']];dt=np.dtype(t);stride=v.get('byteStride',dt.itemsize*w)
 return np.ndarray((n,w),dtype=dt,buffer=b,offset=o,strides=(stride,dt.itemsize)).copy()
def image(d,b,i):
 v=d['bufferViews'][d['images'][i]['bufferView']];p=v.get('byteOffset',0)
 return Image.open(io.BytesIO(b[p:p+v['byteLength']])).convert('RGB')
def normalize(v):
 return v/np.maximum(np.linalg.norm(v,axis=-1,keepdims=True),1e-6)
def ss(a,b,x):
 t=np.clip((x-a)/(b-a),0,1);return t*t*(3-2*t)
def g(x,c,w):return np.exp(-((x-c)/w)**2)
def lerp(a,b,t):return a+(b-a)*t
def noise(x,y,z,seed):
 # Deterministic continuous value-noise with vectorized integer hash. Fur
 # elongation is specified by input coordinates, not external source images.
 xi=np.floor(x).astype(np.int64);yi=np.floor(y).astype(np.int64);zi=np.floor(z).astype(np.int64)
 fx=ss(0,1,x-xi);fy=ss(0,1,y-yi);fz=ss(0,1,z-zi)
 def h(i,j,k):
  v=(i*73856093 ^ j*19349663 ^ k*83492791 ^ seed*2654435761).astype(np.uint32)
  v^=v>>np.uint32(16);v*=np.uint32(0x7feb352d);v^=v>>np.uint32(15);v*=np.uint32(0x846ca68b);v^=v>>np.uint32(16)
  return v.astype(np.float32)/4294967295.
 a=lerp(h(xi,yi,zi),h(xi+1,yi,zi),fx);c=lerp(h(xi,yi+1,zi),h(xi+1,yi+1,zi),fx)
 e=lerp(h(xi,yi,zi+1),h(xi+1,yi,zi+1),fx);f=lerp(h(xi,yi+1,zi+1),h(xi+1,yi+1,zi+1),fx)
 return lerp(lerp(a,c,fy),lerp(e,f,fy),fz)
def raster(d,b):
 p=d['meshes'][0]['primitives'][0];v=array(d,b,p['attributes']['POSITION']);normal=array(d,b,p['attributes']['NORMAL']);uv=array(d,b,p['attributes']['TEXCOORD_0']);idx=array(d,b,p['indices']).reshape(-1,3)
 js=array(d,b,p['attributes']['JOINTS_0']);weights=array(d,b,p['attributes']['WEIGHTS_0']);names=[d['nodes'][j]['name'] for j in d['skins'][0]['joints']]
 # Semantic weights are blended from exact imported bone influences, not a
 # second rig or global body scaling. [head,ears,paws,legs,body,tail,neck]
 labels=np.zeros((len(names),7),np.float32)
 for i,n in enumerate(names):
  if n=='head':labels[i,0]=1
  elif n.startswith('ear'):labels[i,1]=1
  elif n.endswith('Paw'):labels[i,2]=1
  elif 'Upper' in n or 'Lower' in n:labels[i,3]=1
  elif n.startswith('tail'):labels[i,5]=1
  elif n.startswith('neck'):labels[i,6]=1
  else:labels[i,4]=1
 groups=(labels[js]*weights[:,:,None]).sum(1)
 # glTF UV top origin, pixel centers; actual UV triangles provide per-pixel
 # P,N and semantic fields. Existing maps are sampled in the same UV frame.
 uv=uv*N-.5;xys=uv[idx];mask=np.zeros((N,N),bool)
 pos=np.zeros((N,N,3),np.float32);norm=np.zeros_like(pos);semantic=np.zeros((N,N,7),np.float32)
 collisions=0;degenerate=0
 for ti,xy in enumerate(xys):
  lo=np.maximum(np.ceil(xy.min(0)).astype(int),0);hi=np.minimum(np.floor(xy.max(0)).astype(int),N-1)
  if np.any(hi<lo):continue
  x0,y0=xy[0];x1,y1=xy[1];x2,y2=xy[2];den=(y1-y2)*(x0-x2)+(x2-x1)*(y0-y2)
  if abs(den)<1e-9:degenerate+=1;continue
  yy,xx=np.mgrid[lo[1]:hi[1]+1,lo[0]:hi[0]+1]
  aa=((y1-y2)*(xx-x2)+(x2-x1)*(yy-y2))/den;bb=((y2-y0)*(xx-x2)+(x0-x2)*(yy-y2))/den;cc=1-aa-bb
  inside=(aa>=-1e-5)&(bb>=-1e-5)&(cc>=-1e-5)
  if not np.any(inside):continue
  ix=xx[inside];iy=yy[inside];w=np.stack([aa[inside],bb[inside],cc[inside]],axis=1).astype(np.float32)
  pp=w@v[idx[ti]];nn=w@normal[idx[ti]];gg=w@groups[idx[ti]]
  prev=mask[iy,ix];collisions+=int(np.count_nonzero(prev&(np.linalg.norm(pos[iy,ix]-pp,axis=1)>.004*(v.max(0)-v.min(0)).max())))
  pos[iy,ix]=pp;norm[iy,ix]=nn;semantic[iy,ix]=gg;mask[iy,ix]=True
 # Padding is nearest-chart dilation, not black background. Derivatives
 # below use physical-space data only; at discontinuities they are masked.
 _,nearest=distance_transform_edt(~mask,return_indices=True)
 return pos,norm,semantic,mask,nearest,{'coverage_pixels':int(mask.sum()),'uv_overlaps_distinct_texels':collisions,'degenerate_uv_triangles':degenerate,'vertices':len(v),'triangles':len(idx),'bounds_min':v.min(0).tolist(),'bounds_max':v.max(0).tolist()}
def save_rgb(path,a):
 Image.fromarray(np.clip(np.round(a*255),0,255).astype(np.uint8),'RGB').save(path,optimize=True,compress_level=7)
def coat(aid,src,cand,output):
 d,b=glb(cand);p,n,s,mask,nearest,stats=raster(d,b);od,ob=glb(src)
 base=np.asarray(image(od,ob,1).resize((N,N),Image.Resampling.LANCZOS),np.float32)/255
 original_n=np.asarray(image(od,ob,0).resize((N,N),Image.Resampling.BICUBIC),np.float32)/255
 # Check original texture occupies same UV atlas rather than inverted charts.
 lum=base@np.array([.2126,.7152,.0722],np.float32)
 cov=float(np.count_nonzero(mask & (lum>.02)) / np.count_nonzero(mask));assert cov>.94,(aid,cov)
 stats['matching_original_albedo_fraction']=cov
 # Treat existing baked black eye/hoof, antler and ivory surfaces conservatively.
 xyz=p[mask];nor=normalize(n[mask]);sem=s[mask];basev=base[mask];L=lum[mask]
 x,y,z=xyz.T;absx=np.abs(x);nx,ny,nz=nor.T
 head,ear,paw,leg,body,tail,neck=sem.T
 limb=np.clip(paw+leg,0,1);face=np.clip(head+neck,0,1)
 bounds=np.array([stats['bounds_min'],stats['bounds_max']]);dims=bounds[1]-bounds[0]
 X=x/(dims[0]*.5);Y=y/dims[1];Z=z/dims[2]
 # Broad variation is deliberately subtle. Fine anisotropic signal follows
 # torso-to-tail flow; limb/head/ear field orientations use independent
 # axis elongation. Continuous world-space pattern joins at UV seams.
 seed=int(aid[-6:])+721
 body_field=noise(X*95,(Y+Z*.12)*111,Z*37,seed)
 body_fine=noise(X*163,(Y+Z*.16)*185,Z*71,seed+13)
 leg_field=noise(X*91,Y*28,Z*134,seed+3)
 face_field=noise(X*117,(Y-Z*.09)*125,Z*45,seed+6)
 ear_field=noise(X*132,Y*39,Z*107,seed+8)
 mix=np.clip(limb+ear+face,0,1)
 f=body_field*(1-mix)+leg_field*limb+face_field*face+ear_field*ear
 f/=np.maximum((1-mix)+limb+face+ear,1)
 fine=body_fine*(1-mix)+noise(X*117,Y*21,Z*140,seed+11)*limb+noise(X*144,(Y-Z*.13)*140,Z*27,seed+24)*face+noise(X*155,Y*29,Z*140,seed+30)*ear
 fine/=np.maximum((1-mix)+limb+face+ear,1)
 coarse=noise(X*5,Y*8,Z*7,seed+40)-.5
 strand=np.clip((f-.5)*1.5+(fine-.5)*.45,-1,1)
 hue=np.zeros((len(x),3),np.float32)
 if aid=='FAU-000029':
  # Adult wild boar: dark shoulder crest, warm charcoal flank with irregular
  # pale guard-bristle tips, grizzled cheeks; snout/tusks/hooves kept distinct.
  tummy=ss(.55,.35,y)*(1-limb)*.43
  dorsal=ss(.69,.91,y)*np.clip(body+neck,0,1)
  cheek=head*g(y,.53,.18)*g(z,.79,.20)
  muzzle=head*ss(.85,1.01,z)*ss(.55,.39,y)*np.clip(.5+.5*nz,0,1)
  tusk=ss(.38,.66,L)*head*ss(.38,.53,y)*ss(.52,.88,z)
  hoof=paw*ss(.07,.028,y)
  eye=ss(.15,.045,L)*head*g(y,.64,.16)
  wax=np.clip(muzzle+hoof+eye+tusk,0,1)
  fur=np.clip(1-.94*wax-.40*ear,0,1)
  # Relative to existing albedo, raise shaded coat detail without changing
  # nominal palette. Brown-black with steel-gray bristle tips.
  target=np.clip(basev*np.array([1.12,1.12,1.105]),0,1)
  target+=np.stack([.045*tummy+.05*cheek-.045*dorsal,.036*tummy+.047*cheek-.040*dorsal,.025*tummy+.040*cheek-.031*dorsal],1)
  target+=coarse[:,None]*np.array([.065,.061,.056])*fur[:,None]
  guard=ss(.47,.83,f)*fur
  deep=ss(.44,.10,f)*fur
  target+=guard[:,None]*np.array([.105,.098,.090])-deep[:,None]*np.array([.070,.066,.059])
  target+=((fine-.5)*.095*fur)[:,None]
  target=lerp(target,np.array([.19,.155,.125]),(muzzle*.66)[:,None])
  # Preserve original authored ivory and black eye color.
  target=lerp(target,basev,np.clip(tusk+hoof*.75+eye*.9,0,1)[:,None])
  ear_tint=ear*ss(.2,.75,nz)*.45
  target=lerp(target,basev*np.array([1.20,1.02,.97]),ear_tint[:,None])
  rough=.79+.11*deep-.27*muzzle-.38*eye-.12*tusk
  fur_strength=.14
 elif aid=='FAU-000030':
  # Mature red deer: warm chestnut flank, darker neck/midline, buff belly
  # and rump, dark nose and hoof, bony antlers preserved.
  antler=head*ss(1.64,1.76,y)
  hind=body*ss(-.48,-.755,z)*ss(.78,.92,y)*ss(1.25,1.12,y)
  throat=np.clip(neck+head,0,1)*ss(1.35,1.15,y)*ss(.45,.84,z)*.62
  tummy=body*ss(.97,.80,y)*(1-limb)*.63
  dorsal=body*ss(1.10,1.29,y)
  nose=head*ss(.98,1.12,z)*ss(1.53,1.36,y)
  hoof=paw*ss(.10,.042,y)
  eye=ss(.15,.04,L)*head*ss(1.76,1.56,y)
  wax=np.clip(antler+nose+hoof+eye,0,1)
  fur=np.clip(1-.97*wax-.38*ear,0,1)
  target=np.clip(basev*np.array([1.16,1.10,1.055]),0,1)
  target+=coarse[:,None]*np.array([.094,.077,.051])*fur[:,None]
  target+=strand[:,None]*np.array([.073,.062,.046])*fur[:,None]
  target=lerp(target,np.array([.57,.43,.30]),(throat*.92+tummy*.49)[:,None])
  target=lerp(target,np.array([.63,.50,.34]),(hind*.68)[:,None])
  target*=1-.12*dorsal[:,None]
  target=lerp(target,np.array([.14,.10,.078]),(nose*.82)[:,None])
  target=lerp(target,basev,np.clip(antler+hoof+eye*.9,0,1)[:,None])
  ear_tint=ear*ss(.08,.60,nz)*.32;target=lerp(target,basev*np.array([1.22,1.07,1.02]),ear_tint[:,None])
  rough=.76-.31*nose-.36*eye-.12*antler
  fur_strength=.095
 else:
  # Wild rabbit agouti: tawny/gray guard hair, dark tips and cream belly,
  # muzzle/lower jaw, pale eye rim only where existing eye remains dark.
  tummy=body*ss(.125,.067,y)
  jaw=np.clip(head+neck,0,1)*ss(.19,.14,y)*ss(.13,.23,z)
  nose=head*ss(.243,.266,z)*ss(.207,.168,y)
  eye=ss(.18,.04,L)*head*g(y,.21,.045)
  inner=ear*ss(.06,.74,nz)
  dorsal=body*ss(.176,.224,y)
  wax=np.clip(nose+eye,0,1);fur=np.clip(1-.93*wax-.53*inner,0,1)
  target=np.clip(basev*np.array([1.09,1.075,1.035]),0,1)
  target+=coarse[:,None]*np.array([.092,.086,.074])*fur[:,None]
  pale=ss(.52,.83,f)*fur;dark=ss(.44,.12,f)*fur
  target+=pale[:,None]*np.array([.125,.116,.098])-dark[:,None]*np.array([.084,.080,.074])
  target+=((fine-.5)*.07*fur)[:,None]
  target=lerp(target,np.array([.68,.63,.52]),(tummy*.68+jaw*.55)[:,None])
  target*=1-.10*dorsal[:,None]
  target=lerp(target,np.array([.22,.17,.14]),(nose*.63)[:,None])
  target=lerp(target,np.array([.45,.31,.245]),(inner*.32)[:,None])
  target=lerp(target,basev,eye[:,None]*.92)
  rough=.82-.32*nose-.40*eye-.06*inner
  fur_strength=.10
 # Existing source color is retained where texels are tiny; clamp physically
 # plausible sRGB reflectances rather than adding emission/metallic sheen.
 target=np.clip(target,.018,.82)
 rough=np.clip(rough,.31,.93)
 # Micro-normal derived from a height field aligned to 3D hair flow. On a
 # chart boundary derivative is zeroed rather than sampling unrelated UVs.
 height=np.zeros((N,N),np.float32);height[mask]=(f*.46+fine*.54)*fur
 height=height[tuple(nearest)]
 # The continuous baked normal is blended with small fur tangent gradients.
 dy,dx=np.gradient(height)
 # Reject chart-stitch discontinuities and nearest padding gradients.
 pospad=p[tuple(nearest)]
 step=max(dims)*.012
 safe_x=np.linalg.norm(np.roll(pospad,-1,axis=1)-np.roll(pospad,1,axis=1),axis=-1)<step
 safe_y=np.linalg.norm(np.roll(pospad,-1,axis=0)-np.roll(pospad,1,axis=0),axis=-1)<step
 N0=original_n[mask]*2-1;N0=normalize(N0)
 # UV v grows down in the image; tangent green convention follows glTF
 # normal map where positive green points toward local bitangent.
 N0[:,0]-=np.clip(dx[mask]*fur_strength*2.7*safe_x[mask],-.14,.14)
 N0[:,1]+=np.clip(dy[mask]*fur_strength*2.7*safe_y[mask],-.14,.14)
 N1=normalize(N0)*.5+.5
 rgb=np.zeros((N,N,3),np.float32);rgb[mask]=target;rgb=rgb[tuple(nearest)]
 nm=np.zeros_like(rgb);nm[mask]=N1;nm=nm[tuple(nearest)]
 mr=np.zeros_like(rgb);mr[mask,0]=1;mr[mask,1]=rough;mr=mr[tuple(nearest)]
 # Roughness stays spatially meaningful, but 512x512 is sufficient; blue
 # metallic channel is zero. Red unused (1) for a compact packed map.
 output.mkdir(parents=True,exist_ok=True);save_rgb(output/'close_albedo.png',rgb);save_rgb(output/'close_normal.png',nm)
 Image.fromarray(np.round(np.clip(mr,0,1)*255).astype(np.uint8),'RGB').resize((512,512),Image.Resampling.BILINEAR).save(output/'close_roughness.png',optimize=True,compress_level=7)
 stats.update({'albedo_dimensions':[N,N],'normal_dimensions':[N,N],'roughness_dimensions':[512,512],'roughness_range':[float(rough.min()),float(rough.max())],'albedo_srgb_mean_before':basev.mean(0).tolist(),'albedo_srgb_mean_after':target.mean(0).tolist(),'mean_abs_rgb_delta':float(np.mean(abs(target-basev))),'texture_sha256':{f.name:hashlib.sha256(f.read_bytes()).hexdigest() for f in output.glob('*.png')}})
 (output/'coat_metrics.json').write_text(json.dumps(stats,indent=2)+'\n');print(aid,stats,flush=True)
def main():
 p=argparse.ArgumentParser();p.add_argument('baseline',type=pathlib.Path);p.add_argument('--id',choices=IDS);a=p.parse_args()
 reg=json.loads((a.baseline/'world_generation/game/data/animal_animation_bindings.json').read_text())['animals']
 for aid in ([a.id] if a.id else IDS):coat(aid,a.baseline/reg[aid]['repository_path'],ROOT/'qa'/f'{aid}_candidate.glb',ROOT/'qa'/'coat'/aid)
if __name__=='__main__':main()
