extends SceneTree
var errors := 0
var checks := 0
func ck(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		errors += 1
		print("FAIL: ", label)
func _initialize() -> void:
	for sid in range(6, 11):
		for tier in range(2):
			var p := "res://packs/SPC-%06d_R%d.glb" % [sid,tier]
			var pack := load(p) as PackedScene
			ck(pack != null,p)
			if pack == null: continue
			var scene := pack.instantiate()
			ck(scene.get_child_count() >= 8, p+" nodes")
			var animplayer := scene.find_child("*AnimationPlayer*",true,false) as AnimationPlayer
			ck(animplayer != null,p+" animplayer")
			for stage in ["adult","child"]:
				for sex in ["male","female"]:
					for varia in [1,2]:
						var id := "CIT-SPC-%06d-%s-%s-%02d" % [sid,stage,sex,varia]
						if tier==1: id += "_R1"
						var actor := scene.find_child(id,true,false) as Node3D
						ck(actor != null,p+" "+id)
						if actor == null:continue
						ck(actor.position.is_zero_approx(),id+" root local origin")
						var skel := actor.find_children("*","Skeleton3D",true,false)
						ck(skel.size()==1,id+" skeleton")
						if skel.size()==1: ck(skel[0].get_bone_count()==18,id+" bones")
						var meshes := actor.find_children("*","MeshInstance3D",true,false)
						ck(meshes.size()==1,id+" one mesh")
						if meshes.size()==1:
							var tris := 0
							var mesh: ArrayMesh = meshes[0].mesh
							for surface in range(mesh.get_surface_count()):
								tris += mesh.surface_get_array_index_len(surface)/3
							ck(tris > 0 and tris <= (1500 if tier==0 else 500),id+" triangles "+str(tris))
						if animplayer != null:
							for clip in ["Idle","Walk"]:
								ck(animplayer.has_animation(id+"_"+clip),id+" animation "+clip)
								if animplayer.has_animation(id+"_"+clip):
									var a := animplayer.get_animation(id+"_"+clip)
									ck(a.get_track_count()>0 and a.length>0,id+" actual keys "+clip)
			scene.free()
	print("Citizen Godot import checks: ",checks,"; failures: ",errors)
	quit(1 if errors else 0)
