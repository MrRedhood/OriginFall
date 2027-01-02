extends SceneTree
const Policy=preload("res://game/scripts/vegetation_lod_policy.gd")
const Motion=preload("res://vegetation_motion.gd")
var checks:=0
var failures:=0
func expect(ok:bool,msg:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(msg)
func tri_count(mesh:Mesh)->int:
	var n:=0
	for s in range(mesh.get_surface_count()):
		var a=mesh.surface_get_arrays(s)
		if a[Mesh.ARRAY_INDEX]!=null:n+=int(a[Mesh.ARRAY_INDEX].size()/3)
		else:n+=int(a[Mesh.ARRAY_VERTEX].size()/3)
	return n
func actual_mesh(root_node:Node,id:String,tier:String)->Mesh:
	var found:=root_node.find_child(id+"_"+tier,true,false) as MeshInstance3D
	return found.mesh if found!=null else null
func _initialize()->void:call_deferred("run")
func run()->void:
	var policy=Policy.new()
	var compact:bool=ProjectSettings.get_setting("application/config/v1_content_tier","legacy")=="v1"
	expect(policy.mobile_far.size()==(10 if compact else 0),"Only compact V1 admits versioned canopy")
	var data:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/vegetation_motion_bindings.json"))
	expect(data.size()==293 and policy.low_far.size()==100 and policy.high_near.size()==253,"Exact original policy catalog")
	expect(Policy.ring_tier("low",Vector2i(2,-1),Vector2i.ZERO)=="R2" and Policy.ring_tier("low",Vector2i(1,1),Vector2i.ZERO)=="R1","Far ring only")
	expect(Policy.ring_tier("balanced",Vector2i.ZERO,Vector2i.ZERO,true)=="R0" and Policy.ring_tier("balanced",Vector2i.ONE,Vector2i.ZERO,true)=="R1","Balanced prioritizes original central R0 with exact neighboring R1")
	expect(Policy.ring_tier("low",Vector2i.ZERO,Vector2i.ZERO,true)=="R1" and Policy.ring_tier("low",Vector2i.ONE,Vector2i.ZERO,true)=="R1","Compact close and adjacent chunks preserve authored R1")
	expect(policy.select("PLT-000001","low",Vector2i(2,2),Vector2i.ZERO,true,true)=="R1","Compact never substitutes a synthetic far sibling for original art")
	expect(Policy.ring_tier("high",Vector2i.ZERO,Vector2i.ZERO)=="R0" and Policy.ring_tier("high",Vector2i(-1,0),Vector2i.ZERO)=="R1","One central high detail chunk")
	expect(policy.select("PLT-000193","low",Vector2i(2,2),Vector2i.ZERO,false)=="R1","Never choose optional tier for lifecycle stages")
	expect(policy.select("PLT-000001","low",Vector2i(2,2),Vector2i.ZERO,true)==("R2" if compact else "R1"),"Baked summer crosscard excluded; compact admits exact geometric sibling only")
	expect(policy.select("PLT-000052","low",Vector2i(2,2),Vector2i.ZERO,true)=="R1","Fern silhouette regression held out in all tiers")
	expect(policy.select("UNKNOWN","high",Vector2i.ZERO,Vector2i.ZERO,true)=="R1","Unknown default")
	var pack_ids:Dictionary={}
	for id in data:
		var f:String=data[id].pack
		if not pack_ids.has(f):pack_ids[f]=[]
		pack_ids[f].append(id)
	var low_r1:=0;var low_r2:=0;var high_r1:=0;var high_r0:=0
	var billboard_count:=0;var forbidden_changed_atlas:=0
	var motion=Motion.new()
	for file in pack_ids:
		var pack=load("res://natural_assets/"+file) as PackedScene
		expect(pack!=null,"Actual GLB "+file)
		if pack==null:continue
		var model:=pack.instantiate()
		for id in pack_ids[file]:
			var r1:=actual_mesh(model,id,"R1")
			var r0:=actual_mesh(model,id,"R0")
			var r2:=actual_mesh(model,id,"R2")
			var approved_r2:=model.find_child(policy.mesh_name(id,"R2"),true,false) as MeshInstance3D
			expect(r1!=null and r0!=null and r2!=null,"Actual three authored tiers "+id)
			if r1==null or r0==null or r2==null:continue
			var base_count:=tri_count(r1)
			if policy.mobile_far.has(id):
				expect(approved_r2!=null and approved_r2.mesh!=r2 and policy.validate_mobile_mesh(id,file,approved_r2.mesh),"Exact imported versioned role "+id)
			if tri_count(r2)<=6:
				billboard_count+=1
				expect(not policy.allowed(id,"R2") or (approved_r2!=null and approved_r2.mesh!=r2 and policy.validate_mobile_mesh(id,file,approved_r2.mesh)),"Exclude planar/baked far tier "+id)
			for tier in ["R0","R2"]:
				if not policy.allowed(id,tier):continue
				if tier=="R2" and approved_r2==null:
					expect(false,"Admitted actual far mesh missing "+id);continue
				var m:Mesh=r0 if tier=="R0" else approved_r2.mesh
				var tri:=tri_count(m)
				expect(m.get_surface_count()==r1.get_surface_count(),"Actual surface count "+id+tier)
				for s in range(m.get_surface_count()):
					var a:=m.surface_get_material(s) as StandardMaterial3D
					var b:=r1.surface_get_material(s) as StandardMaterial3D
					expect(a!=null and b!=null and a.albedo_texture==b.albedo_texture and a.transparency==b.transparency,"Same actual texture/material "+id+tier)
					if a!=null and b!=null and a.albedo_texture!=b.albedo_texture:forbidden_changed_atlas+=1
				var base_box:=r1.get_aabb();var box:=m.get_aabb()
				var ratio:=box.size/base_box.size
				expect(ratio.y>=.85-.0001 and ratio.y<=1.15+.0001 and ratio.x>=.65-.0001 and ratio.x<=1.35+.0001 and ratio.z>=.65-.0001 and ratio.z<=1.35+.0001,"Actual compatible bounds "+id+tier)
				if tier=="R2":
					low_r1+=base_count;low_r2+=tri
					expect(tri<=base_count*.75,"Actual triangle reduction "+id)
					var animated:Mesh=motion.build_mesh(m,data[id],"R2",true)
					expect(animated!=m,"Actual geometric far tier can animate "+id)
					for s in range(animated.get_surface_count()):
						var mat:=animated.surface_get_material(s) as ShaderMaterial
						var original:=m.surface_get_material(s) as StandardMaterial3D
						expect(mat!=null and mat.get_shader_parameter("base_texture")==original.albedo_texture,"Exact wind texture "+id)
						var seasonal:bool=data[id].get("phenology","")=="temperate_deciduous" and original.transparency==BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
						expect(mat.get_shader_parameter("seasonal_canopy")==seasonal,"Far deciduous canopy preserved "+id)
				else:
					high_r1+=base_count;high_r0+=tri
					expect(tri>=base_count*1.3 and tri<=1000,"Actual near detail budget "+id)
		model.free()
		motion.update_active_weather({},0.0)
	expect(low_r1>low_r2 and high_r0>high_r1 and forbidden_changed_atlas==0,"Actual totals and exact shared textures")
	print("FLORA_LOD_POLICY ",JSON.stringify({"checks":checks,"failures":failures,"actual_packs":pack_ids.size(),"bindings":data.size(),"baked_or_planar_excluded":billboard_count,"low_R1_triangles":low_r1,"low_R2_triangles":low_r2,"high_R1_triangles":high_r1,"high_R0_triangles":high_r0,"changed_textures":forbidden_changed_atlas}))
	quit(1 if failures else 0)
