extends SceneTree
func _initialize()->void:
	var expected:={"Wild_Fruits_Flora_001.glb":"PLT-000001_R1","Wild_Fruits_Flora_003.glb":"PLT-000026_R1","Botanical_Herbs_Flora_006.glb":"PLT-000055_R1","Fiber_Woodland_Flora_015.glb":"PLT-000147_R1","Legacy_Natural_Terrain_014.glb":"TRN-000014_R1","Legacy_Ores_011.glb":"PRS-000144_R1","Legacy_Rocks_010.glb":"PRS-000129_R1","Priority_Resources_Geology_001.glb":"PRS-000003_R1"}
	var errors:=0
	for name in expected:
		var p:PackedScene=load("res://natural_assets/"+name)
		if p==null:errors+=1;continue
		var node:=p.instantiate()
		var m:=node.find_child(expected[name],true,false)
		if m==null or not m is MeshInstance3D:push_error(name+" missing exact named mesh");errors+=1
		else:print(name," => ",m.name," surfaces=",m.mesh.get_surface_count())
		node.free()
	print("ASSET FAILURES=",errors)
	quit(1 if errors else 0)
