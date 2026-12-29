"""Original-ID close-view domestic fox derivative. Preserve the established skeleton and clips."""
import bpy,bmesh,math,json,sys,hashlib
import numpy as np
from pathlib import Path
from mathutils import Vector
from mathutils.bvhtree import BVHTree
ROOT=Path(__file__).resolve().parent
OUT=ROOT/"candidates";OUT.mkdir(exist_ok=True)
ID="FAU-000007"
source=Path(bpy.data.filepath)
assert hashlib.sha256(source.read_bytes()).hexdigest()=="aea2d3237797d3bf2f962fdd883eff48f10667e275ad588150d450f871a5e5dd"
o=bpy.data.objects[ID+"_MASTER"];rig=bpy.data.objects[ID+"_RIG"]
assert len(rig.data.bones)==23 and len(bpy.data.actions)==15
# The old mobile R0 was actually deformation-tested and its low-resolution
# skin field is smoother than the old high-resolution source weights at
# horn tips/ears. Retain the original skeleton and all actions, and transfer
# that tested continuous skin field onto the new high-detail body.
repaired=np.load(ROOT/"repaired_skin.npz",allow_pickle=False)
low_coords=[Vector(v) for v in repaired["xyz"]]
low_tris=[tuple(t) for t in repaired["tris"]]
low_bvh=BVHTree.FromPolygons(low_coords,low_tris,all_triangles=True)
names={g.name:g.index for g in o.vertex_groups};G0=len(names)
low_w=np.zeros((len(low_coords),G0),np.float32)
for idx,name in enumerate(repaired["names"]):
 if str(name) in names:low_w[:,names[str(name)]]=repaired["weights"][:,idx]
assert np.all(low_w.sum(1)>0)
low_w/=low_w.sum(1,keepdims=True)
for obj in list(bpy.context.scene.objects):
 if obj not in (o,rig):bpy.data.objects.remove(obj,do_unlink=True)
rig.data.pose_position="REST"
o.hide_set(False);o.hide_render=False;bpy.context.view_layer.update()
# Actual original source inspection: two 208-vertex angular ear components
# with hard planar inner-face patches. Replace those exact components with
# continuous domed outer ear shells and recessed, graded inner ear surfaces.
# The main welded body and original source file remain unchanged.
mesh=o.data
pts=np.array([v.co for v in mesh.vertices],np.float32);ee=np.array([e.vertices[:] for e in mesh.edges],np.int32)
parent=np.arange(len(pts),dtype=np.int32)
def root_index(i):
 while parent[i]!=i:
  parent[i]=parent[parent[i]];i=parent[i]
 return i
for aa,bb in ee:
 aa=root_index(aa);bb=root_index(bb)
 if aa!=bb:parent[bb]=aa
for i in range(len(parent)):parent[i]=root_index(i)
remove=[]
for r in np.unique(parent):
 ix=np.flatnonzero(parent==r)
 if 180<=len(ix)<=250:
  vv=pts[ix]
  if vv[:,2].min()>.475 and vv[:,2].max()>.605 and vv[:,1].min()>-.49 and vv[:,1].max()<-.39:
   remove.append(ix)
assert len(remove)==2 and all(len(ix)==208 for ix in remove),[(len(ix),pts[ix].min(0),pts[ix].max(0)) for ix in remove]
bm=bmesh.new();bm.from_mesh(mesh);bm.verts.ensure_lookup_table()
bmesh.ops.delete(bm,geom=[bm.verts[int(i)] for ix in remove for i in ix],context="VERTS")
bm.to_mesh(mesh);bm.free();mesh.update()
source_uv=mesh.uv_layers.active.name
ear_objects=[]
for signx in (-1,1):
 NX=13;NT=19;verts=[];faces=[];cols=[];uvs=[]
 # Root extends into skull so ears are supported. Width tapers gently
 # towards the tip, while front center is recessed relative to the rim.
 for front in (True,False):
  for j in range(NT):
   t=j/NT;cx=signx*(.0528+.02904*t);zc=.492+.1344*t;yc=-.443+.014*t+.005*math.sin(math.pi*t)
   width=(.032+.008*math.sin(math.pi*t))*(1-t)**.81+.0018
   for i in range(NX):
    u=-1+2*i/(NX-1)
    x=cx+signx*u*width
    if front:
     y=yc-.010-.006*(abs(u)**2)+.006*math.sin(math.pi*t)*(1-u*u)
    else:
     y=yc+.010*(1-.55*abs(u))-.002*math.sin(math.pi*t)
    verts.append((x,y,zc+.002*math.sin(math.pi*t)*(1-u*u)))
    # A softly graded inner ear, no separate sticker or exposed flat edge.
    orange=np.array([.47,.185,.056]);inner=np.array([.205,.115,.078])
    margin=(1-abs(u))**.64;vertical=max(0,math.sin(math.pi*t))**.58
    blend=(margin*vertical*.82) if front else 0
    col=orange*(1-blend)+inner*blend
    if front:col*=1+.045*math.sin(i*2.23+j*1.3)*vertical
    cols.append((*np.clip(col,.003,.91),1))
    uvs.append(((u*.5+.5)*.42+.04,t*.42+.05))
 # Unique rounded tip vertex per side, avoid collapsing a ring to zero.
 tip=len(verts);verts.append((signx*.08184,-.429,.627));cols.append((.16,.065,.028,1));uvs.append((.25,.475))
 block=NX*NT
 for f in (0,1):
  for j in range(NT-1):
   for i in range(NX-1):
    a=f*block+j*NX+i;face=(a,a+1,a+1+NX,a+NX)
    faces.append(face if f==0 else tuple(reversed(face)))
  for i in range(NX-1):
   a=f*block+(NT-1)*NX+i;face=(a,a+1,tip);faces.append(face if f==0 else tuple(reversed(face)))
 # Join front and back rims and base into an actual closed ear shell.
 for j in range(NT-1):
  a=j*NX;b=(j+1)*NX;faces.append((a,b,block+b,block+a))
  a=j*NX+(NX-1);b=(j+1)*NX+(NX-1);faces.append((a,block+a,block+b,b))
 for i in range(NX-1):faces.append((i,block+i,block+i+1,i+1))
 for i in (0,NX-1):
  a=(NT-1)*NX+i;faces.append((a,block+a,tip) if i==0 else (a,tip,block+a))
 new=bpy.data.meshes.new("Curved red fox ear shell");new.from_pydata(verts,[],faces);new.update()
 new.materials.append(o.active_material);uv=new.uv_layers.new(name=source_uv)
 for poly in new.polygons:
  poly.use_smooth=True
  for li in poly.loop_indices:uv.data[li].uv=uvs[new.loops[li].vertex_index]
 color=new.color_attributes.new(name="FoxCoat",type="FLOAT_COLOR",domain="POINT");color.data.foreach_set("color",np.asarray(cols,np.float32).reshape(-1))
 ob=bpy.data.objects.new("Rebuilt fox natural ear",new);bpy.context.scene.collection.objects.link(ob);ear_objects.append(ob)
bpy.ops.object.select_all(action="DESELECT");o.select_set(True)
for ob in ear_objects:ob.select_set(True)
bpy.context.view_layer.objects.active=o;bpy.ops.object.join();o=bpy.context.object
# Recalculate outside normals after joining the two closed shell components.
bm=bmesh.new();bm.from_mesh(o.data);bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces));bm.to_mesh(o.data);bm.free();o.data.update()
m=o.data;N=len(m.vertices);P=np.empty(N*3,np.float32);m.vertices.foreach_get("co",P);P=P.reshape(-1,3);orig=P.copy()
x,y,z=P.T;ax=np.abs(x)
def smooth(a,b,v):
 t=np.clip((v-a)/(b-a),0,1);return t*t*(3-2*t)
def gauss(v,c,w):return np.exp(-((v-c)/w)**2)
# Species-specific red fox refinement: lean flanks and fine-legged posture,
# broadened neck ruff, softened hard cheek tufts, and a bushy tapered tail.
# All positions are measured in the fox's own source metres, not wolf scale.
torso=smooth(.04,.068,ax)*smooth(.20,.27,z)*smooth(.47,.38,z)*smooth(-.24,-.12,y)*smooth(.31,.22,y)
P[:,0]-=np.sign(x)*.007*torso*gauss(y,.10,.16)
shoulder=gauss(y,-.20,.105)*gauss(z,.34,.09)*smooth(.04,.08,ax)
P[:,0]+=np.sign(x)*.0035*shoulder
haunch=gauss(y,.225,.12)*gauss(z,.35,.09)*smooth(.04,.075,ax)
P[:,0]-=np.sign(x)*.0035*haunch
cheek=gauss(ax,.066,.040)*gauss(y,-.423,.061)*gauss(z,.421,.056)
P[:,0]-=np.sign(x)*.004*cheek
snout=smooth(-.52,-.63,y)*gauss(z,.439,.051)
P[:,0]-=x*.032*snout
eye=gauss(ax,.052,.022)*gauss(y,-.511,.025)*gauss(z,.476,.026)
P[:,0]-=np.sign(x)*.0018*eye
brow=gauss(ax,.054,.033)*gauss(y,-.506,.039)*gauss(z,.498,.019)
P[:,2]-=.0037*brow;P[:,0]-=np.sign(x)*.0021*brow
nose_shape=gauss(y,-.640,.018)*gauss(z,.442,.023)*gauss(ax,0,.020)
P[:,1]+=.0023*nose_shape;P[:,2]-=(z-.442)*.07*nose_shape
# Correct subtle tail lumps using centerline derived from the actual tail
# bones; never copy the wolf's long-body measurements.
tx=np.interp(y,[.33,.576,.744,.871],[0,.018,.079,.167])
tz=np.interp(y,[.33,.576,.744,.871],[.33,.194,.158,.211])
tail=smooth(.34,.43,y)*smooth(.875,.79,y)
radial=1+.038*gauss(y,.61,.14)*tail
P[:,0]=tx+(P[:,0]-tx)*radial;P[:,2]=tz+(P[:,2]-tz)*radial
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
ea0=np.array([.0528,-.44,.5016]);ea1=np.array([.08184,-.429,.627]);ev=ea1-ea0
t=np.clip(((Q-ea0)*ev).sum(1)/(ev*ev).sum(),0,1);dist=np.linalg.norm(Q-(ea0+t[:,None]*ev),axis=1)
env=smooth(.027,.047,absx)*smooth(.066,.026,dist)*smooth(.469,.522,orig[:,2])*smooth(-.56,-.46,orig[:,1])*smooth(-.30,-.41,orig[:,1])
Wnew[:,names["earL"]]=0;Wnew[:,names["earR"]]=0
gate=np.maximum(smooth(-.27,-.42,orig[:,1]),smooth(.40,.51,orig[:,2])*smooth(-.22,-.38,orig[:,1]))
Wnew[:,names["head"]]*=gate
total=Wnew.sum(1);empty=total<1e-7;Wnew[empty,names["neck"]]=1;Wnew/=np.maximum(Wnew.sum(1,keepdims=True),1e-8)
f=smooth(.044,.086,absx);target=np.zeros_like(Wnew);target[:,names["head"]]=1-f
target[orig[:,0]>=0,names["earL"]]=f[orig[:,0]>=0];target[orig[:,0]<0,names["earR"]]=f[orig[:,0]<0]
Wnew=Wnew*(1-env[:,None])+target*env[:,None]
face=smooth(-.455,-.585,orig[:,1])*smooth(.315,.385,orig[:,2])*smooth(.55,.49,orig[:,2])
Wnew*=1-face[:,None];Wnew[:,names["head"]]+=face
i4=np.argsort(Wnew,axis=1)[:,-4:];w4=np.take_along_axis(Wnew,i4,axis=1);w4/=np.maximum(w4.sum(1,keepdims=True),1e-9)
q4=np.rint(w4*1000).astype(np.int32);q4[np.arange(N),np.argmax(w4,axis=1)]+=1000-q4.sum(1)
assert np.all(q4>=0) and np.all(q4.sum(1)==1000)
for g in o.vertex_groups:g.remove(list(range(N)))
for gi in range(G0):
 rows,slots=np.where(i4==gi);vals=q4[rows,slots]
 for wt in np.unique(vals):
  if wt:o.vertex_groups[gi].add(rows[vals==wt].tolist(),float(wt)/1000,"REPLACE")
# Retain the original orange-red upper coat, cream throat/white tail
# tip and dark lower limbs. Warm/cool directional variation preserves
# inherited source colour boundaries without imposing a different morph.
A=m.color_attributes["FoxCoat"];C=np.empty(N*4,np.float32);A.data.foreach_get("color",C);C=C.reshape(-1,4)
base=C[:,:3].copy();x,y,z=P.T;ax=np.abs(x)
dorsal=gauss(ax,0,.047)*smooth(.36,.44,z)*smooth(-.28,-.12,y)*smooth(.34,.24,y)
ventral=smooth(.29,.18,z)*smooth(-.28,-.16,y)*smooth(.29,.20,y)
mottle=.028*np.sin(x*91+y*67+z*112)+.017*np.sin(x*149-y*124+z*177)
tone=np.clip(1-.105*dorsal+.047*ventral+mottle,.86,1.10);base*=tone[:,None]
keratin=(z<.012);nose=(y<-.633)&(z>.39)&(z<.48)
eye_mask=(absx>.036)&(y>-.535)&(y<-.490)&(z>.449)&(z<.499)&(C[:,0]<.14)
base[keratin|nose|eye_mask]=C[keratin|nose|eye_mask,:3]
whiskers=(absx>.017)&(absx<.057)&(y<-.583)&(y>-.639)&(z>.407)&(z<.445)&(C[:,0]>.54)&(C[:,1]>.24)&(C[:,2]<.16)
base[whiskers]=np.array([.205,.172,.125])
C[:,:3]=np.clip(base,.002,.94);A.data.foreach_set("color",C.reshape(-1));m.update()
# Fine tangent-space fur texture: use the verified packed base normal as the
# coarse underlayer, add non-repeating, anisotropic micrograin. No fake texture
# detail claims: these maps are original procedural derivatives, not photo scans.
old=bpy.data.images["fox_coat_normal"]
ow,oh=old.size;original=np.empty(ow*oh*4,np.float32);old.pixels.foreach_get(original);original=original.reshape(oh,ow,4)
w=h=2048
normal=bpy.data.images.new("Red fox fine coat normal",width=w,height=h,alpha=False);normal.colorspace_settings.name="Non-Color"
# Resample the exact coarse input, then add original independent fine-scale detail.
ys=np.linspace(0,oh-1,h);xs=np.linspace(0,ow-1,w)
y0=ys.astype(int);y1=np.minimum(y0+1,oh-1);x0=xs.astype(int);x1=np.minimum(x0+1,ow-1)
fy=(ys-y0).astype(np.float32)[:,None,None];fx=(xs-x0).astype(np.float32)[None,:,None]
arr=(original[y0[:,None],x0[None,:]]*(1-fx)+original[y0[:,None],x1[None,:]]*fx)*(1-fy)+(original[y1[:,None],x0[None,:]]*(1-fx)+original[y1[:,None],x1[None,:]]*fx)*fy
rng=np.random.default_rng(20270107)
# Short, anisotropic random strands rather than a periodic noise tile.
field=rng.normal(0,1,(h,w)).astype(np.float32)
for _ in range(3):field=(field+np.roll(field,1,axis=0)+np.roll(field,-1,axis=0)) / 3
dx=np.roll(field,-1,axis=1)-np.roll(field,1,axis=1);dy=np.roll(field,-1,axis=0)-np.roll(field,1,axis=0)
# The original atlas has visibly repetitive corduroy-like ridges. Attenuate
# that coarse tangent pattern and blend in independent directional micrograin.
v=arr[:,:,:3]*2-1;v[:,:,:2]*=.27;v[:,:,2]=np.maximum(v[:,:,2],.85)
v[:,:,0]+=dx*.23;v[:,:,1]+=dy*.086
v/=np.maximum(np.linalg.norm(v,axis=2,keepdims=True),.0001)
arr[:,:,:3]=np.clip(v*.5+.5,0,1);arr[:,:,3]=1;normal.pixels.foreach_set(arr.reshape(-1))
normal.filepath_raw=str(OUT/"draft_fox_fine_normal.png");normal.file_format="PNG";normal.save();normal.pack()
rough=bpy.data.images.new("Red fox fine roughness",width=1024,height=1024,alpha=False);rough.colorspace_settings.name="Non-Color"
q=np.clip(.75+.10*field[::2,::2],.58,.91).astype(np.float32);rgba=np.ones((1024,1024,4),np.float32);rgba[:,:,:3]=q[:,:,None];rough.pixels.foreach_set(rgba.reshape(-1));rough.filepath_raw=str(OUT/"draft_fox_roughness.png");rough.file_format="PNG";rough.save();rough.pack()
# Original material and colour attribute, with a new physically based normal/roughness.
bodymat=o.active_material;bodymat.name="Red fox natural coat first person"
nt=bodymat.node_tree;bs=next(n for n in nt.nodes if n.type=="BSDF_PRINCIPLED")
# Source material has direct FoxCoat vertex color. Remove unused legacy
# atlas node so no later exporter can multiply the orange coat twice.
for link in list(bs.inputs["Base Color"].links):nt.links.remove(link)
for node in list(nt.nodes):
 if node.type=="TEX_IMAGE" and node.image and "coat_atlas" in node.image.name.lower():nt.nodes.remove(node)
color_node=next(n for n in nt.nodes if n.type=="VERTEX_COLOR")
color_node.layer_name="FoxCoat";nt.links.new(color_node.outputs["Color"],bs.inputs["Base Color"])
for layer in list(m.color_attributes):
 if layer.name!="FoxCoat":m.color_attributes.remove(layer)
m.color_attributes.active_color=A;m.color_attributes.render_color_index=0
nmap=next(n for n in nt.nodes if n.type=="NORMAL_MAP");nmap.inputs["Strength"].default_value=.72
for n in nt.nodes:
 if n.type=="TEX_IMAGE" and n.image and "normal" in n.image.name.lower():n.image=normal
rn=nt.nodes.new("ShaderNodeTexImage");rn.name="Fine coat roughness";rn.image=rough;nt.links.new(rn.outputs["Color"],bs.inputs["Roughness"])
bs.inputs["Specular IOR Level"].default_value=.30
# Distinct keratin and moist muzzle surfaces, keeping the rigged mesh unified.
hard=bodymat.copy();hard.name="Red fox hoof and paw pads and claws";hbs=next(n for n in hard.node_tree.nodes if n.type=="BSDF_PRINCIPLED")
for link in list(hbs.inputs["Roughness"].links):hard.node_tree.links.remove(link)
hbs.inputs["Roughness"].default_value=.55
for n in hard.node_tree.nodes:
 if n.type=="NORMAL_MAP":n.inputs["Strength"].default_value=.28
moist=hard.copy();moist.name="Red fox moist muzzle";mbs=next(n for n in moist.node_tree.nodes if n.type=="BSDF_PRINCIPLED");mbs.inputs["Roughness"].default_value=.39
ocular=moist.copy();ocular.name="Canid wet eye";ebs=next(n for n in ocular.node_tree.nodes if n.type=="BSDF_PRINCIPLED");ebs.inputs["Roughness"].default_value=.23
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
ok=(cz>.056)&(cy>-.60)&(cy<.89)&(cz<.625)
ok&=(~np.any(keratin[tri]|nose[tri]|eye_mask[tri],axis=1))
ok&=~((cz>.50)&(cy<-.37))
weight=area*ok;weight/=weight.sum()
sample_count=36000
long_face=((cy>-.45)&(cy<-.21)&(cz>.27))|((cy>.36)&(cz>.07))
lw=weight*long_face;assert lw.sum()>0;lw/=lw.sum()
earfaces=(cz>.494)&(cz<.624)&(cy>-.485)&(cy<-.385)&(np.abs(cx)>.013)&(np.abs(cx)<.108)
ew=area*earfaces;assert ew.sum()>0;ew/=ew.sum()
pick=np.concatenate((rng.choice(len(tri),18500,replace=True,p=weight),rng.choice(len(tri),14000,replace=True,p=lw),rng.choice(len(tri),3500,replace=True,p=ew)))
r1=rng.random(sample_count);r2=rng.random(sample_count);sq=np.sqrt(r1);bary=np.column_stack((1-sq,sq*(1-r2),sq*r2)).astype(np.float32)
ids=tri[pick];roots=(P[ids]*bary[:,:,None]).sum(1)
norm=np.empty(N*3,np.float32);m.vertices.foreach_get("normal",norm);norm=norm.reshape(-1,3)
ns=(norm[ids]*bary[:,:,None]).sum(1);ns/=np.maximum(np.linalg.norm(ns,axis=1,keepdims=True),1e-6)
longhair=((roots[:,1]>-.45)&(roots[:,1]<-.21)&(roots[:,2]>.27))|((roots[:,1]>.36)&(roots[:,2]>.07))
earhair=(roots[:,2]>.494)&(roots[:,2]<.624)&(roots[:,1]>-.485)&(roots[:,1]<-.385)&(np.abs(roots[:,0])>.013)&(np.abs(roots[:,0])<.108)
longhair=longhair|earhair
tailhair=(roots[:,1]>.36)&longhair
tangent=np.broadcast_to([0,1,-.20],ns.shape).copy();tangent[longhair]=[.02,.86,-.32]
tangent[tailhair]=[.21,1,-.25];tangent[tailhair&(roots[:,1]>.70)]=[.50,1,.25]
tangent[earhair]=np.column_stack((np.sign(roots[earhair,0])*.18,np.full(int(earhair.sum()),.12),np.ones(int(earhair.sum()))))
tangent-=(tangent*ns).sum(1)[:,None]*ns;tangent/=np.maximum(np.linalg.norm(tangent,axis=1,keepdims=True),1e-5)
side=np.cross(ns,tangent);side/=np.maximum(np.linalg.norm(side,axis=1,keepdims=True),1e-5)
length=rng.uniform(.0035,.0095,sample_count);length[longhair]=rng.uniform(.012,.030,sample_count)[longhair]
length[tailhair]=rng.uniform(.018,.044,sample_count)[tailhair];length[earhair]=rng.uniform(.004,.011,sample_count)[earhair]
# Tiny crossed tapered ribbons, curved along coat direction. No wool-ball geometry.
root=roots+ns*.00028;tip=root+tangent*length[:,None]+ns*(length*.48)[:,None];wide=rng.uniform(.00009,.00023,sample_count)
v0=root-side*wide[:,None];v1=root+side*wide[:,None];v2=tip
v3=root-(ns*.70+tangent*.10)*wide[:,None];v4=root+(ns*.70+tangent*.10)*wide[:,None]
fv=np.stack((v0,v1,v2,v3,v4),axis=1).reshape(-1,3)
ix=np.arange(sample_count,dtype=np.int32)*5
faces=np.stack((np.column_stack((ix,ix+1,ix+2)),np.column_stack((ix+3,ix+4,ix+2))),axis=1).reshape(-1,3)
fm=bpy.data.meshes.new("Short coat micro-strands");fm.from_pydata(fv.tolist(),[],faces.tolist());fm.update()
fo=bpy.data.objects.new(ID+"_FP_MASTER_FUR",fm);scene=bpy.context.scene;scene.collection.objects.link(fo);fo["master_only"]=True;fo["longhair_strands_json"]=json.dumps(np.flatnonzero(longhair).tolist())
fmats=bpy.data.materials.new("Natural warm coat fibre");fmats.use_nodes=True;fbs=fmats.node_tree.nodes["Principled BSDF"];fbs.inputs["Roughness"].default_value=.82;fbs.inputs["Specular IOR Level"].default_value=.20
fc=fm.color_attributes.new(name="FibreColor",type="FLOAT_COLOR",domain="POINT");hairc=(C[ids]*bary[:,:,None]).sum(1);hairc[:,:3]*=rng.uniform(.69,1.13,sample_count)[:,None]
inner_ear_fur=earhair&(roots[:,1]<-.438)&(roots[:,2]>.515)
hairc[inner_ear_fur,:3]=.72*hairc[inner_ear_fur,:3]+.28*np.array([.39,.27,.19])[None,:]
hairc[:,:3]=np.clip(hairc[:,:3],.002,.94);hairc[:,3]=1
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
arm=fo.modifiers.new("Original fox rig","ARMATURE");arm.object=rig
fo.parent=rig
# Both objects retain original rig and exact source actions.
rig.data.pose_position="POSE"
scene.frame_set(1);bpy.context.view_layer.update()
bpy.ops.file.pack_all();bpy.context.preferences.filepaths.save_version=0
dest=OUT/(ID+"_FP_MASTER.blend");bpy.ops.wm.save_as_mainfile(filepath=str(dest),compress=True)
report={"parent_visual_id":ID,"source_sha256":hashlib.sha256(source.read_bytes()).hexdigest(),"master_body_triangles":len(tri),"master_fur_strands":sample_count,"master_longhair_strands":int(longhair.sum()),"master_fur_triangles":len(faces),"bones":len(rig.data.bones),"preserved_action_names":sorted(a.name for a in bpy.data.actions),"source_vertex_groups":G,"skin_transfer":"existing repaired HQ barycentric skin field; four connected-mesh smoothing iterations; continuous canid ear/skull, original skeleton and actions","rebuilt_ear_components":2,"sampled_ear_fibres":int(earhair.sum()),"max_body_displacement_m":float(np.linalg.norm(P-orig,axis=1).max()),"master_bytes":dest.stat().st_size,"dense_groom_master_only":True,"runtime_ruff_policy":"1000 R0 and 200 R1 weighted neck ruff and tail fibres; R2 none","status":"authored candidate; rendering, runtime and skin QA required"}
(OUT/"fox_master_receipt.json").write_text(json.dumps(report,indent=2)+"\n");print("FOX_FP_MASTER",json.dumps(report),flush=True)
