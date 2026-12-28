extends SceneTree
var checks=0
var failed=0
func ck(cond:bool, label:String):
	checks+=1
	if not cond:
		failed+=1
		push_error(label)
func collect(node:Node, wanted:String, out:Array):
	if node.is_class(wanted): out.append(node)
	for c in node.get_children(): collect(c,wanted,out)
func _initialize():
	call_deferred("run")
func run():
	var count=0
	for num in range(1,6):
		var path="res://citizens/SPC-%06d/"%num
		var names=DirAccess.get_files_at(path)
		for name in names:
			if not name.ends_with(".glb"): continue
			var rid=name.get_basename()
			var pack=load(path+name)
			ck(pack is PackedScene,rid+" import")
			if not pack is PackedScene: continue
			var node=pack.instantiate()
			root.add_child(node)
			count+=1
			var skels=[]; var mes=[]; var ap=[]
			collect(node,"Skeleton3D",skels);collect(node,"MeshInstance3D",mes);collect(node,"AnimationPlayer",ap)
			ck(skels.size()==1,rid+" skeleton")
			ck(mes.size()==2,rid+" both LOD meshes")
			ck(ap.size()==1,rid+" animation player")
			if skels.size()!=1 or mes.size()!=2 or ap.size()!=1:
				node.queue_free();continue
			var sk:Skeleton3D=skels[0]
			ck(sk.get_bone_count()==18,rid+" all bones")
			for bn in ["root","pelvis","spine","chest","neck","head","upper_arm.L","forearm.L","hand.L","thigh.L","shin.L","foot.L","upper_arm.R","forearm.R","hand.R","thigh.R","shin.R","foot.R"]:
				ck(sk.find_bone(bn)>=0,rid+" bone "+bn)
			var lods={}
			for m in mes:
				var tris=0
				for n in m.mesh.get_surface_count():
					var a=m.mesh.surface_get_arrays(n)
					ck(a[Mesh.ARRAY_VERTEX].size()>0,rid+" vertices")
					ck(a[Mesh.ARRAY_BONES].size()>0,rid+" skin joints")
					ck(a[Mesh.ARRAY_WEIGHTS].size()>0,rid+" skin weights")
					ck(a[Mesh.ARRAY_TEX_UV].size()==a[Mesh.ARRAY_VERTEX].size(),rid+" full UV")
					var mat=m.mesh.surface_get_material(n)
					ck(mat is BaseMaterial3D,rid+" imported material")
					if mat is BaseMaterial3D:
						var nm=str(mat.resource_name)
						if nm.ends_with("_practical_base_close") or nm.ends_with("_practical_outer_close") or nm.ends_with("_practical_bound_edge_close"):
							ck(rid in ["CIT-SPC-000001-adult-male-02","CIT-SPC-000001-elder-male-01","CIT-SPC-000001-elder-female-01"],rid+" approved nonfounder fitted garment")
							ck(mat.normal_enabled and mat.normal_texture!=null,rid+" practical normal")
							ck(mat.albedo_texture!=null,rid+" actual woven layer albedo")
							for tex in [mat.albedo_texture,mat.normal_texture]:
								ck(tex!=null and tex.get_width()==256 and tex.get_height()==256,rid+" bounded fitted close garment map")
						elif nm.ends_with("_body_woven_close") or nm.ends_with("_body_trouser_close") or nm.ends_with("_body_seam_close"):
							var founders=["CIT-SPC-000001-adult-male-01","CIT-SPC-000001-adult-female-01","CIT-SPC-000001-adult-female-02","CIT-SPC-000001-adult-female-03","CIT-SPC-000001-adult-female-04"]
							ck(rid in founders,rid+" founder-only close body cloth")
							ck(mat.normal_enabled and mat.normal_texture!=null,rid+" body normal")
							ck(mat.albedo_texture!=null,rid+" actual woven albedo")
							for tex in [mat.albedo_texture,mat.normal_texture]:
								ck(tex!=null and tex.get_width()==256 and tex.get_height()==256,rid+" bounded close cloth map")
						elif nm.ends_with("_refined_face_hair_atlas"):
							var founders=["CIT-SPC-000001-adult-male-01","CIT-SPC-000001-adult-female-01","CIT-SPC-000001-adult-female-02","CIT-SPC-000001-adult-female-03","CIT-SPC-000001-adult-female-04"]
							ck(rid in founders,rid+" founder-only close atlas")
							ck(mat.normal_enabled and mat.normal_texture!=null,rid+" atlas normal")
							ck(mat.albedo_texture!=null and mat.roughness_texture!=null,rid+" atlas PBR")
							for tex in [mat.albedo_texture,mat.normal_texture,mat.roughness_texture]:
								ck(tex!=null and tex.get_width()==512 and tex.get_height()==512,rid+" bounded close atlas")
						elif nm.ends_with("_skin") or nm.ends_with("_hair") or nm.ends_with("_hair_variation") or nm.ends_with("_woven_overgarment") or nm.ends_with("_trouser") or nm.ends_with("_cloth_seam") or nm.ends_with("_leather"):
							ck(mat.normal_enabled and mat.normal_texture!=null,rid+" PBR normal "+nm)
							if mat.normal_texture!=null:
								ck(mat.normal_texture.get_width()==128 and mat.normal_texture.get_height()==128,rid+" bounded normal image "+nm)
					tris+=a[Mesh.ARRAY_INDEX].size()/3 if a[Mesh.ARRAY_INDEX].size()>0 else a[Mesh.ARRAY_VERTEX].size()/3
				if str(m.name).ends_with("R0"):
					ck(tris>0 and tris<=10000,rid+" R0 triangles "+str(tris))
					lods[0]=true
				elif str(m.name).ends_with("R1"):
					ck(tris>0 and tris<=500,rid+" R1 triangles "+str(tris))
					lods[1]=true
			ck(lods.size()==2,rid+" exact lod role names")
			var player:AnimationPlayer=ap[0]
			for anim in ["idle","walk"]:
				ck(player.has_animation(anim),rid+" clip "+anim)
				if player.has_animation(anim):
					player.play(anim);player.advance(0)
					var bn=sk.find_bone("chest" if anim=="idle" else "thigh.L")
					var before=sk.get_bone_pose_rotation(bn)
					player.advance(.25)
					ck(not before.is_equal_approx(sk.get_bone_pose_rotation(bn)),rid+" genuine bone motion "+anim)
			node.queue_free()
			await process_frame
	print("CITIZEN_QA ",count," archetypes ",checks," checks ",failed," failed")
	quit(0 if failed==0 and count==46 else 1)

