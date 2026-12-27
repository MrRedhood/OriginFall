extends SceneTree
func _initialize()->void:
	var rows=JSON.parse_string(FileAccess.get_file_as_string("res://data/natural_asset_bindings.json"))
	var paths:Dictionary={}
	var errors:=0
	var total:=0
	for row in rows:
		var path:String="res://natural_assets/"+str(row.path).get_file()
		if not paths.has(path):paths[path]=[]
		paths[path].append(row.id)
	for path in paths:
		var s:=load(path) as PackedScene
		if s==null:errors+=1;continue
		var root_node:=s.instantiate()
		for id in paths[path]:
			var n:=root_node.find_child(id+"_R1",true,false)
			if n==null or not n is MeshInstance3D:push_error(path+" missing "+id);errors+=1
			else:total+=1
		root_node.free()
	print("ENVIRONMENT ASSETS ",total," exact existing named R1 meshes across ",paths.size()," packs")
	print("FAILURES=",errors)
	quit(1 if errors else 0)
