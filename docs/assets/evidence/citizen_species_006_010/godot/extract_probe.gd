extends SceneTree
func _initialize():
	call_deferred("run")
func run():
	var count := 0
	for sid in range(6,11):
		for tier in range(2):
			var p := load("res://packs/SPC-%06d_R%d.glb" % [sid,tier]) as PackedScene
			var scene := p.instantiate()
			var ap := scene.find_child("*AnimationPlayer*",true,false) as AnimationPlayer
			for stage in ["adult","child"]:
				for sex in ["male","female"]:
					for variant in [1,2]:
						var id := "CIT-SPC-%06d-%s-%s-%02d" % [sid,stage,sex,variant]
						if tier == 1:id += "_R1"
						var actor := scene.find_child(id,true,false) as Node3D
						var instance := actor.duplicate() as Node3D
						root.add_child(instance)
						var player := AnimationPlayer.new()
						instance.add_child(player)
						player.root_node = NodePath("..")
						var lib := AnimationLibrary.new()
						var prefix := id + "/"
						for clip_name in ["Idle","Walk"]:
							var clip := ap.get_animation(id+"_"+clip_name).duplicate(true) as Animation
							for j in range(clip.get_track_count()-1,-1,-1):
								var path := str(clip.track_get_path(j))
								if not path.begins_with(prefix):clip.remove_track(j)
								else:clip.track_set_path(j,NodePath(path.trim_prefix(prefix)))
							assert(clip.get_track_count()>0)
							lib.add_animation(clip_name,clip)
						player.add_animation_library("",lib)
						var skel := instance.find_child("Skeleton3D",true,false) as Skeleton3D
						var bone := skel.find_bone("upper_leg.L")
						player.play("Walk");player.seek(0.0,true);player.advance(0.0)
						var initial := skel.get_bone_pose_rotation(bone)
						player.seek(0.5,true);player.advance(0.0)
						var later := skel.get_bone_pose_rotation(bone)
						if initial.is_equal_approx(later):
							push_error("No sampled gait motion in "+id)
							quit(1)
							return
						count += 1
						instance.free()
			scene.free()
	print("Independent actor extracted and sampled animated gait: ",count,"/80; failures 0")
	quit()
