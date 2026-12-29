"""Original-ID close-view domestic pig derivative. Preserve the established skeleton and clips."""
import bpy,math,json,sys,hashlib
import numpy as np
from pathlib import Path
from mathutils import Vector
from mathutils.bvhtree import BVHTree
ROOT=Path(__file__).resolve().parent
OUT=ROOT/"candidates";OUT.mkdir(exist_ok=True)
ID="PAN-000053"
source=Path(bpy.data.filepath)
assert hashlib.sha256(source.read_bytes()).hexdigest()=="b857c9517a19f0d513fb8ba022e6d283cbc6856b2c03bfea0e45bf669a8e0394"
old_body=bpy.data.objects[ID+"_MASTER"];rig=bpy.data.objects[ID+"_RIG"]
assert len(rig.data.bones)==25 and len(bpy.data.actions)==15
low=bpy.data.objects[ID+"_HQ"];low.data.calc_loop_triangles()
low_coords=[v.co.copy() for v in low.data.vertices];low_tris=[tuple(t.vertices) for t in low.data.loop_triangles]
low_bvh=BVHTree.FromPolygons(low_coords,low_tris,all_triangles=True)
names={g.name:g.index for g in old_body.vertex_groups};G0=len(names)
assert G0==24 and all(g.index==i for i,g in enumerate(old_body.vertex_groups))
low_w=np.zeros((len(low_coords),G0),np.float32)
for v in low.data.vertices:
 for g in v.groups:
  n=low.vertex_groups[g.group].name
  if n in names:low_w[v.index,names[n]]=g.weight
assert np.all(low_w.sum(1)>0);low_w/=low_w.sum(1,keepdims=True)
source_surface=old_body.active_material.copy();source_surface.name="Domestic pig original skin derivative"
old_normal=bpy.data.images["pig_coat_normal"]
sculpt=ROOT/"clean_sculpt"/"Pig_clean_sculpt.blend";assert sculpt.is_file()
with bpy.data.libraries.load(str(sculpt),link=False) as (data_from,data_to):
 assert ID+"_CLEAN_SCULPT" in data_from.objects
 data_to.objects=[ID+"_CLEAN_SCULPT"]
o=data_to.objects[0];bpy.context.scene.collection.objects.link(o)
for obj in list(bpy.context.scene.objects):
 if obj not in (o,rig):bpy.data.objects.remove(obj,do_unlink=True)
rig.data.pose_position="REST";o.hide_set(False);o.hide_render=False;bpy.context.view_layer.update()
m=o.data;N=len(m.vertices);P=np.empty(N*3,np.float32);m.vertices.foreach_get("co",P);P=P.reshape(-1,3);orig=P.copy()
x,y,z=P.T;ax=np.abs(x)
def smooth(a,b,v):
 t=np.clip((v-a)/(b-a),0,1);return t*t*(3-2*t)
def gauss(v,c,w):return np.exp(-((v-c)/w)**2)
# Identify separate original-project sculpt facial overlays via explicit region
# tags; the main skin remains continuous and is weighted spatially.
region_names={g.index:g.name for g in o.vertex_groups};head_region=np.array([any(region_names.get(g.group)=="_region_head" for g in v.groups) for v in m.vertices],dtype=bool)
assert head_region.any() and (~head_region).any()
head_tile=np.zeros(N,dtype=np.int8)
for poly in m.polygons:
 for li in poly.loop_indices:
  ix=m.loops[li].vertex_index
  if head_region[ix]:
   u,v=m.uv_layers.active.data[li].uv;head_tile[ix]=int(u>=.5)+2*int(v>=.5)
# Preserve true source rig and world units; rebuild geometry only in the
# candidate. Source pig had an inherited dorsal strip, which the clean new
# anatomical sculpt omits rather than collapsing/painting over.
for vg in list(o.vertex_groups):o.vertex_groups.remove(vg)
for name in names:o.vertex_groups.new(name=name)
o.data.materials.clear();o.data.materials.append(source_surface)
for poly in o.data.polygons:poly.material_index=0
o.parent=rig;arm=o.modifiers.new("Original domestic pig rig","ARMATURE");arm.object=rig;arm.use_deform_preserve_volume=True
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
for _ in range(5):
 av=np.empty_like(Wnew)
 for gi in range(G0):
  av[:,gi]=(np.bincount(ea,weights=Wnew[eb,gi],minlength=N)+np.bincount(eb,weights=Wnew[ea,gi],minlength=N))/degree
 Wnew=.65*Wnew+.35*av
# The original pig's long ear pivots and actual head coordinates were
# inspected. A continuously blended field avoids disconnected ear seams.
absx=np.abs(orig[:,0]);Q=np.column_stack((absx,orig[:,1],orig[:,2]));ea0=np.array([.09075,-.5775,.6765]);ea1=np.array([.17325,-.539,.88]);ev=ea1-ea0
t=np.clip(((Q-ea0)*ev).sum(1)/(ev*ev).sum(),0,1);dist=np.linalg.norm(Q-(ea0+t[:,None]*ev),axis=1)
env=smooth(.04,.085,absx)*smooth(.12,.043,dist)*smooth(.59,.70,orig[:,2])*smooth(-.74,-.60,orig[:,1])*smooth(-.39,-.54,orig[:,1])
env[head_region]=0
Wnew[:,names["earL"]]=0;Wnew[:,names["earR"]]=0
gate=np.maximum(smooth(-.44,-.76,orig[:,1]),smooth(.61,.78,orig[:,2])*smooth(-.37,-.55,orig[:,1]))
Wnew[:,names["head"]]*=gate
total=Wnew.sum(1);empty=total<1e-7;Wnew[empty,names["neckA"]]=1;Wnew/=np.maximum(Wnew.sum(1,keepdims=True),1e-8)
f=smooth(.08,.176,absx);target=np.zeros_like(Wnew);target[:,names["head"]]=1-f
target[orig[:,0]>=0,names["earL"]]=f[orig[:,0]>=0];target[orig[:,0]<0,names["earR"]]=f[orig[:,0]<0]
Wnew=Wnew*(1-env[:,None])+target*env[:,None]
face=smooth(-.65,-.83,orig[:,1])*smooth(.24,.32,orig[:,2])*smooth(.70,.57,orig[:,2])
Wnew*=1-face[:,None];Wnew[:,names["head"]]+=face
Wnew[head_region]=0;Wnew[head_region,names["head"]]=1
# The fresh curled tail is larger than the old nub but follows the exact
# original three tail bones. Project onto the actual authored centerline
# and blend continuously at the body root and joint transitions.
tail_path=np.asarray([(0,1.025,.99),(0,1.14,1.06),(.06,1.24,1.15),(.145,1.27,1.24),(.205,1.21,1.30),(.225,1.13,1.26),(.19,1.10,1.18),(.13,1.14,1.14),(.11,1.20,1.19)],np.float32)*.55
step_lengths=np.linalg.norm(np.diff(tail_path,axis=0),axis=1);cum=np.concatenate(([0.],np.cumsum(step_lengths)))
best=np.full(N,np.inf,np.float32);progress=np.zeros(N,np.float32)
for i,(aa,bb) in enumerate(zip(tail_path[:-1],tail_path[1:])):
 dv=bb-aa;t=np.clip(((orig-aa)*dv).sum(1)/(dv*dv).sum(),0,1)
 dist=np.linalg.norm(orig-(aa+t[:,None]*dv),axis=1);better=dist<best
 best[better]=dist[better];progress[better]=(cum[i]+t[better]*step_lengths[i])/cum[-1]
tail_env=smooth(.040,.020,best)*smooth(.01,.18,progress)*smooth(.52,.58,orig[:,1]);tail_env[head_region]=0
# Ensure all actual curled tip points get tail weights without polluting
# the broad rump at its attachment.
tB=smooth(.17,.42,progress);tC=smooth(.51,.76,progress)
tailW=np.zeros_like(Wnew);tailW[:,names["tailA"]]=1-tB;tailW[:,names["tailB"]]=tB*(1-tC);tailW[:,names["tailC"]]=tC
Wnew=Wnew*(1-tail_env[:,None])+tailW*tail_env[:,None]
i4=np.argsort(Wnew,axis=1)[:,-4:];w4=np.take_along_axis(Wnew,i4,axis=1);w4/=np.maximum(w4.sum(1,keepdims=True),1e-9)
q4=np.rint(w4*1000).astype(np.int32);q4[np.arange(N),np.argmax(w4,axis=1)]+=1000-q4.sum(1)
assert np.all(q4>=0) and np.all(q4.sum(1)==1000)
for g in o.vertex_groups:g.remove(list(range(N)))
for gi in range(G0):
 rows,slots=np.where(i4==gi);vals=q4[rows,slots]
 for wt in np.unique(vals):
  if wt:o.vertex_groups[gi].add(rows[vals==wt].tolist(),float(wt)/1000,"REPLACE")
# Original pink/rose skin palette. No dark wild-boar coat, ivory tusks, or
# copied dorsal bristle crest. Fine mottles are original procedural derivatives.
x,y,z=P.T;ax=np.abs(x);base=np.broadcast_to(np.array([.58,.33,.268]),(N,3)).copy()
blotch=smooth(.10,.60,np.sin(x*11.1+y*13.1+z*7.3)*np.cos(y*10.3-z*8.1))
base=base*(1-blotch[:,None]*.15)+np.array([.44,.21,.17])*(blotch[:,None]*.15)
belly=smooth(.56,.31,z)*smooth(-.49,-.35,y)*smooth(.62,.41,y)
base=base*(1-belly[:,None]*.25)+np.array([.67,.40,.33])*(belly[:,None]*.25)
snout=smooth(-.72,-.91,y)*gauss(z,.445,.11)
base=base*(1-snout[:,None]*.32)+np.array([.36,.14,.12])*(snout[:,None]*.32)
ear_color=smooth(.63,.79,z)*gauss(y,-.56,.095)*smooth(.075,.14,ax)
base=base*(1-ear_color[:,None]*.25)+np.array([.49,.215,.19])*(ear_color[:,None]*.25)
grain=.025*np.sin(x*247+y*215+z*323)+.014*np.cos(x*291-z*231+y*177)
base*=1+grain[:,None]
keratin=z<.083;nose=(y<-.868)&(z>.35)&(z<.54)
hoof=smooth(.095,.045,z);base=base*(1-hoof[:,None])+np.array([.19,.145,.12])*hoof[:,None]
# Original rendered pale rose-brown was attenuated by the legacy dark
# atlas mix. Bake that measured tonal attenuation into the single linear
# vertex color instead of exporting a second atlas. This preserves the
# actual original appearance without the double-multiply GLB regression.
base*=np.array([.56,.51,.49],np.float32)[None,:]
C=np.column_stack((np.clip(base,.003,.91),np.ones(N))).astype(np.float32)
C[head_region&(head_tile==2)]=(.008,.006,.004,1);C[head_region&(head_tile==3)]=(.092,.049,.020,1)
# Source sculpt may carry default color attributes. Export only the exact
# authored pink coat, not the source wild-boar atlas or a second color set.
for layer in list(m.color_attributes):m.color_attributes.remove(layer)
A=m.color_attributes.new(name="PigCoat",type="FLOAT_COLOR",domain="POINT");A.data.foreach_set("color",C.reshape(-1))
m.color_attributes.active_color=A;m.color_attributes.render_color_index=0;m.update()
# Fine tangent-space fur texture: use the verified packed base normal as the
# coarse underlayer, add non-repeating, anisotropic micrograin. No fake texture
# detail claims: these maps are original procedural derivatives, not photo scans.
old=old_normal
ow,oh=old.size;original=np.empty(ow*oh*4,np.float32);old.pixels.foreach_get(original);original=original.reshape(oh,ow,4)
w=h=2048
normal=bpy.data.images.new("Domestic pig fine coat normal",width=w,height=h,alpha=False);normal.colorspace_settings.name="Non-Color"
# Resample the exact coarse input, then add original independent fine-scale detail.
ys=np.linspace(0,oh-1,h);xs=np.linspace(0,ow-1,w)
y0=ys.astype(int);y1=np.minimum(y0+1,oh-1);x0=xs.astype(int);x1=np.minimum(x0+1,ow-1)
fy=(ys-y0).astype(np.float32)[:,None,None];fx=(xs-x0).astype(np.float32)[None,:,None]
arr=(original[y0[:,None],x0[None,:]]*(1-fx)+original[y0[:,None],x1[None,:]]*fx)*(1-fy)+(original[y1[:,None],x0[None,:]]*(1-fx)+original[y1[:,None],x1[None,:]]*fx)*fy
rng=np.random.default_rng(20270153)
# Short, anisotropic random strands rather than a periodic noise tile.
field=rng.normal(0,1,(h,w)).astype(np.float32)
for _ in range(3):field=(field+np.roll(field,1,axis=0)+np.roll(field,-1,axis=0)) / 3
dx=np.roll(field,-1,axis=1)-np.roll(field,1,axis=1);dy=np.roll(field,-1,axis=0)-np.roll(field,1,axis=0)
v=arr[:,:,:3]*2-1;v[:,:,0]+=dx*.062;v[:,:,1]+=dy*.065
v/=np.maximum(np.linalg.norm(v,axis=2,keepdims=True),.0001)
arr[:,:,:3]=np.clip(v*.5+.5,0,1);arr[:,:,3]=1;normal.pixels.foreach_set(arr.reshape(-1))
normal.filepath_raw=str(OUT/"pig_fine_normal.png");normal.file_format="PNG";normal.save();normal.pack()
rough=bpy.data.images.new("Domestic pig fine roughness",width=1024,height=1024,alpha=False);rough.colorspace_settings.name="Non-Color"
q=np.clip(.73+.095*field[::2,::2],.57,.89).astype(np.float32);rgba=np.ones((1024,1024,4),np.float32);rgba[:,:,:3]=q[:,:,None];rough.pixels.foreach_set(rgba.reshape(-1));rough.filepath_raw=str(OUT/"pig_roughness.png");rough.file_format="PNG";rough.save();rough.pack()
# Original material and colour attribute, with a new physically based normal/roughness.
bodymat=o.active_material;bodymat.name="Domestic pig natural skin first person"
nt=bodymat.node_tree;bs=next(n for n in nt.nodes if n.type=="BSDF_PRINCIPLED")
for link in list(bs.inputs["Base Color"].links):nt.links.remove(link)
for node in list(nt.nodes):
 if node.type in ("VERTEX_COLOR","MIX_RGB") or (node.type=="TEX_IMAGE" and node.image and "coat_atlas" in node.image.name.lower()):nt.nodes.remove(node)
colnode=nt.nodes.new("ShaderNodeVertexColor");colnode.layer_name="PigCoat";nt.links.new(colnode.outputs["Color"],bs.inputs["Base Color"])
nmap=next(n for n in nt.nodes if n.type=="NORMAL_MAP");nmap.inputs["Strength"].default_value=.72
for n in nt.nodes:
 if n.type=="TEX_IMAGE" and n.image and "normal" in n.image.name.lower():n.image=normal
rn=nt.nodes.new("ShaderNodeTexImage");rn.name="Fine coat roughness";rn.image=rough;nt.links.new(rn.outputs["Color"],bs.inputs["Roughness"])
bs.inputs["Specular IOR Level"].default_value=.30
# Distinct keratin and moist muzzle surfaces, keeping the rigged mesh unified.
hard=bodymat.copy();hard.name="Domestic pig cloven hoof";hbs=next(n for n in hard.node_tree.nodes if n.type=="BSDF_PRINCIPLED")
for link in list(hbs.inputs["Roughness"].links):hard.node_tree.links.remove(link)
hbs.inputs["Roughness"].default_value=.55
for n in hard.node_tree.nodes:
 if n.type=="NORMAL_MAP":n.inputs["Strength"].default_value=.28
moist=hard.copy();moist.name="Domestic pig moist muzzle";mbs=next(n for n in moist.node_tree.nodes if n.type=="BSDF_PRINCIPLED");mbs.inputs["Roughness"].default_value=.39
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
ok=(cz>.105)&(cy>-.74)&(cy<.61)&(cz<.88)
ok&=(~np.any(keratin[tri]|nose[tri]|head_region[tri],axis=1))
# Exclude thin ears and face; sparse, short bristles only on real skin.
ok&=~((cz>.62)&(cy<-.49))
weight=area*ok;weight/=weight.sum()
sample_count=24000;pick=rng.choice(len(tri),sample_count,replace=True,p=weight)
r1=rng.random(sample_count);r2=rng.random(sample_count);sq=np.sqrt(r1);bary=np.column_stack((1-sq,sq*(1-r2),sq*r2)).astype(np.float32)
ids=tri[pick];roots=(P[ids]*bary[:,:,None]).sum(1)
norm=np.empty(N*3,np.float32);m.vertices.foreach_get("normal",norm);norm=norm.reshape(-1,3)
ns=(norm[ids]*bary[:,:,None]).sum(1);ns/=np.maximum(np.linalg.norm(ns,axis=1,keepdims=True),1e-6)
tangent=np.broadcast_to([0,1,-.24],ns.shape).copy();tangent-=(tangent*ns).sum(1)[:,None]*ns;tangent/=np.maximum(np.linalg.norm(tangent,axis=1,keepdims=True),1e-5)
side=np.cross(ns,tangent);side/=np.maximum(np.linalg.norm(side,axis=1,keepdims=True),1e-5)
length=rng.uniform(.0028,.0085,sample_count)*(1+.10*gauss(roots[:,1],-.28,.25))
# Tiny crossed tapered ribbons, curved along coat direction. No wool-ball geometry.
root=roots+ns*.00028;tip=root+tangent*length[:,None]+ns*(length*.48)[:,None];wide=rng.uniform(.00012,.00021,sample_count)
v0=root-side*wide[:,None];v1=root+side*wide[:,None];v2=tip
v3=root-(ns*.70+tangent*.10)*wide[:,None];v4=root+(ns*.70+tangent*.10)*wide[:,None]
fv=np.stack((v0,v1,v2,v3,v4),axis=1).reshape(-1,3)
ix=np.arange(sample_count,dtype=np.int32)*5
faces=np.stack((np.column_stack((ix,ix+1,ix+2)),np.column_stack((ix+3,ix+4,ix+2))),axis=1).reshape(-1,3)
fm=bpy.data.meshes.new("Short coat micro-strands");fm.from_pydata(fv.tolist(),[],faces.tolist());fm.update()
fo=bpy.data.objects.new(ID+"_FP_MASTER_FUR",fm);scene=bpy.context.scene;scene.collection.objects.link(fo);fo["master_only"]=True
fmats=bpy.data.materials.new("Fine pale domestic pig bristles");fmats.use_nodes=True;fbs=fmats.node_tree.nodes["Principled BSDF"];fbs.inputs["Roughness"].default_value=.82;fbs.inputs["Specular IOR Level"].default_value=.20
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
arm=fo.modifiers.new("Original pig rig","ARMATURE");arm.object=rig
fo.parent=rig
# Both objects retain original rig and exact source actions.
rig.data.pose_position="POSE"
scene.frame_set(1);bpy.context.view_layer.update()
for mate in list(bpy.data.materials):
 if mate.users==0:bpy.data.materials.remove(mate)
for img in list(bpy.data.images):
 if img.users==0 and img.name!="Render Result":bpy.data.images.remove(img)
bpy.ops.file.pack_all();bpy.context.preferences.filepaths.save_version=0
dest=OUT/(ID+"_FP_MASTER.blend");bpy.ops.wm.save_as_mainfile(filepath=str(dest),compress=True)
report={"parent_visual_id":ID,"source_sha256":hashlib.sha256(source.read_bytes()).hexdigest(),"master_body_triangles":len(tri),"master_fur_strands":sample_count,"master_fur_triangles":len(faces),"bones":len(rig.data.bones),"preserved_action_names":sorted(a.name for a in bpy.data.actions),"source_vertex_groups":G,"skin_transfer":"original HQ barycentric field; five connected-mesh smoothing iterations; continuous domestic pig ear-root and literal face-overlay field","source_sculpt_rebuilt":True,"inherited_dorsal_crest_removed":True,"curled_tail_rebuilt_and_weighted":True,"palette_calibration_linear_rgb":[.56,.51,.49],"master_bytes":dest.stat().st_size,"fibre_only_master":True,"status":"authored candidate; rendering, runtime and skin QA required"}
(OUT/"pig_master_receipt.json").write_text(json.dumps(report,indent=2)+"\n");print("PIG_FP_MASTER",json.dumps(report),flush=True)
