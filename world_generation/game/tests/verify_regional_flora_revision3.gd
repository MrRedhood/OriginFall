extends "res://game/tests/verify_supplemental_flora.gd"
## Existing three named botanical resources in additive revision 3. No fixture stock.
const CONTRACT3="623651316c4f68d158528c11a920b69566c989a9c67a949e32d1026b1ef5986d"
const CONTRACT2="931dfb888c6d7466ed6c114751201e2b57aac51d9ecaa82c779964054543fc4a"
const RESOURCES={
	"PLT-000022":["jackfruit","jackfruit_tree_log",2920],
	"PLT-000029":["chestnut","chestnut_log",10950],
	"PLT-000031":["pine_nut","stone_pine_log",10950]
}
const LOCATIONS={
	1234567:[["PLT-000029",51000071,25399277,-0.65606059092492,-2.56668119798286],["PLT-000031",55906279,272998955,-0.56806267349723,2.66721216289773],["PLT-000022",65965827,305023667,-0.38763506049161,2.76774312781261]],
	-987654321:[["PLT-000029",50434970,22996546,-0.66619619886949,-2.6169466804403],["PLT-000031",55906297,272998999,-0.56806267349723,2.66721216289773],["PLT-000022",67165100,140486801,-0.36612504540476,-0.44296456415616]]
}
const Motion=preload("res://vegetation_motion.gd")
func mesh_named(node:Node,needle:String)->Mesh:
	if node is MeshInstance3D and str(node.name).replace("_","-")==needle.replace("_","-"):return node.mesh
	for child in node.get_children():
		var mesh:=mesh_named(child,needle)
		if mesh!=null:return mesh
	return null
func advance_plants(p,day:int)->void:
	var turns:=0
	while p.clock<day and turns<10000:
		var result:Dictionary=p.advance_budget(day,10000)
		ck(int(result.work)<=10000,"Growth work budget")
		turns+=1
	ck(p.clock==day and not p.pending,"Exact simulated-day completion")
func run()->void:
	ck(World.flora_contract(1)=="d0916f62162b8569b3926e49deb82ee3ecf298a7995ca25dc5b3f578d7f8232f" and World.flora_contract(2)==CONTRACT2 and World.flora_contract(3)==CONTRACT3,"Exact immutable older and new published contracts")
	ck(not World.new().new_world(World.SEED,3) and not World.new().new_world(SEED_OLD,5),"Reference and unknown revision rejected")
	ck(World.saved_flora_revision({"flora_revision":3.01,"flora_contract":CONTRACT3},SEED_OLD)==-1 and World.saved_flora_revision({"flora_revision":3,"flora_contract":CONTRACT2},SEED_OLD)==-1,"Malformed/incompatible revision rejected")
	var positive_world
	var positive_prior
	var sources:Dictionary={}
	var count_prior:=0
	var count_new:=0
	for seed in LOCATIONS:
		var previous=World.new()
		var modern=World.new()
		ck(previous.new_world(seed,2) and modern.new_world(seed,3),"Independent real generated worlds")
		ck(previous.atlas_hash()==modern.atlas_hash() and previous.environment_hash()==modern.environment_hash(),"Physical geography unchanged")
		for location:Array in LOCATIONS[seed]:
			var asset:String=location[0]
			var id:="PLANT:%s:%s:%s"%[seed,location[1],location[2]]
			var a:=by_id(rows_at(previous,location[3],location[4]))
			var b:=by_id(rows_at(modern,location[3],location[4]))
			for prior_id in a:
				ck(b.has(prior_id) and a[prior_id]==b[prior_id],"Exact prior row retained")
				count_prior+=1
			for new_id in b:
				if a.has(new_id):continue
				var item:Dictionary=b[new_id]
				var ix:=str(new_id).split(":")
				var sample:Dictionary=modern.sample(item.lat,item.lon,180)
				ck(item.get("supplemental_revision",0)==3 and RESOURCES.has(item.asset) and int(item.asset.substr(4)) in modern.habitat.regional_flora_eligible(sample,item.lat),"Only suitable new regional tree")
				ck(previous.natural_plant_number(int(ix[2]),int(ix[3]),sample,item.lat)==0 and modern.plant_noise(int(ix[2]),int(ix[3]),0,435)<=.09,"New tree occupies prior empty slot under exact density")
				count_new+=1
			ck(b.has(id) and not a.has(id) and b.get(id,{}).get("asset")==asset,"Real pinned named species at stable seed location")
			if not b.has(id):quit(1);return
			var row:Dictionary=b[id]
			var good:Dictionary=modern.sample(row.lat,row.lon,180)
			for change in [{"water":"river"},{"salinity":"marine"},{"fictional_terrain":true},{"landform_id":8},{"biome":6},{"soil_type":"bare rock"},{"height":6000.0},{"moisture":.01},{"moisture":.99},{"soil_fertility":.01},{"climate":{"annual_temperature_c":-40}},{"climate":{"annual_temperature_c":45}}]:
				var bad:=good.duplicate(true);bad.merge(change,true)
				ck(int(asset.substr(4)) not in modern.habitat.regional_flora_eligible(bad,row.lat),"Prohibited local habitat rejected "+asset+" "+str(change))
			var rebased:=by_id(rows_at(modern,row.lat,row.lon))
			ck(rebased.has(id) and rebased[id].asset==asset and rebased[id].lat==row.lat and rebased[id].lon==row.lon,"Exact ID remains under local rebase")
			print("REGIONAL_TREE ",id," ",asset," ",good.landform_id," ",good.get("soil_type",""))
			if seed==SEED_OLD:sources[asset]=row
		if seed==SEED_OLD:positive_world=modern;positive_prior=previous
	ck(count_prior>0 and count_new>=6,"Real nonempty two-seed comparisons")
	var w=positive_world
	var prior=positive_prior
	var geo:="user://regional_flora3_geography.json"
	ck(w.save_geography(geo)==OK,"Geography descriptor writes rev3")
	var reload=World.new()
	ck(reload.load_geography(geo) and reload.flora_revision()==3 and reload.atlas_hash()==w.atlas_hash() and reload.environment_hash()==w.environment_hash(),"Real descriptor round-trip exact physical and flora contract")
	reload=null
	var old_eco=Ecology.new()
	var new_eco=Ecology.new()
	ck(old_eco.initialize(prior,Plants.new(prior.world_seed)) and new_eco.initialize(w,Plants.new(w.world_seed)),"Actual shared ecological admission")
	var origin:Dictionary=sources["PLT-000029"]
	ck(old_eco.activate_region(origin.lat,origin.lon)==new_eco.activate_region(origin.lat,origin.lon),"Actual same active region")
	var prefix:=0
	for k in old_eco.patches:
		var previous_ids:Array=old_eco.patches[k].plant_ids;var new_ids:Array=new_eco.patches[k].plant_ids
		ck(new_ids.slice(0,previous_ids.size())==previous_ids and new_ids.size()<=new_eco.MAX_PLANT_SOURCES,"Previous ecology admission preserved before new candidates")
		prefix+=previous_ids.size()
	ck(prefix>0,"Nonempty prior ecology admission")
	old_eco=null;new_eco=null
	var e=Ecology.new()
	var p=Plants.new(w.world_seed)
	var s=Session.new()
	ck(e.initialize(w,p) and s.configure(w) and s.ensure_gathering(e) and s.production.inventory_snapshot().is_empty(),"Actual ordinary independent session starts with no stocks")
	for asset in SOURCES_FOR_TEST():
		var row:Dictionary=sources[asset];var pair:Array=RESOURCES[asset]
		var distant:Array[float]=w.geodesic(row.lat,row.lon,500,0)
		ck(not s.gather_plant(e,row,"edible",distant[0],distant[1]).ok,"Remote acquisition denied")
		var forged:=row.duplicate(true);forged.asset="PLT-000001"
		ck(not s.gathering.register_candidate(forged,row.lat,row.lon,true),"Forged source denied")
		var receipt:Dictionary=s.gather_plant(e,row,"edible",row.lat,row.lon)
		ck(receipt.ok and receipt.resource_id==pair[0] and receipt.units==10 and s.production.available(pair[0])==10,"Exact finite food collection")
		ck(int(p.view(row.id).edible)==26,"Finite food capacity decremented")
	# Actual chronological calendar with local site weather; no inventory granted
	# by growth and no climate forced in the real session.
	day_to(e,s,1)
	for asset in SOURCES_FOR_TEST():
		var row:Dictionary=sources[asset];var pair:Array=RESOURCES[asset]
		var state:Dictionary=p.view(row.id)
		ck(int(state.edible)>=26 and int(state.edible)<=28 and s.production.available(pair[0])==10,"One actual weather day regenerates at most 2 fruit/nuts")
		var q:Dictionary=s.gather_plant(e,row,"wood",row.lat,row.lon)
		ck(q.ok and q.resource_id==pair[1] and q.units==240 and s.production.available(pair[1])==240,"Exact finite timber")
		ck(not s.gather_plant(e,row,"wood",row.lat,row.lon).ok and p.view(row.id).wood==0,"No repeat timber")
		ck(not s.gather_plant(e,row,"edible",row.lat,row.lon).ok,"Felled tree yields no fruit")
		print("REGIONAL_STOCK ",row.id," ",pair)
	var save:="user://regional_flora3_save.json"
	remove_file(save);remove_file(save+".prev")
	ck(s.save(e,save,{"lat":origin.lat,"lon":origin.lon,"zoom":80.0}) and metadata(save,w)==3 and s.production.audit().valid,"Actual rev3 persisted conservation")
	var snapshot:Dictionary=Session._read_verified_payload(save).data
	var other=Session.new()
	ck(other.configure(prior) and other.restore_file(save).is_empty() and other.save_status.current=="world_mismatch","Rev2 cannot silently read rev3")
	var restored:Dictionary=s.restore_file(save)
	ck(not restored.is_empty() and s.production.audit().valid,"Real rev3 restored")
	if restored.is_empty():quit(1);return
	# Isolated continuation of actual felled-generation plant records under a
	# deliberately held suitable home climate. This is a lifecycle timing QA,
	# not a claim of decades of actual weather.
	var growth=Plants.new(w.world_seed)
	var actual=restored.ecology.plants
	ck(growth.restore(actual.snapshot()),"Exact saved biological source state")
	for asset in SOURCES_FOR_TEST():
		var item:Dictionary=sources[asset];var state:Dictionary=growth.view(item.id)
		ck(state.stage=="felled" and state.wood==0 and s.production.available(RESOURCES[asset][0])==10 and s.production.available(RESOURCES[asset][1])==240,"Restored finite stocks, generation and felling")
		ck(growth.update_habitat(item.id,{"temperature_c":state.home.temperature,"humidity":state.home.moisture,"water":"none","growth_active":true}),"Held suitable home conditions only in detached growth QA")
	var day:int=growth.clock
	advance_plants(growth,day+29)
	for asset in SOURCES_FOR_TEST():ck(growth.view(sources[asset].id).stage=="felled" and growth.view(sources[asset].id).wood==0,"No instantaneous regrowth")
	advance_plants(growth,day+30)
	for asset in SOURCES_FOR_TEST():ck(growth.view(sources[asset].id).stage=="seed" and growth.view(sources[asset].id).generation==1,"Exact bounded local seed-bank regrowth")
	advance_plants(growth,day+58)
	for asset in SOURCES_FOR_TEST():ck(growth.view(sources[asset].id).stage=="seedling" and growth.view(sources[asset].id).wood==0,"Seedling after exact germination delay")
	for maturity in [2920,10950]:
		advance_plants(growth,day+30+maturity-1)
		for asset in SOURCES_FOR_TEST():
			if RESOURCES[asset][2]==maturity:ck(growth.view(sources[asset].id).wood==0 and growth.view(sources[asset].id).stage=="seedling","No premature timber")
		advance_plants(growth,day+30+maturity)
		for asset in SOURCES_FOR_TEST():
			if RESOURCES[asset][2]==maturity:ck(growth.view(sources[asset].id).stage=="mature" and growth.view(sources[asset].id).wood==240 and growth.view(sources[asset].id).edible==0,"Exact suitable-day maturity and zero initial fruit")
		advance_plants(growth,day+30+maturity+1)
		for asset in SOURCES_FOR_TEST():
			if RESOURCES[asset][2]==maturity:ck(growth.view(sources[asset].id).edible==2,"New mature tree regenerates two bounded fruit/nut stock")
	var bindings:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/vegetation_motion_bindings.json"))
	for asset in SOURCES_FOR_TEST():
		var binding:Dictionary=bindings[asset]
		var packed=ResourceLoader.load("res://natural_assets/"+binding.pack)
		ck(packed is PackedScene and binding.kind=="tree" and binding.can_fell,"Actual registered exterior tree pack")
		if not packed is PackedScene:continue
		var model=packed.instantiate()
		var mesh:=mesh_named(model,asset+"_R1")
		ck(mesh!=null and mesh.get_aabb().size.y>2,"Actual imported tree R1 geometry")
		if mesh!=null:
			var motion:=Motion.new();var wind_mesh:=motion.build_mesh(mesh,binding)
			motion.update_weather(wind_mesh,{"wind_m_s":17.0,"wind_bearing_rad":1.2},9.0)
			var animated:=false
			for i in range(wind_mesh.get_surface_count()):
				var mat=wind_mesh.surface_get_material(i)
				if mat is ShaderMaterial and float(mat.get_shader_parameter("wind_m_s"))==17.0 and float(mat.get_shader_parameter("visual_seconds"))==9.0:animated=true
			ck(animated,"Actual existing wind shader responds")
		for stage in binding.states:
			var state_mesh:=mesh_named(model,asset+"_"+stage)
			ck(state_mesh!=null and state_mesh.get_surface_count()>0,"Actual imported distinct growth/felled/dead state "+str(stage))
		model.free()
	print("REGIONAL_FLORA3_QA checks=",checks," failures=",failures," old_rows=",count_prior," new_rows=",count_new," prior_admission=",prefix," stock=",s.production.inventory_snapshot()," maturity_days=[2920,10950,10950]")
	s.close_site_clearance();other.close_site_clearance()
	quit(1 if failures else 0)
func SOURCES_FOR_TEST()->Array:
	return ["PLT-000022","PLT-000029","PLT-000031"]
