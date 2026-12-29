"""Original-ID close-view domestic donkey derivative. Preserve the established skeleton and clips."""
import bpy,math,json,sys,hashlib
import numpy as np
from pathlib import Path
from mathutils import Vector
from mathutils.bvhtree import BVHTree
ROOT=Path(__file__).resolve().parent
OUT=ROOT/"candidates";OUT.mkdir(exist_ok=True)
ID="PAN-000024"
source=Path(bpy.data.filepath)
assert hashlib.sha256(source.read_bytes()).hexdigest()=="1491c55326eb7c4c9dfcdaf99726dca89b421e953d816785bca22b1bce764339"
o=bpy.data.objects[ID+"_MASTER"];rig=bpy.data.objects[ID+"_RIG"]
assert len(rig.data.bones)==25 and len(bpy.data.actions)==15
# The original HQ was actually deformation-tested and its higher-resolution
# skin field is smoother than the old high-resolution source weights around the long ears. Retain the original skeleton and all actions, and transfer
# that tested continuous skin field onto the new high-detail body.
low=bpy.data.objects[ID+"_HQ"];low.data.calc_loop_triangles()
low_coords=[v.co.copy() for v in low.data.vertices]
low_tris=[tuple(t.vertices) for t in low.data.loop_triangles]
low_bvh=BVHTree.FromPolygons(low_coords,low_tris,all_triangles=True)
names={g.name:g.index for g in o.vertex_groups};G0=len(names)
low_w=np.zeros((len(low_coords),G0),np.float32)
for v in low.data.vertices:
 for g in v.groups:
  n=low.vertex_groups[g.group].name
  if n in names:low_w[v.index,names[n]]=g.weight
assert np.all(low_w.sum(1)>0)
low_w/=low_w.sum(1,keepdims=True)
for obj in list(bpy.context.scene.objects):
 if obj not in (o,rig):bpy.data.objects.remove(obj,do_unlink=True)
rig.data.pose_position="REST"
o.hide_set(False);o.hide_render=False;bpy.context.view_layer.update()
m=o.data;N=len(m.vertices);P=np.empty(N*3,np.float32);m.vertices.foreach_get("co",P);P=P.reshape(-1,3);orig=P.copy()
x,y,z=P.T;ax=np.abs(x)
def smooth(a,b,v):
 t=np.clip((v-a)/(b-a),0,1);return t*t*(3-2*t)
def gauss(v,c,w):return np.exp(-((v-c)/w)**2)
# Donkey-specific changes measured against the actual original skin and bones.
# Preserve the outline, original proportions and leg pivots while refining
# exaggerated rounded shoulder/haunch transitions, nasal bridge and eyes.
shoulder=gauss(y,-.34,.19)*gauss(z,.83,.20)*smooth(.15,.28,ax)
rump=gauss(y,.56,.18)*gauss(z,.84,.18)*smooth(.16,.29,ax)
P[:,0]-=np.sign(x)*(.036*shoulder+.028*rump)
flank=gauss(y,.34,.31)*gauss(z,.75,.20)*smooth(.18,.29,ax)
P[:,0]+=np.sign(x)*.006*flank*np.cos((y+.29)*26)*gauss(y,.06,.35)
withers=gauss(y,-.31,.17)*gauss(ax,0,.16)*smooth(1.04,1.18,z)
P[:,2]+=.013*withers
jaw=gauss(y,-.91,.125)*gauss(z,1.35,.10)*smooth(.06,.13,ax)
P[:,0]-=np.sign(x)*.011*jaw
# Broader, gently squared donkey muzzle rather than round pony nose.
muzzle=smooth(-1.01,-1.16,y)*gauss(z,1.225,.095)
P[:,0]*=1+.11*muzzle
P[:,2]+=(z-1.22)*.076*muzzle
orbit=gauss(ax,.111,.047)*gauss(y,-.86,.071)*gauss(z,1.44,.055)
P[:,0]-=np.sign(x)*.009*orbit
P[:,2]-=(z-1.44)*.12*orbit
# Long donkey ears are distinct from short horse ears; taper gently along
# measured root-to-tip axes without moving the original animation pivots.
Q=np.column_stack((ax,y,z));e0=np.array([.0703,-.7289,1.4933]);e1=np.array([.15836,-.666,1.8722])
dv=e1-e0;ef=np.clip(((Q-e0)*dv).sum(1)/(dv*dv).sum(),0,1);center=e0+ef[:,None]*dv
distance=np.linalg.norm(Q-center,axis=1)
en=smooth(1.48,1.62,z)*smooth(.12,.044,distance)
P[:,0]-=np.sign(x)*(ax-center[:,0])*.11*en
P[:,1]-=(y-center[:,1])*.07*en
# Lower legs follow exactly measured joints, with a tendon profile; hoof
# sole remains at the existing ground while slightly flattening round toes.
for cy,cx in ((-.418,.185),(.548,.196)):
 mask=gauss(y,cy,.10)*smooth(.11,.19,z)*smooth(.49,.38,z)*smooth(.10,.18,ax)
 P[:,0]-=(x-np.sign(x)*cx)*.10*mask
 P[:,1]-=(y-cy)*.08*mask
 hoof=gauss(ax,cx,.10)*gauss(y,cy,.12)*smooth(.14,.06,z)
 P[:,0]+=np.sign(x)*.006*hoof*smooth(.013,.04,z)
 # Squarer keratin wall and flatter hoof sole, preserving standing height.
 dx=x-np.sign(x)*cx;dy=y-(cy-.018)
 P[:,0]+=np.sign(dx)*np.power(np.abs(dx),.72)*.008*hoof
 P[:,1]+=np.sign(dy)*np.power(np.abs(dy),.72)*.008*hoof
m.vertices.foreach_set("co",P.reshape(-1));m.update()
# Nearest-triangle barycentric skin transfer, queried with the original rest
# position so modest anatomical edits do not change which source body region
# controls a vertex. Smooth only on the actual connected master mesh.
Wnew=np.zeros((N,G0),np.float32)
for i,pos in enumerate(orig):
 loc,_,ti,_=low_bvh.find_nearest(Vector(pos))
 assert ti is not None
 a,b,c=low_tris[ti];A0,B0,C0=low_coords[a],low_coords[b],low_coords[c]
 v0=B0-A0;v1=C0-A0;v2=loc-A0;d00=v0.dot(v0);d01=v0.dot(v1);d11=v1.dot(v1);d20=v2.dot(v0);d21=v2.dot(v1);den=d00*d11-d01*d01
 if abs(den)<1e-14:Wnew[i]=low_w[a]
 else:
  t=(d11*d20-d01*d21)/den;u=(d00*d21-d01*d20)/den;bc=np.clip([1-t-u,t,u],0,1);bc/=max(bc.sum(),1e-8)
  Wnew[i]=low_w[[a,b,c]].T@bc
ed=np.empty(len(m.edges)*2,np.int32);m.edges.foreach_get("vertices",ed);ed=ed.reshape(-1,2);ea,eb=ed.T
degree=np.maximum(np.bincount(ea,minlength=N)+np.bincount(eb,minlength=N),1)
for _ in range(4):
 av=np.empty_like(Wnew)
 for gi in range(G0):
  av[:,gi]=(np.bincount(ea,weights=Wnew[eb,gi],minlength=N)+np.bincount(eb,weights=Wnew[ea,gi],minlength=N))/degree
 Wnew=.68*Wnew+.32*av
# The coarse nearest-surface transfer could alternate between adjacent sides
# of the thin ear. Use a single continuous anatomical field from ear root to
# tip; the smooth distance envelope avoids capturing neck/shoulder vertices.
absx=np.abs(orig[:,0]);Q=np.column_stack((absx,orig[:,1],orig[:,2]))
ea0=np.array([.0703,-.7289,1.4933]);ea1=np.array([.15836,-.666,1.8722]);ev=ea1-ea0
t=np.clip(((Q-ea0)*ev).sum(1)/(ev*ev).sum(),0,1);dist=np.linalg.norm(Q-(ea0+t[:,None]*ev),axis=1)
env=smooth(.035,.065,absx)*smooth(.12,.058,dist)*smooth(1.46,1.56,orig[:,2])*smooth(-.91,-.79,orig[:,1])*smooth(-.52,-.59,orig[:,1])
Wnew[:,names["earL"]]=0;Wnew[:,names["earR"]]=0
gate=np.maximum(smooth(-.60,-.82,orig[:,1]),smooth(1.30,1.48,orig[:,2])*smooth(-.54,-.74,orig[:,1]))
Wnew[:,names["head"]]*=gate
total=Wnew.sum(1);empty=total<1e-7;Wnew[empty,names["neckC"]]=1;Wnew/=np.maximum(Wnew.sum(1,keepdims=True),1e-8)
f=smooth(1.49,1.69,orig[:,2])
target=np.zeros_like(Wnew);target[:,names["head"]]=1-f
target[orig[:,0]>=0,names["earL"]]=f[orig[:,0]>=0];target[orig[:,0]<0,names["earR"]]=f[orig[:,0]<0]
Wnew=Wnew*(1-env[:,None])+target*env[:,None]
i4=np.argsort(Wnew,axis=1)[:,-4:];w4=np.take_along_axis(Wnew,i4,axis=1);w4/=np.maximum(w4.sum(1,keepdims=True),1e-9)
q4=np.rint(w4*1000).astype(np.int32);q4[np.arange(N),np.argmax(w4,axis=1)]+=1000-q4.sum(1)
assert np.all(q4>=0) and np.all(q4.sum(1)==1000)
for g in o.vertex_groups:g.remove(list(range(N)))
for gi in range(G0):
 rows,slots=np.where(i4==gi);vals=q4[rows,slots]
 for wt in np.unique(vals):
  if wt:o.vertex_groups[gi].add(rows[vals==wt].tolist(),float(wt)/1000,"REPLACE")
# Retain original pale gray-brown coat, darker mane, eyes, hoof and nostril
# markings, adding donkey-specific subtly mottled coat and dorsal cross.
A=m.color_attributes["DonkeyCoat"];C=np.empty(N*4,np.float32);A.data.foreach_get("color",C);C=C.reshape(-1,4)
base=C[:,:3].copy();x,y,z=P.T;ax=np.abs(x)
dorsal=gauss(ax,0,.075)*smooth(.96,1.11,z)*smooth(-.63,-.37,y)*smooth(.67,.53,y)
shoulder_cross=gauss(y,-.31,.095)*smooth(.68,.91,z)*smooth(.32,.12,ax)
chest=gauss(y,-.35,.19)*gauss(z,.86,.28)
flank=gauss(y,.16,.45)*gauss(z,.78,.26)*smooth(.16,.26,ax)
mottle=.043*np.sin(x*97+y*51+z*61)+.019*np.sin(x*181-y*93+z*47)+.014*np.sin(y*247+x*131-z*81)
tone=1-.35*dorsal-.22*shoulder_cross-.095*chest+.035*flank+mottle
tone=np.clip(tone,.66,1.10);base*=tone[:,None]
# Smooth pale wool-free muzzle and eye surrounds maintain original dark eye
# and nostril geometry. The profile detail remains recognisably the same gray coat.
mane=(y<-.32)&(y>-.79)&(z>1.20)&(ax<.095)
tail=(y>.68)&(ax<.105)&(z<.52)
keratin=z<.112
nose=(y<-1.105)&(z<1.29)
eye=gauss(ax,.111,.032)*gauss(y,-.86,.050)*gauss(z,1.44,.04)
base[keratin]=C[keratin,:3]
# Muzzle shading uses natural smooth tonal transitions but does not recolor
# the original black nostril/lip components.
nose_shadow=gauss(y,-1.17,.065)*gauss(z,1.22,.062)
base*=1-.10*nose_shadow[:,None]
black_source=np.mean(C[:,:3],axis=1)<.025
base[black_source]=C[black_source,:3]
# Retain the original brown inner-ear colour, with softly graded illumination.
inner=(z>1.59)&(z<1.82)&(y<-.69)&(y>-.75)&(ax>.075)&(np.mean(C[:,:3],axis=1)<.19)
base[inner]*=(.92+.15*smooth(1.60,1.80,z[inner]))[:,None]
base[mane|tail]*=.77
base*=1-.16*eye[:,None]
C[:,:3]=np.clip(base,.002,.91);A.data.foreach_set("color",C.reshape(-1));m.update()
# Fine tangent-space fur texture: use the verified packed base normal as the
# coarse underlayer, add non-repeating, anisotropic micrograin. No fake texture
# detail claims: these maps are original procedural derivatives, not photo scans.
old=bpy.data.images["donkey_coat_normal"]
ow,oh=old.size;original=np.empty(ow*oh*4,np.float32);old.pixels.foreach_get(original);original=original.reshape(oh,ow,4)
w=h=2048
normal=bpy.data.images.new("Domestic donkey fine coat normal",width=w,height=h,alpha=False);normal.colorspace_settings.name="Non-Color"
# Resample the exact coarse input, then add original independent fine-scale detail.
ys=np.linspace(0,oh-1,h);xs=np.linspace(0,ow-1,w)
y0=ys.astype(int);y1=np.minimum(y0+1,oh-1);x0=xs.astype(int);x1=np.minimum(x0+1,ow-1)
fy=(ys-y0).astype(np.float32)[:,None,None];fx=(xs-x0).astype(np.float32)[None,:,None]
arr=(original[y0[:,None],x0[None,:]]*(1-fx)+original[y0[:,None],x1[None,:]]*fx)*(1-fy)+(original[y1[:,None],x0[None,:]]*(1-fx)+original[y1[:,None],x1[None,:]]*fx)*fy
rng=np.random.default_rng(20270124)
# Short, anisotropic random strands rather than a periodic noise tile.
field=rng.normal(0,1,(h,w)).astype(np.float32)
for _ in range(3):field=(field+np.roll(field,1,axis=0)+np.roll(field,-1,axis=0)) / 3
dx=np.roll(field,-1,axis=1)-np.roll(field,1,axis=1);dy=np.roll(field,-1,axis=0)-np.roll(field,1,axis=0)
v=arr[:,:,:3]*2-1;v[:,:,0]+=dx*.09;v[:,:,1]+=dy*.055
v/=np.maximum(np.linalg.norm(v,axis=2,keepdims=True),.0001)
arr[:,:,:3]=np.clip(v*.5+.5,0,1);arr[:,:,3]=1;normal.pixels.foreach_set(arr.reshape(-1))
normal.filepath_raw=str(OUT/"draft_donkey_fine_normal.png");normal.file_format="PNG";normal.save();normal.pack()
rough=bpy.data.images.new("Domestic donkey fine roughness",width=1024,height=1024,alpha=False);rough.colorspace_settings.name="Non-Color"
q=np.clip(.75+.10*field[::2,::2],.58,.91).astype(np.float32);rgba=np.ones((1024,1024,4),np.float32);rgba[:,:,:3]=q[:,:,None];rough.pixels.foreach_set(rgba.reshape(-1));rough.filepath_raw=str(OUT/"draft_donkey_roughness.png");rough.file_format="PNG";rough.save();rough.pack()
# Original material and colour attribute, with a new physically based normal/roughness.
bodymat=o.active_material;bodymat.name="Domestic donkey natural coat first person"
nt=bodymat.node_tree;bs=next(n for n in nt.nodes if n.type=="BSDF_PRINCIPLED")
nmap=next(n for n in nt.nodes if n.type=="NORMAL_MAP");nmap.inputs["Strength"].default_value=.72
for n in nt.nodes:
 if n.type=="TEX_IMAGE" and n.image and "normal" in n.image.name.lower():n.image=normal
rn=nt.nodes.new("ShaderNodeTexImage");rn.name="Fine coat roughness";rn.image=rough;nt.links.new(rn.outputs["Color"],bs.inputs["Roughness"])
bs.inputs["Specular IOR Level"].default_value=.30
# Distinct keratin and moist muzzle surfaces, keeping the rigged mesh unified.
hard=bodymat.copy();hard.name="Domestic donkey hoof keratin";hbs=next(n for n in hard.node_tree.nodes if n.type=="BSDF_PRINCIPLED")
for link in list(hbs.inputs["Roughness"].links):hard.node_tree.links.remove(link)
hbs.inputs["Roughness"].default_value=.55
for n in hard.node_tree.nodes:
 if n.type=="NORMAL_MAP":n.inputs["Strength"].default_value=.28
moist=hard.copy();moist.name="Domestic donkey moist muzzle";mbs=next(n for n in moist.node_tree.nodes if n.type=="BSDF_PRINCIPLED");mbs.inputs["Roughness"].default_value=.39
o.data.materials.append(hard);o.data.materials.append(moist)
for poly in m.polygons:
 inds=list(poly.vertices)
 if np.all(keratin[inds]):poly.material_index=1
 elif np.all(nose[inds]):poly.material_index=2
 else:poly.material_index=0
o.name=ID+"_FP_BODY_MASTER"
# Animated master-only short fur ribbons. Each root samples an actual source
# triangle, and all five vertices inherit interpolated source skin influences.
m.calc_loop_triangles();tri=np.array([t.vertices[:] for t in m.loop_triangles],dtype=np.int32)
V=P[tri];cross=np.cross(V[:,1]-V[:,0],V[:,2]-V[:,0]);area=np.linalg.norm(cross,axis=1)*.5
center=V.mean(1);cx,cy,cz=center.T
ok=(cz>.15)&(cy>-1.12)&(cy<.94)&(cz<1.83)
ok&=(~np.any(keratin[tri]|nose[tri],axis=1))
# Exclude eyes, nostrils, ear interior and ear tips from dense groom.
ok&=~((np.abs(cx)>.082)&(cy<-.81)&(cy>-.96)&(cz>1.37)&(cz<1.51))
ok&=~((cz>1.53)&(cy<-.60))
weight=area*ok;weight/=weight.sum()
sample_count=36000
long_face=((cy<-.32)&(cy>-.80)&(cz>1.19)&(np.abs(cx)<.064)&(np.mean(C[tri,:3],axis=(1,2))<.28))|((cy>.68)&(np.abs(cx)<.12)&(cz<.37)&(cz>.18))
lw=weight*long_face;assert lw.sum()>0;lw/=lw.sum()
pick=np.concatenate((rng.choice(len(tri),26000,replace=True,p=weight),rng.choice(len(tri),10000,replace=True,p=lw)))
r1=rng.random(sample_count);r2=rng.random(sample_count);sq=np.sqrt(r1);bary=np.column_stack((1-sq,sq*(1-r2),sq*r2)).astype(np.float32)
ids=tri[pick];roots=(P[ids]*bary[:,:,None]).sum(1)
norm=np.empty(N*3,np.float32);m.vertices.foreach_get("normal",norm);norm=norm.reshape(-1,3)
ns=(norm[ids]*bary[:,:,None]).sum(1);ns/=np.maximum(np.linalg.norm(ns,axis=1,keepdims=True),1e-6)
longhair=((roots[:,1]<-.32)&(roots[:,1]>-.80)&(roots[:,2]>1.19)&(np.abs(roots[:,0])<.064))|((roots[:,1]>.68)&(np.abs(roots[:,0])<.12)&(roots[:,2]<.37)&(roots[:,2]>.18))
tailhair=(roots[:,1]>.68)&longhair
tangent=np.broadcast_to([0,1,-.23],ns.shape).copy()
tangent[longhair]=[.02,.28,1.0];tangent[tailhair]=[.10,.05,-1]
tangent-=(tangent*ns).sum(1)[:,None]*ns;tangent/=np.maximum(np.linalg.norm(tangent,axis=1,keepdims=True),1e-5)
side=np.cross(ns,tangent);side/=np.maximum(np.linalg.norm(side,axis=1,keepdims=True),1e-5)
length=rng.uniform(.004,.011,sample_count);length[longhair]=rng.uniform(.021,.061,sample_count)[longhair]
length[tailhair]=rng.uniform(.047,.108,sample_count)[tailhair]
length[tailhair]=np.minimum(length[tailhair],np.maximum(.02,roots[tailhair,2]-.035))
# Tiny crossed tapered ribbons, curved along coat direction. No wool-ball geometry.
root=roots+ns*.00028;tip=root+tangent*length[:,None]+ns*(length*np.where(longhair,.88,.32))[:,None];wide=rng.uniform(.00021,.00040,sample_count)
v0=root-side*wide[:,None];v1=root+side*wide[:,None];v2=tip
v3=root-(ns*.70+tangent*.10)*wide[:,None];v4=root+(ns*.70+tangent*.10)*wide[:,None]
fv=np.stack((v0,v1,v2,v3,v4),axis=1).reshape(-1,3)
ix=np.arange(sample_count,dtype=np.int32)*5
faces=np.stack((np.column_stack((ix,ix+1,ix+2)),np.column_stack((ix+3,ix+4,ix+2))),axis=1).reshape(-1,3)
fm=bpy.data.meshes.new("Short coat micro-strands");fm.from_pydata(fv.tolist(),[],faces.tolist());fm.update()
fo=bpy.data.objects.new(ID+"_FP_MASTER_FUR",fm);scene=bpy.context.scene;scene.collection.objects.link(fo);fo["master_only"]=True;fo["longhair_strands_json"]=json.dumps(np.flatnonzero(longhair).tolist())
fmats=bpy.data.materials.new("Natural warm coat fibre");fmats.use_nodes=True;fbs=fmats.node_tree.nodes["Principled BSDF"];fbs.inputs["Roughness"].default_value=.82;fbs.inputs["Specular IOR Level"].default_value=.20
fc=fm.color_attributes.new(name="FibreColor",type="FLOAT_COLOR",domain="POINT");hairc=(C[ids]*bary[:,:,None]).sum(1);hairc[:,:3]*=rng.uniform(.69,1.13,sample_count)[:,None];hairc[:,:3]=np.clip(hairc[:,:3],.002,.94);hairc[:,3]=1
fc.data.foreach_set("color",np.repeat(hairc,5,axis=0).astype(np.float32).reshape(-1))
vn=fmats.node_tree.nodes.new("ShaderNodeVertexColor");vn.layer_name="FibreColor";fmats.node_tree.links.new(vn.outputs["Color"],fbs.inputs["Base Color"]);fm.materials.append(fmats)
# Barycentric interpolation of existing original rig skin weights. Quantize to
# 0.01 only to batch assignments; normalize exactly after selecting four joints.
G=len(o.vertex_groups);W=np.zeros((N,G),np.float32)
for vert in m.vertices:
 for g in vert.groups:W[vert.index,g.group]=g.weight
HW=(W[ids]*bary[:,:,None]).sum(1)
top=np.argsort(HW,axis=1)[:,-4:];vals=np.take_along_axis(HW,top,axis=1);vals/=np.maximum(vals.sum(1,keepdims=True),1e-9)
quant=np.rint(vals*100).astype(np.int32);quant[np.arange(sample_count),np.argmax(vals,axis=1)]+=100-quant.sum(1)
assert np.all(quant>=0) and np.all(quant.sum(1)==100)
for g in o.vertex_groups:fo.vertex_groups.new(name=g.name)
for gi in range(G):
 idx,slot=np.where(top==gi);weights=quant[idx,slot]
 for step in range(1,101):
  sel=idx[weights==step]
  if len(sel):
   vi=(sel[:,None]*5+np.arange(5)).reshape(-1).tolist()
   fo.vertex_groups[gi].add(vi,step/100,"REPLACE")
# Rig follows all existing bone clips; generated master fibre geometry excluded from mobile GLBs.
arm=fo.modifiers.new("Original donkey rig","ARMATURE");arm.object=rig
fo.parent=rig
# Both objects retain original rig and exact source actions.
rig.data.pose_position="POSE"
scene.frame_set(1);bpy.context.view_layer.update()
bpy.ops.file.pack_all();bpy.context.preferences.filepaths.save_version=0
dest=OUT/(ID+"_FP_MASTER.blend");bpy.ops.wm.save_as_mainfile(filepath=str(dest),compress=True)
report={"parent_visual_id":ID,"source_sha256":hashlib.sha256(source.read_bytes()).hexdigest(),"master_body_triangles":len(tri),"master_fur_strands":sample_count,"master_longhair_strands":int(longhair.sum()),"master_fur_triangles":len(faces),"bones":len(rig.data.bones),"preserved_action_names":sorted(a.name for a in bpy.data.actions),"source_vertex_groups":G,"skin_transfer":"original HQ barycentric field; four connected-mesh smoothing iterations; continuous equine ear-root and head field","max_body_displacement_m":float(np.linalg.norm(P-orig,axis=1).max()),"master_bytes":dest.stat().st_size,"dense_groom_master_only":True,"runtime_mane_policy":"1000 R0 and 200 R1 weighted long strands; R2 none","status":"authored candidate; rendering, runtime and skin QA required"}
(OUT/"donkey_master_receipt.json").write_text(json.dumps(report,indent=2)+"\n");print("DONKEY_FP_MASTER",json.dumps(report),flush=True)
