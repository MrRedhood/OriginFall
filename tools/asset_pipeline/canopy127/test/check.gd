extends SceneTree
var counts={}
func collect(n):
 if n is MeshInstance3D:
  assert(n.mesh.get_surface_count()==1)
  counts[n.name]=n.mesh.get_faces().size()/3
 for c in n.get_children():collect(c)
func _init():
 var scene=load("res://Canopy_Platform_Dwellings_127.glb").instantiate()
 collect(scene)
 print(JSON.stringify(counts))
 scene.free()
 quit()
