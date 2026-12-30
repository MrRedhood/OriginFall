extends "res://game/tests/verify_early_workplaces.gd"
## Actual latest revision-7 world: exact prior revision-5 and -6 regional
## source identities, old 505 gathered-stock checkpoint, current 512 jobs.
## No aquatic taxon substitutions, fixture stock or real-world food advice.
const Forest=preload("res://game/tests/verify_forest_stock_flora_revision5.gd")
const Raw=preload("res://game/tests/verify_raw_stock_flora_revision6.gd")
func take(w,e,s,loc:Array,resource:String,kind:String,wanted:int)->bool:
	var item:=plant_at(w,loc[1],loc[2],loc[0])
	ck(not item.is_empty() and item.get("supplemental_revision",0) in [5,6],"Exact actual earlier regional source in current revision7: "+resource)
	if item.is_empty():return false
	while s.production.available(resource)<wanted:
		var previous:int=s.production.available(resource)
		var r:Dictionary=s.gather_plant(e,item,kind,item.lat,item.lon)
		ck(r.ok and r.resource_id==resource and r.units>0 and s.production.available(resource)==previous+int(r.units),"Actual finite canonical regional stock "+resource)
		if not r.ok:return false
	return true
func run()->void:
	var w=World.new();ck(w.new_world(1234567,7),"Actual signed latest revision7 procedural geography")
	var e=Ecology.new();ck(e.initialize(w,Plants.new(w.world_seed)),"Ordinary living ecology")
	var old=Session.new();ck(old.configure(w,Catalog.new("res://tests/fixtures/production_catalog_505.json")) and old.ensure_gathering(e),"Actual historical 505 construction and stock owners")
	old.set_site_async_generation(false)
	ck(old.production.inventory_snapshot().is_empty(),"No free initial resources")
	var acquired:=0
	for loc in Forest.FOREST_LOCS[1234567]:
		if loc[0]=="PLT-000169":continue # no generic rare ebony fuel shortcut
		var spec:Array=Forest.FOREST_RES[loc[0]]
		var wanted:=20 if spec[1]=="wood" else 3 if spec[0] in ["brazil_nut","macadamia_nut"] else 6
		if not take(w,e,old,loc,str(spec[0]),str(spec[1]),wanted):quit(1);return
		acquired+=1
	for loc in Raw.RAW_LOCS[1234567]:
		if loc[0]!="PLT-000009":continue
		if not take(w,e,old,loc,"sloe","edible",6):quit(1);return
		acquired+=1
	ck(acquired==7,"Exact seven useful newly processed finite sources")
	harvest_bank(w,old)
	var oak:=collect_region(w,e,old,26,"oak_branch",8)
	ck(not oak.is_empty() and old.production.available("oak_branch")>=5,"Actual existing structural branches")
	if oak.is_empty():quit(1);return
	var timber:Dictionary=old.gather_plant(e,oak,"wood",oak.lat,oak.lon)
	ck(timber.ok and timber.units>=10,"Actual named structural timber")
	collect_region(w,e,old,171,"common_reed",30)
	ck(old.production.available("common_reed")>=30,"Actual reed stocks for roof/fiber")
	var site:=vacant(w,old,oak,"BLD-000031",0)
	ck(not site.is_empty(),"Actual cleared hearth")
	if site.is_empty() or failures>0:quit(1);return
	var hearth:=place(old,"BLD-000031",site,2)
	day_to(e,old,3);ck(old.construction.is_operational(hearth),"Actual complete hearth")
	var pending:Dictionary=old.command({"api":1,"action":"start_recipe","instance_id":hearth,"recipe_id":"reed_fiber_from_whole_reed","workers":1},3)
	ck(pending.ok,"Actual prior 505 job and regional raw ownership")
	var old_snapshot:Dictionary=old.snapshot(e)
	var filename:="user://regional_processing_old505.json";ck(old.save(e,filename),"Real old505 combined save")
	var s=Session.new();ck(s.configure(w),"Current 512 owner with same exact runtime building catalog")
	var restored:Dictionary=s.restore_file(filename)
	ck(not restored.is_empty() and s.production.job(pending.job_id).status=="running","Actual 505 pending job migrates")
	if restored.is_empty():quit(1);return
	e=restored.ecology
	ck(JSON.parse_string(JSON.stringify(s.production.inventory_snapshot(),"",true,true))==JSON.parse_string(JSON.stringify(old_snapshot.production.inventory,"",true,true)),"Exact earlier finite regional raw stock restored")
	old.close_site_clearance()
	day_to(e,s,4)
	ck(s.production.available("common_reed_fiber")==5,"Actual old receipt settles once")
	for rid in ["reed_fiber_from_whole_reed","reed_thatch_from_reed"]:
		if execute(e,s,hearth,rid,1).is_empty():quit(1);return
	var current_day:int=s.construction.current_day()
	var b:Dictionary=s.construction.get_instance(hearth)
	var hut_site:=workplace_site(w,s,e,b,"BLD-000130",current_day)
	ck(not hut_site.is_empty(),"Actual eligible woodland companion workplace")
	if hut_site.is_empty():quit(1);return
	var hut:=place(s,"BLD-000130",hut_site,2)
	ck(not hut.is_empty() and not s.construction.is_operational(hut),"Actual staged forest hut")
	day_to(e,s,current_day+9)
	ck(s.construction.is_operational(hut),"Actual forest packing workshop completed")
	var guide=Guide.new();root.add_child(guide);guide.bind(s.catalog);guide.bind_workshop(s.construction,s.production,func():return s.context(oak.lat,oak.lon));await process_frame
	for rid in ["starter_hand_split_sequoia_log","starter_hand_split_sequoia_log","dry_firewood_hearth_small","camp_dry_wild_fig","camp_dry_tamarind_pod","camp_dry_passion_fruit"]:
		ck(guide.find_reference(rid,true)==1 and guide.select_reference(rid) and guide.station_choices.item_count>0 and guide.station_choices.get_selected_metadata()==hearth,"Actual exact guide route "+rid)
		if execute(e,s,hearth,rid,2 if rid.begins_with("camp_dry_") or rid=="dry_firewood_hearth_small" else 1).is_empty():quit(1);return
	# A new actual regional drying job persists halfway through its elapsed
	# work and cannot grant output or reserve twice on restore.
	current_day=s.construction.current_day()
	var raw:int=s.production.available("sloe");var dry:int=s.production.available("camp_dried_wild_forage")
	ck(guide.find_reference("camp_dry_sloe",true)==1 and guide.select_reference("camp_dry_sloe"),"Actual new regional guide")
	pending=s.command({"api":1,"action":"start_recipe","instance_id":hearth,"recipe_id":"camp_dry_sloe","workers":1},current_day)
	ck(pending.ok and s.production.available("sloe")==raw-6 and s.production.available("camp_dried_wild_forage")==dry,"Exact finite raw reserve without instant output")
	day_to(e,s,current_day+1)
	ck(s.production.job(pending.job_id).status!="completed","Real elapsed first day not enough")
	var partial:Dictionary=JSON.parse_string(JSON.stringify(s.snapshot(e),"",true,true))
	restored=s.load_snapshot(partial);ck(not restored.is_empty() and s.production.available("sloe")==raw-6 and s.production.available("camp_dried_wild_forage")==dry,"Exact pending actual new receipt save restore")
	if restored.is_empty():quit(1);return
	e=restored.ecology;guide.bind_workshop(s.construction,s.production,func():return s.context(oak.lat,oak.lon))
	day_to(e,s,current_day+2)
	ck(s.production.job(pending.job_id).status=="completed" and s.production.available("camp_dried_wild_forage")==dry+3,"Exact new forage output once")
	for rid in ["forage_hut_pack_brazil_nut","forage_hut_pack_macadamia_nut"]:
		ck(guide.find_reference(rid,true)==1 and guide.select_reference(rid) and guide.station_choices.item_count>0 and guide.station_choices.get_selected_metadata()==hut,"Actual new ration route at exact forest hut")
		var wrong:Dictionary=s.command({"api":1,"action":"start_recipe","instance_id":hearth,"recipe_id":rid,"workers":1},s.construction.current_day())
		ck(not wrong.ok,"Wrong physical station rejected "+rid)
		if execute(e,s,hut,rid,1).is_empty():quit(1);return
	ck(s.production.available("camp_fruit_nut_ration")==16 and s.production.available("camp_dried_wild_forage")==0 and s.production.available("green_firewood")==0 and s.production.available("dry_firewood")==1,"Real seven regional operations yield exact stock")
	ck(s.catalog.recipes_using("duckweed_biomass").is_empty() and s.catalog.recipes_using("azolla_biomass").is_empty(),"Generic aquatic biomass not substituted into different taxonomic outputs")
	ck(s.production.audit().valid,"Exact conservation")
	var external:Dictionary=s.production.snapshot().external
	for id in external:ck(str(id).begins_with("gather:") or str(id).begins_with("loose:"),"Every external raw receipt derives from real geography")
	var p=Profiles.new(s.catalog);p.construction_catalog=s.construction
	# Some regional ingredients now support additional orchard or meal recipes.
	# Verify each exact route without assuming every raw stock is single-use.
	var expected_routes:Dictionary={
		"PFS-000006": [
			"camp_dry_wild_fig",
			"dry_owned_wild_fig"
		],
		"PFS-000008": [
			"camp_dry_tamarind_pod",
			"prepare_dish_tamarind_rice",
			"prepare_dish_sambar",
			"prepare_dish_bisi_bele_bath"
		],
		"PFS-000013": [
			"camp_dry_passion_fruit"
		],
		"PFS-000035": [
			"forage_hut_pack_brazil_nut"
		]
	}
	for aid in expected_routes:
		var profile:Dictionary=p.inspect(aid)
		var actual_routes:Array=Array(profile.staged_recipe_links).duplicate()
		var wanted_routes:Array=expected_routes[aid].duplicate()
		actual_routes.sort()
		wanted_routes.sort()
		ck(actual_routes==wanted_routes and profile.used_in.size()>0,"Actual raw stock tap guides downstream recipe "+aid)
	ck(p.inspect("PFS-000104").recipes.size()==9 and p.inspect("PFS-000072").staged_alias_recipe_links["camp_dried_wild_forage"].size()==21,"Exact ration and forage alias profile relationship sets")
	var peer=Session.new();ck(peer.configure(w) and not peer.load_snapshot(JSON.parse_string(JSON.stringify(s.snapshot(e),"",true,true))).is_empty() and peer.production.snapshot()==s.production.snapshot(),"Exact final new world stock and job save")
	print("LATE_REGIONAL_PROCESSING_QA checks=",checks," failures=",failures," day=",s.construction.current_day()," new_resources_processed=",acquired," stock=",s.production.inventory_snapshot()," exact_external_receipts=",external.size())
	peer.close_site_clearance();s.close_site_clearance();guide.queue_free();await process_frame;quit(1 if failures else 0)
