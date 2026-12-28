extends SceneTree
var errors := 0
var checks := 0
func ck(ok: bool,label:String)->void:
	checks += 1
	if not ok:
		errors += 1
		print("FAIL: ",label)
func _initialize() -> void:
	for sid in range(6,11):
		var registry = JSON.parse_string(FileAccess.get_file_as_string("res://registry/SPC-%06d.json" % sid))
		ck(registry is Dictionary,"source registry "+str(sid))
		for tier in range(2):
			var p := "res://packs/SPC-%06d_R%d.glb" % [sid,tier]
			var pack := load(p) as PackedScene
			ck(pack!=null,p)
			if not pack: continue
			var scene := pack.instantiate()
			ck(scene.get_child_count()>=8,p+" nodes")
			var animplayer:=scene.find_child("*AnimationPlayer*",true,false) as AnimationPlayer
			ck(animplayer!=null,p+" animations")
			for stage in ["adult","child"]:
				for sex in ["male","female"]:
					for varia in [1,2]:
						var id := "CIT-SPC-%06d-%s-%s-%02d" % [sid,stage,sex,varia]
						if tier==1: id+="_R1"
						var actor:=scene.find_child(id,true,false) as Node3D
						ck(actor!=null,id+" root")
						if not actor:continue
						ck(actor.position.is_zero_approx(),id+" ground origin")
						var skel:=actor.find_children("*","Skeleton3D",true,false)
						ck(skel.size()==1,id+" skeleton")
						if skel.size()==1:ck(skel[0].get_bone_count()==18,id+" bones")
						var meshes:=actor.find_children("*","MeshInstance3D",true,false)
						ck(meshes.size()==1,id+" one mesh")
						if meshes.size()==1:
							var tris:=0
							var mesh:ArrayMesh=meshes[0].mesh
							var cloth := false
							var normalized := true
							var surface_count:=mesh.get_surface_count()
							for surface in range(surface_count):
								tris+=mesh.surface_get_array_index_len(surface)/3
								var arrays:=mesh.surface_get_arrays(surface)
								var m:=mesh.surface_get_material(surface) as StandardMaterial3D
								if m and m.resource_name.begins_with("woven_outer"):
									cloth = m.albedo_texture != null and m.albedo_color != Color.WHITE and m.normal_enabled and m.vertex_color_use_as_albedo
								var w:PackedFloat32Array=arrays[Mesh.ARRAY_WEIGHTS]
								if w.size()%4!=0 or w.size()==0:normalized=false
								for i in range(0,w.size(),4):
									if abs(w[i]+w[i+1]+w[i+2]+w[i+3]-1.0)>0.005:normalized=false
							ck(tris>0 and tris<=(10000 if tier==0 else 1000),id+" geometry "+str(tris))
							var canonical_id=id.trim_suffix("_R1")
							ck(tris==int(registry.archetypes[canonical_id]["R"+str(tier)].triangles),id+" exact manifest triangles")
							ck(cloth,id+" textured cloth palette")
							ck(normalized,id+" normalized skin weights")
							ck(surface_count<=(9 if tier==0 else 5),id+" material draw count "+str(surface_count))
						if animplayer:
							for clip in ["Idle","Walk"]:
								ck(animplayer.has_animation(id+"_"+clip),id+" "+clip)
								if animplayer.has_animation(id+"_"+clip):
									var a:=animplayer.get_animation(id+"_"+clip)
									ck(a.get_track_count()>0 and a.length>0,id+" actual keys")
			scene.free()
	print("Citizen Godot import checks: ",checks,"; failures: ",errors)
	quit(1 if errors else 0)
