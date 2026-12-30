"""Independent original-ID mobile-oriented rhino LODs from actual detailed master."""
import bpy,bmesh,sys,json,numpy as np,math,hashlib,struct
from pathlib import Path
from mathutils.kdtree import KDTree
ROOT=Path(__file__).resolve().parent;OUT=ROOT/"candidates";ID="FAU-000019";tier=sys.argv[sys.argv.index("--")+1]
cap={"R0":23000,"R1":7000,"R2":1700}[tier];texcap={"R0":1024,"R1":512,"R2":256}[tier]
o=bpy.data.objects[ID+"_FP_MASTER"];rig=bpy.data.objects[ID+"_RIG"]
for ob in list(bpy.context.scene.objects):
 if ob not in (o,rig):bpy.data.objects.remove(ob,do_unlink=True)
rig.data.pose_position="REST";o.hide_set(False);o.hide_render=False
# Save nearest source weight fallback; most vertices preserve interpolated groups.
src=o.data;groups=len(o.vertex_groups);W=np.zeros((len(src.vertices),groups),np.float32)
tree=KDTree(len(src.vertices))
for v in src.vertices:
 tree.insert(v.co,v.index)
 for g in v.groups:W[v.index,g.group]=g.weight
tree.balance();assert np.all(W.sum(1)>0)
# Decimate entirely in rest space, then restore original armature modifier.
arm=next(m for m in o.modifiers if m.type=="ARMATURE");vol=arm.use_deform_preserve_volume;o.modifiers.remove(arm)
bpy.ops.object.select_all(action="DESELECT");o.select_set(True);bpy.context.view_layer.objects.active=o
o.data.calc_loop_triangles();before=len(o.data.loop_triangles)
# Preserve all 12 anatomical components, especially eyes, nostril tips,
# nails and tusks, rather than spending the entire budget on the torso.
bpy.ops.object.mode_set(mode="EDIT");bpy.ops.mesh.select_all(action="SELECT");bpy.ops.mesh.separate(type="LOOSE");bpy.ops.object.mode_set(mode="OBJECT")
parts=[ob for ob in bpy.context.selected_objects if ob.type=="MESH"]
assert len(parts)==12,len(parts)
limits={"R0":{104194:19400,830:180,784:160,478:120,362:90,60:75,8:12},"R1":{104194:5500,830:80,784:65,478:45,362:35,60:30,8:12},"R2":{104194:1040,830:22,784:22,478:16,362:12,60:14,8:12}}[tier]
for part in parts:
 bpy.ops.object.select_all(action="DESELECT");part.select_set(True);bpy.context.view_layer.objects.active=part
 part.data.calc_loop_triangles();ntri=len(part.data.loop_triangles);budget=limits[len(part.data.vertices)]
 d=part.modifiers.new("Component LOD","DECIMATE");d.ratio=min(1,budget/ntri);d.use_collapse_triangulate=True
 bpy.ops.object.modifier_apply(modifier=d.name)
bpy.ops.object.select_all(action="DESELECT")
for part in parts:part.select_set(True)
bpy.context.view_layer.objects.active=o;bpy.ops.object.join()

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
tri=len(o.data.loop_triangles);o.data.calc_loop_triangles();tri=len(o.data.loop_triangles);assert 0<tri<=cap
assert o.data.uv_layers.active and o.data.color_attributes.get("RhinocerosCoat")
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
arm=o.modifiers.new("Original rhino skinning","ARMATURE");arm.object=rig;arm.use_deform_preserve_volume=vol
# Downsample exact packed normal and roughness maps, respecting vector normalization.
replaced={}
for mat in o.data.materials:
 if not mat or not mat.use_nodes:continue
 for node in mat.node_tree.nodes:
  if node.type!="TEX_IMAGE" or not node.image:continue
  old=node.image
  if "rhino_coat_atlas" in old.name:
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
assert len(rig.animation_data.nla_tracks)==15
for t in rig.animation_data.nla_tracks:t.mute=False
rig.hide_set(False);rig.select_set(True);o.select_set(True);bpy.context.view_layer.objects.active=rig
p=OUT/(o.name+".glb")
bpy.ops.export_scene.gltf(filepath=str(p),export_format="GLB",use_selection=True,export_yup=True,export_texcoords=True,export_normals=True,export_materials="EXPORT",export_animations=True,export_animation_mode="NLA_TRACKS",export_skins=True,export_vertex_color="MATERIAL",export_cameras=False,export_extras=True)
# glTF export may discard a handful of invisible collapsed/duplicate triangles
# after packing vertex attributes. Record the independently measured binary count,
# and fail if the export diverges materially from the cleaned source geometry.
raw=p.read_bytes();jsize=struct.unpack_from("<I",raw,12)[0];gltf=json.loads(raw[20:20+jsize]);exported=sum(gltf["accessors"][pr["indices"]]["count"]//3 for me in gltf["meshes"] for pr in me["primitives"])
assert 0<exported<=tri<=cap and tri-exported<=16,(tier,tri,exported)
rec={"id":ID,"tier":tier,"triangles":exported,"pre_export_triangles":tri,"exporter_removed_triangles":tri-exported,"cap":cap,"texture_cap":texcap,"bytes":p.stat().st_size,"source_triangles":before,"weight_fallback_vertices":fallback,"body_vertices":n,"expected_clips":15,"expected_bones":25,"source_armature":"original FAU-000019_RIG"}
(p.with_suffix(".json")).write_text(json.dumps(rec,indent=2)+"\n");print("RHINO_FP_GLB",json.dumps(rec),flush=True)
