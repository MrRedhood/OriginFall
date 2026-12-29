"""Generate mobile GLB tiers from a clothed, approved Blender source candidate.
R0 keeps face morphs. Reduced tiers don't retain face morph targets. Report real exported records separately.
"""
import bpy, math, json, os, sys
from pathlib import Path
from mathutils import Vector
from mathutils.kdtree import KDTree
import numpy as np
from PIL import Image
root=Path(__file__).resolve().parent
out=root/"runtime";out.mkdir(exist_ok=True)
ident=Path(bpy.data.filepath).stem
tier=sys.argv[sys.argv.index("--")+1] if "--" in sys.argv else "R0"
cap={"R0":60000,"R1":18000,"R2":4500}[tier]
for obj in list(bpy.context.scene.objects):
 if obj.get("source_only"):bpy.data.objects.remove(obj,do_unlink=True)
rig=next(o for o in bpy.context.scene.objects if o.type=="ARMATURE")
rig.animation_data.action=None
for track in rig.animation_data.nla_tracks: track.mute=False
for b in rig.pose.bones:
 b.rotation_mode="QUATERNION"; b.rotation_quaternion=(1,0,0,0);b.location=(0,0,0);b.scale=(1,1,1)
rig.data.pose_position="REST"
def tris(o):
 o.data.calc_loop_triangles();return len(o.data.loop_triangles)
def active(o):
 bpy.ops.object.select_all(action="DESELECT");o.select_set(True);bpy.context.view_layer.objects.active=o
meshes=[o for o in bpy.context.scene.objects if o.type=="MESH"]
for o in meshes:
 for mod in list(o.modifiers):
  if mod.type=="SUBSURF":o.modifiers.remove(mod)
 if tier!="R0" and o.data.shape_keys:
  active(o);o.shape_key_clear()
 elif tier=="R0" and o.data.shape_keys and o.data.shape_keys.animation_data:
  for tr in o.data.shape_keys.animation_data.nla_tracks:tr.mute=False
# Reduced tiers simplify distant faces and details with a measured geometric cap.
if tier=="R2":
 for o in list(meshes):
  if any(q in o.name for q in ("_Teeth","_Eyelashes","_Eyebrows","_clear_lens")):
   bpy.data.objects.remove(o,do_unlink=True);meshes.remove(o)
initial=sum(tris(o) for o in meshes)
ratio=min(1.,cap*.95/max(initial,1))
if tier!="R0":
 for o in meshes:
  if tris(o)<30:continue
  active(o);d=o.modifiers.new("Mobile retopology","DECIMATE");d.ratio=ratio
  # Apply ahead of armature; do not bake a posed mesh.
  bpy.ops.object.modifier_move_to_index(modifier=d.name,index=0)
  bpy.ops.object.modifier_apply(modifier=d.name)
# Add deterministic tangent-space pore detail for the runtime. Master procedural shader remains untouched.
skin=next((o for o in meshes if o.name.endswith("_Skin")),None)
if skin:
 mat=skin.data.materials[0];nt=mat.node_tree;bsdf=nt.nodes.get("Principled BSDF")
 for link in list(bsdf.inputs["Normal"].links):nt.links.remove(link)
 if tier=="R0":
  path=root/"characters/textures/story_skin_micro_normal.png"
  if not path.exists():
   rng=np.random.default_rng(1729);im=rng.normal(0,1,(1024,1024)).astype(np.float32)
   dx=np.roll(im,-1,1)-np.roll(im,1,1);dy=np.roll(im,-1,0)-np.roll(im,1,0)
   vec=np.stack((-dx*.14,-dy*.14,np.ones_like(dx)),axis=-1);vec/=np.linalg.norm(vec,axis=-1,keepdims=True)
   Image.fromarray(np.clip((vec*.5+.5)*255,0,255).astype(np.uint8)).save(path)
  image=bpy.data.images.load(str(path),check_existing=True);image.colorspace_settings.name="Non-Color"
  tex=nt.nodes.new("ShaderNodeTexImage");tex.image=image
  normal=nt.nodes.new("ShaderNodeNormalMap");normal.inputs["Strength"].default_value=.24
  nt.links.new(tex.outputs["Color"],normal.inputs["Color"]);nt.links.new(normal.outputs["Normal"],bsdf.inputs["Normal"])
 # SSS is not universally available in mobile glTF; use opaque PBR default.
 bsdf.inputs["Subsurface Weight"].default_value=0
# Clamp texture sizes per actual tier. Pack resized bytes rather than refer to original.
tex_cap={"R0":2048,"R1":1024,"R2":512}[tier]
for img in bpy.data.images:
 if img.users==0 or img.size[0]==0 or img.size[1]==0:continue
 w,h=img.size
 if max(w,h)>tex_cap:
  scale=tex_cap/max(w,h);img.scale(max(1,round(w*scale)),max(1,round(h*scale)))
  img.pack()
# Enforce normalized max four actual deform weights on every vertex.
bone_names=set(rig.data.bones.keys()); fixes=0; zero=0; invalid=0
for o in meshes:
 weights=[]
 for v in o.data.vertices:
  vals=[(o.vertex_groups[g.group].name,float(g.weight)) for g in v.groups if o.vertex_groups[g.group].name in bone_names and g.weight>0]
  vals=sorted(vals,key=lambda x:-x[1])[:4];total=sum(w for n,w in vals)
  weights.append([(n,w/total) for n,w in vals] if total else [])
 indexed=[i for i,v in enumerate(weights) if v]
 tree=KDTree(len(indexed))
 for i in indexed:tree.insert(o.data.vertices[i].co,i)
 if indexed:tree.balance()
 for i,v in enumerate(weights):
  if not v:
   zero+=1
   if indexed:_,nearest,_=tree.find(o.data.vertices[i].co);weights[i]=weights[nearest]
   else:weights[i]=[("head",1.)]
  if not math.isclose(sum(w for n,w in weights[i]),1.,abs_tol=1e-6):invalid+=1
 for group in list(o.vertex_groups):
  if group.name in bone_names:o.vertex_groups.remove(group)
 groups={}
 for i,row in enumerate(weights):
  for n,w in row:
   if n not in groups:groups[n]=o.vertex_groups.new(name=n)
   groups[n].add([i],w,"REPLACE")
 # Geometry is expected skinned; every actual rigged mesh must have armature.
 if not any(m.type=="ARMATURE" for m in o.modifiers):raise RuntimeError("Missing skin modifier "+o.name)
 all_zero=sum(1 for v in o.data.vertices if not v.groups)
 if all_zero:raise RuntimeError("Unbound vertices "+o.name)
# Temporarily switch to pose position, exporter should save correct rest and animation.
rig.data.pose_position="POSE";bpy.context.scene.frame_set(1)
for b in rig.pose.bones:
 b.rotation_quaternion=(1,0,0,0);b.location=(0,0,0);b.scale=(1,1,1)
geo=sum(tris(o) for o in meshes)
deg=0
for o in meshes:
 for tr in o.data.loop_triangles:
  a,b,c=(o.data.vertices[i].co for i in tr.vertices)
  deg+=((b-a).cross(c-a).length_squared<1e-18)
if geo>cap:raise RuntimeError(f"Triangle cap exceeded: {geo}>{cap}")
path=out/(ident+"_"+tier+".glb")
bpy.ops.export_scene.gltf(filepath=str(path),export_format="GLB",export_animations=True,export_animation_mode="NLA_TRACKS",export_morph=tier=="R0",export_morph_normal=tier=="R0",export_skins=True,export_apply=False,export_image_format="AUTO",export_yup=True)
stat={"id":ident,"tier":tier,"triangles":geo,"triangle_cap":cap,"source_triangles":initial,"unweighted_fixed":zero,"invalid_normalization":invalid,"near_zero_area_triangles_source":deg,"size_bytes":path.stat().st_size,"texture_limit":tex_cap}
(out/(ident+"_"+tier+".json")).write_text(json.dumps(stat,indent=2)+"\n")
print("EXPORTED",json.dumps(stat),flush=True)
