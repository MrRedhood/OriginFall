extends "res://game/tests/verify_city_sewer_connected_session.gd"
## Real elapsed Industrial settlement and exact existing raw-water owner.
## Controlled weather and explicit non-water fixture inputs only; raw water
## itself comes solely from the actual paid rainwater catchment.
const Segmented=preload("res://game/scripts/city_segmented_raw_tank.gd")
const Desk=preload("res://game/scripts/construction_panel.gd")
const Geo=preload("res://game/scripts/physical_screen_geometry.gd")
# Original published 14a66c24 developer catalog immediately before
# BLD-930009 was appended; later aliases must not redefine this predecessor.
const PREDECESSOR_COUNT:=2368
const PREDECESSOR_SHA:="f5409a6129b862bd2cdc56564772b73799ce9593f76213ae647e4c93ea640e0a"
func run()->void:
	root.size=Vector2i(640,320)
	for i in 6:await process_frame
	w=WaterAccessWorld.new();s=FixtureSession.new();e=Ecology.new()
	if not need(w.configure_virtual(20261231) and s.configure(w) and e.initialize(w,Plants.new(w.world_seed)) and s.ensure_gathering(e),"Actual normal V2 owners and deterministic rain fixture"):quit(1);return
	s.construction.require_site_clearance(_clear)
	var camp:Array=w.from_global_meters(750000,750000)
	if not need(s.found_camp(camp[0],camp[1]) and seed_bill("BLD-000001",24,"segmented-homes") and s.production.credit_external("hazelnut",30000,"fixture:segmented:food") and s.production.credit_external("spring_water",30000,"fixture:segmented:water"),"Explicit finite material/ration stock; actual original founders"):quit(1);return
	var homes:Array=[]
	for i in 24:
		var id:=request("BLD-000001",750030+(i%8)*9,750030+floori(float(i)/8.)*9)
		if not need(not id.is_empty(),"Actual paid shelter "+str(i)):quit(1);return
		homes.append(id)
	if not need(step_with_ecology(20) and s.current_era()=="Bronze Age" and homes.all(func(id):return paid(id)),"Actual 24 paid completed shelters and elapsed Bronze milestone"):quit(1);return
	if not need(s.research.restore({"schema":1,"earned":300,"spent":0,"last_day":day,"purchased":{},"legacy":[]},day,s.camp.rank,s.research.starter),"Explicit existing QA point acceleration only"):quit(1);return
	check(not buy_gate(Segmented.GATE),"Before Industrial, actual family cannot unlock")
	if not need(step_with_ecology(180) and s.current_era()=="Industrial" and s.living_population()>0,"Actual 180 elapsed days, populated Industrial settlement"):quit(1);return
	var pos:Array=w.from_global_meters(750150,750090)
	var raw:={"api":1,"action":"place","definition_id":Segmented.ID,"lat":pos[0],"lon":pos[1],"accept_conditional":true,"techs":["research."+Segmented.GATE],"era":"Industrial"}
	var pre:=checkpoint()
	check(not s.command(raw,day).ok and checkpoint()==pre,"Client-supplied research cannot bypass actual family")
	if not need(buy_gate(Segmented.GATE) and seed_bill(Segmented.ID,1,"segmented-shell") and seed_bill(Water.BASIN_TYPE,1,"segmented-basin"),"Actual ordered Industrial Water research and finite named material bills"):quit(1);return
	var basin:=request(Water.BASIN_TYPE,750110,750090,4)
	var id:=request(Segmented.ID,750150,750090,8)
	if not need(not basin.is_empty() and not id.is_empty() and step_with_ecology(192) and s.construction.is_operational(id) and s.construction.is_operational(basin) and paid(id) and paid(basin),"Actual elapsed named 60-hour receiver and paid catchment"):quit(1);return
	var site:Dictionary=s.construction.get_instance(id)
	check(site.created_day==180 and site.tiles.width==3 and site.tiles.depth==3 and "research."+Segmented.GATE in site.accepted_techs,"Actual 3×3 paid site and accepted exact gate")
	if not need(int(s.water_service.basins[basin].remaining)>=10 and s.raw_tanks.view(id).stored==0,"Actual captured rainfall, new receiver begins empty"):quit(1);return
	var before:int=s.production.available("rainwater")
	var panel:=Desk.new();root.add_child(panel);panel.position=Vector2.ZERO;panel.size=root.get_visible_rect().size
	var results:Array[Dictionary]=[]
	var dispatch:=func(action:Dictionary):
		var response:Dictionary=s.command_raw_water_tank(action,site.lat,site.lon,day)
		results.append(response);return response
	if not need(panel.bind(s.construction,s.production,func():return s.context(site.lat,site.lon),dispatch),"Actual project panel and raw tank session callback"):quit(1);return
	panel._switch_tab(1);panel.show()
	var scale:=Geo.screen_from_local(panel).y.length()
	panel.set_mobile_touch_style(ceilf(48.0/scale),roundi(14.0/scale))
	if not need(panel.select_building_instance(id) and panel._raw_water_panel.visible and not panel._raw_water_panel.transfer_button.disabled,"Actual compact finite raw-water control"):quit(1);return
	var water_panel=panel._raw_water_panel
	check(str(water_panel.source_picker.get_selected_metadata())==basin and water_panel.explanation.text.contains("Raw rainwater only"),"Real source selector and raw-only wording")
	water_panel.amount.value=10
	for i in 6:await process_frame
	panel._tab_scroll.ensure_control_visible(water_panel.transfer_button)
	for i in 6:await process_frame
	var bounds:=Rect2(Geo.point(water_panel.transfer_button,Vector2.ZERO),Geo.point(water_panel.transfer_button,water_panel.transfer_button.size)-Geo.point(water_panel.transfer_button,Vector2.ZERO))
	check(bounds.size.y>=47.5 and Rect2(Vector2.ZERO,Vector2(root.size)).grow(1).encloses(bounds),"Physical 640×320 reachable 48px raw transfer")
	var tap:=bounds.get_center()
	for down in [true,false]:
		var event:=InputEventMouseButton.new();event.button_index=MOUSE_BUTTON_LEFT;event.pressed=down;event.position=tap;event.global_position=tap
		root.push_input(event,false);await process_frame
	for i in 6:await process_frame
	var lot:Dictionary=results[0] if results.size()==1 else {}
	if not need(results.size()==1 and lot.get("ok",false) and s.raw_tanks.view(id).in_transit==10 and s.production.available("rainwater")==before,"Physical click dispatches one actual held rainfall transfer"):quit(1);return
	if not need(step_with_ecology(193) and s.raw_tanks.view(id).stored==10,"Actual next-day finite delivery"):quit(1);return
	panel.queue_free();await process_frame
	var saved:=checkpoint();var restored:Dictionary=s.load_snapshot(saved)
	if not need(not restored.is_empty(),"Full cross-owner restore, existing test-only material receipt fixture; actual raw water provenance"):quit(1);return
	e=restored.ecology
	if not need(checkpoint()==saved,"Exact normalized paid receiver/citizen/research/basin/held-water state"):quit(1);return
	var bad:=saved.duplicate(true)
	for row in bad.construction.buildings:
		if row.id==id:row.accepted_techs.erase("research."+Segmented.GATE)
	check(s.load_snapshot(bad).is_empty() and checkpoint()==saved,"Missing accepted exact research token rejects full save atomically")
	bad=saved.duplicate(true);bad.research.purchased[Segmented.GATE]=181
	check(s.load_snapshot(bad).is_empty() and checkpoint()==saved,"Postdated exact family rejects full save atomically")
	var prior:Dictionary=s.definitions.duplicate(true)
	check(prior.records.size()>PREDECESSOR_COUNT and prior.records[PREDECESSOR_COUNT].id==Segmented.ID and prior.records[PREDECESSOR_COUNT-1].id=="BLD-930008" and PREDECESSOR_COUNT in prior.compatible_prefix_counts,"Exact append-only receiver chronology")
	prior.records.resize(PREDECESSOR_COUNT)
	prior.compatible_prefix_counts=prior.compatible_prefix_counts.filter(func(n):return int(n)<PREDECESSOR_COUNT)
	var prior_sha:=JSON.stringify(prior).sha256_text()
	var included:Dictionary=s.construction._predecessor_definition_ids(PREDECESSOR_SHA)
	check(prior_sha==PREDECESSOR_SHA and included.size()==PREDECESSOR_COUNT and prior.records.all(func(row):return included.has(str(row.id))) and not included.has(Segmented.ID),"Exact historical receiver predecessor fingerprint and admitted identities")
	bad=saved.duplicate(true);bad.construction.catalog_fingerprint=PREDECESSOR_SHA
	check(s.load_snapshot(bad).is_empty() and checkpoint()==saved,"Old exact developer prefix cannot contain new alias")
	var prior_water:int=s.production.available("rainwater")
	var r:Dictionary=s.command_raw_water_tank({"api":1,"action":"raw_tank_withdraw","transfer_id":lot.id,"destination":id},site.lat,site.lon,day)
	check(r.ok and s.production.available("rainwater")==prior_water+10 and not s.command_raw_water_tank({"api":1,"action":"raw_tank_withdraw","transfer_id":lot.id,"destination":id},site.lat,site.lon,day).ok and s.production.available("potable_water")==0 and s.production.audit().valid,"Exact raw withdrawal once, stock conservation, no potable grant")
	print("SEGMENTED_RAW_RECEIVER_SESSION_QA checks=",checks," failures=",failures," day=",day," residents=",s.living_population()," hash=",JSON.stringify(saved,"",true,true).sha256_text())
	s.close_site_clearance();quit(int(failures>0))
