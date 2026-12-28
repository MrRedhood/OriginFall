extends SceneTree
## Independently placeable, original rigid stock meshes; no gameplay grant.
var checks:=0
var failures:=0
func ck(c:bool,msg:String)->void:
	checks+=1
	if not c:failures+=1;push_error(msg)
func _initialize():call_deferred("run")
func meshes(n:Node,out:Array)->void:
	if n is MeshInstance3D:out.append(n)
	for ch in n.get_children():meshes(ch,out)
func run()->void:
	var manifest=JSON.parse_string(FileAccess.get_file_as_string("res://wild_feather_stock_art/manifest.json"))
	ck(manifest is Dictionary and manifest.get("records") is Array and manifest.records.size()==1,"Exactly one reserved wild feather stock visual")
	if not manifest is Dictionary or not manifest.get("records") is Array or manifest.records.size()!=1:quit(1);return
	var imported:=0
	var ids:Dictionary={}
	for r in manifest.records:
		ck(r.id in ["PRS-000203"] and not ids.has(r.id),"Exact distinct stock ID")
		ids[r.id]=true
		var pack:PackedScene=load("res://wild_feather_stock_art/"+str(r.pack).get_file())
		ck(pack!=null,"Actual GLB pack import "+r.id)
		if not pack:continue
		for tier in ["R0","R1","R2"]:
			var row:Dictionary=r.lods[tier]
			var instance:Node=pack.instantiate()
			var collection:Array=[];meshes(instance,collection)
			ck(collection.size()==3,"Actual separate tier mesh nodes")
			var selected:MeshInstance3D=null
			for obj in collection:
				if str(obj.name)==row.mesh:selected=obj
			ck(selected!=null,"Actual named model tier "+row.mesh)
			if selected==null:instance.free();continue
			# Extract exactly one independent asset, not all LODs in a
			# single placed object. Keep material resources on the mesh.
			if selected==instance:
				for ch in selected.get_children():ch.free()
			else:
				selected.get_parent().remove_child(selected)
				instance.free()
			root.add_child(selected)
			ck(selected.position.is_zero_approx() and selected.rotation.is_zero_approx() and selected.scale.is_equal_approx(Vector3.ONE),"Actual independent local placement transform")
			ck(selected.mesh is ArrayMesh and selected.mesh.get_surface_count()==1,"One drawable mobile material")
			var mesh:Mesh=selected.mesh
			var ar:Array=mesh.surface_get_arrays(0)
			var tris:int=ar[Mesh.ARRAY_INDEX].size()/3
			ck(tris==int(row.triangles) and tris<=[1100,350,130][int(tier.substr(1))],"Actual checked imported triangle budget")
			ck(ar[Mesh.ARRAY_VERTEX].size()==ar[Mesh.ARRAY_TEX_UV].size(),"Complete actual UV data")
			for vertex in ar[Mesh.ARRAY_VERTEX]:ck(vertex.is_finite(),"Finite source vertex")
			var bound:AABB=mesh.get_aabb()
			var predicted:Vector3=Vector3(row.dimensions_m[0],row.dimensions_m[2],row.dimensions_m[1])
			ck(bound.size.is_equal_approx(predicted) or (bound.size-predicted).length()<.00002,"Original measured mesh size")
			ck(absf(bound.position.y)<.00002,"Exact ground pivot in Godot")
			var mat:Material=mesh.surface_get_material(0)
			ck(mat is BaseMaterial3D,"Actual imported native PBR material")
			if mat is BaseMaterial3D:
				ck(mat.albedo_texture!=null and mat.normal_enabled and mat.normal_texture!=null and mat.roughness_texture!=null,"Actual original PBR textures")
				for tex in [mat.albedo_texture,mat.normal_texture,mat.roughness_texture]:
					ck(tex!=null and tex.get_width()==512 and tex.get_height()==512,"Compact actual shared texture")
					if tex:ck(tex.get_image().has_mipmaps(),"Actual mip-chain import")
			imported+=1
			selected.queue_free()
			await process_frame
		var icon:Texture2D=load("res://wild_feather_stock_art/"+str(r.icon.pack))
		ck(icon!=null and icon.get_size()==Vector2(128,128),"Actual exact individual 128-pixel icon")
	ck(imported==3,"All three independently placed render tiers")
	await process_frame
	print("WILD_FEATHER_MODELS_QA checks=",checks," failures=",failures," imported_tiers=",imported)
	quit(1 if failures else 0)
