extends SceneTree
func _initialize():call_deferred("run")
func run():
 var d=JSON.parse_string(FileAccess.get_file_as_string("res://large_animal_close_manifest.json"))
 for r in d.records:
  var n=load("res://animal_assets/close/"+r.repository_path.get_file()).instantiate()
  var mesh=n.find_child(r.mesh,true,false) as MeshInstance3D
  assert(mesh!=null)
  var a=mesh.mesh.surface_get_arrays(0)
  print("LARGE_ANIMAL_IMPORT_VERTS ",r.id," ",a[Mesh.ARRAY_VERTEX].size()," ",a[Mesh.ARRAY_INDEX].size()/3)
  n.free()
 quit()
