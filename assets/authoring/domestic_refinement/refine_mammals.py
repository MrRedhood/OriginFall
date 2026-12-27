"""Refine actual OriginFall adult mammal mobile skins and local geometry.
Preserve original rig rest transforms, action data, weighted mesh topology, IDs.
Generate anatomical coat pigment in actual original UV islands; original full
editable masters untouched, mobile source separately saved R0/R1.
"""
import bpy, numpy as np, math, json, sys, hashlib
from pathlib import Path
from mathutils import Vector,Quaternion
ROOT=Path(__file__).resolve().parent;BASE=ROOT.parent/'priority_animals';OUT=ROOT/'mammal_work';OUT.mkdir(exist_ok=True)
CAT={
'dog':('PAN-000049','DomesticDog',.52), 'cat':('PAN-000050','DomesticCat',.27),
'sheep':('PAN-000051','Sheep',.52),'domesticgoat':('PAN-000052','DomesticGoat',.48),
'pig':('PAN-000053','Pig',.55),'horse':('PAN-000023','Horse',1.05),
'donkey':('PAN-000024','Donkey',.74),'mule':('PAN-000025','Mule',.92),
'cattle':('PAN-000026','Cattle',1.),'waterbuffalo':('PAN-000027','WaterBuffalo',1.)}
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def smooth(a,b,t):q=np.clip((t-a)/(b-a),0,1);return q*q*(3-2*q)
def mix(a,b,t):return np.asarray(a)*(1-t[:,None])+np.asarray(b)*t[:,None]
def coords(o):
 p=np.empty(len(o.data.vertices)*3,np.float32);o.data.vertices.foreach_get('co',p);return p.reshape(-1,3)
def gauss(x,loc,spread):return np.exp(-((x-loc)/spread)**2)

def uv_raster(o,w,h):
 """Rasterize exact authored per-corner UVs, barycentrically reconstruct object-space
 surface position; retain per-texel mask and normal rather than guessing UV layout."""
 mesh=o.data;mesh.calc_loop_triangles();uv=mesh.uv_layers.active.data;P=coords(o);out=np.zeros((h,w,3),np.float32);norm=np.zeros_like(out);valid=np.zeros((h,w),bool)
 N=np.array([tuple(v.normal) for v in mesh.vertices],np.float32)
 for tri in mesh.loop_triangles:
  vi=np.array(tri.vertices);u=np.array([tuple(uv[l].uv) for l in tri.loops])*[w,h]-.5
  x0=max(0,int(np.floor(u[:,0].min())));x1=min(w-1,int(np.ceil(u[:,0].max())));y0=max(0,int(np.floor(u[:,1].min())));y1=min(h-1,int(np.ceil(u[:,1].max())))
  if x1<x0 or y1<y0:continue
  x,y=np.meshgrid(np.arange(x0,x1+1),np.arange(y0,y1+1));a,b,c=u;v0=b-a;v1=c-a;det=v0[0]*v1[1]-v0[1]*v1[0]
  if abs(det)<1.e-8:continue
  b1=((x-a[0])*v1[1]-(y-a[1])*v1[0])/det;b2=(v0[0]*(y-a[1])-v0[1]*(x-a[0]))/det;b0=1-b1-b2;mask=(b0>=-.0001)&(b1>=-.0001)&(b2>=-.0001)
  if not mask.any():continue
  bary=np.stack([b0[mask],b1[mask],b2[mask]],axis=1);xx=x[mask];yy=y[mask];out[yy,xx]=bary@P[vi];norm[yy,xx]=bary@N[vi];valid[yy,xx]=True
 return out,norm,valid

def hair(P,kind):
 x,y,z=P.T;theta=np.arctan2(x,z-1.)
 if kind=='sheep':return .057*np.sin(x*145+y*207+z*103)*np.sin(y*161-x*101+z*173)+.035*np.sin(y*113+z*179)+.018*np.cos(x*293+z*191)
 if kind in ['pig','waterbuffalo']:return .022*np.sin(x*231+y*193+z*311)+.011*np.cos(x*273-z*217+y*171)
 return .076*np.sin(theta*173+y*27+1.8*np.sin(y*9+z*4))+.031*np.sin(theta*263+y*37)+.023*np.sin(x*297+z*163+y*49)+.018*np.cos(x*29+z*37-y*63)

def coat(kind,P,N,old,scale):
 P=P/scale;x,y,z=P.T;ax=abs(x);lum=old[:,:3].mean(1);n=len(x);oldrgb=old[:,:3]
 # Anatomical paint masks preserve actual preexisting sclera/iris, nostrils,
 # lips and hooves. No texture replacement with generic UV-space noise.
 headmask=smooth(-.87,-1.16,y)*smooth(.56,.88,z)
 darkfeature=(1-smooth(.018,.13,lum))*headmask
 hooves=(1-smooth(.085,.175,z))
 region=np.maximum(darkfeature,hooves*.96)
 # Preserve original source iris/eyelid pixels in exact named anatomical regions.
 eyes={'dog':(.124,-1.273,1.287),'cat':(.146,-1.215,1.137),'sheep':(.139,-1.274,1.638),'domesticgoat':(.139,-1.274,1.638),'pig':(.230,-1.19,1.12),'horse':(.137,-1.155,1.945),'donkey':(.137,-1.155,1.945),'mule':(.137,-1.155,1.945),'cattle':(.226,-1.30,1.457),'waterbuffalo':(.226,-1.30,1.457)}
 ex,ey,ez=eyes[kind];eye_region=gauss(ax,ex,.060)*gauss(y,ey,.052)*gauss(z,ez,.043);eye_weight=smooth(.12,.55,eye_region)*(1-smooth(.145,.34,lum));region=np.maximum(region,eye_weight)
 c=oldrgb.copy();blend=np.full(n,.85)
 if kind=='dog':
  base=(.42,.195,.062);cream=(.76,.61,.40);dark=(.043,.028,.018);c=np.tile(base,(n,1))
  saddle=smooth(.98,1.22,z)*smooth(.29,.04,ax)*smooth(-1.0,-.55,y)*smooth(.88,.46,y)
  throat=gauss(y,-1.02,.30)*gauss(z,.92,.27)*smooth(.23,.04,ax)
  belly=smooth(.86,.53,z)*smooth(.27,.07,ax)*smooth(-.9,-.62,y)*smooth(.85,.57,y)
  legs=smooth(.55,.19,z)*smooth(.08,.16,ax)
  muzzle=gauss(y,-1.50,.20)*gauss(z,1.09,.12);face=gauss(y,-1.31,.18)*gauss(z,1.2,.13)*gauss(ax,.12,.09)
  c=mix(c,cream,np.maximum.reduce([throat*.9,belly*.85,legs*.70,muzzle*.75,face*.5]));c=mix(c,dark,saddle*.69)
  ear=gauss(y,-1.06,.15)*smooth(.115,.23,ax)*smooth(1.09,1.34,z);nose=gauss(y,-1.58,.16)*gauss(z,1.23,.12);tail=smooth(1.1,1.44,y)
  c=mix(c,dark,np.maximum.reduce([ear*.72,nose*.66,tail*.60]));blend[:]=.83
 elif kind=='cat':
  base=(.40,.29,.17);cream=(.70,.59,.42);stripe=(.074,.051,.031);c=np.tile(base,(n,1));theta=np.arctan2(x,z-.91)
  # Uneven mackerel tabby flank stripes with dorsal anchoring, branching and fading
  # at cream belly. Less repetitive and less high contrast than the prior tiger-like bands.
  wave=np.sin(26*y+4.1*theta+1.05*np.sin(8*y+3*theta)+.35*np.sin(18*y));band=(1-smooth(.06,.40,abs(wave)))*smooth(.32,.73,z)*smooth(-1.0,-.72,y)*smooth(1.05,.74,y)
  dorsal=smooth(.95,1.18,z)*smooth(.22,.07,ax)*smooth(-1.02,-.73,y)*smooth(1.05,.62,y)
  limb=(1-smooth(.06,.42,abs(np.sin(25*z+5*y+.7*np.sin(17*y)))))*smooth(.1,.17,ax)*smooth(.80,.30,z)
  tail=(1-smooth(.07,.38,abs(np.sin(28*y+.9*np.sin(7*y)))))*smooth(.91,1.12,y)
  face=(1-smooth(.09,.38,abs(np.sin(29*y+15*ax+6*z))))*smooth(-.90,-1.12,y)*smooth(.84,1.15,z)
  c=mix(c,stripe,np.maximum.reduce([band*.78,dorsal*.7,limb*.62,tail*.8,face*.64]));light=smooth(.89,.46,z)*smooth(.28,.05,ax)*smooth(-.83,-.62,y)*smooth(.81,.57,y);throat=gauss(y,-1.04,.27)*gauss(z,.74,.25)*smooth(.23,.05,ax);muzzle=gauss(y,-1.42,.15)*gauss(z,.96,.12)
  c=mix(c,cream,np.maximum.reduce([light*.9,throat*.84,muzzle*.90]));blend[:]=.91
 elif kind=='sheep':
  c=np.tile((.68,.59,.455),(n,1));fold=.5+.5*np.sin(16*y+10*z)*np.cos(23*x-12*y);c=mix(c,(.46,.37,.27),fold*.14)
  face=smooth(-.97,-1.36,y)*smooth(.62,.96,z);lower=smooth(.74,.24,z)*smooth(.09,.24,ax);ear=gauss(y,-1.13,.20)*smooth(.12,.25,ax)*smooth(1.03,1.33,z)
  # Warm gray face/legs of a natural fleece breed, not white void nor cartoon.
  c=mix(c,(.23,.19,.15),np.maximum.reduce([face*.82,lower*.72,ear*.82]));blend[:]=.72
 elif kind=='domesticgoat':
  c=np.tile((.53,.30,.13),(n,1));belly=smooth(1.2,.71,z)*smooth(.28,.08,ax);c=mix(c,(.69,.57,.40),belly*.78)
  mantle=smooth(1.23,1.66,z)*smooth(.30,.03,ax)*smooth(-.99,-.55,y);c=mix(c,(.18,.10,.045),mantle*.69)
  facial=gauss(y,-1.36,.14)*gauss(ax,.11,.045)*smooth(1.10,1.42,z);c=mix(c,(.72,.62,.48),facial*.70)
  socks=smooth(.76,.22,z);c=mix(c,(.22,.145,.088),socks*.70)
  horn=smooth(1.74,1.93,z)*smooth(-.65,-.9,y);region=np.maximum(region,horn*.95);blend[:]=.75
 elif kind=='pig':
  c=np.tile((.58,.315,.255),(n,1));mott=.5+.5*np.sin(5.9*x+7*y+4*z+1.8*np.sin(y*4))*np.cos(y*5.4-z*4.2);c=mix(c,(.44,.19,.145),mott*.16);c=mix(c,(.68,.41,.34),smooth(1.08,.62,z)*.48)
  c=mix(c,(.33,.115,.09),smooth(-1.37,-1.69,y)*.48);c=mix(c,(.11,.09,.075),smooth(.18,.055,z)*.82)
  # Specifically repaint dorsal scar/old wild-boar ridge texture after geometry correction.
  dorsal=smooth(.10,.018,ax)*smooth(-.94,-.65,y)*smooth(.57,.22,y)*smooth(1.30,1.48,z);blend=np.maximum(blend,dorsal)
  # Keep true nostrils/lips only, not erroneous dark dorsal pixels.
  region=np.maximum.reduce([darkfeature,hooves*.94,eye_weight])
 elif kind=='horse':
  c=np.tile((.35,.105,.027),(n,1));dap=.5+.5*np.sin(x*18+y*15)*np.cos(z*16-y*13);c=mix(c,(.50,.186,.049),dap*.19)
  c=mix(c,(.16,.045,.016),smooth(1.05,.18,z)*.56)
  maneY=np.interp(z,[1.43,1.60,1.80,1.97,2.15],[-.40,-.55,-.69,-.81,-.94]);mane=smooth(.15,.05,abs(y-maneY))*smooth(.20,.035,abs(x-.07))*smooth(1.39,1.53,z)
  c=mix(c,(.038,.028,.022),mane);tail=smooth(.92,1.07,y)*smooth(.99,.60,z);c=mix(c,(.043,.028,.021),tail*.95)
  muzzle=smooth(-1.35,-1.60,y)*smooth(1.48,1.59,z);c=mix(c,(.105,.077,.060),muzzle*.80)
  # Small realistic tapering white blaze on front of forehead only; not an arbitrary paint stripe.
  blaze=smooth(.080,.024,ax)*gauss(y,-1.31,.25)*smooth(1.59,1.73,z)*smooth(2.17,1.95,z)*(1-smooth(-.14,.18,N[:,1]));c=mix(c,(.74,.68,.56),blaze*.95)
  sock=smooth(.37,.18,z)*(x>0)*(y>.25);c=mix(c,(.68,.62,.53),sock*.86);blend[:]=.74
 elif kind=='donkey':
  c=np.tile((.34,.32,.275),(n,1));c=mix(c,(.48,.445,.385),smooth(1.24,.82,z)*.48)
  dorsal=smooth(.14,.035,ax)*smooth(1.19,1.57,z)*smooth(-.72,-.31,y)*smooth(.95,.57,y)
  cross=gauss(y,-.47,.105)*smooth(.86,1.17,z)*smooth(1.65,1.46,z);c=mix(c,(.086,.073,.057),np.maximum(dorsal,cross)*.81)
  muzzle=smooth(-1.28,-1.58,y)*gauss(z,1.55,.23);eye=gauss(y,-1.19,.17)*gauss(z,1.80,.18)*gauss(ax,.15,.08);belly=smooth(1.18,.64,z)*smooth(.22,.045,ax)
  c=mix(c,(.72,.67,.56),np.maximum.reduce([muzzle*.88,eye*.60,belly*.64]));c=mix(c,(.12,.105,.085),smooth(.48,.19,z)*.67);blend[:]=.73
 elif kind=='mule':
  c=np.tile((.34,.19,.095),(n,1));c=mix(c,(.48,.32,.185),smooth(1.24,.86,z)*.40)
  mantle=smooth(.19,.04,ax)*smooth(1.21,1.57,z);c=mix(c,(.105,.068,.04),mantle*.75);c=mix(c,(.13,.079,.044),smooth(.78,.19,z)*.67)
  muzzle=smooth(-1.28,-1.57,y)*gauss(z,1.54,.24);eye=gauss(y,-1.21,.15)*gauss(z,1.78,.17)*gauss(ax,.15,.07);c=mix(c,(.65,.51,.32),np.maximum(muzzle*.86,eye*.53));blend[:]=.76
 elif kind=='cattle':
  c=np.tile((.46,.22,.095),(n,1));# Breed-like red-dun coat, cream underside and muzzle ring
  belly=smooth(1.3,.8,z)*smooth(.40,.11,ax);c=mix(c,(.74,.61,.40),belly*.64);c=mix(c,(.31,.13,.057),smooth(1.25,1.66,z)*smooth(.41,.10,ax)*.51)
  muzzle=gauss(y,-1.69,.21)*gauss(z,1.43,.30);c=mix(c,(.59,.49,.36),muzzle*.72);c=mix(c,(.18,.105,.057),smooth(.65,.16,z)*.51)
  horn=smooth(.19,.34,ax)*smooth(1.55,1.69,z)*smooth(-.42,-.84,y);region=np.maximum(region,horn*.98);blend[:]=.72
 elif kind=='waterbuffalo':
  c=np.tile((.108,.122,.121),(n,1));mott=.5+.5*np.sin(6*x+y*7+z*4)*np.cos(y*13-z*5);c=mix(c,(.14,.155,.15),mott*.23)
  c=mix(c,(.16,.157,.14),smooth(1.25,.76,z)*smooth(.40,.08,ax)*.46);muzzle=gauss(y,-1.72,.23)*gauss(z,1.45,.26);c=mix(c,(.12,.13,.125),muzzle*.58)
  horn=smooth(.22,.46,ax)*smooth(1.35,1.57,z);c=mix(c,(.14,.125,.103),horn*.76);blend[:]=.77
 c=np.clip(c*(1+hair(P,kind)[:,None]),.005,.96);blend*=1-region
 # Retain actual old-only micro-feature detail as well as source texture color
 # in small regions; avoid washing out eyes/nose or hoof borders.
 return np.clip(mix(oldrgb,c,blend),0,1)

def dilate(values,known,steps=5):
 # Exact nearest-neighbor local bleed around UV island borders (non-wrapping).
 out=values.copy();valid=known.copy()
 for _ in range(steps):
  old=valid.copy();new=out.copy()
  for dy,dx in [(-1,0),(1,0),(0,-1),(0,1),(-1,-1),(-1,1),(1,-1),(1,1)]:
   a=slice(max(0,dy),min(valid.shape[0],valid.shape[0]+dy));b=slice(max(0,dx),min(valid.shape[1],valid.shape[1]+dx));c=slice(max(0,-dy),min(valid.shape[0],valid.shape[0]-dy));d=slice(max(0,-dx),min(valid.shape[1],valid.shape[1]-dx));m=~valid[a,b]&old[c,d]
   new[a,b][m]=out[c,d][m];valid[a,b][m]=True
  out=new
 return out

def image_arr(im):
 w,h=im.size;p=np.empty(w*h*4,np.float32);im.pixels.foreach_get(p);return p.reshape(h,w,4)
def new_image(orig,name,arr):
 w,h=orig.size;im=bpy.data.images.new(name,width=w,height=h,alpha=False);im.colorspace_settings.name=orig.colorspace_settings.name;im.pixels.foreach_set(arr.astype(np.float32).reshape(-1));im.pack();return im

def pigment(o,kind,S):
 m=o.data.materials[0];nt=m.node_tree;p=nt.nodes.get('Principled BSDF');tex=next(n for n in nt.nodes if n.type=='TEX_IMAGE' and n.image and n.image.colorspace_settings.name!='Non-Color');normal=next(n for n in nt.nodes if n.type=='TEX_IMAGE' and n.image and n.image.colorspace_settings.name=='Non-Color');old=tex.image;w,h=old.size;orig=image_arr(old);P,N,mask=uv_raster(o,w,h);out=orig.copy();out[mask,:3]=coat(kind,P[mask],N[mask],orig[mask],S);out=dilate(out,mask,5);out[:,:,3]=1.
 tex.image=new_image(old,'Refined_'+old.name,out)
 if kind=='pig':
  # Remove old tangent normal defect in the surgically smoothed back zone.
  norm=image_arr(normal.image);x,y,z=(P[mask]/S).T;q=smooth(.19,.025,abs(x))*smooth(-1.04,-.72,y)*smooth(.74,.25,y)*smooth(1.24,1.46,z);patch=norm[mask];patch[:,:3]=mix(patch[:,:3],(.5,.5,1.),q*.96);norm[mask]=patch;norm=dilate(norm,mask,5);normal.image=new_image(normal.image,'Refined_'+normal.image.name,norm)
 p.inputs['Roughness'].default_value={'pig':.65,'waterbuffalo':.68,'horse':.73,'donkey':.80,'mule':.78,'sheep':.87,'domesticgoat':.77,'cattle':.74,'dog':.78,'cat':.74}[kind]
 changed=np.abs(out[:,:,:3]-orig[:,:,:3]);return {'uv_texels':int(mask.sum()),'texture_size':[w,h],'mean_color_delta':float(changed[mask].mean()),'max_color_delta':float(changed[mask].max())}

def pig_envelope(master,S):
 P=coords(master)/S;xs,ys,zs=P.T;Y=np.linspace(-.99,.72,166);Z=[]
 for y in Y:
  mask=(abs(ys-y)<.027)&(abs(xs)>.063)&(abs(xs)<.19)&(zs>1.17)
  X=xs[mask];z=zs[mask]
  if len(X)<9:Z.append(np.nan);continue
  # Upper envelope robustly fit symmetric local dorsal cross section.
  top=z>np.quantile(z,.48);X=X[top];z=z[top]
  co=np.polyfit(X*X,z,1);Z.append(float(co[1]))
 Z=np.array(Z);ok=np.isfinite(Z);Z=np.interp(Y,Y[ok],Z[ok]);# light smoothing
 Z=np.convolve(np.pad(Z,(3,3),mode='edge'),np.array([1,2,3,4,3,2,1])/16,mode='valid')
 return Y,Z

def geometry(o,kind,S,env):
 P=coords(o);before=P.copy();v=P/S;x,y,z=v.T;ax=abs(x)
 if kind=='pig':
  yy,zz=env;target=np.interp(y,yy,zz)-1.21*x*x
  weight=smooth(.19,.042,ax)*smooth(-1.04,-.72,y)*smooth(.74,.30,y)*smooth(1.29,1.48,z)
  # Only upper dorsal surface, not internal/exterior flank or weight-bearing limbs.
  delta=np.clip(target-z,-.12,.12);P[:,2]+=S*delta*weight
 if kind=='dog':
  # Subtle broadened domestic dog cheek and shortened snout, all weighted by
  # same existing head bone. Do not alter ears, rest skeleton, feet or tail.
  m=smooth(-1.15,-1.43,y)*smooth(.87,1.01,z)*smooth(1.48,1.28,z);P[:,1]+=S*.085*np.clip(-1.15-y,0,.60)*m;P[:,0]*=1+.085*m
 if kind=='cat':
  m=smooth(-1.10,-1.35,y)*smooth(.78,.92,z)*smooth(1.31,1.19,z);P[:,1]+=S*.075*np.clip(-1.1-y,0,.50)*m;P[:,0]*=1+.047*m
 if kind=='sheep':
  # Gentle deeper brisket ahead of barrel without limb/bone shift.
  m=gauss(y,-.48,.26)*gauss(z,1.19,.24)*smooth(.37,.09,ax);P[:,2]-=.012*S*m
 o.data.vertices.foreach_set('co',P.reshape(-1));o.data.update();return {'vertices_changed':int((np.linalg.norm(P-before,axis=1)>1.e-7).sum()),'maximum_displacement_m':float(np.linalg.norm(P-before,axis=1).max())}

def tracks(rig):return list(rig.animation_data.nla_tracks)
def rest(rig):
 for tr in tracks(rig):tr.mute=True
 rig.animation_data.action=None
 for b in rig.pose.bones:b.rotation_quaternion=Quaternion();b.rotation_euler=(0,0,0);b.location=(0,0,0);b.scale=(1,1,1)
 bpy.context.scene.frame_set(1);bpy.context.view_layer.update()
def render(o,rig,path,pose=None):
 rest(rig);sc=bpy.context.scene
 if pose:
  tr=next(t for t in tracks(rig) if t.name==pose);tr.mute=False;sc.frame_set(int(tr.strips[0].frame_end*.31));bpy.context.view_layer.update()
 for ob in sc.objects:
  if ob.type=='MESH':ob.hide_set(ob!=o);ob.hide_render=ob!=o
 ev=o.evaluated_get(bpy.context.evaluated_depsgraph_get());me=ev.to_mesh();p=[ev.matrix_world@v.co for v in me.vertices];ev.to_mesh_clear();lo=Vector(tuple(min(q[i] for q in p) for i in range(3)));hi=Vector(tuple(max(q[i] for q in p) for i in range(3)));c=(lo+hi)/2;span=max(hi-lo)
 # Identical deterministic lighting and camera for before/after both tiers.
 cam=bpy.data.objects.get('DOMESTIC_QA_CAMERA')
 if not cam:d=bpy.data.cameras.new('DOMESTIC_QA_CAMERA');cam=bpy.data.objects.new('DOMESTIC_QA_CAMERA',d);bpy.context.collection.objects.link(cam);d.type='ORTHO'
 cam.location=c+Vector((3.05,-2.65,1.45))*span;cam.rotation_euler=(c-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.ortho_scale=span*1.16;sc.camera=cam
 for name,offset,power in [('DOMESTIC_QA_KEY',(2.6,-3.0,3.5),180),('DOMESTIC_QA_FILL',(-2,1.8,2.4),120)]:
  l=bpy.data.objects.get(name)
  if not l:d=bpy.data.lights.new(name,'AREA');l=bpy.data.objects.new(name,d);bpy.context.collection.objects.link(l)
  l.location=c+Vector(offset)*span;l.rotation_euler=(c-l.location).to_track_quat('-Z','Y').to_euler();l.data.energy=power*span*span;l.data.size=span*2
 sc.world.use_nodes=True;sc.world.node_tree.nodes.get('Background').inputs[0].default_value=(.65,.71,.79,1);sc.world.node_tree.nodes.get('Background').inputs[1].default_value=.58;sc.view_settings.view_transform='AgX';sc.render.engine='CYCLES';sc.cycles.samples=16;sc.cycles.use_denoising=False;sc.render.resolution_x=560;sc.render.resolution_y=560;sc.render.resolution_percentage=100;sc.render.film_transparent=True;sc.render.image_settings.file_format='PNG';sc.render.filepath=str(path);bpy.ops.render.render(write_still=True);rest(rig)

def build(kind):
 aid,title,S=CAT[kind];src=BASE/kind/'rigged'/(title+'_rigged.blend');old_glb=src.parent/(title+'_mobile.glb');d=OUT/kind;d.mkdir(exist_ok=True);bpy.ops.wm.open_mainfile(filepath=str(src));rig=next(o for o in bpy.data.objects if o.type=='ARMATURE');objs={lod:bpy.data.objects[aid+'_'+lod] for lod in ['R0','R1','HQ','MASTER']};rest(rig)
 # Reopen original rest plane and bone/keyframe inventory first. Preserve exact actions.
 original_actions=[tr.name for tr in tracks(rig)];orig_bones=[b.name for b in rig.data.bones];assert len(original_actions)==15
 env=pig_envelope(objs['MASTER'],S) if kind=='pig' else None
 for lod in ['R0','R1']:render(objs[lod],rig,d/(lod+'_before.png'))
 info={}
 for lod in ['R0','R1']:
  o=objs[lod];# Validate only copied original mesh, preserve vertex group weights.
  before=(len(o.data.vertices),len(o.data.edges),len(o.data.polygons));repaired=o.data.validate(verbose=False,clean_customdata=False);after=(len(o.data.vertices),len(o.data.edges),len(o.data.polygons));assert before[0]==after[0] and not o.data.validate(verbose=False,clean_customdata=False)
  info[lod]={'preexisting_invalid_polygon_cleanup':{'required':repaired,'before_counts':before,'after_counts':after},'pigment':pigment(o,kind,S),'geometry':geometry(o,kind,S,env),'triangles':len(o.data.polygons)};render(o,rig,d/(lod+'_after.png'))
 render(objs['R0'],rig,d/'walk_after.png',pose='walk')
 # Android editable version contains only authored R0/R1 mobile tiers and complete rig/actions/textures.
 for o in list(bpy.context.scene.objects):
  if o not in (rig,objs['R0'],objs['R1']):bpy.data.objects.remove(o,do_unlink=True)
 # Purge only unused original HQ/MASTER materials/image payload from copied source.
 for _ in range(4):
  for seq in [bpy.data.meshes,bpy.data.materials,bpy.data.images]:
   for item in list(seq):
    if item.users==0:seq.remove(item)
 for lod in ['R0','R1']:objs[lod].hide_set(lod!='R0');objs[lod].hide_render=False
 rig['refinement']='Anatomically mapped original UV coat, local geometry repair if warranted, original rest rig and 15 clips retained';rig['source_scope']='Android editable R0/R1; original full master untouched'
 rest(rig);bpy.context.preferences.filepaths.save_version=0;blend=d/(title+'_REFINED_MOBILE_EDITABLE.blend');bpy.ops.wm.save_as_mainfile(filepath=str(blend),compress=True)
 for o in [rig,objs['R0'],objs['R1']]:o.hide_set(False);o.select_set(True)
 for tr in tracks(rig):tr.mute=False
 glb=d/(title+'_Refined_mobile.glb');bpy.ops.export_scene.gltf(filepath=str(glb),use_selection=True,export_format='GLB',export_animations=True,export_animation_mode='NLA_TRACKS',export_extras=True)
 report={'id':aid,'kind':kind,'name':title,'original_source_sha256':sha(src),'original_runtime_sha256':sha(old_glb),'original_runtime_path':str(old_glb),'source':str(blend),'source_sha256':sha(blend),'runtime':str(glb),'runtime_sha256':sha(glb),'lods':info,'bones':orig_bones,'clips':original_actions,'scope':'Localized anatomy corrections and original anatomical UV pigment. Original mobile rest rig/weight topology and 15 actions preserved. No physical device benchmark.'}
 (d/'authoring.json').write_text(json.dumps(report,indent=2));print('REFINED_MAMMAL_COMPLETE',aid,kind,info,flush=True)
if __name__=='__main__':
 args=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
 for kind in args or CAT:build(kind)
