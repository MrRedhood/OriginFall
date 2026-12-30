import bpy,bmesh,json,math,struct,sys
from pathlib import Path
root=Path(bpy.data.filepath).parent
scene=bpy.context.scene
# Authoring high-detail masters are preserved. Runtime tiny bevel chamfers
# retain one segment, reducing triangles without altering room collision.
reduced_bevels=0
textile_reductions=0
tiny_detail_reductions=0
for ob in scene.objects:
 for mod in list(ob.modifiers):
  if mod.type=="BEVEL" and mod.width<=.0065 and ob.name.startswith(("Crop stem","Crop label","Small crop label","Bench steel leg","Desk leg","Chair leg","Chair back","Book","Drawer pull","Clock index","Pencil","Wood pencil")):
   ob.modifiers.remove(mod);tiny_detail_reductions+=1;continue
  if mod.type=="BEVEL" and mod.width<=.025 and mod.segments>1:
   mod.segments=1;reduced_bevels+=1
 # Explicitly decimate only curved textiles in runtime copies; master keeps
 # the complete fold geometry and exact collision primitives.
 for prefix,ratio in (("Draped woven cover",.41),("Soft shaped pillow",.55),("Pleated privacy fabric",.42),("Tapered crop leaf",.50),("Rounded grain sack",.64)):
  if ob.type=="MESH" and ob.name.startswith(prefix):
   dec=ob.modifiers.new("Runtime textile fold density","DECIMATE");dec.ratio=ratio;dec.use_collapse_triangulate=True;textile_reductions+=1
sys.path.insert(0,str(Path(__file__).resolve().parent))
from optimize_facility_textures import clamp_textures
texture_derivatives=clamp_textures(root,512)
# Evaluate each source exactly once with the dependency graph; avoid
# repeated selection and per-object operator/dependency rebuilds. Keep
# source matrices and material slots intact. Link derived objects only
# after collecting all evaluated meshes.
import time
start=time.monotonic()
deps=bpy.context.evaluated_depsgraph_get();sources=[o for o in scene.objects if o.type in ("MESH","FONT","CURVE")]
drafts=[]
for obj in sources:
 ev=obj.evaluated_get(deps)
 mesh=bpy.data.meshes.new_from_object(ev,preserve_all_data_layers=True,depsgraph=deps)
 assert mesh is not None and len(mesh.polygons)>0,(obj.name,"empty evaluated object")
 assert len(mesh.materials)>0,(obj.name,"no surface material")
 drafts.append((obj.name,obj.matrix_world.copy(),obj.get("zone","Unknown"),mesh))
for obj in list(scene.objects):bpy.data.objects.remove(obj,do_unlink=True)
meshes=[]
for name,mat,zone,mesh in drafts:
 obj=bpy.data.objects.new(name,mesh);scene.collection.objects.link(obj);obj.matrix_world=mat;obj["zone"]=zone;meshes.append(obj)
bpy.context.view_layer.update()
print("EVALUATED_MESH_BAKE_SECONDS",round(time.monotonic()-start,3),len(meshes),flush=True)
# The editable, individually tagged source .blend remains untouched by the derivative export.
groups={}
for obj in meshes:
 zone=obj.get("zone","Unknown")
 mat=";".join(m.name for m in obj.data.materials)
 groups.setdefault((zone,mat),[]).append(obj)
joined=[]
for (zone,mat),objects in groups.items():
 for selected in list(bpy.context.selected_objects):selected.select_set(False)
 for o in objects:o.select_set(True)
 bpy.context.view_layer.objects.active=objects[0]
 if len(objects)>1:bpy.ops.object.join()
 o=bpy.context.object;o.name="STREAM_"+zone+"_"+mat;o["zone"]=zone;joined.append(o)
tri=deg=verts=0; material_counts={}; removed_degenerate=0
# Font tessellation and tiny intersecting bevel corners can emit zero-area
# triangles. Remove only invisible collapsed triangles in the derived mesh.
for obj in joined:
 bm=bmesh.new();bm.from_mesh(obj.data)
 bmesh.ops.triangulate(bm,faces=list(bm.faces))
 dead=[f for f in bm.faces if f.calc_area()<1e-8]
 removed_degenerate+=len(dead)
 if dead:bmesh.ops.delete(bm,geom=dead,context="FACES_ONLY")
 bm.to_mesh(obj.data);bm.free();obj.data.update()
# Float32 GLB positions can expose additional collapsed corners even when
# BMesh double-precision face-area test passed. Remove precisely these
# invisible triangles from the runtime derivative and revalidate.
for obj in joined:
 obj.data.calc_loop_triangles()
 bad=set()
 for t in obj.data.loop_triangles:
  a,b,c=(obj.data.vertices[i].co for i in t.vertices)
  if (b-a).cross(c-a).length_squared<1e-18:bad.add(t.polygon_index)
 if bad:
  bm=bmesh.new();bm.from_mesh(obj.data);bm.faces.ensure_lookup_table()
  bmesh.ops.delete(bm,geom=[bm.faces[i] for i in sorted(bad)],context="FACES_ONLY")
  loose=[v for v in bm.verts if not v.link_faces]
  if loose:bmesh.ops.delete(bm,geom=loose,context="VERTS")
  bm.to_mesh(obj.data);bm.free();obj.data.update();removed_degenerate+=len(bad)
 obj.data.calc_loop_triangles();tri+=len(obj.data.loop_triangles);verts+=len(obj.data.vertices)
 for t in obj.data.loop_triangles:
  a,b,c=(obj.data.vertices[i].co for i in t.vertices)
  deg+=((b-a).cross(c-a).length_squared<1e-18)
 material_counts[obj.get("zone")]=material_counts.get(obj.get("zone"),0)+1
assert tri<120000,(tri,"ground+exterior room streaming triangle budget")
assert deg==0,(deg,"degenerate source triangles")
for o in joined: o.select_set(True)
path=Path(bpy.data.filepath).with_suffix(".glb")
bpy.ops.export_scene.gltf(filepath=str(path),export_format="GLB",export_extras=True,export_yup=True,export_animations=False,export_apply=False)
stat={"id":path.stem,"triangles":tri,"vertices":verts,"degenerate_runtime_triangles":deg,"collapsed_triangles_removed":removed_degenerate,"static_zone_material_batches":len(joined),"batches_per_zone":material_counts,"glb_bytes":path.stat().st_size,"source_objects":len(meshes),"tiny_chamfer_segment_reductions":reduced_bevels,"runtime_textile_reductions":textile_reductions,"tiny_detail_bevels_removed":tiny_detail_reductions,"downscaled_pbr_maps":texture_derivatives}
(root/"facility_runtime_receipt.json").write_text(json.dumps(stat,indent=2)+"\n")
print("FACILITY_GLB",json.dumps(stat),flush=True)
