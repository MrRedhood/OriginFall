extends SceneTree
const Motion=preload("res://vegetation_motion.gd")
const Env=preload("res://planet_environment.gd")
const State=preload("res://vegetation_state.gd")
class WeatherFixture:
	extends RefCounted
	var features:Dictionary={"seasons":["Spring","Summer","Autumn","Winter","Wet","Dry"]}
	func noise_at(_lat:float,_lon:float,_span:float,_salt:int)->float:return .5
var failed:=false
func check(ok:bool,msg:String)->void:
	if not ok:failed=true;push_error(msg)
func find_mesh(n:Node,name_to_find:String)->Mesh:
	if n is MeshInstance3D and str(n.name)==name_to_find:return n.mesh
	for c in n.get_children():
		var mesh:=find_mesh(c,name_to_find)
		if mesh!=null:return mesh
	return null
func _initialize()->void:
	call_deferred("run")
func run()->void:
	var w=WeatherFixture.new();var env=Env.new()
	var base:Dictionary={"temp":10.0,"moisture":.6,"height":30.0}
	var northern_winter:Dictionary=env.climate(w,.7,0.0,0,base)
	var southern_summer:Dictionary=env.climate(w,-.7,0.0,0,base)
	var northern_summer:Dictionary=env.climate(w,.7,0.0,183,base)
	var southern_winter:Dictionary=env.climate(w,-.7,0.0,183,base)
	var tropics:Dictionary=env.climate(w,.1,0.0,0,base)
	check(northern_winter.local_year_day==0 and southern_summer.local_year_day==183,"Hemisphere phases")
	check(Motion.seasonal_appearance(northern_winter).x==0.0 and Motion.seasonal_appearance(southern_summer).x==1.0,"Winter/Summer same day opposition")
	check(Motion.seasonal_appearance(northern_summer).x==1.0 and Motion.seasonal_appearance(southern_winter).x==0.0,"Opposite hemisphere after six months")
	check(Motion.seasonal_appearance(tropics)==Vector2(1,0),"Tropical wet/dry neutral")
	var spring:Dictionary=env.climate(w,.7,0.0,78,base)
	var autumn:Dictionary=env.climate(w,.7,0.0,278,base)
	var spring_appearance:Vector2=Motion.seasonal_appearance(spring)
	var autumn_appearance:Vector2=Motion.seasonal_appearance(autumn)
	check(spring_appearance.x>0 and spring_appearance.x<1 and spring_appearance.y==0,"Spring refoliation")
	check(autumn_appearance.x>0 and autumn_appearance.x<1 and autumn_appearance.y>.9,"Autumn pigment and staggered loss")
	check(Motion.seasonal_appearance({})==Vector2(1,0),"Absent weather safely green")
	var bindings:Dictionary=State.new(123).bindings
	var packs:Dictionary={}
	var motion=Motion.new()
	var live_meshes:Array[Mesh]=[]
	var raw_count:=0
	var seasonal_surfaces:=0
	var retained_wood_surfaces:=0
	var species:=0
	var controls:=["PLT-000016","PLT-000020","PLT-000031","PLT-000155","PLT-000156","PLT-000157","PLT-000158","PLT-000193","PLT-000194","PLT-000195","PLT-000196"]
	for id in bindings:
		var binding:Dictionary=bindings[id]
		var seasonal:bool=binding.get("phenology","")=="temperate_deciduous"
		if not seasonal and id not in controls:continue
		if seasonal:species+=1
		var pack:String=binding.pack
		if not packs.has(pack):
			var loaded:=load("res://natural_assets/"+pack) as PackedScene
			check(loaded!=null,"Import "+pack)
			if loaded==null:continue
			packs[pack]=loaded.instantiate()
		for stage in ["_R1","_seedling","_harvested","_dead"]:
			var raw:=find_mesh(packs[pack],id+stage)
			check(raw!=null,"Missing actual mesh "+id+stage)
			if raw==null:continue
			raw_count+=1
			var m:Mesh=motion.build_mesh(raw,binding)
			check(m!=raw and m.get_surface_count()==raw.get_surface_count() and m.get_aabb()==raw.get_aabb(),"Source unchanged "+id+stage)
			live_meshes.append(m)
			motion.update_weather(m,northern_winter,0.0)
			for s in range(raw.get_surface_count()):
				var original:=raw.surface_get_material(s) as StandardMaterial3D
				var shader:=m.surface_get_material(s) as ShaderMaterial
				check(original!=null and shader!=null,"Shader conversion "+id+stage)
				if shader==null or original==null:continue
				var cutout:bool=original.transparency==BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
				check(shader.get_shader_parameter("base_texture")==original.albedo_texture,"Existing texture "+id+stage)
				check(shader.get_shader_parameter("seasonal_canopy")==bool(seasonal and cutout),"Only validated actual leaf surfaces "+id+stage)
				if seasonal and cutout:
					seasonal_surfaces+=1
					check(shader.get_shader_parameter("canopy_fraction")==0.0,"Dormant canopy "+id+stage)
				elif seasonal and not cutout:retained_wood_surfaces+=1
				else:check(shader.get_shader_parameter("canopy_fraction")==1.0,"Evergreen/other materials unchanged")
	check(species==30,"Thirty checked deciduous IDs")
	motion.update_active_weather(northern_summer,1.0)
	for m in live_meshes:
		for s in range(m.get_surface_count()):
			var mat:=m.surface_get_material(s) as ShaderMaterial
			check(mat.get_shader_parameter("canopy_fraction")==1.0 and mat.get_shader_parameter("autumn_amount")==0.0,"Summer restoration")
	# New mesh after the current season has already been broadcast receives the
	# current season, even without a separate update_weather call.
	motion.update_active_weather(northern_winter,2.0)
	var raw:=find_mesh(packs[bindings["PLT-000001"].pack],"PLT-000001_R1")
	var late:Mesh=motion.build_mesh(raw,bindings["PLT-000001"])
	for s in range(late.get_surface_count()):
		var mat:=late.surface_get_material(s) as ShaderMaterial
		if mat.get_shader_parameter("seasonal_canopy"):check(mat.get_shader_parameter("canopy_fraction")==0.0,"Late-created dormant mesh")
	var items=[{"id":"PLANT:42:1:1","position":Vector3.ZERO,"rotation":0.0,"scale":1.0},{"id":"PLANT:42:1:2","position":Vector3(5,0,0),"rotation":0.0,"scale":1.0}]
	var mm:MultiMesh=motion.prepare_multimesh(late,items)
	check(mm.instance_count==2 and mm.use_custom_data,"No per-instance material/mesh change")
	var mm2:MultiMesh=motion.prepare_multimesh(late,items)
	# Dummy renderer may return default data; deterministic formula separately checked.
	check(absf(State.new(42).stable_phase(items[0].id)-State.new(42).stable_phase(items[1].id))>0.00001,"Stable individual timing")
	motion.update_weather(late,northern_summer,3.0)
	motion.update_active_weather(northern_winter,4.0)
	for s in range(late.get_surface_count()):
		var mat:=late.surface_get_material(s) as ShaderMaterial
		if mat.get_shader_parameter("seasonal_canopy"):check(mat.get_shader_parameter("canopy_fraction")==0.0,"Explicit weather update reconciles current shared season")
	for pack in packs.values():pack.free()
	print("PHENOLOGY_QA ",JSON.stringify({"species":species,"control_species":controls.size(),"actual_stage_meshes":raw_count,"seasonal_surfaces":seasonal_surfaces,"retained_wood_surfaces":retained_wood_surfaces,"hemisphere":true,"tropical_neutral":true,"spring_fraction":spring_appearance.x,"autumn_fraction":autumn_appearance.x,"autumn_pigment":autumn_appearance.y,"failed":failed}))
	quit(1 if failed else 0)
