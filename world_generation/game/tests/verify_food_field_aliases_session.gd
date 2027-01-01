extends "res://game/tests/verify_precision_seed_research_session.gd"
## Controlled weather and explicit finite fixture inputs only. Every alias is
## built through real normal settlement, purchased research, named labor and
## actual seasonal crop commands. No separate farm inventory or altered base.
const FieldAliases=preload("res://game/scripts/city_crop_field_aliases.gd")
const Guide=preload("res://game/scripts/asset_profiles.gd")
const FoodSupply=preload("res://game/scripts/city_resource_supply_coverage.gd")
const FieldPresenter=preload("res://game/scripts/building_presenter.gd")
const FieldBinding=preload("res://game/scripts/gather_binding_catalog.gd")
func checkpoint()->Dictionary:
	# Use the real bounded region API, including checkpoints after day 365.
	var data:Dictionary=s.snapshot(e)
	var pt:Array=s.camp.point;var meters:Array=w.global_meters(pt[0],pt[1]);var region:=Coords.region(meters[0],meters[1]);var ledger:=Regions.new()
	ledger.configure(w.world_seed);ledger.register_region(region,s.survival.living_count());ledger.claim_active(region)
	while ledger.day<day:
		var advanced:Dictionary=ledger.advance_budgeted(day,512)
		if not advanced.ok:return {}
	data.view={"lat":pt[0],"lon":pt[1],"zoom":100,"render_window_km":12,"virtual_position":Coords.from_meters(meters[0],meters[1],w.side_length_m),"virtual_region_state":ledger.snapshot()}
	return normalized(data)

func run()->void:
	if "--compact" in OS.get_cmdline_user_args():ProjectSettings.set_setting("application/config/v1_content_tier","v1")
	w=SeedWorld.new();s=FixtureSession.new();e=Ecology.new()
	if not need(w.configure_virtual(20261231,1500000,0,FieldBinding.LATEST_REVISION),"Real world generation and supported flora cohort"):quit(1);return
	var climate:=StableClimate.new();climate.configure_virtual(w.world_seed);w.environment=climate
	if not need(s.configure(w) and e.initialize(w,Plants.new(w.world_seed)) and s.ensure_gathering(e),"Actual game authorities in controlled weather fixture"):quit(1);return
	var fingerprint:String=s.construction.catalog_fingerprint()
	var profile:=Guide.new(s.catalog);profile.construction_catalog=s.construction;profile.bind_gameplay_scope(w,null,s.production)
	var supply:=FoodSupply.new(s.catalog);var scope={"city_v2":true,"flora_revision":FieldBinding.LATEST_REVISION}
	var ids:Array=FieldAliases.ids()
	for id in ids:
		var d:Dictionary=s.construction.definition(id)
		check(FieldAliases.matches(d) and d.role=="exterior" and s.research.gates[id]==FieldAliases.gate(id),"Unchanged historical exterior footprint and gate "+id)
		check(Classifier.building(d,s.catalog,s.construction).effects==["seasonal_cultivation"],"Live owner-backed seasonal effect "+id)
		var fake:=d.duplicate(true);fake.site_width_m+=1
		check(not FieldAliases.matches(fake) and Classifier.building(fake,s.catalog,s.construction).status=="reference_only","Altered historical footprint does not authorize farming")
		var info:Dictionary=profile.inspect(id)
		check(info.gameplay_connection.kind=="build" and info.construction_requirements.role=="farm" and info.use==FieldAliases.notes(id),"Actual asset guide shows exact fixed field and whitelist "+id)
		for stage in d.stages:
			for resource in stage.materials:check(supply.describe(resource,s.construction,null,scope).source_chain_witness,"Actual finite construction source "+id+"/"+resource)
		for crop in FieldAliases.crops(id):
			check(CropOwner.CROPS.has(crop) and CropOwner.crop_supported_at_revision(crop,FieldBinding.LATEST_REVISION) and CropOwner.CROPS[crop].kind==FieldAliases.kind(id),"Exact current supported crop whitelist "+id+"/"+crop)
	s.construction.require_site_clearance(_clear)
	var camp:Array=w.from_global_meters(750000,750000)
	if not need(s.found_camp(camp[0],camp[1]) and seed_bill("BLD-000001",24,"field-alias-homes") and s.production.credit_external("hazelnut",60000,"fixture:field-alias:food") and s.production.credit_external("spring_water",60000,"fixture:field-alias:water"),"Actual founding settlement and finite explicitly labelled QA supply"):quit(1);return
	for i in 24:
		if not need(not request("BLD-000001",750030+(i%8)*9,750030+floori(float(i)/8.0)*9).is_empty(),"Actual paid housing plan"):quit(1);return
	if not need(step_with_ecology(20) and s.current_era()=="Bronze Age","Actual elapsed life and completed early era"):quit(1);return
	if not need(s.research.restore({"schema":1,"earned":300,"spent":0,"last_day":day,"purchased":{},"legacy":[]},day,s.camp.rank,s.research.starter),"Explicit research point acceleration only"):quit(1);return
	if not need(step_with_ecology(140) and s.current_era()=="Industrial" and s.living_population()>0,"Actual elapsed Industrial era for all historical sites"):quit(1);return
	var instances:Dictionary={};var wanted:Dictionary={};var i:=0
	for id in ids:
		if not need(buy_gate(FieldAliases.gate(id)) and seed_bill(id,1,"field-alias-"+id),"Actual purchased historical family and paid-footprint materials "+id):quit(1);return
		var inst:=request(id,750108+(i%5)*24,750100+floori(float(i)/5.0)*24,1)
		if not need(not inst.is_empty(),"Actual normal fixed historical site "+id):quit(1);return
		instances[id]=inst;wanted[inst]=FieldAliases.crops(id)[0];i+=1
		check(not s.command({"api":1,"action":"farm_sow","instance_id":inst,"crop_id":wanted[inst]},day).ok,"Unfinished site cannot plant")
	if not need(step_with_ecology(240) and instances.values().all(func(id):return paid(id) and s.construction.is_operational(id)),"All 18 actually paid named-worker fields completed before spring planting"):quit(1);return
	for inst in instances.values():check(s.construction.is_operational(inst),"Completed field no longer needs active construction crew")
	var first:String=instances.values()[0]
	check(not s.command({"api":1,"action":"farm_sow","instance_id":first,"crop_id":wanted[first]},day).ok,"Paid exterior alone cannot sow before agricultural research")
	for id in ids:check(buy_gate(FieldAliases.farm_gate(id)),"Exact independent agriculture family purchased "+id)

	var cycles:Dictionary={};var fields:Dictionary={}
	for f in s.farms.view(day,s.current_techs(),s.current_era()).fields:fields[f.id]=f
	for id in ids:
		var inst:String=instances[id];var d:Dictionary=s.construction.definition(id);var crop_id:String=wanted[inst]
		var area:=int(d.site_width_m)*int(d.site_depth_m)
		check(fields.has(inst) and int(fields[inst].area)==area and fields[inst].crops.map(func(x):return x.id).size()==FieldAliases.crops(id).size(),"Actual farm picker whitelist and fixed footprint "+id)
		var unrelated: String="rice" if FieldAliases.kind(id)!="paddy" else "bread_wheat"
		var unchanged:Dictionary=s.farms.snapshot()
		check(not s.command({"api":1,"action":"farm_sow","instance_id":inst,"crop_id":unrelated},day).ok and s.farms.snapshot()==unchanged,"Reject unrelated crop "+id)
		if not need(s.production.credit_external(crop_id,area,"fixture:field-alias:owned-seed:"+id),"Finite owned propagation stock "+id):quit(1);return
		var available:int=s.production.available(crop_id)
		var q:Dictionary=s.command({"api":1,"action":"farm_sow","instance_id":inst,"crop_id":crop_id},day)
		if not need(q.ok and int(q.seed_units)==area and s.production.available(crop_id)==available-area,"Actual exact finite sow debit "+id+" "+str(q)):quit(1);return
		cycles[inst]=q.id
		check(not s.command({"api":1,"action":"farm_harvest","instance_id":inst},day).ok,"No premature harvest")
	# Validated active whole-session save and forged historical entitlement.
	var planted:=checkpoint();var loaded:Dictionary=s.load_snapshot(planted)
	if not need(not loaded.is_empty(),"Actual active save restores all 18 fields"):quit(1);return
	e=loaded.ecology
	check(checkpoint()==planted,"Exact restored active save after rebinding ecology")
	var history:Dictionary=s.research.purchased.duplicate(true)
	var missing:=history.duplicate(true);missing.erase(FieldAliases.gate(ids[0]))
	check(s.farms.validate_alias_research(history) and not s.farms.validate_alias_research(missing),"Missing paid historical field gate rejected")
	missing=history.duplicate(true);missing[FieldAliases.farm_gate(ids[0])]=day+1
	check(not s.farms.validate_alias_research(missing),"Farm method purchased after sowing rejected")
	var tampered:=planted.duplicate(true)
	for record in tampered.construction.buildings:
		if record.id==first:record.accepted_techs.erase("research."+FieldAliases.gate(ids[0]))
	check(s.load_snapshot(tampered).is_empty() and checkpoint()==planted,"Actual whole-save unentitled field rejected atomically")
	var worked:Dictionary={};var harvested:=0;var units:=0
	var presenter:=FieldPresenter.new();root.add_child(presenter)
	check(presenter.bind(w,s.construction),"Actual crop alias renderer bound to authority")
	presenter.bind_farms(s.farms)
	for id in ids:check(presenter.preview_mesh(id)!=null,"Real finite plot preview "+id)
	var visible_growth:=false
	while day<850 and harvested<instances.size():
		if not need(step_with_ecology(day+1),"Actual bounded named farm work day"):quit(1);return
		if not visible_growth:
			var state:=preload("res://game/scripts/city_crop_visuals.gd").from_owner(s.farms,first)
			if state.get("phase") in ["growing","mature"]:
				var record:Dictionary=s.construction.get_instance(first)
				var owner_before:Dictionary=s.farms.snapshot()
				var draw:Dictionary=presenter.refresh(record.lat,record.lon,420.0)
				var node:MeshInstance3D=presenter._visible_nodes.get(first)
				# Route/procedural terrain sampling is budgeted over refreshes.
				for attempt in 8:
					if node!=null and node.mesh.get_surface_count()==2:break
					draw=presenter.refresh(record.lat,record.lon,420.0)
					node=presenter._visible_nodes.get(first)
				if not need(draw.ok and node!=null and node.mesh.get_surface_count()==2,"Actual visible alias field uses live crop surface"):quit(1);return
				var original:Mesh=node.mesh
				presenter.refresh(record.lat,record.lon,420.0)
				check(presenter._visible_nodes[first].mesh==original and s.farms.snapshot()==owner_before,"Unchanged bounded crop mesh reuses exact resource without mutating owner")
				visible_growth=true
		for shift in s.careers.view().actual_shifts.values():
			if shift.get("role")=="farmer" and cycles.has(shift.get("station","")):worked[shift.station]=true
		harvested=0;units=0
		for inst in cycles:
			var row:Dictionary=s.farms.rows[cycles[inst]]
			if int(row.expired_day)>=0:printerr("EXPIRED ",wanted[inst]," ",day);quit(1);return
			if int(row.harvest_day)>=0:
				harvested+=1;units+=s.farms.harvested_units(cycles[inst]);continue
			if int(row.mature_day)>=0 and int(row.harvest_order_day)<0 and CAL.season_slot(day) in CropOwner.CROPS[row.crop].harvest:
				if not need(s.command({"api":1,"action":"farm_harvest","instance_id":inst},day).ok,"Actual seasonal harvest command "+str(row.crop)):quit(1);return
	check(visible_growth and harvested==instances.size() and worked.size()==instances.size() and units>0 and s.production.audit().valid,"All exact crop identities harvested through actual named work and balanced stock")
	var record:Dictionary=s.construction.get_instance(first)
	presenter.refresh(record.lat,record.lon,420.0)
	var cut:MeshInstance3D=presenter._visible_nodes.get(first)
	check(cut!=null and cut.mesh.get_surface_count()==1,"Actual harvested alias clears growth overlay")
	presenter.queue_free()
	var completed:=checkpoint()
	print("FIELD_ALIAS_HARVEST_RECEIPTS sites=",instances.size()," named_sites=",worked.size()," harvested=",harvested," units=",units," day=",day)
	var lower:=CropOwner.new(w,s.production,s.construction)
	check(lower.restore(completed.farms,day,completed.production),"Actual crop owner alone validates completed history")
	loaded=s.load_snapshot(completed)
	if not need(not loaded.is_empty(),"Actual full harvested whole-session restoration"):quit(1);return
	e=loaded.ecology
	check(s.construction.catalog_fingerprint()==fingerprint and checkpoint()==completed,"Original historical construction fingerprint and exact normalized save preserved")
	s.close_site_clearance()
	print("FOOD_FIELD_ALIASES_QA checks=",checks," failures=",failures," sites=",instances.size()," named_worksites=",worked.size()," harvests=",harvested," actual_units=",units," day=",day)
	quit(int(failures>0))
