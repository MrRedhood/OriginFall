"""Original-ID close-view water buffalo derivative. Preserve the established skeleton and clips."""
import bpy,math,json,sys,hashlib
import numpy as np
from pathlib import Path
from mathutils import Vector
from mathutils.bvhtree import BVHTree
ROOT=Path(__file__).resolve().parent
OUT=ROOT/"candidates";OUT.mkdir(exist_ok=True)
ID="PAN-000027"
source=Path(bpy.data.filepath)
assert hashlib.sha256(source.read_bytes()).hexdigest()=="f9a5cc80288ec1ffbd8bf5c4995e8080465cbc7ff672d0d32b7d142d9a0f9c30"
o=bpy.data.objects[ID+"_MASTER"];rig=bpy.data.objects[ID+"_RIG"]
assert len(rig.data.bones)==25 and len(bpy.data.actions)==15
# The original HQ was actually deformation-tested and its higher-resolution
# skin field is smoother than the old high-resolution source weights at
# horn tips/ears. Retain the original skeleton and all actions, and transfer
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
def horn_envelope(v):
 xx,yy,zz=v.T;ax=np.abs(xx)
 # Exact measured horn corridor: upper shoulder y≈-0.82 is NOT horn.
 # Continuous root blending avoids abrupt head/chest discontinuities.
 cut=-1.02+.43*(ax-.35)
 inner=smooth(cut+.055,cut-.055,yy)*smooth(.18,.29,ax)*smooth(1.44,1.57,zz)
 outer=smooth(.585,.635,ax)*smooth(1.46,1.52,zz)*smooth(.02,-.12,yy)
 return np.maximum(inner,outer)
def exact_horn_mask(v):return horn_envelope(v)>.995
def gauss(v,c,w):return np.exp(-((v-c)/w)**2)
# Water buffalo-specific silhouette: broad, low shoulder and strong barrel,
# heavy neck/skin folds, wide sweeping horns, and comparatively sparse hide.
# Do not add the zebu hump used on the previous cattle species.
torso=smooth(.26,.42,ax)*smooth(.86,1.16,z)*smooth(1.92,1.72,z)*smooth(-.83,-.45,y)*smooth(1.17,.98,y)
P[:,0]+=np.sign(x)*torso*(.018*gauss(y,.05,.72)+.006*np.cos(y*25)*gauss(z,1.37,.32))
shoulder=gauss(y,-.58,.30)*gauss(z,1.39,.29)*smooth(.19,.40,ax)
P[:,0]+=np.sign(x)*.022*shoulder
rump=gauss(y,.85,.27)*gauss(z,1.29,.30)*smooth(.23,.44,ax)
P[:,0]-=np.sign(x)*.016*rump
# Broad low chest and restrained neck skin folds characteristic of buffalo.
neck=gauss(y,-.95,.27)*gauss(z,1.29,.23)*smooth(.04,.14,ax)*smooth(.39,.15,ax)
P[:,0]+=np.sign(x)*neck*(.011*np.sin((z+.085)*58+y*13)-.014)
cheek=gauss(y,-1.38,.20)*gauss(z,1.37,.13)*smooth(.12,.25,ax)
P[:,0]-=np.sign(x)*.014*cheek
orbit=gauss(ax,.245,.072)*gauss(y,-1.31,.095)*gauss(z,1.46,.068)
P[:,0]-=np.sign(x)*.018*orbit;P[:,2]-=(z-1.46)*.14*orbit
# Preserve broad nose but slightly broaden the front muzzle.
muzzle=smooth(-1.48,-1.72,y)*gauss(z,1.20,.12);P[:,0]*=1+.06*muzzle
for center_y,cx in ((-.66,.36),(.91,.365)):
 leg=gauss(y,center_y,.16)*smooth(.18,.30,z)*smooth(.69,.51,z)*smooth(.17,.29,ax)
 P[:,0]-=(x-np.sign(x)*cx)*.11*leg;P[:,1]-=(y-center_y)*.08*leg
# Measured swept-horn trajectory. Near the horn base use shallow annular
# relief, fading into smooth curved tips. No new horns or changed bone pivots.
horn_rigid=exact_horn_mask(orig)
hn=smooth(.29,.45,ax)*smooth(.94,.70,ax)*horn_rigid
yc=np.interp(ax,[.29,.40,.50,.60,.70,.80,.89,.98],[-1.20,-1.16,-1.12,-1.06,-.99,-.89,-.76,-.40])
zc=np.interp(ax,[.29,.40,.50,.60,.70,.80,.89,.98],[1.65,1.64,1.63,1.62,1.63,1.67,1.74,1.98])
dy=y-yc;dz=z-zc;rr=np.maximum(np.hypot(dy,dz),.015)
rid=.0018*np.sin(ax*math.tau*22)*hn
P[:,1]+=rid*dy/rr;P[:,2]+=rid*dz/rr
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
horn_rigid=exact_horn_mask(orig)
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
env=smooth(.17,.31,absx)*smooth(.23,.095,dist)*smooth(1.15,1.26,orig[:,2])*smooth(1.58,1.45,orig[:,2])*smooth(-1.30,-1.13,orig[:,1])*smooth(-.72,-.98,orig[:,1])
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
hblend=horn_envelope(orig);head_only=np.zeros_like(Wnew);head_only[:,names["head"]]=1
Wnew=Wnew*(1-hblend[:,None])+head_only*hblend[:,None]
i4=np.argsort(Wnew,axis=1)[:,-4:];w4=np.take_along_axis(Wnew,i4,axis=1);w4/=np.maximum(w4.sum(1,keepdims=True),1e-9)
q4=np.rint(w4*1000).astype(np.int32);q4[np.arange(N),np.argmax(w4,axis=1)]+=1000-q4.sum(1)
assert np.all(q4>=0) and np.all(q4.sum(1)==1000)
for g in o.vertex_groups:g.remove(list(range(N)))
for gi in range(G0):
 rows,slots=np.where(i4==gi);vals=q4[rows,slots]
 for wt in np.unique(vals):
  if wt:o.vertex_groups[gi].add(rows[vals==wt].tolist(),float(wt)/1000,"REPLACE")
# Preserve the original slate gray/black buffalo coat, pale horn keratin,
# dark hooves and wet muzzle. Add subtle skin tone variation, not cattle browns.
A=m.color_attributes["WaterBuffaloCoat"];C=np.empty(N*4,np.float32);A.data.foreach_get("color",C);C=C.reshape(-1,4)
base=C[:,:3].copy();x,y,z=P.T;ax=np.abs(x)
dorsal=gauss(ax,0,.25)*smooth(1.63,1.88,z)*smooth(-.85,-.55,y)*smooth(1.17,.91,y)
shoulder=gauss(y,-.60,.29)*gauss(z,1.49,.26)
flank=gauss(y,.24,.75)*gauss(z,1.20,.44)*smooth(.22,.42,ax)
mottle=.054*np.sin(x*53+y*29+z*53)+.032*np.sin(x*83-y*67+z*37)+.021*np.sin(y*181+x*97-z*83)
tone=np.clip(1-.21*dorsal-.13*shoulder+.16*flank+mottle,.65,1.20)
base*=tone[:,None]
horn=horn_envelope(orig)>.60
keratin=(z<.18)|horn
nose=(y<-1.64)&(z<1.35)
base[keratin|nose]=C[keratin|nose,:3]
horn_f=smooth(.24,.45,ax)*smooth(.98,.61,ax)
ring=np.sin(ax*math.tau*22)*.068*horn_f
tip=smooth(.73,.98,ax)
base[horn]*=(.94+.12*tip[horn]+ring[horn])[:,None]
base[np.mean(C[:,:3],axis=1)<.018]=C[np.mean(C[:,:3],axis=1)<.018,:3]
C[:,:3]=np.clip(base,.002,.91);A.data.foreach_set("color",C.reshape(-1));m.update()
# Fine tangent-space fur texture: use the verified packed base normal as the
# coarse underlayer, add non-repeating, anisotropic micrograin. No fake texture
# detail claims: these maps are original procedural derivatives, not photo scans.
old=bpy.data.images["waterbuffalo_coat_normal"]
ow,oh=old.size;original=np.empty(ow*oh*4,np.float32);old.pixels.foreach_get(original);original=original.reshape(oh,ow,4)
w=h=2048
normal=bpy.data.images.new("Water buffalo fine coat normal",width=w,height=h,alpha=False);normal.colorspace_settings.name="Non-Color"
# Resample the exact coarse input, then add original independent fine-scale detail.
ys=np.linspace(0,oh-1,h);xs=np.linspace(0,ow-1,w)
y0=ys.astype(int);y1=np.minimum(y0+1,oh-1);x0=xs.astype(int);x1=np.minimum(x0+1,ow-1)
fy=(ys-y0).astype(np.float32)[:,None,None];fx=(xs-x0).astype(np.float32)[None,:,None]
arr=(original[y0[:,None],x0[None,:]]*(1-fx)+original[y0[:,None],x1[None,:]]*fx)*(1-fy)+(original[y1[:,None],x0[None,:]]*(1-fx)+original[y1[:,None],x1[None,:]]*fx)*fy
rng=np.random.default_rng(20270127)
# Short, anisotropic random strands rather than a periodic noise tile.
field=rng.normal(0,1,(h,w)).astype(np.float32)
for _ in range(3):field=(field+np.roll(field,1,axis=0)+np.roll(field,-1,axis=0)) / 3
dx=np.roll(field,-1,axis=1)-np.roll(field,1,axis=1);dy=np.roll(field,-1,axis=0)-np.roll(field,1,axis=0)
v=arr[:,:,:3]*2-1;v[:,:,0]+=dx*.12;v[:,:,1]+=dy*.083
v/=np.maximum(np.linalg.norm(v,axis=2,keepdims=True),.0001)
arr[:,:,:3]=np.clip(v*.5+.5,0,1);arr[:,:,3]=1;normal.pixels.foreach_set(arr.reshape(-1))
normal.filepath_raw=str(OUT/"waterbuffalo_fine_normal.png");normal.file_format="PNG";normal.save();normal.pack()
rough=bpy.data.images.new("Water buffalo fine roughness",width=1024,height=1024,alpha=False);rough.colorspace_settings.name="Non-Color"
q=np.clip(.77+.12*field[::2,::2],.57,.94).astype(np.float32);rgba=np.ones((1024,1024,4),np.float32);rgba[:,:,:3]=q[:,:,None];rough.pixels.foreach_set(rgba.reshape(-1));rough.filepath_raw=str(OUT/"waterbuffalo_roughness.png");rough.file_format="PNG";rough.save();rough.pack()
# Original material and colour attribute, with a new physically based normal/roughness.
bodymat=o.active_material;bodymat.name="Water buffalo natural coat first person"
nt=bodymat.node_tree;bs=next(n for n in nt.nodes if n.type=="BSDF_PRINCIPLED")
nmap=next(n for n in nt.nodes if n.type=="NORMAL_MAP");nmap.inputs["Strength"].default_value=.72
for n in nt.nodes:
 if n.type=="TEX_IMAGE" and n.image and "normal" in n.image.name.lower():n.image=normal
rn=nt.nodes.new("ShaderNodeTexImage");rn.name="Fine coat roughness";rn.image=rough;nt.links.new(rn.outputs["Color"],bs.inputs["Roughness"])
bs.inputs["Specular IOR Level"].default_value=.30
# Distinct keratin and moist muzzle surfaces, keeping the rigged mesh unified.
hard=bodymat.copy();hard.name="Water buffalo hoof and horn";hbs=next(n for n in hard.node_tree.nodes if n.type=="BSDF_PRINCIPLED")
for link in list(hbs.inputs["Roughness"].links):hard.node_tree.links.remove(link)
hbs.inputs["Roughness"].default_value=.55
for n in hard.node_tree.nodes:
 if n.type=="NORMAL_MAP":n.inputs["Strength"].default_value=.28
moist=hard.copy();moist.name="Water buffalo moist muzzle";mbs=next(n for n in moist.node_tree.nodes if n.type=="BSDF_PRINCIPLED");mbs.inputs["Roughness"].default_value=.39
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
ok=(cz>.23)&(cy>-1.60)&(cy<1.39)&~((cy<-1.06)&(cz>1.41)&(np.abs(cx)>.15))
# Keep eyelids/muzzle/keratin free of coat strands.
ok&=(~np.any(keratin[tri]|nose[tri],axis=1))
weight=area*ok;weight/=weight.sum()
sample_count=22000;pick=rng.choice(len(tri),sample_count,replace=True,p=weight)
r1=rng.random(sample_count);r2=rng.random(sample_count);sq=np.sqrt(r1);bary=np.column_stack((1-sq,sq*(1-r2),sq*r2)).astype(np.float32)
ids=tri[pick];roots=(P[ids]*bary[:,:,None]).sum(1)
norm=np.empty(N*3,np.float32);m.vertices.foreach_get("normal",norm);norm=norm.reshape(-1,3)
ns=(norm[ids]*bary[:,:,None]).sum(1);ns/=np.maximum(np.linalg.norm(ns,axis=1,keepdims=True),1e-6)
tangent=np.broadcast_to([0,1,-.24],ns.shape).copy();tangent-=(tangent*ns).sum(1)[:,None]*ns;tangent/=np.maximum(np.linalg.norm(tangent,axis=1,keepdims=True),1e-5)
side=np.cross(ns,tangent);side/=np.maximum(np.linalg.norm(side,axis=1,keepdims=True),1e-5)
length=rng.uniform(.003,.010,sample_count)*(1+.32*gauss(roots[:,1],-.58,.30))
# Tiny crossed tapered ribbons, curved along coat direction. No wool-ball geometry.
root=roots+ns*.00028;tip=root+tangent*length[:,None]+ns*(length*.48)[:,None];wide=rng.uniform(.00013,.00029,sample_count)
v0=root-side*wide[:,None];v1=root+side*wide[:,None];v2=tip
v3=root-(ns*.70+tangent*.10)*wide[:,None];v4=root+(ns*.70+tangent*.10)*wide[:,None]
fv=np.stack((v0,v1,v2,v3,v4),axis=1).reshape(-1,3)
ix=np.arange(sample_count,dtype=np.int32)*5
faces=np.stack((np.column_stack((ix,ix+1,ix+2)),np.column_stack((ix+3,ix+4,ix+2))),axis=1).reshape(-1,3)
fm=bpy.data.meshes.new("Short coat micro-strands");fm.from_pydata(fv.tolist(),[],faces.tolist());fm.update()
fo=bpy.data.objects.new(ID+"_FP_MASTER_FUR",fm);scene=bpy.context.scene;scene.collection.objects.link(fo);fo["master_only"]=True
fmats=bpy.data.materials.new("Sparse neutral buffalo hide fibre");fmats.use_nodes=True;fbs=fmats.node_tree.nodes["Principled BSDF"];fbs.inputs["Roughness"].default_value=.82;fbs.inputs["Specular IOR Level"].default_value=.20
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
arm=fo.modifiers.new("Original buffalo rig","ARMATURE");arm.object=rig
fo.parent=rig
# Both objects retain original rig and exact source actions.
rig.data.pose_position="POSE"
scene.frame_set(1);bpy.context.view_layer.update()
bpy.ops.file.pack_all();bpy.context.preferences.filepaths.save_version=0
dest=OUT/(ID+"_FP_MASTER.blend");bpy.ops.wm.save_as_mainfile(filepath=str(dest),compress=True)
report={"parent_visual_id":ID,"source_sha256":hashlib.sha256(source.read_bytes()).hexdigest(),"master_body_triangles":len(tri),"master_fur_strands":sample_count,"master_fur_triangles":len(faces),"bones":len(rig.data.bones),"preserved_action_names":sorted(a.name for a in bpy.data.actions),"source_vertex_groups":G,"skin_transfer":"original HQ barycentric field; four connected-mesh smoothing iterations; rigid horn correction and continuous ear-root field","max_body_displacement_m":float(np.linalg.norm(P-orig,axis=1).max()),"master_bytes":dest.stat().st_size,"fibre_only_master":True,"status":"authored candidate; rendering, runtime and skin QA required"}
(OUT/"buffalo_master_receipt.json").write_text(json.dumps(report,indent=2)+"\n");print("BUFFALO_FP_MASTER",json.dumps(report),flush=True)
