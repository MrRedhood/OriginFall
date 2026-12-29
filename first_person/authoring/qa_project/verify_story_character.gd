extends SceneTree
var checks := 0
var fails := 0
func require_ok(condition: bool, msg: String) -> void:
	checks += 1
	if not condition:
		fails += 1
		push_error(msg)
func _initialize() -> void:
	call_deferred("run")
func find_type(node: Node, kind: String) -> Array[Node]:
	var result: Array[Node] = []
	if node.is_class(kind):
		result.append(node)
	for child in node.get_children():
		result.append_array(find_type(child, kind))
	return result
func run() -> void:
	var args := OS.get_cmdline_user_args()
	var dir := args[0] if args.size() else ProjectSettings.globalize_path("../runtime")
	var names := DirAccess.get_files_at(dir)
	var tested := 0
	for file in names:
		if not file.ends_with(".glb"): continue
		var document := GLTFDocument.new()
		var state := GLTFState.new()
		var err := document.append_from_file(dir.path_join(file),state)
		require_ok(err == OK, file + " append")
		if err != OK: continue
		var scene := document.generate_scene(state)
		require_ok(scene != null,file + " scene")
		if scene == null: continue
		root.add_child(scene)
		var skeletons := find_type(scene,"Skeleton3D")
		var players := find_type(scene,"AnimationPlayer")
		var meshes := find_type(scene,"MeshInstance3D")
		require_ok(skeletons.size()==1,file + " skeleton count")
		require_ok(players.size()>=1,file + " animation player")
		require_ok(meshes.size()>0,file + " meshes")
		if skeletons.size()!=1 or players.is_empty():
			scene.queue_free()
			await process_frame
			continue
		var skeleton := skeletons[0] as Skeleton3D
		require_ok(skeleton.get_bone_count()==53,file+" bone count")
		var player := players[0] as AnimationPlayer
		for clip in ["Idle","Walk","Run","Wave"]:
			require_ok(player.has_animation(clip),file+" missing "+clip)
			if not player.has_animation(clip): continue
			var anim := player.get_animation(clip)
			require_ok(anim.length>0.1,file+" duration "+clip)
			player.play(clip)
			player.seek(0.0,true)
			var before: Array[Quaternion] = []
			for bone in skeleton.get_bone_count(): before.append(skeleton.get_bone_pose_rotation(bone))
			player.seek(anim.length*0.24,true)
			var moved := false
			for bone in skeleton.get_bone_count():
				if absf(before[bone].dot(skeleton.get_bone_pose_rotation(bone))) < 0.99999: moved = true
			require_ok(moved,file+" actual bone motion "+clip)
		var shape_names: Array[String] = []
		for node in meshes:
			var m := node as MeshInstance3D
			require_ok(m.skin != null,file+" missing mesh skin")
			for i in m.get_blend_shape_count():
				shape_names.append(String(m.mesh.get_blend_shape_name(i)))
				m.set_blend_shape_value(i,0.75)
				require_ok(is_equal_approx(m.get_blend_shape_value(i),0.75),file+" shape set")
				m.set_blend_shape_value(i,0.0)
		if file.ends_with("_R0.glb"):
			for clip in ["Smile","Anger","Sadness","Blink","Speak"]:
				require_ok(player.has_animation(clip),file+" missing facial "+clip)
				if not player.has_animation(clip): continue
				var anim := player.get_animation(clip)
				var wanted: String = "MouthOpen" if clip == "Speak" else String(clip)
				player.play(clip)
				player.seek(anim.length*0.45,true)
				var moved := false
				for node in meshes:
					var m := node as MeshInstance3D
					for i in m.get_blend_shape_count():
						if String(m.mesh.get_blend_shape_name(i)) == wanted and m.get_blend_shape_value(i)>0.1:
							moved = true
				require_ok(moved,file+" actual facial motion "+clip)
			for n in ["Smile","Anger","Sadness","Blink","MouthOpen"]:
				require_ok(shape_names.has(n),file+" expression "+n)
		else:
			require_ok(shape_names.is_empty(),file+" lower tier unexpected blend shapes")
		tested += 1
		scene.queue_free()
		await process_frame
	require_ok(tested>0,"no models tested")
	print("STORY_GODOT_QA files=%d checks=%d failures=%d" % [tested,checks,fails])
	quit(0 if fails==0 else 1)
