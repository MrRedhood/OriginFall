extends "res://game/tests/verify_commissioned_wrought_iron.gd"
## Actual seeded V2 paid larger site. Ordinary finite source gathering,
## research purchase and elapsed willing labor use normal gameplay owners.
const Census=preload("res://game/scripts/city_census_office.gd")
const Notice=preload("res://game/scripts/city_public_notice_board.gd")
const Journal=preload("res://game/scripts/settlement_event_journal.gd")
const CensusPanel=preload("res://game/scripts/construction_panel.gd")
const Art=preload("res://game/ui/colony_art.gd")
const OLD_FINGERPRINT:="2ed51e1f15e376a312cb6328a7f99b2a2be48b35de5ca7b67ab8819cab67f22d"

func census_geometry()->bool:
	var path:="res://game/building_assets/"+Census.PACK
	if not ck(FileAccess.get_file_as_bytes(path).size()==Census.PACK_BYTES and FileAccess.get_sha256(path)==Census.PACK_SHA256,"Exact original authored source pack bytes"):return false
	var scene:PackedScene=load(path)
	if not ck(scene!=null,"Imported original pack"):return false
	var model:=scene.instantiate()
	for role in Census.TRIANGLES:
		var mesh:=model.find_child(Census.VISUAL+"_"+role,true,false) as MeshInstance3D
		if not ck(mesh!=null and mesh.mesh.get_faces().size()/3==int(Census.TRIANGLES[role]),"Exact original imported "+role):model.free();return false
		var a:=mesh.mesh.get_aabb()
		ck(absf(a.position.y)<.001 and a.size.distance_to(Vector3(10.3,5.1,8.8))<.005 and a.position.x>=-6 and a.end.x<=6 and a.position.z>=-5 and a.end.z<=5,"Original imported geometry contained by 12 × 10 reservation "+role)
	model.free()
	return failures==0

func run()->void:
	if not ck(Census.enabled(),"Developer V2 census scope"):quit(1);return
	if not census_geometry():quit(1);return
	var w:=W.new();var e:=E.new();var s:=Session.new()
	if not ck(w.configure_virtual(20261230,1500000,0,9) and e.initialize(w,Plants.new(w.world_seed),null,false),"Actual seeded V2 world"):quit(1);return
	# Genuine current compact writer: the two additional admitted V1 paid
	# aliases use the explicit authenticated alternate catalog below.
	ProjectSettings.set_setting("application/config/v1_content_tier","v1")
	if not ck(s.configure(w) and s.ensure_gathering(e) and s.definitions.records.size()==2368 and s.construction._predecessor_definition_ids(OLD_FINGERPRINT).size()==2364 and s.construction.definition(Census.ID).is_empty(),"Current compact V1 exact append and historical common prefix"):quit(1);return
	var compact_fingerprint:String=s.construction.catalog_fingerprint()
	var camp:=temperate_camp(w)
	if not ck(not camp.is_empty() and s.found_camp(camp[0],camp[1]),"Actual original 30 founders"):quit(1);return
	s.set_site_async_generation(false)
	var old:=checkpoint(w,s,e,camp)
	ProjectSettings.set_setting("application/config/v1_content_tier","legacy")
	var next:=Session.new()
	if not ck(next.configure(w) and next.ensure_gathering(e),"Append-only developer owner"):quit(1);return
	next.set_site_async_generation(false)
	var restored:=next.load_snapshot(old)
	if not ck(not restored.is_empty(),"Actual old exact-catalog save restores"):quit(1);return
	s.close_site_clearance();s=next;e=restored.ecology
	s.set_site_async_generation(false)
	var d:Dictionary=s.construction.definition(Census.ID)
	var legacy:Dictionary=s.construction.definition(Census.VISUAL)
	var prior:=s.definitions.duplicate(true);prior.records.resize(2364);prior.compatible_prefix_counts=prior.compatible_prefix_counts.filter(func(n):return int(n)<2364)
	ck(s.definitions.records.size()==2365+2+int(preload("res://game/scripts/city_grain_elevator.gd").enabled())+int(preload("res://game/scripts/city_manual_reserve_depot.gd").enabled())+int(preload("res://game/scripts/city_glass_workshop.gd").enabled())+int(preload("res://game/scripts/city_segmented_raw_tank.gd").enabled())+int(preload("res://game/scripts/city_seed_bank.gd").enabled())+int(preload("res://game/scripts/city_wood_tool_workshop.gd").enabled())+int(preload("res://game/scripts/city_wood_tub_workshop.gd").enabled())+int(preload("res://game/scripts/city_cobbler_workshop.gd").enabled()) and s.definitions.records[2364].id==Census.ID and 2364 in s.definitions.compatible_prefix_counts and JSON.stringify(prior).sha256_text()==OLD_FINGERPRINT,"Exact previous prefix; append one paid alias only")
	ck(legacy.site_width_m==10 and legacy.site_depth_m==8 and Playability.building(legacy,s.catalog,s.construction).status=="reference_only" and not Notice.matches(legacy),"Historical undersized shell remains reference-only")
	ck(Census.matches(d) and d.width_m==10.3 and d.depth_m==8.8 and d.site_width_m==12 and d.site_depth_m==10 and s.research.gates[Census.ID]==Census.GATE and Playability.building(d,s.catalog,s.construction).effects==["civic_population_information"],"Genuine exact larger paid census plan and old research family")
	var first:Dictionary=checkpoint(w,s,e,camp)
	first.construction.catalog_fingerprint=compact_fingerprint
	ck(first==old,"Old full owner snapshot migrated without changing any old record except catalog prefix")
	var tiles=preload("res://game/scripts/construction_tiles.gd")
	ck(tiles.dimensions(d,0)==Vector2i(12,10) and tiles.dimensions(d,90)==Vector2i(10,12),"Exact rotated containing tiles")
	if not ck(gather_other_stock(w,s,e) and gather_mineral(w,s,"cobble",[43811962,87578895],27) and gather_mineral(w,s,"river_pebble",[43804466,87596256],15) and gather_mineral(w,s,"alluvial_clay",[43804467,87596256],12),"Actual original finite gathered material and ration stocks"):quit(1);return
	var hearth:=paid_plan(w,s,"BLD-000031",camp,0,8)
	if not ck(not hearth.is_empty(),"Actual paid starter building to reach Neolithic"):quit(1);return
	var day:=0
	for target in range(1,25):
		day=target
		if not ck(day_to(e,s,day),"Actual elapsed hearth and age progression"):quit(1);return
		if s.current_era()=="Neolithic" and s.construction.is_operational(hearth.id):break
	if not ck(s.current_era()=="Neolithic" and construction_bills(s,hearth),"Actual Neolithic era and fully paid hearth"):quit(1);return
	ck(s.research.locked_playable_building_family(Census.ID)==Census.GATE and "research."+Census.GATE not in s.current_techs(),"Exact paid plan stays research gated")
	if not ck(s.research.restore({"schema":1,"earned":60,"spent":0,"last_day":day,"purchased":{},"legacy":[]},day,s.camp.rank,s.research.starter) and buy_family(s,Census.ID,day),"Actual ordered research purchase from exact explicit QA historic earned balance"):quit(1);return
	for i in 2:
		var job:Dictionary=s.command({"api":1,"action":"start_recipe","instance_id":hearth.id,"recipe_id":"reed_thatch_handbundle","workers":2},day)
		if not ck(job.ok,"Actual finite reed thatch input reservation"):quit(1);return
		day=completed_jobs(s,e,[job.job_id],day)
		if not ck(day>=0,"Actual elapsed named thatch labor"):quit(1);return
	var pos:=find_site(w,s,Census.ID,camp,day)
	if not ck(not pos.is_empty(),"Eligible original larger drained site"):quit(1);return
	var placed:Dictionary=s.command({"api":1,"action":"place","definition_id":Census.ID,"lat":pos[0],"lon":pos[1],"orientation_deg":90,"accept_conditional":true},day)
	if not ck(placed.ok and s.command({"api":1,"action":"set_crew","instance_id":placed.instance.id,"workers":8},day).ok,"Actual standard building placement and willing requested labor"):quit(1);return
	var site:Dictionary=placed.instance
	ck(site.tiles.width==10 and site.tiles.depth==12,"Actual rotated size and reservation")
	var j:=Journal.new();j.observe_calendar(day,s.survival.living_count(),"")
	ck(not s.notice_board_view(site.id,site.lat,site.lon,day,j).ok,"Incomplete site cannot read")
	for target in range(day+1,day+24):
		day=target
		if not ck(day_to(e,s,day),"Actual elapsed paid labor"):quit(1);return
		j.observe_calendar(day,s.survival.living_count(),"")
		if s.construction.is_operational(site.id):break
	if not ck(s.construction.is_operational(site.id) and construction_bills(s,site),"All 117 crew-hour stages consume exact paid finite stock"):quit(1);return
	var before:=checkpoint(w,s,e,camp);var journal_before:=j.snapshot()
	var view:Dictionary=s.notice_board_view(site.id,site.lat,site.lon,day,j)
	if not ck(view.ok and view.census==s.survival.population_planning_report(day) and view.census.population==30 and view.census.ages.adult>0 and view.census.history.size()<=12,"Exact read-only genuine completed-day census"):quit(1);return
	var remote:Array=w.geodesic(site.lat,site.lon,240,0)
	ck(not s.notice_board_view(site.id,remote[0],remote[1],day,j).ok and not s.notice_board_view(site.id,site.lat,site.lon,day-1,j).ok and not s.notice_board_view(hearth.id,site.lat,site.lon,day,j).ok,"Range, stale-day, wrong building rejected")
	var panel:=CensusPanel.new();root.add_child(panel)
	if not ck(panel.bind(s.construction,s.production,func():return s.context(site.lat,site.lon)),"Actual construction panel"):quit(1);return
	panel.bind_notice_board(func(id):return s.notice_board_view(id,site.lat,site.lon,day,j))
	panel.show();panel._switch_tab(1)
	if not ck(panel.select_building_instance(site.id) and panel._notice_button.visible and not panel._notice_button.disabled and panel._notice_button.text=="Read census" and panel._notice_button.custom_minimum_size.y>=48 and Art.picture(Census.ID)!=null,"Actual original card and mobile census control"):quit(1);return
	panel._notice_button.pressed.emit()
	ck(panel._notice_info.visible and panel._notice_info.text.contains("30 residents") and panel._notice_info.text.contains("Recorded monthly births / deaths"),"Actual rendered civic report reads genuine owner statistics")
	ck(panel.select_building_instance(hearth.id) and not panel._notice_button.visible and not panel._notice_info.visible,"No stale census on unrelated building")
	panel.queue_free();await process_frame
	var source:=Source.new()
	ck(source.configure(w,s.construction),"Actual read-only render source")
	var presenter:=Presenter.new();root.add_child(presenter)
	if not ck(presenter.bind_source(source) and presenter._allowed[Census.PACK].size()==3 and Census.TRIANGLES.keys().all(func(role):return presenter._allowed[Census.PACK].has(Census.VISUAL+"_"+role)),"Exactly three authored census nodes allowed, no other legacy assets"):quit(1);return
	w.set_anchor(site.lat,site.lon)
	for lod in [[0.0,"R0"],[150.0,"R1"],[380.0,"R2"]]:
		var cam:Array=w.geodesic(site.lat,site.lon,float(lod[0]),0)
		var wanted:String=Census.ID+"_"+str(lod[1]);var deadline:=Time.get_ticks_msec()+15000
		while Time.get_ticks_msec()<deadline:
			presenter.refresh(cam[0],cam[1],420)
			if presenter.view_snapshot().meshes.get(site.id,{}).get("mesh")==wanted:break
			await process_frame
		ck(presenter.view_snapshot().meshes.get(site.id,{}).get("mesh")==wanted,"Actual authored census presentation: "+wanted)
	presenter.queue_free();await process_frame
	ck(checkpoint(w,s,e,camp)==before and j.snapshot()==journal_before and s.production.audit().valid,"Read-only census changes no stock, work, journal or save")
	var forged:Dictionary=before.duplicate(true);forged.construction.catalog_fingerprint=OLD_FINGERPRINT
	ck(s.load_snapshot(forged).is_empty(),"New paid census cannot be forged under previous catalog fingerprint")
	forged=before.duplicate(true)
	for record in forged.construction.buildings:
		if record.id==site.id:record.tiles.depth=9
	ck(s.load_snapshot(forged).is_empty() and checkpoint(w,s,e,camp)==before,"Altered smaller reservation rejected atomically")
	forged=before.duplicate(true)
	var removed_token:=false
	for record in forged.construction.buildings:
		if record.id==site.id:
			removed_token="research."+Census.GATE in record.accepted_techs
			record.accepted_techs.erase("research."+Census.GATE)
	ck(removed_token and s.load_snapshot(forged).is_empty() and checkpoint(w,s,e,camp)==before,"Missing original census research token rejected atomically")
	var current:=s.load_snapshot(JSON.parse_string(JSON.stringify(before,"",true,true)))
	if current.is_empty():print("CENSUS_RESTORE_EMPTY status=",s.save_status," last_error=",s.last_error)
	else:
		var comparison:=checkpoint(w,s,current.ecology,camp)
		if comparison!=before:
			for key in before:
				if comparison.get(key)!=before[key]:print("CENSUS_RESTORE_DIFFERENCE key=",key)
	if not ck(not current.is_empty() and checkpoint(w,s,current.ecology,camp)==before,"Exact current save and larger tile reservation restore"):quit(1);return
	ck(s.notice_board_view(site.id,site.lat,site.lon,day,j)==view,"Restored census reads exact same current records")
	print("CENSUS_OFFICE_QA checks=",checks," failures=",failures," day=",day," residents=",view.census.population," state_sha256=",JSON.stringify(before,"",true,true).sha256_text())
	s.close_site_clearance();quit(1 if failures else 0)
