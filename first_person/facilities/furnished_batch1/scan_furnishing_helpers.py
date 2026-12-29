"""Reusable licensed photographic scene furniture. No new primary IDs or inventory."""
import bpy,json,hashlib,math
from pathlib import Path
from mathutils import Vector,Matrix
from facility_common import COLL,zone,move
ROOT=Path(__file__).resolve().parent
SOURCE=ROOT.parent/"facility_furnishings"
if not SOURCE.exists():SOURCE=ROOT/"facility_furnishings"
mapping=json.loads((SOURCE/"scan_catalog.json").read_text())
manifest=json.loads((SOURCE/"prop_source_manifest.json").read_text())["records"]
CAP={"SUPPORT-SCHOOL-CHAIR":1100,"SUPPORT-SCHOOL-DESK":1700,"SUPPORT-BOOKCASE":1900,"SUPPORT-WATERING-CAN":1000,"SUPPORT-PLANTER":1000}
TARGET={"SUPPORT-SCHOOL-CHAIR":(.56,.67,1.0),"SUPPORT-SCHOOL-DESK":(1.80,.66,.76),"SUPPORT-BOOKCASE":(1.37,.58,2.06),"SUPPORT-WATERING-CAN":(.19,.45,.20),"SUPPORT-PLANTER":(.91,.41,.42)}
MESHES={};usage={}
def select(o):
 bpy.ops.object.select_all(action="DESELECT");o.select_set(True);bpy.context.view_layer.objects.active=o
def bounds(o):
 vv=[o.matrix_world@v.co for v in o.data.vertices]
 return Vector(tuple(min(v[i] for v in vv) for i in range(3))),Vector(tuple(max(v[i] for v in vv) for i in range(3)))
def make_template(key):
 asset=mapping[key]["source"]
 for r in manifest:
  if r["id"]==key:
   p=SOURCE/"sources"/asset/r["path"];assert hashlib.sha256(p.read_bytes()).hexdigest()==r["sha256"]
 before=set(bpy.data.objects);bpy.ops.import_scene.gltf(filepath=str(SOURCE/"sources"/asset/(asset+"_1k.gltf")))
 added=[o for o in bpy.data.objects if o not in before];meshes=[o for o in added if o.type=="MESH"];assert meshes
 for o in meshes:
  w=o.matrix_world.copy();o.parent=None;o.matrix_world=w;select(o);bpy.ops.object.transform_apply(location=False,rotation=True,scale=True)
 for o in added:
  if o.type!="MESH":bpy.data.objects.remove(o,do_unlink=True)
 bpy.ops.object.select_all(action="DESELECT")
 for o in meshes:o.select_set(True)
 bpy.context.view_layer.objects.active=meshes[0]
 if len(meshes)>1:bpy.ops.object.join()
 o=bpy.context.object
 bpy.context.view_layer.update()
 lo,hi=bounds(o);size=hi-lo
 # Bake source position into a local ground-pivoted mesh, preserving UVs.
 for v in o.data.vertices:
  p=o.matrix_world@v.co
  p-=Vector(((hi.x+lo.x)/2,(hi.y+lo.y)/2,lo.z))
  v.co=Vector(tuple(p[i]*TARGET[key][i]/size[i] for i in range(3)))
 o.matrix_world=Matrix.Identity(4);o.data.update()
 o.data.calc_loop_triangles();before_tris=len(o.data.loop_triangles)
 if before_tris>CAP[key]:
  d=o.modifiers.new("Bounded scenic furnishing","DECIMATE");d.ratio=(CAP[key]*.96)/before_tris;bpy.ops.object.modifier_apply(modifier=d.name)
 o.data.calc_loop_triangles()
 mesh=o.data;mesh.use_fake_user=True;MESHES[key]=mesh
 usage[key]={"source":asset,"license":"CC0-1.0","triangles_per_instance":len(mesh.loop_triangles),"source_triangles":before_tris,"target_m":TARGET[key],"instances":0}
 bpy.data.objects.remove(o,do_unlink=True)
 return mesh
def place_scan(key,x,y,z,room,angle=0.0,coll=True):
 mesh=MESHES.get(key) or make_template(key)
 o=bpy.data.objects.new(mapping[key]["name"],mesh);zone(room).objects.link(o);o["zone"]=room;o["cc0_source"]=mapping[key]["source"];o.location=(x,y,z);o.rotation_euler.z=angle
 usage[key]["instances"]+=1
 if coll:
  w,d,h=TARGET[key];width=abs(math.cos(angle))*w+abs(math.sin(angle))*d;depth=abs(math.sin(angle))*w+abs(math.cos(angle))*d
  COLL.append({"name":mapping[key]["name"],"zone":room,"center":[x,y,z+h/2],"size":[width,depth,h]})
 return o
