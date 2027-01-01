extends "res://game/tests/verify_city_sewer_connected_session.gd"
## Real public V2 session with controlled terrain, finite materials and
## labelled accelerated QA points. No synthetic students in this test;
## actual all-adult founders must not produce phantom classes or points.
const Practical=preload("res://game/scripts/city_practical_school_catalog.gd")
const Shell=preload("res://game/scripts/city_exterior_plans.gd")
const Profiles=preload("res://game/scripts/asset_profiles.gd")
const Playability=preload("res://game/scripts/city_playability.gd")
const IDS=["BLD-000858","BLD-000859","BLD-000878","BLD-000879","BLD-000888","BLD-000889"]
func run()->void:
	w=WaterAccessWorld.new();s=FixtureSession.new();e=Ecology.new()
	if not need(w.configure_virtual(20261231) and s.configure(w) and e.initialize(w,Plants.new(w.world_seed)) and s.ensure_gathering(e),"Actual V2 owners"):quit(1);return
	s.construction.require_site_clearance(_clear)
	var fp:String=s.construction.catalog_fingerprint()
	var camp:Array=w.from_global_meters(750000,750000)
	if not need(s.found_camp(camp[0],camp[1]) and seed_bill("BLD-000001",24,"alias-homes") and s.production.credit_external("hazelnut",60000,"fixture:subject-school:food") and s.production.credit_external("spring_water",60000,"fixture:subject-school:water"),"Real founders and finite fixture supplies"):quit(1);return
	for i in 24:
		if not need(not request("BLD-000001",750030+(i%8)*9,750030+floori(float(i)/8.0)*9).is_empty(),"Actual early housing plan"):quit(1);return
	if not need(step_with_ecology(60) and s.current_era()=="Classical" and s.construction.finished_structures()>=12,"Actual elapsed Classical milestone"):quit(1);return
	if not need(s.research.restore({"schema":1,"earned":80,"spent":0,"last_day":day,"purchased":{},"legacy":[]},day,s.camp.rank,s.research.starter),"Labelled research-point fixture acceleration"):quit(1);return
	var profiles:=Profiles.new(s.catalog);profiles.construction_catalog=s.construction
	for id in IDS:
		var d:Dictionary=s.construction.definition(id);var gate:=Practical.gate(id)
		check(Shell.matches(d) and d.role=="exterior" and d.capacity==0 and Practical.alias_matches(d,s.construction) and d.era==("Industrial" if Practical.subject(id)=="engineering" else "Classical"),"Exact preexisting shell dictionary, no changed save fingerprint: "+id)
		check(Playability.building(d,s.catalog,s.construction).effects==["education"] and s.research.gates[id]==gate,"Real education-only classification and explicit gate: "+id)
		var p:Dictionary=profiles.inspect(id)
		check(p.gameplay_connection.kind=="build" and p.construction_requirements.role=="civic" and p.construction_requirements.capacity==Practical.seats(id) and p.use.contains("prior actual") and p.use.contains("No specialist credential") and p.era==d.era and p.find.contains("existing paid footprint") and p.profile_construction_scope=="staged_construction","Guide truthful ordinary seats and mentor requirement: "+id)
		var pt:Array=w.from_global_meters(750125,750115)
		check(not s.command({"api":1,"action":"place","definition_id":id,"lat":pt[0],"lon":pt[1],"accept_conditional":true,"techs":["research."+gate]},day).ok,"Client-forged gate cannot place "+id)
		check(not Playability.building(d,s.catalog,null).effects.has("education"),"Owner-free fake definition does not claim active service")
	# Historical shell fixture uses the OLD generic research gate at actual
	# placement, exactly as the preactivation catalog did. Never a bypass in
	# shipped code. It remains an inert shell even once education is bought.
	var legacy_type:String=IDS[2];var prior:String="family_5_"+s.research._family(s.construction.definition(legacy_type).name,"exterior")
	if not need(buy_gate(prior) and seed_bill(legacy_type,1,"alias-legacy"),"Preactivation generic research and actual finite bill"):quit(1);return
	var live_gates:Dictionary=s.research.gates.duplicate(true);var old_gates:Dictionary=live_gates.duplicate(true);old_gates[legacy_type]=prior;s.research.gates=old_gates;s.construction.set_research_gates(old_gates)
	var legacy:String=request(legacy_type,750125,750115,4)
	s.research.gates=live_gates;s.construction.set_research_gates(live_gates)
	if not need(not legacy.is_empty() and not Practical.alias_entitled(s.construction,s.construction.get_instance(legacy)),"Actual historical shell without new accepted education gate"):quit(1);return
	if not need(buy_gate("education_school") and buy_gate("education_advanced"),"Actual ordered paid educational research"):quit(1);return
	if not need(step_with_ecology(140) and s.current_era()=="Industrial","Actual Industrial milestone before engineering shells"):quit(1);return
	var panel=preload("res://game/scripts/construction_panel.gd").new();root.add_child(panel)
	panel.size=Vector2(640,320);panel.set_mobile_touch_style(48,14)
	var preview_pt:Array=w.from_global_meters(750300,750250)
	check(panel.bind(s.construction,s.production,func():return s.context(preview_pt[0],preview_pt[1]),func(raw):return s.command(raw,day)),"Actual construction panel binding")
	panel._switch_tab(0);panel.show();panel.refresh()
	var selected_role:=false
	for i in panel._role_picker.item_count:
		if panel._role_picker.get_item_metadata(i)=="civic":
			panel._role_picker.select(i);panel._role_picker.item_selected.emit(i);selected_role=true;break
	panel._building_search.text="Medicine Teaching Shelter";panel._building_search.text_changed.emit(panel._building_search.text)
	check(selected_role and panel._defs.size()==1 and panel._current_def==IDS[0] and panel._site_label.text.contains("8 grade seats"),"Civic build filter and actual planning preview show ordinary seat capacity")
	panel.queue_free()
	var ids:Array=[]
	for i in IDS.size():
		if not need(seed_bill(IDS[i],1,"alias:"+IDS[i]),"Actual exact unchanged construction bill "+IDS[i]):quit(1);return
		ids.append(request(IDS[i],750155+(i%3)*28,750115+floori(float(i)/3)*30,4))
	if not need(not ids.has("") and step_with_ecology(170) and ids.all(func(id):return s.construction.is_operational(id) and paid(id)) and s.construction.is_operational(legacy) and paid(legacy),"All actual paid six schools plus historical shell completed"):quit(1);return
	var offered:Array=s.education._schools(s.current_techs(),s.current_era())
	check(offered.size()==6 and not offered.any(func(r):return r.school_id==legacy),"Only new entitled exact campuses may offer seats")
	for row in offered:check(row.seats==Practical.seats(row.definition_id) and row.qualified_seats==row.seats,"Physical ordinary seat bound")
	check(s.education.teacher_assignments().is_empty() and s.education.practical_staffed_ids().is_empty() and s.research.active_tiers(s.construction,s.living_population(),[]).is_empty() and int(s.research.tier_work.starter)==0 and int(s.research.tier_work.elementary)==0 and int(s.research.tier_work.high)==0,"No pupils, no phantom teaching or research clock")
	check(s.construction.catalog_fingerprint()==fp and s.production.audit().valid,"Unchanged catalog and real ledger")
	var saved:=checkpoint();var restored:Dictionary=s.load_snapshot(saved)
	if not need(not restored.is_empty(),"Complete actual owner save, including preactivation shell"):quit(1);return
	e=restored.ecology
	check(checkpoint()==saved and s.education._schools(s.current_techs(),s.current_era()).size()==6 and not Practical.alias_entitled(s.construction,s.construction.get_instance(legacy)),"Exact save reload preserves old inert and new operational access")
	var bad:=saved.duplicate(true);bad.research.purchased.education_school=day
	check(s.load_snapshot(bad).is_empty() and checkpoint()==saved,"Postdated gate cannot validate accepted historical placement")
	s.close_site_clearance()
	print("SUBJECT_SCHOOL_ALIAS_SESSION_QA checks=",checks," failures=",failures," actual_sites=6 legacy_inert=1 catalog=",fp)
	quit(1 if failures else 0)
