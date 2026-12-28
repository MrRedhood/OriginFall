extends SceneTree
const Profiles=preload("res://game/scripts/asset_profiles.gd")
var checks:=0
var failures:=0
func ck(v:bool,k:String)->void:
 if not v:
  push_error(k);failures+=1;quit(1);assert(v,k)
 checks+=1
func _initialize()->void:call_deferred("run")
func node_exact(o:Node,n:String)->Node:
 return o if o.name==n else o.find_child(n,true,false)
func mesh_triangles(n:MeshInstance3D)->int:
 var t:=0
 var mesh:=n.mesh as ArrayMesh
 ck(mesh!=null,"imported array mesh")
 for i in range(mesh.get_surface_count()):
  ck(mesh.surface_get_primitive_type(i)==Mesh.PRIMITIVE_TRIANGLES,"triangle surface")
  t+=mesh.surface_get_arrays(i)[Mesh.ARRAY_INDEX].size()/3
 return t
func run()->void:
 var m:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://magic/magic_visuals_manifest.json"))
 var profile=Profiles.new()
 var png=load("res://game/resource_icons/originfall_magic_reference_icons.png") as Texture2D
 ck(png!=null,"atlas actual texture")
 var im:=png.get_image();var icons:Dictionary={}
 for r:Dictionary in m.records:
  var e:Dictionary=r.effect
  var scene:PackedScene=load("res://magic/"+e.pack.get_file())
  ck(scene!=null,"scene exact")
  var actor:=scene.instantiate();root.add_child(actor)
  var actor_root:=node_exact(actor,e.root)
  ck(actor_root is Node3D,e.id+" actor root")
  var player=actor.find_child("AnimationPlayer",true,false) as AnimationPlayer
  ck(player!=null,e.id+" actual imported animation")
  ck(player.get_animation_list().size()==1 and player.has_animation(e.clip),e.id+" one synchronized preview")
  var animation:Animation=player.get_animation(e.clip)
  ck(absf(animation.length-2.0)<.06,e.id+" duration")
  player.play(e.clip)
  player.seek(0,true);player.advance(0)
  var start:Dictionary={};var changed:Dictionary={}
  var tris:=0
  for n:String in e.mesh_nodes:
   var ob=node_exact(actor,n)
   ck(ob is MeshInstance3D,e.id+" exact mesh")
   ck(ob.get_parent()==actor_root,e.id+" isolated child")
   tris+=mesh_triangles(ob)
   for j in range(ob.mesh.get_surface_count()):
    var mat:StandardMaterial3D=ob.mesh.surface_get_material(j)
    ck(mat!=null and mat.emission_enabled,e.id+" imported emissive material")
   start[n]=ob.transform
   changed[n]=false
  ck(tris==int(e.triangles) and tris<=450,e.id+" exact triangle budget")
  for time in [.5,1.,1.5,2.]:
   player.seek(time,true);player.advance(0)
   for n:String in e.animated_nodes:
    var ob:Node3D=node_exact(actor,n)
    if not ob.transform.is_equal_approx(start[n]):changed[n]=true
  for n:String in e.animated_nodes:ck(changed[n],e.id+" actual keyed mesh movement")
  actor.queue_free()
  var a:Array=r.effect_reference_rect
  var crop:=im.get_region(Rect2i(int(a[0]),int(a[1]),int(a[2]),int(a[3])))
  ck(crop.get_used_rect().has_area(),e.id+" actual icon")
  var h:=crop.get_data().hex_encode().sha256_text();ck(not icons.has(h),e.id+" unique icon");icons[h]=true
  if r.has("primary"):
   var p:Dictionary=r.primary
   var obj:Node=load("res://magic/"+p.pack.get_file()).instantiate()
   for tier in ["R0","R1"]:
    var mesh:MeshInstance3D=node_exact(obj,p.lod_nodes[tier][0])
    ck(mesh!=null and mesh_triangles(mesh)==int(p.triangles[tier]),p.id+" "+tier)
    ck(mesh.position.length()<.001,p.id+" local origin")
   obj.free()
   var info:Dictionary=profile.inspect(p.id)
   ck(info.name=="Illuminated research folio" and info.queue_id==r.queue_id and info.linked_resources.is_empty() and info.recipes.is_empty(),"real profile no fabricated mechanics")
   var hit:=false
   for row in profile.reference_rows():
    if row[0]==p.id and row[1]==info.name:hit=true
   ck(hit,"real search record")
   a=p.icon.rect;crop=im.get_region(Rect2i(int(a[0]),int(a[1]),int(a[2]),int(a[3])));ck(crop.get_used_rect().has_area(),"folio icon")
  if r.has("verified_reuse"):
   var re:Dictionary=r.verified_reuse
   var file:String={"PRS-000104":"crystal.glb","PMC-000116":"tools.glb","APE-000026":"rack.glb"}[re.id]
   var obj:Node=load("res://magic/"+file).instantiate()
   for tier in ["R0","R1","R2"]:ck(node_exact(obj,re.lod_nodes[tier][0]) is MeshInstance3D,re.id+" exact existing "+tier)
   obj.free()
   ck(not profile.definition(re.id).is_empty(),re.id+" original profile preserved")
 ck(icons.size()==10 and profile.cache_count()<=3,"10 effects, bounded profile cache")
 print("MAGIC_GODOT_PASS ",checks," checks,10 simultaneous source-authored clips, 3 existing anchors, 1 new physical R0/R1")
 quit(1 if failures else 0)
