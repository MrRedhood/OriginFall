"""Original-ID close-view draft cattle derivative. Preserve the established skeleton and clips."""
import bpy,math,json,sys,hashlib
import numpy as np
from pathlib import Path
from mathutils import Vector
from mathutils.bvhtree import BVHTree
ROOT=Path(__file__).resolve().parent
OUT=ROOT/"candidates";OUT.mkdir(exist_ok=True)
ID="PAN-000026"
source=Path(bpy.data.filepath)
assert hashlib.sha256(source.read_bytes()).hexdigest()=="714faffc893367353eacd90abec6c11124dcf29286782f8bf370c92292a03761"
o=bpy.data.objects[ID+"_MASTER"];rig=bpy.data.objects[ID+"_RIG"]
assert len(rig.data.bones)==25 and len(bpy.data.actions)==15
# The old mobile R0 was actually deformation-tested and its low-resolution
# skin field is smoother than the old high-resolution source weights at
# horn tips/ears. Retain the original skeleton and all actions, and transfer
# that tested continuous skin field onto the new high-detail body.
low=bpy.data.objects[ID+"_R0"];low.data.calc_loop_triangles()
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
# Preserve the source's long swept horns, muzzle, articulated legs and hoof shapes.
# Gentle, anatomically motivated contour changes only in trunk/neck soft tissue.
torso=smooth(.25,.36,ax)*smooth(.98,1.15,z)*smooth(1.92,1.75,z)*smooth(-.95,-.65,y)*smooth(1.17,1.0,y)
P[:,0]+=np.sign(x)*torso*(.017*np.cos((y+.49)*24)*gauss(y,-.05,.66)*gauss(z,1.45,.36)-.028*gauss(y,.62,.20)*gauss(z,1.28,.34))
hump=gauss(y,-.52,.26)*gauss(ax,0,.36)*smooth(1.57,1.86,z)*smooth(-.98,-.73,y)
P[:,2]+=.075*hump
shoulder=gauss(y,-.53,.28)*gauss(z,1.48,.29)*smooth(.24,.42,ax)
P[:,0]+=np.sign(x)*.020*shoulder
dewlap=gauss(y,-.97,.22)*gauss(z,1.18,.19)*smooth(.03,.11,ax)*smooth(.30,.15,ax)
P[:,0]+=np.sign(x)*dewlap*.012*np.sin((z+.1)*67+y*11)
# Thin the central hanging dewlap into soft skin folds, avoiding the
# shoulder and upper-leg attachment points. Sharpen shallow cheek contours.
dewthin=gauss(y,-.94,.26)*gauss(z,1.08,.21)*smooth(.40,.10,ax)
P[:,0]*=(1-.23*dewthin)
cheek=gauss(y,-1.37,.19)*gauss(z,1.39,.13)*smooth(.16,.28,ax)
P[:,0]+=np.sign(x)*.013*cheek
# Recess the lateral eyes and flatten the bulging orbital silhouette without
# deleting or moving any bone; maintain the source's bilateral identity.
orbit=gauss(ax,.25,.075)*gauss(y,-1.29,.13)*gauss(z,1.45,.075)
P[:,0]-=np.sign(x)*.016*orbit
P[:,2]-=(z-1.45)*.19*orbit
# Subtle slim tendons around lower fore/hind legs, respecting the existing
# leg pivots and keeping the cloven hoof geometry unchanged.
for center_y in (-.66,.91):
 leg=gauss(y,center_y,.16)*smooth(.21,.33,z)*smooth(.69,.54,z)*smooth(.17,.26,ax)
 P[:,0]-=(x-np.sign(x)*.36)*.13*leg
 P[:,1]-=(y-center_y)*.10*leg
# Very subtle skin surface grain, strongest on hide, not horns or hooves.
hide=smooth(.18,.29,z)*smooth(-1.70,-1.44,y)*smooth(1.72,1.55,z)
hide=np.maximum(hide,smooth(-1.35,-1.05,y)*smooth(1.9,1.79,z)*smooth(.2,.36,z))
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
horn_rigid=(orig[:,1]<-.94)&(orig[:,2]>1.67)&(np.abs(orig[:,0])>.18)
for _ in range(4):
 av=np.empty_like(Wnew)
 for gi in range(G0):
  av[:,gi]=(np.bincount(ea,weights=Wnew[eb,gi],minlength=N)+np.bincount(eb,weights=Wnew[ea,gi],minlength=N))/degree
 Wnew=.68*Wnew+.32*av
 Wnew[horn_rigid]=0;Wnew[horn_rigid,names["head"]]=1
# The coarse nearest-surface transfer could alternate between adjacent sides
# of the thin ear. Use a single continuous anatomical field from ear root to
# tip; the smooth distance envelope avoids capturing neck/shoulder vertices.
absx=np.abs(orig[:,0]);Q=np.column_stack((absx,orig[:,1],orig[:,2]));ea0=np.array([.19,-1.115,1.46]);ea1=np.array([.56,-.93,1.29]);ev=ea1-ea0
t=np.clip(((Q-ea0)*ev).sum(1)/(ev*ev).sum(),0,1);dist=np.linalg.norm(Q-(ea0+t[:,None]*ev),axis=1)
env=smooth(.19,.29,absx)*smooth(.20,.12,dist)*smooth(1.15,1.23,orig[:,2])*smooth(1.58,1.49,orig[:,2])*smooth(-1.27,-1.14,orig[:,1])*smooth(-.79,-.88,orig[:,1])
env[horn_rigid]=0
# Remove the transferred ear influence everywhere first: coarse surface
# nearest queries can spill onto the adjacent shoulder. Only the anatomically
# bounded ear field may restore an ear influence. Head weights on the neck are
# softly gated too, without changing the underlying front-leg field.
Wnew[:,names["earL"]]=0;Wnew[:,names["earR"]]=0
gate=smooth(-.78,-1.02,orig[:,1]);gate[horn_rigid]=1
Wnew[:,names["head"]]*=gate
total=Wnew.sum(1);empty=total<1e-7
Wnew[empty,names["neckA"]]=1;Wnew/=np.maximum(Wnew.sum(1,keepdims=True),1e-8)
f=smooth(.20,.53,absx)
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
# Preserve original coat colour boundaries, adding directional zebu-like shade and grain.
A=m.color_attributes["CattleCoat"];C=np.empty(N*4,np.float32);A.data.foreach_get("color",C);C=C.reshape(-1,4)
base=C[:,:3].copy();x,y,z=P.T;ax=np.abs(x)
body=smooth(.22,.38,z)*smooth(-1.48,-1.22,y)*smooth(1.93,1.78,z)
dorsal=gauss(ax,0,.19)*smooth(1.62,1.89,z)*smooth(-1.2,-.75,y)*smooth(1.2,1.02,y)
shoulder=gauss(y,-.53,.29)*gauss(z,1.62,.27)
flank=gauss(y,.30,.76)*gauss(z,1.30,.42)*smooth(.19,.39,ax)
lower=smooth(.81,.29,z)
mottle=.038*np.sin(x*39+y*21+z*31)+.026*np.sin(x*74-y*63+z*37)+.018*np.sin(y*181+x*99-z*71)
tone=1-.43*dorsal-.23*shoulder+.12*flank-.10*lower+mottle
# Richer, warm natural brown coat while preserving the original anatomical markings.
base[:,0]*=(1-.20*body)*tone;base[:,1]*=(1-.28*body)*tone;base[:,2]*=(1-.31*body)*tone
# Preserve white/pale keratin, dark cloven hooves and original muzzle colour.
keratin=(z<.185)|((y<-1.04)&(z>1.67)&(ax>.21))
nose=(y<-1.62)&(z<1.33)
base[keratin|nose]=C[keratin|nose,:3]
horn=((y<-1.04)&(z>1.67)&(ax>.21))
horn_tip=smooth(1.83,2.25,z)*horn
horn_rings=.035*np.sin(z*105+y*38)
base[horn]*=(1-.26*horn_tip[horn]+horn_rings[horn])[:,None]
C[:,:3]=np.clip(base,.003,.91);A.data.foreach_set("color",C.reshape(-1));m.update()
# Fine tangent-space fur texture: use the verified packed base normal as the
# coarse underlayer, add non-repeating, anisotropic micrograin. No fake texture
# detail claims: these maps are original procedural derivatives, not photo scans.
old=bpy.data.images["cattle_coat_normal"]
ow,oh=old.size;original=np.empty(ow*oh*4,np.float32);old.pixels.foreach_get(original);original=original.reshape(oh,ow,4)
w=h=2048
normal=bpy.data.images.new("Draft cattle fine coat normal",width=w,height=h,alpha=False);normal.colorspace_settings.name="Non-Color"
# Resample the exact coarse input, then add original independent fine-scale detail.
ys=np.linspace(0,oh-1,h);xs=np.linspace(0,ow-1,w)
y0=ys.astype(int);y1=np.minimum(y0+1,oh-1);x0=xs.astype(int);x1=np.minimum(x0+1,ow-1)
fy=(ys-y0).astype(np.float32)[:,None,None];fx=(xs-x0).astype(np.float32)[None,:,None]
arr=(original[y0[:,None],x0[None,:]]*(1-fx)+original[y0[:,None],x1[None,:]]*fx)*(1-fy)+(original[y1[:,None],x0[None,:]]*(1-fx)+original[y1[:,None],x1[None,:]]*fx)*fy
rng=np.random.default_rng(20261230)
# Short, anisotropic random strands rather than a periodic noise tile.
field=rng.normal(0,1,(h,w)).astype(np.float32)
for _ in range(3):field=(field+np.roll(field,1,axis=0)+np.roll(field,-1,axis=0)) / 3
dx=np.roll(field,-1,axis=1)-np.roll(field,1,axis=1);dy=np.roll(field,-1,axis=0)-np.roll(field,1,axis=0)
v=arr[:,:,:3]*2-1;v[:,:,0]+=dx*.09;v[:,:,1]+=dy*.055
v/=np.maximum(np.linalg.norm(v,axis=2,keepdims=True),.0001)
arr[:,:,:3]=np.clip(v*.5+.5,0,1);arr[:,:,3]=1;normal.pixels.foreach_set(arr.reshape(-1))
normal.filepath_raw=str(OUT/"draft_cattle_fine_normal.png");normal.file_format="PNG";normal.save();normal.pack()
rough=bpy.data.images.new("Draft cattle fine roughness",width=1024,height=1024,alpha=False);rough.colorspace_settings.name="Non-Color"
q=np.clip(.75+.10*field[::2,::2],.58,.91).astype(np.float32);rgba=np.ones((1024,1024,4),np.float32);rgba[:,:,:3]=q[:,:,None];rough.pixels.foreach_set(rgba.reshape(-1));rough.filepath_raw=str(OUT/"draft_cattle_roughness.png");rough.file_format="PNG";rough.save();rough.pack()
# Original material and colour attribute, with a new physically based normal/roughness.
bodymat=o.active_material;bodymat.name="Draft cattle natural coat first person"
nt=bodymat.node_tree;bs=next(n for n in nt.nodes if n.type=="BSDF_PRINCIPLED")
nmap=next(n for n in nt.nodes if n.type=="NORMAL_MAP");nmap.inputs["Strength"].default_value=.72
for n in nt.nodes:
 if n.type=="TEX_IMAGE" and n.image and "normal" in n.image.name.lower():n.image=normal
rn=nt.nodes.new("ShaderNodeTexImage");rn.name="Fine coat roughness";rn.image=rough;nt.links.new(rn.outputs["Color"],bs.inputs["Roughness"])
bs.inputs["Specular IOR Level"].default_value=.30
# Distinct keratin and moist muzzle surfaces, keeping the rigged mesh unified.
hard=bodymat.copy();hard.name="Draft cattle hoof and horn";hbs=next(n for n in hard.node_tree.nodes if n.type=="BSDF_PRINCIPLED")
for link in list(hbs.inputs["Roughness"].links):hard.node_tree.links.remove(link)
hbs.inputs["Roughness"].default_value=.55
for n in hard.node_tree.nodes:
 if n.type=="NORMAL_MAP":n.inputs["Strength"].default_value=.28
moist=hard.copy();moist.name="Draft cattle moist muzzle";mbs=next(n for n in moist.node_tree.nodes if n.type=="BSDF_PRINCIPLED");mbs.inputs["Roughness"].default_value=.39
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
ok=(cz>.28)&(cy>-1.57)&(cy<1.39)&~((cy<-1.05)&(cz>1.63)&(np.abs(cx)>.19))
# Keep eyelids/muzzle/keratin free of coat strands.
ok&=(~np.any(keratin[tri]|nose[tri],axis=1))
weight=area*ok;weight/=weight.sum()
sample_count=38000;pick=rng.choice(len(tri),sample_count,replace=True,p=weight)
r1=rng.random(sample_count);r2=rng.random(sample_count);sq=np.sqrt(r1);bary=np.column_stack((1-sq,sq*(1-r2),sq*r2)).astype(np.float32)
ids=tri[pick];roots=(P[ids]*bary[:,:,None]).sum(1)
norm=np.empty(N*3,np.float32);m.vertices.foreach_get("normal",norm);norm=norm.reshape(-1,3)
ns=(norm[ids]*bary[:,:,None]).sum(1);ns/=np.maximum(np.linalg.norm(ns,axis=1,keepdims=True),1e-6)
tangent=np.broadcast_to([0,1,-.24],ns.shape).copy();tangent-=(tangent*ns).sum(1)[:,None]*ns;tangent/=np.maximum(np.linalg.norm(tangent,axis=1,keepdims=True),1e-5)
side=np.cross(ns,tangent);side/=np.maximum(np.linalg.norm(side,axis=1,keepdims=True),1e-5)
length=rng.uniform(.006,.018,sample_count)*(1+.45*gauss(roots[:,1],-.55,.30))
# Tiny crossed tapered ribbons, curved along coat direction. No wool-ball geometry.
root=roots+ns*.00028;tip=root+tangent*length[:,None]+ns*(length*.48)[:,None];wide=rng.uniform(.00021,.00040,sample_count)
v0=root-side*wide[:,None];v1=root+side*wide[:,None];v2=tip
v3=root-(ns*.70+tangent*.10)*wide[:,None];v4=root+(ns*.70+tangent*.10)*wide[:,None]
fv=np.stack((v0,v1,v2,v3,v4),axis=1).reshape(-1,3)
ix=np.arange(sample_count,dtype=np.int32)*5
faces=np.stack((np.column_stack((ix,ix+1,ix+2)),np.column_stack((ix+3,ix+4,ix+2))),axis=1).reshape(-1,3)
fm=bpy.data.meshes.new("Short coat micro-strands");fm.from_pydata(fv.tolist(),[],faces.tolist());fm.update()
fo=bpy.data.objects.new(ID+"_FP_MASTER_FUR",fm);scene=bpy.context.scene;scene.collection.objects.link(fo);fo["master_only"]=True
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
arm=fo.modifiers.new("Original cattle rig","ARMATURE");arm.object=rig
fo.parent=rig
# Both objects retain original rig and exact source actions.
rig.data.pose_position="POSE"
scene.frame_set(1);bpy.context.view_layer.update()
bpy.ops.file.pack_all();bpy.context.preferences.filepaths.save_version=0
dest=OUT/(ID+"_FP_MASTER.blend");bpy.ops.wm.save_as_mainfile(filepath=str(dest),compress=True)
report={"parent_visual_id":ID,"source_sha256":hashlib.sha256(source.read_bytes()).hexdigest(),"master_body_triangles":len(tri),"master_fur_strands":sample_count,"master_fur_triangles":len(faces),"bones":len(rig.data.bones),"preserved_action_names":sorted(a.name for a in bpy.data.actions),"source_vertex_groups":G,"skin_transfer":"original deformation-tested R0 barycentric field; four connected-mesh smoothing iterations; rigid horn correction and continuous ear-root field","max_body_displacement_m":float(np.linalg.norm(P-orig,axis=1).max()),"master_bytes":dest.stat().st_size,"fibre_only_master":True,"status":"authored candidate; rendering, runtime and skin QA required"}
(OUT/"cattle_master_receipt.json").write_text(json.dumps(report,indent=2)+"\n");print("CATTLE_FP_MASTER",json.dumps(report),flush=True)
