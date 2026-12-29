"""Android first-person prop tier derivatives, preserving the scan master and stable ID."""
import bpy,bmesh,sys,math,json
from pathlib import Path
ROOT=Path(__file__).resolve().parent
sys.path.insert(0,str(ROOT.parent/"facilities"))
from optimize_facility_textures import clamp_textures
ident=Path(bpy.data.filepath).stem;tier=sys.argv[sys.argv.index("--")+1]
primary=ident.split("_FP_")[0]
caps=({"R0":12000,"R1":3500,"R2":700} if primary=="PMC-000251" else
      {"R0":5000,"R1":1500,"R2":350} if primary.startswith("PMC-") else
      {"R0":8000,"R1":2200,"R2":450})
catalog=json.loads((ROOT/"scan_catalog.json").read_text())
if catalog[primary].get("caps"):caps=dict(zip(("R0","R1","R2"),catalog[primary]["caps"]))
limit=caps[tier]
texture_cap={"R0":1024,"R1":512,"R2":256}[tier]
clamp_textures(ROOT/"candidates",texture_cap)
meshes=[o for o in bpy.context.scene.objects if o.type=="MESH"]
# Apply per-instance transforms before join (linked apple mesh instances get individual copies).
for o in meshes:
 if o.data.users>1:o.data=o.data.copy()
 bpy.ops.object.select_all(action="DESELECT");o.select_set(True);bpy.context.view_layer.objects.active=o
 bpy.ops.object.transform_apply(location=False,rotation=True,scale=True)
bpy.ops.object.select_all(action="DESELECT")
for o in meshes:o.select_set(True)
bpy.context.view_layer.objects.active=meshes[0]
if len(meshes)>1:bpy.ops.object.join()
o=bpy.context.object
o.data.calc_loop_triangles();before=len(o.data.loop_triangles)
if before>limit:
 d=o.modifiers.new("Runtime decimation","DECIMATE");d.ratio=(limit*.96)/before;bpy.ops.object.modifier_apply(modifier=d.name)
bm=bmesh.new();bm.from_mesh(o.data);bmesh.ops.triangulate(bm,faces=list(bm.faces))
gone=[f for f in bm.faces if f.calc_area()<1e-11]
if gone:bmesh.ops.delete(bm,geom=gone,context="FACES_ONLY")
loose=[v for v in bm.verts if not v.link_faces]
if loose:bmesh.ops.delete(bm,geom=loose,context="VERTS")
bm.to_mesh(o.data);bm.free();o.data.update();o.data.calc_loop_triangles()
after=len(o.data.loop_triangles);assert 0<after<=limit
o.name=ident+"_"+tier;o["canonical_visual_id"]=ident.split("_FP_")[0];o["tier"]=tier
lo=min((o.matrix_world@v.co).z for v in o.data.vertices)
o.location.z-=lo
bpy.context.view_layer.update()
assert abs(min((o.matrix_world@v.co).z for v in o.data.vertices))<1e-5
path=ROOT/"candidates"/(o.name+".glb")
bpy.ops.export_scene.gltf(filepath=str(path),export_format="GLB",export_extras=True,export_yup=True,export_animations=False)
r={"id":ident,"tier":tier,"triangles":after,"cap":limit,"texture_cap":texture_cap,"source_triangles":before,"bytes":path.stat().st_size}
(path.with_suffix(".json")).write_text(json.dumps(r,indent=2)+"\n");print("PROP_GLB",json.dumps(r),flush=True)
