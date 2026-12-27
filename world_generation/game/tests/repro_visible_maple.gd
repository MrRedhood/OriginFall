extends SceneTree
const World=preload("res://planet_world.gd")
const Ecology=preload("res://game/scripts/animal_ecology.gd")
const Plants=preload("res://plant_ecology.gd")
const Catalog=preload("res://production_catalog.gd")
const Stock=preload("res://production_engine.gd")
const Gather=preload("res://game/scripts/natural_gathering.gd")
func _initialize()->void:call_deferred("run")
func run()->void:
	var w=World.new();print("MAPLE atlas")
	if not w.load_atlas():quit(1);return
	var p=Plants.new(w.world_seed);var e=Ecology.new();e.initialize(w,p,null,false)
	var actual:Dictionary={};var focus:Array=[]
	var target="PLANT:20261227:50718072:40507738"
	for i in range(w.environment.provinces.size()):
		if w.environment.provinces[i] not in [6,42,44]:continue
		var pt:Array=w.center(Vector2i(i%World.WIDTH,i/World.WIDTH))
		var sample:Dictionary=w.sample(pt[0],pt[1],180)
		if sample.water!="none":continue
		var eligible:Array=w.habitat.flora_eligible(sample.get("vegetation_pool",[]),sample,pt[0])
		if not eligible.any(func(id):return id in [1,26,28,55,147,149,155,156,157]):continue
		focus=pt;break
	if focus.is_empty():quit(1);return
	print("focus ",focus)
	var original=w.render_snapshot();original.set_anchor(focus[0],focus[1])
	for z in range(-2,3):
		for x in range(-2,3):
			for item in original.natural_instances(Vector2i(x,z),180):
				if item.id==target:actual=item
	print("actual ",actual)
	if actual.is_empty():quit(1);return
	var bridge=Gather.new(e,Stock.new(Catalog.new()))
	var rebased=w.render_snapshot();rebased.set_anchor(actual.lat,actual.lon)
	var found=false
	for z in range(-1,1):
		for x in range(-1,1):
			for item in rebased.natural_instances(Vector2i(x,z),180):
				if item.id==target:
					found=true;print("rebase identity ",item.asset," distance ",w.distance_m(actual.lat,actual.lon,item.lat,item.lon)," pos ",item.position)
	print("rebase found ",found," distance focus ",w.distance_m(focus[0],focus[1],actual.lat,actual.lon)," climate ",w.sample(actual.lat,actual.lon,180).water)
	var n=e.activate_region(focus[0],focus[1])
	var key=e._tile_key(actual.lat,actual.lon)
	print("activated patches ",n," patch ",key," count ",e.patches.get(key,{}).get("plant_ids",[]).size()," max ",e.MAX_PLANT_SOURCES," already ",e.plant_locations.has(target)," plant total ",p.plants.size()," pending ",p.pending," actual asset mapped ",bridge.bindings.has(actual.asset))
	var baseline=e.snapshot()
	# Simulate an existing pre-normalization schema2 save with original
	# unrounded, actual day-180 sampled habitat weather and serialized anchors.
	var legacy=baseline.duplicate(true)
	for source in legacy.plants.plants:
		var loc:Dictionary=legacy.plant_locations[source]
		var weather:Dictionary=w.sample(loc.lat,loc.lon,180)
		for key_name in ["home","habitat"]:
			legacy.plants.plants[source][key_name].temperature=weather.temp
			legacy.plants.plants[source][key_name].moisture=weather.get("soil_moisture",weather.moisture)
	legacy=JSON.parse_string(JSON.stringify(legacy,"",true,true))
	var old_plants=Plants.new(w.world_seed);var old_owner=Ecology.new();old_owner.initialize(w,old_plants,null,false)
	if not old_owner.restore(legacy):push_error("Old valid baseline snapshot rejected");quit(1);return
	for source in baseline.plants.plants:
		var before:Dictionary=baseline.plants.plants[source];var after:Dictionary=old_plants.view(source)
		for field in ["age","growth","seeds","edible","nectar","wood","generation","stage"]:
			if before[field]!=after[field]:push_error("Derived weather normalization changed biological stock");quit(1);return
	print("Legacy unrounded actual weather accepted, exact biological counters retained")
	var accepted=bridge.register_candidate(actual,focus[0],focus[1],true)
	print("bridge accepted ",accepted," patch now ",e.patches.get(key,{}).get("plant_ids",[]).size()," error ",bridge.last_registration_error)
	if not accepted or e.patches[key].plant_ids.size()!=129:quit(1);return
	var q=bridge.quote(target,"wood",focus[0],focus[1],"Stone Age",true)
	if not q.ready or q.resource_id!="maple_log":quit(1);return
	var r=bridge.gather({"api":1,"action":"gather_plant","request_id":"maple:actual","source_id":target,"kind":"wood","quantity":q.available},focus[0],focus[1],"Stone Age",true)
	if not r.ok or bridge.production.available("maple_log")!=240 or p.view(target).stage!="felled":quit(1);return
	# A fraudulent ID still cannot consume the selected-source headroom.
	var fake=actual.duplicate();fake.id="PLANT:20261227:0:0"
	if bridge.register_candidate(fake,focus[0],focus[1],true):quit(1);return
	# Fill remaining 31 extra slots with exact actual selected candidates.
	var candidate_list:Array=[]
	for z in range(-2,3):
		for x in range(-2,3):
			for item in original.natural_instances(Vector2i(x,z),180):
				if item.get("id") is String and item.id.begins_with("PLANT:") and item.has("lat") and bridge.bindings.has(item.asset) and e._tile_key(item.lat,item.lon)==key and w.distance_m(focus[0],focus[1],item.lat,item.lon)<=160.0 and not e.plant_locations.has(item.id):candidate_list.append(item)
	candidate_list.sort_custom(func(a,b):return a.id<b.id)
	var allowed:=0;var capped:=false
	for item in candidate_list:
		if bridge.register_candidate(item,focus[0],focus[1],true):allowed+=1
		elif bridge.last_registration_error=="Local finite plant source capacity reached":capped=true;break
	print("actual selected headroom ",allowed," count ",e.patches[key].plant_ids.size()," cap refused ",capped)
	if allowed!=31 or e.patches[key].plant_ids.size()!=160 or not capped:quit(1);return
	var saved=e.snapshot()
	var restored_plants=Plants.new(w.world_seed);var restored=Ecology.new();restored.initialize(w,restored_plants,null,false)
	if not restored.restore(saved):push_error("Extended valid save rejected");quit(1);return
	var hash_before:String=restored.state_hash()
	var forged=saved.duplicate(true);forged.patches[key].plant_ids.append(target)
	if restored.restore(forged) or restored.state_hash()!=hash_before:push_error("Overcap forged save accepted");quit(1);return
	forged=saved.duplicate(true)
	forged.plant_locations[target].lat+=1.0/w.RADIUS_M
	if restored.restore(forged) or restored.state_hash()!=hash_before:push_error("Mismatched exact location accepted");quit(1);return
	forged=saved.duplicate(true);forged.plant_locations[target].asset="PLT-000155";forged.plants.plants[target].asset="PLT-000155"
	if restored.restore(forged) or restored.state_hash()!=hash_before:push_error("Mismatched exact source species accepted");quit(1);return
	forged=saved.duplicate(true);forged.test_mode=true
	if restored.restore(forged):push_error("Forged test mode accepted");quit(1);return
	forged=saved.duplicate(true)
	var other=""
	for k in forged.patches:
		if k!=key:other=k;break
	forged.patches[other].plant_ids[0]=target
	if restored.restore(forged):push_error("Duplicate patch ownership accepted");quit(1);return
	print("MAPLE FIX VERIFIED: explicit real identity harvest 240 maple_log, baseline patch 128 -> 160 exact, extra refused, old+new valid restores and five corruptions rejected")
	quit(0)
