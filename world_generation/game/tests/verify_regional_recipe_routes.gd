extends "res://game/tests/verify_camp_food_routes.gd"
## Actual revision-4 finite source receipts, all ten new recipes and a completed hearth.
const Wild=preload("res://game/tests/verify_wild_stock_flora_revision4.gd")
func run()->void:
	var w=World.new();ck(w.new_world(1234567,4),"Real signed procedural revision4 world")
	var e=Ecology.new();ck(e.initialize(w,Plants.new(w.world_seed)),"Ordinary ecology")
	var s=Session.new();ck(s.configure(w) and s.ensure_gathering(e),"Ordinary independent workshop")
	s.set_site_async_generation(false)
	ck(s.production.inventory_snapshot().is_empty(),"No starting resources")
	var anchor:Dictionary={}
	for loc in Wild.WILD_LOCS[1234567]:
		var spec:Array=Wild.WILD_RES[loc[0]]
		var item:=plant_at(w,loc[1],loc[2],loc[0])
		ck(not item.is_empty(),"Exact actual regional flora "+str(loc[0]))
		if item.is_empty():quit(1);return
		anchor=item
		var total:=0
		while total<int(spec[2]):
			var r:Dictionary=s.gather_plant(e,item,spec[1],item.lat,item.lon)
			ck(r.ok and r.resource_id==spec[0] and r.units>0,"Exact finite owned raw "+str(spec[0]))
			if not r.ok:quit(1);return
			total+=int(r.units)
		ck(total==spec[2] and s.production.available(spec[0])==total,"Exact total finite stock")
		ck(not s.gather_plant(e,item,spec[1],item.lat,item.lon).ok,"Exhausted source cannot duplicate "+str(spec[0]))
	harvest_rivers(w,s)
	var site:=vacant(w,s,anchor,"BLD-000031",0);ck(not site.is_empty(),"Valid cleared hearth site")
	if site.is_empty() or failures>0:quit(1);return
	var placed:Dictionary=s.command({"api":1,"action":"place","definition_id":"BLD-000031","lat":site.lat,"lon":site.lon,"accept_conditional":true},0)
	ck(placed.ok,"Actual communal hearth placed")
	if not placed.ok:quit(1);return
	var hearth:String=placed.instance.id
	ck(s.command({"api":1,"action":"set_crew","instance_id":hearth,"workers":2},0).ok,"Manual construction crew")
	day_to(e,s,3);ck(s.construction.is_operational(hearth),"Actual elapsed hearth")
	var guide=Guide.new();root.add_child(guide);guide.bind(s.catalog);guide.bind_workshop(s.construction,s.production,func():return s.context(0,0));await process_frame;guide.open_guide()
	var loss:=0
	for rid in ["starter_hand_split_teak_log","starter_hand_split_mahogany_log","dry_firewood_hearth_small","camp_dry_blueberry","camp_dry_bilberry","camp_dry_lingonberry","camp_dry_cloudberry","camp_dry_mulberry","camp_ration_walnut","camp_ration_hickory_nut","camp_ration_pecan"]:
		var result:=run_job(e,s,hearth,rid,guide,2 if rid.begins_with("camp_dry_") or rid=="dry_firewood_hearth_small" else 1,rid=="camp_dry_cloudberry")
		if result.is_empty():quit(1);return
		e=result.ecology;loss+=result.loss
	ck(s.production.available("dry_firewood")==0 and s.production.available(DRIED)==6 and s.production.available(RATION)==12,"Exact five dried batches, three ration receipts")
	ck(s.production.audit().valid and s.production.audit().recipe_stock_loss_units==loss and loss==38,"Full conserved production stock ledger")
	for receipt in s.production.snapshot().external:ck(str(receipt).begins_with("gather:") or str(receipt).begins_with("loose:"),"Every raw source owned from actual geography")
	var peer=Session.new()
	ck(peer.configure(w) and not peer.load_snapshot(JSON.parse_string(JSON.stringify(s.snapshot(e),"",true,true))).is_empty(),"Combined progressed save restored")
	ck(peer.production.snapshot()==s.production.snapshot() and peer.production.audit().valid,"Exact final owned stock, receipts, jobs")
	print("REGIONAL_RECIPE_QA checks=",checks," failures=",failures," day=",s.construction.current_day()," new_recipes=10 loss=",loss," stock=",s.production.inventory_snapshot())
	guide.queue_free();peer.close_site_clearance();s.close_site_clearance();await process_frame;quit(1 if failures else 0)
