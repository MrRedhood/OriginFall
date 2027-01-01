extends "res://game/tests/verify_tailor_workshop_session.gd"
## Ordinary independently owned city, complete paid sites, genuine sources,
## guarded custody, full save roundtrip, actual named cargo and real care.
const Medical=preload("res://game/scripts/city_medical_supply_variants.gd")
const Freight=preload("res://game/scripts/city_haul_catalog.gd")
const Rehab:="BLD-000829"
func run()->void:
	w=WaterAccessWorld.new();s=FixtureSession.new();e=Ecology.new()
	if not need(w.configure_virtual(20270102) and s.configure(w) and e.initialize(w,Plants.new(w.world_seed)) and s.ensure_gathering(e),"Actual ordinary independent city"):quit(1);return
	s.construction.require_site_clearance(_clear)
	var scope:={"city_v2":true,"flora_revision":Binding.LATEST_REVISION}
	var supply:=Supply.new(s.catalog)
	for id in Medical.IDS:
		var d:Dictionary=s.construction.definition(id)
		check(Shops.aux_matches(d) and Shops.aux_guarded(id) and Shops.aux_gate(id)==Medical.GATE and s.research.gates[id]==Medical.GATE,"Exact historical researched plan "+id)
		check(Classifier.building(d,s.catalog,s.construction).effects==["owned_storage","local_cargo_transfer"],"Finite medical custody plus actual local haul")
		var fake:=d.duplicate(true);fake.site_width_m+=1
		check(not Shops.aux_matches(fake),"Altered footprint cannot grant custody")
	for rid in Medical.STOCK:check(supply.describe(rid,s.construction,s.production,scope).source_chain_witness,"Actual existing source-chain witness "+rid)
	var camp:Array=w.from_global_meters(750000,750000)
	if not need(s.found_camp(camp[0],camp[1]) and seed_bill("BLD-000001",24,"medical-homes") and s.production.credit_external("hazelnut",34000,"fixture:medical:food") and s.production.credit_external("spring_water",34000,"fixture:medical:water"),"Actual founders and explicit finite QA inputs"):quit(1);return
	var homes:Array=[]
	for i in 24:
		var home:=request("BLD-000001",750030+(i%8)*9,750030+floori(float(i)/8.)*9)
		if not need(not home.is_empty(),"Actual paid original house"):quit(1);return
		homes.append(home)
	if not need(step_with_ecology(20) and homes.all(func(id):return paid(id)),"Actual elapsed housing labor"):quit(1);return
	if not need(s.research.restore({"schema":1,"earned":300,"spent":0,"last_day":day,"purchased":{},"legacy":[]},day,s.camp.rank,s.research.starter),"Explicit inherited research-point fixture"):quit(1);return
	if not need(step_with_ecology(210) and s.current_era()=="Modern" and s.living_population()>0,"Actual organic elapsed Modern milestone"):quit(1);return
	var sites:Dictionary={}
	var all_ids:Array=Medical.IDS+[Rehab,Freight.LOADING]
	for i in all_ids.size():
		var id:String=all_ids[i];var gate:String=s.research.gates.get(id,"")
		if not need(buy_gate(gate) and seed_bill(id,1,"medical-reserve:"+id),"Exact research and finite material bill "+id):quit(1);return
		var site:=request(id,750080 if id==Rehab else 750104+(i%3)*24,750100 if id==Rehab else 750080+floori(float(i)/3.)*24,3)
		if not need(not site.is_empty(),"Actual paid site "+id):quit(1);return
		sites[id]=site
	if not need(buy_gate("medicine_advanced"),"Dedicated actual care gate"):quit(1);return
	if not need(step_with_ecology(255) and sites.values().all(func(id):return s.construction.is_operational(id) and paid(id)),"Actual named labor and paid material stages complete"):quit(1);return
	var before:=checkpoint();var first:String=sites[Medical.IDS[0]]
	var shell:=before.duplicate(true)
	for row in shell.construction.buildings:
		if row.id==first:row.accepted_techs.erase("research."+Medical.GATE)
	var historical:Dictionary=s.load_snapshot(shell)
	if not need(not historical.is_empty(),"Historical empty old shell remains restorable"):quit(1);return
	e=historical.ecology
	var loc:Dictionary=s.construction.get_instance(first)
	check(not s.construction.local_cache_view(first,loc.lat,loc.lon,day).ready and s.haul._site(first,false).is_empty(),"Unproven shell never acquires custody or haul")
	var reload:Dictionary=s.load_snapshot(before)
	if not need(not reload.is_empty(),"Reload verified paid sites"):quit(1);return
	e=reload.ecology
	s.construction.require_site_clearance(_clear)
	if not need(s.production.credit_external("plantain_leaf",Medical.IDS.size()*5,"fixture:medical:plantain") and s.production.credit_external("linen_cloth",5,"fixture:medical:linen"),"Explicit finite owned care inputs"):quit(1);return
	var receipts:Dictionary={}
	for id in Medical.IDS:
		var instance:String=sites[id];loc=s.construction.get_instance(instance)
		var view:Dictionary=s.construction.local_cache_view(instance,loc.lat,loc.lon,day)
		check(view.ready and view.capacity==120 and view.used==0,"Finite empty medical reserve "+id)
		var invalid:Dictionary=s.command_local_cache({"api":1,"action":"cache_deposit","instance_id":instance,"resource_id":"hazelnut","units":5,"serial":view.next_serial},loc.lat,loc.lon,day)
		check(not invalid.ok,"Reject unrelated food")
		var deposit:Dictionary=s.command_local_cache({"api":1,"action":"cache_deposit","instance_id":instance,"resource_id":"plantain_leaf","units":5,"serial":view.next_serial},loc.lat,loc.lon,day)
		if not need(deposit.ok,"Actual exact local custody "+id):quit(1);return
		receipts[id]=deposit.receipt
	var depot:String=sites[Freight.LOADING];var dp:Dictionary=s.construction.get_instance(depot)
	var depview:Dictionary=s.construction.local_cache_view(depot,dp.lat,dp.lon,day)
	var lot:Dictionary=s.command_local_cache({"api":1,"action":"cache_deposit","instance_id":depot,"resource_id":"linen_cloth","units":5,"serial":depview.next_serial},dp.lat,dp.lon,day)
	if not need(lot.ok and s.production.available("plantain_leaf")==0 and s.production.available("linen_cloth")==0,"All medical inputs held, no free communal plantain"):quit(1);return
	var saved:=checkpoint()
	var peer:Dictionary=s.load_snapshot(saved)
	if not need(not peer.is_empty(),"Exact full session save with paid reserve custody"):quit(1);return
	e=peer.ecology
	check(checkpoint()==saved,"Detached actual receipt state roundtrip")
	var forged:=saved.duplicate(true)
	for row in forged.construction.buildings:
		if row.id==first:row.accepted_techs.erase("research."+Medical.GATE)
	check(s.load_snapshot(forged).is_empty(),"Forged unproven shell with real receipts rejected")
	var spec:=Freight.vehicle(Freight.SLEDGE)
	for resource in spec.materials:
		if not need(s.production.credit_external(resource,int(spec.materials[resource]),"fixture:medical:carrier:"+resource),"Exact finite carrier material"):quit(1);return
	var carrier:Dictionary=s.command_haul({"api":1,"action":"haul_assemble","depot":depot,"type":Freight.SLEDGE,"serial":s.haul.vehicle_serial+1},dp.lat,dp.lon,day)
	if not need(carrier.ok and step_with_ecology(day+2),"Actual paid named carrier assembly"):quit(1);return
	var haul:Dictionary=s.command_haul({"api":1,"action":"haul_request","source":depot,"destination":first,"lot_id":lot.receipt,"vehicle_id":carrier.vehicle.id,"serial":s.haul.job_serial+1},dp.lat,dp.lon,day)
	if not need(haul.ok and step_with_ecology(day+4),"Actual named local medical cargo"):quit(1);return
	check(s.haul.jobs[haul.job.id].status=="delivered" and s.haul.worker_history.any(func(row):return row.action=="haul cargo" and not str(row.entity_id).is_empty()),"Carrier delivers real owned medical stock")
	loc=s.construction.get_instance(first)
	var store:Dictionary=s.construction.local_cache_view(first,loc.lat,loc.lon,day)
	check(store.used==10 and store.lots.size()==2 and s.production.available("plantain_leaf")==0,"Paid delivery adds finite held lot, not communal stock")
	# A real no-stock care boundary, then release one exact lot to the
	# communal inventory and repeat with controlled previous-day exposure.
	for id in s.survival.states:
		if int(s.survival.states[id].death_day)<0:
			s.survival.states[id].sanitation_exposure=8;s.survival.states[id].wellbeing=60
	if not need(step_with_ecology(day+1) and s.civic.view().visits_today==0,"Care cannot spend held reserved stock"):quit(1);return
	store=s.construction.local_cache_view(first,loc.lat,loc.lon,day)
	var target_lot:String=receipts[Medical.IDS[0]]
	var linen_lot:String=""
	for row in store.lots:
		if row.resource=="linen_cloth":linen_lot=str(row.id)
	var retrieval:Dictionary=s.command_local_cache({"api":1,"action":"cache_retrieve","instance_id":first,"lot_id":target_lot},loc.lat,loc.lon,day)
	if not need(retrieval.ok and s.production.available("plantain_leaf")==5 and not linen_lot.is_empty() and s.command_local_cache({"api":1,"action":"cache_retrieve","instance_id":first,"lot_id":linen_lot},loc.lat,loc.lon,day).ok and s.production.available("linen_cloth")==5,"Exact manual retrieval releases the same owned lot"):quit(1);return
	for id in s.survival.states:
		if int(s.survival.states[id].death_day)<0:
			s.survival.states[id].sanitation_exposure=8;s.survival.states[id].wellbeing=60
	if not need(step_with_ecology(day+1),"Actual named clinic day after release"):quit(1);return
	var care:Dictionary=s.civic.view()
	var visits:Array=care.visits.filter(func(row):return row.definition_id==Rehab)
	check(visits.size()>0 and s.production.available("plantain_leaf")==5-visits.size() and s.production.available("linen_cloth")==5-visits.size() and s.production.audit().valid,"Retrieved real supplies fund actual cohort-targeted care")
	for id in Medical.IDS:
		if id==Medical.IDS[0]:continue
		var inst:String=sites[id];var location:Dictionary=s.construction.get_instance(inst)
		var available_before:int=s.production.available("plantain_leaf")
		check(s.command_local_cache({"api":1,"action":"cache_retrieve","instance_id":inst,"lot_id":receipts[id]},location.lat,location.lon,day).ok and s.production.available("plantain_leaf")==available_before+5,"Exact authorized retrieval from "+id)
	print("MEDICAL_RESERVE_VARIANTS_QA checks=",checks," failures=",failures," sites=",Medical.IDS.size()," witnessed_inputs=",Medical.STOCK.size()," real_care_visits=",visits.size())
	s.close_site_clearance();quit(1 if failures else 0)
