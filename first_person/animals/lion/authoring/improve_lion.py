"""First-person African lion: original verified rig, anatomically corrected eyes/nose,
directional groom and natural tawny coat. Existing city-builder art untouched."""
import bpy,bmesh,math,json,hashlib,sys
from pathlib import Path
from mathutils import Vector
from mathutils.bvhtree import BVHTree
import numpy as np
ROOT=Path(__file__).resolve().parent;OUT=ROOT/'candidates';OUT.mkdir(exist_ok=True)
ID="FAU-000003";source=Path(bpy.data.filepath)
assert hashlib.sha256(source.read_bytes()).hexdigest()=="6d844f301797af876b1289fa19bbcec0a1502744b7ff71e8bd92d628a9150361"
o=bpy.data.objects[ID+"_MASTER"];rig=bpy.data.objects[ID+"_RIG"];hq=bpy.data.objects[ID+"_HQ"]
assert len(rig.data.bones)==23 and len(bpy.data.actions)==15
# Existing refined HQ skin field is independently pose-tested.
hq.data.calc_loop_triangles();low_coords=[v.co.copy() for v in hq.data.vertices];low_tri=[tuple(t.vertices) for t in hq.data.loop_triangles]
low_bvh=BVHTree.FromPolygons(low_coords,low_tri,all_triangles=True)
names={g.name:g.index for g in o.vertex_groups};G=len(names)
low_w=np.zeros((len(low_coords),G),np.float32)
for v in hq.data.vertices:
 for g in v.groups:
  n=hq.vertex_groups[g.group].name
  if n in names:low_w[v.index,names[n]]=g.weight
assert np.all(low_w.sum(1)>0);low_w/=low_w.sum(1,keepdims=True)
for obj in list(bpy.context.scene.objects):
 if obj not in (o,rig):bpy.data.objects.remove(obj,do_unlink=True)
rig.data.pose_position="REST";o.hide_set(False);o.hide_render=False;bpy.context.view_layer.update()
m=o.data;N=len(m.vertices);P=np.empty(N*3,np.float32);m.vertices.foreach_get('co',P);P=P.reshape(-1,3);orig=P.copy()
edges=np.empty(len(m.edges)*2,np.int32);m.edges.foreach_get('vertices',edges);edges=edges.reshape(-1,2);ea,eb=edges.T
parent=np.arange(N,dtype=np.int32)
def root(i):
 while parent[i]!=i:parent[i]=parent[parent[i]];i=parent[i]
 return i
for a,b in edges:
 a=root(a);b=root(b)
 if a!=b:parent[b]=a
for i in range(N):parent[i]=root(i)
groups={}
for k in np.unique(parent):groups[int(k)]=np.flatnonzero(parent==k)
body=max(groups.values(),key=len);mane=next(v for v in groups.values() if len(v)==65760)
assert len(body)==152128
pupils=[v for v in groups.values() if len(v)==222 and abs(orig[v,1].mean()+1.222)<.02]
irises=[v for v in groups.values() if len(v)==362 and abs(orig[v,1].mean()+1.22)<.02]
eyes=[v for v in groups.values() if len(v)==610 and abs(orig[v,1].mean()+1.217)<.02]
earouter=[v for v in groups.values() if len(v)==738 and orig[v,2].mean()>1.2]
earinner=[v for v in groups.values() if len(v)==362 and orig[v,2].mean()>1.2]
oldnose=next(v for v in groups.values() if len(v)==10 and abs(orig[v,0].mean())<.02 and orig[v,1].mean()< -1.35 and 1.0<orig[v,2].mean()<1.07)
tailtip=next(v for v in groups.values() if len(v)==572 and orig[v,1].mean()>1.7)
assert len(pupils)==len(irises)==len(eyes)==len(earouter)==len(earinner)==2
degree=np.maximum(np.bincount(ea,minlength=N)+np.bincount(eb,minlength=N),1)
def smooth(a,b,v):
 t=np.clip((v-a)/(b-a),0,1);return t*t*(3-2*t)
def gauss(v,c,w):return np.exp(-((v-c)/w)**2)
x,y,z=orig.T;ax=np.abs(x)
# Reduce the broad sculpted mane's uniform ridges. Smooth only the disconnected
# mane component; its body and face remain original geometry.
mane_mask=np.zeros(N,bool);mane_mask[mane]=True
for iteration in range(35):
 av=np.stack([(np.bincount(ea,weights=P[eb,k],minlength=N)+np.bincount(eb,weights=P[ea,k],minlength=N))/degree for k in range(3)],axis=1)
 P[mane]=.37*P[mane]+.63*av[mane]
# Directional hanging locks alter the silhouette subtly without inflating into a sphere.
mx,my,mz=P[mane].T
phase=np.sin(mx*28+my*21+mz*16)+.48*np.sin(mx*47-my*18+mz*39)
P[mane,0]+=np.sign(mx)*.010*phase*smooth(.10,.26,np.abs(mx))
P[mane,1]+=.021*phase*smooth(-.95,-.45,my)
P[mane,2]-=.029*smooth(.94,.54,mz)*(1+.20*np.sin(mx*28+my*26))
# Soften squared cheek bulges and brow protrusions while preserving facial attachment.
body_mask=np.zeros(N,bool);body_mask[body]=True
cheek=gauss(ax,.21,.08)*gauss(y,-1.18,.15)*gauss(z,1.08,.09)*body_mask
P[:,0]-=np.sign(x)*.018*cheek
brow=gauss(ax,.15,.045)*gauss(y,-1.20,.07)*gauss(z,1.19,.040)*body_mask
P[:,1]+=.026*brow;P[:,2]-=.014*brow
shoulder=gauss(y,-.38,.17)*gauss(z,.89,.20)*smooth(.10,.28,ax)*body_mask
P[:,0]-=np.sign(x)*.012*shoulder
haunch=gauss(y,.58,.22)*gauss(z,.86,.21)*smooth(.12,.26,ax)*body_mask
P[:,0]-=np.sign(x)*.011*haunch
# Large felids have round pupils, unlike the original slit-pupil component.
for ix in pupils:
 c=orig[ix].mean(0);p=orig[ix]-c
 rx=(p[:,0].max()-p[:,0].min())/2;rz=(p[:,2].max()-p[:,2].min())/2;rr=(rx+rz)*.54
 P[ix,0]=c[0]+p[:,0]*rr/rx*1.10;P[ix,2]=c[2]+p[:,2]*rr/rz*1.10
for ix in irises:
 c=orig[ix].mean(0);P[ix,0]=c[0]+(orig[ix,0]-c[0])*1.18;P[ix,2]=c[2]+(orig[ix,2]-c[2])*1.18
# Ears: rounded rather than detached circular "buttons". Slightly recess inner surface
# and flatten the outer hemisphere along its forward axis.
for ix in earouter:
 c=orig[ix].mean(0);P[ix,1]=c[1]+(P[ix,1]-c[1])*.77
for ix in earinner:
 P[ix,1]+=.007
m.vertices.foreach_set("co",P.reshape(-1));m.update()
# Existing atlas*RegionalCoat shader would multiply again on GLB export.
# Evaluate its actual per-vertex UV colour once; the new material references only this field.
attr=m.color_attributes["RegionalCoat"];raw=np.empty(N*4,np.float32);attr.data.foreach_get("color",raw);raw=raw.reshape(-1,4)
atlas=bpy.data.images["lion_coat_atlas"];aw,ah=atlas.size;pix=np.empty(aw*ah*4,np.float32);atlas.pixels.foreach_get(pix);pix=pix.reshape(ah,aw,4)
uv=np.empty(len(m.loops)*2,np.float32);m.uv_layers.active.data.foreach_get("uv",uv);uv=uv.reshape(-1,2)%1
vid=np.empty(len(m.loops),np.int32);m.loops.foreach_get("vertex_index",vid)
xx=np.clip((uv[:,0]*(aw-1)).astype(int),0,aw-1);yy=np.clip((uv[:,1]*(ah-1)).astype(int),0,ah-1)
cnt=np.maximum(np.bincount(vid,minlength=N),1);rgb=np.stack([np.bincount(vid,weights=pix[yy,xx,k],minlength=N)/cnt for k in range(3)],axis=1)
factor=float(o.active_material.node_tree.nodes.get("Mix (Legacy)").inputs[0].default_value)
linear=np.where(rgb<=.04045,rgb/12.92,((rgb+.055)/1.055)**2.4)
C=linear*((1-factor)+factor*raw[:,:3])
# Preserve source tawny body, darker full mane and pale muzzle, without artificial stripes.
noise=.029*np.sin(x*83+y*77+z*61)+.017*np.sin(x*149-y*124+z*177)
body_coat=np.array([.223,.100,.035])[None,:]*(1+noise[:,None])
pale=smooth(.74,.40,z)*smooth(-.25,-.1,y)*smooth(.75,.57,y)
body_coat=body_coat*(1-pale[:,None]*.28)+np.array([.37,.24,.11])*pale[:,None]*.28
safe_body=body_mask&(y>-.94)&(y<1.77)&(z>.10)
C[safe_body]=.47*C[safe_body]+.53*body_coat[safe_body]
# Mane varied chest-dark, warmer outer tips: continuous strand-matched palette.
dark=np.array([.046,.023,.014]);gold=np.array([.140,.070,.029])
fl=smooth(.50,1.18,mz)*.61+smooth(-.91,-.42,my)*.23
mc=dark[None,:]*(1-fl[:,None])+gold[None,:]*fl[:,None]
mc*=1+.12*np.sin(mx*39+my*22+mz*29)[:,None]
C[mane]=.24*C[mane]+.76*mc
C[tailtip]=.58*C[tailtip]+.42*np.array([.048,.022,.010])
for ix in pupils:C[ix]=[.014,.010,.006]
for ix in irises:
 c=orig[ix].mean(0);rr=np.hypot(orig[ix,0]-c[0],orig[ix,2]-c[2])
 C[ix]=np.array([.40,.255,.065])*np.clip(.72+rr[:,None]*18,.7,1.0)
C=np.clip(C,.003,.91).astype(np.float32)
A=m.color_attributes.new(name="LionCoat",type="FLOAT_COLOR",domain="POINT")
A.data.foreach_set("color",np.column_stack((C,np.ones(N,np.float32))).astype(np.float32).reshape(-1))
m.color_attributes.active_color=A
# Legacy attribute is removed only after its shader reference is replaced.
# Smooth rig field from the validated refined HQ, with exact rigid eyes and
# head-tracked nose; preserve real ear rotation with component-specific weights.
W=np.zeros((N,G),np.float32)
for i,pos in enumerate(orig):
 loc,_,ti,_=low_bvh.find_nearest(Vector(pos));assert ti is not None
 ia,ib,ic=low_tri[ti];a,b,c=low_coords[ia],low_coords[ib],low_coords[ic]
 v0=b-a;v1=c-a;v2=loc-a;d00=v0.dot(v0);d01=v0.dot(v1);d11=v1.dot(v1);d20=v2.dot(v0);d21=v2.dot(v1);den=d00*d11-d01*d01
 if abs(den)<1e-14:W[i]=low_w[ia]
 else:
  t=(d11*d20-d01*d21)/den;u=(d00*d21-d01*d20)/den;v=np.clip([1-t-u,t,u],0,1);v/=max(v.sum(),1e-8);W[i]=low_w[[ia,ib,ic]].T@v
for _ in range(4):
 av=np.empty_like(W)
 for g in range(G):av[:,g]=(np.bincount(ea,weights=W[eb,g],minlength=N)+np.bincount(eb,weights=W[ea,g],minlength=N))/degree
 W=.68*W+.32*av
# Facial components all follow head; ears get anatomically separate rotational field.
W[:,names["earL"]]=0;W[:,names["earR"]]=0
tot=W.sum(1);W[tot<1e-8,names["head"]]=1;W/=np.maximum(W.sum(1,keepdims=True),1e-8)
# Explicit mane skin field: the large separate hair shell must never acquire
# adjacent foreleg influences from the coarse nearest-surface transfer.
yy=P[:,1];mh=smooth(-.67,-1.18,yy);mn=(1-mh)*smooth(-.20,-.94,yy);mc=1-mh-mn
W[mane]=0;W[mane,names["head"]]=mh[mane];W[mane,names["neck"]]=mn[mane];W[mane,names["chest"]]=mc[mane]
# Stable sternum/front leg juncture. Transition smoothly along both anatomical
# coordinates, not across nearest-triangle boundaries between chest and leg.
frontgate=smooth(-.85,-.68,y)*smooth(-.18,-.35,y)*smooth(.39,.54,z)*smooth(.96,.78,z)*body_mask
leg=smooth(.09,.235,ax)*smooth(.27,.06,np.abs(y+.59))*smooth(.91,.51,z)
lo=smooth(.56,.38,z);sp=smooth(-.48,-.22,y)*.32
target=np.zeros_like(W);target[:,names["chest"]]=(1-leg)*(1-sp);target[:,names["spine"]]=(1-leg)*sp
for select,side in ((x>=0,"L"),(x<0,"R")):
 target[select,names["front"+side+"Upper"]]=leg[select]*(1-lo[select]);target[select,names["front"+side+"Lower"]]=leg[select]*lo[select]
W=W*(1-frontgate[:,None])+target*frontgate[:,None]
# Continuous head/neck attachment field, independent of nearest HQ surface.
# Only the main skin is affected, so the mane and ear animation remain separate.
neckgate=smooth(-.73,-.98,yy)*smooth(.76,.99,P[:,2])*body_mask
headmix=smooth(-.87,-1.20,yy)
target=np.zeros_like(W);target[:,names["head"]]=headmix;target[:,names["neck"]]=1-headmix
W=W*(1-neckgate[:,None])+target*neckgate[:,None]
face=np.maximum(smooth(-1.04,-1.21,y)*smooth(.89,.97,z)*smooth(1.30,1.20,z),smooth(-.86,-1.09,y)*smooth(.96,1.16,z)*smooth(.34,.23,ax))*body_mask
W*=1-face[:,None];W[:,names["head"]]+=face
rigid=np.concatenate(eyes+irises+pupils+[oldnose]);W[rigid]=0;W[rigid,names["head"]]=1
for ix in earouter+earinner:
 left=orig[ix,0].mean()>0
 f=smooth(1.195,1.273,orig[ix,2])*.88+.12
 W[ix]=0;W[ix,names["head"]]=1-f;W[ix,names["earL" if left else "earR"]]=f
i4=np.argsort(W,axis=1)[:,-4:];w4=np.take_along_axis(W,i4,axis=1);w4/=np.maximum(w4.sum(1,keepdims=True),1e-8)
q4=np.rint(w4*1000).astype(np.int32);q4[np.arange(N),np.argmax(w4,axis=1)]+=1000-q4.sum(1)
assert np.all(q4>=0) and np.all(q4.sum(1)==1000)
for g in o.vertex_groups:g.remove(list(range(N)))
for g in range(G):
 rows,slots=np.where(i4==g);vals=q4[rows,slots]
 for wt in np.unique(vals):
  if wt:o.vertex_groups[g].add(rows[vals==wt].tolist(),float(wt)/1000,"REPLACE")
# Separate wet surface material for eyes and muzzle, then replace the crude original
# 10-vertex nose with a softly domed, sculpted closed nose, preserving coordinates.
bodymat=o.active_material;bodymat.name="Lion natural tawny coat"
nt=bodymat.node_tree;bs=nt.nodes.get("Principled BSDF")
for link in list(bs.inputs["Base Color"].links):nt.links.remove(link)
for node in list(nt.nodes):
 if node.type=="MIX_RGB" or (node.type=="TEX_IMAGE" and node.image and 'coat_atlas' in node.image.name):nt.nodes.remove(node)
vn=next(n for n in nt.nodes if n.type=="VERTEX_COLOR");vn.layer_name="LionCoat";nt.links.new(vn.outputs["Color"],bs.inputs["Base Color"])
oldcolor=m.color_attributes.get("RegionalCoat")
if oldcolor:m.color_attributes.remove(oldcolor)
m.color_attributes.active_color=m.color_attributes["LionCoat"];m.color_attributes.render_color_index=0
# Micrograin instead of the visible packed corduroy ridges.
rng=np.random.default_rng(3003);w=h=2048;field=rng.normal(0,1,(h,w)).astype(np.float32)
for _ in range(3):field=(field+np.roll(field,1,0)+np.roll(field,-1,0))/3
dx=np.roll(field,-1,1)-np.roll(field,1,1);dy=np.roll(field,-1,0)-np.roll(field,1,0)
v=np.stack((dx*.23,dy*.085,np.ones_like(field)),axis=-1);v/=np.linalg.norm(v,axis=2,keepdims=True)
rgba=np.ones((h,w,4),np.float32);rgba[:,:,:3]=v*.5+.5
norm=bpy.data.images.new("Lion fine directional coat normal",w,h,alpha=False);norm.colorspace_settings.name="Non-Color";norm.pixels.foreach_set(rgba.reshape(-1));norm.filepath_raw=str(OUT/"lion_fine_normal.png");norm.file_format="PNG";norm.save();norm.pack()
rough=bpy.data.images.new("Lion coat roughness",1024,1024,alpha=False);rough.colorspace_settings.name="Non-Color"
r=np.clip(.78+.09*field[::2,::2],.61,.92);q=np.ones((1024,1024,4),np.float32);q[:,:,:3]=r[:,:,None];rough.pixels.foreach_set(q.reshape(-1));rough.filepath_raw=str(OUT/"lion_roughness.png");rough.file_format="PNG";rough.save();rough.pack()
for n in nt.nodes:
 if n.type=="TEX_IMAGE" and n.image and "normal" in n.image.name.lower():n.image=norm
 if n.type=="NORMAL_MAP":n.inputs["Strength"].default_value=.76
rr=nt.nodes.new("ShaderNodeTexImage");rr.name="Fine coat roughness";rr.image=rough;nt.links.new(rr.outputs["Color"],bs.inputs["Roughness"])
bs.inputs["Specular IOR Level"].default_value=.24
ocular=bodymat.copy();ocular.name="Lion warm ocular surface";eb=ocular.node_tree.nodes.get("Principled BSDF")
for l in list(eb.inputs["Roughness"].links):ocular.node_tree.links.remove(l)
eb.inputs["Roughness"].default_value=.23
for n in ocular.node_tree.nodes:
 if n.type=="NORMAL_MAP":n.inputs["Strength"].default_value=0
nosemat=ocular.copy();nosemat.name="Lion textured moist nose";nb=nosemat.node_tree.nodes.get("Principled BSDF");nb.inputs["Roughness"].default_value=.43
for n in nosemat.node_tree.nodes:
 if n.type=="NORMAL_MAP":n.inputs["Strength"].default_value=.22
m.materials.append(ocular);m.materials.append(nosemat)
# Dense anisotropic normal pattern for the close/mid surface beneath the actual
# animated mane ribbons. Carries the source UV direction without coarse ridges.
manemat=bodymat.copy();manemat.name="Lion mane directional fibre surface"
mnt=manemat.node_tree;old=bpy.data.images["lion_coat_normal"];ow,oh=old.size;original=np.empty(ow*oh*4,np.float32);old.pixels.foreach_get(original);original=original.reshape(oh,ow,4)
mw=mh=1024
ys=np.linspace(0,oh-1,mh).astype(int);xs=np.linspace(0,ow-1,mw).astype(int);coarse=original[ys[:,None],xs[None,:],:3]*2-1;coarse[:,:,:2]*=.18;coarse[:,:,2]=np.maximum(.94,coarse[:,:,2])
fib=rng.normal(0,1,(mh,mw)).astype(np.float32)
for _ in range(7):fib=(fib+np.roll(fib,1,axis=0)+np.roll(fib,-1,axis=0))/3
fx=np.roll(fib,-1,1)-np.roll(fib,1,1);fy=np.roll(fib,-1,0)-np.roll(fib,1,0)
coarse[:,:,0]+=fx*.55;coarse[:,:,1]+=fy*.10;coarse/=np.maximum(np.linalg.norm(coarse,axis=2,keepdims=True),1e-8)
arr=np.ones((mh,mw,4),np.float32);arr[:,:,:3]=coarse*.5+.5
mn_img=bpy.data.images.new("Lion dense directional mane normal",mw,mh,alpha=False);mn_img.colorspace_settings.name="Non-Color";mn_img.pixels.foreach_set(arr.reshape(-1));mn_img.filepath_raw=str(OUT/"lion_mane_normal.png");mn_img.file_format="PNG";mn_img.save();mn_img.pack()
for node in mnt.nodes:
 if node.type=="TEX_IMAGE" and node.image and "normal" in node.image.name.lower():node.image=mn_img
 if node.type=="NORMAL_MAP":node.inputs["Strength"].default_value=1.0
m.materials.append(manemat)
eyemask=np.zeros(N,bool);eyemask[np.concatenate(eyes+irises+pupils)]=True
for p in m.polygons:
 if np.all(eyemask[list(p.vertices)]):p.material_index=1
 elif np.all(mane_mask[list(p.vertices)]):p.material_index=3
# Delete exact old nose component after weights/colour were assigned, then join replacement mesh.
bm=bmesh.new();bm.from_mesh(m);bm.verts.ensure_lookup_table();bmesh.ops.delete(bm,geom=[bm.verts[int(i)] for i in np.concatenate([oldnose]+earouter+earinner)],context="VERTS");bm.to_mesh(m);bm.free();m.update()
# Rounded, heart-shaped outer edge with scooped nostril depressions. Front/back
# shells share closed outer rim. Source nose bounds are preserved to millimetres.
S=40;R=12;verts=[];faces=[];colors=[];uvs=[]
for side in (0,1):
 center=len(verts);verts.append((0,-1.439 if side==0 else -1.378,1.035));colors.append((.047,.034,.028,1));uvs.append((.5,.5))
 for j in range(1,R+1):
  rad=j/R
  for k in range(S):
   th=k*math.tau/S
   xx=.066*math.cos(th)*(.92+.13*math.sin(th))*rad
   zz=1.035+(.026*math.sin(th)-.009*max(0,-math.sin(th))**3)*rad
   nost=math.exp(-((abs(xx)-.040)/.012)**2-((zz-1.036)/.010)**2)*math.sin(math.pi*rad)*.012
   yy=-1.427-.012*(1-rad*rad)+nost if side==0 else -1.378-.045*rad**2
   verts.append((xx,yy,zz));dark=max(.18,1-.75*(nost/.012));colors.append((.038*dark,.026*dark,.020*dark,1));uvs.append((.5+xx/.14,.5+(zz-1.035)/.073))
 for k in range(S):
  tri0=(center,center+1+k,center+1+(k+1)%S);faces.append(tri0 if side==0 else tuple(reversed(tri0)))
 for j in range(R-1):
  for k in range(S):
   a=center+1+j*S+k;b=center+1+j*S+(k+1)%S;f=(a,b,b+S,a+S);faces.append(f if side==0 else tuple(reversed(f)))
L=1+R*S
for k in range(S):
 a=1+(R-1)*S+k;b=1+(R-1)*S+(k+1)%S;faces.append((a,a+L,b+L,b))
nm=bpy.data.meshes.new("Rounded feline nose shell");nm.from_pydata(verts,[],faces);nm.update()
no=bpy.data.objects.new("Lion rounded nose",nm);bpy.context.scene.collection.objects.link(no)
nm.materials.append(nosemat);col=nm.color_attributes.new(name="LionCoat",type="FLOAT_COLOR",domain="POINT")
col.data.foreach_set("color",np.asarray(colors,np.float32).reshape(-1));uvl=nm.uv_layers.new(name=m.uv_layers.active.name)
for p in nm.polygons:
 p.use_smooth=True
 for li in p.loop_indices:uvl.data[li].uv=uvs[nm.loops[li].vertex_index]
bm=bmesh.new();bm.from_mesh(nm);bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces));bm.to_mesh(nm);bm.free();nm.update()
for g in o.vertex_groups:no.vertex_groups.new(name=g.name)
no.vertex_groups[names["head"]].add(list(range(len(nm.vertices))),1.0,"REPLACE")
no.parent=rig
# Smooth cupped auricles, embedded root and rounded rim rather than solid button discs.
ear_objs=[]
for signx in (-1,1):
 S0=36;R0=12;vs=[];fs=[];co=[];uvs=[]
 for side0 in (0,1):
  center=len(vs);vs.append((signx*.164,-1.034 if side0==0 else -1.008,1.246));co.append((.057,.038,.026,1));uvs.append((.5,.5))
  for j in range(1,R0+1):
   r=j/R0
   for k in range(S0):
    angle=math.tau*k/S0;zz=1.246+.060*math.sin(angle)*r-.011*max(0,-math.sin(angle))**2*r
    xx=signx*(.164+.062*math.cos(angle)*r*(.94+.08*math.sin(angle))+.012*(zz-1.246)/.06)
    front=-1.035-.030*r*r-.003*math.sin(angle)*r
    back=-1.008-.047*r*r
    yy=front if side0==0 else back
    if side0==0:
     rim=smooth(.61,.99,r);color=np.array([.048,.032,.022])*(1-rim)+np.array([.20,.096,.036])*rim
    else:
     color=np.array([.074,.036,.017])*(1-r*.3)+np.array([.19,.085,.032])*r*.3
    color*=1+.055*math.sin(angle*7+j*.7)
    vs.append((xx,yy,zz));co.append((*color,1));uvs.append((.5+.5*r*math.cos(angle),.5+.5*r*math.sin(angle)))
  for k in range(S0):
   f=(center,center+1+k,center+1+(k+1)%S0);fs.append(f if side0==0 else tuple(reversed(f)))
  for j in range(R0-1):
   for k in range(S0):
    a=center+1+j*S0+k;b=center+1+j*S0+(k+1)%S0
    f=(a,b,b+S0,a+S0);fs.append(f if side0==0 else tuple(reversed(f)))
 block=1+R0*S0
 for k in range(S0):
  a=1+(R0-1)*S0+k;b=1+(R0-1)*S0+(k+1)%S0
  fs.append((a,a+block,b+block,b))
 mesh=bpy.data.meshes.new("Cupped lion auricle");mesh.from_pydata(vs,[],fs);mesh.update();ear=bpy.data.objects.new("Cupped lion ear",mesh);bpy.context.scene.collection.objects.link(ear)
 mesh.materials.append(bodymat);ca=mesh.color_attributes.new(name="LionCoat",type="FLOAT_COLOR",domain="POINT");ca.data.foreach_set("color",np.asarray(co,np.float32).reshape(-1))
 uvl=mesh.uv_layers.new(name=m.uv_layers.active.name)
 for pp in mesh.polygons:
  pp.use_smooth=True
  for li in pp.loop_indices:uvl.data[li].uv=uvs[mesh.loops[li].vertex_index]
 bm=bmesh.new();bm.from_mesh(mesh);bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces));bm.to_mesh(mesh);bm.free();mesh.update()
 for g in o.vertex_groups:ear.vertex_groups.new(name=g.name)
 for vtx in mesh.vertices:
  f=float(smooth(1.18,1.28,vtx.co.z)*.88+.12)
  ear.vertex_groups[names["head"]].add([vtx.index],1-f,"REPLACE")
  ear.vertex_groups[names["earL" if signx>0 else "earR"]].add([vtx.index],f,"REPLACE")
 ear.parent=rig;ear_objs.append(ear)
bpy.ops.object.select_all(action="DESELECT");o.select_set(True);no.select_set(True)
for ear in ear_objs:ear.select_set(True)
bpy.context.view_layer.objects.active=o;bpy.ops.object.join()
m=o.data;N=len(m.vertices);o.name=ID+"_FP_BODY_MASTER";m.calc_loop_triangles()
P=np.array([v.co for v in m.vertices],np.float32);A=m.color_attributes["LionCoat"];C=np.empty(N*4,np.float32);A.data.foreach_get('color',C);C=C.reshape(-1,4)
# Reliable hair roots: mesh component containing the original mane after joining.
ed=np.array([e.vertices[:] for e in m.edges],np.int32);parent=np.arange(N,dtype=np.int32)
for a,b in ed:
 a=root(a);b=root(b)
 if a!=b:parent[b]=a
for i in range(N):parent[i]=root(i)
mane_ids=next(np.flatnonzero(parent==k) for k in np.unique(parent) if (parent==k).sum()==65760)
mane_mask=np.zeros(N,bool);mane_mask[mane_ids]=True
body_ids=max((np.flatnonzero(parent==k) for k in np.unique(parent)),key=len);main_body=np.zeros(N,bool);main_body[body_ids]=True
tri=np.array([t.vertices[:] for t in m.loop_triangles],np.int32);V=P[tri];area=np.linalg.norm(np.cross(V[:,1]-V[:,0],V[:,2]-V[:,0]),axis=1)*.5
cent=V.mean(1);cx,cy,cz=cent.T
manefaces=np.all(mane_mask[tri],axis=1)
bodyface=(cz>.14)&(cy>-.99)&(cy<1.91)&(~manefaces)
tailface=(cy>1.78)&(cz>.30)
maneprob=area*manefaces;maneprob/=maneprob.sum();bp=area*bodyface;bp/=bp.sum();tp=area*tailface;tp/=tp.sum()
faceface=np.all(main_body[tri],axis=1)&(cy<-.99)&(cy>-1.37)&(cz>1.01)&(~((np.abs(cx)>.109)&(np.abs(cx)<.185)&(cy>-1.26)&(cy<-1.17)&(cz>1.10)&(cz<1.17)))
earface=(cz>1.19)&(cy>-1.09)&(cy<-1.00)&(np.abs(cx)>.095)&(~manefaces)&(~np.all(main_body[tri],axis=1))
fp=area*faceface;fp/=fp.sum();ep=area*earface;ep/=ep.sum()
counts=[44000,16000,3500,5000,1800]
pick=np.concatenate((rng.choice(len(tri),counts[0],p=maneprob),rng.choice(len(tri),counts[1],p=bp),rng.choice(len(tri),counts[2],p=tp),rng.choice(len(tri),counts[3],p=fp),rng.choice(len(tri),counts[4],p=ep)));SAMPLE=len(pick)
r1=rng.random(SAMPLE);r2=rng.random(SAMPLE);sq=np.sqrt(r1);bary=np.column_stack((1-sq,sq*(1-r2),sq*r2)).astype(np.float32)
ids=tri[pick];roots=(P[ids]*bary[:,:,None]).sum(1);normal=np.empty(N*3,np.float32);m.vertices.foreach_get("normal",normal);normal=normal.reshape(-1,3)
ns=(normal[ids]*bary[:,:,None]).sum(1);ns/=np.maximum(np.linalg.norm(ns,axis=1,keepdims=True),1e-8)
is_mane=manefaces[pick];is_tail=tailface[pick]&(~is_mane);longhair=is_mane|is_tail
# Long mane flows down the chest and back over the shoulder; variable lock directions
# instead of texture ridges. Each root stays on an existing surface.
tangent=np.broadcast_to([0,1,-.18],ns.shape).copy()
tangent[is_mane]=np.column_stack((np.sign(roots[is_mane,0])*.20,np.full(is_mane.sum(),.48),np.full(is_mane.sum(),-.94)))
top=is_mane&(roots[:,2]>1.13);tangent[top]=[.10,.95,-.18]
tangent[is_tail]=[.55,.93,.12]
tangent[is_mane]+=rng.normal(0,.15,(int(is_mane.sum()),3))
tangent[earface[pick]]=[.10,.12,.87]
tangent-=(tangent*ns).sum(1)[:,None]*ns;tangent/=np.maximum(np.linalg.norm(tangent,axis=1,keepdims=True),1e-7)
side=np.cross(ns,tangent);side/=np.maximum(np.linalg.norm(side,axis=1,keepdims=True),1e-7)
length=rng.uniform(.004,.011,SAMPLE);length[is_mane]=rng.uniform(.045,.120,SAMPLE)[is_mane];length[is_tail]=rng.uniform(.035,.080,SAMPLE)[is_tail]
length[faceface[pick]]=rng.uniform(.0025,.0065,SAMPLE)[faceface[pick]];length[earface[pick]]=rng.uniform(.003,.009,SAMPLE)[earface[pick]]
wide=rng.uniform(.00014,.00042,SAMPLE);wide[is_mane]=rng.uniform(.00065,.0019,SAMPLE)[is_mane]
# Curved elongated taper with an intermediate section, broad enough for distant
# close-tier silhouette but not cartoonish clumps. Two connected ribbon strips.
base=roots+ns*.0004;mid=base+tangent*(length*.48)[:,None]+ns*(length*.16)[:,None];tip=base+tangent*length[:,None]+ns*(length*.23)[:,None]
verts=np.stack((base-side*wide[:,None],base+side*wide[:,None],mid-side*wide[:,None]*.66,mid+side*wide[:,None]*.66,tip),axis=1).reshape(-1,3)
ix=np.arange(SAMPLE,dtype=np.int32)*5
# Build actual quads and triangles, not duplicated-face tip.
f1=np.column_stack((ix,ix+1,ix+3,ix+2));f2=np.column_stack((ix+2,ix+3,ix+4))
fm=bpy.data.meshes.new("Flowing lion mane strands");fm.from_pydata(verts.tolist(),[],f1.tolist()+f2.tolist());fm.update()
fo=bpy.data.objects.new(ID+"_FP_MASTER_FUR",fm);bpy.context.scene.collection.objects.link(fo);fo["master_only"]=True;fo["longhair_strands_json"]=json.dumps(np.flatnonzero(longhair).tolist());fo["strand_vertex_count"]=5
mat=bpy.data.materials.new("Lion directional coat fibres");mat.use_nodes=True;pbs=mat.node_tree.nodes["Principled BSDF"];pbs.inputs["Roughness"].default_value=.79;pbs.inputs["Specular IOR Level"].default_value=.20
fc=fm.color_attributes.new(name="FibreColor",type="FLOAT_COLOR",domain="POINT");hairc=(C[ids]*bary[:,:,None]).sum(1);hairc[:,:3]*=rng.uniform(.70,1.18,SAMPLE)[:,None]
hairc[:,:3]=np.clip(hairc[:,:3],.005,.91);hairc[:,3]=1
colors=np.repeat(hairc[:,None,:],5,axis=1);colors[:,4,:3]*=1.12;colors[:,4,:3]=np.clip(colors[:,4,:3],0,1)
fc.data.foreach_set("color",colors.astype(np.float32).reshape(-1));vn=mat.node_tree.nodes.new("ShaderNodeVertexColor");vn.layer_name="FibreColor";mat.node_tree.links.new(vn.outputs["Color"],pbs.inputs["Base Color"]);fm.materials.append(mat)
W=np.zeros((N,G),np.float32)
for v in m.vertices:
 for g in v.groups:W[v.index,g.group]=g.weight
assert np.all(W.sum(1)>0)
HW=(W[ids]*bary[:,:,None]).sum(1);top=np.argsort(HW,axis=1)[:,-4:];vals=np.take_along_axis(HW,top,axis=1);vals/=np.maximum(vals.sum(1,keepdims=True),1e-8)
q=np.rint(vals*100).astype(np.int32);q[np.arange(SAMPLE),np.argmax(vals,axis=1)]+=100-q.sum(1)
for g in o.vertex_groups:fo.vertex_groups.new(name=g.name)
for gi in range(G):
 rows,slot=np.where(top==gi);values=q[rows,slot]
 for n in np.unique(values):
  if n:fo.vertex_groups[gi].add((rows[values==n,None]*5+np.arange(5)).reshape(-1).tolist(),float(n)/100,"REPLACE")
arm=fo.modifiers.new("Original lion rig","ARMATURE");arm.object=rig;fo.parent=rig
rig.data.pose_position="POSE";bpy.context.scene.frame_set(1)
bpy.ops.file.pack_all();bpy.context.preferences.filepaths.save_version=0;dest=OUT/(ID+"_FP_MASTER.blend")
bpy.ops.wm.save_as_mainfile(filepath=str(dest),compress=True)
fm.calc_loop_triangles();receipt={"id":ID,"source_sha256":hashlib.sha256(source.read_bytes()).hexdigest(),"body_triangles":len(m.loop_triangles),"hair_strands":SAMPLE,"mane_strands":int(is_mane.sum()),"tail_strands":int(is_tail.sum()),"hair_triangles":len(fm.loop_triangles),"bones":len(rig.data.bones),"actions":sorted(a.name for a in bpy.data.actions),"pupils_reshaped":2,"ears_rebuilt":2,"old_nose_replaced":True,"master_bytes":dest.stat().st_size,"status":"authored candidate; visual, pose and binary QA required"}
(OUT/"lion_master_receipt.json").write_text(json.dumps(receipt,indent=2)+"\n");print("LION_FP_MASTER",receipt,flush=True)
