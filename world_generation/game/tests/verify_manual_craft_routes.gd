extends "res://game/tests/verify_stone_age_bootstrap.gd"
## Actual ordinary player lane: only real gathered stocks and actual stations;
## no injected starting inventory, research grant, temporary workshop, or
## execution of a future-era station.
const Guide=preload("res://game/scripts/recipe_book_panel.gd")
func find_birch(w)->Dictionary:
	var tries:=0
	for i in range(w.environment.provinces.size()):
		var ll:Array=w.center(Vector2i(i%World.WIDTH,i/World.WIDTH))
		var sample:Dictionary=w.sample(ll[0],ll[1],180)
		if sample.water!="none":continue
		var eligible:Array[int]=w.habitat.flora_eligible(sample.vegetation_pool,sample,ll[0])
		if 147 not in eligible:continue
		tries+=1
		var view=w.render_snapshot();view.set_anchor(ll[0],ll[1])
		for z in range(-1,2):
			for x in range(-1,2):
				for item in view.natural_instances(Vector2i(x,z),180):
					if item.asset=="PLT-000147":return item
		if tries>=128:break
	return {}
func place_station(w,s,anchor:Dictionary,definition_id:String)->String:
	var site:=vacant(w,s,anchor,definition_id,0)
	ck(not site.is_empty(),"Actual station site "+definition_id)
	if site.is_empty():return ""
	var placed:Dictionary=s.command({"api":1,"action":"place","definition_id":definition_id,"lat":site.lat,"lon":site.lon,"accept_conditional":true},0)
	ck(placed.ok,"Actual station placement "+definition_id)
	if not placed.ok:return ""
	var id:String=placed.instance.id
	ck(s.command({"api":1,"action":"set_crew","instance_id":id,"workers":1},0).ok,"Existing station crew")
	return id
func guide_check(guide,s,id:String)->void:
	var r:Dictionary=s.catalog.recipe(id)
	ck(guide.find_reference(id,true)==1 and guide.select_reference(id),"Selectable canonical recipe "+id)
	ck(guide.detail.text.contains("Stone Age") and guide.detail.text.contains(s.catalog.workstation(r.workstation).name) and guide.detail.text.contains("Accounted loss: %d"%int(r.loss_units)),"Accurate era, station, and balance guide "+id)
	for q in [r.inputs,r.outputs]:
		for resource in q:ck(guide.detail.text.contains(s.catalog.resource(resource).name+" × %d"%int(q[resource])),"Exact guide quantity "+id+" / "+resource)
func start_craft(s,station:String,id:String)->Dictionary:
	var day:int=s.construction.current_day()
	var r:Dictionary=s.catalog.recipe(id)
	var before:Dictionary=s.production.inventory_snapshot()
	var job:Dictionary=s.command({"api":1,"action":"start_recipe","instance_id":station,"recipe_id":id,"workers":1},day)
	ck(job.ok,"Player command "+id)
	if not job.ok:return job
	for item in r.inputs:ck(s.production.available(item)==int(before.get(item,0))-int(r.inputs[item]),"Reserved actual stock "+id)
	for item in r.outputs:ck(s.production.available(item)==int(before.get(item,0)),"No instant output "+id)
	var again:Dictionary=s.command({"api":1,"action":"start_recipe","instance_id":station,"recipe_id":id,"workers":1},day)
	ck(not again.ok,"Busy station rejects second reservation "+id)
	job["before"]=before
	return job
func completed_craft(s,job:Dictionary,id:String)->void:
	if not job.get("ok",false):return
	var r:Dictionary=s.catalog.recipe(id)
	ck(s.production.job(job.job_id).status=="completed","Elapsed craft finished "+id)
	for item in r.inputs:ck(s.production.available(item)==int(job.before.get(item,0))-int(r.inputs[item]),"No double-consumption "+id)
	for item in r.outputs:ck(s.production.available(item)==int(job.before.get(item,0))+int(r.outputs[item]),"Exact completed output "+id)
func run()->void:
	var w=World.new();ck(w.load_atlas(),"Actual reference atlas")
	var e=Ecology.new();ck(e.initialize(w,Plants.new(w.world_seed)),"Ordinary native ecology")
	var s=Session.new();ck(s.configure(w) and s.ensure_gathering(e),"Actual manual world session")
	ck(s.production.inventory_snapshot().is_empty(),"Zero initial stock")
	harvest_rivers(w,s)
	var oak:=plant_at(w,50718072,40507732,"PLT-000026")
	ck(not oak.is_empty() and e.register_plant(oak,true),"Actual named oak")
	if oak.is_empty():quit(1);return
	var oak_branch:Dictionary=s.loose._branch_definition(oak.id,"oak_branch",e.plant_locations)
	ck(s.gather_loose(oak_branch.id,oak.lat,oak.lon,0).ok and s.gather_plant(e,oak,"wood",oak.lat,oak.lon).ok,"Real oak inputs")
	var birch:=find_birch(w);ck(not birch.is_empty(),"Native birch in actual habitat")
	if birch.is_empty():quit(1);return
	var b:Dictionary=s.gather_plant(e,birch,"wood",birch.lat,birch.lon);ck(b.ok and b.resource_id=="birch_log" and int(b.units)>=10,"Exact native birch log receipt")
	var first:=plant_at(w,37874735,187405341,"PLT-000171")
	ck(not first.is_empty(),"Native reed stock")
	if first.is_empty():quit(1);return
	for item in reeds_near(w,first):
		if s.production.available("common_reed")>=30:break
		if not e.register_plant(item,true):continue
		var d:Dictionary=s.loose._branch_definition(item.id,"common_reed",e.plant_locations)
		s.gather_loose(d.id,item.lat,item.lon,0)
	ck(s.production.available("common_reed")>=30 and s.production.available("common_reed_culm")==0,"Native gathered whole reeds, no free culms")
	for pair in [[71871516,139480490],[71871516,139480497],[71871517,139480492],[71871517,139480494],[71871519,139480494]]:
		if s.production.available("willow_branch")>=10:break
		var item:=plant_at(w,pair[0],pair[1],"PLT-000055")
		if item.is_empty() or not e.register_plant(item,true):continue
		var d:Dictionary=s.loose._branch_definition(item.id,"willow_branch",e.plant_locations)
		ck(s.gather_loose(d.id,item.lat,item.lon,0).ok,"Real willow branch receipt")
	ck(s.production.available("willow_branch")>=10,"Enough real willow branches")
	var anchor:Dictionary={"lat":-0.48476457217222,"lon":-2.10800875924686}
	var h:=place_station(w,s,anchor,"BLD-000031")
	var y:=place_station(w,s,anchor,"BLD-000133")
	if failures>0 or h.is_empty() or y.is_empty():print("PRECONDITIONS ",s.production.inventory_snapshot());quit(1);return
	day_to(e,s,8)
	ck(s.construction.is_operational(h) and s.construction.is_operational(y),"Both stations operational after elapsed construction")
	var guide=Guide.new();root.add_child(guide);guide.bind(s.catalog);guide.construction_catalog=s.construction;await process_frame
	# Guide lists every new recipe, even those conditional on locally accessible geology.
	for id in ["sort_whole_reed_culms","trim_willow_branch_bark","split_oak_log_recover_bark","split_birch_log_recover_bark","dry_firewood_hearth_small","hand_sort_andesite_rough_block","hand_sort_rhyolite_rough_block","hand_sort_pumice_rough_block","hand_sort_scoria_rough_block","hand_sort_tuff_rough_block","hand_sort_pumice_gravel","hand_sort_scoria_gravel"]:
		guide_check(guide,s,id)
	var raw:int=s.production.available("common_reed")
	var wrong:Dictionary=s.command({"api":1,"action":"start_recipe","instance_id":y,"recipe_id":"sort_whole_reed_culms","workers":1},8)
	ck(not wrong.ok and s.production.available("common_reed")==raw,"Wrong station does not debit material")
	var first_job:=start_craft(s,h,"sort_whole_reed_culms")
	var oak_job:=start_craft(s,y,"split_oak_log_recover_bark")
	var pending:Dictionary=JSON.parse_string(JSON.stringify(s.snapshot(e),"",true,true))
	var restored:Dictionary=s.load_snapshot(pending)
	ck(not restored.is_empty(),"Actual combined pending save reload")
	if restored.is_empty():quit(1);return
	e=restored.ecology;guide.construction_catalog=s.construction
	day_to(e,s,9)
	completed_craft(s,first_job,"sort_whole_reed_culms");completed_craft(s,oak_job,"split_oak_log_recover_bark")
	var next_job:=start_craft(s,h,"sort_whole_reed_culms")
	var birch_job:=start_craft(s,y,"split_birch_log_recover_bark")
	day_to(e,s,10)
	completed_craft(s,next_job,"sort_whole_reed_culms");completed_craft(s,birch_job,"split_birch_log_recover_bark")
	var fiber:=start_craft(s,h,"reed_fiber_from_whole_reed")
	day_to(e,s,11);completed_craft(s,fiber,"reed_fiber_from_whole_reed")
	var thatch:=start_craft(s,h,"reed_thatch_handbundle")
	day_to(e,s,12);completed_craft(s,thatch,"reed_thatch_handbundle")
	ck(s.production.available("common_reed_thatch")==10 and s.production.available("common_reed_culm")==4 and s.production.available("common_reed_fiber")==3 and s.production.available("common_reed_leaves")==4 and s.production.available("common_reed")==raw-30,"New recipe unlocks actual construction roofing stock")
	var trim:=start_craft(s,h,"trim_willow_branch_bark")
	day_to(e,s,13);completed_craft(s,trim,"trim_willow_branch_bark")
	var dry:=start_craft(s,h,"dry_firewood_hearth_small")
	if not dry.get("ok",false):quit(1);return
	ck(s.command({"api":1,"action":"cancel_recipe","job_id":dry.job_id},13).ok and s.production.available("green_firewood")==12,"Cancel returns exact consumed-input reservation")
	ck(not s.command({"api":1,"action":"cancel_recipe","job_id":dry.job_id},13).ok,"No duplicate cancel")
	dry=start_craft(s,h,"dry_firewood_hearth_small")
	day_to(e,s,14)
	ck(s.production.job(dry.job_id).status!="completed" and s.production.available("dry_firewood")==0,"Slow alternative costs elapsed game time")
	pending=JSON.parse_string(JSON.stringify(s.snapshot(e),"",true,true));restored=s.load_snapshot(pending)
	ck(not restored.is_empty(),"Partial slow drying save restores")
	if restored.is_empty():quit(1);return
	e=restored.ecology;guide.construction_catalog=s.construction
	day_to(e,s,15);completed_craft(s,dry,"dry_firewood_hearth_small")
	ck(s.production.available("green_firewood")==2 and s.production.available("dry_firewood")==5 and s.production.available("oak_bark")==2 and s.production.available("birch_bark")==2 and s.production.available("willow_bark_strips")==2,"Fuel chain and distinct finite byproducts")
	ck(s.production.audit().valid and s.production.audit().recipe_stock_loss_units==20,"Exact all-lane loss accounting")
	for receipt in s.production.snapshot().external:
		ck(str(receipt).begins_with("gather:") or str(receipt).begins_with("loose:"),"Only genuine source receipts")
	var done:Dictionary=s.production.inventory_snapshot()
	day_to(e,s,16);ck(s.production.inventory_snapshot()==done,"No repeated outputs")
	print("MANUAL_CRAFT_QA checks=",checks," failures=",failures," stock=",s.production.inventory_snapshot()," loss=",s.production.audit().recipe_stock_loss_units," birch=",birch.id," hash=",JSON.stringify(s.production.snapshot(),"",true,true).sha256_text())
	guide.queue_free();await process_frame;s.close_site_clearance();quit(1 if failures else 0)
