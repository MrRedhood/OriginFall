extends "res://game/tests/verify_commissioned_wrought_iron.gd"
## Actual paid original board, finite source acquisition, genuine job and
## cargo owners, local interactive read and unchanged simulation snapshots.
const Notice=preload("res://game/scripts/city_public_notice_board.gd")
const Journal=preload("res://game/scripts/settlement_event_journal.gd")
const HaulAssets=preload("res://game/scripts/city_haul_catalog.gd")
const NoticePanel=preload("res://game/scripts/construction_panel.gd")

func gather_cargo_materials(w,s,e)->bool:
	var phase:=float(posmod(w.world_seed,1000003))*TAU/1000003.0
	var v=w.render_snapshot();var seen:Dictionary={}
	var need:={"oak_branch":210,"willow_twig":48,"common_reed_fiber":64}
	for z in range(800000,1400000,5000):
		for i in 5:
			var bank:float=(i+.5)*float(w.side_length_m)/5+sin(z*.000047+phase+i)*14500.0+sin(z*.00011+phase*.7+i*2.0)*2500.0
			var dry:Array=w.from_global_meters(bank+100,z);v.set_anchor(dry[0],dry[1])
			for x in range(-1,2):
				for zz in range(-1,2):
					for item in v.natural_instances(Vector2i(x,zz),180):
						if seen.has(item.id):continue
						seen[item.id]=true
						var resource:String={"PLT-000026":"oak_branch","PLT-000055":"willow_twig","PLT-000171":"common_reed_fiber"}.get(item.asset,"")
						if not need.has(resource) or s.production.available(resource)>=need[resource]:continue
						var r:Dictionary=s.gather_selected_loose(e,item,resource,item.lat,item.lon)
						if r.ok:ck(str(r.resource_id)==resource,"Actual finite carrier/source material "+resource)
			if need.keys().all(func(k):return s.production.available(k)>=int(need[k])):return true
	return false

func board_geometry()->bool:
	var path:="res://game/building_assets/"+Notice.PACK
	var bytes:=FileAccess.get_file_as_bytes(path)
	if not ck(bytes.size()==Notice.PACK_BYTES and FileAccess.get_sha256(path)==Notice.PACK_SHA256,"Exact original authorship GLB byte/hash"):return false
	var packed:PackedScene=load(path)
	if not ck(packed!=null,"Actual imported original board pack"):return false
	var model:=packed.instantiate()
	for role in Notice.TRIANGLES:
		var mesh:=model.find_child(Notice.ID+"_"+str(role),true,false) as MeshInstance3D
		if not ck(mesh!=null and mesh.mesh!=null and mesh.mesh.get_faces().size()/3==int(Notice.TRIANGLES[role]),"Actual exact original mesh "+str(role)):model.free();return false
		var a:=mesh.mesh.get_aabb()
		ck(absf(a.position.y)<.001 and absf(a.size.x-3.0)<.001 and absf(a.size.z-1.8)<.001 and a.size.y>2.5 and a.size.y<2.55,"Actual centered measured geometry is contained in the paid 10×8 reservation")
	model.free();return failures==0

func local_endpoint(w,s,origin:Dictionary,day:int)->Array:
	for radius in [60,80,100,120,140]:
		for i in 16:
			var angle:=float(i)*TAU/16.0;var p:Array=w.geodesic(origin.lat,origin.lon,radius*cos(angle),radius*sin(angle))
			var a:Dictionary=s.construction.assess(HaulAssets.TERMINAL,p[0],p[1],day,s.current_techs(),s.current_era())
			if a.ok and s.haul._dry_route(origin,{"lat":a.lat,"lon":a.lon},day):return [a.lat,a.lon]
	return []

func run()->void:
	var w:=W.new();var e:=E.new();var s:=Session.new()
	if not ck(w.configure_virtual(20261230,1500000,0,9) and e.initialize(w,Plants.new(w.world_seed),null,false) and s.configure(w) and s.ensure_gathering(e),"Actual normal V2 session"):quit(1);return
	s.set_site_async_generation(false)
	var d:Dictionary=s.construction.definition(Notice.ID);var fingerprint:String=s.construction.catalog_fingerprint()
	ck(Notice.matches(d) and s.research.gates.get(Notice.ID)==Notice.GATE and Playability.building(d,s.catalog,s.construction).effects==["civic_information"] and s.definitions.records.size()==(2364+2+int(preload("res://game/scripts/city_census_office.gd").enabled())+int(preload("res://game/scripts/city_grain_elevator.gd").enabled())+int(preload("res://game/scripts/city_manual_reserve_depot.gd").enabled())+int(preload("res://game/scripts/city_glass_workshop.gd").enabled())+int(preload("res://game/scripts/city_segmented_raw_tank.gd").enabled())+int(preload("res://game/scripts/city_seed_bank.gd").enabled())+int(preload("res://game/scripts/city_wood_tool_workshop.gd").enabled())+int(preload("res://game/scripts/city_wood_tub_workshop.gd").enabled())+int(preload("res://game/scripts/city_cobbler_workshop.gd").enabled())),"Exact old paid definition and research; no new plan, economy or material authority")
	if not board_geometry():quit(1);return
	var camp:=temperate_camp(w)
	if not ck(not camp.is_empty() and s.found_camp(camp[0],camp[1]) and gather_other_stock(w,s,e) and collect_sources(w,s) and gather_mineral(w,s,"cobble",[43811962,87578895],30) and gather_mineral(w,s,"river_pebble",[43804466,87596256],62) and gather_cargo_materials(w,s,e),"All finite actual opening/wilderness stock for board and local carrier"):quit(1);return
	var hearth:=paid_plan(w,s,"BLD-000031",camp,0,8)
	if not ck(not hearth.is_empty(),"Actual paid starter hearth"):quit(1);return
	var day:=0
	for at in range(1,25):
		day=at
		if not ck(day_to(e,s,day),"Elapsed actual settlement day"):quit(1);return
		if s.current_era()=="Neolithic" and s.construction.is_operational(hearth.id):break
	if not ck(s.current_era()=="Neolithic" and s.construction.is_operational(hearth.id) and s.research.restore({"schema":1,"earned":60,"spent":0,"last_day":day,"purchased":{},"legacy":[]},day,s.camp.rank,s.research.starter) and buy_family(s,Notice.ID,day) and buy_family(s,HaulAssets.TERMINAL,day),"Actual ordered research purchase; explicit QA accelerated historic earned balance only"):quit(1);return
	for i in 2:
		var job:Dictionary=s.command({"api":1,"action":"start_recipe","instance_id":hearth.id,"recipe_id":"reed_thatch_handbundle","workers":2},day)
		if not ck(job.ok,"Actual owned reeds to thatch"):quit(1);return
		day=completed_jobs(s,e,[job.job_id],day)
		if not ck(day>=0,"Actual named thatch labor"):quit(1);return
	var board:=paid_plan(w,s,Notice.ID,camp,day,8);var depot:=paid_plan(w,s,HaulAssets.LOADING,camp,day,8)
	if not ck(not board.is_empty() and not depot.is_empty(),"Original board and loading depot paid placements"):quit(1);return
	var terminal_point:=local_endpoint(w,s,depot,day)
	if not ck(not terminal_point.is_empty(),"Actual bounded dry local cargo corridor"):quit(1);return
	var terminal_place:Dictionary=s.command({"api":1,"action":"place","definition_id":HaulAssets.TERMINAL,"lat":terminal_point[0],"lon":terminal_point[1],"accept_conditional":true},day)
	if not ck(terminal_place.ok and s.command({"api":1,"action":"set_crew","instance_id":terminal_place.instance.id,"workers":8},day).ok,"Actual second paid depot and willing work request"):quit(1);return
	var terminal:Dictionary=terminal_place.instance;var journal:=Journal.new()
	journal.observe_calendar(day,s.survival.living_count(),"");journal.track_project(board.id,d.name)
	ck(not s.notice_board_view(board.id,board.lat,board.lon,day,journal).ok,"Incomplete board cannot provide service")
	for at in range(day+1,day+20):
		day=at
		if not ck(day_to(e,s,day),"Elapsed actual three-site labor"):quit(1);return
		journal.observe_calendar(day,s.survival.living_count(),"");journal.observe_projects(day,s.construction.settlement_needs_snapshot(),s.construction)
		if s.construction.is_operational(board.id) and s.construction.is_operational(depot.id) and s.construction.is_operational(terminal.id):break
	if not ck(s.construction.is_operational(board.id) and construction_bills(s,board) and s.construction.is_operational(depot.id) and s.construction.is_operational(terminal.id),"Actual original 78-hour board stages and both local cargo sites fully paid"):quit(1);return
	var early_view:Dictionary=s.notice_board_view(board.id,board.lat,board.lon,day,journal)
	ck(early_view.ok and early_view.local_cargo_count==0 and early_view.policy.currency=="Barter" and early_view.notices.any(func(n):return str(n.text).contains("Community public notice board completed")),"Actual completed board reads real history and no fictitious cargo or money")
	var r:Dictionary=s.command_haul({"api":1,"action":"haul_assemble","depot":depot.id,"type":HaulAssets.SLEDGE,"serial":1},depot.lat,depot.lon,day)
	if not ck(r.ok,"Actual paid carrier assembly"):quit(1);return
	for at in range(day+1,day+6):
		day=at
		if not ck(day_to(e,s,day),"Actual named carrier assembly day"):quit(1);return
		journal.observe_calendar(day,s.survival.living_count(),"")
		if s.haul.vehicles[r.vehicle.id].status=="ready":break
	if not ck(s.haul.vehicles[r.vehicle.id].status=="ready","Real ready human-powered carrier"):quit(1);return
	var cache:Dictionary=s.construction.local_cache_view(depot.id,depot.lat,depot.lon,day)
	var stored:Dictionary=s.command_local_cache({"api":1,"action":"cache_deposit","instance_id":depot.id,"resource_id":"oak_branch","units":10,"serial":cache.next_serial},depot.lat,depot.lon,day)
	if not ck(stored.ok,"Actual owned branches moved to local lot"):quit(1);return
	var cargo:Dictionary=s.command_haul({"api":1,"action":"haul_request","source":depot.id,"destination":terminal.id,"lot_id":stored.receipt,"vehicle_id":r.vehicle.id,"serial":1},depot.lat,depot.lon,day)
	if not ck(cargo.ok,"Actual local queued freight"):quit(1);return
	var home:=paid_plan(w,s,"BLD-000001",camp,day,4)
	if not ck(not home.is_empty(),"Actual additional building request"):quit(1);return
	var before:=checkpoint(w,s,e,camp);var jbefore:=journal.snapshot()
	var bulletin:Dictionary=s.notice_board_view(board.id,board.lat,board.lon,day,journal)
	if not ck(bulletin.ok and bulletin.local_cargo_count==1 and bulletin.local_cargo_units==10 and bulletin.cargo[0].source==depot.id and bulletin.cargo[0].destination==terminal.id and bulletin.cargo[0].status=="queued" and bulletin.openings[0].requested>=4 and bulletin.policy.tax_rate==0,"Actual queued cargo and actual workforce requests, not fake trade or vacancies"):quit(1);return
	ck(bulletin.notices.size()<=Notice.MAX_NOTICES and bulletin.cargo.size()<=Notice.MAX_CARGO,"Bounded civic read")
	var remote:Array=w.geodesic(board.lat,board.lon,240,0)
	ck(not s.notice_board_view(board.id,remote[0],remote[1],day,journal).ok and not s.notice_board_view(depot.id,depot.lat,depot.lon,day,journal).ok,"Remote and wrong facility denied")
	ck(not s.notice_board_view(board.id,board.lat,board.lon,day-1,journal).ok and not s.notice_board_view(board.id,board.lat,board.lon,day,Journal.new()).ok,"Stale simulation or history denied")
	s.set_site_read_guard(func():return false)
	ck(not s.notice_board_view(board.id,board.lat,board.lon,day,journal).ok,"Boundary guard respected")
	s.set_site_read_guard(Callable())
	var panel:=NoticePanel.new();root.add_child(panel)
	if not ck(panel.bind(s.construction,s.production,func():return s.context(board.lat,board.lon)),"Actual construction desk binding"):quit(1);return
	panel.bind_notice_board(func(id):return s.notice_board_view(id,board.lat,board.lon,day,journal))
	panel.show();panel._switch_tab(1)
	if not ck(panel.select_building_instance(board.id) and panel._notice_button.visible and not panel._notice_button.disabled and panel._notice_button.custom_minimum_size.y>=48,"Actual selected placed-board mobile button"):quit(1);return
	panel._notice_button.pressed.emit()
	ck(panel._notice_info.visible and panel._notice_info.text.contains("10 units") and panel._notice_info.text.contains("barter · no OriginCoin") and panel._notice_info.text.contains("Community public notice board completed"),"Actual public interaction paints real owner report")
	ck(panel.select_building_instance(depot.id) and not panel._notice_button.visible and not panel._notice_info.visible,"Other building cannot inherit board report")
	panel.queue_free();await process_frame
	ck(checkpoint(w,s,e,camp)==before and journal.snapshot()==jbefore and s.production.audit().valid and s.construction.catalog_fingerprint()==fingerprint,"Notice interaction changes no stock, work, money, journal, historical definition or save")
	var visual:=Source.new();ck(visual.configure(w,s.construction),"Actual read-only building render source")
	var presenter:=Presenter.new();root.add_child(presenter)
	if not ck(presenter.bind_source(visual),"Strict actual original notice-board renderer binding"):quit(1);return
	w.set_anchor(board.lat,board.lon)
	for lod in [[0.0,"R0"],[150.0,"R1"],[380.0,"R2"]]:
		var cam:Array=w.geodesic(board.lat,board.lon,float(lod[0]),0.0);var wanted:String=Notice.ID+"_"+str(lod[1]);var deadline:=Time.get_ticks_msec()+15000
		while Time.get_ticks_msec()<deadline:
			presenter.refresh(cam[0],cam[1],420)
			if presenter.view_snapshot().meshes.get(board.id,{}).get("mesh")==wanted:break
			await process_frame
		ck(presenter.view_snapshot().meshes.get(board.id,{}).get("mesh")==wanted,"Actual paid board authored render LOD "+wanted)
	presenter.queue_free();await process_frame
	var restored:=s.load_snapshot(before)
	if not ck(not restored.is_empty() and checkpoint(w,s,restored.ecology,camp)==before,"Exact current/historical paid-order save with no new owner state"):quit(1);return
	var h:=JSON.stringify(before,"",true,true).sha256_text()
	print("PUBLIC_NOTICE_BOARD_QA checks=",checks," failures=",failures," day=",day," local_cargo=",bulletin.local_cargo_units," actual_notice_count=",bulletin.notices.size()," state_sha256=",h)
	s.close_site_clearance();quit(1 if failures else 0)
