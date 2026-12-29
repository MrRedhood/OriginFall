"""Export three real exterior LODs, preserving closed-shell source and original ID."""
import bpy,bmesh,sys,json,numpy as np
from pathlib import Path
from mathutils import Vector
root=Path(__file__).resolve().parent;out=Path(bpy.data.filepath).parent
tier=sys.argv[sys.argv.index("--")+1];pid=Path(bpy.data.filepath).stem.split("_FP_")[0]
caps={"R0":26000,"R1":7500,"R2":2200};texcaps={"R0":512,"R1":256,"R2":128};max_detail={"R0":2,"R1":1,"R2":0}[tier]
# Runtime no hidden geometry, explicitly remove authored detail groups by distance.
for o in list(bpy.context.scene.objects):
 if o.type!="MESH" or o.get("detail_tier",0)>max_detail:bpy.data.objects.remove(o,do_unlink=True);continue
 for mod in list(o.modifiers):
  if mod.type=="BEVEL":
   if tier=="R2":o.modifiers.remove(mod)
   else:mod.segments=1 if tier=="R1" else min(2,mod.segments)
sys.path.insert(0,str(root));from optimize_facility_textures import clamp_textures
clamp_textures(out,texcaps[tier])
# Bake all evaluated meshes once then merge by material, reducing draw calls.
dg=bpy.context.evaluated_depsgraph_get();drafts=[]
for o in bpy.context.scene.objects:
 ev=o.evaluated_get(dg);m=bpy.data.meshes.new_from_object(ev,preserve_all_data_layers=True,depsgraph=dg)
 if len(m.polygons):drafts.append((o.name,o.matrix_world.copy(),m))
for o in list(bpy.context.scene.objects):bpy.data.objects.remove(o,do_unlink=True)
groups={}
for name,mw,mesh in drafts:
 o=bpy.data.objects.new(name,mesh);bpy.context.collection.objects.link(o);o.matrix_world=mw
 group=";".join(m.name for m in mesh.materials);groups.setdefault(group,[]).append(o)
merged=[]
for mat,objects in groups.items():
 bpy.ops.object.select_all(action="DESELECT")
 for o in objects:o.select_set(True)
 bpy.context.view_layer.objects.active=objects[0]
 if len(objects)>1:bpy.ops.object.join()
 o=bpy.context.object;o.name=pid+"_"+tier+"_"+mat[:65];o["canonical_visual_id"]=pid;o["tier"]=tier;o["exterior_only"]=True;merged.append(o)
 o.data.calc_loop_triangles()
total=sum(len(o.data.loop_triangles) for o in merged)
ratio=min(1,caps[tier]*.95/total)
for o in merged:
 bpy.ops.object.select_all(action="DESELECT");o.select_set(True);bpy.context.view_layer.objects.active=o
 if ratio<1 and len(o.data.loop_triangles)>20:
  d=o.modifiers.new("Bounded view-distance reduction","DECIMATE");d.ratio=ratio;d.use_collapse_triangulate=True;bpy.ops.object.modifier_apply(modifier=d.name)
 bm=bmesh.new();bm.from_mesh(o.data);bmesh.ops.triangulate(bm,faces=list(bm.faces))
 tiny=[f for f in bm.faces if f.calc_area()<1e-9]
 if tiny:bmesh.ops.delete(bm,geom=tiny,context="FACES_ONLY")
 loose=[v for v in bm.verts if not v.link_faces]
 if loose:bmesh.ops.delete(bm,geom=loose,context="VERTS")
 bm.to_mesh(o.data);bm.free();o.data.update();o.data.validate(verbose=False,clean_customdata=False);o.data.calc_loop_triangles()
 assert not o.data.validate(verbose=False,clean_customdata=False)
tri=sum(len(o.data.loop_triangles) for o in merged);assert 0<tri<=caps[tier],(pid,tier,tri,caps[tier])
# Recenter complete footprint and ground pivot once for all batches.
lo=Vector(tuple(min((o.matrix_world@v.co)[i] for o in merged for v in o.data.vertices) for i in range(3)));hi=Vector(tuple(max((o.matrix_world@v.co)[i] for o in merged for v in o.data.vertices) for i in range(3)))
offset=Vector((-(lo.x+hi.x)/2,-(lo.y+hi.y)/2,-lo.z))
for o in merged:o.location+=offset
bpy.context.view_layer.update()
path=out/(pid+"_FP_EXT_"+tier+".glb")
bpy.ops.export_scene.gltf(filepath=str(path),export_format="GLB",export_yup=True,export_extras=True,export_animations=False)
r={"id":pid,"tier":tier,"triangles":tri,"cap":caps[tier],"texture_cap":texcaps[tier],"mesh_batches":len(merged),"exterior_only":True,"bytes":path.stat().st_size}
path.with_suffix(".json").write_text(json.dumps(r,indent=2)+"\n");print("EXTERIOR_GLB",r,flush=True)
