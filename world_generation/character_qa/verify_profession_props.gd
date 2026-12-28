extends SceneTree
const Profile = preload("res://game/scripts/asset_profiles.gd")
var checks:=0
func ck(v:bool,what:String)->void:
 if not v:
  push_error(what)
  quit(1)
  assert(v,what)
 checks+=1
func _initialize()->void:
 call_deferred("run")
func run()->void:
 var doc:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://profession_props/profession_equipment_manifest.json"))
 var pr=Profile.new()
 var refer=pr.reference_rows()
 var names:Dictionary={}
 for r in refer:names[r[0]]=r[1]
 var atlas=load("res://game/resource_icons/profession_equipment_icons.png") as Texture2D
 ck(atlas!=null,"actual icon atlas")
 var im:=atlas.get_image()
 var seen:Dictionary={}
 var packs:Dictionary={}
 for r:Dictionary in doc.records:
  var file:String=r.pack.get_file()
  if not packs.has(file):packs[file]=load("res://profession_props/"+file)
  var mesh_pack:PackedScene=packs[file]
  ck(mesh_pack!=null,file)
  var root_node:=mesh_pack.instantiate()
  for tier in ["R0","R1"]:
   var n:MeshInstance3D=root_node.find_child(r.lod_nodes[tier][0],true,false)
   ck(n!=null,r.id+" exact "+tier)
   ck(n.get_parent()==root_node,r.id+" independent root")
   ck(n.position.length()<0.001 and n.rotation.length()<0.001,r.id+" origin")
   var mesh:=n.mesh as ArrayMesh
   ck(mesh!=null,r.id+" arraymesh")
   var triangles:=0
   for surface in range(mesh.get_surface_count()):
    ck(mesh.surface_get_primitive_type(surface)==Mesh.PRIMITIVE_TRIANGLES,r.id+" triangles")
    var arr:=mesh.surface_get_arrays(surface)
    triangles+=arr[Mesh.ARRAY_INDEX].size()/3
    ck(arr[Mesh.ARRAY_VERTEX].size()>0 and mesh.surface_get_material(surface)!=null,r.id+" vertices and material")
   ck(triangles==int(r.triangles[tier]),r.id+" imported triangle count")
   ck(absf(mesh.get_aabb().position.y)<0.001,r.id+" grounded")
   var detached:=n.duplicate()
   ck(detached is MeshInstance3D and detached.mesh==n.mesh,r.id+" independent instance")
   detached.free()
  root_node.free()
  var p:Dictionary=pr.inspect(r.id)
  ck(not p.is_empty() and p.asset_id==r.id,r.id+" real profile")
  ck(p.queue_id==r.queue_id and p.name==r.name and names.get(r.id)==r.name,r.id+" profile/search identity")
  ck(p.recipes.is_empty() and p.linked_resources.is_empty(),r.id+" no false recipe")
  ck("Reference visual only" in p.acquire,r.id+" truthful access")
  var a:Array=r.icon.rect
  var crop:=im.get_region(Rect2i(int(a[0]),int(a[1]),int(a[2]),int(a[3])))
  ck(crop.get_used_rect().has_area(),r.id+" icon pixels")
  var hashbytes:=crop.get_data().hex_encode().sha256_text()
  ck(not seen.has(hashbytes),r.id+" unique icon")
  seen[hashbytes]=true
 ck(pr.cache_count()<=3,"existing lazy cache boundary")
 var reused=load("res://profession_props/reuse_welding_shield.glb").instantiate()
 for tier in ["R0","R1","R2"]:ck(reused.find_child(doc.reuse[0].lod_nodes[tier][0],true,false) is MeshInstance3D,"exact canonical welding shield")
 reused.free()
 ck(pr.definition("WEA-000151").name=="Welding face shield","preserve canonical reuse")
 ck(packs.size()==5 and seen.size()==35,"five bounded art packs; unique icon count")
 print("GODOT_PROP_PASS checks=",checks," props=35 tiers=70 exact_reuse=1")
 quit(0)
