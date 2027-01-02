extends SceneTree
const Policy=preload("res://game/scripts/vegetation_lod_policy.gd")
const Motion=preload("res://vegetation_motion.gd")
const Journal=preload("res://vegetation_state.gd")
const EXPECTED={
	"PLT-000001":[200,149,84],
	"PLT-000026":[184,137,72],
	"PLT-000028":[176,131,103],
	"PLT-000029":[184,137,85],
	"PLT-000052":[184,136,77],
	"PLT-000055":[280,199,91],
	"PLT-000147":[152,113,92],
	"PLT-000149":[196,146,109]
}
var checks:=0
var fails:=0
func ck(ok:bool,label:String)->void:
	checks+=1
	if not ok:fails+=1;printerr("FAIL: ",label)
func _initialize()->void:call_deferred("run")
func tris(mesh:Mesh)->int:
	var total:=0
	for i in mesh.get_surface_count():
		var n:int=mesh.surface_get_array_index_len(i)
		total+=(n if n>0 else mesh.surface_get_array_len(i))/3
	return total
func find_mesh(model:Node,name:String)->MeshInstance3D:
	var found:=model.find_child(name,true,false) as MeshInstance3D
	if found==null:found=model.find_child(name.replace("-","_"),true,false) as MeshInstance3D
	return found
func run()->void:
	var compact:bool=ProjectSettings.get_setting("application/config/v1_content_tier","legacy")=="v1"
	var future:bool=compact and not "--baseline" in OS.get_cmdline_user_args()
	var policy:=Policy.new()
	ck(policy.mobile_far.size()==(10 if future else 4 if compact else 0),"exact current+future admitted compact roles")
	var motion:=Motion.new();var journal:=Journal.new(20261230)
	var data:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/vegetation_motion_bindings.json"))
	var rows:Array=[]
	var weighted_before:=0;var weighted_after:=0
	for id in EXPECTED:
		var spec:Array=EXPECTED[id]
		var d:Dictionary=data[id]
		var pack:=load("res://natural_assets/"+d.pack) as PackedScene
		ck(pack!=null,"actual texture-capped source pack "+id)
		if pack==null:continue
		var model:=pack.instantiate()
		var r0:=find_mesh(model,id+"_R0");var r1:=find_mesh(model,id+"_R1");var original:=find_mesh(model,id+"_R2")
		ck(r0!=null and r1!=null and original!=null,"all actual original tiers preserved "+id)
		if r1==null or original==null:model.free();continue
		ck(tris(r1.mesh)==spec[0] and tris(original.mesh)==6,"original R1 and excluded6-card exact "+id)
		var admit:bool=compact and ((future and id!="PLT-000052") or id=="PLT-000055")
		ck(policy.allowed(id,"R2")==admit,"actual compact admission "+id)
		ck(policy.select(id,"low",Vector2i.ZERO,Vector2i.ZERO,true,true)=="R1","Preserve actual authored close tree even in Performance "+id)
		ck(policy.select(id,"low",Vector2i(3,0),Vector2i.ZERO,true,true)=="R1","Retain original authored R1 where only synthetic far sibling exists "+id)
		ck(policy.select(id,"low",Vector2i(2,2),Vector2i.ZERO,false,true)=="R1","immature/falling lifecycle not replaced "+id)
		ck(policy.select(id,"balanced",Vector2i.ZERO,Vector2i.ZERO,true,true)==("R0" if policy.allowed(id,"R0") else "R1"),"Balanced close audited authored R0 or exact R1 "+id)
		var selected:=r1.mesh
		weighted_before+=int(spec[0])*int(spec[2])
		if admit:
			var far:=find_mesh(model,policy.mesh_name(id,"R2"))
			ck(far!=null and far.mesh!=original.mesh and policy.validate_mobile_mesh(id,d.pack,far.mesh),"actual versioned geometric far node "+id)
			if far==null:model.free();continue
			selected=far.mesh
			ck(tris(selected)==spec[1] and selected.get_surface_count()==r1.mesh.get_surface_count() and far.transform.is_equal_approx(r1.transform),"exact tris/material count/pivot "+id)
			var bounds:Vector3=selected.get_aabb().size/r1.mesh.get_aabb().size
			ck(bounds.x>=.65 and bounds.x<=1.35 and bounds.y>=.85 and bounds.y<=1.15 and bounds.z>=.65 and bounds.z<=1.35,"actual imported silhouette bounds "+id)
			var animated:=motion.build_mesh(selected,d,"R2",true)
			ck(animated!=selected,"actual geometric far can animate "+id)
			for s in selected.get_surface_count():
				var far_mat:=selected.surface_get_material(s) as StandardMaterial3D
				var near_mat:=r1.mesh.surface_get_material(s) as StandardMaterial3D
				var shader:=animated.surface_get_material(s) as ShaderMaterial
				ck(far_mat!=null and near_mat!=null and far_mat.albedo_texture==near_mat.albedo_texture and far_mat.transparency==near_mat.transparency,"exact original albedo/alpha material "+id)
				var seasonal:bool=d.get("phenology","")=="temperate_deciduous" and far_mat.transparency==BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
				ck(shader!=null and shader.get_shader_parameter("base_texture")==far_mat.albedo_texture and shader.get_shader_parameter("seasonal_canopy")==seasonal,"actual leaf vs wood semantics "+id)
				var uv:PackedVector2Array=selected.surface_get_arrays(s)[Mesh.ARRAY_TEX_UV]
				ck(not uv.is_empty() and uv.size()==selected.surface_get_array_len(s),"actual preserved UV channel "+id)
				motion.update_weather(animated,{"season_slot":3,"local_year_day":335},1.0,false)
				if seasonal:ck(float(shader.get_shader_parameter("canopy_fraction"))==0.0,"winter deciduous leaves drop "+id)
				else:ck(not bool(shader.get_shader_parameter("seasonal_canopy")),"wood/nondeciduous surface never dropped "+id)
				motion.update_weather(animated,{"season_slot":1,"local_year_day":150},2.0,true)
				if seasonal:ck(float(shader.get_shader_parameter("canopy_fraction"))==1.0,"summer canopy restored "+id)
			ck(not policy.validate_mobile_mesh(id,d.pack,original.mesh),"old6-card never misidentified as geometric role "+id)
		else:ck(find_mesh(model,id+"_R2_mobile_v1")==null,"baseline lacks new sibling "+id)
		weighted_after+=tris(selected)*int(spec[2])
		var source_id:String="PLANT:20261230:"+id
		if bool(d.can_fell):
			ck(journal.transition_accepted(source_id,id,"fell",0.0,1.4),"actual accepted source-specific fall journal "+id)
			var v:Dictionary=journal.visual(source_id,id,2.0)
			ck(v.mesh==id+"_R1" and v.state=="falling" and float(v.fall_angle)>0.0,"actual falling lifecycle retains R1 "+id)
		else:
			ck(not journal.transition_accepted(source_id,id,"fell",0.0,1.4),"herb cannot become a felling tree "+id)
			ck(journal.visual(source_id,id,2.0).mesh==id+"_R1","non-tree normal lifecycle exact "+id)
		rows.append({"id":id,"chosen":tris(selected),"R1":tris(r1.mesh),"old_crosscard":tris(original.mesh),"surfaces":selected.get_surface_count()})
		model.free()
	# Explicit legacy tier never loads mobile canopy from even this candidate data.
	ProjectSettings.set_setting("application/config/v1_content_tier","legacy")
	var legacy:=Policy.new()
	for id in EXPECTED:ck(not legacy.allowed(id,"R2") and legacy.select(id,"low",Vector2i(2,2),Vector2i.ZERO,true,true)=="R1","no legacy override "+id)
	ck(weighted_before==138812 and weighted_after==(106105 if future else 131441 if compact else 138812),"measured weighted top8 source geometry projection")
	print("TOP8_CANOPY_POLICY_QA checks=",checks," failures=",fails," candidate=",future," weighted_before=",weighted_before," weighted_after=",weighted_after," roles=",JSON.stringify(rows))
	quit(int(fails>0))
