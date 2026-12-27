extends SceneTree
func _init():
 run.call_deferred()
func run():
 var scene=load("res://"+OS.get_cmdline_user_args()[0]).instantiate()
 var meshes=scene.find_children("*","MeshInstance3D",true,false)
 var ids={}
 var placed=Node3D.new()
 root.add_child(placed)
 for m in meshes:
  assert(m.transform.is_equal_approx(Transform3D.IDENTITY))
  var id=str(m.name).split("_")[0]
  ids[id]=ids.get(id,0)+1
  var single=MeshInstance3D.new()
  single.mesh=m.mesh
  placed.add_child(single)
  single.position=Vector3(27,0,10)
  assert(placed.get_child_count()==1 and single.get_child_count()==0 and single.global_position.x==27 and single.mesh.get_faces().size()>0)
  single.free()
 assert(ids.size()==10 and meshes.size()==60)
 for id in ids:assert(ids[id]==6)
 print("PASS ",ids.size()," buildings, ",meshes.size()," isolated meshes")
 scene.free()
 quit()
