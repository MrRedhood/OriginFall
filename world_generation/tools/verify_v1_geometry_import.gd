extends SceneTree
## Run after Godot's normal import in a scratch project containing `geometry_case.json`
## and staged GLB files. Only verified model IDs are enumerated, never all assets.
var checks := 0
var failures := 0
var sampled_vertices := 0
var model_results: Array = []

func check(ok:bool, why:String)->void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",why)

func collect(n:Node, meshes:Dictionary, players:Array)->void:
	if n is MeshInstance3D:
		meshes[str(n.name)]=n
	elif n is AnimationPlayer:
		players.append(n)
	for child in n.get_children():
		collect(child,meshes,players)

func find_mesh(rows:Dictionary,name:String)->MeshInstance3D:
	for candidate in [name,name.replace("-","_")]:
		if rows.has(candidate):return rows[candidate] as MeshInstance3D
	return null

func resolve_skeleton(mesh:MeshInstance3D)->Skeleton3D:
	if mesh.skeleton.is_empty():return null
	return mesh.get_node_or_null(mesh.skeleton) as Skeleton3D

func bind_bone(skin:Skin, bind:int, skeleton:Skeleton3D)->int:
	if bind<0 or bind>=skin.get_bind_count():return -1
	var index:=skin.get_bind_bone(bind)
	if index<0:index=skeleton.find_bone(skin.get_bind_name(bind))
	return index

func mesh_checks(mesh:MeshInstance3D, expected:int, budget:int, require_skin:bool)->Dictionary:
	var triangles:=0
	var vertices:=0
	var weights_bad:=0
	var degenerates:=0
	var uv_invalid:=0
	var skeleton:=resolve_skeleton(mesh)
	if require_skin:
		check(mesh.skin!=null and skeleton!=null, str(mesh.name)+" imported skin")
	for surface in mesh.mesh.get_surface_count():
		var arrays:=mesh.mesh.surface_get_arrays(surface)
		var points:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
		var indices:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
		var mode:int=mesh.mesh.surface_get_primitive_type(surface)
		check(mode==Mesh.PRIMITIVE_TRIANGLES,str(mesh.name)+" imported triangle mode")
		vertices+=points.size()
		var count:int=indices.size() if not indices.is_empty() else points.size()
		check(count%3==0,str(mesh.name)+" index count")
		triangles+=count/3
		for i in range(0,count,3):
			var ia:int=indices[i] if not indices.is_empty() else i
			var ib:int=indices[i+1] if not indices.is_empty() else i+1
			var ic:int=indices[i+2] if not indices.is_empty() else i+2
			if ia<0 or ib<0 or ic<0 or ia>=points.size() or ib>=points.size() or ic>=points.size():
				degenerates+=1
				continue
			if ia==ib or ib==ic or ia==ic or (points[ib]-points[ia]).cross(points[ic]-points[ia]).length_squared()<=1e-18:
				degenerates+=1
		for idx in [Mesh.ARRAY_TEX_UV,Mesh.ARRAY_TEX_UV2]:
			if arrays[idx]!=null:
				for uv in arrays[idx]:
					if not uv.is_finite():uv_invalid+=1
		if require_skin and mesh.skin!=null and skeleton!=null:
			var bones:Variant=arrays[Mesh.ARRAY_BONES]
			var weights:Variant=arrays[Mesh.ARRAY_WEIGHTS]
			if bones==null or weights==null or bones.size()!=weights.size() or points.size()==0 or bones.size()%points.size()!=0:
				weights_bad+=points.size()
				continue
			var n:int=bones.size()/points.size()
			if n!=4 and n!=8:
				weights_bad+=points.size()
				continue
			for i in points.size():
				var total:=0.0
				var valid:=true
				for j in n:
					var w:float=weights[i*n+j]
					if not is_finite(w) or w<0.0:valid=false
					if bind_bone(mesh.skin,bones[i*n+j],skeleton)<0:valid=false
					total+=w
				if not valid or absf(total-1.0)>0.005:weights_bad+=1
	check(triangles==expected and triangles>0 and triangles<=budget,str(mesh.name)+" exact far triangle count "+str(triangles)+" expected "+str(expected))
	check(degenerates==0,str(mesh.name)+" nondegenerate")
	check(weights_bad==0,str(mesh.name)+" valid bone weights")
	check(uv_invalid==0,str(mesh.name)+" finite UVs")
	return {"triangles":triangles,"vertices":vertices,"invalid_skin_vertices":weights_bad,"degenerate":degenerates,"invalid_uv":uv_invalid}

func sample_skin(mesh:MeshInstance3D, players:Array, clips:Array)->Dictionary:
	var skel:=resolve_skeleton(mesh)
	if mesh.skin==null or skel==null:
		return {"clips":0,"poses":0,"sampled_vertices":0,"finite":false}
	var finite:=true
	var poses:=0
	var clip_count:=0
	var vertices:=0
	var available:Dictionary={}
	for player in players:
		for name in player.get_animation_list():
			available[str(name)]=player
	for clip in clips:
		check(available.has(str(clip)),str(mesh.name)+" imported clip "+str(clip))
		if not available.has(str(clip)):continue
		var player:AnimationPlayer=available[str(clip)]
		clip_count+=1
		var anim:=player.get_animation(str(clip))
		for fraction in [0.0,0.25,0.5,0.75]:
			player.play(str(clip))
			player.seek(anim.length*fraction,true)
			player.advance(0.0)
			skel.force_update_all_bone_transforms()
			poses+=1
			var transforms:Array[Transform3D]=[]
			for bind in mesh.skin.get_bind_count():
				var bone_idx:=bind_bone(mesh.skin,bind,skel)
				if bone_idx<0:
					finite=false;transforms.append(Transform3D.IDENTITY)
				else:
					transforms.append(skel.get_bone_global_pose(bone_idx)*mesh.skin.get_bind_pose(bind))
			for surface in mesh.mesh.get_surface_count():
				var arrays:=mesh.mesh.surface_get_arrays(surface)
				var points:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
				var bones:Variant=arrays[Mesh.ARRAY_BONES]
				var weights:Variant=arrays[Mesh.ARRAY_WEIGHTS]
				if bones==null or weights==null or len(points)==0:
					finite=false;continue
				var n:int=bones.size()/points.size()
				for i in points.size():
					var result:=Vector3.ZERO
					for j in n:
						var influence:int=bones[i*n+j]
						if influence<0 or influence>=transforms.size():finite=false;continue
						result+=(transforms[influence]*points[i])*float(weights[i*n+j])
					vertices+=1
					if not result.is_finite() or result.length()>10000.0:finite=false
		player.stop()
	check(finite,str(mesh.name)+" all sampled skeletal poses finite")
	sampled_vertices+=vertices
	return {"clips":clip_count,"poses":poses,"sampled_vertices":vertices,"finite":finite}

func _initialize()->void:
	call_deferred("_run")

func _run()->void:
	var doc:Variant=JSON.parse_string(FileAccess.get_file_as_string("res://geometry_case.json"))
	if not doc is Dictionary:
		printerr("Missing geometry_case.json");quit(1);return
	for pack in doc.packs:
		var resource:PackedScene=load(str(pack.path)) as PackedScene
		check(resource!=null,str(pack.path)+" import")
		if resource==null:continue
		var model:=resource.instantiate()
		root.add_child(model)
		var meshes:Dictionary={}
		var players:Array=[]
		collect(model,meshes,players)
		for spec in pack.models:
			var mesh:=find_mesh(meshes,str(spec.node))
			check(mesh!=null,str(spec.node)+" exact node")
			if mesh==null:continue
			var res:=mesh_checks(mesh,int(spec.triangles),int(spec.budget),bool(spec.skin))
			res["id"]=str(spec.id)
			if spec.skin:
				res["pose"]=sample_skin(mesh,players,spec.clips)
			model_results.append(res)
		model.free()
		resource=null
	for row in doc.get("buildings",[]):
		var scene:PackedScene=load(str(row.path)) as PackedScene
		check(scene!=null,str(row.path)+" building pack")
		if scene==null:continue
		var model:=scene.instantiate()
		root.add_child(model)
		var meshes:Dictionary={}
		collect(model,meshes,[])
		for spec in row.models:
			var mesh:=find_mesh(meshes,str(spec.node))
			check(mesh!=null,str(spec.node)+" building node")
			if mesh==null:continue
			var aabb:=mesh.mesh.get_aabb()
			check(absf(aabb.position.y-float(spec.min_y))<=0.001,str(spec.node)+" exact lower plane "+str(aabb.position.y))
			check(absf(aabb.get_center().x-float(spec.center_x))<=0.001 and absf(aabb.get_center().z-float(spec.center_z))<=0.001,str(spec.node)+" pivot center")
			mesh_checks(mesh,int(spec.triangles),int(spec.triangles),false)
		model.free()
	print("V1_GEOMETRY_IMPORT ",JSON.stringify({"checks":checks,"failures":failures,"sampled_vertices":sampled_vertices,"models":model_results}))
	quit(0 if failures==0 else 1)
