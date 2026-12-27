extends SceneTree
var counts={}
var placed=Node3D.new()
func _init():
 run.call_deferred()
func run():
 root.add_child(placed)
 for file in DirAccess.get_files_at("res://"):
  if not file.ends_with(".glb"):continue
  var scene=load("res://"+file).instantiate()
  var ids={}
  counts={}
  for m in scene.find_children("*","MeshInstance3D",true,false):
   assert(m.transform.is_equal_approx(Transform3D.IDENTITY))
   assert(m.mesh.get_surface_count()==1)
   var id=str(m.name).split("_")[0]
   ids[id]=ids.get(id,0)+1
   var single=MeshInstance3D.new()
   single.mesh=m.mesh
   placed.add_child(single)
   single.position=Vector3(27,0,10)
   assert(placed.get_child_count()==1 and single.get_child_count()==0 and single.global_position.x==27 and single.mesh.get_faces().size()>0)
   counts[m.name]=single.mesh.get_faces().size()/3
   single.free()
  assert(ids.size()==10 and counts.size()==60)
  for id in ids:assert(ids[id]==6)
  print(file.get_basename().get_slice("_",file.get_basename().count("_"))+"|"+JSON.stringify(counts))
  scene.free()
 quit()
