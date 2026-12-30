extends SceneTree
const Resolver=preload("res://game/scripts/citizen_appearance_resolver.gd")
const Survival=preload("res://game/scripts/city_citizen_survival.gd")
const Camp=preload("res://game/scripts/settler_camp.gd")
const World=preload("res://game/scripts/virtual_world.gd")
const Ecology=preload("res://game/scripts/animal_ecology.gd")
var checks:=0
var failures:=0
func ck(ok:bool,why:String)->void:
	checks+=1
	if not ok:failures+=1;push_error("LIVING_CATALOG_IDENTITY: "+why)
func _initialize()->void:call_deferred("_run")
func _json(path:String)->Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://game/data/"+path+".json"))
func _run()->void:
	var full:=Resolver.new();var mobile:=Resolver.new()
	ck(full.load_catalog() and full.rows.size()==138,"all original 138 citizen appearance records")
	ck(mobile.load_v1_catalog() and mobile.rows.size()==26 and mobile.groups.size()==12,"26 mobile records across all 6 human age stages and both sexes")
	var citizen_profiles:Dictionary=_json("asset_profiles/CIT").records
	var full_seen:Dictionary={};var mobile_seen:Dictionary={}
	# Exercise every existing identity group. These requests are synthetic
	# appearance-only probes, never authoritatively created inhabitants.
	for resolver in [full,mobile]:
		for key in resolver.groups:
			var parts:Array=key.split(":")
			for i in range(100):
				var id:="appearance-check-%s-%d"%[key,i]
				var request:={"entity_id":id,"species_id":parts[0],"visual_stage":parts[1],"sex":parts[2],"display_name":"Probe "+id}
				var row:Dictionary=resolver.resolve(request,"test-seed","R1")
				ck(row.ok and row.display_name==request.display_name and row.entity_id==id,"exact identity visual resolution")
				if not row.ok:continue
				if resolver.v1_mode:mobile_seen[row.asset_id]=true
				else:full_seen[row.asset_id]=true
				ck(resolver.resolve(request,"test-seed","R1")==row,"deterministic appearance binding")
				if resolver.v1_mode:
					var far:Dictionary=resolver.resolve(request,"test-seed","R2")
					ck(far.ok and far.asset_id==row.asset_id and far.lod.triangles<=150,"same exact visual in compact crowd tier")
	ck(full_seen.size()==138 and mobile_seen.size()==26,"all original and all compact visual variants actually reachable by matching appearance requests")
	for id in full.rows:
		ck(citizen_profiles.has(id),"existing individual citizen profile "+id)
		if mobile.rows.has(id):
			ck(mobile.rows[id].lods.R0.triangles<=2200 and mobile.rows[id].lods.R1.triangles<=650 and mobile.rows[id].lods.R2.triangles<=150,"strict complete compact geometry triplet "+id)
	var w:=World.new();var camp:=Camp.new();w.configure_virtual(42);camp.populate(0,0)
	var people:=Survival.new(w,null,null,camp)
	var names:Dictionary={}
	for resident in people.living_residents():
		var row:Dictionary=mobile.resolve(resident,str(w.world_seed),"R1")
		ck(row.ok and row.display_name==resident.display_name and not names.has(resident.display_name),"existing actual independent resident name and identity; no invented population")
		names[resident.display_name]=true
	ck(names.size()==30,"exact original 30 actual roster")
	var ecology:=Ecology.new();ck(ecology.initialize(w),"existing 156 animal lifecycle registry initializes")
	var animal_profiles:Dictionary=_json("asset_profiles/FAU").records
	animal_profiles.merge(_json("asset_profiles/PAN").records)
	var animations:Dictionary=_json("animal_animation_bindings").animals
	var life:Dictionary=_json("animal_lifecycle_profiles").profiles
	var juvenile:Dictionary=_json("juvenile_model_bindings").variants
	var juvenile_profiles:Dictionary=_json("asset_profiles/JUV").records
	for id in ecology.profiles:
		var row:Dictionary=ecology.profiles[id]
		ck(animal_profiles.has(id) and animations.has(id) and life.has(row.species_key),"exact existing animal profile, animation and lifecycle "+id)
	for id in juvenile:
		ck(juvenile_profiles.has(id) and ecology.profiles.has(juvenile[id].adult_species_id),"existing linked juvenile visual "+id)
	ck(ecology.profiles.size()==156 and life.size()==144 and juvenile.size()==32,"precise existing animal catalog counts")
	print("LIVING_CATALOG_IDENTITY_QA checks=%d failures=%d full=%d mobile=%d animals=%d juveniles=%d"%[checks,failures,full_seen.size(),mobile_seen.size(),ecology.profiles.size(),juvenile.size()])
	quit(1 if failures else 0)
