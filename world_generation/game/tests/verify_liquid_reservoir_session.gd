extends "res://game/tests/verify_city_sewer_connected_session.gd"
const Reservoir=preload("res://game/scripts/city_liquid_reservoir_catalog.gd")
const Play=preload("res://game/scripts/city_playability.gd")
const ProfilesOwner=preload("res://game/scripts/asset_profiles.gd")
func reservoir_view(id:String)->Dictionary:
	var row:Dictionary=s.construction.get_instance(id)
	return s.construction.local_cache_view(id,row.lat,row.lon,day)
func deposit_liquid(id:String,resource:String,units:int)->Dictionary:
	var row:Dictionary=s.construction.get_instance(id)
	return s.command_local_cache({"api":1,"action":"cache_deposit","instance_id":id,"resource_id":resource,"units":units,"serial":reservoir_view(id).next_serial},row.lat,row.lon,day)
func retrieve_liquid(id:String,lot:String)->Dictionary:
	var row:Dictionary=s.construction.get_instance(id)
	return s.command_local_cache({"api":1,"action":"cache_retrieve","instance_id":id,"lot_id":lot},row.lat,row.lon,day)
func run()->void:
	w=WaterAccessWorld.new();s=FixtureSession.new();e=Ecology.new()
	if not need(w.configure_virtual(20261231) and s.configure(w) and e.initialize(w,Plants.new(w.world_seed)) and s.ensure_gathering(e),"Actual V2 owners and controlled terrain"):quit(1);return
	s.construction.require_site_clearance(_clear)
	var camp:Array=w.from_global_meters(750000,750000)
	if not need(s.found_camp(camp[0],camp[1]) and seed_bill("BLD-000001",24,"liquid-homes") and s.production.credit_external("hazelnut",24000,"fixture:sewer-connected:food") and s.production.credit_external("spring_water",24000,"fixture:sewer-connected:water"),"Actual founders and explicit finite QA supplies"):quit(1);return
	for i in 24:
		if not need(not request("BLD-000001",750030+(i%8)*9,750030+floori(float(i)/8.0)*9).is_empty(),"Actual paid housing plan "+str(i)):quit(1);return
	if not need(step_with_ecology(90) and s.current_era()=="Medieval","Actual era milestone"):quit(1);return
	if not need(s.research.restore({"schema":1,"earned":300,"spent":0,"last_day":day,"purchased":{},"legacy":[]},day,s.camp.rank,s.research.starter) and buy_gate(Reservoir.GATE),"Explicit QA point acceleration and exact owner gate"):quit(1);return
	var profiles:=ProfilesOwner.new(s.catalog);profiles.construction_catalog=s.construction
	profiles.bind_gameplay_scope(w,e,s.production)
	var sites:Dictionary={}
	for i in Reservoir.IDS.size():
		var def_id:String=Reservoir.IDS[i]
		var d:Dictionary=s.construction.definition(def_id)
		var profile:Dictionary=profiles.inspect(def_id)
		if not need(s.research.gates[def_id]==Reservoir.GATE and Play.building(d,s.catalog,s.construction).effects==["owned_storage"] and profile.construction_requirements.capacity==Reservoir.CAPACITY and profile.use.contains(Reservoir.resource(def_id)) and not s.haul.Cache.haul_endpoint_supported(def_id),"Exact storage-only classification, original gate and no cargo shipping "+def_id):quit(1);return
		if not need(seed_bill(def_id,1,"liquid-"+def_id),"Finite exact bill "+def_id):quit(1);return
		var id:=request(def_id,750100+i*12,750110,4)
		if not need(not id.is_empty(),"Paid plan "+def_id):quit(1);return
		sites[def_id]=id
	if not need(step_with_ecology(day+14),"Actual elapsed work"):quit(1);return
	var lots:Dictionary={}
	for def_id in sites:
		var id:String=sites[def_id];var resource:String=Reservoir.resource(def_id)
		if not need(paid(id) and s.construction.is_operational(id) and reservoir_view(id).used==0 and reservoir_view(id).capacity==Reservoir.CAPACITY,"Real paid completed site with no initial free water "+def_id):quit(1);return
		if not need(s.production.credit_external(resource,12,"fixture:liquid-reservoir:"+def_id),"Finite supplied test lot; normal acquisition witness audited separately "+resource):quit(1);return
		var before:=checkpoint();var initial:int=s.production.available(resource)
		if not need(not deposit_liquid(id,"rainwater",1).ok and not deposit_liquid(id,"oak_branch",1).ok and checkpoint()==before,"Wrong liquids/solids reject without mutation "+def_id):quit(1);return
		var q:=deposit_liquid(id,resource,12)
		if not need(q.ok and reservoir_view(id).used==12 and s.production.available(resource)==initial-12 and s.production.reservation(q.receipt).requirements=={resource:12},"Exact stock hold and receipt "+def_id):quit(1);return
		lots[def_id]=q.receipt
	var pending:=checkpoint()
	var fake:=pending.duplicate(true)
	for row in fake.construction.buildings:
		if row.id==sites[Reservoir.IDS[0]]:row.accepted_techs.erase("research."+Reservoir.GATE)
	if not need(s.load_snapshot(fake).is_empty() and checkpoint()==pending,"Unentitled historical reservoir cannot hold new liquid lot"):quit(1);return
	var loaded:Dictionary=s.load_snapshot(pending)
	if not need(not loaded.is_empty(),"Held reservoir checkpoint restores"):quit(1);return
	e=loaded.ecology
	if not need(checkpoint()==pending,"Exact held-state restore"):quit(1);return
	w.freezing=true
	if not need(step_with_ecology(day+1),"Actual frozen calendar"):quit(1);return
	for def_id in sites:
		var id:String=sites[def_id]
		var before:Dictionary=s.production.snapshot()
		if not need(not reservoir_view(id).ready and reservoir_view(id).reason.contains("Frozen") and not retrieve_liquid(id,lots[def_id]).ok and not deposit_liquid(id,Reservoir.resource(def_id),1).ok and s.production.snapshot()==before and s.production.reservation(lots[def_id]).status=="reserved","Frozen access blocked, held stock conserved "+def_id):quit(1);return
	w.freezing=false
	if not need(step_with_ecology(day+1),"Actual thawed calendar"):quit(1);return
	for def_id in sites:
		var id:String=sites[def_id];var resource:String=Reservoir.resource(def_id);var initial:int=s.production.available(resource)
		if not need(reservoir_view(id).ready and not s.command({"api":1,"action":"demolish","instance_id":id},day).ok,"Actual thawed storage and demolition protection "+def_id):quit(1);return
		if not need(retrieve_liquid(id,lots[def_id]).ok and not retrieve_liquid(id,lots[def_id]).ok and s.production.available(resource)==initial+12 and reservoir_view(id).used==0,"Exact held source liquid returned once "+def_id):quit(1);return
	if not need(s.production.available("potable_water")==0 and s.production.audit().valid,"No treated water and conserved stock ledger"):quit(1);return
	var final:=checkpoint();var reloaded:Dictionary=s.load_snapshot(final)
	if not need(not reloaded.is_empty(),"Final reservoir checkpoint loads"):quit(1);return
	e=reloaded.ecology
	if not need(checkpoint()==final,"Exact final owner checkpoint"):quit(1);return
	print("LIQUID_RESERVOIR_SESSION_QA checks=",checks," failures=",failures," reservoirs=",sites.size()," held_recovered_units=36 day=",day)
	quit(int(failures>0))
