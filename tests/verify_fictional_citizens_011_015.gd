extends SceneTree
var checks: int = 0
var failures: int = 0
func ck(ok:bool, msg:String):
 checks += 1
 if not ok:
  failures += 1
  printerr("FAIL ",msg)
func _initialize():
 call_deferred("run")
func tri(m:MeshInstance3D)->int:
 var total:=0
 for i in m.mesh.get_surface_count():
  var arr=m.mesh.surface_get_arrays(i)
  total += arr[Mesh.ARRAY_INDEX].size()/3
 return total
func run():
 var data = JSON.parse_string(FileAccess.get_file_as_string("res://manifest.json"))
 for species in data.species_ids:
  var filename = "res://%s_citizens.glb" % species
  var scene = load(filename)
  ck(scene is PackedScene, filename)
  if not scene: continue
  var pack = scene.instantiate()
  root.add_child(pack)
  var original:AnimationPlayer = pack.get_node("AnimationPlayer")
  for r in data.models:
   if r.species_id != species: continue
   var actor:Node3D = pack.get_node(r.r0_node)
   var lod:MeshInstance3D = pack.get_node(r.r1_node)
   var bones:Skeleton3D=actor.get_node("Skeleton3D")
   var mesh:MeshInstance3D=bones.get_node(r.r0_mesh)
   ck(actor.position.is_zero_approx(),r.id+" ground origin")
   ck(bones.get_bone_count()==int(r.bones),r.id+" bones")
   ck(tri(mesh)==int(r.r0_triangles),r.id+" tri0")
   ck(tri(lod)==int(r.r1_triangles),r.id+" tri1")
   ck(mesh.skin!=null,r.id+" skin")
   var lib = AnimationLibrary.new()
   for clipname in ["idle","walk"]:
    var clip=original.get_animation(r.id+"__"+clipname).duplicate()
    var pref = r.id+"/"
    for t in range(clip.get_track_count()-1,-1,-1):
     var query=String(clip.track_get_path(t))
     if query.begins_with(pref):
      clip.track_set_path(t,NodePath(query.substr(pref.length())))
     else:
      clip.remove_track(t)
    ck(clip.get_track_count()>0,r.id+" track")
    lib.add_animation(clipname,clip)
   pack.remove_child(actor)
   root.add_child(actor)
   var anim=AnimationPlayer.new()
   actor.add_child(anim)
   anim.root_node=NodePath("..")
   anim.add_animation_library("",lib)
   anim.play("walk")
   anim.seek(0.0,true)
   var i=bones.find_bone("thigh.L")
   ck(i>=0,r.id+" thigh")
   var a=bones.get_bone_pose_rotation(i)
   anim.seek(0.25,true)
   var b=bones.get_bone_pose_rotation(i)
   ck(not a.is_equal_approx(b),r.id+" local walk")
   anim.play("idle")
   anim.seek(0.0,true)
   i=bones.find_bone("head")
   a=bones.get_bone_pose_rotation(i)
   anim.seek(0.25,true)
   b=bones.get_bone_pose_rotation(i)
   ck(not a.is_equal_approx(b),r.id+" local idle")
   actor.free()
  pack.free()
 print("GODOT_CITIZEN_QA ",checks," checks, ",failures," failures")
 quit(1 if failures else 0)
