extends "res://game/tests/verify_owned_storage_variants.gd"
const HaulPanel=preload("res://game/scripts/city_haul_panel.gd")
const FOOD_IDS=["BLD-000532", "BLD-000533", "BLD-000534", "BLD-000535", "BLD-000536", "BLD-000538", "BLD-000539", "BLD-000540", "BLD-000591", "BLD-000592", "BLD-000593", "BLD-000594", "BLD-000595", "BLD-000596", "BLD-000597", "BLD-000600", "BLD-000102", "PBL-000008", "PBL-000009", "PBL-000010", "PBL-000011", "PBL-000063", "PBL-000064", "PBL-000071", "PBL-000072", "PBL-000074"]
func run()->void:
	if "--compact" in OS.get_cmdline_user_args():ProjectSettings.set_setting("application/config/v1_content_tier","v1")
	root.size=Vector2i(640,320);await frames()
	w=WaterAccessWorld.new();s=FixtureSession.new();e=Ecology.new()
	if not need(w.configure_virtual(20270101) and s.configure(w) and e.initialize(w,Plants.new(w.world_seed)) and s.ensure_gathering(e),"Actual normal V2 owners"):quit(1);return
	s.construction.require_site_clearance(_clear)
	var scope:={"city_v2":true,"flora_revision":Binding.LATEST_REVISION}
	var supply:=Supply.new(s.catalog)
	var profiles:=Profiles.new(s.catalog);profiles.construction_catalog=s.construction;profiles.bind_gameplay_scope(w,e,s.production)
	var unique:Dictionary={}
	for id in FOOD_IDS:
		var d:Dictionary=s.construction.definition(id);var info:Dictionary=profiles.inspect(id)
		check(Shops.aux_matches(d) and Exteriors.matches(d) and Shops.aux_guarded(id) and Shops.aux_gate(id)==s.research.gates[id] and Classifier.building(d,s.catalog,s.construction).effects==["owned_storage","local_cargo_transfer"],"Original fixed historical costs, gate and real storage effects "+id)
		check(info.gameplay_connection.kind=="build" and info.construction_requirements.capacity==Shops.aux_capacity(id) and info.use.contains(Shops.aux_notes(id)),"Actual exact custody profile "+id)
		for r in Shops.aux_resources(id):
			check(s.catalog.has_resource(r),"Exact existing food product "+r)
			unique[r]=true
		for stage in d.stages:
			for resource in stage.materials:check(supply.describe(resource,s.construction,null,scope).source_chain_witness,"Actual finite material source "+id)
	for r in unique:
		if not need(supply.describe(r,s.construction,s.production,scope).source_chain_witness,"Live finite acquisition witness "+r):quit(1);return
		check(r in Variant.FOOD_LOADING_RESOURCES,"Exact local loading lot allowlist "+r)
	var camp:Array=w.from_global_meters(750000,750000)
	if not need(s.found_camp(camp[0],camp[1]) and seed_bill("BLD-000001",24,"food-stores-homes") and s.production.credit_external("hazelnut",60000,"fixture:foodstores:food") and s.production.credit_external("spring_water",60000,"fixture:foodstores:water"),"Actual founding and finite labelled QA inputs"):quit(1);return
	for i in 24:
		if not need(not request("BLD-000001",750030+(i%8)*9,750030+floori(float(i)/8.0)*9).is_empty(),"Actual starter houses"):quit(1);return
	if not need(step_with_ecology(20),"Actual elapsed early milestones"):quit(1);return
	if not need(s.research.restore({"schema":1,"earned":300,"spent":0,"last_day":day,"purchased":{},"legacy":[]},day,s.camp.rank,s.research.starter),"Explicit point pool acceleration"):quit(1);return
	if not need(step_with_ecology(210) and s.current_era()=="Modern","Actual elapsed Modern era"):quit(1);return
	var sites:Dictionary={};var ii:=0
	for id in FOOD_IDS:
		if not need(buy_gate(Shops.aux_gate(id)) and seed_bill(id,1,"food-store-"+id),"Actual paid historical technology and materials "+id):quit(1);return
		var inst:=request(id,750115+(ii%6)*24,750100+floori(float(ii)/6.0)*24,1)
		if not need(not inst.is_empty(),"Actual fixed site "+id):quit(1);return
		sites[id]=inst;ii+=1
		var r:Dictionary=s.construction.get_instance(inst)
		check(not s.construction.local_cache_view(inst,r.lat,r.lon,day).get("ready",false),"Unfinished owner denies custody")
	if not need(buy_gate(str(s.research.gates.get(Freight.LOADING,""))) and seed_bill(Freight.LOADING,1,"food-stores-loading"),"Actual paid loading depot"):quit(1);return
	var depot:=request(Freight.LOADING,750185,750078,2)
	if not need(not depot.is_empty() and step_with_ecology(310) and sites.values().all(func(id):return paid(id) and s.construction.is_operational(id)) and paid(depot),"All historical paid sites and real loading depot built"):quit(1);return
	var dp:Dictionary=s.construction.get_instance(depot)
	var receipt_ids:Dictionary={};var before:Dictionary={}
	for id in FOOD_IDS:
		var inst:String=sites[id];var record:Dictionary=s.construction.get_instance(inst)
		var resource:String=Shops.aux_resources(id)[0]
		if not need(s.production.credit_external(resource,4,"fixture:foodstores:owned:"+id),"Explicit actual owned lot "+id):quit(1);return
		var v:Dictionary=s.construction.local_cache_view(inst,record.lat,record.lon,day)
		check(v.ready and v.capacity==Shops.aux_capacity(id) and v.used==0,"Actual exact original finite custody capacity")
		var stock_before:int=s.production.available(resource)
		var cmd={"api":1,"action":"cache_deposit","instance_id":inst,"resource_id":"cobble","units":4,"serial":v.next_serial}
		check(not s.command_local_cache(cmd,record.lat,record.lon,day).ok,"Reject wrong product")
		cmd.resource_id=resource;cmd.units=Shops.aux_lot(id)+1
		check(not s.command_local_cache(cmd,record.lat,record.lon,day).ok,"Reject oversized lot")
		cmd.units=4
		var stored:Dictionary=s.command_local_cache(cmd,record.lat,record.lon,day)
		if not need(stored.ok and s.production.available(resource)==stock_before-4,"Actual exact paid stock deposit "+id):quit(1);return
		receipt_ids[id]=stored.receipt
		var view:Dictionary=s.construction.local_cache_view(inst,record.lat,record.lon,day)
		check(view.used==4 and view.lots[0].resource==resource,"Actual product-specific lot view")
		# Every exact destination has an explicitly reachable local loading
		# source for its products; no regional or cold-chain behavior.
		var spec:=Freight.vehicle(Freight.SLEDGE)
		for material in spec.materials:
			if not need(s.production.credit_external(material,int(spec.materials[material]),"fixture:foodstores:sledge:"+id+":"+material),"Owned paid carrier material"):quit(1);return
		var assembled:Dictionary=s.command_haul({"api":1,"action":"haul_assemble","depot":depot,"type":Freight.SLEDGE,"serial":s.haul.vehicle_serial+1},dp.lat,dp.lon,day)
		if not need(assembled.ok,"Actual paid carrier order "+id):quit(1);return
		before[id]=assembled.vehicle.id
	var saved:=checkpoint();var reload:Dictionary=s.load_snapshot(saved)
	if not need(not reload.is_empty(),"Actual combined occupied storage and assembly escrow save"):quit(1);return
	e=reload.ecology
	check(checkpoint()==saved,"Exact normalized active custody save")
	var forged:=saved.duplicate(true)
	for r in forged.construction.buildings:
		if r.id==sites[FOOD_IDS[0]]:r.accepted_techs.erase("research."+Shops.aux_gate(FOOD_IDS[0]))
	check(s.load_snapshot(forged).is_empty() and checkpoint()==saved,"Unentitled paid shell with stored cargo rejected")
	if not need(step_with_ecology(day+8) and before.values().all(func(id):return s.haul.vehicles[id].status=="ready"),"All 26 actual material-paid named carrier assemblies"):quit(1);return
	# The actual 26 endpoints exceed the bounded local panel budget. The
	# owner must still discover all of them around the depot and each
	# becomes selectable when the player moves nearer.
	var direct:Array=s.construction.haul_building_view_nearest(dp.lat,dp.lon,320.0,48)
	check(direct.size()==26 and direct.all(func(row):return row.id in sites.values()),"Exact trusted owner finds all 26 actual paid food sites, no unrelated houses")
	var actor:Array=[dp.lat,dp.lon]
	var replies:Array=[]
	var panel:=HaulPanel.new();root.add_child(panel)
	panel.bind(func():return s.haul_view(actor[0],actor[1],day),func(raw):return s.haul_quote(raw,actor[0],actor[1],day),func(raw):
		var reply:Dictionary=s.command_haul(raw,actor[0],actor[1],day)
		replies.append(reply)
		return reply)
	panel.open_panel();panel.set_mobile_touch_style(48,14)
	var cargo_jobs:Dictionary={};var moved:=0
	for id in FOOD_IDS:
		var inst:String=sites[id];var record:Dictionary=s.construction.get_instance(inst);var resource:String=Shops.aux_resources(id)[0]
		var old:int=s.production.available(resource)
		var retrieved:Dictionary=s.command_local_cache({"api":1,"action":"cache_retrieve","instance_id":inst,"lot_id":receipt_ids[id]},record.lat,record.lon,day)
		if not need(retrieved.ok and s.production.available(resource)==old+4,"Actual exact recovered custody "+id):quit(1);return
		var loading:Dictionary=s.construction.local_cache_view(depot,dp.lat,dp.lon,day)
		var lot:Dictionary=s.command_local_cache({"api":1,"action":"cache_deposit","instance_id":depot,"resource_id":resource,"units":4,"serial":loading.next_serial},dp.lat,dp.lon,day)
		if not need(lot.ok,"Exact actual food/dairy/egg stock loading depot "+id+" "+str(lot)):quit(1);return
		actor[0]=record.lat;actor[1]=record.lon;panel.refresh(true)
		check(panel.panel_ready and panel._endpoints.has(inst) and panel._endpoints.has(depot) and panel._endpoints.size()<=64,"Actual bounded mobile panel finds each paid endpoint when nearby "+id)
		if not need(select_id(panel.carrier_picker,before[id]) and select_id(panel.lot_picker,lot.receipt) and select_id(panel.destination_picker,inst) and not panel.request_button.disabled,"Actual paid carrier, genuine lot and food destination selectable "+id+" "+panel.route_details.text):quit(1);return
		var old_replies:=replies.size()
		panel.request_button.pressed.emit()
		if not need(replies.size()==old_replies+1 and replies[-1].ok,"Actual mobile UI submits exact local cargo dispatch "+id+" "+str(replies)):quit(1);return
		var dispatched:Dictionary=replies[-1]
		cargo_jobs[id]=dispatched.job.id
		# Bound work and escrow below existing active-job limits.
		if cargo_jobs.size()%6==0:
			if not need(step_with_ecology(day+6),"Real elapsed named-worker local cargo delivery batch"):quit(1);return
	panel.queue_free();await frames()
	if not need(step_with_ecology(day+6),"Actual last carrier batch delivered"):quit(1);return
	for id in FOOD_IDS:
		var inst:String=sites[id];var record:Dictionary=s.construction.get_instance(inst);var v:Dictionary=s.construction.local_cache_view(inst,record.lat,record.lon,day)
		if not need(s.haul.jobs[cargo_jobs[id]].status=="delivered" and v.used==4 and v.lots[0].resource==Shops.aux_resources(id)[0],"Actual exact delivered finite product "+id):quit(1);return
		moved+=4
	var worked:int=s.haul.worker_history.filter(func(row):return row.action=="haul cargo" and not str(row.entity_id).is_empty()).size()
	check(worked>=FOOD_IDS.size() and s.production.audit().valid,"Actual named carrier shifts and conserved stock")
	var finished:=checkpoint();reload=s.load_snapshot(finished)
	if not need(not reload.is_empty(),"Actual combined delivered lot save"):quit(1);return
	e=reload.ecology
	check(checkpoint()==finished,"Exact post-delivery whole-save roundtrip")
	print("FOOD_STORAGE_VARIANTS_QA checks=",checks," failures=",failures," sites=",sites.size()," witnessed_resources=",unique.size()," deposited_units=",FOOD_IDS.size()*4," delivered_units=",moved," named_carrier_shifts=",worked," day=",day)
	quit(int(failures>0))

func select_id(picker:OptionButton,value:String)->bool:
	for i in picker.item_count:
		if picker.get_item_metadata(i)==value:
			picker.select(i);picker.item_selected.emit(i)
			return picker.get_selected_metadata()==value
	return false
