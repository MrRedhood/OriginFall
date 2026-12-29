"""Original-ID close-view domestic rabbit derivative. Preserve the established skeleton and clips."""
import bpy,math,json,sys,hashlib
import numpy as np
from pathlib import Path
from mathutils import Vector
from mathutils.bvhtree import BVHTree
ROOT=Path(__file__).resolve().parent
OUT=ROOT/"candidates";OUT.mkdir(exist_ok=True)
ID="FAU-000031"
source=Path(bpy.data.filepath)
assert hashlib.sha256(source.read_bytes()).hexdigest()=="a0f3790ca8926bd507f912311afd72d28f2b27e4a14d1a4c95950d14b27cb8ba"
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
# Rabbit anatomy: shoulder slimmer than rounded hindquarter, softly defined
# haunch and cheek, natural tapered forepaws and subtly elongated, laid-back ears.
torso=smooth(.033,.055,ax)*smooth(.064,.105,z)*smooth(.22,.17,z)*smooth(-.12,-.06,y)*smooth(.18,.13,y)
P[:,0]-=np.sign(x)*.004*torso*gauss(y,-.04,.07)
haunch=gauss(y,.09,.064)*gauss(z,.123,.060)*smooth(.035,.06,ax)
P[:,0]+=np.sign(x)*.0045*haunch
cheek=gauss(ax,.035,.023)*gauss(y,-.205,.025)*gauss(z,.183,.020)
P[:,0]-=np.sign(x)*.002*cheek
eye=gauss(ax,.034,.012)*gauss(y,-.204,.015)*gauss(z,.202,.013)
P[:,0]-=np.sign(x)*.001*eye;P[:,2]-=(z-.202)*.11*eye
ear=smooth(.232,.30,z)*smooth(-.18,-.13,y)*smooth(.012,.035,ax)
P[:,1]+=ear*.005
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
horn_rigid=np.zeros(N,dtype=bool)
for _ in range(4):
 av=np.empty_like(Wnew)
 for gi in range(G0):
  av[:,gi]=(np.bincount(ea,weights=Wnew[eb,gi],minlength=N)+np.bincount(eb,weights=Wnew[ea,gi],minlength=N))/degree
 Wnew=.68*Wnew+.32*av
 Wnew[horn_rigid]=0;Wnew[horn_rigid,names["head"]]=1
# The original rabbit has articulating ear bases AND tips. Transfer the
# source movement field elsewhere, then reconstruct a continuous local ear
# skin envelope so the inner and outer surface cannot receive different bones.
absx=np.abs(orig[:,0]);Q=np.column_stack((absx,orig[:,1],orig[:,2]))
A0=np.array([.017,-.166,.223]);A1=np.array([.039,-.136,.334]);V0=A1-A0
t=np.clip(((Q-A0)*V0).sum(1)/(V0*V0).sum(),0,1)
dist=np.linalg.norm(Q-(A0+t[:,None]*V0),axis=1)
env=smooth(.210,.239,orig[:,2])*smooth(.041,.023,dist)*smooth(.010,.022,absx)
for n in ("earL","earR","earTipL","earTipR"):Wnew[:,names[n]]=0
gate=np.maximum(smooth(-.116,-.169,orig[:,1]),smooth(.18,.22,orig[:,2])*smooth(-.1,-.15,orig[:,1]))
Wnew[:,names["head"]]*=gate
empty=Wnew.sum(1)<1e-7;Wnew[empty,names["neck"]]=1
Wnew/=np.maximum(Wnew.sum(1,keepdims=True),1e-8)
base=smooth(0,.21,t);tip=smooth(.39,.94,t)
target=np.zeros_like(Wnew);target[:,names["head"]]=1-base
for side,mask in [("L",orig[:,0]>=0),("R",orig[:,0]<0)]:
 target[mask,names["ear"+side]]=base[mask]*(1-tip[mask])
 target[mask,names["earTip"+side]]=base[mask]*tip[mask]
Wnew=Wnew*(1-env[:,None])+target*env[:,None]
i4=np.argsort(Wnew,axis=1)[:,-4:];w4=np.take_along_axis(Wnew,i4,axis=1);w4/=np.maximum(w4.sum(1,keepdims=True),1e-9)
q4=np.rint(w4*1000).astype(np.int32);q4[np.arange(N),np.argmax(w4,axis=1)]+=1000-q4.sum(1)
assert np.all(q4>=0) and np.all(q4.sum(1)==1000)
for g in o.vertex_groups:g.remove(list(range(N)))
for gi in range(G0):
 rows,slots=np.where(i4==gi);vals=q4[rows,slots]
 for wt in np.unique(vals):
  if wt:o.vertex_groups[gi].add(rows[vals==wt].tolist(),float(wt)/1000,"REPLACE")
# Preserve original coat colour boundaries, adding directional natural coat shade and grain.
A=m.color_attributes["RabbitCoat"];C=np.empty(N*4,np.float32);A.data.foreach_get("color",C);C=C.reshape(-1,4)
base=C[:,:3].copy();x,y,z=P.T;ax=np.abs(x)
# Natural mottled agouti brown fur, lighter belly and muzzle, dark eye
# rim and original inner-ear colour retained. Preserve the source coat pattern.
body=smooth(.06,.10,z)*smooth(-.18,-.09,y)*smooth(.21,.15,y)
dorsal=gauss(ax,0,.035)*smooth(.13,.21,z)*smooth(-.14,-.07,y)
ventral=smooth(.12,.05,z)*smooth(-.16,-.11,y)*smooth(.19,.13,y)
mottle=.045*np.sin(x*152+y*173+z*189)+.036*np.sin(x*233-y*222+z*253)
tone=1-.17*dorsal+.14*ventral+mottle
base[:,:3]*=tone[:,None]
keratin=(z<.006);nose=(y<-.256)&(z>.155)&(z<.18)
eye_mask=(np.abs(orig[:,0])>.027)&(orig[:,1]>-.215)&(orig[:,1]<-.192)&(orig[:,2]>.193)&(orig[:,2]<.212)&(C[:,0]<.10)
base[keratin|nose|eye_mask]=C[keratin|nose|eye_mask,:3]
C[:,:3]=np.clip(base,.003,.91);A.data.foreach_set("color",C.reshape(-1));m.update()
# Fine tangent-space fur texture: use the verified packed base normal as the
# coarse underlayer, add non-repeating, anisotropic micrograin. No fake texture
# detail claims: these maps are original procedural derivatives, not photo scans.
old=bpy.data.images["rabbit_coat_normal"]
ow,oh=old.size;original=np.empty(ow*oh*4,np.float32);old.pixels.foreach_get(original);original=original.reshape(oh,ow,4)
w=h=2048
normal=bpy.data.images.new("Wild rabbit fine coat normal",width=w,height=h,alpha=False);normal.colorspace_settings.name="Non-Color"
# Resample the exact coarse input, then add original independent fine-scale detail.
ys=np.linspace(0,oh-1,h);xs=np.linspace(0,ow-1,w)
y0=ys.astype(int);y1=np.minimum(y0+1,oh-1);x0=xs.astype(int);x1=np.minimum(x0+1,ow-1)
fy=(ys-y0).astype(np.float32)[:,None,None];fx=(xs-x0).astype(np.float32)[None,:,None]
arr=(original[y0[:,None],x0[None,:]]*(1-fx)+original[y0[:,None],x1[None,:]]*fx)*(1-fy)+(original[y1[:,None],x0[None,:]]*(1-fx)+original[y1[:,None],x1[None,:]]*fx)*fy
rng=np.random.default_rng(20261230)
# Short, anisotropic random strands rather than a periodic noise tile.
field=rng.normal(0,1,(h,w)).astype(np.float32)
for _ in range(1):field=(field+np.roll(field,1,axis=0)+np.roll(field,-1,axis=0)+np.roll(field,1,axis=1)+np.roll(field,-1,axis=1))/5
dx=np.roll(field,-1,axis=1)-np.roll(field,1,axis=1);dy=np.roll(field,-1,axis=0)-np.roll(field,1,axis=0)
v=arr[:,:,:3]*2-1;v[:,:,0]+=dx*.16;v[:,:,1]+=dy*.055
v/=np.maximum(np.linalg.norm(v,axis=2,keepdims=True),.0001)
arr[:,:,:3]=np.clip(v*.5+.5,0,1);arr[:,:,3]=1;normal.pixels.foreach_set(arr.reshape(-1))
normal.filepath_raw=str(OUT/"draft_rabbit_fine_normal.png");normal.file_format="PNG";normal.save();normal.pack()
rough=bpy.data.images.new("Wild rabbit fine roughness",width=1024,height=1024,alpha=False);rough.colorspace_settings.name="Non-Color"
q=np.clip(.75+.10*field[::2,::2],.58,.91).astype(np.float32);rgba=np.ones((1024,1024,4),np.float32);rgba[:,:,:3]=q[:,:,None];rough.pixels.foreach_set(rgba.reshape(-1));rough.filepath_raw=str(OUT/"draft_rabbit_roughness.png");rough.file_format="PNG";rough.save();rough.pack()
# Original material and colour attribute, with a new physically based normal/roughness.
bodymat=o.active_material;bodymat.name="Wild rabbit natural coat first person"
nt=bodymat.node_tree;bs=next(n for n in nt.nodes if n.type=="BSDF_PRINCIPLED")
# Export compatibility: the source uses MixRGB MULTIPLY at factor .7.
# glTF multiplies texture and vertex colour at full strength, making the
# cream rabbit nearly black. Evaluate the authored source mix into the original
# high-density colour field using its UVs, then export exactly that field.
mix=nt.nodes.get("Mix (Legacy)")
if mix and mix.blend_type=="MULTIPLY":
 factor=float(mix.inputs[0].default_value);atlas=bpy.data.images["rabbit_coat_atlas"];aw,ah=atlas.size
 pix=np.empty(aw*ah*4,np.float32);atlas.pixels.foreach_get(pix);pix=pix.reshape(ah,aw,4)
 uv=np.empty(len(m.loops)*2,np.float32);m.uv_layers.active.data.foreach_get("uv",uv);uv=uv.reshape(-1,2)%1.0
 ids=np.empty(len(m.loops),np.int32);m.loops.foreach_get("vertex_index",ids)
 xx=np.clip((uv[:,0]*(aw-1)).astype(int),0,aw-1);yy=np.clip((uv[:,1]*(ah-1)).astype(int),0,ah-1)
 counts=np.maximum(np.bincount(ids,minlength=N),1);rgb=np.stack([np.bincount(ids,weights=pix[yy,xx,k],minlength=N)/counts for k in range(3)],axis=1)
 C[:,:3]*=(1-factor)+factor*rgb;A.data.foreach_set("color",C.astype(np.float32).reshape(-1))
 for link in list(bs.inputs["Base Color"].links):nt.links.remove(link)
 color_node=next(n for n in nt.nodes if n.type=="VERTEX_COLOR")
 nt.links.new(color_node.outputs["Color"],bs.inputs["Base Color"])
 nt.nodes.remove(mix)
nmap=next(n for n in nt.nodes if n.type=="NORMAL_MAP");nmap.inputs["Strength"].default_value=.72
for n in nt.nodes:
 if n.type=="TEX_IMAGE" and n.image and "normal" in n.image.name.lower():n.image=normal
rn=nt.nodes.new("ShaderNodeTexImage");rn.name="Fine coat roughness";rn.image=rough;nt.links.new(rn.outputs["Color"],bs.inputs["Roughness"])
bs.inputs["Specular IOR Level"].default_value=.30
# Distinct keratin and moist muzzle surfaces, keeping the rigged mesh unified.
hard=bodymat.copy();hard.name="Wild rabbit hoof keratin";hbs=next(n for n in hard.node_tree.nodes if n.type=="BSDF_PRINCIPLED")
for link in list(hbs.inputs["Roughness"].links):hard.node_tree.links.remove(link)
hbs.inputs["Roughness"].default_value=.55
for n in hard.node_tree.nodes:
 if n.type=="NORMAL_MAP":n.inputs["Strength"].default_value=.28
moist=hard.copy();moist.name="Wild rabbit moist muzzle";mbs=next(n for n in moist.node_tree.nodes if n.type=="BSDF_PRINCIPLED");mbs.inputs["Roughness"].default_value=.39
ocular=moist.copy();ocular.name="Deer moist eye and iris";ebs=next(n for n in ocular.node_tree.nodes if n.type=="BSDF_PRINCIPLED");ebs.inputs["Roughness"].default_value=.21
for n in ocular.node_tree.nodes:
 if n.type=="NORMAL_MAP":n.inputs["Strength"].default_value=0
o.data.materials.append(hard);o.data.materials.append(moist);o.data.materials.append(ocular)
for poly in m.polygons:
 inds=list(poly.vertices)
 if np.all(eye_mask[inds]):poly.material_index=3
 elif np.all(keratin[inds]):poly.material_index=1
 elif np.all(nose[inds]):poly.material_index=2
 else:poly.material_index=0
o.name=ID+"_FP_BODY_MASTER"
# Animated master-only short fur ribbons. Each root samples an actual source
# triangle, and all five vertices inherit interpolated source skin influences.
m.calc_loop_triangles();tri=np.array([t.vertices[:] for t in m.loop_triangles],dtype=np.int32)
V=P[tri];cross=np.cross(V[:,1]-V[:,0],V[:,2]-V[:,0]);area=np.linalg.norm(cross,axis=1)*.5
center=V.mean(1);cx,cy,cz=center.T
ok=(cz>.014)&(cy>-.258)&(cy<.23)&(cz<.239)
# Keep eyelids/muzzle/keratin free of coat strands.
ok&=(~np.any(keratin[tri]|nose[tri]|eye_mask[tri],axis=1))
weight=area*ok;weight/=weight.sum()
sample_count=28000
pick=rng.choice(len(tri),sample_count,replace=True,p=weight)
r1=rng.random(sample_count);r2=rng.random(sample_count);sq=np.sqrt(r1);bary=np.column_stack((1-sq,sq*(1-r2),sq*r2)).astype(np.float32)
ids=tri[pick];roots=(P[ids]*bary[:,:,None]).sum(1)
norm=np.empty(N*3,np.float32);m.vertices.foreach_get("normal",norm);norm=norm.reshape(-1,3)
ns=(norm[ids]*bary[:,:,None]).sum(1);ns/=np.maximum(np.linalg.norm(ns,axis=1,keepdims=True),1e-6)
wool=(roots[:,1]>-.21)&(roots[:,1]<.23)&(roots[:,2]>.065)
longhair=np.zeros(sample_count,dtype=bool)
tangent=np.broadcast_to([0,1,-.24],ns.shape).copy()
tangent-=(tangent*ns).sum(1)[:,None]*ns;tangent/=np.maximum(np.linalg.norm(tangent,axis=1,keepdims=True),1e-5)
side=np.cross(ns,tangent);side/=np.maximum(np.linalg.norm(side,axis=1,keepdims=True),1e-5)
angle=rng.uniform(0,math.tau,sample_count)
tangent[wool]=(tangent*np.cos(angle*.12)[:,None]+side*np.sin(angle*.12)[:,None])[wool]
side=np.cross(ns,tangent);side/=np.maximum(np.linalg.norm(side,axis=1,keepdims=True),1e-5)
length=rng.uniform(.0018,.004,sample_count);length[wool]=rng.uniform(.004,.009,sample_count)[wool]
# Tiny crossed tapered ribbons, curved along coat direction. No wool-ball geometry.
root=roots+ns*.00010;tip=root+tangent*length[:,None]+ns*(length*.61)[:,None];wide=rng.uniform(.00007,.00013,sample_count)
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
arm=fo.modifiers.new("Original rabbit rig","ARMATURE");arm.object=rig
fo.parent=rig
# Both objects retain original rig and exact source actions.
rig.data.pose_position="POSE"
scene.frame_set(1);bpy.context.view_layer.update()
bpy.ops.file.pack_all();bpy.context.preferences.filepaths.save_version=0
dest=OUT/(ID+"_FP_MASTER.blend");bpy.ops.wm.save_as_mainfile(filepath=str(dest),compress=True)
report={"parent_visual_id":ID,"source_sha256":hashlib.sha256(source.read_bytes()).hexdigest(),"master_body_triangles":len(tri),"master_fur_strands":sample_count,"master_longhair_strands":int(longhair.sum()),"master_fur_triangles":len(faces),"bones":len(rig.data.bones),"preserved_action_names":sorted(a.name for a in bpy.data.actions),"source_vertex_groups":G,"skin_transfer":"original R0 barycentric field; four connected-mesh smoothing iterations; continuous lagomorph ear base/tip field","max_body_displacement_m":float(np.linalg.norm(P-orig,axis=1).max()),"master_bytes":dest.stat().st_size,"dense_groom_master_only":True,"runtime_coat_policy":"all individual fibres master-only; normal/roughness and silhouette exported","status":"authored candidate; rendering, runtime and skin QA required"}
(OUT/"rabbit_master_receipt.json").write_text(json.dumps(report,indent=2)+"\n");print("RABBIT_FP_MASTER",json.dumps(report),flush=True)
