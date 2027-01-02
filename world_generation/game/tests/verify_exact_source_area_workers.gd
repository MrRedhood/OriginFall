extends SceneTree
const World=preload("res://game/scripts/virtual_world.gd")
const Loose=preload("res://game/scripts/loose_sources.gd")
const Seep=preload("res://game/scripts/spring_seep_stock.gd")
const Salt=preload("res://game/scripts/halite_coast_stock.gd")
const Session=preload("res://game/scripts/independent_session.gd")
const Camp=preload("res://game/scripts/settler_camp.gd")
const Ecology=preload("res://game/scripts/animal_ecology.gd")
const Plants=preload("res://plant_ecology.gd")
const Regions=preload("res://game/scripts/virtual_region_state.gd")
const Coordinates=preload("res://game/scripts/virtual_world_coordinates.gd")
const Binding=preload("res://game/scripts/gather_binding_catalog.gd")
const Geometry=preload("res://game/scripts/physical_screen_geometry.gd")
const CultivationUI=preload("res://game/scripts/cultivation_panel.gd")
var checks:=0
var failures:=0

func ck(ok:bool,label:String)->bool:
	checks+=1
	if not ok:failures+=1;printerr("FAIL: ",label)
	return ok
func _initialize()->void:call_deferred("run")

func frames()->void:
	for i in 6:await process_frame
func tap_control(control:Control)->void:
	var at:=Geometry.point(control,control.size*.5)
	for down in [true,false]:
		if root.size.x<=640:
			var touch:=InputEventScreenTouch.new();touch.index=0;touch.pressed=down;touch.position=at
			root.push_input(touch,false)
		else:
			var mouse:=InputEventMouseButton.new();mouse.button_index=MOUSE_BUTTON_LEFT;mouse.pressed=down;mouse.position=at;mouse.global_position=at
			root.push_input(mouse,false)
		await process_frame
	await frames()

func _advance(e,s,day:int)->bool:
	var guard:=0
	while int(e.tick)/Ecology.DAY_TICKS<day and guard<10000:e.advance_days(day,64);guard+=1
	guard=0
	while not s.synchronized(day) and guard<10000:
		var r:Dictionary=s.advance(day,64)
		if not r.ok:printerr("Day advance: ",r);return false
		guard+=1
	return s.synchronized(day)

func _camp_near(w,site:Dictionary)->Array:
	for distance in [48.0,64.0,80.0,96.0,128.0]:
		for i in 16:
			var angle:=float(i)*TAU/16.0
			var p:Array=w.geodesic(site.lat,site.lon,distance*cos(angle),distance*sin(angle))
			if not Camp.site(w,p[0],p[1]).is_empty():continue
			var day_one:=Seep.route_accessible(w,p[0],p[1],site,1) if Seep.is_spring(site) else Salt.route_accessible(w,p[0],p[1],site,1)
			var day_two:=Seep.route_accessible(w,p[0],p[1],site,2) if Seep.is_spring(site) else Salt.route_accessible(w,p[0],p[1],site,2)
			if day_one and day_two:return p
	return []

func _checkpoint(w,s,e)->Dictionary:
	var data:Dictionary=s.snapshot(e);var point:Array=s.camp.point;var m:Array=w.global_meters(point[0],point[1]);var region:=Coordinates.region(m[0],m[1])
	var ledger:=Regions.new();ledger.configure(w.world_seed);ledger.register_region(region,s.survival.living_count());ledger.claim_active(region);ledger.advance_to(s.construction.current_day())
	data.view={"lat":point[0],"lon":point[1],"zoom":100,"render_window_km":12,"virtual_position":Coordinates.from_meters(m[0],m[1],w.side_length_m),"virtual_region_state":ledger.snapshot()}
	return data

func _test_real_source(resource:String,source_row:int,source_col:int)->void:
	var w:=World.new()
	if not ck(w.configure_virtual(20261230,1500000,7,Binding.LATEST_REVISION),"Actual current V2 world"):return
	# Immutable actual geography observed in the independent terrain probe
	# tests, not a manually supplied resource/source definition.
	var site:=Loose.geographic_source(w,source_row,source_col)
	if not ck(site.get("resource_id")==resource and (Seep.is_spring(site) or Salt.is_crust(site)),"Exact existing seeded source "+resource):return
	var camp:=_camp_near(w,site)
	if not ck(not camp.is_empty(),"Actual reachable dry camp near "+resource):return
	var e:=Ecology.new();var s:=Session.new()
	if not ck(s.configure(w) and e.initialize(w,Plants.new(w.world_seed)) and s.ensure_gathering(e) and s.synchronized(0),"Actual world/citizen owners"):return
	s.set_site_async_generation(false)
	if not ck(s.found_camp(camp[0],camp[1]) and s.survival.living_count()==30,"Actual thirty named founders"):return
	var meters:Array=w.global_meters(site.lat,site.lon)
	var cx:=floori(float(meters[0])/32.0);var cz:=floori(float(meters[1])/32.0)
	var center:Array=w.from_global_meters(cx*32+16,cz*32+16)
	ck(s.loose.exact_area_source(resource,center[0],center[1])==site,"Selected planar cell resolves exact existing loose owner without alias")
	if resource=="halite":ck(w.sample(center[0],center[1],181).water=="ocean" and w.sample(site.lat,site.lon,181).water=="none","Actual coastal cell center submerged but exact sampled source dry")
	var remote:Array=w.geodesic(camp[0],camp[1],500,0)
	ck(not s.queue_area(resource,remote[0],remote[1],1,1,0).ok,"No far-camera instant collection")
	var panel:=CultivationUI.new();root.add_child(panel)
	var calls:Array=[]
	panel.area_control=func(action:String,task:String):
		calls.append([action,task])
		return s.queue_area(task,center[0],center[1],1,1,0) if action=="send" else {"ok":true,"reason":"Choose the exact test terrain cell"}
	panel.bind(func():return s.cultivation_view(camp[0],camp[1],0),func(_cmd):return {})
	panel.size=Vector2(320,root.size.y)
	panel.show();await frames()
	# The old fixture's magic item count 25 predates the ten V3 rock
	# choices. Assert exact menu/action alignment and both real named
	# choices on the displayed V2 panel, not the historical roster length.
	var spring:int=CultivationUI.AREA_ACTIONS.find("spring_water")
	var salt:int=CultivationUI.AREA_ACTIONS.find("halite")
	ck(panel.area_box.is_visible_in_tree() and panel.area_task.is_visible_in_tree() and not panel.area_task.disabled and panel.area_task.item_count==CultivationUI.AREA_ACTIONS.size() and spring>=0 and salt>=0 and panel.area_task.get_item_text(spring)=="Collect spring water" and panel.area_task.get_item_text(salt)=="Collect salt crust" and not panel.area_task.is_item_disabled(spring) and not panel.area_task.is_item_disabled(salt),"Real cultivation UI offers both exact named source jobs")
	var native:int=0
	for rock in CultivationUI.NativeRock.RESOURCES:
		var index:int=CultivationUI.AREA_ACTIONS.find(rock)
		if index>=0 and panel.area_task.get_item_text(index)=="Collect "+str(rock).replace("_"," ") and panel.area_task.is_item_disabled(index):native+=1
	ck(native==CultivationUI.NativeRock.RESOURCES.size(),"Newer-world-only rock jobs are still correctly disabled on historical V2 map")
	panel.area_task.select(CultivationUI.AREA_ACTIONS.find(resource))
	var scroll:=panel.get_child(0) as ScrollContainer
	scroll.ensure_control_visible(panel.area_pick);await frames()
	await tap_control(panel.area_pick)
	ck(panel.area_pick.button_pressed and calls==[["choose",""]],"Actual physical map-selection control opens one terrain area order")
	# The selected cell is supplied by the same area-selection interface
	# used after live terrain hit testing; no stock is granted by preview.
	panel.area_selection(1,1)
	scroll.ensure_control_visible(panel.area_send);await frames()
	await tap_control(panel.area_send)
	ck(calls==[["choose",""],["send",resource]] and s.pending_area_count()==1 and s.area_order.task==resource and s.production.available(resource)==0 and s.loose.receipts.is_empty(),"Actual UI queues one source task, grants no stock")
	panel.queue_free();await frames()
	var queued:=_checkpoint(w,s,e)
	var workers:Array=s._idle_searchers(1,[])
	s._area_shift(1,workers,workers.duplicate())
	ck(s.pending_area_count()==1 and s.loose.receipts.is_empty(),"No available named worker, no work or stock")
	if not workers.is_empty():
		var before:Dictionary=s.production.snapshot()
		s._area_shift(1,[workers[0]],workers.slice(1))
		ck(s.pending_area_count()==1 and s.loose.receipts.is_empty() and s.production.snapshot()==before,"Premature private scheduler call cannot credit today's source for tomorrow's worker")
		var premature:Dictionary=s.loose.gather({"api":1,"action":"gather_loose","request_id":"manual:1","source_id":site.id,"quantity":1,"worker_id":workers[0]},camp[0],camp[1],"Stone Age",true,true)
		ck(not premature.ok and s.loose.receipts.is_empty() and s.production.snapshot()==before,"Founding-day private named collection rejected without stock or worker mutation")
	var forged:=queued.duplicate(true);forged.area_order.x+=20
	ck(s.load_snapshot(forged).is_empty(),"Reject far forged pending area during save restore")
	var restored:=s.load_snapshot(JSON.parse_string(JSON.stringify(queued,"",true,true)))
	if not ck(not restored.is_empty() and s.pending_area_count()==1,"Actual pending local order save/load"):return
	e=restored.ecology
	if not ck(_advance(e,s,1),"Real completed named workday"):return
	var first:=_checkpoint(w,s,e)
	var proof:Dictionary=first.get("area_shift",{})
	if not ck(proof.get("workers",[]).size()==1 and int(proof.get("day",-1))==1 and int(proof.get("first_receipt",0))==1 and int(proof.get("last_receipt",0))==1 and s.pending_area_count()==0,"One actual allocated worker and one exact receipt"):return
	var receipt:Dictionary=first.loose.receipts.get("manual:1",{})
	var id:String=proof.workers[0]
	var units:=6 if resource=="spring_water" else 3
	ck(receipt.get("resource_id")==resource and receipt.get("source_id")==site.id and receipt.get("worker_id")==id and int(receipt.get("units",0))==units and first.production.external.get(receipt.get("receipt_id",""),{}).get("quantity")==units,"Exact worker-bound receipt and canonical stock credit")
	ck(s.survival.states.has(id) and s.survival.families.adult(id,1) and not s.careers.view().actual_shifts.has(id),"Actual living adult, no overlapping career shift")
	ck(s.search_walks.get(id,{}).get("point")==[site.lat,site.lon] and s.search_walks[id].task==resource,"Citizen visualization follows actual source coordinates")
	ck(int(s.loose.sites[site.id].remaining)==int(site.capacity)-units and s.production.audit().valid and s.production.available("oak_branch")==Camp.SUPPLIES.oak_branch and s.production.available("cobble")==0,"Finite source debit and no incidental wood/stone stock")
	forged=first.duplicate(true);forged.erase("area_shift")
	ck(s.load_snapshot(forged).is_empty(),"Cannot erase named shift proof while keeping exact credit")
	forged=first.duplicate(true);forged.loose.receipts["manual:1"].worker_id="forged-worker"
	ck(s.load_snapshot(forged).is_empty(),"Nonexistent worker receipt rejected")
	forged=first.duplicate(true);forged.area_shift.workers[0]="forged-worker"
	ck(s.load_snapshot(forged).is_empty(),"Nonexistent shift worker rejected")
	restored=s.load_snapshot(JSON.parse_string(JSON.stringify(first,"",true,true)))
	if not ck(not restored.is_empty() and s.loose.sites[site.id].remaining==int(site.capacity)-units,"Actual named receipt and finite source restore"):return
	e=restored.ecology
	var duplicate:Dictionary=s.loose.gather({"api":1,"action":"gather_loose","request_id":"manual:2","source_id":site.id,"quantity":1,"worker_id":id},camp[0],camp[1],"Stone Age",true,true)
	ck(not duplicate.ok and s.loose.receipts.size()==1,"Same-worker day cap survives reload")
	# The legacy manual Nearby interaction and the named work order draw
	# from one pool. A spent salt daily cap cannot be bypassed manually.
	if resource=="halite":
		ck(not s.gather_loose(site.id,camp[0],camp[1],1).ok,"Manual collection shares named daily cap")
	else:
		var q:Dictionary=s.loose.quote(site.id,camp[0],camp[1],"Stone Age",true)
		ck(q.ready and q.available==int(site.capacity)-units,"Manual quote sees same remaining spring pool")
	ck(s.queue_area(resource,center[0],center[1],1,1,1).ok,"Queue new real local shift next day")
	if not ck(_advance(e,s,2),"Actual next-day source work"):return
	var second:=_checkpoint(w,s,e)
	var second_receipt:Dictionary=second.loose.receipts.get("manual:2",{})
	ck(second_receipt.get("resource_id")==resource and int(second_receipt.get("day",-1))==2 and int(second_receipt.get("units",0))==units and second.get("area_shift",{}).get("workers",[])==[second_receipt.get("worker_id")],"Another bounded real named shift")
	var expected_regen:=2 if resource=="spring_water" else 0
	ck(int(s.loose.sites[site.id].remaining)==int(site.capacity)+expected_regen-2*units and int(s.loose.sites[site.id].regenerated)==expected_regen and s.production.audit().valid,"Two-day finite source/storage accounting")
	restored=s.load_snapshot(JSON.parse_string(JSON.stringify(second,"",true,true)))
	ck(not restored.is_empty() and s.loose.receipts.size()==2,"Both actual historical named source receipts survive")
	if not restored.is_empty():
		e=restored.ecology
		# A search of a dry local cell with no exact seeded source is a
		# legitimate unsuccessful worker visit, never a generic stock grant.
		var empty:Array=[]
		for dz in range(-2,3):
			for dx in range(-2,3):
				var candidate:Array=w.from_global_meters((cx+dx)*32+16,(cz+dz)*32+16)
				if not w.valid_location(candidate[0],candidate[1]) or not s._exact_source_walk_ok(resource,candidate,3) or not s.loose.exact_area_source(resource,candidate[0],candidate[1]).is_empty():continue
				if s.queue_area(resource,candidate[0],candidate[1],1,1,2).ok:empty=candidate;break
			if not empty.is_empty():break
		ck(not empty.is_empty(),"Actual local dry source-free search cell")
		if not empty.is_empty() and ck(_advance(e,s,3),"Actual empty search workday"):
			ck(s.pending_area_count()==0 and s.loose.receipts.size()==2 and s.area_report.contains("no stock found"),"Unsuccessful search yields nothing; no unrelated stock fabricated")
	print("EXACT_SOURCE_WORKER_DETAILS resource=",resource," worker=",id," collected=",2*units," regenerated=",expected_regen," tier=",ProjectSettings.get_setting("application/config/v1_content_tier","legacy"))
	s.close_site_clearance()

func run()->void:
	root.size=Vector2i(640,320) if ProjectSettings.get_setting("application/config/v1_content_tier","legacy")=="v1" else Vector2i(1280,720)
	await _test_real_source("spring_water",43806182,87563906)
	await _test_real_source("halite",43785556,87574333)
	print("EXACT_SOURCE_AREA_QA checks=",checks," failures=",failures," tier=",ProjectSettings.get_setting("application/config/v1_content_tier","legacy"))
	quit(1 if failures else 0)
