extends SceneTree
var checks=0
var failed=0
func ck(c:bool,msg:String):
	checks+=1
	if not c:
		failed+=1
		push_error(msg)
func collect(n:Node,t:String,out:Array):
	if n.is_class(t):out.append(n)
	for ch in n.get_children():collect(ch,t,out)
func getone(n:Node,t:String)->Node:
	var a=[]
	collect(n,t,a)
	ck(a.size()==1,t+" exactly one")
	return a[0] if a.size()==1 else null
func model(n:Node,suffix:String)->MeshInstance3D:
	var a=[]
	collect(n,"MeshInstance3D",a)
	ck(a.size()==2,"two exact LODs")
	for x in a:
		if str(x.name).ends_with(suffix):return x
	return null
func verify(r:Dictionary):
	var aid:String=r.id
	var a:PackedScene=load("res://before/"+aid+".glb")
	var b:PackedScene=load("res://after/"+aid+".glb")
	ck(a!=null and b!=null,aid+" both real imports")
	if not a or not b:return
	var old=a.instantiate()
	var fresh=b.instantiate()
	root.add_child(old)
	root.add_child(fresh)
	var os:Skeleton3D=getone(old,"Skeleton3D")
	var ns:Skeleton3D=getone(fresh,"Skeleton3D")
	var op:AnimationPlayer=getone(old,"AnimationPlayer")
	var np:AnimationPlayer=getone(fresh,"AnimationPlayer")
	var old0=model(old,"__R0")
	var old1=model(old,"__R1")
	var new1=model(fresh,"__R1")
	var new0=model(fresh,"__R0")
	if not os or not ns or not op or not np or not old0 or not old1 or not new1 or not new0:return
	ck(os.get_bone_count()==18 and ns.get_bone_count()==18,aid+" bones")
	for i in 18:
		ck(os.get_bone_name(i)==ns.get_bone_name(i),aid+" bone name")
		ck(os.get_bone_rest(i).is_equal_approx(ns.get_bone_rest(i)),aid+" bone rest")
	ck(old1.mesh.get_surface_count()==new1.mesh.get_surface_count(),aid+" R1 surfaces exact")
	for i in old1.mesh.get_surface_count():
		var x=old1.mesh.surface_get_arrays(i)
		var y=new1.mesh.surface_get_arrays(i)
		for k in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_TEX_UV,Mesh.ARRAY_BONES,Mesh.ARRAY_WEIGHTS,Mesh.ARRAY_INDEX]:
			ck(x[k]==y[k],aid+" exact R1 imported array "+str(k))
	var triangles=0
	var cloth=0
	var layer_triangles=0
	var preserved=0
	var old_surfaces:Dictionary={}
	for i in old0.mesh.get_surface_count():
		var name:String=str(old0.mesh.surface_get_material(i).resource_name)
		old_surfaces[name]=i
	for i in new0.mesh.get_surface_count():
		var ar=new0.mesh.surface_get_arrays(i)
		var count:int=ar[Mesh.ARRAY_INDEX].size()/3
		triangles+=count
		var mat=new0.mesh.surface_get_material(i)
		ck(mat is BaseMaterial3D,aid+" R0 PBR")
		var nm=str(mat.resource_name)
		if nm.ends_with("_practical_base_close") or nm.ends_with("_practical_outer_close") or nm.ends_with("_practical_bound_edge_close"):
			cloth+=1
			ck(mat.normal_enabled and mat.normal_texture!=null and mat.albedo_texture!=null,aid+" real woven PBR maps")
			for t in [mat.albedo_texture,mat.normal_texture]:
				ck(t!=null and t.get_width()==256 and t.get_height()==256,aid+" bounded cloth map")
				ck(t.get_image().has_mipmaps(),aid+" actual cloth mipmap")
			ck(mat.texture_repeat,aid+" actual repeating weave")
			if not nm.ends_with("_practical_base_close"):layer_triangles+=count
		elif not nm.ends_with("_cloth_seam"):
			ck(old_surfaces.has(nm),aid+" exact noncloth original surface identity")
			if old_surfaces.has(nm):
				var prior=old0.mesh.surface_get_arrays(old_surfaces[nm])
				for k in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_TEX_UV,Mesh.ARRAY_BONES,Mesh.ARRAY_WEIGHTS,Mesh.ARRAY_INDEX]:
					ck(ar[k]==prior[k],aid+" exact noncloth R0 imported array "+str(k))
				preserved+=1
		for v in ar[Mesh.ARRAY_VERTEX]:ck(v.is_finite(),aid+" finite R0 vertex")
	ck(preserved==9 and cloth==3 and triangles==int(r.triangles[0]) and triangles<=10000,aid+" nine noncloth surfaces + fitted garment budget")
	ck(layer_triangles==triangles-int(r.old_triangles[0]) and layer_triangles==int(r.new_layer_triangles) and layer_triangles>=500,aid+" actual additional fitted geometry")
	ck(op.get_animation_list()==np.get_animation_list(),aid+" animation names native")
	var samples=0
	for nm in ["idle","walk"]:
		ck(op.has_animation(nm) and np.has_animation(nm),aid+" native clip")
		op.play(nm)
		np.play(nm)
		op.advance(0)
		np.advance(0)
		var tmax=op.get_animation(nm).length
		ck(is_equal_approx(tmax,np.get_animation(nm).length),aid+" clip duration")
		for t in [0.,.15,.35,.55,.77,.95]:
			op.seek(t*tmax,true)
			np.seek(t*tmax,true)
			os.force_update_all_bone_transforms()
			ns.force_update_all_bone_transforms()
			for i in 18:
				ck(os.get_bone_global_pose(i).is_equal_approx(ns.get_bone_global_pose(i)),aid+" exact native pose")
			# Actual imported skin weights/bone pose produce finite points:
			# sample the first 20 vertices of every R0 surface at each time.
			for i in new0.mesh.get_surface_count():
				var ar=new0.mesh.surface_get_arrays(i)
				var skin:Skin=new0.skin
				var vs:PackedVector3Array=ar[Mesh.ARRAY_VERTEX]
				var j:PackedInt32Array=ar[Mesh.ARRAY_BONES]
				var w:PackedFloat32Array=ar[Mesh.ARRAY_WEIGHTS]
				var stride=j.size()/vs.size()
				for k in mini(20,vs.size()):
					var v=Vector3.ZERO
					for z in stride:
						var joint=j[k*stride+z]
						var bn=skin.get_bind_bone(joint)
						if bn<0:bn=ns.find_bone(skin.get_bind_name(joint))
						ck(bn>=0 and bn<18,aid+" valid skin binding")
						if bn>=0 and bn<18:
							v+=(ns.get_bone_global_pose(bn)*skin.get_bind_pose(joint)*vs[k])*w[k*stride+z]
					ck(v.is_finite() and v.length()<3.0,aid+" bounded animated skin point")
					samples+=1
	print("PRACTICAL_GARMENT_IMPORT",aid,"triangles",triangles,"samples",samples)
	old.queue_free()
	fresh.queue_free()
func _initialize():call_deferred("run")
func run():
	var d=JSON.parse_string(FileAccess.get_file_as_string("res://manifest.json"))
	ck(d is Dictionary and d.get("records") is Array and d.records.size()==3,"Exactly three nonfounder comparison records")
	if not d is Dictionary or not d.get("records") is Array or d.records.size()!=3:
		quit(1);return
	var ids:Dictionary={}
	for r in d.records:
		ck(r.id in ["CIT-SPC-000001-adult-male-02","CIT-SPC-000001-elder-male-01","CIT-SPC-000001-elder-female-01"] and not ids.has(r.id),"Exact independent comparison identity")
		ids[r.id]=true
		verify(r)
		await process_frame
	print("PRACTICAL_GARMENT_IMPORT_QA ",checks," checks ",failed," failed")
	quit(1 if failed else 0)
