extends "res://game/tests/verify_stone_age_bootstrap.gd"
## New early recipes exercised through the actual ordinary world and station owner.
func run()->void:
	var w=World.new();ck(w.load_atlas(),"Actual reference atlas")
	var p=Plants.new(w.world_seed);var e=Ecology.new();ck(e.initialize(w,p),"Ordinary ecology owner")
	var s=Session.new();ck(s.configure(w) and s.ensure_gathering(e),"Ordinary manual workshop; no fixture")
	ck(s.production.inventory_snapshot().is_empty(),"No starting stock")
	harvest_rivers(w,s)
	ck(s.production.available("river_pebble")>=18 and s.production.available("alluvial_clay")>=3,"Actual hearth and yard stone/clay")
	var oak:=plant_at(w,50718072,40507732,"PLT-000026")
	ck(not oak.is_empty() and e.register_plant(oak,true),"Actual named oak")
	if oak.is_empty():quit(1);return
	var branch:Dictionary=s.loose._branch_definition(oak.id,"oak_branch",e.plant_locations)
	ck(s.gather_loose(branch.id,oak.lat,oak.lon,0).ok and s.production.available("oak_branch")>=4,"Actual detached branch stock")
	var wood:Dictionary=s.gather_plant(e,oak,"wood",oak.lat,oak.lon)
	ck(wood.ok and s.production.available("oak_log")>=10,"Actual finite tree harvest for splitting yard")
	var first:=plant_at(w,37874735,187405341,"PLT-000171")
	ck(not first.is_empty(),"Actual common reed")
	if first.is_empty():quit(1);return
	for item in reeds_near(w,first):
		if s.production.available("common_reed")>=20:break
		if not e.register_plant(item,true):continue
		var d:Dictionary=s.loose._branch_definition(item.id,"common_reed",e.plant_locations)
		var r:Dictionary=s.gather_loose(d.id,item.lat,item.lon,0)
		if r.ok:
			var alternative:Dictionary=s.loose._branch_definition(item.id,"common_reed_fiber",e.plant_locations)
			ck(s.loose.quote(alternative.id,item.lat,item.lon,Session.ERA,true).get("available",0)==int(d.capacity)-int(r.units),"Same finite pool for each reed option")
	ck(s.production.available("common_reed")>=20 and s.production.available("common_reed_fiber")==0,"No free fiber; sufficient whole reeds")
	for pair in [[71871516,139480490],[71871516,139480497],[71871517,139480492],[71871517,139480494],[71871519,139480494]]:
		if s.production.available("willow_twig")>=10:break
		var item:=plant_at(w,pair[0],pair[1],"PLT-000055")
		if item.is_empty() or not e.register_plant(item,true):continue
		var d:Dictionary=s.loose._branch_definition(item.id,"willow_twig",e.plant_locations)
		ck(s.gather_loose(d.id,item.lat,item.lon,0).ok,"Actual detached willow twig receipt")
	ck(s.production.available("willow_twig")>=10,"Sufficient real willow twigs")
	var anchor:Dictionary={"lat":-0.48476457217222,"lon":-2.10800875924686};var hearth:=vacant(w,s,anchor,"BLD-000031",0);ck(not hearth.is_empty(),"Actual hearth site")
	if hearth.is_empty() or failures>0:quit(1);return
	var placed:Dictionary=s.command({"api":1,"action":"place","definition_id":"BLD-000031","lat":hearth.lat,"lon":hearth.lon,"accept_conditional":true},0)
	ck(placed.ok,"Actual hearth placement")
	if not placed.ok:quit(1);return
	var h:String=placed.instance.id
	ck(s.command({"api":1,"action":"set_crew","instance_id":h,"workers":1},0).ok,"Manual hearth crew")
	var yard:=vacant(w,s,anchor,"BLD-000133",0);ck(not yard.is_empty(),"Separate actual splitting yard site")
	if yard.is_empty():quit(1);return
	placed=s.command({"api":1,"action":"place","definition_id":"BLD-000133","lat":yard.lat,"lon":yard.lon,"accept_conditional":true},0)
	ck(placed.ok,"Actual wood splitting yard placement")
	if not placed.ok:quit(1);return
	var y:String=placed.instance.id
	ck(s.command({"api":1,"action":"set_crew","instance_id":y,"workers":1},0).ok,"Manual yard crew")
	day_to(e,s,8)
	ck(s.construction.is_operational(h) and s.construction.is_operational(y),"Elapsed stages complete, actual stations")
	var raw_reed:int=s.production.available("common_reed");var raw_twig:int=s.production.available("willow_twig")
	var denied:Dictionary=s.command({"api":1,"action":"start_recipe","instance_id":y,"recipe_id":"reed_fiber_from_whole_reed","workers":1},8)
	ck(not denied.ok and s.production.available("common_reed")==raw_reed,"Wrong physical station rejects without input debit")
	var fiber:Dictionary=s.command({"api":1,"action":"start_recipe","instance_id":h,"recipe_id":"reed_fiber_from_whole_reed","workers":1},8)
	var fuel:Dictionary=s.command({"api":1,"action":"start_recipe","instance_id":y,"recipe_id":"split_willow_twig","workers":1},8)
	ck(fiber.ok and fuel.ok,"Actual owned two new recipe routes")
	ck(s.production.available("common_reed")==raw_reed-10 and s.production.available("willow_twig")==raw_twig-10 and s.production.available("common_reed_fiber")==0 and s.production.available("green_firewood")==0,"Exact finite reservation; no instant output")
	if not fiber.ok or not fuel.ok:print(fiber,fuel);quit(1);return
	var saved:Dictionary=JSON.parse_string(JSON.stringify(s.snapshot(e),"",true,true))
	var resumed:Dictionary=s.load_snapshot(saved)
	ck(not resumed.is_empty(),"Combined save round-trip while new jobs pending")
	if resumed.is_empty():quit(1);return
	e=resumed.ecology
	day_to(e,s,9)
	ck(s.production.job(fiber.job_id).status=="completed" and s.production.job(fuel.job_id).status=="completed","Elapsed jobs complete once")
	ck(s.production.available("common_reed_fiber")==5 and s.production.available("green_firewood")==8,"Exact new outputs")
	var thatch:Dictionary=s.command({"api":1,"action":"start_recipe","instance_id":h,"recipe_id":"reed_thatch_from_reed","workers":1},9)
	ck(thatch.ok,"New fiber unlocks actual existing whole-reed roofing chain")
	day_to(e,s,10)
	ck(s.production.available("common_reed_thatch")==9 and s.production.available("common_reed_fiber")==3 and s.production.available("common_reed")==raw_reed-20,"Exact chained quantities")
	for receipt in s.production.snapshot().external:
		ck(str(receipt).begins_with("gather:") or str(receipt).begins_with("loose:"),"External stock originated in real world")
	ck(s.production.audit().valid and s.production.audit().recipe_stock_loss_units==10,"Exact abstract loss 5+2+3")
	var complete:Dictionary=s.snapshot(e);var peer=Session.new()
	ck(peer.configure(w),"Fresh owner configured")
	var restored:Dictionary=peer.load_snapshot(JSON.parse_string(JSON.stringify(complete,"",true,true)))
	ck(not restored.is_empty() and peer.production.snapshot()==s.production.snapshot(),"Exact complete combined save restores")
	print("EARLY_ROUTE_QA checks=",checks," failures=",failures," whole_reeds=",raw_reed," twigs=",raw_twig," stock=",s.production.inventory_snapshot()," loss=",s.production.audit().recipe_stock_loss_units)
	peer.close_site_clearance();s.close_site_clearance();quit(1 if failures else 0)
