"""Original-ID close-view domestic goat derivative. Preserve the established skeleton and clips."""
import bpy,math,json,sys,hashlib
import numpy as np
from pathlib import Path
from mathutils import Vector
from mathutils.bvhtree import BVHTree
ROOT=Path(__file__).resolve().parent
OUT=ROOT/"candidates";OUT.mkdir(exist_ok=True)
ID="PAN-000052"
source=Path(bpy.data.filepath)
assert hashlib.sha256(source.read_bytes()).hexdigest()=="26d790b1fc0e8bd7d805c1854f1ff94f0298e09d923f6cfd4484c225de812ecb"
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
# Goat-specific slender barrel, neck and lower-leg contour, preserving horns.
torso=smooth(.07,.14,ax)*smooth(.43,.55,z)*smooth(.86,.74,z)*smooth(-.46,-.28,y)*smooth(.52,.42,y)
P[:,0]+=np.sign(x)*torso*(.005*np.cos((y+.25)*49)*gauss(y,.0,.28)*gauss(z,.66,.13)-.010*gauss(y,.24,.11)*gauss(z,.57,.15))
shoulder=gauss(y,-.28,.105)*gauss(z,.67,.14)*smooth(.08,.16,ax)
P[:,0]+=np.sign(x)*.007*shoulder
neck=gauss(y,-.42,.13)*gauss(z,.70,.12)*smooth(.045,.10,ax)
P[:,0]+=np.sign(x)*.004*neck
orbit=gauss(ax,.105,.045)*gauss(y,-.65,.075)*gauss(z,.78,.06)
P[:,0]-=np.sign(x)*.006*orbit
for center_y in (-.31,.44):
 leg=gauss(y,center_y,.07)*smooth(.08,.14,z)*smooth(.36,.27,z)*smooth(.075,.13,ax)
 P[:,0]-=(x-np.sign(x)*.154)*.12*leg
 P[:,1]-=(y-center_y)*.09*leg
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
horn_rigid=(orig[:,1]<-.43)&(orig[:,2]>.865)&(np.abs(orig[:,0])>.045)
for _ in range(4):
 av=np.empty_like(Wnew)
 for gi in range(G0):
  av[:,gi]=(np.bincount(ea,weights=Wnew[eb,gi],minlength=N)+np.bincount(eb,weights=Wnew[ea,gi],minlength=N))/degree
 Wnew=.68*Wnew+.32*av
 Wnew[horn_rigid]=0;Wnew[horn_rigid,names["head"]]=1
# The coarse nearest-surface transfer could alternate between adjacent sides
# of the thin ear. Use a single continuous anatomical field from ear root to
# tip; the smooth distance envelope avoids capturing neck/shoulder vertices.
absx=np.abs(orig[:,0]);Q=np.column_stack((absx,orig[:,1],orig[:,2]));ea0=np.array([.055,-.554,.782]);ea1=np.array([.137,-.509,.852]);ev=ea1-ea0
t=np.clip(((Q-ea0)*ev).sum(1)/(ev*ev).sum(),0,1);dist=np.linalg.norm(Q-(ea0+t[:,None]*ev),axis=1)
env=smooth(.035,.065,absx)*smooth(.070,.030,dist)*smooth(.73,.785,orig[:,2])*smooth(-.65,-.57,orig[:,1])*smooth(-.43,-.49,orig[:,1])
env[horn_rigid]=0
# Remove the transferred ear influence everywhere first: coarse surface
# nearest queries can spill onto the adjacent shoulder. Only the anatomically
# bounded ear field may restore an ear influence. Head weights on the neck are
# softly gated too, without changing the underlying front-leg field.
Wnew[:,names["earL"]]=0;Wnew[:,names["earR"]]=0
gate=np.maximum(smooth(-.44,-.61,orig[:,1]),smooth(.72,.86,orig[:,2])*smooth(-.37,-.50,orig[:,1]));gate[horn_rigid]=1
Wnew[:,names["head"]]*=gate
total=Wnew.sum(1);empty=total<1e-7
Wnew[empty,names["neckA"]]=1;Wnew/=np.maximum(Wnew.sum(1,keepdims=True),1e-8)
f=smooth(.055,.14,absx)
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
A=m.color_attributes["DomesticGoatCoat"];C=np.empty(N*4,np.float32);A.data.foreach_get("color",C);C=C.reshape(-1,4)
base=C[:,:3].copy();x,y,z=P.T;ax=np.abs(x)
# Preserve the source goat's colour regions and add a subtle broken coat.
body=smooth(.09,.16,z)*smooth(-.72,-.57,y)*smooth(.975,.86,z)
dorsal=gauss(ax,0,.080)*smooth(.72,.84,z)*smooth(-.50,-.30,y)*smooth(.54,.43,y)
chest=gauss(y,-.28,.12)*gauss(z,.69,.14)
flank=gauss(y,.12,.30)*gauss(z,.62,.19)*smooth(.07,.14,ax)
mottle=.037*np.sin(x*91+y*63+z*94)+.027*np.sin(x*142-y*126+z*82)+.016*np.sin(y*229+x*175-z*144)
tone=1-.19*dorsal-.11*chest+.07*flank+mottle
base[:,:3]*=tone[:,None]
keratin=(z<.075)|((y<-.43)&(z>.86)&(ax>.045))
nose=(y<-.72)&(z<.72)
beard=(y<-.52)&(z<.64)&(z>.40)&(ax<.065)
tail=(y>.47)&(ax<.08)&(z>.49)
base[keratin|nose|beard|tail]=C[keratin|nose|beard|tail,:3]
base[beard|tail]*=.85
C[:,:3]=np.clip(base,.003,.91);A.data.foreach_set("color",C.reshape(-1));m.update()
# Fine tangent-space fur texture: use the verified packed base normal as the
# coarse underlayer, add non-repeating, anisotropic micrograin. No fake texture
# detail claims: these maps are original procedural derivatives, not photo scans.
old=bpy.data.images["domesticgoat_coat_normal"]
ow,oh=old.size;original=np.empty(ow*oh*4,np.float32);old.pixels.foreach_get(original);original=original.reshape(oh,ow,4)
w=h=2048
normal=bpy.data.images.new("Domestic goat fine coat normal",width=w,height=h,alpha=False);normal.colorspace_settings.name="Non-Color"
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
normal.filepath_raw=str(OUT/"draft_domesticgoat_fine_normal.png");normal.file_format="PNG";normal.save();normal.pack()
rough=bpy.data.images.new("Domestic goat fine roughness",width=1024,height=1024,alpha=False);rough.colorspace_settings.name="Non-Color"
q=np.clip(.75+.10*field[::2,::2],.58,.91).astype(np.float32);rgba=np.ones((1024,1024,4),np.float32);rgba[:,:,:3]=q[:,:,None];rough.pixels.foreach_set(rgba.reshape(-1));rough.filepath_raw=str(OUT/"draft_domesticgoat_roughness.png");rough.file_format="PNG";rough.save();rough.pack()
# Original material and colour attribute, with a new physically based normal/roughness.
bodymat=o.active_material;bodymat.name="Domestic goat natural coat first person"
nt=bodymat.node_tree;bs=next(n for n in nt.nodes if n.type=="BSDF_PRINCIPLED")
# Export compatibility: the source uses MixRGB MULTIPLY at factor .7.
# glTF multiplies texture and vertex colour at full strength, making the
# cream goat nearly black. Evaluate the authored source mix into the original
# high-density colour field using its UVs, then export exactly that field.
mix=nt.nodes.get("Mix (Legacy)")
if mix and mix.blend_type=="MULTIPLY":
 factor=float(mix.inputs[0].default_value);atlas=bpy.data.images["domesticgoat_coat_atlas"];aw,ah=atlas.size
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
hard=bodymat.copy();hard.name="Domestic goat hoof and horn keratin";hbs=next(n for n in hard.node_tree.nodes if n.type=="BSDF_PRINCIPLED")
for link in list(hbs.inputs["Roughness"].links):hard.node_tree.links.remove(link)
hbs.inputs["Roughness"].default_value=.55
for n in hard.node_tree.nodes:
 if n.type=="NORMAL_MAP":n.inputs["Strength"].default_value=.28
moist=hard.copy();moist.name="Domestic goat moist muzzle";mbs=next(n for n in moist.node_tree.nodes if n.type=="BSDF_PRINCIPLED");mbs.inputs["Roughness"].default_value=.39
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
ok=(cz>.075)&(cy>-.79)&(cy<.575)&(cz<.95)
# Keep eyelids/muzzle/keratin free of coat strands.
ok&=(~np.any(keratin[tri]|nose[tri],axis=1))
weight=area*ok;weight/=weight.sum()
sample_count=24000
# Dense, directional mane and tail are specifically sampled rather than relying
# on uniform body-area sampling, which starved the small long-hair regions.
long_face=((cy<-.52)&(cz<.64)&(cz>.40)&(np.abs(cx)<.065))|((cy>.47)&(np.abs(cx)<.08)&(cz>.49))
lw=weight*long_face;assert lw.sum()>0;lw/=lw.sum()
pick=np.concatenate((rng.choice(len(tri),19000,replace=True,p=weight),rng.choice(len(tri),5000,replace=True,p=lw)))
r1=rng.random(sample_count);r2=rng.random(sample_count);sq=np.sqrt(r1);bary=np.column_stack((1-sq,sq*(1-r2),sq*r2)).astype(np.float32)
ids=tri[pick];roots=(P[ids]*bary[:,:,None]).sum(1)
norm=np.empty(N*3,np.float32);m.vertices.foreach_get("normal",norm);norm=norm.reshape(-1,3)
ns=(norm[ids]*bary[:,:,None]).sum(1);ns/=np.maximum(np.linalg.norm(ns,axis=1,keepdims=True),1e-6)
longhair=((roots[:,1]<-.52)&(roots[:,2]<.64)&(roots[:,2]>.40)&(np.abs(roots[:,0])<.065))|((roots[:,1]>.47)&(np.abs(roots[:,0])<.08)&(roots[:,2]>.49))
tangent=np.broadcast_to([0,1,-.24],ns.shape).copy();tangent[longhair]=[.36,.10,-1.0];tangent-=(tangent*ns).sum(1)[:,None]*ns;tangent/=np.maximum(np.linalg.norm(tangent,axis=1,keepdims=True),1e-5)
side=np.cross(ns,tangent);side/=np.maximum(np.linalg.norm(side,axis=1,keepdims=True),1e-5)
length=rng.uniform(.004,.013,sample_count);length[longhair]=rng.uniform(.035,.090,len(length))[longhair]
# Do not extend the tail through the ground in the standing pose.
tailhair=(roots[:,1]>.47)&longhair;length[tailhair]=np.minimum(length[tailhair],np.maximum(.025,roots[tailhair,2]-.05))
# Tiny crossed tapered ribbons, curved along coat direction. No wool-ball geometry.
root=roots+ns*.00028;tip=root+tangent*length[:,None]+ns*(length*.48)[:,None];wide=rng.uniform(.00021,.00040,sample_count)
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
arm=fo.modifiers.new("Original horse rig","ARMATURE");arm.object=rig
fo.parent=rig
# Both objects retain original rig and exact source actions.
rig.data.pose_position="POSE"
scene.frame_set(1);bpy.context.view_layer.update()
bpy.ops.file.pack_all();bpy.context.preferences.filepaths.save_version=0
dest=OUT/(ID+"_FP_MASTER.blend");bpy.ops.wm.save_as_mainfile(filepath=str(dest),compress=True)
report={"parent_visual_id":ID,"source_sha256":hashlib.sha256(source.read_bytes()).hexdigest(),"master_body_triangles":len(tri),"master_fur_strands":sample_count,"master_longhair_strands":int(longhair.sum()),"master_fur_triangles":len(faces),"bones":len(rig.data.bones),"preserved_action_names":sorted(a.name for a in bpy.data.actions),"source_vertex_groups":G,"skin_transfer":"original deformation-tested R0 barycentric field; four connected-mesh smoothing iterations; continuous caprine ear-root and rigid horn field","max_body_displacement_m":float(np.linalg.norm(P-orig,axis=1).max()),"master_bytes":dest.stat().st_size,"dense_groom_master_only":True,"runtime_beard_policy":"500 R0 and 100 R1 weighted beard/tail strands; R2 none","status":"authored candidate; rendering, runtime and skin QA required"}
(OUT/"domesticgoat_master_receipt.json").write_text(json.dumps(report,indent=2)+"\n");print("GOAT_FP_MASTER",json.dumps(report),flush=True)
