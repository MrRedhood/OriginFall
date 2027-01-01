extends "res://game/tests/verify_city_sewer_connected_session.gd"
## Real normal session and elapsed Industrial milestone, with explicitly labeled
## finite QA material/ration inputs and controlled site/weather. The inherited
## existing FixtureSession only permits such external receipt provenance;
## all chronology, research, stage, lot and save checks remain authoritative.
const Reserve=preload("res://game/scripts/city_manual_reserve_depot.gd")
const Desk=preload("res://game/scripts/construction_panel.gd")
const Geo=preload("res://game/scripts/physical_screen_geometry.gd")
func run()->void:
	root.size=Vector2i(640,320)
	for i in 6:await process_frame
	w=WaterAccessWorld.new();s=FixtureSession.new();e=Ecology.new()
	if not need(w.configure_virtual(20261231) and s.configure(w) and e.initialize(w,Plants.new(w.world_seed)) and s.ensure_gathering(e),"Actual normal V2 owners and deterministic QA terrain"):quit(1);return
	s.construction.require_site_clearance(_clear)
	var camp:Array=w.from_global_meters(750000,750000)
	if not need(s.found_camp(camp[0],camp[1]) and seed_bill("BLD-000001",24,"reserve-homes") and s.production.credit_external("hazelnut",30000,"fixture:reserve:food") and s.production.credit_external("spring_water",30000,"fixture:reserve:water"),"Finite labeled QA inputs; actual original founders"):quit(1);return
	var homes:Array=[]
	for i in 24:
		var id:=request("BLD-000001",750030+(i%8)*9,750030+floori(float(i)/8.)*9)
		if not need(not id.is_empty(),"Actual paid shelter "+str(i)):quit(1);return
		homes.append(id)
	if not need(step_with_ecology(20) and s.current_era()=="Bronze Age" and homes.all(func(id):return paid(id)),"Actual 24 completed shelters and calendar milestone"):quit(1);return
	if not need(s.research.restore({"schema":1,"earned":300,"spent":0,"last_day":day,"purchased":{},"legacy":[]},day,s.camp.rank,s.research.starter),"Explicit inherited QA point acceleration only"):quit(1);return
	check(not buy_gate(Reserve.GATE),"Before Industrial, correct family cannot unlock")
	if not need(step_with_ecology(180) and s.current_era()=="Industrial" and s.living_population()>0,"Actual 180 elapsed days, 24 structures and surviving settlement"):quit(1);return
	var point:Array=w.from_global_meters(750150,750090)
	var raw:={"api":1,"action":"place","definition_id":Reserve.ID,"lat":point[0],"lon":point[1],"accept_conditional":true,"techs":["research."+Reserve.GATE],"era":"Industrial"}
	var pre:=checkpoint()
	check(not s.command(raw,day).ok and checkpoint()==pre,"Client-supplied research cannot bypass real family")
	if not need(buy_gate(Reserve.GATE) and seed_bill(Reserve.ID,1,"reserve-shell"),"Actual ordered paid Industrial research and finite explicit existing material stock fixture"):quit(1);return
	var id:=request(Reserve.ID,750150,750090,8)
	if not need(not id.is_empty() and step_with_ecology(192) and s.construction.is_operational(id) and paid(id),"Actual named 167-hour paid Industrial reserve facility"):quit(1);return
	var site:Dictionary=s.construction.get_instance(id)
	check(not s.construction.definition(Reserve.ID).has_foundation and s.construction.definition(Reserve.ID).era=="Industrial","Grounded original uses no subterranean foundation and exact Industrial gate")
	check(site.created_day==180 and "research."+Reserve.GATE in site.accepted_techs,"Exact accepted gate and earliest historical day retained")
	check(s.production.credit_external("rainwater",50,"fixture:reserve:raw-rainwater") and s.production.credit_external("wheat_flour",1,"fixture:reserve:flour"),"Explicit finite test raw water and unrelated stock")
	var before_deposit:int=s.production.available("rainwater")
	var view:Dictionary=s.construction.local_cache_view(id,site.lat,site.lon,day)
	check(view.ready and view.capacity==250 and view.lot_limit==25 and view.choices.any(func(r):return r.id=="rainwater") and not view.choices.any(func(r):return r.id=="wheat_flour"),"Complete exact manual provisions custody")
	var panel:=Desk.new();root.add_child(panel);panel.position=Vector2.ZERO;panel.size=root.get_visible_rect().size
	var results:Array[Dictionary]=[]
	var dispatch:=func(action:Dictionary):
		var response:Dictionary=s.command_local_cache(action,site.lat,site.lon,day)
		results.append(response);return response
	if not need(panel.bind(s.construction,s.production,func():return s.context(site.lat,site.lon),dispatch),"Actual project panel and session command binding"):quit(1);return
	panel._switch_tab(1);panel.show()
	var scale:=Geo.screen_from_local(panel).y.length()
	panel.set_mobile_touch_style(ceilf(48.0/scale),roundi(14.0/scale))
	if not need(panel.select_building_instance(id) and panel._basket_panel.visible and not panel._haul_button.visible,"Actual mobile manual storage control; no false haul access"):quit(1);return
	var basket=panel._basket_panel
	var selected:=-1
	for i in basket.stock_picker.item_count:
		if basket.stock_picker.get_item_metadata(i)=="rainwater":selected=i
	if not need(selected>=0,"Actual water option"):quit(1);return
	basket.stock_picker.select(selected);basket.stock_picker.item_selected.emit(selected);basket.amount.value=25
	for i in 6:await process_frame
	panel._tab_scroll.ensure_control_visible(basket.deposit)
	for i in 6:await process_frame
	var bounds:=Rect2(Geo.point(basket.deposit,Vector2.ZERO),Geo.point(basket.deposit,basket.deposit.size)-Geo.point(basket.deposit,Vector2.ZERO))
	check(bounds.size.y>=47.5 and Rect2(Vector2.ZERO,Vector2(root.size)).grow(1).encloses(bounds),"Physical 640×320 reachable 48px storage action")
	var tap:=bounds.get_center()
	for down in [true,false]:
		var event:=InputEventMouseButton.new();event.button_index=MOUSE_BUTTON_LEFT;event.pressed=down;event.position=tap;event.global_position=tap
		root.push_input(event,false);await process_frame
	for i in 6:await process_frame
	var lot:Dictionary=results[0] if results.size()==1 else {}
	check(results.size()==1 and lot.get("ok",false),"Physical deposit dispatches exactly one actual session command")
	if not need(lot.get("ok",false) and s.production.available("rainwater")==before_deposit-25 and s.construction.local_cache_view(id,site.lat,site.lon,day).used==25,"Actual single ledger whole-lot deposit"):quit(1);return
	var saved:=checkpoint();var restored:Dictionary=s.load_snapshot(saved)
	if not need(not restored.is_empty(),"Full cross-owner replay with existing test-only material receipt provenance"):quit(1);return
	e=restored.ecology
	if not need(checkpoint()==saved,"Exact complete normalized paid reserve/citizen/research/stock snapshot"):quit(1);return
	var bad:=saved.duplicate(true)
	for row in bad.construction.buildings:
		if row.id==id:row.accepted_techs.erase("research."+Reserve.GATE)
	check(s.load_snapshot(bad).is_empty() and checkpoint()==saved,"Missing accepted exact research token rejects entire save atomically")
	bad=saved.duplicate(true);bad.research.purchased[Reserve.GATE]=181
	check(s.load_snapshot(bad).is_empty() and checkpoint()==saved,"Postdated research rejects entire save atomically")
	var prior:Dictionary=s.definitions.duplicate(true)
	var compact_tier:bool=ProjectSettings.get_setting("application/config/v1_content_tier","legacy")=="v1"
	var prefix:=2364 if compact_tier else 2366
	check(prior.records[prefix].id==Reserve.ID and prefix in prior.compatible_prefix_counts,"Exact append-only reserve predecessor")
	prior.records.resize(prefix);prior.compatible_prefix_counts=prior.compatible_prefix_counts.filter(func(n):return int(n)<prefix)
	bad=saved.duplicate(true);bad.construction.catalog_fingerprint=JSON.stringify(prior).sha256_text()
	check(s.load_snapshot(bad).is_empty() and checkpoint()==saved,"Old exact prefix cannot contain new alias")
	if compact_tier:
		# Actual paid V1 reserve owner with held stock migrates to a real
		# developer reader through the exact reconstructed alternate.
		ProjectSettings.set_setting("application/config/v1_content_tier","legacy")
		var dev:=FixtureSession.new()
		if not need(dev.configure(w) and dev.ensure_gathering(e),"Actual developer reader for paid compact reserve"):quit(1);return
		var old_owner=s;var old_e=e;var migrated:Dictionary=dev.load_snapshot(saved)
		if not need(not migrated.is_empty(),"Actual current V1 paid reserve with held lot restores in developer"):quit(1);return
		s=dev;e=migrated.ecology
		var current:=checkpoint();current.construction.catalog_fingerprint=saved.construction.catalog_fingerprint
		check(current==saved and s.construction.local_cache_view(id,site.lat,site.lon,day).used==25,"Exact paid held-lot/worker/research state after cross-tier migration")
		var admitted:Dictionary=s.construction._predecessor_definition_ids(saved.construction.catalog_fingerprint)
		check(admitted.size()==2368 and admitted.has("BLD-920002") and admitted.has("BLD-920003") and admitted.has(Reserve.ID) and not admitted.has("BLD-930005") and not admitted.has("BLD-930009"),"Exact compact alternate authorizes only its own historical IDs")
		var forged:=saved.duplicate(true)
		for row in forged.construction.buildings:
			if row.id==id:row.definition_id="BLD-930005"
		check(s.load_snapshot(forged).is_empty(),"Developer-only definition cannot borrow exact compact fingerprint")
		s=old_owner;e=old_e;dev.close_site_clearance()
		ProjectSettings.set_setting("application/config/v1_content_tier","v1")
	var r:Dictionary=s.command_local_cache({"api":1,"action":"cache_retrieve","instance_id":id,"lot_id":lot.receipt},site.lat,site.lon,day)
	check(r.ok and s.production.available("rainwater")==before_deposit and not s.command_local_cache({"api":1,"action":"cache_retrieve","instance_id":id,"lot_id":lot.receipt},site.lat,site.lon,day).ok,"Exact returned stock after save, no duplicates")
	print("MANUAL_RESERVE_DEPOT_SESSION_QA checks=",checks," failures=",failures," day=",day," residents=",s.living_population()," hash=",JSON.stringify(saved,"",true,true).sha256_text())
	panel.queue_free();s.close_site_clearance();await process_frame;quit(int(failures>0))
