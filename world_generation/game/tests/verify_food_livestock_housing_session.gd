extends "res://game/tests/verify_food_field_aliases_session.gd"
const PenAliases=preload("res://game/scripts/city_livestock_housing_aliases.gd")
func run()->void:
	if "--compact" in OS.get_cmdline_user_args():ProjectSettings.set_setting("application/config/v1_content_tier","v1")
	w=SeedWorld.new();s=FixtureSession.new();e=Ecology.new()
	if not need(w.configure_virtual(20261231,1500000,0,FieldBinding.LATEST_REVISION),"Actual world and supported flora"):quit(1);return
	var climate:=StableClimate.new();climate.configure_virtual(w.world_seed);w.environment=climate
	if not need(s.configure(w) and e.initialize(w,Plants.new(w.world_seed)) and s.ensure_gathering(e),"Actual settlement/livestock authorities"):quit(1);return
	var fingerprint:String=s.construction.catalog_fingerprint()
	var profile:=Guide.new(s.catalog);profile.construction_catalog=s.construction;profile.bind_gameplay_scope(w,null,s.production)
	var supply:=FoodSupply.new(s.catalog);var scope={"city_v2":true,"flora_revision":FieldBinding.LATEST_REVISION}
	var ids:Array=PenAliases.ids()
	for id in ids:
		var d:Dictionary=s.construction.definition(id)
		check(PenAliases.matches(d) and d.role=="exterior" and s.research.gates[id]==PenAliases.gate(id),"Exact existing exterior and research gate "+id)
		check("managed_livestock_upkeep" in Classifier.building(d,s.catalog,s.construction).effects,"Operational exact managed site "+id)
		var info:Dictionary=profile.inspect(id)
		check(info.gameplay_connection.kind=="build" and info.construction_requirements.role=="livestock" and info.use==PenAliases.notes(id),"Exact operational profile "+id)
		for stage in d.stages:
			for resource in stage.materials:check(supply.describe(resource,s.construction,null,scope).source_chain_witness,"Actual finite material source "+id+"/"+resource)
		check(not Plots.is_plot(id),"Fixed historic site, never drag-resize")
	check(Plots.LIVESTOCK_IDS.size()==6 and not PenAliases.has("BLD-000558") and not PenAliases.has("BLD-000579"),"Original six drag pens unchanged; unsupported camel/yak titles remain reference")
	s.construction.require_site_clearance(_clear)
	var camp:Array=w.from_global_meters(750000,750000)
	if not need(s.found_camp(camp[0],camp[1]) and seed_bill("BLD-000001",24,"pen-homes") and s.production.credit_external("hazelnut",60000,"fixture:pen:food") and s.production.credit_external("spring_water",60000,"fixture:pen:water"),"Actual founding settlement and labelled finite QA stockpile"):quit(1);return
	for i in 24:
		if not need(not request("BLD-000001",750030+(i%8)*9,750030+floori(float(i)/8.0)*9).is_empty(),"Actual paid housing plan"):quit(1);return
	if not need(step_with_ecology(20) and s.current_era()=="Bronze Age","Actual elapsed Bronze milestone"):quit(1);return
	if not need(s.research.restore({"schema":1,"earned":300,"spent":0,"last_day":day,"purchased":{},"legacy":[]},day,s.camp.rank,s.research.starter),"Explicit point acceleration"):quit(1);return
	var instances:Dictionary={};var i:=0
	for id in ids:
		if not need(buy_gate(PenAliases.gate(id)) and seed_bill(id,1,"pen-"+id),"Actual researched finite construction "+id):quit(1);return
		var inst:=request(id,750108+(i%6)*22,750100+floori(float(i)/6.0)*22,1)
		if not need(not inst.is_empty(),"Actual fixed placement "+id):quit(1);return
		instances[id]=inst;i+=1
		check(not s.construction.is_operational(inst),"Unfinished empty enclosure inactive")
	if not need(step_with_ecology(140) and instances.values().all(func(id):return paid(id) and s.construction.structurally_ready(id) and not s.construction.is_operational(id)),"29 paid named-worker enclosures, empty livestock inactive"):quit(1);return
	var source_by_kind:Dictionary={}
	var cell:int=Ecology.AnimalSites.CELL_M
	for x in range(749330,750700,cell):
		for z in range(749330,750700,cell):
			var pt:Array=w.from_global_meters(x,z)
			var site:Dictionary=e.animal_discovery_site(pt[0],pt[1])
			if site.is_empty():continue
			var kind:String=e.profiles[site.model].species_key
			if not source_by_kind.has(kind):source_by_kind[kind]=[]
			source_by_kind[kind].append(site)
	print("PEN_SOURCES ",source_by_kind.keys())
	# Actual public wilderness search and named escort for a unique pigeon pen.
	var pigeon:String=instances["PBL-000096"];var found:=false
	for site in source_by_kind.get("pigeon",[]):
		if not s._escort_route(s.construction.get_instance(pigeon),site,day):continue
		var queued:Dictionary=s.search_wild_animals(site.lat,site.lon,day)
		if queued.ok:found=true;break
	if not need(found and step_with_ecology(day+4) and e.husbandry.count(pigeon)==1,"Public search, named capture and actual unique pen delivery"):printerr("PIGEON ",s.pasture_notice);quit(1);return
	var active:Dictionary={}
	# Exercise boundary with authentic seeded unique receipts for all remaining
	# species. No fabricated actor, no duplicate ledger, same delivery owner.
	for id in ids:
		var inst:String=instances[id];var r:Dictionary=s.construction.get_instance(inst)
		var dim:=PenAliases.dimensions(id)
		var view:Dictionary=e.pasture_view(r)
		check(view.capacity==int(dim.x*dim.y/20),"Exact physical capacity "+id)
		var fake:=r.duplicate(true);fake.accepted_techs.erase("research."+PenAliases.gate(id))
		check(e.pasture_view(fake).is_empty(),"Old unentitled shell remains inert "+id)
		if inst!=pigeon:
			var kind:String=PenAliases.species(id)[0];var admitted:=false
			for site in source_by_kind.get(kind,[]):
				if e.managed_receipts.has(site.receipt):continue
				if not s._pen_fits(r,kind,e):continue
				if not need(not e.husbandry.can_assign(r,"camel",site.receipt,1),"Unrelated unsupported species denied "+id):quit(1);return
				var made:Array=e.admit_managed(site.receipt,site.model,r.lat,r.lon,1,0,r)
				if made.size()==1:
					admitted=true;active[inst]=made[0];break
			if not need(admitted,"Actual seeded managed delivery for "+id+"/"+kind):quit(1);return
		else:active[inst]=e.husbandry.members[inst].keys()[0]
		check(s.construction.is_operational(inst) and e.husbandry.count(inst)==1,"Actual livestock progress after delivery "+id)
		check(not e.husbandry.can_assign(r,PenAliases.species(id)[0],"wrong",view.capacity),"Physical capacity bound "+id)
	if not need(s.production.credit_external("barley",12000,"fixture:pen:feed") and s.production.credit_external("river_freshwater",12000,"fixture:pen:water2"),"Finite owned herd upkeep inputs"):quit(1);return
	var presenter:=FieldPresenter.new();root.add_child(presenter)
	check(presenter.bind(w,s.construction),"Actual enclosure renderer binding")
	for id in ids:
		var visual:Mesh=presenter.preview_mesh(id)
		var until:=Time.get_ticks_msec()+10000
		while visual==null and Time.get_ticks_msec()<until:
			await process_frame
			visual=presenter.preview_mesh(id)
		check(visual!=null,"Bounded actual pen preview "+id)
	var seen:=false
	var r:Dictionary=s.construction.get_instance(pigeon)
	for attempt in 16:
		var result:Dictionary=presenter.refresh(r.lat,r.lon,420.0)
		if result.ok and presenter._visible_nodes.has(pigeon) and presenter._visible_nodes[pigeon].has_meta("plot_signature"):seen=true;break
	check(seen,"Real fixed enclosure rendered on terrain")
	presenter.queue_free()
	var worked:Dictionary={};var output:=0
	for attempt in 20:
		if not need(step_with_ecology(day+1),"Actual daily livestock ration and keeper shift"):quit(1);return
		for p in e.husbandry.pens:
			var row:Dictionary=e.husbandry.pens[p]
			if not row.keepers.is_empty():worked[p]=true
			for n in row.outputs.values():output+=int(n)
		if worked.size()==ids.size() and output>0:break
	check(worked.size()==ids.size() and output>0 and s.production.audit().valid,"All 29 real pens received actual named keepers and positive actual product output")
	print("PEN_UPKEEP worked=",worked.size()," products=",output," day=",day)
	var complete:=checkpoint()
	var loaded:Dictionary=s.load_snapshot(complete)
	if not need(not loaded.is_empty(),"Full whole-session save restores real managed pen aliases"):quit(1);return
	e=loaded.ecology
	check(checkpoint()==complete and s.construction.catalog_fingerprint()==fingerprint,"Exact normalized historical construction fingerprint and ledger restored")
	var history:Dictionary=s.research.purchased.duplicate(true)
	var missing:=history.duplicate(true);missing.erase(PenAliases.gate(ids[0]))
	check(e.husbandry.validate_alias_research(s.construction,history) and not e.husbandry.validate_alias_research(s.construction,missing),"Missing actual paid gate rejected")
	var tampered:=complete.duplicate(true)
	for record in tampered.construction.buildings:
		if record.id==pigeon:record.accepted_techs.erase("research."+PenAliases.gate("PBL-000096"))
	check(s.load_snapshot(tampered).is_empty() and checkpoint()==complete,"Forged unentitled live enclosure rejected atomically")
	s.close_site_clearance()
	print("FOOD_LIVESTOCK_HOUSING_QA checks=",checks," failures=",failures," sites=",ids.size()," owned_animals=",active.size()," named_sites=",worked.size()," goods=",output," day=",day)
	quit(int(failures>0))
