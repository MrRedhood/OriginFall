"""Original first-person variants of three existing non-weapon prop IDs, sourced from CC0 scans."""
import bpy, math, json, sys, hashlib
from pathlib import Path
from mathutils import Vector
ROOT=Path(__file__).resolve().parent
OUT=ROOT/"candidates";OUT.mkdir(exist_ok=True)
SOURCE={"PFS-000001":("food_apple_01","apple harvest stock"),"HUT-000039":("Barrel_02","modern covered rain collection barrel"),"LGT-000040":("Lantern_01","kerosene hurricane lantern, unlit scenic prop")}
manifest=json.loads((ROOT/"prop_source_manifest.json").read_text())["records"]
def select(o):
 bpy.ops.object.select_all(action="DESELECT");o.select_set(True);bpy.context.view_layer.objects.active=o
def bounds(objs):
 vv=[o.matrix_world@v.co for o in objs for v in o.data.vertices]
 return Vector(tuple(min(v[i] for v in vv) for i in range(3))),Vector(tuple(max(v[i] for v in vv) for i in range(3)))
def center_ground(objs):
 bpy.context.view_layer.update();lo,hi=bounds(objs);shift=Vector((-(lo.x+hi.x)/2,-(lo.y+hi.y)/2,-lo.z))
 for o in objs:o.location+=shift
 bpy.context.view_layer.update()
def mat(name,c,metal,rough):
 m=bpy.data.materials.new(name);m.use_nodes=True;p=m.node_tree.nodes["Principled BSDF"];p.inputs["Base Color"].default_value=(*c,1);p.inputs["Metallic"].default_value=metal;p.inputs["Roughness"].default_value=rough;return m
def cyl(name,loc,r,dep,ma,rot=(0,0,0)):
 bpy.ops.mesh.primitive_cylinder_add(vertices=32,radius=r,depth=dep,location=loc,rotation=rot);o=bpy.context.object;o.name=name;o.data.materials.append(ma);return o
def create(parent):
 bpy.ops.object.select_all(action="SELECT");bpy.ops.object.delete(use_global=False)
 asset,name=SOURCE[parent]
 for r in manifest:
  if r["asset_id"]==asset:
   p=ROOT/"sources"/asset/r["path"]
   assert hashlib.sha256(p.read_bytes()).hexdigest()==r["sha256"]
 path=ROOT/"sources"/asset/(asset+"_1k.gltf")
 bpy.ops.import_scene.gltf(filepath=str(path))
 meshes=[o for o in bpy.context.scene.objects if o.type=="MESH"]
 for o in meshes:
  world=o.matrix_world.copy();o.parent=None;o.matrix_world=world;select(o);bpy.ops.object.transform_apply(location=False,rotation=True,scale=True)
 for o in list(bpy.context.scene.objects):
  if o.type!="MESH":bpy.data.objects.remove(o,do_unlink=True)
 center_ground(meshes)
 if parent=="PFS-000001":
  # Individual apples remain editable; five-item cluster is a visual stock representation,
  # not five authoritative inventory units. No automatic resource creation.
  if len(meshes)>1:
   for o in meshes:o.select_set(True)
   bpy.context.view_layer.objects.active=meshes[0];bpy.ops.object.join();base=bpy.context.object
  else:base=meshes[0]
  lo,hi=bounds([base]);width=max(hi.x-lo.x,hi.y-lo.y)
  placements=[(-.56,-.56,0,0.92),(.56,-.56,.8,1.02),(-.56,.56,1.3,.95),(.56,.56,2.15,1.04),(0,0,2.7,.97)]
  all_objects=[]
  for i,(x,y,angle,s) in enumerate(placements):
   o=base if i==0 else base.copy()
   if i: o.data=base.data;bpy.context.collection.objects.link(o)
   o.name=f"Apple_stock_piece_{i+1}"
   o.location=(x*width*1.08,y*width*1.08,0 if i<4 else width*.59)
   o.rotation_euler=(0,0,angle);o.scale=(s,s,s);all_objects.append(o)
  center_ground(all_objects)
 elif parent=="HUT-000039":
  # Decorative modern rain collector variant, retaining the base scan as plastic drum.
  lo,hi=bounds(meshes);r=(hi.x-lo.x)/2;h=hi.z
  polymer=mat("Rain inlet dark polymer",(.045,.08,.11),0,.6);brass=mat("Decorative tap aged brass",(.35,.21,.08),.72,.31)
  cyl("Rain collector covered inlet",(0,0,h+.018),r*.26,.04,polymer)
  cyl("Scenic tap stub",(0,-r-.027,h*.21),.028,.10,brass,(math.pi/2,0,0))
  cyl("Scenic tap outlet",(0,-r-.068,h*.18),.021,.065,brass)
  cyl("Scenic tap handle",(0,-r-.07,h*.25),.035,.014,brass)
 elif parent=="LGT-000040":
  # Preserve actual antique scan, unlit; light interaction is a future gameplay feature.
  for o in meshes:o["presentation"]="Unlit hurricane lantern"
 objs=[o for o in bpy.context.scene.objects if o.type=="MESH"];center_ground(objs)
 for o in objs:o["canonical_visual_id"]=parent;o["first_person_variant_id"]=parent+"_FP_SCAN"
 lo,hi=bounds(objs)
 tris=0
 for o in objs:o.data.calc_loop_triangles();tris+=len(o.data.loop_triangles)
 bpy.ops.file.pack_all();bpy.context.preferences.filepaths.save_version=0
 target=OUT/(parent+"_FP_SCAN.blend");bpy.ops.wm.save_as_mainfile(filepath=str(target),compress=True)
 result={"parent_visual_id":parent,"variant_id":parent+"_FP_SCAN","label":name,"source_asset":asset,"source_license":"CC0-1.0","master_triangles":tris,"dimensions_m":[round(float(hi[i]-lo[i]),4) for i in range(3)],"source_mesh_objects":len(objs),"packed_master_bytes":target.stat().st_size,"state":"candidate; independent runtime QA required"}
 (OUT/(parent+"_FP_SCAN.json")).write_text(json.dumps(result,indent=2)+"\n")
 print("PROP_MASTER",json.dumps(result),flush=True)
parent=sys.argv[sys.argv.index("--")+1]
create(parent)
