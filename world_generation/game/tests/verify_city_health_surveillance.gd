extends "res://game/tests/verify_city_sewer_connected_session.gd"
## Explicit finite materials and accelerated point QA fixture, actual
## public session construction, population, read interaction and save data.
const HealthPanel=preload("res://game/scripts/construction_panel.gd")
const Notice=preload("res://game/scripts/city_public_notice_board.gd")
const Journal=preload("res://game/scripts/settlement_event_journal.gd")
func run()->void:
	w=WaterAccessWorld.new();s=FixtureSession.new();e=Ecology.new()
	if not need(w.configure_virtual(20261231) and s.configure(w) and e.initialize(w,Plants.new(w.world_seed)) and s.ensure_gathering(e),"Actual V2 owners"):quit(1);return
	s.construction.require_site_clearance(_clear)
	var camp:Array=w.from_global_meters(750000,750000)
	if not need(s.found_camp(camp[0],camp[1]) and seed_bill("BLD-000001",24,"health-homes") and s.production.credit_external("hazelnut",60000,"fixture:health:food") and s.production.credit_external("spring_water",60000,"fixture:health:water"),"Real founders and finite materials/rations"):quit(1);return
	for i in 24:
		if not need(not request("BLD-000001",750030+(i%8)*9,750030+floori(float(i)/8)*9).is_empty(),"Actual paid homes"):quit(1);return
	if not need(step_with_ecology(210) and s.current_era()=="Modern" and s.living_population()>0,"Actual Modern elapsed settlement milestone"):quit(1);return
	if not need(s.research.restore({"schema":1,"earned":80,"spent":0,"last_day":day,"purchased":{},"legacy":[]},day,s.camp.rank,s.research.starter) and buy_gate("medicine_advanced"),"Explicit QA points and actual ordered medicine purchases"):quit(1);return
	var ids:Array=[]
	for type in Notice.HEALTH_REPORTS:
		var d:Dictionary=s.construction.definition(type)
		check(Classifier.building(d,s.catalog,s.construction).effects==["health_surveillance"] and d.role=="exterior" and s.construction.research_family(type)=="medicine_advanced","Exact retained medical information plan")
		if not need(seed_bill(type,1,"health:"+type),"Actual original bill "+type):quit(1);return
		var placed:=request(type,750180+ids.size()*35,750150,4)
		if not need(not placed.is_empty(),"Actual paid diagnostic information site "+type):quit(1);return
		ids.append(placed)
	if not need(step_with_ecology(240) and ids.all(func(id):return s.construction.is_operational(id) and paid(id)),"All six fully paid sites operational"):quit(1);return
	var journal:=Journal.new();journal.observe_calendar(day,s.living_population(),"")
	var before:=checkpoint()
	var views:Dictionary={}
	for id in ids:
		var site:Dictionary=s.construction.get_instance(id)
		var value:Dictionary=s.notice_board_view(id,site.lat,site.lon,day,journal)
		if not need(value.ok and value.has("health_report") and Notice.text(value).contains("Health surveillance") and Notice.text(value).contains("no clinical diagnosis"),"Actual health surveillance interaction"):quit(1);return
		var mode:String=Notice.HEALTH_REPORTS[site.definition_id]
		views[mode]=value
		var actual:Dictionary=s.survival.health_surveillance(day,mode)
		check(actual.keys().all(func(key):return value.health_report[key]==actual[key]),"Actual completed resident data unchanged")
		var remote:Array=w.geodesic(site.lat,site.lon,240,0)
		check(not s.notice_board_view(id,remote[0],remote[1],day,journal).ok and not s.notice_board_view(id,site.lat,site.lon,day-1,journal).ok,"Remote and stale report rejected")
	check(views.infection.health_report.abstract_illness==s.survival.crisis_view().ill and views.children.health_report.living<=s.living_population(),"Actual illness and child aggregates from survival")
	check(views.maternal.health_report.living==s.survival.pregnancy_count() and views.midwifery.health_report.births_this_month==s.survival.births_this_month(day) and views.midwifery.health_report.expected_next_30_game_days<=s.survival.pregnancy_count(),"Actual pregnancy, birth and due-day aggregates")
	var sample_site:Dictionary=s.construction.get_instance(ids[1])
	var panel:=HealthPanel.new();root.add_child(panel)
	check(panel.bind(s.construction,s.production,func():return s.context(sample_site.lat,sample_site.lon)),"Actual construction desk binding")
	panel.bind_notice_board(func(id):return s.notice_board_view(id,sample_site.lat,sample_site.lon,day,journal))
	panel.show();panel._switch_tab(1)
	check(panel.select_building_instance(ids[1]) and panel._notice_button.visible and not panel._notice_button.disabled and panel._notice_button.text=="Read health surveillance" and panel._notice_button.custom_minimum_size.y>=48,"Actual selected site's mobile health report button")
	panel._notice_button.pressed.emit()
	check(panel._notice_info.visible and panel._notice_info.text.contains("Health surveillance") and panel._notice_info.text.contains("no clinical diagnosis"),"Actual button renders only true medical report")
	panel.queue_free();await process_frame
	check(checkpoint()==before and s.production.audit().valid,"Read-only facility never changes stocks or history")
	var restored:Dictionary=s.load_snapshot(before)
	if not need(not restored.is_empty(),"Complete actual owner save reload"):quit(1);return
	e=restored.ecology
	var original:Dictionary=s.construction.get_instance(ids[1])
	check(s.notice_board_view(ids[1],original.lat,original.lon,day,journal)==views[Notice.HEALTH_REPORTS[original.definition_id]],"Restored medical report repeats exact evidence")
	s.close_site_clearance()
	print("CITY_HEALTH_SURVEILLANCE_QA checks=",checks," failures=",failures)
	quit(1 if failures else 0)
