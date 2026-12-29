"""Build licensed scan variants without replacing original canonical city-builder art."""
import bpy,json,hashlib,sys
from pathlib import Path
from mathutils import Vector, Matrix
import math
from PIL import Image
root=Path(__file__).resolve().parent;out=root/"candidates";out.mkdir(exist_ok=True)
parent=sys.argv[sys.argv.index("--")+1]
catalog=json.loads((root/"scan_catalog.json").read_text());row=catalog[parent];asset=row["source"]
manifest=json.loads((root/"prop_source_manifest.json").read_text())["records"]
for r in manifest:
 if r["id"]==parent:
  p=root/"sources"/asset/r["path"];assert hashlib.sha256(p.read_bytes()).hexdigest()==r["sha256"]
bpy.ops.object.select_all(action="SELECT");bpy.ops.object.delete(use_global=False)
bpy.ops.import_scene.gltf(filepath=str(root/"sources"/asset/(asset+"_1k.gltf")))
meshes=[o for o in bpy.context.scene.objects if o.type=="MESH"]
assert meshes
# Detach preserving source transforms and retain all source mesh data except distinct banana singles.
for o in meshes:
 w=o.matrix_world.copy();o.parent=None;o.matrix_world=w
 bpy.ops.object.select_all(action="DESELECT");o.select_set(True);bpy.context.view_layer.objects.active=o
 bpy.ops.object.transform_apply(location=False,rotation=True,scale=True)
for o in list(bpy.context.scene.objects):
 if o.type!="MESH":bpy.data.objects.remove(o,do_unlink=True)
def bounds(objs):
 vv=[o.matrix_world@v.co for o in objs for v in o.data.vertices]
 return Vector(tuple(min(v[i] for v in vv) for i in range(3))),Vector(tuple(max(v[i] for v in vv) for i in range(3)))
source_objects=[o.name for o in meshes]
removed=[]
selected={"PLT-000041":"dandelion_01_a_LOD0","PLT-000042":"nettle_plant_medium_a_LOD0","PLT-000270":"moss_01_a_LOD0"}[parent]
if parent=="PLT-000270":
 # The source contains individual centimetre-scale moss sprigs, not a cushion.
 # Compose a deterministic grounded patch using the distinct source shapes.
 import random
 rng=random.Random(270);base=list(sorted(meshes,key=lambda o:o.name));assert len(base)==12
 for o in base:
  bpy.context.view_layer.update()
  verts=[o.matrix_world@v.co for v in o.data.vertices]
  lo=Vector(tuple(min(v[i] for v in verts) for i in range(3)));hi=Vector(tuple(max(v[i] for v in verts) for i in range(3)))
  o.location+=Vector((-(lo.x+hi.x)/2,-(lo.y+hi.y)/2,-lo.z))
 bpy.context.view_layer.update()
 scatter=[]
 for iy in range(-10,11):
  for ix in range(-10,11):
   if ix*ix+iy*iy>100:continue
   src=base[(ix*13+iy*17)%len(base)];o=src.copy();o.data=src.data;bpy.context.collection.objects.link(o)
   # Source origins are absorbed into the transform before placement.
   old_pos=src.location.copy();angle=rng.uniform(0,math.tau);scale=rng.uniform(.82,1.28)
   o.matrix_world=Matrix.Translation(Vector((ix*.009+rng.uniform(-.0025,.0025),iy*.009+rng.uniform(-.0025,.0025),0)))@Matrix.Rotation(angle,4,"Z")@Matrix.Scale(scale,4)@src.matrix_world
   o.name="Moss cushion sprig";scatter.append(o)
 for o in base:bpy.data.objects.remove(o,do_unlink=True)
 meshes=scatter;assert len(meshes)==317
else:
 chosen=[o for o in meshes if o.name==selected or o.name.startswith(selected+".")]
 assert len(chosen)==1,(selected,source_objects)
 for o in meshes:
  if o not in chosen:removed.append(o.name);bpy.data.objects.remove(o,do_unlink=True)
 meshes=chosen
# The official glTF bundle's color is RGB JPEG despite an alpha-mask material.
# Recombine the exact official matching diffuse and Alpha PNG into an RGBA texture.
color=Image.open(root/"sources"/asset/"textures"/(asset+"_diff_1k.jpg")).convert("RGBA")
alpha=Image.open(root/"sources"/asset/"textures"/(asset+"_alpha_1k.png")).convert("L")
assert color.size==alpha.size and alpha.getextrema()[0]==0 and alpha.getextrema()[1]>200
color.putalpha(alpha)
derived=root/"derived_textures";derived.mkdir(exist_ok=True)
merged=derived/(asset+"_official_RGBA.png");color.save(merged,optimize=True)
rgba=bpy.data.images.load(str(merged),check_existing=True);rgba.colorspace_settings.name="sRGB"
for mat in {m for o in meshes for m in o.data.materials}:
 bsdf=next(n for n in mat.node_tree.nodes if n.type=="BSDF_PRINCIPLED")
 old=[n for n in mat.node_tree.nodes if n.type=="TEX_IMAGE" and n.image and "diff" in n.image.name.lower()]
 assert old
 node=old[0];node.image=rgba
 for socket in (bsdf.inputs["Base Color"],bsdf.inputs["Alpha"]):
  for link in list(socket.links):mat.node_tree.links.remove(link)
 mat.node_tree.links.new(node.outputs["Color"],bsdf.inputs["Base Color"]);mat.node_tree.links.new(node.outputs["Alpha"],bsdf.inputs["Alpha"])
 mat.surface_render_method="DITHERED"

if parent=="PFS-000019":
 # Source contains a separate bunch and loose bananas. Keep only explicit bunch meshes.
 bunch=[o for o in meshes if "bunch" in o.name.lower()]
 if bunch:
  for o in meshes:
   if o not in bunch:removed.append(o.name);bpy.data.objects.remove(o,do_unlink=True)
  meshes=bunch
 # Otherwise fail closed: do not guess which loose mesh is the bunch.
 elif len(meshes)>1:raise RuntimeError(f"Ambiguous banana mesh names {source_objects}")
# Preserve the source scan while placing loose stock and tools naturally on a surface.
transform=Matrix.Identity(4);scale_factor=1.0
if parent in {"PRS-000044","PMC-000173","PFS-000042","PFS-000021"}:
 transform=Matrix.Rotation(math.pi/2,4,"X")
elif parent=="PMC-000204":
 transform=Matrix.Rotation(math.pi/2,4,"Y")
if parent=="PRS-000044":
 # The supplier scan is unusually long; this variant represents a 24cm loose rhizome.
 raw_lo,raw_hi=bounds(meshes);scale_factor=.24/max(raw_hi-raw_lo)
 transform=Matrix.Scale(scale_factor,4) @ transform
for o in meshes:o.matrix_world=transform@o.matrix_world
bpy.context.view_layer.update()
lo,hi=bounds(meshes);offset=Vector((-(lo.x+hi.x)/2,-(lo.y+hi.y)/2,-lo.z))
for o in meshes:o.location+=offset;o["canonical_visual_id"]=parent;o["first_person_variant_id"]=parent+"_FP_SCAN"
bpy.context.view_layer.update()
lo,hi=bounds(meshes);size=hi-lo
assert .015<max(size)<3.0,(parent,size)
tri=0
for o in meshes:o.data.calc_loop_triangles();tri+=len(o.data.loop_triangles)
bpy.ops.file.pack_all();bpy.context.preferences.filepaths.save_version=0
dest=out/(parent+"_FP_SCAN.blend");bpy.ops.wm.save_as_mainfile(filepath=str(dest),compress=True)
report={"parent_visual_id":parent,"variant_id":parent+"_FP_SCAN","description":row["name"],"source_asset":asset,"source_license":"CC0-1.0","scope":row["policy"],"source_objects":source_objects,"source_scale_factor":scale_factor,"ground_placement":"loose side resting" if parent in {"PRS-000044","PMC-000173","PFS-000042","PFS-000021","PMC-000204"} else "source resting orientation","excluded_objects":removed,"master_triangles":tri,"dimensions_m":[round(float(v),5) for v in size],"packed_master_bytes":dest.stat().st_size,"state":"candidate; independent runtime QA required"}
(dest.with_suffix(".json")).write_text(json.dumps(report,indent=2)+"\n");print("PROP_MASTER",json.dumps(report),flush=True)
