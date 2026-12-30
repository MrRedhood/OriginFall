extends "res://game/tests/verify_early_workplaces.gd"
## Real procedural finite stocks, historical 512 receipts, dedicated
## household/reed/fuel workplaces and cache material consumption.
const Regional=preload("res://game/tests/verify_regional_flora_revision3.gd")
const Raw=preload("res://game/tests/verify_raw_stock_flora_revision6.gd")
const NEW_RECIPES=["basket_hut_sort_whole_reed","basket_hut_prepare_reed_fiber","basket_hut_bundle_reed_thatch","forage_hut_sort_elderberry_seed","wood_camp_split_chestnut_log","wood_camp_split_stone_pine_log","wood_camp_split_jackfruit_tree_log"]
func stock_receipt(w,e,s,loc:Array,resource:String,kind:String)->bool:
	var item:=plant_at(w,loc[1],loc[2],loc[0])
	ck(not item.is_empty(),"Actual regional source "+resource)
	if item.is_empty():return false
	var before:int=s.production.available(resource)
	var receipt:Dictionary=s.gather_plant(e,item,kind,item.lat,item.lon)
	ck(receipt.ok and receipt.resource_id==resource and receipt.units>0 and s.production.available(resource)==before+int(receipt.units),"Exact finite acquisition "+resource)
	return receipt.ok and receipt.resource_id==resource
func build_site(w,e,s,anchor:Dictionary,definition:String,days:int)->String:
	var day:int=s.construction.current_day()
	var site:=workplace_site(w,s,e,anchor,definition,day)
	ck(not site.is_empty(),"Actual cleared valid site "+definition)
	if site.is_empty():return ""
	var instance:=place(s,definition,site,2)
	if instance.is_empty():return ""
	ck(not s.construction.is_operational(instance),"Actual staged building "+definition)
	day_to(e,s,day+days)
	ck(s.construction.is_operational(instance),"Actual complete building "+definition)
	return instance if s.construction.is_operational(instance) else ""
func run()->void:
	var w=World.new();ck(w.new_world(1234567,7),"Actual seeded terrain, no stock fixtures")
	var e=Ecology.new();ck(e.initialize(w,Plants.new(w.world_seed)),"Actual living ecology")
	var old=Session.new();ck(old.configure(w,Catalog.new("res://tests/fixtures/production_catalog_512.json")) and old.ensure_gathering(e),"Exact historical 512 catalog and normal owners")
	old.set_site_async_generation(false)
	ck(old.production.inventory_snapshot().is_empty(),"No free initial inventory")
	for loc in Regional.LOCATIONS[1234567]:
		if not stock_receipt(w,e,old,loc,str(Regional.RESOURCES[loc[0]][1]),"wood"):quit(1);return
	for loc in Raw.RAW_LOCS[1234567]:
		if loc[0]=="PLT-000007" and not stock_receipt(w,e,old,loc,"elderberry","edible"):quit(1);return
	ck(old.production.available("elderberry")>=6 and old.production.available("elderberry_seed")==0,"Only exact fruit was collected, no free seed")
	harvest_bank(w,old)
	var oak:=collect_region(w,e,old,26,"oak_branch",40)
	ck(not oak.is_empty() and old.production.available("oak_branch")>=40,"Actual structural branch stock")
	if oak.is_empty():quit(1);return
	var receipt:Dictionary=old.gather_plant(e,oak,"wood",oak.lat,oak.lon)
	ck(receipt.ok and receipt.units>=10,"Actual structural timber")
	collect_region(w,e,old,26,"oak_leaf",2)
	collect_region(w,e,old,55,"willow_twig",6)
	collect_region(w,e,old,171,"common_reed",100)
	ck(old.production.available("common_reed")>=100 and old.production.available("oak_leaf")>=2 and old.production.available("willow_twig")>=6,"Actual cache and weaving stock")
	if failures>0:quit(1);return
	var hearth:=build_site(w,e,old,oak,"BLD-000031",3)
	if hearth.is_empty():quit(1);return
	# A genuine pending historical receipt remains in escrow into the new catalog.
	var d:int=old.construction.current_day()
	var prior:Dictionary=old.command({"api":1,"action":"start_recipe","instance_id":hearth,"recipe_id":"reed_fiber_from_whole_reed","workers":1},d)
	ck(prior.ok and old.production.available("common_reed_fiber")==0,"Historical real job reserved, nothing free")
	var old_inventory:=JSON.stringify(old.production.inventory_snapshot(),"",true,true)
	var name:="user://household512_before.json";ck(old.save(e,name),"Exact 512 historical combined checkpoint")
	var s=Session.new();ck(s.configure(w),"Current production owner")
	var resumed:Dictionary=s.restore_file(name)
	ck(not resumed.is_empty() and s.production.job(prior.job_id).status=="running" and JSON.stringify(s.production.inventory_snapshot(),"",true,true)==old_inventory,"Exact preserved earlier pending owner and resources")
	if resumed.is_empty():quit(1);return
	e=resumed.ecology;old.close_site_clearance();s.set_site_async_generation(false)
	day_to(e,s,d+1)
	ck(s.production.available("common_reed_fiber")==5,"Exactly once old completion")
	for rid in ["reed_fiber_from_whole_reed","reed_thatch_from_reed","reed_thatch_from_reed"]:
		if execute(e,s,hearth,rid,1).is_empty():quit(1);return
	var b:Dictionary=s.construction.get_instance(hearth)
	var basket:=build_site(w,e,s,b,"BLD-000118",9)
	if basket.is_empty():quit(1);return
	# Specialization consumes actual raw stocks and yields an intermediate chain
	# that can construct an actual cache rather than pretending to add capacity.
	var guide=Guide.new();root.add_child(guide);guide.bind(s.catalog);guide.bind_workshop(s.construction,s.production,func():return s.context(oak.lat,oak.lon));await process_frame
	for rid in NEW_RECIPES.slice(0,3):
		ck(guide.find_reference(rid,true)==1 and guide.select_reference(rid) and guide.station_choices.item_count==1 and guide.station_choices.get_selected_metadata()==basket,"Exact useful household guide "+rid)
		ck(not s.command({"api":1,"action":"start_recipe","instance_id":hearth,"recipe_id":rid,"workers":1},s.construction.current_day()).ok,"Wrong physical workplace rejected "+rid)
	for i in range(4):
		if execute(e,s,basket,NEW_RECIPES[0],1).is_empty():quit(1);return
	if execute(e,s,basket,NEW_RECIPES[1],1).is_empty():quit(1);return
	for i in range(2):
		if execute(e,s,basket,NEW_RECIPES[2],1).is_empty():quit(1);return
	ck(s.production.available("common_reed_culm")==6 and s.production.available("common_reed_fiber")==8 and s.production.available("common_reed_thatch")==28,"Exact reachable intermediate stock from specialized weaving chain")
	var cache_before_culm:int=s.production.available("common_reed_culm")
	var cache_before_fiber:int=s.production.available("common_reed_fiber")
	var cache:=build_site(w,e,s,b,"BLD-000021",4)
	if cache.is_empty():quit(1);return
	ck(s.production.available("common_reed_culm")==cache_before_culm-4 and s.production.available("common_reed_fiber")==cache_before_fiber-1,"Actual constructed cache consumes produced culms and fiber once")
	var camp:=build_site(w,e,s,b,"BLD-000121",6)
	if camp.is_empty():quit(1);return
	var hut:=build_site(w,e,s,b,"BLD-000130",8)
	if hut.is_empty():quit(1);return
	var p=Profiles.new(s.catalog);p.construction_catalog=s.construction
	ck(p.inspect("PLT-000007").used_in.has("Recover elderberry seed stock (nonfood)"),"Actual tapped elderberry profile links seed-only use")
	var presenter=Presenter.new();root.add_child(presenter)
	ck(presenter.bind(w,s.construction),"Actual exterior presenter attached")
	for id in [basket,cache]:
		var building:Dictionary=s.construction.get_instance(id)
		w.set_anchor(building.lat,building.lon)
		var shown:Dictionary={}
		for i in 250:
			presenter.refresh(building.lat,building.lon,200)
			await create_timer(.01).timeout
			shown=presenter.view_snapshot()
			if shown.meshes.has(id):break
		ck(shown.meshes.has(id),"Actual individual built weave/cache exterior rendered")
		if shown.meshes.has(id):ck(str(shown.meshes[id].mesh).begins_with(str(building.definition_id)+"_"),"Correct exact visual model, not entire pack")
	for expected in [["BLD-000118",15],["BLD-000121",7],["BLD-000130",5]]:
		var prof:Dictionary=p.inspect(expected[0])
		ck(prof.recipes.size()==expected[1] and s.catalog.list_recipes("",expected[0]).all(func(r):return prof.recipes.any(func(line):return line.begins_with(r.name+" • "))),"Exact actual building profile recipes "+expected[0])
	# The non-food seed-only processing route must consume actual fruit,
	# escrow once, survive save/reload, and may not output extra edible stock.
	var fruit:int=s.production.available("elderberry")
	ck(guide.find_reference(NEW_RECIPES[3],true)==1 and guide.select_reference(NEW_RECIPES[3]) and guide.station_choices.get_selected_metadata()==hut,"Actual seed recovery route guidance")
	d=s.construction.current_day()
	var seed:Dictionary=s.command({"api":1,"action":"start_recipe","instance_id":hut,"recipe_id":NEW_RECIPES[3],"workers":1},d)
	ck(seed.ok and s.production.available("elderberry")==fruit-6 and s.production.available("elderberry_seed")==0,"Actual fruit escrow, no seed duplication or instant output")
	ck(not s.command({"api":1,"action":"start_recipe","instance_id":hut,"recipe_id":NEW_RECIPES[3],"workers":1},d).ok,"Busy seed worker cannot spend twice")
	var snapshot:Dictionary=JSON.parse_string(JSON.stringify(s.snapshot(e),"",true,true))
	resumed=s.load_snapshot(snapshot)
	ck(not resumed.is_empty() and s.production.available("elderberry")==fruit-6 and s.production.available("elderberry_seed")==0,"Actual new seed recipe pending checkpoint")
	if resumed.is_empty():quit(1);return
	e=resumed.ecology
	day_to(e,s,d+1)
	ck(s.production.job(seed.job_id).status=="completed" and s.production.available("elderberry_seed")==2 and s.production.available("elderberry")==fruit-6,"Only seed output and exact fruit loss")
	guide.bind_workshop(s.construction,s.production,func():return s.context(oak.lat,oak.lon))
	for rid in NEW_RECIPES.slice(4):
		ck(guide.find_reference(rid,true)==1 and guide.select_reference(rid) and guide.station_choices.get_selected_metadata()==camp,"Exact owned regional fuel route "+rid)
		if execute(e,s,camp,rid,1).is_empty():quit(1);return
	ck(s.production.available("green_firewood")==18 and s.production.available("elderberry_seed")==2 and s.production.audit().valid,"Final exact useful household resources and conservation")
	var external:Dictionary=s.production.snapshot().external
	for id in external:ck(str(id).begins_with("gather:") or str(id).begins_with("loose:"),"Every raw receipt belongs to actual world")
	var peer=Session.new();ck(peer.configure(w) and not peer.load_snapshot(JSON.parse_string(JSON.stringify(s.snapshot(e),"",true,true))).is_empty() and peer.production.snapshot()==s.production.snapshot(),"Exact final real production state restored")
	print("HOUSEHOLD_PROCESSING_QA checks=",checks," failures=",failures," day=",s.construction.current_day()," buildings=",s.construction.list_instances(true).size()," new_recipes=",NEW_RECIPES.size()," stock=",s.production.inventory_snapshot()," external_receipts=",external.size())
	peer.close_site_clearance();s.close_site_clearance();presenter.queue_free();guide.queue_free();await process_frame;quit(1 if failures else 0)
