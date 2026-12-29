"""Independent original-ID mobile-oriented cat LODs from actual detailed master."""
import bpy,bmesh,sys,json,numpy as np,math,hashlib,struct
from pathlib import Path
from mathutils.kdtree import KDTree
ROOT=Path(__file__).resolve().parent;OUT=ROOT/"candidates";ID="PAN-000050";tier=sys.argv[sys.argv.index("--")+1]
cap={"R0":16000,"R1":5200,"R2":1000}[tier];texcap={"R0":2048,"R1":1024,"R2":512}[tier]
o=bpy.data.objects[ID+"_FP_BODY_MASTER"];rig=bpy.data.objects[ID+"_RIG"]
groom=bpy.data.objects[ID+"_FP_MASTER_FUR"];gcount={"R0":700,"R1":140,"R2":0}[tier]
if gcount:
 source_ids=json.loads(groom["longhair_strands_json"]);keep=set(source_ids[i] for i in np.linspace(0,len(source_ids)-1,gcount,dtype=int));assert len(keep)==gcount
 # Widen sub-pixel source ribbons slightly in the mobile mane subset so the
 # texture-free silhouette remains visible without adding excessive strands.
 width_multiplier=2.4 if tier=="R0" else 3.0
 for strand in keep:
  i=strand*5;vs=groom.data.vertices
  centre=(vs[i].co+vs[i+1].co)*.5
  for offset in (0,1,3,4):vs[i+offset].co=centre+(vs[i+offset].co-centre)*width_multiplier
 bm=bmesh.new();bm.from_mesh(groom.data);bm.verts.ensure_lookup_table()
 gone=[v for v in bm.verts if v.index//5 not in keep]
 bmesh.ops.delete(bm,geom=gone,context="VERTS");bm.to_mesh(groom.data);bm.free();groom.data.update()
 groom.name=ID+"_FP_"+tier+"_RUFF";groom["master_only"]=False
else:bpy.data.objects.remove(groom,do_unlink=True);groom=None
for ob in list(bpy.context.scene.objects):
 if ob not in (o,rig,groom):bpy.data.objects.remove(ob,do_unlink=True)
rig.data.pose_position="REST";o.hide_set(False);o.hide_render=False
# Save nearest source weight fallback; most vertices preserve interpolated groups.
src=o.data;groups=len(o.vertex_groups);W=np.zeros((len(src.vertices),groups),np.float32)
source_color=np.array([c.color[:] for c in src.color_attributes["LeopardCoat"].data],np.float32)
tree=KDTree(len(src.vertices))
for v in src.vertices:
 tree.insert(v.co,v.index)
 for g in v.groups:W[v.index,g.group]=g.weight
tree.balance();assert np.all(W.sum(1)>0)
# Decimate entirely in rest space, then restore original armature modifier.
arm=next(m for m in o.modifiers if m.type=="ARMATURE");vol=arm.use_deform_preserve_volume;o.modifiers.remove(arm)
bpy.ops.object.select_all(action="DESELECT");o.select_set(True);bpy.context.view_layer.objects.active=o
o.data.calc_loop_triangles();before=len(o.data.loop_triangles)
d=o.modifiers.new("First person bounded LOD","DECIMATE");d.ratio=(cap-2*gcount)*.96/before;d.use_collapse_triangulate=True
bpy.ops.object.modifier_apply(modifier=d.name)
bm=bmesh.new();bm.from_mesh(o.data);bmesh.ops.triangulate(bm,faces=list(bm.faces))
dead=[f for f in bm.faces if f.calc_area()<1e-9]
if dead:bmesh.ops.delete(bm,geom=dead,context="FACES_ONLY")
loose=[v for v in bm.verts if not v.link_faces]
if loose:bmesh.ops.delete(bm,geom=loose,context="VERTS")
bm.to_mesh(o.data);bm.free();o.data.update();o.data.calc_loop_triangles()
# Recheck post-float collapsed triangles; vertices surviving only through a
# vanished face are removed, preventing invalid bounds or skin references.
bad=set()
for t in o.data.loop_triangles:
 a,b,c=(o.data.vertices[i].co for i in t.vertices)
 if (b-a).cross(c-a).length_squared<1e-18:bad.add(t.polygon_index)
if bad:
 bm=bmesh.new();bm.from_mesh(o.data);bm.faces.ensure_lookup_table();bmesh.ops.delete(bm,geom=[bm.faces[i] for i in sorted(bad)],context="FACES_ONLY")
 free=[v for v in bm.verts if not v.link_faces]
 if free:bmesh.ops.delete(bm,geom=free,context="VERTS")
 bm.to_mesh(o.data);bm.free();o.data.update()
# Validate Blender's mesh topology before export; the glTF exporter otherwise
# repairs invalid polygon data internally, making 113 R1 faces disappear.
before_validation=len(o.data.polygons)
repair=o.data.validate(verbose=True,clean_customdata=False)
o.data.update();o.data.calc_loop_triangles()
invalid=before_validation-len(o.data.polygons)
print("MESH_VALIDATE",tier,repair,before_validation,len(o.data.polygons),flush=True)
assert not o.data.validate(verbose=False,clean_customdata=False)
assert all(0<=t.material_index<len(o.data.materials) for t in o.data.loop_triangles)
tri=len(o.data.loop_triangles);assert 0<tri+2*gcount<=cap
assert o.data.uv_layers.active and o.data.color_attributes.get("LeopardCoat")
# The existing UV atlas has overlapping islands. Collapse modifier also
# washes out vertex color, so bake a NEW non-overlapping coat atlas on the
# final triangulated runtime surface. Each triangle owns a padded tile and
# nearest actual high-density authored color samples; original UVs are kept
# for normal and roughness. This never invents missing skin or texture data.
mesh=o.data;mesh.calc_loop_triangles()
old_uv=mesh.uv_layers.active.name
coat_uv=mesh.uv_layers.new(name="ExactCoatUV")
size=texcap
grid=math.ceil(math.sqrt(len(mesh.loop_triangles)));tile=size//grid
assert tile>=8 and grid*tile<=size,(tier,tile,grid)
margin=max(2,tile//8);span=tile-2*margin-1;assert span>=3
Y,X=np.indices((tile,tile),dtype=np.float32)
u=(X-margin)/span;v=(Y-margin)/span
bary=np.stack((1-u-v,u,v),axis=-1).reshape(-1,3)
bary=np.maximum(bary,0);bary/=bary.sum(1,keepdims=True)
# Actual linear vertex color fields from source; transparent gutters not used.
atlas=np.zeros((size,size,4),np.float32);atlas[:,:,3]=1
xyz=np.array([v.co[:] for v in mesh.vertices],np.float32)
for ti,t in enumerate(mesh.loop_triangles):
 tx=(ti%grid)*tile;ty=(ti//grid)*tile
 P=xyz[list(t.vertices)];samples=bary@P
 # Thin ears have two nearly adjacent surfaces. For this region use
 # per-face interpolated source samples rather than alternating per-texel
 # nearest surfaces, which produced false ear striping.
 center=P.mean(0)
 if center[2]>.330 and center[1]<-.235:
  nearest=[tree.find(co)[1] for co in P]
  values=bary@source_color[nearest]
 else:
  nearest=np.fromiter((tree.find(co)[1] for co in samples),dtype=np.int32,count=len(samples))
  values=source_color[nearest]
 atlas[ty:ty+tile,tx:tx+tile]=values.reshape(tile,tile,4)
 for li,(du,dv) in zip(t.loops,[(margin,margin),(margin+span,margin),(margin,margin+span)]):
  coat_uv.data[li].uv=((tx+du+.5)/size,(ty+dv+.5)/size)
# Blender vertex colors are linear. Write explicit IEC sRGB encoding before
# loading the PNG, avoiding darker/double-gamma runtime coat.
from PIL import Image
lin=np.clip(atlas[:,:,:3],0,1)
srgb=np.where(lin<=.0031308,12.92*lin,1.055*np.power(lin,1/2.4)-.055)
atlas_path=OUT/("exact_runtime_coat_"+tier+".png")
# Image rows are top-down while Blender UV/image coordinates start bottom-up.
Image.fromarray(np.rint(srgb[::-1]*255).astype(np.uint8),"RGB").save(atlas_path,optimize=True)
atlas_im=bpy.data.images.load(str(atlas_path),check_existing=False)
atlas_im.name="Cat exact runtime coat "+tier;atlas_im.colorspace_settings.name="sRGB";atlas_im.pack()
for mat in o.data.materials:
 nt=mat.node_tree;bs=next(n for n in nt.nodes if n.type=="BSDF_PRINCIPLED")
 # Explicit original UV for pre-existing normal/roughness maps.
 uv0=nt.nodes.new("ShaderNodeUVMap");uv0.uv_map=old_uv
 for node in nt.nodes:
  if node.type=="TEX_IMAGE" and node.image:nt.links.new(uv0.outputs["UV"],node.inputs["Vector"])
 uv1=nt.nodes.new("ShaderNodeUVMap");uv1.uv_map=coat_uv.name
 color=nt.nodes.new("ShaderNodeTexImage");color.name="Exact runtime coat";color.image=atlas_im
 nt.links.new(uv1.outputs["UV"],color.inputs["Vector"])
 for link in list(bs.inputs["Base Color"].links):nt.links.remove(link)
 nt.links.new(color.outputs["Color"],bs.inputs["Base Color"])
# Remove color layers on the textured body only. Blender can export unused
# vertex color layers even when the shader link was removed, which would
# multiply the baked atlas again. Groom remains a separate vertex-color mesh.
for ca in list(mesh.color_attributes):mesh.color_attributes.remove(ca)
for mat in o.data.materials:
 for node in list(mat.node_tree.nodes):
  if node.type=="VERTEX_COLOR":mat.node_tree.nodes.remove(node)
print("CAT_COAT_ATLAS",tier,size,grid,tile,len(mesh.loop_triangles),flush=True)
# Normalize finite skin weights to four influences and preserve exact joint names.
n=len(o.data.vertices);weights=np.zeros((n,groups),np.float32);fallback=0
for v in o.data.vertices:
 for g in v.groups:weights[v.index,g.group]=g.weight
 if not np.isfinite(weights[v.index]).all() or weights[v.index].sum()<1e-8:
  _,i,_=tree.find(v.co);weights[v.index]=W[i];fallback+=1
idx=np.argsort(weights,axis=1)[:,-4:];val=np.take_along_axis(weights,idx,axis=1);val/=np.maximum(val.sum(1,keepdims=True),1e-9)
q=np.rint(val*1000).astype(np.int32);q[np.arange(n),np.argmax(val,axis=1)]+=1000-q.sum(1)
assert np.all(q>=0) and np.all(q.sum(1)==1000)
allv=list(range(n))
for g in o.vertex_groups:g.remove(allv)
for gi in range(groups):
 a,b=np.where(idx==gi);values=q[a,b]
 for k in np.unique(values):
  if k>0:o.vertex_groups[gi].add(a[values==k].tolist(),float(k)/1000,"REPLACE")
arm=o.modifiers.new("Original cat skinning","ARMATURE");arm.object=rig;arm.use_deform_preserve_volume=vol
# Downsample exact packed normal and roughness maps, respecting vector normalization.
replaced={}
for mat in o.data.materials:
 if not mat or not mat.use_nodes:continue
 for node in mat.node_tree.nodes:
  if node.type!="TEX_IMAGE" or not node.image:continue
  old=node.image
  if "cat_coat_atlas" in old.name:
   # Original unconnected atlas is authoring-only.
   if not any(link.from_node==node for link in mat.node_tree.links):continue
  if max(old.size)<=texcap:continue
  if old.name in replaced:node.image=replaced[old.name];continue
  w,h=old.size;buf=np.empty(w*h*4,np.float32);old.pixels.foreach_get(buf);buf=buf.reshape(h,w,4)
  # all source images power-of-two, use area averaging (not nearest-neighbour)
  factor=max(1,w//texcap);nw=w//factor;nh=h//factor
  buf=buf.reshape(nh,factor,nw,factor,4).mean((1,3))
  if "normal" in old.name.lower():
   v=buf[:,:,:3]*2-1;v/=np.maximum(np.linalg.norm(v,axis=2,keepdims=True),1e-7);buf[:,:,:3]=v*.5+.5
  new=bpy.data.images.new(old.name+" "+tier,width=nw,height=nh,alpha=False);new.colorspace_settings.name=old.colorspace_settings.name;new.pixels.foreach_set(buf.astype(np.float32).reshape(-1))
  new.filepath_raw=str(OUT/("map_"+tier+"_"+str(len(replaced))+".png"));new.file_format="PNG";new.save();new.pack();replaced[old.name]=new;node.image=new
o.name=ID+"_FP_"+tier;o["canonical_visual_id"]=ID;o["tier"]=tier
# NLA export mirrors the tested original exporter. Rest master is not replaced.
rig.data.pose_position="POSE"
for t in rig.animation_data.nla_tracks:t.mute=False
rig.hide_set(False);rig.select_set(True);o.select_set(True)
if groom:groom.hide_set(False);groom.hide_render=False;groom.select_set(True)
bpy.context.view_layer.objects.active=rig
p=OUT/(o.name+".glb")
bpy.ops.export_scene.gltf(filepath=str(p),export_format="GLB",use_selection=True,export_yup=True,export_texcoords=True,export_normals=True,export_materials="EXPORT",export_animations=True,export_animation_mode="NLA_TRACKS",export_skins=True,export_vertex_color="MATERIAL",export_cameras=False,export_extras=True)
# glTF export may discard a handful of invisible collapsed/duplicate triangles
# after packing vertex attributes. Record the independently measured binary count,
# and fail if the export diverges materially from the cleaned source geometry.
raw=p.read_bytes();jsize=struct.unpack_from("<I",raw,12)[0];gltf=json.loads(raw[20:20+jsize]);exported=sum(gltf["accessors"][pr["indices"]]["count"]//3 for me in gltf["meshes"] for pr in me["primitives"])
pre=tri+2*gcount
assert 0<exported<=pre<=cap and pre-exported<=16,(tier,pre,exported)
rec={"id":ID,"tier":tier,"triangles":exported,"pre_export_triangles":pre,"exporter_removed_triangles":pre-exported,"removed_invalid_topology_faces":invalid,"runtime_ruff_strands":gcount,"cap":cap,"texture_cap":texcap,"bytes":p.stat().st_size,"source_triangles":before,"weight_fallback_vertices":fallback,"body_vertices":n,"expected_clips":15,"expected_bones":23,"source_armature":"original PAN-000050_RIG"}
(p.with_suffix(".json")).write_text(json.dumps(rec,indent=2)+"\n");print("CAT_FP_GLB",json.dumps(rec),flush=True)
