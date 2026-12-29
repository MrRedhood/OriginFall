extends "res://game/tests/verify_starter_craft_routes.gd"
## Actual finite regional world, exact existing exterior packs, old expanded
## world/catalog migration and five real dedicated workplace operations.
const Early=preload("res://game/scripts/early_workplace_catalog.gd")
const Catalog=preload("res://production_catalog.gd")
const Presenter=preload("res://game/scripts/building_presenter.gd")
const Work=preload("res://game/scripts/building_construction.gd")
const Quota=preload("res://game/scripts/production_quota.gd")
const Water=preload("res://game/scripts/local_water_service.gd")
const Cult=preload("res://game/scripts/cultivation.gd")
const Wild=preload("res://game/tests/verify_wild_stock_flora_revision4.gd")
func collect_region(w,e,s,num:int,resource:String,target:int,kind:String="loose")->Dictionary:
	var seen:Dictionary={};var visits:=0;var last:Dictionary={}
	var provinces:Dictionary={26:[6],55:[6,21,22,23,24,36,39],171:[21,22,23,24,25,26,28,36],27:[6]}
	for i in range(w.environment.provinces.size()):
		if int(w.environment.provinces[i]) not in provinces.get(num,[]):continue
		var ll:Array=w.center(Vector2i(i%World.WIDTH,i/World.WIDTH))
		var sample:Dictionary=w.sample(ll[0],ll[1],180)
		var eligible:Array=w.habitat.flora_eligible(sample.vegetation_pool,sample,ll[0])
		if num not in eligible and num not in w.habitat.supplemental_flora_eligible(sample,ll[0],w.flora_revision()):continue
		visits+=1
		var view=w.render_snapshot();view.set_anchor(ll[0],ll[1])
		for z in range(-2,3):
			for x in range(-2,3):
				for item in view.natural_instances(Vector2i(x,z),180):
					if item.asset!="PLT-%06d"%num or seen.has(item.id):continue
					seen[item.id]=true
					var r:Dictionary=s.gather_selected_loose(e,item,resource,item.lat,item.lon) if kind=="loose" else s.gather_plant(e,item,kind,item.lat,item.lon)
					if r.ok:
						ck(r.resource_id==resource and r.units>0,"Real exact finite "+resource)
						last=item
						if s.production.available(resource)>=target:return last
		if visits>=64:break
	print("SOURCE_SEARCH ",resource," ",s.production.available(resource)," target ",target," eligible regions ",visits)
	return last
func execute(e,s,station:String,id:String,days:int)->Dictionary:
	var day:int=s.construction.current_day()
	var r:Dictionary=s.catalog.recipe(id)
	var before:Dictionary={}
	for k in r.inputs:before[k]=s.production.available(k)
	for k in r.outputs:before[k]=s.production.available(k)
	var job:Dictionary=s.command({"api":1,"action":"start_recipe","instance_id":station,"recipe_id":id,"workers":1},day)
	ck(job.ok,"Actual recipe begins "+id)
	if not job.ok:print(job);return {}
	for k in r.inputs:ck(s.production.available(k)==before[k]-int(r.inputs[k]),"Exact material reservation "+k)
	for k in r.outputs:ck(s.production.available(k)==before[k],"No instant output "+k)
	ck(not s.command({"api":1,"action":"start_recipe","instance_id":station,"recipe_id":id,"workers":1},day).ok,"Occupied actual station cannot double-reserve")
	day_to(e,s,day+days)
	ck(s.production.job(job.job_id).status=="completed","Actual elapsed operation "+id)
	for k in r.outputs:ck(s.production.available(k)==before[k]+int(r.outputs[k]),"Exact real output "+k)
	return job
func workplace_site(w,s,e,near:Dictionary,id:String,day:int)->Dictionary:
	var cautions:Dictionary={}
	var cleared:=0
	for ring in range(0,24):
		for i in range(12):
			var bearing:float=i*TAU/12.0
			var pt:Array=w.geodesic(near.lat,near.lon,ring*10.0*cos(bearing),ring*10.0*sin(bearing))
			var q:Dictionary=s.construction.assess(id,pt[0],pt[1],day,Session.TECHS,Session.ERA)
			if q.ok:return {"lat":pt[0],"lon":pt[1]}
			var reason:String=str(q.get("reason","unknown"))
			cautions[reason]=int(cautions.get(reason,0))+1
			if reason!="vegetation_clearance_required" or cleared>=4:continue
			for obstruction in q.get("vegetation",{}).get("obstructions",[]):
				if not obstruction.get("can_attempt_fell",false):continue
				var r:Dictionary=s.clear_site_obstruction(e,id,pt[0],pt[1],str(obstruction.id),pt[0],pt[1],day)
				if r.ok:
					cleared+=1;ck(r.units>0,"Actual authorized site clearing with finite owned wood")
					var after:Dictionary=s.construction.assess(id,pt[0],pt[1],day,Session.TECHS,Session.ERA)
					if after.ok:return {"lat":pt[0],"lon":pt[1]}
				break
	print("WOODLAND_SITE_FAILED ",id," ",cautions," anchor=",near)
	return {}
func mesh_map(node:Node,results:Dictionary)->void:
	if node is MeshInstance3D and node.mesh!=null:results[str(node.name).replace("_","-")]=node.mesh
	for child in node.get_children():mesh_map(child,results)
func run()->void:
	var w=World.new();ck(w.new_world(1234567,4),"Actual generated revision4 world")
	var ecology=Ecology.new();ck(ecology.initialize(w,Plants.new(w.world_seed)),"Ordinary ecosystem")
	var old=Session.new();ck(old.configure(w,Catalog.new("res://tests/fixtures/production_catalog_500.json")),"Exact historical 500 recipe owner")
	var raw:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json"))
	var routes=preload("res://game/scripts/pedestrian_path_catalog.gd")
	var preceding:Dictionary=routes.expand_road(routes.expand(preload("res://game/scripts/campus_catalog.gd").expand(raw)))
	ck(preceding.records.size()==112 and old.definitions.records.slice(0,112)==preceding.records and old.definitions.records.size()==118 and old.definitions.records.slice(112,115)==Early.data().records+preload("res://game/scripts/river_workplace_catalog.gd").data().records,"Exact old 112 runtime records and three appended independent workplaces")
	# Recreate the exact preceding runtime catalog under the actual old recipe
	# data; no invented building or stock fixture.
	old.definitions=preceding
	ck(old.construction.configure(w,old.production,preceding,0,2),"Actual old expanded construction owner")
	old.water_service=Water.new(w,old.production,old.construction);old.construction.set_utility_service(old.water_service)
	old.cultivation=Cult.new(w,old.production,old.construction);old.quotas=Quota.new(old.construction,old.production,Session.TECHS,Session.ERA)
	ck(old.ensure_gathering(ecology),"Actual old gathering owners")
	old.set_site_async_generation(false)
	ck(old.production.inventory_snapshot().is_empty(),"No given resources")
	harvest_bank(w,old)
	var oak:=collect_region(w,ecology,old,26,"oak_branch",25)
	ck(not oak.is_empty() and old.production.available("oak_branch")>=21,"Actual branch feedstocks and construction material")
	if oak.is_empty():quit(1);return
	var log:Dictionary=old.gather_plant(ecology,oak,"wood",oak.lat,oak.lon)
	ck(log.ok and log.units>=30,"Actual finite named oak timber")
	collect_region(w,ecology,old,55,"willow_branch",8)
	collect_region(w,ecology,old,55,"willow_twig",8)
	collect_region(w,ecology,old,171,"common_reed",50)
	collect_region(w,ecology,old,27,"hazelnut",3,"edible")
	for loc in Wild.WILD_LOCS[1234567]:
		if loc[0] not in ["PLT-000006","PLT-000012","PLT-000030"]:continue
		var spec:Array=Wild.WILD_RES[loc[0]]
		var row:=plant_at(w,loc[1],loc[2],loc[0]);ck(not row.is_empty(),"Exact generated forage "+str(spec[0]))
		if row.is_empty():quit(1);return
		var wanted:=3 if str(spec[0])=="walnut" else 12
		while old.production.available(spec[0])<wanted:
			var r:Dictionary=old.gather_plant(ecology,row,"edible",row.lat,row.lon)
			ck(r.ok and r.resource_id==spec[0],"Actual finite wild fruit/nut input")
			if not r.ok:quit(1);return
	for wanted in {"oak_branch":21,"willow_branch":8,"willow_twig":8,"common_reed":50,"hazelnut":3,"walnut":3,"blueberry":12,"bilberry":12}:
		ck(old.production.available(wanted)>={"oak_branch":21,"willow_branch":8,"willow_twig":8,"common_reed":50,"hazelnut":3,"walnut":3,"blueberry":12,"bilberry":12}[wanted],"Actual input availability "+wanted)
	if failures>0:quit(1);return
	print("EARLY_WORKPLACES gathered actual raw inputs")
	var site:=vacant(w,old,oak,"BLD-000031",0)
	ck(not site.is_empty(),"Actual valid hearth site")
	if site.is_empty():quit(1);return
	var hearth:=place(old,"BLD-000031",site,2)
	day_to(ecology,old,3)
	ck(old.construction.is_operational(hearth),"Actual hearth labor completed")
	for rid in ["reed_fiber_from_whole_reed","reed_fiber_from_whole_reed","reed_fiber_from_whole_reed","reed_thatch_from_reed","reed_thatch_from_reed","starter_hand_split_oak_log","starter_hand_split_oak_log"]:
		if execute(ecology,old,hearth,rid,1).is_empty():quit(1);return
	var day:int=old.construction.current_day()
	var pending:Dictionary=old.command({"api":1,"action":"start_recipe","instance_id":hearth,"recipe_id":"dry_firewood_hearth_small","workers":1},day)
	ck(pending.ok,"Actual old catalog drying job pending")
	var old_building_hash:String=old.construction.catalog_fingerprint()
	var old_state:Dictionary=old.snapshot(ecology)
	var saved_path:="user://early_workplaces_500_old.json"
	ck(old.save(ecology,saved_path),"Actual old expanded world saved")
	var s=Session.new();ck(s.configure(w),"Current 522/118 owner")
	var resumed:Dictionary=s.restore_file(saved_path)
	ck(not resumed.is_empty() and s.construction.catalog_fingerprint()!=old_building_hash and s.production.job(pending.job_id).status=="running","Actual old expanded 112 fingerprint and 500 recipe pending work migrate")
	if resumed.is_empty():quit(1);return
	ecology=resumed.ecology
	var old_inventory:Dictionary=JSON.parse_string(JSON.stringify(old_state.production.inventory,"",true,true))
	var new_inventory:Dictionary=JSON.parse_string(JSON.stringify(s.production.inventory_snapshot(),"",true,true))
	ck(old_inventory==new_inventory,"Exact prior owned stock")
	var old_buildings:Array=JSON.parse_string(JSON.stringify(old.construction.list_instances(true),"",true,true))
	var new_buildings:Array=JSON.parse_string(JSON.stringify(s.construction.list_instances(true),"",true,true))
	ck(old_buildings==new_buildings,"Exact prior structure record fields after JSON number normalization")
	if old_buildings!=new_buildings:print("OLD_BUILDINGS ",old_buildings," NEW_BUILDINGS ",new_buildings)
	print("EARLY_WORKPLACES historical pending job and expanded catalog restored")
	old.close_site_clearance();day_to(ecology,s,day+2)
	ck(s.production.available("dry_firewood")==5,"Old pending job completes exactly")
	day=s.construction.current_day()
	var wrong:=s.command({"api":1,"action":"start_recipe","instance_id":hearth,"recipe_id":"wood_camp_bundle_oak_branch","workers":1},day)
	ck(not wrong.ok,"New branch operation requires actual new station")
	# Wrong location actually prohibited, not just a UI warning.
	var barren:Array=[];var barren_tries:=0
	for i in range(w.environment.provinces.size()):
		if int(w.environment.provinces[i]) not in [8,9]:continue
		barren_tries+=1
		if barren_tries>64:break
		var ll:Array=w.center(Vector2i(i%World.WIDTH,i/World.WIDTH))
		var q:Dictionary=s.construction.assess("BLD-000121",ll[0],ll[1],day,Session.TECHS,Session.ERA)
		if str(q.get("blockers",[])).contains("requires woodland"):
			barren=ll;break
	ck(not barren.is_empty(),"Actual nonwoodland site explicitly denied")
	print("EARLY_WORKPLACES barren site check complete")
	var hearth_position:Dictionary=s.construction.get_instance(hearth)
	var first:=workplace_site(w,s,ecology,hearth_position,"BLD-000121",day)
	ck(not first.is_empty(),"Actual forest margin and surveyed clear footprint")
	if first.is_empty():quit(1);return
	var c1:=place(s,"BLD-000121",first,1)
	var second:=workplace_site(w,s,ecology,first,"BLD-000130",day)
	ck(not second.is_empty(),"Actual second non-overlapping forest footprint")
	if second.is_empty():quit(1);return
	var c2:=place(s,"BLD-000130",second,1)
	ck(not c1.is_empty() and not c2.is_empty() and not s.construction.is_operational(c1) and not s.construction.is_operational(c2),"Both exact buildings staged, not instant")
	ck(not s.command({"api":1,"action":"start_recipe","instance_id":c1,"recipe_id":"wood_camp_bundle_oak_branch","workers":1},day).ok,"Unbuilt station cannot produce")
	print("EARLY_WORKPLACES two authentic forest sites placed")
	day_to(ecology,s,day+14)
	ck(s.construction.is_operational(c1) and s.construction.is_operational(c2),"Actual construction material escrow and elapsed stage work")
	for id in [c1,c2]:
		var b:Dictionary=s.construction.get_instance(id);var d:Dictionary=s.construction.definition(b.definition_id)
		for n in d.stages.size():ck(s.production.reservation("build:"+id+":stage:"+str(n)).status=="consumed","Exact canonical staged construction receipt")
	var profiles=Profiles.new(s.catalog);profiles.construction_catalog=s.construction
	for id in Early.IDS:
		var profile:Dictionary=profiles.inspect(id)
		ck(profile.status.contains("manual workplace binding") and profile.recipes.size()==(7 if id=="BLD-000121" else 5),"Actual tap profile exposes exact bound recipe station")
	var guide=Guide.new();root.add_child(guide);guide.bind(s.catalog);guide.bind_workshop(s.construction,s.production,func():return s.context(oak.lat,oak.lon));await process_frame
	for rid in ["wood_camp_bundle_oak_branch","wood_camp_bundle_willow_branch","wood_camp_bundle_willow_twig","camp_dry_blueberry","camp_dry_bilberry","camp_dry_blueberry","camp_dry_bilberry","forage_hut_pack_hazelnut","forage_hut_pack_walnut"]:
		var recipe:Dictionary=s.catalog.recipe(rid);var station:String=c1 if recipe.workstation=="BLD-000121" else c2 if recipe.workstation=="BLD-000130" else hearth
		ck(guide.find_reference(rid,true)==1 and guide.select_reference(rid) and guide.station_choices.item_count>0 and guide.station_choices.get_selected_metadata()==station,"Actual Guide routes to correct completed physical station "+rid)
		if execute(ecology,s,station,rid,2 if rid.begins_with("camp_dry_") else 1).is_empty():quit(1);return
	ck(s.production.available("green_firewood")==17 and s.production.available("camp_fruit_nut_ration")==16 and s.production.available("camp_dried_wild_forage")==0,"Real exact 3 fuel and 2 ration station outputs")
	ck(s.production.audit().valid,"Actual stock conservation and completed labor")
	for id in s.production.snapshot().external:ck(str(id).begins_with("gather:") or str(id).begins_with("loose:"),"Real finite external resource ownership")
	var pack:=load("res://game/building_assets/Forest_Gathering_013.glb") as PackedScene
	ck(pack!=null,"Exact original imported forest workplace art")
	if pack==null:quit(1);return
	var node:=pack.instantiate();var meshes:Dictionary={};mesh_map(node,meshes);node.free()
	for id in Early.IDS:
		for role in Early.ROLES.values():
			var name:String=id+"_"+role
			ck(meshes.has(name.replace("_","-")) and meshes[name.replace("_","-")].get_surface_count()>0,"Actual existing authored mesh role "+name)
	var presenter=Presenter.new();root.add_child(presenter)
	ck(presenter.bind(w,s.construction),"Actual existing presenter bound including 2 extension models")
	for id in [c1,c2]:
		var building:Dictionary=s.construction.get_instance(id)
		w.set_anchor(building.lat,building.lon)
		var shown:Dictionary={}
		for i in 250:
			presenter.refresh(building.lat,building.lon,200)
			await create_timer(.01).timeout
			shown=presenter.view_snapshot()
			if shown.meshes.has(id):break
		ck(shown.meshes.has(id),"Actual individual exterior rendered at its live world location")
		if shown.meshes.has(id):ck(str(shown.meshes[id].mesh).begins_with(str(building.definition_id)+"_"),"Correct selected model, not entire pack")
		else:print("RENDER_DIAGNOSTIC ",shown)

	var final:Dictionary=JSON.parse_string(JSON.stringify(s.snapshot(ecology),"",true,true))
	var peer=Session.new();ck(peer.configure(w) and not peer.load_snapshot(final).is_empty() and peer.production.snapshot()==s.production.snapshot(),"Actual new complete settlement saved/restored")
	if not barren.is_empty():
		var bad:=final.duplicate(true)
		for b in bad.construction.buildings:
			if b.id==c1:b.lat=barren[0];b.lon=barren[1];b.height_m=w.sample(b.lat,b.lon,int(b.created_day)).height
		ck(peer.load_snapshot(bad).is_empty(),"Forged woodland structure relocated to barren site rejected")
	print("EARLY_WORKPLACES_QA checks=",checks," failures=",failures," day=",s.construction.current_day()," buildings=",s.construction.instance_count()," jobs=",s.production.validation_job_ids().size()," stock=",s.production.inventory_snapshot())
	peer.close_site_clearance();s.close_site_clearance();presenter.queue_free();guide.queue_free();await process_frame;quit(1 if failures else 0)
