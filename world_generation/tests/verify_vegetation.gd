extends SceneTree
const State=preload("res://vegetation_state.gd")
const Motion=preload("res://vegetation_motion.gd")
var failed:=false
func check(condition:bool,message:String)->void:
	if not condition:
		failed=true;push_error(message)
func find_mesh(n:Node,id:String)->Mesh:
	if n is MeshInstance3D and str(n.name).replace("_","-")==id.replace("_","-"):return n.mesh
	for child in n.get_children():
		var mesh:=find_mesh(child,id)
		if mesh!=null:return mesh
	return null
func _initialize()->void:
	call_deferred("run")
func run()->void:
	var s=State.new(12345)
	check(s.bindings.size()==293,"Expected 271 PLT +22 CRP primary profiles")
	var tree="PLANT:12345:500:29";var herb="PLANT:12345:500:30"
	check(not s.harvest(tree,"PLT-000001",0,false,true),"Refused request changes no visual")
	check(s.harvest(tree,"PLT-000001",0,true,true,1.1),"Accepted tree fall")
	check(not s.harvest(tree,"PLT-000001",1,true,true),"Double logging refused")
	check(not s.transition_accepted(herb,"PLT-000008","fell",0),"Herb cannot fell")
	var a=s.visual(tree,"PLT-000001",0);var b=s.visual(tree,"PLT-000001",2.25);var c=s.visual(tree,"PLT-000001",9)
	check(is_zero_approx(a.fall_angle) and is_equal_approx(b.fall_angle,PI/4) and is_equal_approx(c.fall_angle,PI/2),"fall progression")
	check(c.state=="felled","Completed visual fell")
	var t:=Transform3D(Basis.IDENTITY,Vector3(10,4,8))
	var fallen=s.apply_visual(t,c)
	check(fallen.origin==t.origin and absf(fallen.basis.y.y)<0.001,"Fall pivot remains rooted")
	check(s.harvest(herb,"PLT-000008",1,true),"Herb harvest")
	check(s.visual(herb,"PLT-000008",2).mesh=="PLT-000008_harvested","Harvest uses checked mesh")
	check(not s.harvest(herb,"PLT-000008",2,true),"Repeated harvest refused")
	var serialized=JSON.parse_string(JSON.stringify(s.snapshot()))
	var loaded=State.new(12345)
	check(loaded.restore(serialized),"Save restore")
	check(loaded.visual(tree,"PLT-000001",9)==c,"Save preserved fall")
	check(not State.new(12346).restore(serialized),"Seed mismatch refused")
	check(loaded.transition_accepted(tree,"PLT-000001","remove",10),"Remove fallen canopy")
	check(not loaded.should_render(tree,"PLT-000001",11),"Hidden after removal across chunks")
	check(loaded.transition_accepted(tree,"PLT-000001","seedling",12),"Explicit ecology-authorized regrowth")
	check(loaded.visual(tree,"PLT-000001",13).mesh=="PLT-000001_seedling","Regrowth selects source mesh")
	check(loaded.transition_accepted(tree,"PLT-000001","mature",14),"Authorized growth")
	var packed=load("res://natural_assets/Wild_Fruits_Flora_001.glb") as PackedScene
	var model=packed.instantiate()
	var raw=find_mesh(model,"PLT-000001_R1")
	check(raw!=null and raw.get_surface_count()>0,"Existing GLB imported")
	var m=Motion.new()
	var deform=m.build_mesh(raw,s.bindings["PLT-000001"])
	check(deform!=raw,"No mutation of checked GLB mesh")
	var calm={"wind_m_s":0.0,"wind_bearing_rad":1.02}
	m.update_weather(deform,calm,1.0)
	var mat=deform.surface_get_material(0) as ShaderMaterial
	check(mat!=null and mat.get_shader_parameter("wind_m_s")==0.0,"Calm")
	m.update_weather(deform,{"wind_m_s":24.0,"wind_bearing_rad":1.02},1.0)
	check(mat.get_shader_parameter("wind_m_s")==24.0,"Strong weather passed")
	check(mat.get_shader_parameter("base_texture")!=null,"Original texture preserved")
	var items=[{"id":tree,"position":Vector3.ZERO,"scale":1.0,"rotation":0.0},{"id":herb,"position":Vector3(3,0,0),"scale":1.0,"rotation":0.0}]
	var mm=m.prepare_multimesh(deform,items)
	check(mm.instance_count==2 and mm.use_custom_data,"Batch custom phase enabled")
	var hero=MultiMeshInstance3D.new();hero.multimesh=mm;root.add_child(hero)
	await process_frame
	model.free()
	print("VEGETATION_QA: 293 profile bindings, imported original GLB; sparse state, fall, harvest, removal, verified state mesh, seed and round-trip, wind uniforms and batch custom data.")
	quit(1 if failed else 0)
